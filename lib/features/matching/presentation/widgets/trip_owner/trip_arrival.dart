import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/recipient_contact/notify_recipients_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/trip_owner/trip_tiles.dart';

// Règles d'arrivée de l'écran du trajet vu par son voyageur : pied collant,
// carte de statut et annulation.

/// Colis entre les mains du voyageur : à restituer si le trajet est annulé.
const _handedOverStatuses = <String>{'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED'};

/// Un colis est-il à bord, pas encore marqué arrivé ? Remis au voyageur
/// (`HANDED_OVER`, avec ou sans scan Transit) ou en transit (`IN_TRANSIT`).
/// Un colis pas encore récupéré (`ACCEPTED`) ou déjà arrivé (`ARRIVED`) ne
/// compte pas.
bool tripHasParcelsOnBoard(List<BidModel> bids) =>
    bids.any((b) => b.status == 'HANDED_OVER' || b.status == 'IN_TRANSIT');

/// Le voyageur peut-il marquer son trajet arrivé ? Seulement une fois le
/// trajet parti (`IN_PROGRESS`, [tripStatus]) avec un colis à bord
/// ([tripHasParcelsOnBoard]).
///
/// Un colis se remet avant le départ : sur un trajet encore `ACTIVE` ou
/// `FULL`, un colis `HANDED_OVER` veut dire que la remise est faite, pas que
/// le voyageur est parti, et « Arrivé à destination » n'a pas de sens. Le
/// back passe le trajet `IN_PROGRESS` à l'heure de départ (relevé horaire,
/// ou ouverture de « Mes trajets ») ou dès qu'un colis est scanné en
/// transit (`AnnouncementService.markUnderway`).
///
/// Le scan Transit est facultatif (yadony-back #336) : un colis récupéré au
/// départ suffit, une fois le trajet parti. Un colis pas encore récupéré
/// (`ACCEPTED`) ne bloque pas le trajet, il reste simplement en attente ; un
/// colis déjà arrivé non plus (un autre, passé en transit plus tard, se
/// marque encore). Une fois l'arrivée marquée, les instructions de retrait
/// se modifient depuis la tuile « Arrivée » (`TripTile.arrival`).
///
/// [externalOnBoard] : colis hors Yadony à bord du trajet (`withTraveler`,
/// `tripExternalOnBoardCount`), 0 quand la fonction est éteinte ou la liste
/// pas lue. Un trajet qui ne porte que des colis hors Yadony reste
/// `IN_PROGRESS` tant qu'un d'eux est à bord, et « Je suis arrivé » (le même
/// lot back) les passe à `ARRIVED` : un seul suffit, sans colis Yadony.
bool tripCanMarkArrived(
  String tripStatus,
  List<BidModel> bids, {
  int externalOnBoard = 0,
}) =>
    tripStatus == 'IN_PROGRESS' &&
    (tripHasParcelsOnBoard(bids) || externalOnBoard > 0);

/// Statuts d'un trajet dont les colis voyagent encore.
const _travellingStatuses = {'ACTIVE', 'FULL', 'IN_PROGRESS'};

/// Faut-il prévenir les destinataires ? Trajet ACTIVE, FULL ou IN_PROGRESS
/// ([tripStatus]) dont l'arrivée est marquée : un colis `ARRIVED`
/// ([tripHasArrivedParcel]), plus aucun remis ni en transit
/// ([tripHasParcelsOnBoard] faux), et des destinataires à prévenir
/// ([recipientsToNotify]). Règle de l'action « À traiter » « Prévenir les
/// destinataires » (`TripTodoKind.notify`), donc du pied qui la suit.
///
/// [externalOnBoard] : colis hors Yadony encore à bord. Sur un trajet
/// IN_PROGRESS, tant qu'il en reste, l'arrivée n'est pas finie : « Arrivé à
/// destination » passe d'abord ([tripCanMarkArrived], qui n'existe que sur
/// IN_PROGRESS), les deux actions ne sont jamais proposées ensemble. Sur un
/// trajet ACTIVE ou FULL « Arrivé » n'existe pas : « Prévenir » reste
/// proposé, sinon plus aucune action. La feuille « Prévenir » ne connaît que les colis Yadony : sans
/// colis Yadony arrivé, l'action n'existe pas (rien d'une feuille vide).
bool tripRecipientsToNotifyDue(
  String tripStatus,
  List<BidModel> bids, {
  int externalOnBoard = 0,
}) =>
    _travellingStatuses.contains(tripStatus) &&
    !tripHasParcelsOnBoard(bids) &&
    !(tripStatus == 'IN_PROGRESS' && externalOnBoard > 0) &&
    tripHasArrivedParcel(bids) &&
    recipientsToNotify(bids).isNotEmpty;

/// Colis du trajet déjà remis au voyageur (remis, en transit, arrivés) : leur
/// retour s'ouvre à l'annulation, la feuille d'annulation le signale.
/// Colis pas encore chargés ([bids] `null`) : 0.
int tripHandedOverParcelCount(List<BidModel>? bids) =>
    bids?.where((b) => _handedOverStatuses.contains(b.status)).length ?? 0;
