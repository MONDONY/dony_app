import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';

/// Achats en ligne en cours de l'expéditeur, rangés par ce qu'ils attendent
/// de lui : commander chez le marchand, payer le transport, ou rien (la
/// discussion suit son cours).
typedef ShoppingOngoingParcels = ({
  List<BidModel> toOrder,
  List<BidModel> toPay,
  List<BidModel> inDiscussion,
});

/// Un colis reporté n'est plus « en cours » sur la vitrine : il reste dans
/// « Mes colis ».
const _deferred = {ShoppingState.deferred, ShoppingState.receivedDeferred};

/// Range les achats en ligne de [bids] (`GET /bids/me`) :
///
/// - à commander : accepté, aucune commande enregistrée
///   ([shoppingAwaitsOrder]) ;
/// - transport à payer : `AWAITING_PAYMENT` ;
/// - en discussion : `NEGOTIATING`, ou `PENDING` (prix accepté en espèces,
///   que le voyageur doit encore confirmer : jamais « à commander »).
///
/// Écartés : les colis ordinaires, les colis reportés, une réponse sans son
/// bloc `shopping` (donc jamais nul dans les listes rendues) et tout autre
/// statut. Chaque liste est triée par départ, le plus proche d'abord ; sans
/// date en dernier, à date égale dans l'ordre du serveur. Un colis servi deux
/// fois (pages décalées pendant la lecture) n'est rangé qu'une fois.
ShoppingOngoingParcels splitShoppingOngoing(List<BidModel> bids) {
  final toOrder = <BidModel>[];
  final toPay = <BidModel>[];
  final inDiscussion = <BidModel>[];
  final seen = <String>{};
  for (final bid in bids) {
    final shopping = bid.shopping;
    if (!bid.isShopping ||
        shopping == null ||
        _deferred.contains(shopping.state) ||
        !seen.add(bid.id)) {
      continue;
    }
    switch (bid.status) {
      case 'ACCEPTED' when shoppingAwaitsOrder(bid):
        toOrder.add(bid);
      case 'AWAITING_PAYMENT':
        toPay.add(bid);
      case kNegotiatingBidStatus || 'PENDING':
        inDiscussion.add(bid);
    }
  }
  return (
    toOrder: _byDeparture(toOrder),
    toPay: _byDeparture(toPay),
    inDiscussion: _byDeparture(inDiscussion),
  );
}

List<BidModel> _byDeparture(List<BidModel> bids) {
  // `List.sort` n'est pas stable : le rang départage les départs égaux.
  final ranked = bids.indexed.toList()
    ..sort((a, b) {
      final x = _departure(a.$2);
      final y = _departure(b.$2);
      if (x == null || y == null) {
        if (x == null && y == null) return a.$1.compareTo(b.$1);
        return x == null ? 1 : -1;
      }
      final order = x.compareTo(y);
      return order != 0 ? order : a.$1.compareTo(b.$1);
    });
  return List.unmodifiable([for (final (_, bid) in ranked) bid]);
}

DateTime? _departure(BidModel bid) =>
    bid.resolvedDepartureAt ?? bid.departureDate;
