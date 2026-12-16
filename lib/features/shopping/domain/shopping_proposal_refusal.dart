import 'package:dony/core/error/app_exception.dart';

/// Refus du back propres au lot 3 (proposition d'une commande en ligne,
/// recherche des trajets compatibles, négociation), lus par
/// [shoppingProposalRefusalOf]. Toute autre erreur garde le catalogue
/// habituel (`ErrorPresenter`).
enum ShoppingProposalRefusal {
  /// 422 `shopping-delivery-too-early` ou `shopping-delivery-fixed` : la date
  /// de livraison ne tient plus (changement de jour, boutique lente). Même
  /// traitement : retour à la vue des voyageurs, rechargée.
  deliveryOutdated,

  /// 409 `shopping-agreement-pending` : un accord attend déjà le paiement sur
  /// ce trajet ; payer par `/bids/{id}/negotiation/checkout`.
  agreementPending,

  /// 422 `shopping-cash-not-allowed` : espèces à la livraison refusées pour
  /// cette commande (interrupteur du back éteint entre-temps, trajet avec
  /// magasin d'arrivée). L'écran propose la carte ou le mobile money.
  cashNotAllowed,

  /// 429 `negotiation-rate-limited` : plus de 20 contre-offres par heure.
  rateLimited,
}

const String kShoppingDeliveryTooEarlyCode = 'shopping-delivery-too-early';
const String kShoppingDeliveryFixedCode = 'shopping-delivery-fixed';
const String kShoppingAgreementPendingCode = 'shopping-agreement-pending';
const String kShoppingCashNotAllowedCode = 'shopping-cash-not-allowed';
const String kNegotiationRateLimitedCode = 'negotiation-rate-limited';

/// 422 à l'accord d'une discussion en espèces : le trajet n'accepte plus les
/// espèces (le voyageur les a retirées pendant la discussion). Refusé avant
/// tout changement d'état : la proposition reste à retirer puis à refaire
/// par carte ou Mobile Money.
const String kCashNotAcceptedCode = 'cash-not-accepted';

/// Vrai pour le refus [kCashNotAcceptedCode] (une [AppException], ou une
/// erreur Dio qui en porte une).
bool isShoppingCashNotAcceptedError(Object? error) =>
    error != null && unwrapDioError(error).code == kCashNotAcceptedCode;

/// Code du 404 d'une fonction éteinte côté back (drapeau Shopping éteint).
const String kFeatureDisabledCode = 'feature-disabled';

/// Lit un refus du lot 3 dans [error] (une [AppException], ou une erreur Dio
/// qui en porte une après `unwrapDioError`). Nul pour toute autre erreur.
ShoppingProposalRefusal? shoppingProposalRefusalOf(Object error) {
  final e = unwrapDioError(error);
  if (e is RateLimitException) {
    return e.apiCode == kNegotiationRateLimitedCode
        ? ShoppingProposalRefusal.rateLimited
        : null;
  }
  return switch (e.code) {
    kShoppingDeliveryTooEarlyCode ||
    kShoppingDeliveryFixedCode => ShoppingProposalRefusal.deliveryOutdated,
    kShoppingAgreementPendingCode => ShoppingProposalRefusal.agreementPending,
    kShoppingCashNotAllowedCode => ShoppingProposalRefusal.cashNotAllowed,
    _ => null,
  };
}

/// Vrai pour un 404 `feature-disabled` (code, ou dernier segment du `type`
/// RFC 7807) : la fonction est éteinte. Un autre 404 (route absente d'un
/// back antérieur) est faux.
bool isFeatureDisabledError(Object error) {
  final e = unwrapDioError(error);
  if (e is! NotFoundException) return false;
  if (e.code == kFeatureDisabledCode) return true;
  final type = e.extensions?['type'];
  return type is String && type.split('/').last == kFeatureDisabledCode;
}
