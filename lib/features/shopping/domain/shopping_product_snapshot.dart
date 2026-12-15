import 'dart:convert';

import 'package:dony/features/shopping/domain/shopping_currency.dart';
import 'package:dony/features/shopping/domain/shopping_product_link.dart';
import 'package:flutter/foundation.dart';

/// Ce que la lecture d'une fiche produit retient d'un article : son nom, son
/// prix s'il est sûr, le lien `https` de l'article et celui de son image.
///
/// Rien d'autre de la page n'est gardé. [toString] ne montre ni le nom ni
/// une adresse : un article peut finir dans un journal.
@immutable
class ShoppingProductSnapshot {
  const ShoppingProductSnapshot({
    required this.name,
    required this.productUrl,
    this.priceAmount,
    this.priceCurrency,
    this.imageUrl,
  });

  /// Nom de l'article, 1 à 200 caractères, espaces regroupés.
  final String name;

  /// Prix dans ]0 ; 100 000], toujours avec [priceCurrency], ou nul.
  final double? priceAmount;

  /// Devise ISO 4217 en circulation (`kShoppingIsoCurrencies`), toujours
  /// avec [priceAmount].
  final String? priceCurrency;

  /// Lien `https` de l'article, du même site que la page, sans fragment.
  final Uri productUrl;

  /// Image `https` de l'article (sur le site ou son CDN), ou nulle.
  final Uri? imageUrl;

  @override
  String toString() =>
      'ShoppingProductSnapshot(price: ${priceAmount != null}, '
      'image: ${imageUrl != null})';
}

/// Raison d'une lecture refusée.
enum ShoppingProductReadFailure {
  /// L'adresse est celle d'un panier, d'une caisse, d'un paiement, d'une
  /// connexion ou d'un compte : le script n'a pas été lancé.
  blockedPage,

  /// L'adresse est celle de résultats de recherche, d'une liste ou d'une
  /// catégorie (`ShoppingPageRefusal.listing`) : aucun article à ajouter, le
  /// script n'a pas été lancé et rien n'est ajouté au titre de la page.
  listingPage,

  /// La page porte un champ de mot de passe ou de carte, ou un cadre de
  /// paiement : le script n'a rien lu.
  sensitivePage,

  /// La page a changé entre le contrôle de l'adresse et la lecture.
  pageChanged,

  /// Réponse absente, illisible, trop longue, en erreur ou hors délai.
  invalidResult,
}

/// Résultat d'une lecture de fiche produit.
sealed class ShoppingProductRead {
  const ShoppingProductRead();
}

/// L'article a été lu.
final class ShoppingProductFound extends ShoppingProductRead {
  const ShoppingProductFound(this.snapshot);

  final ShoppingProductSnapshot snapshot;

  @override
  String toString() => 'ShoppingProductFound($snapshot)';
}

/// La page ne donne pas le nom de l'article : il s'ajoute avec le lien réel
/// de la page ([shoppingProductLink], à défaut la page sans paramètres ni
/// fragment) et son titre.
final class ShoppingProductManual extends ShoppingProductRead {
  const ShoppingProductManual({required this.productUrl, required this.title});

  final Uri productUrl;

  /// Titre de la page, 200 caractères au plus, vide s'il manque.
  final String title;

  @override
  String toString() => 'ShoppingProductManual';
}

/// La lecture est refusée ([reason]).
final class ShoppingProductRefused extends ShoppingProductRead {
  const ShoppingProductRefused(this.reason);

  final ShoppingProductReadFailure reason;

  @override
  String toString() => 'ShoppingProductRefused(${reason.name})';
}

/// Longueur maximale de l'enveloppe rendue par le script.
const kShoppingProductEnvelopeMaxChars = 65536;

/// Longueur maximale d'un nom d'article ou d'un titre de page.
const kShoppingProductNameMaxChars = 200;

/// Longueur maximale d'un lien d'article ou d'image.
const kShoppingProductUrlMaxChars = 500;

/// Prix maximal d'un article (lu sur sa fiche ou saisi dans ses précisions).
const kShoppingItemMaxPrice = 100000;

/// Clés gardées dans un bloc JSON-LD : exactement celles du tableau `K` du
/// script (un test vérifie qu'elles ne divergent pas).
const kShoppingProductLdKeys = [
  '@type',
  '@graph',
  'name',
  'url',
  'image',
  'offers',
  'price',
  'lowPrice',
  'priceCurrency',
  'priceSpecification',
  'hasVariant',
];

/// Balises `<meta>` lues : exactement celles du tableau `M` du script (un
/// test vérifie qu'elles ne divergent pas).
const kShoppingProductMetaKeys = [
  'og:title',
  'og:url',
  'og:image',
  'og:type',
  'product:price:amount',
  'product:price:currency',
  'og:price:amount',
  'og:price:currency',
];

/// Lit l'enveloppe [raw] rendue par `kShoppingProductReaderScript` pour la
/// page [page] (adresse contrôlée avant le script) ; [title] est le titre
/// de la page, pour un article au titre de la page.
///
/// - [raw] est une chaîne JSON (iOS), une chaîne JSON encodée une seconde
///   fois (Android), ou déjà un objet ; plus de 65 536 caractères, illisible
///   ou en erreur : [ShoppingProductReadFailure.invalidResult] ;
/// - `blocked` : [ShoppingProductReadFailure.sensitivePage] ;
/// - page lue ≠ hôte et chemin de [page] :
///   [ShoppingProductReadFailure.pageChanged] ;
/// - les blocs JSON-LD sont élagués une seconde fois ici
///   ([pruneShoppingProductLd]) : une page hostile peut détourner `JSON` ou
///   `Array` et rendre autre chose que la liste blanche ;
/// - premier nœud `Product` ou `ProductGroup` (dans `@graph`, une liste ou
///   un objet) ; sans lui, repli sur les balises `og:` seulement si la page
///   se dit produit (`og:type` qui commence par `product`, ou balise de
///   prix) : l'accueil ou une catégorie (`og:type` `website`) ne devient
///   jamais un article ; aucun nom : [ShoppingProductManual] ;
/// - lien de l'article (C1, lot 2c) : le lien réel de la page ouverte
///   ([shoppingProductLink] : variante gardée, suivi et session retirés),
///   sinon le canonique, l'`url` du produit, `og:url` (chacun nettoyé de la
///   même façon), puis la page sans paramètres ; aucun lien de 500
///   caractères au plus :
///   [ShoppingProductReadFailure.invalidResult].
ShoppingProductRead parseShoppingProductEnvelope(
  Object? raw, {
  required Uri page,
  String? title,
}) {
  final envelope = _decodeEnvelope(raw);
  if (envelope == null ||
      envelope['v'] != 1 ||
      envelope['error'] == true ||
      envelope['blocked'] is! bool) {
    return const ShoppingProductRefused(
      ShoppingProductReadFailure.invalidResult,
    );
  }
  if (envelope['blocked'] == true) {
    return const ShoppingProductRefused(
      ShoppingProductReadFailure.sensitivePage,
    );
  }
  if (!_samePage(envelope['page'], page)) {
    return const ShoppingProductRefused(ShoppingProductReadFailure.pageChanged);
  }

  final rawLd = envelope['ld'];
  final ld = [
    if (rawLd is List)
      for (final block in rawLd.take(5)) pruneShoppingProductLd(block),
  ];
  final canonical = envelope['canonical'];
  final product = _findProduct(ld, 0);
  final variant = _firstVariant(product);
  // Sans nœud produit, les balises `og:` d'un accueil ou d'une catégorie
  // feraient un article fantôme (« ZARA France | Nouvelle collection ») :
  // elles ne servent que si la page se dit produit.
  final allMeta = _meta(envelope['meta']);
  final meta = product != null || _metaDescribesProduct(allMeta)
      ? allMeta
      : const <String, String>{};

  final name =
      shoppingProductCleanText(product?['name']) ??
      shoppingProductCleanText(variant?['name']) ??
      shoppingProductCleanText(meta['og:title']);
  final pageOnly = shoppingProductPageLink(page);
  final realLink = shoppingProductLink(page);
  if (name == null) {
    final manualUrl = realLink ?? pageOnly;
    if (manualUrl == null) {
      return const ShoppingProductRefused(
        ShoppingProductReadFailure.invalidResult,
      );
    }
    return ShoppingProductManual(
      productUrl: manualUrl,
      title: shoppingProductCleanText(title) ?? '',
    );
  }

  final productUrl =
      realLink ??
      _sameSiteUrl(canonical, page) ??
      _sameSiteUrl(product?['url'], page) ??
      _sameSiteUrl(meta['og:url'], page) ??
      pageOnly;
  if (productUrl == null) {
    return const ShoppingProductRefused(
      ShoppingProductReadFailure.invalidResult,
    );
  }
  final price = _price(product, variant, meta);
  final imageUrl = _image(product, variant, meta, page);
  return ShoppingProductFound(
    ShoppingProductSnapshot(
      name: name,
      priceAmount: price?.amount,
      priceCurrency: price?.currency,
      productUrl: productUrl,
      imageUrl: imageUrl,
    ),
  );
}

/// Élague un bloc JSON-LD comme le script : seules les clés de la liste
/// blanche, profondeur 6, 10 éléments par liste, chaînes de 500 caractères
/// au plus ; tout autre type (booléen) devient nul.
@visibleForTesting
Object? pruneShoppingProductLd(Object? node) => _prune(node, 0);

Object? _prune(Object? node, int depth) {
  if (depth > 6 || node == null) return null;
  if (node is String) {
    return node.length > kShoppingProductUrlMaxChars
        ? node.substring(0, kShoppingProductUrlMaxChars)
        : node;
  }
  if (node is num) return node;
  if (node is List) {
    return [for (final x in node.take(10)) _prune(x, depth + 1)];
  }
  if (node is Map) {
    return <String, Object?>{
      for (final key in kShoppingProductLdKeys)
        if (node.containsKey(key)) key: _prune(node[key], depth + 1),
    };
  }
  return null;
}

/// Texte affichable tiré de [value], comme le nettoie le back :
/// - entités `&amp; &quot; &apos; &lt; &gt; &nbsp;` et références
///   numériques décimales ou hexadécimales (`&#039;`, `&#x27;`) décodées en
///   une seule passe (`&amp;lt;` reste `&lt;`) ; une référence impossible
///   (substitut, hors Unicode, nul) reste telle quelle ;
/// - caractères de format et de sens d'écriture retirés (`Cf` : U+200B à
///   U+200F, U+202A à U+202E, U+2066 à U+2069, U+FEFF…), espaces regroupés,
///   caractères de contrôle retirés ;
/// - [max] caractères au plus.
///
/// Nul s'il ne reste rien, ou si [value] n'est pas une chaîne.
String? shoppingProductCleanText(
  Object? value, {
  int max = kShoppingProductNameMaxChars,
}) {
  if (value is! String) return null;
  final decoded = value.replaceAllMapped(_entity, _decodeEntity);
  var text = decoded
      .replaceAll(_formatChars, '')
      .replaceAll(_spaces, ' ')
      .replaceAll(_controlChars, '')
      .replaceAll(_spaces, ' ')
      .trim();
  if (text.isEmpty) return null;
  if (text.length > max) {
    text = text.substring(0, max);
    // Ne jamais couper une paire de substitution en deux.
    final last = text.codeUnitAt(text.length - 1);
    if (last >= 0xD800 && last <= 0xDBFF) {
      text = text.substring(0, text.length - 1);
    }
    text = text.trimRight();
  }
  return text.isEmpty ? null : text;
}

final _entity = RegExp(
  r'&(?:(amp|quot|apos|lt|gt|nbsp)|#([0-9]{1,7})|#[xX]([0-9a-fA-F]{1,6}));',
);
const _namedEntities = {
  'amp': '&',
  'quot': '"',
  'apos': "'",
  'lt': '<',
  'gt': '>',
  'nbsp': ' ',
};
final _formatChars = RegExp(r'\p{Cf}', unicode: true);
final _controlChars = RegExp(r'\p{Cc}', unicode: true);
final _spaces = RegExp(r'\s+');

String _decodeEntity(Match m) {
  final named = m.group(1);
  if (named != null) return _namedEntities[named]!;
  final decimal = m.group(2);
  final code = decimal != null
      ? int.parse(decimal)
      : int.parse(m.group(3)!, radix: 16);
  final valid =
      code > 0 && code <= 0x10FFFF && (code < 0xD800 || code > 0xDFFF);
  return valid ? String.fromCharCode(code) : m.group(0)!;
}

/// Les balises `og:` décrivent-elles un article : `og:type` qui commence
/// par `product` (`product`, `product.item`, sans casse), ou une balise de
/// prix (`product:price:amount`, `og:price:amount`) ?
bool _metaDescribesProduct(Map<String, String> meta) =>
    (meta['og:type']?.trim().toLowerCase().startsWith('product') ?? false) ||
    meta.containsKey('product:price:amount') ||
    meta.containsKey('og:price:amount');

/// Enveloppe décodée, ou nulle (illisible, trop longue, pas un objet).
Map<String, Object?>? _decodeEnvelope(Object? raw) {
  Object? value = raw;
  if (value is String) {
    // Android ré-encode la chaîne rendue : la première lecture donne une
    // chaîne, la seconde l'enveloppe. La borne porte sur l'enveloppe.
    if (value.length > 2 * kShoppingProductEnvelopeMaxChars + 2) return null;
    final first = _tryJson(value);
    if (first is String) {
      if (first.length > kShoppingProductEnvelopeMaxChars) return null;
      value = _tryJson(first);
    } else {
      if (value.length > kShoppingProductEnvelopeMaxChars) return null;
      value = first;
    }
  } else if (value is Map) {
    final encoded = _tryEncode(value);
    if (encoded == null || encoded.length > kShoppingProductEnvelopeMaxChars) {
      return null;
    }
  }
  if (value is! Map) return null;
  return {
    for (final entry in value.entries)
      if (entry.key is String) entry.key as String: entry.value,
  };
}

Object? _tryJson(String text) {
  try {
    return jsonDecode(text);
  } catch (_) {
    return null;
  }
}

String? _tryEncode(Object value) {
  try {
    return jsonEncode(value);
  } catch (_) {
    return null;
  }
}

/// La page lue par le script est-elle [page] (même hôte, port et chemin) ?
bool _samePage(Object? reported, Uri page) {
  if (reported is! String) return false;
  final seen = Uri.tryParse(reported);
  if (seen == null ||
      seen.scheme.toLowerCase() != 'https' ||
      seen.host.toLowerCase() != page.host.toLowerCase() ||
      seen.port != page.port) {
    return false;
  }
  return _comparablePath(seen) == _comparablePath(page);
}

/// Chemin décodé, `/` pour un chemin vide.
String _comparablePath(Uri url) {
  final path = url.path.isEmpty ? '/' : url.path;
  try {
    return Uri.decodeFull(path);
  } catch (_) {
    return path;
  }
}

/// [page] sans identifiant, paramètres ni fragment (où vivent les jetons de
/// session), ni paramètres de chemin `;xxx` ([shoppingPathWithoutParams]) :
/// schéma `https`, hôte, port explicite et chemin ; nul au-delà
/// de 500 caractères (jamais un lien plus long dans un article). Sert aussi
/// au lien d'un article au titre de la page (`ShoppingProductReader
/// .manualPrefill`).
Uri? shoppingProductPageLink(Uri page) {
  if (shoppingPathHasSensitiveSegment(page.path)) return null;
  final link = Uri(
    scheme: 'https',
    host: page.host,
    port: page.hasPort ? page.port : null,
    path: shoppingPathWithoutParams(page.path),
  );
  return link.toString().length > kShoppingProductUrlMaxChars ? null : link;
}

/// Balises `<meta>` connues, en chaînes de 500 caractères au plus.
Map<String, String> _meta(Object? raw) {
  if (raw is! Map) return const {};
  return {
    for (final key in kShoppingProductMetaKeys)
      if (raw[key] is String && (raw[key] as String).trim().isNotEmpty)
        key: _bounded(raw[key] as String),
  };
}

String _bounded(String text) => text.length > kShoppingProductUrlMaxChars
    ? text.substring(0, kShoppingProductUrlMaxChars)
    : text;

/// Premier nœud `Product` ou `ProductGroup` de [node] : un objet, une liste,
/// ou le `@graph` d'un objet.
Map<String, Object?>? _findProduct(Object? node, int depth) {
  if (depth > 8) return null;
  if (node is List) {
    for (final child in node) {
      final found = _findProduct(child, depth + 1);
      if (found != null) return found;
    }
    return null;
  }
  if (node is Map<String, Object?>) {
    if (_isProductType(node['@type'])) return node;
    final graph = node['@graph'];
    if (graph != null) return _findProduct(graph, depth + 1);
  }
  return null;
}

bool _isProductType(Object? type) {
  if (type is List) return type.any(_isProductType);
  if (type is! String) return false;
  var name = type.trim();
  for (final prefix in ['https://schema.org/', 'http://schema.org/']) {
    if (name.startsWith(prefix)) name = name.substring(prefix.length);
  }
  if (name.startsWith('schema:')) name = name.substring('schema:'.length);
  return name == 'Product' || name == 'ProductGroup';
}

/// Première variante (`hasVariant`) d'un `ProductGroup`.
Map<String, Object?>? _firstVariant(Map<String, Object?>? product) {
  final variants = product?['hasVariant'];
  if (variants is List) {
    for (final v in variants) {
      if (v is Map<String, Object?>) return v;
    }
  }
  if (variants is Map<String, Object?>) return variants;
  return null;
}

/// Prix et devise : `offers` du produit, puis de sa première variante, puis
/// `product:price:*` et `og:price:*`. Un prix hors ]0 ; 100 000] ou sans
/// devise ISO 4217 en circulation ([shoppingIsoCurrency]) n'est pas retenu.
({double amount, String currency})? _price(
  Map<String, Object?>? product,
  Map<String, Object?>? variant,
  Map<String, String> meta,
) {
  final fallbackCurrency =
      meta['product:price:currency'] ?? meta['og:price:currency'];
  for (final holder in [product, variant]) {
    for (final offer in _offers(holder?['offers'])) {
      final spec = _firstMap(offer['priceSpecification']);
      final amount =
          _amount(offer['price']) ??
          _amount(offer['lowPrice']) ??
          _amount(spec?['price']);
      final currency =
          _currency(offer['priceCurrency']) ??
          _currency(spec?['priceCurrency']) ??
          _currency(fallbackCurrency);
      if (amount != null && currency != null) {
        return (amount: amount, currency: currency);
      }
    }
  }
  for (final (amountKey, currencyKey) in [
    ('product:price:amount', 'product:price:currency'),
    ('og:price:amount', 'og:price:currency'),
  ]) {
    final amount = _amount(meta[amountKey]);
    final currency =
        _currency(meta[currencyKey]) ?? _currency(fallbackCurrency);
    if (amount != null && currency != null) {
      return (amount: amount, currency: currency);
    }
  }
  return null;
}

/// Offres d'un produit : un objet ou une liste d'objets.
List<Map<String, Object?>> _offers(Object? offers) => [
  if (offers is Map<String, Object?>) offers,
  if (offers is List)
    for (final o in offers)
      if (o is Map<String, Object?>) o,
];

Map<String, Object?>? _firstMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is List) {
    for (final v in value) {
      if (v is Map<String, Object?>) return v;
    }
  }
  return null;
}

/// Devise ISO 4217 en circulation ([shoppingIsoCurrency]) : `RMB`, `NTD`,
/// `GBX` ou une valeur forgée par la page ne font pas un prix.
String? _currency(Object? value) => shoppingIsoCurrency(value);

/// Montant lu dans [value] : un nombre, ou une chaîne comme « 39.95 »,
/// « 1.299,00 », « 1,299.00 » ou « 1 299,00 € ». Le dernier séparateur est
/// décimal s'il est suivi d'un ou deux chiffres, de milliers sinon. Hors
/// ]0 ; 100 000] : nul.
double? _amount(Object? value) {
  double? amount;
  if (value is num) {
    amount = value.toDouble();
  } else if (value is String) {
    amount = _parseAmount(value);
  }
  if (amount == null ||
      !amount.isFinite ||
      amount <= 0 ||
      amount > kShoppingItemMaxPrice) {
    return null;
  }
  return amount;
}

final _amountBody = RegExp(r'^\d[\d.,]*$');

double? _parseAmount(String text) {
  if (text.contains('-')) return null;
  // `\s` couvre aussi les espaces insécables (U+00A0, U+202F).
  var body = text.replaceAll(_spaces, '');
  // Symbole ou code de devise avant ou après le nombre.
  body = body.replaceAll(RegExp(r'^[^\d]+|[^\d]+$'), '');
  if (body.isEmpty || !_amountBody.hasMatch(body)) return null;
  final last = body.lastIndexOf(RegExp('[.,]'));
  String normalized;
  if (last < 0) {
    normalized = body;
  } else {
    final decimals = body.length - last - 1;
    final integer = body.substring(0, last).replaceAll(RegExp('[.,]'), '');
    if (decimals == 1 || decimals == 2) {
      normalized = '$integer.${body.substring(last + 1)}';
    } else {
      normalized = body.replaceAll(RegExp('[.,]'), '');
    }
  }
  return double.tryParse(normalized);
}

/// Lien `https` de l'article tiré de [candidate], résolu sur [page] : sans
/// identifiant, 500 caractères au plus, du même hôte que la page ou d'un
/// sous-domaine de l'un ou l'autre ([shoppingHostsRelated] : jamais un
/// suffixe public comme `com` ou `co.uk`) ; nettoyé comme le lien réel
/// ([shoppingProductLink] : variante gardée, suivi et session retirés,
/// fragment retiré). Le lien part chez le voyageur : un `og:url` avec
/// `?utm_source=…&sessionid=…` ne garde aucun des deux.
Uri? _sameSiteUrl(Object? candidate, Uri page) {
  final url = _httpsUrl(candidate, page);
  if (url == null || !shoppingHostsRelated(url.host, page.host)) return null;
  return shoppingProductLink(url);
}

/// Premiers libellés des suffixes publics à deux libellés courants
/// (`co.uk`, `com.br`, `gouv.fr`…), suivis d'un pays sur deux lettres.
const _publicSecondLevels = {
  'ac',
  'co',
  'com',
  'edu',
  'go',
  'gob',
  'gouv',
  'gov',
  'ltd',
  'mil',
  'ne',
  'net',
  'nic',
  'or',
  'org',
  'plc',
  'sch',
};

/// Hébergeurs partagés : chaque sous-domaine est un marchand (ou un
/// inconnu) distinct, jamais le même site que son voisin.
const Set<String> kShoppingSharedHostingDomains = {
  'myshopify.com',
  'wixsite.com',
  'github.io',
  'netlify.app',
  'vercel.app',
  'square.site',
  'blogspot.com',
  'webflow.io',
  'pages.dev',
  'herokuapp.com',
};

/// [host] peut-il être le domaine « parent » d'un autre : au moins deux
/// libellés non vides, pas un suffixe public à deux libellés
/// (`co.uk`, `com.br` : premier libellé de [_publicSecondLevels] suivi d'un
/// pays sur deux lettres), ni un hébergeur partagé
/// ([kShoppingSharedHostingDomains]). `com`, `co.uk` ou `myshopify.com` ne
/// rapprochent jamais deux sites.
bool _isParentDomain(String host) {
  if (kShoppingSharedHostingDomains.contains(host)) return false;
  final labels = host.split('.');
  if (labels.length < 2 || labels.any((l) => l.isEmpty)) return false;
  return !(labels.length == 2 &&
      labels.last.length == 2 &&
      _publicSecondLevels.contains(labels.first));
}

/// Les hôtes [a] et [b] sont-ils le même site : même hôte (sans casse), ou
/// l'un sous-domaine de l'autre, le parent ayant au moins deux libellés sans
/// être un suffixe public (`www.zara.com` et `zara.com` oui ; `zara.com` et
/// `com`, `amazon.co.uk` et `co.uk` non).
bool shoppingHostsRelated(String a, String b) {
  final x = a.toLowerCase();
  final y = b.toLowerCase();
  if (x.isEmpty || y.isEmpty) return false;
  if (x == y) return true;
  return (x.endsWith('.$y') && _isParentDomain(y)) ||
      (y.endsWith('.$x') && _isParentDomain(x));
}

/// La page d'hôte [host] est-elle sur le site [siteHost] ouvert dans l'app :
/// [shoppingHostsRelated], ou sous-domaine du domaine parent de [siteHost]
/// (`m.shein.com` sur le site `fr.shein.com`, `www.zara.com` sur
/// `shop.zara.com`) quand ce parent n'est pas un suffixe public.
///
/// Jamais d'élargissement au parent quand c'est un hébergeur partagé
/// ([kShoppingSharedHostingDomains]) : `attaque.myshopify.com` n'est pas
/// `maboutique.myshopify.com`.
bool shoppingIsSameSite(String host, String siteHost) {
  if (shoppingHostsRelated(host, siteHost)) return true;
  final site = siteHost.toLowerCase();
  final dot = site.indexOf('.');
  if (dot < 0) return false;
  final parent = site.substring(dot + 1);
  return _isParentDomain(parent) &&
      shoppingHostsRelated(host.toLowerCase(), parent);
}

/// La page d'hôte [host] est-elle sur le site [siteHost] ouvert dans l'app ?
/// Boutique de la vitrine ([vitrine]) : son domaine entier
/// ([shoppingIsSameSite]). « Autre site » : même hôte ou sous-domaine de
/// l'un ou l'autre seulement ([shoppingHostsRelated]), jamais un voisin sous
/// le même domaine parent. Sert à la ligne au cadenas du site et au
/// rangement d'un article dans « Ma sélection ».
bool shoppingIsOnOpenSite(
  String host,
  String siteHost, {
  required bool vitrine,
}) => vitrine
    ? shoppingIsSameSite(host, siteHost)
    : shoppingHostsRelated(host, siteHost);

/// Image de l'article : `image` du produit (chaîne, liste, `ImageObject`),
/// puis de sa première variante, puis `og:image`.
Uri? _image(
  Map<String, Object?>? product,
  Map<String, Object?>? variant,
  Map<String, String> meta,
  Uri page,
) {
  for (final candidate in [
    ..._imageCandidates(product?['image']),
    ..._imageCandidates(variant?['image']),
    meta['og:image'],
  ]) {
    final url = _httpsUrl(candidate, page);
    if (url != null) return url;
  }
  return null;
}

Iterable<Object?> _imageCandidates(Object? image) sync* {
  if (image is String) {
    yield image;
  } else if (image is Map) {
    yield image['url'];
  } else if (image is List) {
    for (final entry in image) {
      yield* _imageCandidates(entry);
    }
  }
}

/// [candidate] résolu sur [page] (lien relatif, `//cdn…`) s'il est en
/// `https`, avec un hôte, sans identifiant, sans espace et de 500
/// caractères au plus ; sans fragment.
Uri? _httpsUrl(Object? candidate, Uri page) {
  if (candidate is! String) return null;
  final text = candidate.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final Uri resolved;
  try {
    resolved = page.resolve(text);
  } catch (_) {
    return null;
  }
  if (resolved.scheme.toLowerCase() != 'https' ||
      resolved.host.isEmpty ||
      resolved.userInfo.isNotEmpty) {
    return null;
  }
  final clean = resolved.hasFragment ? resolved.removeFragment() : resolved;
  if (clean.toString().length > kShoppingProductUrlMaxChars) return null;
  return clean;
}
