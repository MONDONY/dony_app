import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart'
    show shoppingVitrineAnalyticsCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_price.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_weight_estimate.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Plafond du poids d'un trajet au kilo libre (colonne `DECIMAL(5,2)`).
const double kShoppingReserveFreeMaxKg = 99;

/// Le client lui-même comme destinataire : son nom et son numéro, nul s'il
/// manque l'un des deux (compte Google sans numéro).
ShoppingRecipient? shoppingRecipientMe(UserModel? user) {
  if (user == null) return null;
  final first = user.firstName?.trim() ?? '';
  final phone = normalizeRecipientPhone(user.displayPhone ?? '');
  if (first.isEmpty || !kRecipientPhoneE164.hasMatch(phone)) return null;
  final last = user.lastName?.trim() ?? '';
  return ShoppingRecipient.person(
    name: last.isEmpty ? first : '$first $last',
    phone: phone,
    isMe: true,
  );
}

/// Écrans de « Réserver », dans l'ordre : le colis, la personne qui le
/// récupère, le paiement du transport, la relecture.
enum ShoppingReserveStep { parcel, recipient, method, review }

/// Ce qui manque encore pour envoyer la demande, dans l'ordre où l'écran le
/// demande.
enum ShoppingReserveMissing {
  items,
  value,
  recipientName,
  recipientPhone,
  method,
  price,
  customs,
}

/// Écran « Réserver » : l'étape affichée et tout ce que la demande enverra.
/// Jamais un nom, un numéro ni un prix dans [toString].
class ShoppingReserveState extends Equatable {
  const ShoppingReserveState({
    required this.draft,
    required this.items,
    required this.trip,
    required this.maxKg,
    required this.weightKg,
    required this.weightByHand,
    required this.tooHeavy,
    required this.itemsTotal,
    required this.methods,
    this.step = ShoppingReserveStep.parcel,
    this.correcting = false,
    this.method,
    this.me,
    this.who = const ShoppingRecipientEntry(),
    this.offeredPrice,
    this.typedValue,
    this.customsAccepted = false,
  });

  /// Étape affichée.
  final ShoppingReserveStep step;

  /// Étape rouverte depuis la relecture : « Continuer » et le retour y
  /// ramènent.
  final bool correcting;
  final ShoppingCartDraft draft;

  /// Articles qui peuvent partir ([ShoppingProposalCubit.sendableItems]).
  final List<ShoppingSelectionItem> items;
  final AnnouncementModel trip;

  /// Ce que le voyageur prend au plus pour cette commande.
  final double maxKg;
  final double weightKg;

  /// Poids réglé par le client : un nouvel article ne l'écrase plus.
  final bool weightByHand;

  /// Les articles pèsent plus que [maxKg] d'après l'estimation.
  final bool tooHeavy;
  final ShoppingItemsTotal itemsTotal;

  /// Moyens que le voyageur accepte sur ce trajet, les seuls proposés.
  final List<BidPaymentMethod> methods;
  final BidPaymentMethod? method;

  /// Le client lui-même, nul sans nom ou sans numéro.
  final ShoppingRecipient? me;

  /// Personne telle que saisie à l'étape [ShoppingReserveStep.recipient].
  final ShoppingRecipientEntry who;

  /// Prix proposé par le client, nul tant que celui du voyageur est repris.
  final double? offeredPrice;

  /// Valeur donnée par le client quand les prix des articles ne suffisent
  /// pas.
  final double? typedValue;
  final bool customsAccepted;

  /// Rien derrière l'étape affichée : le retour quitte l'écran.
  bool get canLeave => step == ShoppingReserveStep.parcel && !correcting;

  /// Personne qui récupère le colis, nulle tant que la saisie est incomplète.
  ShoppingRecipient? get recipient =>
      who.resolve(me: me, country: trip.arrivalCountryCode);

  SupportedCurrency get currency =>
      SupportedCurrency.fromCodeOrDefault(trip.currency);

  /// Prix du voyageur pour ce poids, frais de service inclus.
  double? get askedPrice => shoppingProposalSuggestedTotal(trip, weightKg);

  double? get transport => offeredPrice ?? askedPrice;

  /// Valeur de la commande, exigée par le back.
  double? get parcelValue => switch (itemsTotal) {
    ShoppingItemsPriced(:final amount) => amount,
    ShoppingItemsUnpriced() => typedValue,
  };

  /// Plus de 500 € d'articles : la case douane est obligatoire.
  bool get highValue {
    final value = parcelValue;
    return value != null && isHighValueParcel(value, currency);
  }

  /// Articles et transport, nul sans le prix de tous les articles.
  double? get total => switch ((itemsTotal, transport)) {
    (ShoppingItemsPriced(:final amount), final double price) => amount + price,
    _ => null,
  };

  bool get totalApproximate => switch (itemsTotal) {
    ShoppingItemsPriced(:final approximate) => approximate,
    ShoppingItemsUnpriced() => false,
  };

  ShoppingReserveMissing? _missingAt(ShoppingReserveStep step) =>
      switch (step) {
        ShoppingReserveStep.parcel =>
          items.isEmpty || weightKg <= 0
              ? ShoppingReserveMissing.items
              : ((parcelValue ?? 0) <= 0 ? ShoppingReserveMissing.value : null),
        ShoppingReserveStep.recipient =>
          recipient != null
              ? null
              : (who.hasName
                    ? ShoppingReserveMissing.recipientPhone
                    : ShoppingReserveMissing.recipientName),
        ShoppingReserveStep.method =>
          method == null
              ? ShoppingReserveMissing.method
              : ((transport ?? 0) <= 0 ? ShoppingReserveMissing.price : null),
        ShoppingReserveStep.review =>
          highValue && !customsAccepted ? ShoppingReserveMissing.customs : null,
      };

  /// Première chose qui manque à la demande, toutes étapes comprises.
  ShoppingReserveMissing? get missing {
    for (final step in ShoppingReserveStep.values) {
      if (_missingAt(step) case final ShoppingReserveMissing missing) {
        return missing;
      }
    }
    return null;
  }

  /// Ce qui éteint le bouton de l'étape affichée. La relecture envoie : elle
  /// exige tout.
  ShoppingReserveMissing? get stepMissing =>
      step == ShoppingReserveStep.review ? missing : _missingAt(step);

  ShoppingReserveState copyWith({
    ShoppingReserveStep? step,
    bool? correcting,
    ShoppingCartDraft? draft,
    List<ShoppingSelectionItem>? items,
    double? weightKg,
    bool? weightByHand,
    bool? tooHeavy,
    ShoppingItemsTotal? itemsTotal,
    List<BidPaymentMethod>? methods,
    BidPaymentMethod? method,
    ShoppingRecipientEntry? who,
    double? Function()? offeredPrice,
    double? Function()? typedValue,
    bool? customsAccepted,
  }) => ShoppingReserveState(
    step: step ?? this.step,
    correcting: correcting ?? this.correcting,
    draft: draft ?? this.draft,
    items: items ?? this.items,
    trip: trip,
    maxKg: maxKg,
    weightKg: weightKg ?? this.weightKg,
    weightByHand: weightByHand ?? this.weightByHand,
    tooHeavy: tooHeavy ?? this.tooHeavy,
    itemsTotal: itemsTotal ?? this.itemsTotal,
    methods: methods ?? this.methods,
    method: method ?? this.method,
    me: me,
    who: who ?? this.who,
    offeredPrice: offeredPrice == null ? this.offeredPrice : offeredPrice(),
    typedValue: typedValue == null ? this.typedValue : typedValue(),
    customsAccepted: customsAccepted ?? this.customsAccepted,
  );

  @override
  List<Object?> get props => [
    step,
    correcting,
    draft.merchantKey,
    items,
    trip.id,
    maxKg,
    weightKg,
    weightByHand,
    tooHeavy,
    itemsTotal,
    methods,
    method,
    me,
    who,
    offeredPrice,
    typedValue,
    customsAccepted,
  ];

  @override
  bool get stringify => false;

  @override
  String toString() =>
      'ShoppingReserveState(${draft.merchantCode ?? 'other'}, '
      'trip: ${trip.id}, step: ${step.name}, missing: ${missing?.name})';
}

/// Parcours de « Réserver », une question par étape, prérempli : poids estimé
/// d'après les articles, prix du voyageur, premier moyen accepté, le client
/// lui-même s'il vit dans le pays d'arrivée. Ce qu'il change est retenu pour
/// la session ([ShoppingReservationMemory]) : il peut revenir à sa liste sans
/// refaire.
///
/// Une demande déjà partie vers ce pays pendant la session et rien qui manque
/// : l'écran s'ouvre sur la relecture. L'envoi vit dans
/// [ShoppingProposalCubit].
class ShoppingReserveCubit extends Cubit<ShoppingReserveState> {
  ShoppingReserveCubit({
    required ShoppingCartDraft draft,
    required AnnouncementModel trip,
    required AnalyticsService analytics,
    double? maxKg,
    UserModel? user,
  }) : _analytics = analytics,
       super(_initial(draft, trip, maxKg, user));

  final AnalyticsService _analytics;

  static ShoppingReserveState _initial(
    ShoppingCartDraft draft,
    AnnouncementModel trip,
    double? accepted,
    UserModel? user,
  ) {
    final kept = ShoppingReservationMemory.of(
      ShoppingReservationMemory.keyOf(draft),
    );
    final methods = ShoppingProposalCubit.methodsFor(trip);
    final country = trip.arrivalCountryCode?.toUpperCase();
    final sent = ShoppingReservationMemory.sentTo(country);
    final me = shoppingRecipientMe(user);
    final sameCountry =
        country != null && user?.country?.toUpperCase() == country;
    final recipient =
        (kept.recipientCountry == country ? kept.recipient : null) ??
        sent?.recipient ??
        (sameCountry ? me : null);
    final maxKg = _maxKg(trip, accepted);
    final byHand = kept.weightKg;
    final measured = _measure(draft, trip, maxKg);
    final state = ShoppingReserveState(
      draft: draft,
      items: measured.items,
      trip: trip,
      maxKg: maxKg,
      weightKg: byHand == null ? measured.weightKg : _bounded(byHand, maxKg),
      weightByHand: byHand != null,
      tooHeavy: measured.tooHeavy,
      itemsTotal: measured.total,
      methods: methods,
      method:
          [
            kept.method,
            sent?.method,
          ].nonNulls.where(methods.contains).firstOrNull ??
          methods.firstOrNull,
      me: me ?? ((recipient?.isMe ?? false) ? recipient : null),
      who: ShoppingRecipientEntry.of(recipient),
    );
    // Un moyen que ce trajet refuse, ou un colis trop lourd pour lui : le
    // client doit le voir avant de relire.
    final known =
        sent != null &&
        methods.contains(sent.method) &&
        !state.tooHeavy &&
        (state.missing ?? ShoppingReserveMissing.customs) ==
            ShoppingReserveMissing.customs;
    return known ? state.copyWith(step: ShoppingReserveStep.review) : state;
  }

  /// Articles qui partent, leur poids estimé et leur total.
  static ({
    List<ShoppingSelectionItem> items,
    double weightKg,
    bool tooHeavy,
    ShoppingItemsTotal total,
  })
  _measure(ShoppingCartDraft draft, AnnouncementModel trip, double maxKg) {
    final items = ShoppingProposalCubit.sendableItems(draft);
    final estimate = estimateShoppingWeightKg(items, maxKg: double.infinity);
    return (
      items: items,
      weightKg: math.min(estimate, maxKg),
      tooHeavy: estimate > maxKg,
      total: ShoppingItemsTotal.of(items, currencyCode: trip.currency),
    );
  }

  /// Place restante du voyageur, sans dépasser ce qu'il accepte par commande,
  /// au pas du poids.
  static double _maxKg(AnnouncementModel trip, double? accepted) {
    final limit = accepted ?? double.infinity;
    if (trip.isKgFree) return math.min(kShoppingReserveFreeMaxKg, limit);
    final available = math.min(trip.availableKg, limit);
    final stepped =
        (available / kShoppingWeightStepKg).floor() * kShoppingWeightStepKg;
    return stepped > 0 ? stepped : available;
  }

  /// Place restante sous le pas : elle seule peut être réservée.
  static double _bounded(double kg, double maxKg) =>
      ((kg / kShoppingWeightStepKg).round() * kShoppingWeightStepKg)
          .clamp(math.min(kShoppingWeightStepKg, maxKg), maxKg)
          .toDouble();

  /// Fixée à l'ouverture : une liste vidée puis refaite reste la même.
  late final String _order = ShoppingReservationMemory.keyOf(state.draft);

  /// Écran ouvert : sa première étape est mesurée une fois.
  void opened() => _logStep();

  /// « Continuer » : l'étape suivante, ou la relecture après une correction.
  /// Faux, sans bouger, s'il manque quelque chose à l'étape ou à la relecture.
  bool next() {
    final step = state.step;
    if (step == ShoppingReserveStep.review || state.stepMissing != null) {
      return false;
    }
    if (step == ShoppingReserveStep.recipient) _keepRecipient();
    _show(
      state.correcting
          ? ShoppingReserveStep.review
          : ShoppingReserveStep.values[step.index + 1],
    );
    return true;
  }

  /// Retour : l'étape d'avant, ou la relecture pendant une correction. Faux à
  /// la première étape : l'écran se ferme.
  bool previous() {
    if (state.canLeave) return false;
    _show(
      state.correcting
          ? ShoppingReserveStep.review
          : ShoppingReserveStep.values[state.step.index - 1],
    );
    return true;
  }

  /// Ligne touchée à la relecture : [step] se corrige, puis on y revient.
  void correct(ShoppingReserveStep step) => _show(step, correcting: true);

  void _show(ShoppingReserveStep step, {bool correcting = false}) {
    emit(state.copyWith(step: step, correcting: correcting));
    _logStep();
  }

  void _logStep() => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.shoppingReserveStepViewed,
      properties: {
        'step': state.step.index + 1,
        'merchant': ?shoppingVitrineAnalyticsCode(state.draft.merchantCode),
      },
    ),
  );

  void setWeight(double kg) {
    final weight = _bounded(kg, state.maxKg);
    ShoppingReservationMemory.update(
      _order,
      (c) => c.copyWith(weightKg: weight),
    );
    emit(state.copyWith(weightKg: weight, weightByHand: true));
  }

  void chooseMe() => emit(state.copyWith(who: state.who.forMe(isMe: true)));

  void chooseSomeoneElse() =>
      emit(state.copyWith(who: state.who.forMe(isMe: false)));

  /// Ce que disent les champs du proche. [username] : compte Yadony choisi à la
  /// place du nom et du numéro.
  void typeRecipient({
    required String name,
    required String phone,
    String? username,
  }) => emit(
    state.copyWith(
      who: ShoppingRecipientEntry(name: name, phone: phone, username: username),
    ),
  );

  /// Retenue quand l'étape est validée, jamais pendant la frappe.
  void _keepRecipient() => ShoppingReservationMemory.update(
    _order,
    (c) => c.copyWith(
      recipient: state.recipient,
      recipientCountry: state.trip.arrivalCountryCode?.toUpperCase(),
    ),
  );

  void setMethod(BidPaymentMethod method) {
    if (!state.methods.contains(method)) return;
    ShoppingReservationMemory.update(_order, (c) => c.copyWith(method: method));
    emit(state.copyWith(method: method));
  }

  /// Prix proposé ; celui du voyageur redevient le prix repris.
  void offerPrice(double price) => emit(
    state.copyWith(
      offeredPrice: () => price == state.askedPrice ? null : price,
    ),
  );

  void typeValue(double? value) {
    final wasHigh = state.highValue;
    final next = state.copyWith(typedValue: () => value);
    // Une case cochée pour un texte ne vaut pas pour l'autre.
    emit(
      next.highValue == wasHigh ? next : next.copyWith(customsAccepted: false),
    );
  }

  void acceptCustoms({required bool accepted}) =>
      emit(state.copyWith(customsAccepted: accepted));

  /// La liste peut se modifier d'ici : ses articles sont dans la sélection du
  /// téléphone (pas ceux d'un colis refusé qu'on repropose).
  bool get listEditable {
    final ids = {for (final i in ShoppingSelectionStore.items) i.localId};
    return state.draft.items.any((i) => ids.contains(i.localId));
  }

  /// Relit la liste après une modification : poids (sauf réglé à la main) et
  /// total suivent, le reste ne bouge pas.
  void reloadItems() {
    final old = state.draft;
    final draft = ShoppingCartDraft(
      merchantKey: old.merchantKey,
      merchantCode: old.merchantCode,
      merchantName: old.merchantName,
      items: ShoppingSelectionStore.forMerchant(old.merchantKey),
      createdAt: old.createdAt,
    );
    final measured = _measure(draft, state.trip, state.maxKg);
    final next = state.copyWith(
      draft: draft,
      items: measured.items,
      weightKg: state.weightByHand ? state.weightKg : measured.weightKg,
      tooHeavy: measured.tooHeavy,
      itemsTotal: measured.total,
    );
    emit(
      next.highValue && state.highValue
          ? next
          : next.copyWith(customsAccepted: false),
    );
  }

  /// Espèces refusées par le back pour cette commande : elles quittent le
  /// choix, à refaire avant de relire. Faux quand il ne reste aucun moyen.
  bool removeCash() {
    final rest = [
      for (final m in state.methods)
        if (m != BidPaymentMethod.cash) m,
    ];
    if (rest.isEmpty) return false;
    final method = rest.contains(state.method) ? state.method : rest.first;
    // Sinon, rouvrir ce trajet les représélectionnerait, et le même refus.
    ShoppingReservationMemory.update(_order, (c) => c.copyWith(method: method));
    emit(state.copyWith(methods: rest, method: method));
    correct(ShoppingReserveStep.method);
    return true;
  }
}
