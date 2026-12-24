import 'dart:math' as math;

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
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

/// Ce qui manque encore pour envoyer la demande, dans l'ordre où l'écran le
/// demande.
enum ShoppingReserveMissing { items, value, method, price, customs, recipient }

/// Écran « Réserver » : tout ce que la demande enverra. Jamais un nom, un
/// numéro ni un prix dans [toString].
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
    this.method,
    this.recipient,
    this.offeredPrice,
    this.typedValue,
    this.customsAccepted = false,
  });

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
  final List<BidPaymentMethod> methods;
  final BidPaymentMethod? method;
  final ShoppingRecipient? recipient;

  /// Prix proposé par le client, nul tant que celui du voyageur est repris.
  final double? offeredPrice;

  /// Valeur donnée par le client quand les prix des articles ne suffisent
  /// pas.
  final double? typedValue;
  final bool customsAccepted;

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

  ShoppingReserveMissing? get missing {
    if (items.isEmpty || weightKg <= 0) return ShoppingReserveMissing.items;
    if ((parcelValue ?? 0) <= 0) return ShoppingReserveMissing.value;
    if (method == null) return ShoppingReserveMissing.method;
    if ((transport ?? 0) <= 0) return ShoppingReserveMissing.price;
    if (highValue && !customsAccepted) return ShoppingReserveMissing.customs;
    if (recipient == null) return ShoppingReserveMissing.recipient;
    return null;
  }

  ShoppingReserveState copyWith({
    double? weightKg,
    bool? weightByHand,
    List<BidPaymentMethod>? methods,
    BidPaymentMethod? method,
    ShoppingRecipient? recipient,
    double? Function()? offeredPrice,
    double? Function()? typedValue,
    bool? customsAccepted,
  }) => ShoppingReserveState(
    draft: draft,
    items: items,
    trip: trip,
    maxKg: maxKg,
    weightKg: weightKg ?? this.weightKg,
    weightByHand: weightByHand ?? this.weightByHand,
    tooHeavy: tooHeavy,
    itemsTotal: itemsTotal,
    methods: methods ?? this.methods,
    method: method ?? this.method,
    recipient: recipient ?? this.recipient,
    offeredPrice: offeredPrice == null ? this.offeredPrice : offeredPrice(),
    typedValue: typedValue == null ? this.typedValue : typedValue(),
    customsAccepted: customsAccepted ?? this.customsAccepted,
  );

  @override
  List<Object?> get props => [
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
    recipient,
    offeredPrice,
    typedValue,
    customsAccepted,
  ];

  @override
  bool get stringify => false;

  @override
  String toString() =>
      'ShoppingReserveState(${draft.merchantCode ?? 'other'}, '
      'trip: ${trip.id}, missing: ${missing?.name})';
}

/// Saisie de « Réserver », préremplie : poids estimé d'après les articles,
/// prix du voyageur, premier moyen accepté, le client lui-même s'il vit dans
/// le pays d'arrivée. Ce qu'il change est retenu pour la session
/// ([ShoppingReservationMemory]) : il peut revenir à sa liste sans refaire.
/// L'envoi vit dans [ShoppingProposalCubit].
class ShoppingReserveCubit extends Cubit<ShoppingReserveState> {
  ShoppingReserveCubit({
    required ShoppingCartDraft draft,
    required AnnouncementModel trip,
    double? maxKg,
    UserModel? user,
  }) : super(_initial(draft, trip, maxKg, user));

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
    final sameCountry =
        country != null && user?.country?.toUpperCase() == country;
    return _build(
      draft: draft,
      trip: trip,
      maxKg: _maxKg(trip, accepted),
      byHand: kept.weightKg,
      methods: methods,
      method: methods.contains(kept.method) ? kept.method : methods.firstOrNull,
      recipient: kept.recipientCountry == country && kept.recipient != null
          ? kept.recipient
          : (sameCountry ? shoppingRecipientMe(user) : null),
    );
  }

  static ShoppingReserveState _build({
    required ShoppingCartDraft draft,
    required AnnouncementModel trip,
    required double maxKg,
    required double? byHand,
    required List<BidPaymentMethod> methods,
    required BidPaymentMethod? method,
    required ShoppingRecipient? recipient,
    double? offeredPrice,
    double? typedValue,
  }) {
    final items = ShoppingProposalCubit.sendableItems(draft);
    final estimate = estimateShoppingWeightKg(items, maxKg: double.infinity);
    return ShoppingReserveState(
      draft: draft,
      items: items,
      trip: trip,
      maxKg: maxKg,
      weightKg: byHand == null
          ? math.min(estimate, maxKg)
          : _bounded(byHand, maxKg),
      weightByHand: byHand != null,
      tooHeavy: estimate > maxKg,
      itemsTotal: ShoppingItemsTotal.of(items, currencyCode: trip.currency),
      methods: methods,
      method: method,
      recipient: recipient,
      offeredPrice: offeredPrice,
      typedValue: typedValue,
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

  void setWeight(double kg) {
    final weight = _bounded(kg, state.maxKg);
    ShoppingReservationMemory.update(
      _order,
      (c) => c.copyWith(weightKg: weight),
    );
    emit(state.copyWith(weightKg: weight, weightByHand: true));
  }

  void setRecipient(ShoppingRecipient recipient) {
    ShoppingReservationMemory.update(
      _order,
      (c) => c.copyWith(
        recipient: recipient,
        recipientCountry: state.trip.arrivalCountryCode?.toUpperCase(),
      ),
    );
    emit(state.copyWith(recipient: recipient));
  }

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
    final draft = state.draft;
    final next = _build(
      draft: ShoppingCartDraft(
        merchantKey: draft.merchantKey,
        merchantCode: draft.merchantCode,
        merchantName: draft.merchantName,
        items: ShoppingSelectionStore.forMerchant(draft.merchantKey),
        createdAt: draft.createdAt,
      ),
      trip: state.trip,
      maxKg: state.maxKg,
      byHand: state.weightByHand ? state.weightKg : null,
      methods: state.methods,
      method: state.method,
      recipient: state.recipient,
      offeredPrice: state.offeredPrice,
      typedValue: state.typedValue,
    );
    emit(
      next.highValue && state.highValue
          ? next.copyWith(customsAccepted: state.customsAccepted)
          : next,
    );
  }

  /// Espèces refusées par le back pour cette commande : elles quittent le
  /// choix. Faux quand il ne reste aucun moyen.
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
    return true;
  }
}
