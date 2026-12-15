/// Site d'un marchand à ouvrir dans l'app (`/shopping/site`) pour un colis,
/// une sélection ou un article.
///
/// Une seule règle pour les trois : l'adresse passe la vérification des liens
/// de la vitrine ([parseShoppingSiteUrl] : `https`, nom de site public, ni
/// identifiants ni fragment ni adresse IP), sinon il n'y a pas de cible.
/// Jamais une adresse non vérifiée dans la WebView.
library;

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart'
    show shoppingIsSameSite;
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/domain/shopping_site_url.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';

/// Site du marchand à ouvrir dans l'app pour commander le colis [bid]
/// (« Commander chez »), ou `null` : le site s'ouvre alors dans le navigateur
/// du téléphone.
///
/// Dans l'app seulement si tout est sûr : fonction Shopping allumée, colis
/// que la carte du bas du site proposera (accepté, aucune commande, ni
/// reporté, ni reçu : [shoppingAwaitsOrder]) et adresse vérifiée. Boutique
/// embarquée : son site. Colis sans code, ou d'un code hors du catalogue
/// embarqué : l'origine du premier article, la même que celle du bouton du
/// navigateur (`shoppingMerchantUri`), sans code de boutique (« Autre site »).
/// Le lien du panier servi n'est jamais lu.
ShoppingSiteArgs? shoppingSiteArgsForParcel(BidModel bid) {
  final shopping = bid.shopping;
  if (!shoppingEnabled() || shopping == null || !shoppingAwaitsOrder(bid)) {
    return null;
  }
  return _shopOrOrigin(_shopOf(shopping.merchantCode, const []), [
    for (final item in shopping.items) item.productUrl,
  ], bidId: bid.id);
}

/// Site à rouvrir pour les articles [items] d'une même boutique de la
/// sélection (« Reprendre chez ») : adresse de départ de la boutique dans
/// [merchants] (vitrine servie par le back) ou dans le catalogue embarqué,
/// sinon origine du premier article, sans code de boutique. `null` sans
/// article ou sans adresse sûre.
ShoppingSiteArgs? shoppingSiteArgsForSelection(
  List<ShoppingSelectionItem> items,
  List<ShoppingMerchant> merchants,
) {
  if (items.isEmpty) return null;
  return _shopOrOrigin(_shopOf(items.first.merchantCode, merchants), [
    for (final item in items) item.productUrl,
  ]);
}

/// Page d'un article à ouvrir dans l'app (« Voir l'article »), avec le colis
/// [bidId] quand il attend sa commande ; `null` si son adresse est refusée.
///
/// [merchantCode] n'est gardé que si la page est bien sur le site de cette
/// boutique ([merchants], sinon catalogue embarqué) : le bandeau du site
/// écrit le nom de la boutique au-dessus de la page, il ne doit jamais couvrir
/// un autre site. Sans lui, la page s'ouvre comme un « Autre site », sous son
/// propre hôte.
ShoppingSiteArgs? shoppingSiteArgsForItem(
  Uri productUrl, {
  String? merchantCode,
  String? bidId,
  List<ShoppingMerchant> merchants = const [],
}) {
  final page = parseShoppingSiteUrl(productUrl.toString());
  if (page == null) return null;
  final shop = _shopOf(merchantCode, merchants);
  final onShopSite =
      shop != null && shoppingIsSameSite(page.host, shop.startUrl.host);
  return ShoppingSiteArgs(
    merchantCode: onShopSite ? shop.code : null,
    startUrl: page,
    bidId: bidId,
  );
}

/// Boutique de code [code] dans [merchants], à défaut dans le catalogue
/// embarqué ; nulle pour un autre site ou un code inconnu.
ShoppingMerchant? _shopOf(String? code, List<ShoppingMerchant> merchants) =>
    code == null
    ? null
    : shoppingMerchantByCode(merchants, code) ??
          shoppingMerchantByCode(kEmbeddedShoppingMerchants, code);

/// Site de [shop], sinon origine du premier article de [productUrls].
ShoppingSiteArgs? _shopOrOrigin(
  ShoppingMerchant? shop,
  List<Uri> productUrls, {
  String? bidId,
}) {
  final site = shop == null
      ? null
      : parseShoppingSiteUrl(shop.startUrl.toString());
  if (site != null) {
    return ShoppingSiteArgs(
      merchantCode: shop!.code,
      startUrl: site,
      bidId: bidId,
    );
  }
  final origin = _firstOrigin(productUrls);
  return origin == null
      ? null
      : ShoppingSiteArgs(startUrl: origin, bidId: bidId);
}

/// Origine (`https://hôte/`) du premier lien `https` de [productUrls], même
/// choix que `shoppingMerchantUri`. Le lien ENTIER est vérifié avant d'en
/// garder l'origine : un lien à identifiants ne devient pas une adresse
/// propre.
Uri? _firstOrigin(List<Uri> productUrls) {
  for (final url in productUrls) {
    if (url.scheme != 'https' || url.host.isEmpty) continue;
    return parseShoppingSiteUrl(url.toString())?.resolve('/');
  }
  return null;
}
