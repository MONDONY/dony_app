import 'dart:async';
import 'dart:math' as math;

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/kyc/presentation/widgets/kyc_required_bottom_sheet.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod, BidPaymentMethodApi;
import 'package:dony/features/matching/presentation/activity_refresh.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_disclaimer_check.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_form_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_parcel_value_field.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_recipient_section.dart';
import 'package:dony/features/matching/presentation/widgets/bid_form/bid_weight_field.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart'
    show kWeightStep;
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/recipients/presentation/widgets/recipient_section.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show ShoppingItem;
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_price.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Ouvre le fil de négociation de la proposition créée (tests).
typedef ShoppingProposalThreadOpener =
    void Function(BuildContext context, String bidId);

/// Plafond du poids d'un trajet au kilo libre (colonne `DECIMAL(5,2)`).
const double kShoppingProposalFreeMaxKg = 99;

/// « Proposer ma commande » (`/shopping/proposer`), ouvert depuis un trajet
/// de « Choisir un voyageur » ([ShoppingProposalArgs]).
///
/// Envoie une proposition de prix au voyageur SANS AUCUN paiement : le
/// transport se paie après son accord, depuis le fil. Contenu défilant : les
/// articles de la boutique (sous [DonyReplayMask]), le trajet et la date de
/// livraison (lecture seule), le poids estimé, la valeur de la commande et
/// l'encart douane, le destinataire, le moyen de paiement du transport
/// (carte ou mobile money, puis les espèces à la livraison en dernier quand
/// le trajet les accepte et que le back les autorise), le prix proposé
/// (prérempli : prix au kilo du voyageur × poids). En bas, fixe : « Vous ne
/// payez rien maintenant… » et « Envoyer ma proposition ».
///
/// Espèces refusées par le back (422 `shopping-cash-not-allowed` :
/// interrupteur éteint entre-temps, trajet avec magasin d'arrivée) : elles
/// quittent l'écran, la carte ou le mobile money est présélectionné ; trajet
/// en espèces seules : retour à la vue des voyageurs, relue.
///
/// Succès : le fil de négociation remplace toute la pile, posé sur la
/// vitrine Shopping ; ni cet écran ni « Choisir un voyageur » (et
/// leur brouillon) ne restent derrière, la même commande ne peut pas repartir
/// vers un autre voyageur par un retour. Date refusée : retour à
/// la vue des voyageurs, qui se relit ([ShoppingProposalResult.reloadTrips]).
class ShoppingProposalScreen extends StatelessWidget {
  const ShoppingProposalScreen({
    super.key,
    required this.args,
    this.openThread,
    @visibleForTesting this.createRecipientBloc,
  });

  final ShoppingProposalArgs args;
  final ShoppingProposalThreadOpener? openThread;

  @visibleForTesting
  final RecipientBloc Function()? createRecipientBloc;

  @override
  Widget build(BuildContext context) => BlocProvider<ShoppingProposalCubit>(
    create: (_) => getIt<ShoppingProposalCubit>(),
    child: _ShoppingProposalView(
      args: args,
      openThread: openThread,
      createRecipientBloc: createRecipientBloc,
    ),
  );
}

class _ShoppingProposalView extends StatefulWidget {
  const _ShoppingProposalView({
    required this.args,
    required this.openThread,
    required this.createRecipientBloc,
  });

  final ShoppingProposalArgs args;
  final ShoppingProposalThreadOpener? openThread;
  final RecipientBloc Function()? createRecipientBloc;

  @override
  State<_ShoppingProposalView> createState() => _ShoppingProposalViewState();
}

class _ShoppingProposalViewState extends State<_ShoppingProposalView> {
  // Saisie : contrôleurs et notifiers possédés par ce State, disposés dans
  // [dispose]. L'envoi et ses états vivent dans le cubit.
  final _priceCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _recipient = RecipientSectionController();
  final _yadonyAccount = ValueNotifier<bool>(false);
  final _customs = ValueNotifier<bool>(false);
  final _parcelValue = ValueNotifier<double?>(null);
  late final ValueNotifier<double> _weight;
  late final ValueNotifier<BidPaymentMethod?> _method;

  /// Proposition complète : le bouton s'active.
  final _valid = ValueNotifier<bool>(false);

  /// Dernier prix écrit par l'app : un champ resté à cette valeur suit le
  /// poids, une saisie de l'expéditeur n'est jamais écrasée.
  String _lastWrittenPrice = '';
  bool _wasHighValue = false;

  AnnouncementModel get _trip => widget.args.trip;
  SupportedCurrency get _currency =>
      SupportedCurrency.fromCodeOrDefault(_trip.currency);
  late final List<ShoppingSelectionItem> _items =
      ShoppingProposalCubit.sendableItems(widget.args.draft);

  /// Moyens proposés : ceux du cubit, moins les espèces si le back vient de
  /// les refuser pour cette commande.
  late final ValueNotifier<List<BidPaymentMethod>> _methods = ValueNotifier(
    ShoppingProposalCubit.methodsFor(_trip),
  );

  /// Place restante du voyageur, sans dépasser ce qu'il accepte par commande,
  /// au pas du poids.
  double get _maxKg {
    final accepted = widget.args.maxKg ?? double.infinity;
    if (_trip.isKgFree) return math.min(kShoppingProposalFreeMaxKg, accepted);
    final avail = math.min(_trip.availableKg, accepted);
    final stepped = (avail / kWeightStep).floor() * kWeightStep;
    return stepped > 0 ? stepped : avail;
  }

  bool get _highValue {
    final value = _parcelValue.value;
    return value != null && isHighValueParcel(value, _currency);
  }

  /// Le voyageur n'accepte que les profils vérifiés (même règle que le
  /// formulaire « Faire une demande »).
  bool get _travelerRequiresVerified =>
      !(_trip.traveler?.acceptsUnverified ?? false);

  String get _phoneIntl =>
      internationalizeRecipientPhone(_phoneCtrl.text, _trip.arrivalCountryCode);

  @override
  void initState() {
    super.initState();
    final max = _maxKg;
    _weight = ValueNotifier<double>(max >= 1 ? 1 : (max > 0 ? max : 0));
    final methods = _methods.value;
    _method = ValueNotifier<BidPaymentMethod?>(
      methods.isEmpty ? null : methods.first,
    );
    final suggested = _suggestedValue();
    if (suggested != null) {
      _valueCtrl.text = ParcelValueField.initialText(suggested, _currency);
    }
    _onValueText();
    _syncPrice();
    _weight.addListener(_syncPrice);
    _valueCtrl.addListener(_onValueText);
    for (final l in _validitySources) {
      l.addListener(_recomputeValidity);
    }
    _recomputeValidity();
  }

  List<Listenable> get _validitySources => [
    _weight,
    _priceCtrl,
    _parcelValue,
    _customs,
    _nameCtrl,
    _phoneCtrl,
    _yadonyAccount,
    _recipient.designatedUsername,
    _method,
  ];

  @override
  void dispose() {
    _weight.removeListener(_syncPrice);
    _valueCtrl.removeListener(_onValueText);
    for (final l in _validitySources) {
      l.removeListener(_recomputeValidity);
    }
    _priceCtrl.dispose();
    _valueCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _recipient.dispose();
    _yadonyAccount.dispose();
    _customs.dispose();
    _parcelValue.dispose();
    _weight.dispose();
    _method.dispose();
    _methods.dispose();
    _valid.dispose();
    super.dispose();
  }

  /// Somme des articles quand TOUS ont un prix dans la devise du trajet,
  /// nulle sinon (jamais de conversion).
  double? _suggestedValue() {
    if (_items.isEmpty) return null;
    final currency = _trip.currency.trim().toUpperCase();
    var cents = 0;
    for (final item in _items) {
      final details = shoppingItemDetailsOf(item);
      final amount = details?.priceAmount;
      if (amount == null || details!.priceCurrency != currency) return null;
      cents += (amount * 100).round() * details.quantity;
    }
    return cents / 100;
  }

  /// Prix payé par l'expéditeur au tarif du voyageur pour le poids choisi,
  /// frais de service inclus (le brut que le back lit dans
  /// `proposedTotalEur`), calculé comme le formulaire classique.
  double? get _travelerPrice =>
      shoppingProposalSuggestedTotal(_trip, _weight.value);

  void _syncPrice() {
    final price = _travelerPrice;
    if (price == null) return;
    // Sous-unité de la devise : « 5000 » en francs CFA, « 21.40 » en euros.
    final next = price.toStringAsFixed(_currency.minorUnit);
    if (_priceCtrl.text.isNotEmpty && _priceCtrl.text != _lastWrittenPrice) {
      return;
    }
    _lastWrittenPrice = next;
    _priceCtrl.text = next;
  }

  void _onValueText() {
    _parcelValue.value = readParcelValue(_valueCtrl.text, _currency);
    final high = _highValue;
    if (high != _wasHighValue) {
      // Une case cochée pour un texte ne vaut pas pour l'autre.
      _wasHighValue = high;
      _customs.value = false;
    }
  }

  void _formatPhone() {
    final raw = _phoneCtrl.text;
    if (raw.trim().isEmpty) return;
    final intl = _phoneIntl;
    if (kRecipientPhoneE164.hasMatch(intl) && intl != raw) {
      _phoneCtrl.text = intl;
    }
  }

  bool get _recipientValid {
    if (_recipient.username != null) return true;
    if (_yadonyAccount.value) return false;
    return _nameCtrl.text.trim().isNotEmpty &&
        kRecipientPhoneE164.hasMatch(_phoneIntl);
  }

  void _recomputeValidity() {
    final price = parsePriceInput(_priceCtrl.text);
    final value = _parcelValue.value;
    _valid.value =
        _items.isNotEmpty &&
        _weight.value > 0 &&
        price != null &&
        price > 0 &&
        value != null &&
        value > 0 &&
        _customs.value &&
        _method.value != null &&
        _recipientValid;
  }

  void _submit() {
    if (!_valid.value) return;
    final user = maybeRead<AuthBloc>(context)?.state.currentUser;
    // Le voyageur n'accepte que les profils vérifiés : la vérification
    // d'abord, rien ne part (le back refuserait en 403).
    if (_travelerRequiresVerified && user != null && !user.isKycVerified) {
      unawaited(
        KycRequiredBottomSheet.show(context, kycStatus: user.kycStatus),
      );
      return;
    }
    _formatPhone();
    final username = _recipient.username;
    unawaited(
      context.read<ShoppingProposalCubit>().submit(
        ShoppingProposalForm(
          draft: widget.args.draft,
          trip: _trip,
          deliveryDate: widget.args.deliveryDate,
          weightKg: _weight.value,
          proposedTotal: parsePriceInput(_priceCtrl.text)!,
          parcelValue: _parcelValue.value!,
          customsAccepted: _customs.value,
          method: _method.value!,
          recipientName: username == null ? _nameCtrl.text : null,
          recipientPhone: username == null ? _phoneCtrl.text : null,
          recipientUsername: username,
        ),
      ),
    );
  }

  /// Ouvre le fil de [bidId] à la place de la pile : vitrine Shopping puis
  /// fil. L'empilement attend l'image suivante, une fois la vitrine posée :
  /// demandé aussitôt, il partirait de l'ancienne pile.
  void _openThread(String bidId) {
    final opener = widget.openThread;
    if (opener != null) {
      opener(context, bidId);
      return;
    }
    final router = GoRouter.of(context)..go(kShoppingHomeRoute);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(router.push<void>('/bids/$bidId/negotiation')),
    );
  }

  void _onState(BuildContext context, ShoppingProposalState state) {
    final l = context.l10n;
    switch (state) {
      case ShoppingProposalSent(:final bidId):
        DonySnackbar.show(
          context,
          message: l.shoppingProposalSentMessage,
          type: DonySnackbarType.success,
        );
        // « Discussions de prix » et Mes colis doivent voir la proposition.
        refreshActivityAfterBidChange(context);
        _openThread(bidId);
      case ShoppingProposalFailed():
        context.read<ShoppingProposalCubit>().acknowledgeError();
        _onFailure(context, state);
      case ShoppingProposalIdle() || ShoppingProposalSending():
        break;
    }
  }

  void _onFailure(BuildContext context, ShoppingProposalFailed state) {
    final l = context.l10n;
    if (state.kycRequired) {
      final user = maybeRead<AuthBloc>(context)?.state.currentUser;
      unawaited(
        KycRequiredBottomSheet.show(
          context,
          kycStatus: user?.kycStatus ?? 'NOT_STARTED',
        ),
      );
      return;
    }
    if (state.alreadyBid) {
      // Proposition déjà en cours sur ce trajet (envoyée ailleurs, ou vue
      // des voyageurs pas encore relue) : son fil s'ouvre s'il est retrouvé.
      _message(context, l.shoppingProposalAlreadyBid);
      final existing = state.existingBidId;
      if (existing != null) _openThread(existing);
      return;
    }
    switch (state.refusal) {
      case ShoppingProposalRefusal.deliveryOutdated:
        _message(context, l.shoppingProposalDeliveryOutdated);
        context.pop(ShoppingProposalResult.reloadTrips);
      case ShoppingProposalRefusal.agreementPending:
        _message(context, l.shoppingProposalAgreementPending);
        final existing = state.existingBidId;
        if (existing != null) {
          _openThread(existing);
        } else {
          context.pop(ShoppingProposalResult.reloadTrips);
        }
      case ShoppingProposalRefusal.cashNotAllowed:
        _withoutCash(context);
      case ShoppingProposalRefusal.rateLimited:
        _message(context, l.shoppingProposalRateLimited);
      case null:
        unawaited(ErrorPresenter.show(context, state.error));
    }
  }

  /// Espèces refusées par le back pour cette commande : elles quittent le
  /// choix, la carte ou le mobile money prend leur place. Trajet en espèces
  /// seules : plus rien à proposer ici, retour à la vue des voyageurs, relue,
  /// avec un message qui dit de choisir un autre voyageur.
  void _withoutCash(BuildContext context) {
    final l = context.l10n;
    final rest = [
      for (final m in _methods.value)
        if (m != BidPaymentMethod.cash) m,
    ];
    if (rest.isEmpty) {
      _message(context, l.shoppingProposalCashNotAllowedOtherTraveler);
      context.pop(ShoppingProposalResult.reloadTrips);
      return;
    }
    _message(context, l.shoppingProposalCashNotAllowed);
    _methods.value = rest;
    if (!rest.contains(_method.value)) _method.value = rest.first;
  }

  static void _message(BuildContext context, String message) =>
      DonySnackbar.show(
        context,
        message: message,
        type: DonySnackbarType.warning,
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final h = DonyLayout.hPadding(context);
    // Lu au-dessus du Scaffold : son corps ne voit plus le clavier.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return BlocListener<ShoppingProposalCubit, ShoppingProposalState>(
      listener: _onState,
      child: Scaffold(
        appBar: DonyAppBar(title: l.shoppingProposalTitle),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!keyboardOpen)
              const ShoppingStepsBar(step: ShoppingJourneyStep.reserve),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  h,
                  DonySpacing.base,
                  h,
                  DonySpacing.xl,
                ),
                children: [
                  _OrderCard(args: widget.args, items: _items),
                  const SizedBox(height: DonySpacing.md),
                  _TripCard(args: widget.args),
                  const SizedBox(height: DonySpacing.xl),
                  BidWeightField(
                    weight: _weight,
                    maxKg: _maxKg,
                    label: l.shoppingProposalWeightLabel,
                  ),
                  const SizedBox(height: DonySpacing.xl),
                  _SectionTitle(l.shoppingProposalValueTitle),
                  ValueListenableBuilder<double?>(
                    valueListenable: _parcelValue,
                    builder: (context, _, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BidParcelValueField(
                          controller: _valueCtrl,
                          currency: _currency,
                          highValue: _highValue,
                          fieldKey: const Key('shopping-proposal-value-field'),
                        ),
                        const SizedBox(height: DonySpacing.md),
                        BidDisclaimerCheck(
                          accepted: _customs,
                          currency: _currency,
                          highValue: _highValue,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xl),
                  _SectionTitle(l.shoppingProposalRecipientTitle),
                  BidRecipientSection(
                    recipient: _recipient,
                    nameCtrl: _nameCtrl,
                    phoneCtrl: _phoneCtrl,
                    yadonyAccount: _yadonyAccount,
                    fallbackCity: _trip.arrivalCity,
                    fallbackCountry: _trip.arrivalCountryCode,
                    onPhoneFocusLost: _formatPhone,
                    // ignore: invalid_use_of_visible_for_testing_member
                    createRecipientBloc: widget.createRecipientBloc,
                  ),
                  const SizedBox(height: DonySpacing.xl),
                  _SectionTitle(l.shoppingProposalMethodTitle),
                  ValueListenableBuilder<List<BidPaymentMethod>>(
                    valueListenable: _methods,
                    builder: (context, methods, _) =>
                        _MethodChoice(methods: methods, method: _method),
                  ),
                  const SizedBox(height: DonySpacing.xl),
                  _SectionTitle(l.shoppingProposalPriceTitle),
                  DonyTextField(
                    key: const Key('shopping-proposal-price-field'),
                    controller: _priceCtrl,
                    label: l.bidWizardYourPrice(
                      SupportedCurrency.symbolOf(_trip.currency),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  ValueListenableBuilder<double>(
                    valueListenable: _weight,
                    builder: (context, _, _) {
                      final price = shoppingProposalPricePerKg(
                        _trip,
                        _weight.value,
                      );
                      if (price == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: DonySpacing.xs),
                        child: Text(
                          l.shoppingProposalTravelerPrice(
                            formatPriceIn(price, _trip.currency),
                          ),
                          key: const Key('shopping-proposal-traveler-price'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BottomBar(
          valid: _valid,
          method: _method,
          hasItems: _items.isNotEmpty,
          onSend: _submit,
        ),
      ),
    );
  }
}

/// Titre d'une section du formulaire.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DonySpacing.sm),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
    ),
  );
}

/// Articles de la boutique, sous [DonyReplayMask] (porté par
/// [ShoppingItemsList]).
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.args, required this.items});

  final ShoppingProposalArgs args;
  final List<ShoppingSelectionItem> items;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cart = args.draft;
    final name = cart.merchantName ?? items.firstOrNull?.merchantName;
    return BidFormCard(
      padding: const EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.shoppingProposalItemsTitle,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (name != null && name.trim().isNotEmpty)
            DonyReplayMask(
              child: Text(
                l.shoppingProposalMerchantLine(name),
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          const SizedBox(height: DonySpacing.md),
          if (items.isEmpty)
            DonyStatusBanner(
              key: const Key('shopping-proposal-no-items'),
              type: DonyStatusBannerType.warning,
              message: l.shoppingProposalNoItems,
            )
          else
            ShoppingItemsList(
              key: const Key('shopping-proposal-items'),
              items: [
                for (var i = 0; i < items.length; i++)
                  ShoppingItem(
                    id: items[i].localId,
                    position: i,
                    name: items[i].name,
                    priceAmount: items[i].priceAmount,
                    priceCurrency: items[i].priceCurrency,
                    productUrl: items[i].productUrl,
                    quantity: items[i].quantity,
                    options: items[i].options,
                    merchantCode: items[i].merchantCode,
                  ),
              ],
              localImages: {
                for (final item in items) item.localId: ?item.localImagePath,
              },
              forTraveler: false,
              merchantCode: cart.merchantCode,
              merchantName: cart.merchantName,
            ),
        ],
      ),
    );
  }
}

/// Trajet et voyageur choisis, date de livraison estimée (fin du délai de la
/// boutique), en lecture seule.
class _TripCard extends StatelessWidget {
  const _TripCard({required this.args});

  final ShoppingProposalArgs args;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final trip = args.trip;
    final traveler = firstNameOf(trip.traveler?.displayName);
    final departure = shoppingEstimatedDayLabel(l, trip.departureDate);
    const tabular = [FontFeature.tabularFigures()];
    return BidFormCard(
      padding: const EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.shoppingProposalTripLine(trip.departureCity, trip.arrivalCity),
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.xxs),
          DonyReplayMask(
            child: Text(
              traveler.isEmpty
                  ? l.shoppingProposalDeparture(departure)
                  : l.shoppingProposalTraveler(traveler, departure),
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontFeatures: tabular,
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.shoppingProposalDelivery(
              shoppingEstimatedDayLabel(l, args.deliveryDate),
            ),
            key: const Key('shopping-proposal-delivery'),
            style: tt.bodySmall?.copyWith(
              color: cs.onSurface,
              // Sans l'interlettrage de Material : une ligne à 360 dp, FR et EN.
              letterSpacing: 0,
              fontFeatures: tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// Moyen de paiement du transport : carte ou mobile money acceptés par le
/// trajet, payés après l'accord du voyageur, puis les espèces à la livraison
/// (en dernier), remises au voyageur par la personne qui reçoit le colis.
/// Choisies, elles disent qui paie et quand ; jamais de numéro mobile money.
class _MethodChoice extends StatelessWidget {
  const _MethodChoice({required this.methods, required this.method});

  final List<BidPaymentMethod> methods;
  final ValueNotifier<BidPaymentMethod?> method;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<BidPaymentMethod?>(
      valueListenable: method,
      builder: (context, chosen, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final m in methods) ...[
            Semantics(
              selected: chosen == m,
              button: true,
              child: DonyCard(
                key: Key('shopping-proposal-method-${m.apiValue}'),
                onTap: () => method.value = m,
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                  vertical: DonySpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        switch (m) {
                          BidPaymentMethod.mobileMoney =>
                            l.paymentMethodMobileMoney,
                          BidPaymentMethod.cash => l.shoppingCashMethodLabel,
                          _ => l.paymentMethodCard,
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      chosen == m
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: chosen == m ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
          if (chosen == BidPaymentMethod.mobileMoney)
            Text(
              l.shoppingProposalMobileMoneyNote,
              key: const Key('shopping-proposal-mm-note'),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          if (chosen == BidPaymentMethod.cash)
            Text(
              l.shoppingProposalCashNote,
              key: const Key('shopping-proposal-cash-note'),
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

/// Bas fixe : « Vous ne payez rien maintenant… » (la variante espèces dit que
/// le transport se paie à la livraison) puis le bouton d'envoi, actif quand
/// la proposition est complète, en chargement pendant l'envoi.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.valid,
    required this.method,
    required this.hasItems,
    required this.onSend,
  });

  final ValueListenable<bool> valid;
  final ValueListenable<BidPaymentMethod?> method;
  final bool hasItems;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final h = DonyLayout.hPadding(context);
    // Clavier ouvert : la barre remonte au-dessus de lui, le bouton reste
    // visible pendant la saisie du prix.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: cs.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(h, DonySpacing.md, h, DonySpacing.md),
            child: ValueListenableBuilder<bool>(
              valueListenable: valid,
              builder: (context, ok, _) =>
                  BlocBuilder<ShoppingProposalCubit, ShoppingProposalState>(
                    builder: (context, state) {
                      final sending = state is ShoppingProposalSending;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ValueListenableBuilder<BidPaymentMethod?>(
                            valueListenable: method,
                            builder: (context, chosen, _) => Text(
                              chosen == BidPaymentMethod.cash
                                  ? l.shoppingProposalNoPaymentCash
                                  : l.shoppingProposalNoPayment,
                              key: const Key('shopping-proposal-no-payment'),
                              textAlign: TextAlign.center,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (!ok && hasItems) ...[
                            const SizedBox(height: DonySpacing.xxs),
                            Text(
                              l.shoppingProposalIncomplete,
                              key: const Key('shopping-proposal-incomplete'),
                              textAlign: TextAlign.center,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: DonySpacing.sm),
                          DonyButton(
                            key: const Key('shopping-proposal-send'),
                            label: l.shoppingProposalSend,
                            isLoading: sending,
                            onPressed: ok && !sending ? onSend : null,
                          ),
                        ],
                      );
                    },
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
