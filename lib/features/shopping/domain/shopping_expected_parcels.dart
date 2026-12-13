import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';

/// États de la fiche où le colis est attendu chez le voyageur : accord de
/// réception donné, problème signalé (un nouvel envoi conforme reste
/// possible) ou report. Avant l'accord le colis n'est pas encore acquis ;
/// reçu ou clos, il n'attend plus rien.
const _expectedStates = {
  ShoppingState.consented,
  ShoppingState.problem,
  ShoppingState.deferred,
};

/// Achats en ligne que le voyageur attend chez lui, parmi les colis [bids] de
/// son trajet : colis `SHOPPING` accepté dont la fiche est dans un état de
/// [_expectedStates], le plus proche de livrer d'abord
/// (`shopping.expectedDeliveryDate`, à date égale l'ordre de la liste).
///
/// Fonction pure ; la liste d'entrée n'est pas modifiée.
List<BidModel> shoppingExpectedParcels(List<BidModel> bids) {
  final expected = [
    for (final bid in bids)
      if (_isExpected(bid)) bid,
  ];
  // Tri stable : `List.sort` ne l'est pas, l'index départage les dates égales.
  final order = [for (var i = 0; i < expected.length; i++) i]
    ..sort((a, b) {
      final byDate = _byDate(expected[a].shopping!, expected[b].shopping!);
      return byDate != 0 ? byDate : a.compareTo(b);
    });
  return [for (final i in order) expected[i]];
}

/// Le plus proche d'abord ; un colis sans date de livraison connue en dernier.
int _byDate(ShoppingView a, ShoppingView b) {
  if (a.hasExpectedDeliveryDate != b.hasExpectedDeliveryDate) {
    return a.hasExpectedDeliveryDate ? -1 : 1;
  }
  return a.expectedDeliveryDate.compareTo(b.expectedDeliveryDate);
}

bool _isExpected(BidModel bid) =>
    bid.isShopping &&
    bid.status == 'ACCEPTED' &&
    _expectedStates.contains(bid.shopping?.state);
