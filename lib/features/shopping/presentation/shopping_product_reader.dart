import 'dart:async';

import 'package:dony/features/shopping/domain/shopping_product_link.dart';
import 'package:dony/features/shopping/domain/shopping_product_page.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';

/// Seul script que l'app lance dans la page d'un marchand (décision D1 du
/// propriétaire, écart assumé à la règle « aucun script » du lot 2), au tap
/// sur « Ajouter à ma sélection » seulement, par
/// `ShoppingSiteController.runReaderScript`. Copie exacte du plan : ne pas
/// le modifier sans relire la spec (`2026-12-14-shopping-selection-
/// discussion-design.md`, D1 et C1).
///
/// Il ne fait que lire, et ne rend qu'une enveloppe fermée
/// `{v, blocked, page, ld, meta, canonical}` :
/// - `blocked` si la page porte un champ de mot de passe ou de carte, ou un
///   cadre de paiement : rien d'autre n'est lu ;
/// - `page` : protocole, hôte et chemin, jamais les paramètres ;
/// - `ld` : au plus 5 blocs JSON-LD qui contiennent « Product », réduits aux
///   clés de la liste blanche (aucune description, aucun avis) ;
/// - `meta` : 8 balises nommées ; `canonical` : le lien canonique ;
/// - 65 536 caractères au plus.
///
/// Aucun canal JavaScript, aucune requête, aucun cookie, aucun champ saisi.
/// Le choix des valeurs se fait en Dart ([parseShoppingProductEnvelope]),
/// qui réapplique la liste blanche.
const String kShoppingProductReaderScript = r'''
(function(){try{var S='input[type=password],input[autocomplete^="cc-"],input[name*="card" i],input[name*="cvc" i],input[name*="iban" i],iframe[src*="stripe"],iframe[src*="adyen"],iframe[src*="braintree"],iframe[src*="paypal"],iframe[src*="checkout"]';
var page=location.protocol+'//'+location.host+location.pathname;
if(document.querySelector(S))return JSON.stringify({v:1,blocked:true,page:page});
var K=['@type','@graph','name','url','image','offers','price','lowPrice','priceCurrency','priceSpecification','hasVariant'];
function p(n,d){if(d>6||n==null)return null;if(typeof n==='string')return n.slice(0,500);if(typeof n==='number')return n;
if(Array.isArray(n))return n.slice(0,10).map(function(x){return p(x,d+1);});
if(typeof n==='object'){var o={};K.forEach(function(k){if(k in n)o[k]=p(n[k],d+1);});return o;}return null;}
var ld=[];document.querySelectorAll('script[type="application/ld+json"]').forEach(function(s){if(ld.length>=5)return;
var t=s.textContent||'';if(t.length>200000||t.indexOf('Product')<0)return;try{ld.push(p(JSON.parse(t),0));}catch(e){}});
var M=['og:title','og:url','og:image','og:type','product:price:amount','product:price:currency','og:price:amount','og:price:currency'],meta={};
M.forEach(function(k){var m=document.querySelector('meta[property="'+k+'"],meta[name="'+k+'"]');if(m&&m.content)meta[k]=String(m.content).slice(0,500);});
var c=document.querySelector('link[rel="canonical"]');
var out=JSON.stringify({v:1,blocked:false,page:page,ld:ld,meta:meta,canonical:c&&c.href?String(c.href).slice(0,500):null});
return out.length>65536?JSON.stringify({v:1,blocked:false,page:page,ld:[],meta:meta,canonical:null}):out;
}catch(e){return JSON.stringify({v:1,error:true});}})();''';

/// Lit la fiche produit affichée dans le site d'un marchand.
///
/// L'adresse de la page est contrôlée AVANT le script
/// ([shoppingPageRefusal]) : sur un panier, une caisse, un paiement, une
/// connexion ou un compte, ou sur des résultats de recherche, une liste ou
/// une catégorie, aucun script n'est lancé. Le script
/// est lancé une fois, avec un délai de [timeout] ; toute erreur donne
/// [ShoppingProductReadFailure.invalidResult]. Le titre de la page n'est lu
/// que si la fiche ne donne pas de nom (article au titre de la page).
class ShoppingProductReader {
  ShoppingProductReader({
    required Future<Object> Function(String script) runScript,
    required Future<Uri?> Function() currentUrl,
    required Future<String?> Function() title,
  }) : _runScript = runScript,
       _currentUrl = currentUrl,
       _title = title;

  /// Délai laissé au script ; au-delà, la lecture est abandonnée.
  static const timeout = Duration(seconds: 3);

  final Future<Object> Function(String script) _runScript;
  final Future<Uri?> Function() _currentUrl;
  final Future<String?> Function() _title;

  Future<ShoppingProductRead> read() async {
    final Uri? page;
    try {
      page = await _currentUrl();
    } catch (_) {
      return const ShoppingProductRefused(
        ShoppingProductReadFailure.invalidResult,
      );
    }
    if (page == null) {
      return const ShoppingProductRefused(
        ShoppingProductReadFailure.invalidResult,
      );
    }
    switch (shoppingPageRefusal(page)) {
      case ShoppingPageRefusal.sensitive:
        return const ShoppingProductRefused(
          ShoppingProductReadFailure.blockedPage,
        );
      // Résultats de recherche, liste, catégorie : pas un article (E1).
      case ShoppingPageRefusal.listing:
        return const ShoppingProductRefused(
          ShoppingProductReadFailure.listingPage,
        );
      case null:
        break;
    }
    final Object raw;
    try {
      raw = await _runScript(kShoppingProductReaderScript).timeout(timeout);
    } catch (_) {
      return const ShoppingProductRefused(
        ShoppingProductReadFailure.invalidResult,
      );
    }
    final read = parseShoppingProductEnvelope(raw, page: page);
    if (read is! ShoppingProductManual) return read;
    return ShoppingProductManual(
      productUrl: read.productUrl,
      title: shoppingProductCleanText(await _readTitle()) ?? '',
    );
  }

  /// Lien et titre de la page affichée, pour ajouter l'article au titre de
  /// la page après une lecture refusée (cadre de paiement, réponse illisible) : lien
  /// réel ([shoppingProductLink] : variante gardée, suivi et session
  /// retirés), à défaut la page sans paramètres ni fragment
  /// ([shoppingProductPageLink]), titre
  /// nettoyé (vide s'il manque). Aucun script : l'adresse et le titre
  /// viennent de la WebView. Nul si l'adresse ne se lit pas, n'est pas en
  /// `https` ou est celle d'un panier, d'une caisse, d'un paiement, d'une
  /// connexion, d'un compte ou d'une liste ([isShoppingProductPageReadable]).
  Future<ShoppingProductManual?> manualPrefill() async {
    final Uri? page;
    try {
      page = await _currentUrl();
    } catch (_) {
      return null;
    }
    if (page == null ||
        page.scheme != 'https' ||
        page.host.isEmpty ||
        !isShoppingProductPageReadable(page)) {
      return null;
    }
    final link = shoppingProductLink(page) ?? shoppingProductPageLink(page);
    if (link == null) return null;
    return ShoppingProductManual(
      productUrl: link,
      title: shoppingProductCleanText(await _readTitle()) ?? '',
    );
  }

  Future<String?> _readTitle() async {
    try {
      return await _title().timeout(timeout);
    } catch (_) {
      return null;
    }
  }
}
