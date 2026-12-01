import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_locations_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/prevenir_destinataire_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_tracking_card.dart';

/// Tuiles de la grille « Votre envoi » de la fiche colis (vue expéditeur).
enum SenderTile { prevenir, suivi, lieux, colis, details }

/// Statuts où le colis est chez le voyageur ou livré : la tuile Suivi existe.
const _trackedStatuses = <String>{
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
};

/// Statuts où la tuile Lieux montre les magasins du trajet : du colis accepté
/// à son arrivée. Livré, le colis n'a plus de lieu à rejoindre.
const _storePlaceStatuses = <String>{
  'ACCEPTED',
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
};

/// Tuiles à afficher pour [bid], dans l'ordre de la grille. Fonction pure :
/// la fiche la rappelle à chaque rafraîchissement du colis (ACCEPTED →
/// HANDED_OVER fait passer « Lieux » à « Suivi »).
///
/// - `prevenir` : le message au destinataire peut partir (lien de suivi, colis
///   pas encore remis, destinataire n'ayant pas refusé), et l'expéditeur
///   n'est pas lui-même le destinataire (`recipientIsSender`, spec §6.4 :
///   personne à prévenir) ;
/// - `suivi` : colis chez le voyageur ou livré, avec la carte du voyageur ou
///   les adresses à montrer ;
/// - `lieux` : colis accepté mais pas encore remis, avec une adresse ; ou, quand
///   le trajet a un magasin (départ ou arrivée), du colis accepté à son
///   arrivée, même si une adresse libre existe aussi ;
/// - `colis` et `details` : toujours.
List<SenderTile> senderTilesFor(BidModel bid) {
  final hasLocations = ParcelLocationsCard.shouldShow(bid);
  final hasStore = bid.departureStore != null || bid.arrivalStore != null;
  return [
    if (!bid.recipientIsSender && PrevenirDestinataire.canNotify(bid))
      SenderTile.prevenir,
    if (_trackedStatuses.contains(bid.status) &&
        (TravelerTrackingCard.shouldShow(bid) || hasLocations))
      SenderTile.suivi,
    if ((bid.status == 'ACCEPTED' && hasLocations) ||
        (hasStore && _storePlaceStatuses.contains(bid.status)))
      SenderTile.lieux,
    SenderTile.colis,
    SenderTile.details,
  ];
}
