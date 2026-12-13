/// Routes ouvertes depuis les écrans d'achat en ligne, sans importer les
/// écrans qui les déclarent.
library;

/// Recherche des trajets de l'onglet Accueil (`/home/recherche`, déclarée
/// dans `router.dart` sous le nom `kHomeHubSearchRoute`) : « Trouver un autre
/// voyageur » après un refus. Un test garde les deux valeurs égales.
const kShoppingFindTravelerRoute = '/home/recherche';

/// Réception d'un achat en ligne par le voyageur (`extra` = la fiche du
/// colis), déclarée dans `router.dart` avant `/bids/:bidId`.
const kShoppingReceptionRoute = '/bids/:bidId/shopping/reception';

/// Chemin de la réception du colis [bidId].
String shoppingReceptionPath(String bidId) => '/bids/$bidId/shopping/reception';
