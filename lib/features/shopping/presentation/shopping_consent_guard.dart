import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart' show formatPriceIn;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/bloc/shopping_consent_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/presentation/reception_consent_sheet.dart';
import 'package:flutter/widgets.dart';

/// Code du refus du back quand le voyageur répond à un achat en ligne sans
/// avoir donné son accord de réception (contre-offre, acceptation de la
/// discussion, `PUT /bids/{id}/accept`, espèces et mobile money compris).
const kShoppingConsentRequiredCode = 'shopping-reception-consent-required';

/// Colis dont l'accord a été enregistré pendant cette session. Le modèle tenu
/// par l'écran (liste, fil) dit encore `consentGiven: false` jusqu'à sa
/// prochaine lecture : sans cette mémoire, un second geste (acceptation qui
/// échoue pour une autre raison, contre-offre puis acceptation) rouvrirait la
/// feuille. Rien de personnel ici : seulement des identifiants de colis.
final Set<String> _consentRecorded = <String>{};

/// Vide la mémoire de session : déconnexion, changement de compte ou
/// nouvelle inscription (`resetShoppingSessionMemory`, appelé par
/// `app.dart` sous `AccountResetGuard`), et tests.
void resetShoppingConsentMemory() => _consentRecorded.clear();

/// Accords en cours d'enregistrement avec l'option du trajet : un double appui
/// sur « Accepter » n'accepte qu'une fois.
final Set<String> _recording = <String>{};

/// Enregistre l'accord avec l'adresse et le nom réglés sur le trajet
/// ([option]), sans feuille. `null` : l'adresse n'est plus au carnet, la
/// feuille doit la redemander ; `false` : refusé, le message est montré.
Future<bool?> _consentWithOption(
  BuildContext context,
  String bidId,
  TripShoppingOption option,
  String? merchantName,
) async {
  if (!_recording.add(bidId)) return false;
  final cubit = getIt<ShoppingConsentCubit>();
  try {
    await cubit.submit(
      bidId,
      ReceptionConsentInput(
        pickupAddressId: option.pickupAddressId,
        recipientName: option.recipientName,
      ),
      merchant: shoppingMerchantAnalyticsCode(name: merchantName),
      fromOption: true,
    );
    final state = cubit.state;
    if (state is ShoppingConsentDone) return true;
    if (state is! ShoppingConsentFailure) return false;
    if (state.error.code == 'shopping-pickup-address-not-found') return null;
    if (context.mounted) await ErrorPresenter.show(context, state.error);
    return false;
  } finally {
    _recording.remove(bidId);
    await cubit.close();
  }
}

/// Vrai pour le refus « accord de réception requis » du back.
bool isShoppingConsentRequired(Object? error) {
  if (error == null) return false;
  final unwrapped = error is AppException ? error : unwrapDioError(error);
  return unwrapped.code == kShoppingConsentRequiredCode;
}

/// Garde de l'accord de réception, à appeler AVANT tout geste positif du
/// voyageur sur un achat en ligne (accepter une demande, accepter ou
/// contre-offrir dans la discussion).
///
/// Rend `true` tout de suite pour un colis ordinaire, ou si l'accord existe
/// déjà ([consentGiven], ou enregistré pendant cette session). Sinon ouvre la
/// [ReceptionConsentSheet] et ne rend `true` que si l'accord est enregistré
/// par le back ; la feuille fermée rend `false` et rien ne part.
///
/// [force] : le back vient de répondre `shopping-reception-consent-required`
/// (course, ou modèle qui ignorait l'achat en ligne) ; la feuille s'ouvre
/// quoi que disent le modèle et la mémoire.
///
/// [cashLabel] : transport payé en espèces à la livraison, montant brut
/// formaté que le voyageur encaissera ; la feuille le rappelle avant son
/// accord. Nul hors espèces à la livraison.
///
/// [option] : « Je reçois des achats en ligne » du trajet, complète. L'accord
/// part alors avec son adresse et son nom, sans feuille : à ne passer que si
/// l'écran montre cette adresse et ce à quoi le voyageur s'engage.
Future<bool> ensureShoppingConsent(
  BuildContext context, {
  required String bidId,
  required bool isShopping,
  required bool consentGiven,
  String? merchantName,
  DateTime? expectedDeliveryDate,
  double? parcelValue,
  String? parcelValueCurrency,
  String? senderName,
  String? cashLabel,
  TripShoppingOption? option,
  bool force = false,
}) async {
  if (force) {
    _consentRecorded.remove(bidId);
  } else if (!isShopping || consentGiven || _consentRecorded.contains(bidId)) {
    return true;
  }
  if (!context.mounted) return false;
  if (option != null && option.ready && !force) {
    final consented = await _consentWithOption(
      context,
      bidId,
      option,
      merchantName,
    );
    if (consented == true) _consentRecorded.add(bidId);
    if (consented != null) return consented;
    if (!context.mounted) return false;
  }
  final recorded = await ReceptionConsentSheet.show(
    context,
    bidId: bidId,
    senderName: senderName,
    merchantName: merchantName,
    expectedDeliveryDate: expectedDeliveryDate,
    parcelValue: parcelValue,
    parcelValueCurrency: parcelValueCurrency,
    cashLabel: cashLabel,
  );
  if (recorded) _consentRecorded.add(bidId);
  return recorded;
}

/// [ensureShoppingConsent] pour une demande reçue (fiche, listes, écran du
/// trajet) : achat en ligne lu sur `parcelKind`, accord sur
/// `shopping.consentGiven` (absent : pas d'accord connu).
Future<bool> ensureBidShoppingConsent(
  BuildContext context,
  BidModel bid, {
  bool force = false,
}) {
  final shopping = bid.shopping;
  return ensureShoppingConsent(
    context,
    bidId: bid.id,
    isShopping: bid.isShopping,
    consentGiven: shopping?.consentGiven ?? false,
    merchantName: shopping?.merchantName,
    expectedDeliveryDate: shopping != null && shopping.hasExpectedDeliveryDate
        ? shopping.expectedDeliveryDate
        : null,
    parcelValue: bid.parcelValue,
    parcelValueCurrency: bid.parcelValueCurrency,
    senderName: bid.senderName,
    cashLabel: shoppingCashToCollectLabel(bid),
    force: force,
  );
}

/// [ensureShoppingConsent] pour la discussion de prix : seul le voyageur
/// donne l'accord, l'expéditeur répond sans feuille. En espèces à la
/// livraison, la feuille rappelle le brut de la proposition en cours.
Future<bool> ensureNegotiationShoppingConsent(
  BuildContext context,
  BidNegotiation negotiation, {
  TripShoppingOption? option,
  bool force = false,
}) => ensureShoppingConsent(
  context,
  bidId: negotiation.bidId,
  isShopping: negotiation.isShopping && negotiation.isTravelerView,
  consentGiven: negotiation.shoppingConsentGiven,
  merchantName: negotiation.shoppingMerchantName,
  expectedDeliveryDate: negotiation.shoppingExpectedDeliveryDate,
  parcelValue: negotiation.shoppingParcelValue,
  parcelValueCurrency: negotiation.shoppingParcelValueCurrency,
  senderName: negotiation.counterpartyName,
  cashLabel: negotiation.isCashOnDelivery && negotiation.proposedGrossEur > 0
      ? formatPriceIn(negotiation.proposedGrossEur, negotiation.currency)
      : null,
  option: option,
  force: force,
);

/// Suit la réponse d'une acceptation déjà envoyée sur [states] (le flux du
/// bloc qui l'a reçue) : premier état final selon [isOutcome]. Si [errorOf]
/// y lit le refus `shopping-reception-consent-required`, la feuille d'accord
/// se rouvre ([reopen]) au lieu de laisser le voyageur devant le seul
/// message. Le voyageur touche ensuite de nouveau « Accepter » : rien n'est
/// renvoyé à sa place.
///
/// À appeler AVANT d'envoyer l'événement, pour ne manquer aucun état. Un
/// bloc fermé sans réponse (écran quitté) ne rouvre rien.
Future<void> reopenShoppingConsentOnRefusal<S>(
  BuildContext context,
  Stream<S> states, {
  required bool Function(S state) isOutcome,
  required Object? Function(S state) errorOf,
  required Future<bool> Function() reopen,
}) async {
  final S outcome;
  try {
    outcome = await states.firstWhere(isOutcome);
  } on Object {
    return;
  }
  if (!isShoppingConsentRequired(errorOf(outcome)) || !context.mounted) {
    return;
  }
  await reopen();
}
