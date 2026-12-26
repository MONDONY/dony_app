/// Pages où le lecteur de fiche produit (`ShoppingProductReader`) a le
/// droit de lancer son script : tout sauf un panier, une caisse, un
/// paiement, une connexion ou un compte (décision D1 du propriétaire).
///
/// Le contrôle porte sur l'adresse seule, AVANT le script : sur une page
/// refusée, rien n'est lancé dans la page. Le script, lui, refuse encore une
/// page qui porte un champ de mot de passe ou de carte, ou un cadre de
/// paiement (`blocked`).
library;

/// Débuts d'hôte refusés (`secure.asos.com`, `checkout.shopify.com`…).
const _refusedHostPrefixes = [
  'secure.',
  'checkout.',
  'pay.',
  'payment.',
  'login.',
  'account.',
  'accounts.',
  'auth.',
];

/// Segments de chemin refusés, comparés entiers et en minuscules : un
/// segment `tote-bag` n'est pas `bag`.
const _refusedSegments = {
  'cart',
  'panier',
  'basket',
  'bag',
  'warenkorb',
  'checkout',
  'caisse',
  'payment',
  'paiement',
  'pay',
  'buy',
  'order',
  'orders',
  'commande',
  'commandes',
  'login',
  'signin',
  'sign-in',
  'connexion',
  'register',
  'inscription',
  'account',
  'accounts',
  'compte',
  'myaccount',
  'my-account',
  'mon-compte',
  'profile',
  'profil',
  'wallet',
  'ap',
  'auth',
  'user',
  'users',
  'logon',
  'identity',
  'your-account',
  'youraccount',
  // Amazon range ses pages de compte sous `/gp/css/` (`order-history`,
  // `homepage.html`) : aucune fiche produit n'y vit.
  'css',
  // Mot de passe, réinitialisation, vérification, espace client : jamais une
  // fiche produit, et le lien qu'on y lit porte souvent un jeton.
  'password',
  'reset',
  'reset-password',
  'forgot',
  'forgot-password',
  'mot-de-passe',
  'motdepasse',
  'verify',
  'verification',
  'activate',
  'activation',
  'confirm',
  'confirmation',
  '2fa',
  'otp',
  'mfa',
  'security',
  'securite',
  'customer',
  'customers',
  'client',
  'espace-client',
  'confirm-email',
  'confirm-account',
  'activate-account',
  'email-confirmation',
};

/// Débuts de segment refusés, quelle que soit la suite (`checkoutv2`,
/// `SignIn`, `login-form`, `account-settings`, `password-change`…).
const _refusedSegmentPrefixes = [
  'account',
  'checkout',
  'signin',
  'login',
  'payment',
  'paiement',
  // Seulement en préfixe : `verify-email`, `reset-password-token`,
  // `password-change`, `forgot_password`. Pas de préfixe plus large
  // (`confirm`, `client`, `security`…) : `confirmed-dress` ou `clientele-bag`
  // sont des noms de produit.
  'password',
  'reset',
  'verify',
  'forgot',
  'mot-de-passe',
  'motdepasse',
  'confirm-',
  'activate-',
  'activation-',
  'verification-',
  'reset-',
];

// ── Page de paiement ────────────────────────────────────────────────────────

/// Débuts d'hôte d'une page de paiement.
const _paymentHostPrefixes = ['secure.', 'checkout.', 'pay.', 'payment.'];

/// Segments d'une page de paiement, comparés entiers (avec ou sans
/// extension) : `checkout-shirt` est un article. `checkouts` : Shopify ;
/// `commande`, `commander` : WooCommerce et PrestaShop en français.
const _paymentSegments = {
  'checkout',
  'checkouts',
  'caisse',
  'payment',
  'paiement',
  'buy',
  'commande',
  'commander',
};

/// Panier : pas encore la caisse, même sous `/checkout/cart/` (Magento). Seul
/// le dernier segment compte : `/cart/checkout` est la caisse.
const _cartSegments = {'cart', 'panier', 'basket', 'bag', 'warenkorb'};

/// Connexion ou compte : jamais une page de paiement, même sur un hôte
/// `secure.` (la connexion d'ASOS) ou sous une commande passée
/// (`/mon-compte/commande/123`).
const _accountSegments = {
  'login',
  'signin',
  'sign-in',
  'connexion',
  'identity',
  'register',
  'inscription',
  'account',
  'myaccount',
  'my-account',
  'mon-compte',
  'compte',
  'user',
  'users',
  'logon',
};

/// Débuts de segment d'une connexion (`authentification`, `login-form`,
/// `mot-de-passe-oublie`).
const _accountSegmentPrefixes = [
  'auth',
  'login',
  'signin',
  'password',
  'mot-de-passe',
  'motdepasse',
];

/// Caisse d'une boutique de la vitrine que les règles générales manquent,
/// adresses relevées dans l'app le 23/12, limitée à son hôte :
/// - Zara : `/fr/fr/shop/<numéro de commande>/user/personal-data`, atteinte
///   sans compte, sans aucun mot de paiement ; son panier est `/shop/cart` ;
/// - Amazon : `/checkout/entry/cart` ouvre la caisse, malgré son nom.
bool _isShopPaymentPage(String host, List<String> segments) {
  if (_isHost(host, 'zara.com')) {
    final order = segments.indexOf('shop') + 1;
    return order > 0 &&
        order < segments.length &&
        _onlyDigits.hasMatch(segments[order]);
  }
  return _amazonHost.hasMatch(host) && segments.contains('checkout');
}

final _onlyDigits = RegExp(r'^\d+$');
final _amazonHost = RegExp(r'(^|\.)amazon\.[a-z.]+$');

/// [page] est-elle la caisse d'un marchand (choix de la livraison ou
/// paiement) ? Ni le panier, ni la connexion, ni le compte.
///
/// L'adresse seule le dit : une boutique dont l'adresse ne change pas au
/// paiement n'est pas reconnue.
bool isShoppingPaymentPage(Uri page) {
  if (page.scheme.toLowerCase() != 'https' || page.host.isEmpty) return false;
  final segments = [
    for (final raw in page.pathSegments)
      if (raw.isNotEmpty) _stem(raw.toLowerCase()),
  ];
  final host = page.host.toLowerCase();
  // Avant les mots de compte : la caisse de Zara passe par `/user/`.
  if (_isShopPaymentPage(host, segments)) return true;
  if (segments.any(
    (s) =>
        _accountSegments.contains(s) ||
        _accountSegmentPrefixes.any(s.startsWith),
  )) {
    return false;
  }
  final last = segments.where((s) => s != 'index').lastOrNull;
  if (_cartSegments.contains(last)) return false;
  return _paymentHostPrefixes.any(host.startsWith) ||
      segments.any(_paymentSegments.contains);
}

/// `order` ouvre une page de commandes seulement s'il est seul ou suivi de
/// `-`, `_`, `.` ou `s` (`order`, `order-history`, `order_detail`,
/// `order.html`, `orders`, `orderstatus`) : `ordinateur-portable`,
/// `orderly-dress`, `reorder` restent lisibles.
const _orderPrefix = 'order';
const _orderBoundaries = {'-', '_', '.', 's'};

bool _isOrderSegment(String segment) {
  if (!segment.startsWith(_orderPrefix)) return false;
  if (segment.length == _orderPrefix.length) return true;
  return _orderBoundaries.contains(segment[_orderPrefix.length]);
}

/// Pourquoi « Ajouter » ne lit pas une page.
enum ShoppingPageRefusal {
  /// Panier, caisse, paiement, connexion ou compte : jamais lue (D1).
  sensitive,

  /// Résultats de recherche, liste, catégorie ou accueil du site : aucun
  /// article à ajouter (recette du 15/12, E1 : la page de recherche de Zara
  /// devenait un article « Moteur de recherche | ZARA France », sans prix ;
  /// recette du 17/12, FICHE-09 : son accueil devenait « ZARA France |
  /// Nouvelle Collection en ligne »).
  listing,
}

/// Le lecteur de fiche produit peut-il lire [page] ?
///
/// Faux pour une page sensible ou une page de liste
/// ([shoppingPageRefusal]).
bool isShoppingProductPageReadable(Uri page) =>
    shoppingPageRefusal(page) == null;

/// Raison pour laquelle [page] n'est pas lue, nulle si elle peut l'être.
///
/// [ShoppingPageRefusal.sensitive], contrôlé d'abord : la page n'est pas en
/// `https` avec un hôte et sans identifiant, l'hôte commence par un préfixe
/// sensible (`secure.`, `checkout.`, `pay.`, `payment.`, `login.`,
/// `account.`, `accounts.`, `auth.`), ou un segment du chemin (en
/// minuscules) est un mot refusé (comparé entier : `tote-bag` n'est pas
/// `bag`), commence par `account`, `checkout`, `signin`, `login`, `payment`,
/// `paiement`, `password`, `reset`, `verify`, `forgot`, `mot-de-passe`,
/// `motdepasse`, `confirm-`, `activate-`, `activation-` ou `verification-`,
/// ou est un segment de commandes (`order` seul ou suivi de `-`, `_`, `.` ou
/// `s`). Un segment suivi d'une extension (`cart.html`) est comparé aussi
/// sans elle.
///
/// [ShoppingPageRefusal.listing] ensuite : [isShoppingListingPage] ou
/// [isShoppingHomePage].
ShoppingPageRefusal? shoppingPageRefusal(Uri page) {
  // Une caisse n'est jamais lue, y compris celles que seule la règle de
  // l'alerte connaît ([isShoppingPaymentPage]).
  if (_isSensitivePage(page) || isShoppingPaymentPage(page)) {
    return ShoppingPageRefusal.sensitive;
  }
  if (isShoppingListingPage(page) || isShoppingHomePage(page)) {
    return ShoppingPageRefusal.listing;
  }
  return null;
}

bool _isSensitivePage(Uri page) {
  if (page.scheme.toLowerCase() != 'https' ||
      page.host.isEmpty ||
      page.userInfo.isNotEmpty) {
    return true;
  }
  final host = page.host.toLowerCase();
  for (final prefix in _refusedHostPrefixes) {
    if (host.startsWith(prefix)) return true;
  }
  // Panier d'Amazon sur téléphone ; sa fiche mobile est `/gp/aw/d/…`.
  if (_amazonHost.hasMatch(host) &&
      '${page.path.toLowerCase()}/'.startsWith('/gp/aw/c/')) {
    return true;
  }
  for (final raw in page.pathSegments) {
    final segment = raw.toLowerCase();
    if (segment.isEmpty) continue;
    final stem = _stem(segment);
    if (_refusedSegments.contains(segment) || _refusedSegments.contains(stem)) {
      return true;
    }
    for (final prefix in _refusedSegmentPrefixes) {
      if (segment.startsWith(prefix)) return true;
    }
    if (_isOrderSegment(segment)) return true;
  }
  return false;
}

/// Segment sans son extension (`search-results.html` → `search-results`).
String _stem(String segment) {
  final dot = segment.indexOf('.');
  return dot > 0 ? segment.substring(0, dot) : segment;
}

// ── Pages de liste (E1) ─────────────────────────────────────────────────────

/// Segments d'une fiche produit, comparés entiers (avec ou sans extension) :
/// leur présence l'emporte sur tout indice de liste. Une fiche trouvée par la
/// recherche du site garde ses paramètres de recherche (`/dp/…?keywords=`,
/// `/collections/robes/products/…`) et reste lisible.
const _productSegments = {
  'dp',
  'gp',
  'product',
  'products',
  'produit',
  'produits',
  'item',
  'itm',
  'prd',
  'p',
  'pd',
  'goods',
  'productpage',
};

/// Noms de fiche des boutiques de la vitrine : Shein `-p-123`, Zara
/// `-p07827777`, Temu `-g-6010…`, AliExpress `1005005….html`.
final _productNamePatterns = [
  RegExp(r'-p-?\d{3,}'),
  RegExp(r'-g-\d{3,}'),
  RegExp(r'^\d{6,}\.html?$'),
];

/// Paramètres qui désignent un article (`goods.html?goods_id=` de Temu).
const _productQueryKeys = {'goods_id', 'product_id', 'productid'};

/// Segments de résultats de recherche, de liste ou de catégorie, comparés
/// entiers (avec ou sans extension) : `robe-collection-ete` n'est pas
/// `collection`.
const _listingSegments = {
  'search',
  'recherche',
  'search-results',
  'search_results',
  'search-result',
  'search_result',
  'searchresults',
  'catalogsearch',
  'pdsearch',
  'catalogue',
  'catalog',
  'category',
  'categorie',
  'categories',
  'collection',
  'collections',
  'wholesale',
};

/// Paramètres d'une recherche (`?searchTerm=`, `?q=`, `?k=`…), en minuscules.
/// Pas `search_query` : PrestaShop le garde sur une fiche ouverte depuis sa
/// recherche (`/fr/robes/123-robe-fleurie.html?search_query=robe`), et sa
/// page de résultats est déjà reconnue par son segment (`recherche`,
/// `search`).
const _listingQueryKeys = {
  'searchterm',
  'search_term',
  'q',
  'query',
  'keyword',
  'keywords',
  'k',
  'search',
  'searchquery',
  'searchtext',
  'search_key',
};

/// Nom de page qui finit par un identifiant (`-q11.html`, `-ab12.html`) :
/// une fiche probable, qui garde ses paramètres de recherche.
final _numberedPage = RegExp(r'\d{2,}[a-z0-9]*\.html?$');

bool _isHost(String host, String domain) =>
    host == domain || host.endsWith('.$domain');

/// Catégories propres à une boutique de la vitrine, limitées à son hôte :
/// Zara `femme-robes-l1066.html`, Shein `Women-Dresses-c-1727.html`, ASOS
/// `/femme/robes/cat/`, AliExpress `/w/wholesale-robe.html`.
bool _isShopListing(String host, List<String> segments) {
  final last = segments.last;
  if (_isHost(host, 'zara.com')) {
    return RegExp(r'-l\d{3,}\.html?$').hasMatch(last);
  }
  if (_isHost(host, 'shein.com')) {
    return RegExp(r'-c-\d{3,}\.html?$').hasMatch(last);
  }
  if (_isHost(host, 'asos.com')) return segments.contains('cat');
  if (RegExp(r'(^|\.)aliexpress\.[a-z.]+$').hasMatch(host)) {
    return segments.contains('w') || last.startsWith('wholesale-');
  }
  return false;
}

Map<String, List<String>> _queryOf(Uri page) {
  try {
    return page.queryParametersAll;
  } on FormatException {
    // Encodage illisible : aucun indice tiré des paramètres.
    return const {};
  }
}

/// [page] est-elle une page de résultats de recherche, de liste ou de
/// catégorie, sans article à ajouter ?
///
/// Jamais si le chemin désigne une fiche : un segment de fiche
/// ([_productSegments] : `dp`, `products`, `item`, `prd`, `productpage`…),
/// un nom de fiche d'une boutique (`-p-123`, `-p0782…`, `-g-601…`,
/// `1005….html`) ou un paramètre d'article (`goods_id`). Sinon vrai pour un
/// segment de liste ([_listingSegments] : `search`, `recherche`,
/// `catalogue`, `category`, `collections`…), un dernier segment `s` seul
/// (Amazon `/s?k=` ; ailleurs, `/s/<site>/…` peut porter une fiche), une
/// catégorie propre à une boutique de la vitrine, ou un paramètre de
/// recherche non vide ([_listingQueryKeys]) sur une page dont le nom ne finit
/// pas par un identifiant (`robe-ab12.html?q=robe` reste une fiche).
bool isShoppingListingPage(Uri page) {
  final segments = [
    for (final raw in page.pathSegments)
      if (raw.isNotEmpty) raw.toLowerCase(),
  ];
  final query = {
    for (final entry in _queryOf(page).entries)
      if (entry.value.any((v) => v.trim().isNotEmpty)) entry.key.toLowerCase(),
  };
  for (final segment in segments) {
    if (_productSegments.contains(segment) ||
        _productSegments.contains(_stem(segment))) {
      return false;
    }
    if (_productNamePatterns.any((p) => p.hasMatch(segment))) return false;
  }
  if (query.any(_productQueryKeys.contains)) return false;

  if (segments.isNotEmpty) {
    for (final segment in segments) {
      if (_listingSegments.contains(segment) ||
          _listingSegments.contains(_stem(segment))) {
        return true;
      }
    }
    if (segments.last == 's') return true;
    if (_isShopListing(page.host.toLowerCase(), segments)) return true;
    if (_numberedPage.hasMatch(segments.last)) return false;
  }
  return query.any(_listingQueryKeys.contains);
}

// ── Accueil d'une boutique (FICHE-09) ───────────────────────────────────────

/// Code de langue ou de pays, seul segment d'un accueil (en minuscules) :
/// `fr`, `us`, `en-gb`, `fr-fr`, `fr_fr` (H&M).
final _localeSegment = RegExp(r'^[a-z]{2}(?:[-_][a-z]{2})?$');

/// Page d'index qui peut finir le chemin d'un accueil (`/fr_fr/index.html`
/// de H&M).
const _homeIndexNames = {'index.html', 'index.htm'};

/// Paramètres qui désignent un article sur une adresse d'accueil : fiche à
/// la racine de WooCommerce (`/?product=`), de WordPress (`/?p=`) ou de
/// PrestaShop (`?id_product=`).
const _homeProductQueryKeys = {
  ..._productQueryKeys,
  'product',
  'p',
  'id_product',
  'item',
  'item_id',
  'itemid',
  'sku',
};

/// [page] est-elle l'accueil d'une boutique, jamais un article ?
///
/// Vrai pour un chemin vide (`/`), ou fait seulement d'un ou deux codes de
/// langue ou de pays (`/fr/`, `/fr/fr/`, `/fr_fr/`, `/en-gb/`, `/us`), suivis
/// au plus de `index.html` : l'adresse de départ des boutiques de la
/// vitrine. Les paramètres de suivi (`?ref_=nav_logo`) n'y changent rien.
/// Jamais si un segment est un mot de fiche (`dp`, `pd`…) ou si un
/// paramètre désigne un article ([_homeProductQueryKeys]).
bool isShoppingHomePage(Uri page) {
  final segments = [
    for (final raw in page.pathSegments)
      if (raw.isNotEmpty) raw.toLowerCase(),
  ];
  if (segments.isNotEmpty && _homeIndexNames.contains(segments.last)) {
    segments.removeLast();
  }
  if (segments.length > 2) return false;
  for (final segment in segments) {
    if (!_localeSegment.hasMatch(segment) ||
        _productSegments.contains(segment)) {
      return false;
    }
  }
  final query = _queryOf(page).keys.map((key) => key.toLowerCase());
  return !query.any(_homeProductQueryKeys.contains);
}
