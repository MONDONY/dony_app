import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show isValidShoppingCartUrl;

/// Nombre d'étapes de la frise d'un colis achat en ligne : À commander,
/// Commandé, Reçu par [prénom], En route, Arrivé, Livraison.
const int kShoppingParcelSteps = 6;

/// Commandes enregistrables sur un même colis (règle du back : 422
/// `shopping-too-many-orders` au-delà).
const int kShoppingMaxOrders = 10;

/// États de la fiche où le voyageur a reçu le colis, ou clos le dossier : les
/// commandes ne bougent plus (409 `shopping-orders-locked`).
const _ordersFrozen = {
  ShoppingState.received,
  ShoppingState.problem,
  ShoppingState.receivedDeferred,
  ShoppingState.closed,
};

/// Statuts où la fiche d'un achat en ligne tient sur un seul écran : du colis
/// réservé au colis remis.
const _oneScreenStatuses = {
  'ACCEPTED',
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
};

/// La fiche du client tient sur un seul écran (`ShoppingParcelBody`) : achat
/// en ligne réservé, en route ou remis. Une demande, un refus, une annulation
/// et tout colis ordinaire gardent la fiche commune.
bool shoppingParcelOnOneScreen(BidModel bid) =>
    bid.isShopping && _oneScreenStatuses.contains(bid.status);

/// Étape en cours de la frise d'un colis achat en ligne, de 1 à
/// [kShoppingParcelSteps], ou `null` : colis ordinaire, ou statut hors des
/// rails (avant l'accord du voyageur, annulé, refusé).
///
/// L'étape est l'état atteint : « À commander » (1) tant qu'aucune commande
/// n'est enregistrée, « Commandé » (2), « Reçu » (3) dès que le voyageur l'a
/// reçu, y compris après le départ du trajet (colis reporté : l'étape est en
/// cours, jamais cochée), puis En route, Arrivé, Livraison. Un problème
/// signalé ou un report sans réception laisse l'étape à la commande. Sans
/// bloc `shopping` (réponse incomplète), le colis accepté est « À commander ».
/// Un colis ordinaire garde `shipmentStepFor`, inchangé.
int? shoppingParcelStepFor(BidModel bid) {
  if (!bid.isShopping) return null;
  final shopping = bid.shopping;
  switch (bid.status) {
    case 'ACCEPTED':
      if (shopping == null) return 1;
      if (shopping.state == ShoppingState.received ||
          shopping.state == ShoppingState.receivedDeferred) {
        return 3;
      }
      return shopping.orders.isEmpty ? 1 : 2;
    case 'HANDED_OVER' when !bid.hasDeparted:
      return 3;
    case 'HANDED_OVER' || 'IN_TRANSIT':
      return 4;
    case 'ARRIVED':
      return 5;
    case 'COMPLETED' || 'DELIVERED':
      return 6;
    default:
      return null;
  }
}

/// État écrit en grand sur la fiche d'un achat en ligne, à la place de celui
/// du colis ordinaire.
enum ShoppingStamp { toOrder, ordered, received, deferred, problem }

/// Tampon d'un achat en ligne, ou `null` : colis ordinaire, ou statut dont le
/// tampon habituel suffit (en route, arrivé, livré, clos).
///
/// Un colis reporté (reçu ou non après le départ du trajet) dit « Reporté »,
/// jamais « Reçu » ni « Remis » : il n'est pas parti.
ShoppingStamp? shoppingStampFor(BidModel bid) {
  if (!bid.isShopping) return null;
  final shopping = bid.shopping;
  if (bid.status == 'ACCEPTED') {
    if (shopping == null) return ShoppingStamp.toOrder;
    return switch (shopping.state) {
      ShoppingState.problem => ShoppingStamp.problem,
      ShoppingState.deferred ||
      ShoppingState.receivedDeferred => ShoppingStamp.deferred,
      ShoppingState.received => ShoppingStamp.received,
      _ =>
        shopping.orders.isEmpty ? ShoppingStamp.toOrder : ShoppingStamp.ordered,
    };
  }
  if (bid.status == 'HANDED_OVER' && !bid.hasDeparted) {
    return ShoppingStamp.received;
  }
  return null;
}

/// L'expéditeur peut encore ajouter, corriger ou retirer une commande :
/// colis accepté, pas encore reçu par le voyageur (miroir de
/// `ShoppingService.lockForOrders`, le back reste juge).
bool shoppingOrdersEditable(BidModel bid) {
  final shopping = bid.shopping;
  if (!bid.isShopping || shopping == null || bid.status != 'ACCEPTED') {
    return false;
  }
  return shopping.reception?.receivedAt == null &&
      !_ordersFrozen.contains(shopping.state);
}

/// États de la fiche où le voyageur peut déclarer la réception (miroir de
/// `ShoppingService.RECEPTION_OPEN`) : accord donné, problème déjà signalé
/// (un nouvel envoi conforme le lève), colis reporté sans réception.
const _receptionOpen = {
  ShoppingState.consented,
  ShoppingState.problem,
  ShoppingState.deferred,
};

/// Le voyageur peut déclarer la réception de l'achat en ligne (« Je l'ai
/// reçu ») : colis accepté, fiche dans un état ouvert. Reçu conforme, reçu
/// après le départ, clos ou état inconnu : rien (409
/// `shopping-already-received` ou `shopping-reception-not-allowed`).
bool shoppingReceptionOpen(BidModel bid) {
  final state = bid.shopping?.state;
  return bid.isShopping &&
      bid.status == 'ACCEPTED' &&
      state != null &&
      _receptionOpen.contains(state);
}

/// Refus du back quand le client annule sans frais un achat que le voyageur
/// vient d'ajouter à un autre voyage : la fiche se relit, rien n'est annulé.
const kShoppingMovedToNextTripCode = 'shopping-moved-to-next-trip';

/// Achat en ligne reçu conforme par le voyageur : l'expéditeur n'annule plus
/// depuis l'app (409 `shopping-cancel-after-reception`), il passe par
/// « Signaler un problème ». Miroir de `CancellationGuard` : un achat reçu
/// après le départ s'annule sans frais tant qu'il n'est ajouté à aucun voyage
/// (lot 5 ; `nextTrip` absent d'un back antérieur, qui refuse encore).
bool shoppingCancelLocked(BidModel bid) {
  final shopping = bid.shopping;
  if (!bid.isShopping || shopping == null) return false;
  if (shopping.state == ShoppingState.receivedDeferred &&
      shopping.nextTrip != null) {
    return false;
  }
  return shopping.reception?.conform == true ||
      shopping.state == ShoppingState.received ||
      shopping.state == ShoppingState.receivedDeferred;
}

/// Sites des boutiques proposées au lot 1 (`kShoppingMerchants`), en
/// français : le marchand livre en France, chez le voyageur. Vue de
/// [kEmbeddedShoppingMerchants], seule source des adresses embarquées.
final Map<String, String> kShoppingMerchantSites = Map.unmodifiable({
  for (final m in kEmbeddedShoppingMerchants) m.code: m.startUrl.toString(),
});

/// Site à ouvrir pour commander : le site connu de la boutique, sinon
/// l'origine `https` du premier article de la sélection (jamais plus que son
/// site : le chemin d'un article n'est pas celui du panier), sinon `null`
/// (aucun bouton). Le lien du panier servi (`cartUrl`) n'est plus lu : il
/// menait à l'accueil du site. Jamais un autre schéma que `https`.
Uri? shoppingMerchantUri(ShoppingView shopping) {
  final site = kShoppingMerchantSites[shopping.merchantCode];
  if (site != null) return Uri.parse(site);
  for (final item in shopping.items) {
    final url = item.productUrl;
    if (url.scheme == 'https' && url.host.isNotEmpty) {
      return Uri(
        scheme: 'https',
        host: url.host,
        port: url.hasPort ? url.port : null,
        path: '/',
      );
    }
  }
  return null;
}

/// Date à laquelle le colis est attendu chez le voyageur : la plus tardive des
/// dates de livraison des commandes, sinon celle donnée à la création.
DateTime? shoppingExpectedArrival(ShoppingView shopping) {
  DateTime? latest;
  for (final order in shopping.orders) {
    final date = order.expectedDeliveryDate;
    if (date != null && (latest == null || date.isAfter(latest))) {
      latest = date;
    }
  }
  if (latest != null) return latest;
  return shopping.hasExpectedDeliveryDate
      ? shopping.expectedDeliveryDate
      : null;
}

/// Le dernier jour pour commander, [day] compris, est passé : l'achat risque
/// d'arriver après le départ du voyageur.
bool shoppingOrderDayPassed(DateTime day, {DateTime? now}) {
  final today = now ?? DateTime.now();
  return DateTime(
    day.year,
    day.month,
    day.day,
  ).isBefore(DateTime(today.year, today.month, today.day));
}

/// Lien de suivi d'une commande s'il est en `https`, sinon `null`.
Uri? shoppingOrderTrackingUri(ShoppingOrder order) {
  final url = order.trackingUrl?.trim() ?? '';
  return url.isNotEmpty && isValidShoppingCartUrl(url) ? Uri.parse(url) : null;
}

/// Clé de stockage de la capture d'une commande (`bids/{senderId}/…`),
/// déduite de son lien signé, ou `null` : sans capture, capture purgée, ou
/// lien qui ne pointe pas sous le dossier de [senderId].
///
/// Le back remplace la capture par celle envoyée à chaque modification : la
/// renvoyer telle quelle la garde. Sans clé déductible, la feuille ne
/// montre pas de capture jointe, et la modification la retire.
String? shoppingOrderCaptureKey(
  ShoppingOrder order, {
  required String senderId,
}) {
  final url = order.captureUrl;
  if (url == null || senderId.isEmpty) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final path = Uri.decodeComponent(uri.path);
  final prefix = 'bids/$senderId/';
  final at = path.indexOf('/$prefix');
  if (at < 0) return null;
  final key = path.substring(at + 1);
  return key.length > prefix.length ? key : null;
}
