import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';

/// Étapes d'un achat en ligne franchies par le voyageur, ou grâce à lui : le
/// client les découvre, il ne les fait pas. Dans l'ordre du parcours ; `name`
/// part dans la mesure.
enum ShoppingReachedStep {
  /// Le voyageur est d'accord sur le prix.
  agreed,

  /// Transport réglé (ou frais avancés en espèces) : l'adresse est là.
  booked,

  /// Achat reçu et vérifié par le voyageur.
  received,

  /// Colis remis à la personne qui le retire.
  delivered,
}

const _booked = {
  'ACCEPTED',
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
};
const _received = {
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
};
const _delivered = {'COMPLETED', 'DELIVERED'};

/// Dernière étape franchie par le colis [bid], vue par son expéditeur ; `null`
/// pour un colis ordinaire, une demande sans accord, un colis annulé ou refusé.
ShoppingReachedStep? shoppingReachedStepOf(BidModel bid) {
  if (!bid.isShopping) return null;
  if (bid.status == 'AWAITING_PAYMENT' || shoppingCashAgreementPending(bid)) {
    return ShoppingReachedStep.agreed;
  }
  if (!_booked.contains(bid.status)) return null;
  if (_delivered.contains(bid.status)) return ShoppingReachedStep.delivered;
  // Reçu après le départ du voyageur : le colis reste « accepté ».
  final received =
      _received.contains(bid.status) ||
      bid.shopping?.state == ShoppingState.received ||
      bid.shopping?.state == ShoppingState.receivedDeferred;
  return received ? ShoppingReachedStep.received : ShoppingReachedStep.booked;
}

/// Même chose pour « Votre demande » au moment [stage].
ShoppingReachedStep? shoppingReachedStepAt(ShoppingRequestStage stage) =>
    switch (stage) {
      ShoppingRequestStage.toPay ||
      ShoppingRequestStage.cashToConfirm ||
      ShoppingRequestStage.paidToConfirm => ShoppingReachedStep.agreed,
      ShoppingRequestStage.booked => ShoppingReachedStep.booked,
      ShoppingRequestStage.waiting ||
      ShoppingRequestStage.overdue ||
      ShoppingRequestStage.counterOffer ||
      ShoppingRequestStage.closed => null,
    };
