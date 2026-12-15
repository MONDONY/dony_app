/// Lien réel d'un article (C1, lot 2c) : l'adresse de la page ouverte,
/// variante comprise (`?v1=…`, `?th=1&psc=1`), sans paramètres de suivi ni
/// de session, sans identifiants ni fragment. Le lien part chez le
/// voyageur : un jeton de l'expéditeur ne doit jamais l'accompagner.
library;

/// Longueur maximale d'un lien d'article (règle du back).
const int _kLinkMaxChars = 500;

/// Paramètres de suivi retirés (noms exacts, en minuscules).
const Set<String> kShoppingTrackingParams = {
  'gclid',
  'gbraid',
  'wbraid',
  'dclid',
  'fbclid',
  'msclkid',
  'igshid',
  'ttclid',
  'twclid',
  'yclid',
  'srsltid',
  'mc_cid',
  'mc_eid',
  'mkt_tok',
  '_ga',
  '_gl',
  'ref',
  'ref_',
  'spm',
  'scm',
  'qid',
  'sr',
  'crid',
  'sprefix',
  'keywords',
  'dib',
  'dib_tag',
  'content-id',
  '_encoding',
  'scici',
};

/// Préfixes des paramètres de suivi retirés (en minuscules).
const List<String> kShoppingTrackingParamPrefixes = [
  'utm_',
  'aff_',
  'pd_rd_',
  'pf_rd_',
  'src_',
  '_hs',
];

/// Paramètres de session ou d'identité retirés (noms exacts, en
/// minuscules), dans la requête et dans un segment `;nom=valeur`.
const Set<String> kShoppingSessionParams = {
  'sid',
  'session',
  'sessionid',
  'session_id',
  'jsessionid',
  'phpsessid',
  'token',
  'access_token',
  'auth',
  'authtoken',
  'apikey',
  'email',
  'mail',
  'uid',
  'userid',
  'login',
  'password',
  'pwd',
  'user_id',
  'customer_id',
  'customerid',
  'client_id',
};

/// Familles de paramètres sensibles : un nom (décodé, en minuscules) qui
/// CONTIENT l'une d'elles est retiré (`id_token`, `refresh_token`,
/// `sessionId`, `PHPSESSID`, `X-Api-Key`, `csrf_token`, `user_email`).
/// Elles complètent les listes exactes : une liste fermée de noms laisserait
/// passer les variantes d'un jeton chez le voyageur.
const List<String> kShoppingSensitiveParamFamilies = [
  'token',
  'session',
  'sess',
  'auth',
  'jwt',
  'csrf',
  'xsrf',
  'secret',
  'passw',
  'pwd',
  'apikey',
  'api_key',
  'signature',
  'email',
  'mail',
  'phone',
  'cookie',
  'bearer',
  'credential',
  'nonce',
  'hmac',
];

/// Mots trop courts pour une recherche par sous-chaîne (`tel` dans
/// `hotel`, `sid` dans `sidebar`, `otp` dans `hotpink`) : le nom est
/// retiré seulement si l'un de ses SEGMENTS (séparés par `_`, `-`, `.`,
/// `[` ou `]`) vaut exactement l'un d'eux (`sig`, `my_sid`, `access-key`,
/// `promo-code`, `user[sid]`, `pass`, `ticket` ; jamais `size`, `keyword`,
/// `mallcode`, `passport_cover`).
const Set<String> kShoppingSensitiveParamSegments = {
  'tel',
  'sig',
  'sid',
  'key',
  'uid',
  'code',
  'state',
  'otp',
  'pass',
  'ticket',
};

final RegExp _nameSeparators = RegExp(r'[_.\-\[\]]');

/// Le paramètre de nom [name] (décodé) est-il sensible : liste exacte de
/// session ([kShoppingSessionParams]), famille contenue
/// ([kShoppingSensitiveParamFamilies]) ou segment exact
/// ([kShoppingSensitiveParamSegments]) ? Comparaison sans casse.
bool isShoppingSensitiveParam(String name) {
  final lower = name.toLowerCase();
  if (kShoppingSessionParams.contains(lower)) return true;
  if (kShoppingSensitiveParamFamilies.any(lower.contains)) return true;
  return lower
      .split(_nameSeparators)
      .any(kShoppingSensitiveParamSegments.contains);
}

final RegExp _longTokenRun = RegExp(r'[A-Za-z0-9_\-.~+/=]{32,}');
final RegExp _strictTokenRun = RegExp(r'[A-Za-z0-9_.~+/=]{32,}');
final RegExp _pairSeparators = RegExp(r'[&;]');
final RegExp _hasLetter = RegExp(r'[A-Za-z]');
final RegExp _hasDigit = RegExp(r'[0-9]');

/// Longueur à partir de laquelle une suite de lettres et de chiffres est
/// prise pour un jeton.
const int _kTokenMinChars = 32;

/// La VALEUR [rawValue] (telle qu'écrite dans le lien, encore encodée) d'un
/// paramètre ressemble-t-elle à un jeton, à un identifiant de session ou à
/// une adresse imbriquée ? Le nom d'un paramètre ne suffit pas : un jeton
/// voyage aussi sous un nom neutre (`?x=eyJ…`, `?next=https://…?token=…`,
/// `?next=/account?token=…`), et le lien part chez le voyageur. Une valeur
/// est sensible si, une fois décodée (`Uri.decodeQueryComponent`) :
/// - elle contient `://` ou commence par `http` (URL imbriquée) ;
/// - elle commence par `/` (chemin relatif imbriqué, qui peut porter ses
///   propres paramètres) ;
/// - elle contient `?`, `&` ou `;` (requête ou paire imbriquée) ;
/// - elle contient `=`, sauf si c'est un jeton base64 terminé seulement par
///   des `=` de remplissage (`nom=valeur` imbriqué sinon) ;
/// - elle contient encore un échappement `%XX` une fois décodée (double
///   encodage : `%252Faccount%253Ftoken%253D…`) ;
/// - elle contient `eyJ` n'importe où (jeton JWT, même précédé d'un texte) ;
/// - elle contient un jeton long : une suite de 32 caractères ou plus, tous
///   dans `[A-Za-z0-9_\-.~+/=]`, avec au moins une lettre ET un chiffre.
///
/// Une valeur indécodable est sensible (elle cache peut-être autre chose).
/// Les valeurs courtes de variante (`color=noir`, `size=M`, `v1=B0ABC12345`,
/// `th=1`, `psc=1`, un sku numérique) ne le sont jamais. Le jeton long et
/// `eyJ` sont aussi cherchés dans la valeur brute : un `+` décodé en espace
/// ne doit pas faire échapper un jeton en base64.
bool isShoppingSensitiveValue(String rawValue) {
  final String decoded;
  try {
    decoded = Uri.decodeQueryComponent(rawValue);
  } catch (_) {
    return true;
  }
  if (_remainingEscape.hasMatch(decoded)) return true;
  final lower = decoded.toLowerCase();
  if (lower.contains('://') || lower.startsWith('http')) return true;
  if (decoded.startsWith('/')) return true;
  if (decoded.contains('?') || decoded.contains('&') || decoded.contains(';')) {
    return true;
  }
  if (decoded.replaceFirst(_trailingPadding, '').contains('=')) return true;
  if (decoded.contains('eyJ') || rawValue.contains('eyJ')) return true;
  return _hasLongToken(decoded, _longTokenRun) ||
      _hasLongToken(rawValue, _longTokenRun);
}

final RegExp _trailingPadding = RegExp(r'=+$');

/// Échappement `%XX` encore présent après décodage : la valeur était
/// encodée deux fois (`%252F`), ce qui cache une adresse ou un jeton.
final RegExp _remainingEscape = RegExp(r'%[0-9A-Fa-f]{2}');

/// [value] contient-il une suite de [run] (32 caractères ou plus) faite de
/// lettres ET de chiffres ?
bool _hasLongToken(String value, RegExp run) => run.allMatches(value).any((m) {
  final token = m.group(0)!;
  return token.length >= _kTokenMinChars &&
      _hasLetter.hasMatch(token) &&
      _hasDigit.hasMatch(token);
});

/// Un segment de [path] porte-t-il un jeton ? Vrai si un segment décodé
/// contient encore un échappement `%XX` (double encodage, `%2565yJ…`),
/// contient `eyJ` (JWT) ou une suite opaque stricte : 32 caractères ou plus
/// dans `[A-Za-z0-9_.~+/=]`, SANS tiret, avec lettres ET chiffres (un long
/// slug produit à tirets, `robe-longue-imprimee-fleurie-2024-noir-123456`,
/// n'en est pas un). Sert aux chemins `/reset/AbC…` ou `/x/eyJ…` : le lien
/// d'un tel article n'est jamais gardé.
bool shoppingPathHasSensitiveSegment(String path) {
  for (final raw in path.split('/')) {
    if (raw.isEmpty) continue;
    String segment;
    try {
      segment = Uri.decodeComponent(raw);
    } catch (_) {
      segment = raw;
    }
    if (_remainingEscape.hasMatch(segment)) return true;
    if (segment.contains('eyJ') || raw.contains('eyJ')) return true;
    if (_hasLongToken(segment, _strictTokenRun) ||
        _hasLongToken(raw, _strictTokenRun)) {
      return true;
    }
  }
  return false;
}

/// [path] sans paramètres de chemin : chaque segment est coupé au premier
/// `;` (`/p/robe;jsessionid=ABC/x` devient `/p/robe/x`). Un identifiant de
/// session se glisse là sans que la requête n'en porte la trace.
String shoppingPathWithoutParams(String path) => path
    .split('/')
    .map((segment) {
      final semicolon = segment.indexOf(';');
      return semicolon < 0 ? segment : segment.substring(0, semicolon);
    })
    .join('/');

/// Lien réel de l'article affiché à [page], ou nul :
/// - nul si [page] n'est pas en `https`, n'a pas d'hôte ou porte des
///   identifiants ;
/// - fragment retiré ;
/// - segments de chemin qui commencent par `ref=` retirés (Amazon), et
///   chaque segment coupé au premier `;` ([shoppingPathWithoutParams]) ;
/// - nul si un segment de chemin porte un jeton
///   ([shoppingPathHasSensitiveSegment]) ;
/// - requête découpée sur `&` et `;` en paires brutes : une paire est retirée si
///   son nom décodé, en minuscules, est dans [kShoppingTrackingParams],
///   commence par un préfixe de [kShoppingTrackingParamPrefixes], est
///   sensible ([isShoppingSensitiveParam]), ou si sa valeur l'est
///   ([isShoppingSensitiveValue]) ; les autres restent telles quelles,
///   dans leur ordre, rejointes par `&` ; sans paire restante, pas de `?` ;
/// - nul au-delà de 500 caractères.
Uri? shoppingProductLink(Uri page) {
  if (page.scheme.toLowerCase() != 'https' ||
      page.host.isEmpty ||
      page.userInfo.isNotEmpty) {
    return null;
  }
  final segments = [
    for (final segment in page.path.split('/'))
      if (!segment.startsWith('ref=')) segment,
  ];
  final path = shoppingPathWithoutParams(segments.join('/'));
  if (shoppingPathHasSensitiveSegment(path)) return null;
  final pairs = [
    if (page.hasQuery)
      for (final pair in page.query.split(_pairSeparators))
        if (pair.isNotEmpty && !_isDropped(pair)) pair,
  ];
  final port = page.hasPort ? ':${page.port}' : '';
  final query = pairs.isEmpty ? '' : '?${pairs.join('&')}';
  final text = 'https://${page.host}$port$path$query';
  if (text.length > _kLinkMaxChars) return null;
  return Uri.tryParse(text);
}

/// Nom décodé, en minuscules, d'une paire brute `nom=valeur`.
String _paramName(String pair) {
  final eq = pair.indexOf('=');
  final raw = eq < 0 ? pair : pair.substring(0, eq);
  try {
    return Uri.decodeQueryComponent(raw).toLowerCase();
  } catch (_) {
    return raw.toLowerCase();
  }
}

/// Nom brut (encore encodé) d'une paire `nom=valeur`, ou la paire entière
/// sans `=`.
String _rawParamName(String pair) {
  final eq = pair.indexOf('=');
  return eq < 0 ? pair : pair.substring(0, eq);
}

/// Valeur brute (encore encodée) d'une paire `nom=valeur`, vide sans `=`.
String _paramValue(String pair) {
  final eq = pair.indexOf('=');
  return eq < 0 ? '' : pair.substring(eq + 1);
}

/// La paire brute [pair] est-elle retirée : par son nom (suivi, session,
/// sensible), par son nom brut pris comme une valeur (`?<jwt>`,
/// `?<jeton>=`) ou par sa valeur ([isShoppingSensitiveValue]) ?
bool _isDropped(String pair) {
  final name = _paramName(pair);
  return kShoppingTrackingParams.contains(name) ||
      kShoppingTrackingParamPrefixes.any(name.startsWith) ||
      isShoppingSensitiveParam(name) ||
      isShoppingSensitiveValue(_rawParamName(pair)) ||
      isShoppingSensitiveValue(_paramValue(pair));
}

/// Lien comparable : schéma et hôte en minuscules, port, chemin sans barre
/// finale, paramètres ; jamais le fragment.
String shoppingProductLinkKey(Uri url) {
  var path = url.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  final query = url.hasQuery ? '?${url.query}' : '';
  return '${url.scheme.toLowerCase()}://${url.host.toLowerCase()}'
      ':${url.port}$path$query';
}

final RegExp _blanks = RegExp(r'\s+');

/// Précisions comparables : minuscules, blancs regroupés, rognées ; `''`
/// pour des précisions nulles ou vides.
String shoppingOptionsKey(String? options) =>
    (options ?? '').replaceAll(_blanks, ' ').trim().toLowerCase();
