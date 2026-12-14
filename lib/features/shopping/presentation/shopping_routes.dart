/// Routes ouvertes depuis les écrans d'achat en ligne, sans importer les
/// écrans qui les déclarent.
library;

import 'package:flutter/foundation.dart';

/// Recherche des trajets de l'onglet Accueil (`/home/recherche`, déclarée
/// dans `router.dart` sous le nom `kHomeHubSearchRoute`) : « Trouver un autre
/// voyageur » après un refus. Un test garde les deux valeurs égales.
const kShoppingFindTravelerRoute = '/home/recherche';

/// Réception d'un achat en ligne par le voyageur (`extra` = la fiche du
/// colis), déclarée dans `router.dart` avant `/bids/:bidId`.
const kShoppingReceptionRoute = '/bids/:bidId/shopping/reception';

/// Chemin de la réception du colis [bidId].
String shoppingReceptionPath(String bidId) => '/bids/$bidId/shopping/reception';

/// Vitrine Shopping (liste des boutiques), ouverte par la tuile « Shopping »
/// du nouvel accueil quand la fonction est allumée.
const kShoppingHomeRoute = '/shopping';

/// Site du marchand dans l'app (`extra` = [ShoppingSiteArgs], jamais de
/// paramètre d'URL : l'adresse de la page ne passe jamais en query).
const kShoppingSiteRoute = '/shopping/site';

/// Ce que l'écran du site marchand reçoit en `extra` de route.
///
/// [merchantCode] : code d'une boutique de la vitrine, `null` pour un « Autre
/// site ». [startUrl] : adresse `https` à ouvrir, déjà validée
/// (`parseShoppingSiteUrl` ou adresse de la boutique). [bidId] : colis
/// « achat en ligne » pour lequel on commande (« Commander chez »), `null`
/// depuis la vitrine.
@immutable
class ShoppingSiteArgs {
  const ShoppingSiteArgs({
    this.merchantCode,
    required this.startUrl,
    this.bidId,
  });

  final String? merchantCode;
  final Uri startUrl;
  final String? bidId;

  @override
  bool operator ==(Object other) =>
      other is ShoppingSiteArgs &&
      other.merchantCode == merchantCode &&
      other.startUrl == startUrl &&
      other.bidId == bidId;

  @override
  int get hashCode => Object.hash(merchantCode, startUrl, bidId);

  /// Jamais l'adresse : elle peut porter un jeton de session et finirait dans
  /// un journal.
  @override
  String toString() => 'ShoppingSiteArgs(${merchantCode ?? 'other'})';
}
