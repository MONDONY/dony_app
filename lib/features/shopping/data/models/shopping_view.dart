import 'package:dony/core/utils/server_date_time.dart';

// Modèles du bloc `shopping` d'un colis achat en ligne (yadony-back, lot 1).
//
// Parsing manuel et tolérant, comme `BidNegotiation` : un état ou un motif
// que l'app ne connaît pas encore ne doit jamais lever, un champ nul est
// ABSENT du JSON, les dates sont `yyyy-MM-dd` ou sans fuseau. Aucun numéro de
// téléphone ne transite par ces modèles.

/// État d'un colis achat en ligne. `unknown` couvre un état futur envoyé par
/// un back plus récent.
enum ShoppingState {
  awaitingConsent('AWAITING_CONSENT'),
  consented('CONSENTED'),
  received('RECEIVED'),
  problem('PROBLEM'),
  deferred('DEFERRED'),
  receivedDeferred('RECEIVED_DEFERRED'),
  closed('CLOSED'),
  unknown('');

  const ShoppingState(this.wire);

  final String wire;

  static ShoppingState fromApi(String? raw) {
    if (raw == null) return ShoppingState.unknown;
    for (final s in ShoppingState.values) {
      if (s != ShoppingState.unknown && s.wire == raw) return s;
    }
    return ShoppingState.unknown;
  }
}

/// Motif d'un colis non conforme à la réception par le voyageur.
enum ShoppingProblemReason {
  forbiddenContent('FORBIDDEN_CONTENT'),
  missingOrDifferent('MISSING_OR_DIFFERENT'),
  damaged('DAMAGED'),
  other('OTHER');

  const ShoppingProblemReason(this.wire);

  final String wire;

  /// Motif inconnu ou absent : `null`, jamais d'exception.
  static ShoppingProblemReason? fromApi(String? raw) {
    if (raw == null) return null;
    for (final r in ShoppingProblemReason.values) {
      if (r.wire == raw) return r;
    }
    return null;
  }
}

String? _asString(Object? value) => value is String ? value : null;

/// Nombre, ou chaîne numérique (`"49.90"`) ; `null` sinon.
double? _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

DateTime? _asDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

/// Horodatage du back : `LocalDateTime` en UTC sans fuseau (voir
/// `parseServerDateTime`), rendu en heure locale. Valeur invalide : `null`.
DateTime? _asInstant(Object? value) {
  if (value is! String || value.isEmpty) return null;
  try {
    return parseServerDateTime(value).toLocal();
  } on FormatException {
    return null;
  }
}

String? _dateOnly(DateTime? d) => d == null
    ? null
    : '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

/// Adresse de réception du colis chez le voyageur, servie seulement une fois
/// la demande acceptée.
class ShoppingReceptionAddress {
  final String? label;
  final String street;
  final String? extra;
  final String postalCode;
  final String city;
  final String country;
  final String recipientName;

  /// Numéro que le voyageur donne au livreur (E.164). Nul s'il n'en donne pas,
  /// ou avec un back qui ne le connaît pas : celui de son compte reste derrière
  /// `GET /bids/{id}/contact`.
  final String? phone;

  const ShoppingReceptionAddress({
    this.label,
    required this.street,
    this.extra,
    required this.postalCode,
    required this.city,
    required this.country,
    required this.recipientName,
    this.phone,
  });

  static ShoppingReceptionAddress? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ShoppingReceptionAddress(
      label: _asString(json['label']),
      street: _asString(json['street']) ?? '',
      extra: _asString(json['extra']),
      postalCode: _asString(json['postalCode']) ?? '',
      city: _asString(json['city']) ?? '',
      country: _asString(json['country']) ?? '',
      recipientName: _asString(json['recipientName']) ?? '',
      phone: _asString(json['phone']),
    );
  }

  /// « 75011 Paris ».
  String get cityLine =>
      [postalCode, city].where((p) => p.isNotEmpty).join(' ');

  /// Adresse complète à coller chez le marchand : nom, rue, complément,
  /// code postal et ville, pays, numéro à appeler, une ligne chacun (champs
  /// vides sautés).
  String get copyAllText => copyAllTextWith();

  /// [copyAllText] avec le pays écrit [country] (nom lisible du code servi
  /// par le back, « France » pour `FR`), ou le code tel quel sans lui.
  String copyAllTextWith({String? country}) => [
    recipientName,
    street,
    extra ?? '',
    cityLine,
    country ?? this.country,
    phone ?? '',
  ].where((l) => l.trim().isNotEmpty).join('\n');

  /// Jamais l'adresse dans un journal : seul le nom du type s'affiche.
  @override
  String toString() => 'ShoppingReceptionAddress(…)';
}

/// Commande passée par l'expéditeur chez le marchand.
class ShoppingOrder {
  final String id;

  /// Vide tant que l'expéditeur ne l'a pas donné (lot 5) : jamais une ligne
  /// « Numéro » sans rien en face ([hasNumber]).
  final String orderNumber;
  final double amount;
  final String currency;
  final DateTime? expectedDeliveryDate;
  final String? trackingUrl;
  final String? captureUrl;

  /// Moment où l'expéditeur a dit « C'est commandé », nul avec un back
  /// antérieur au lot 5.
  final DateTime? orderedAt;

  const ShoppingOrder({
    required this.id,
    required this.orderNumber,
    required this.amount,
    required this.currency,
    this.expectedDeliveryDate,
    this.trackingUrl,
    this.captureUrl,
    this.orderedAt,
  });

  bool get hasNumber => orderNumber.trim().isNotEmpty;

  static ShoppingOrder? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ShoppingOrder(
      id: _asString(json['id']) ?? '',
      orderNumber: _asString(json['orderNumber']) ?? '',
      amount: _asDouble(json['amount']) ?? 0,
      currency: _asString(json['currency']) ?? 'EUR',
      expectedDeliveryDate: _asDate(json['expectedDeliveryDate']),
      trackingUrl: _asString(json['trackingUrl']),
      captureUrl: _asString(json['captureUrl']),
      orderedAt: _asInstant(json['orderedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'orderNumber': orderNumber,
    'amount': amount,
    'currency': currency,
    'expectedDeliveryDate': ?_dateOnly(expectedDeliveryDate),
    'trackingUrl': ?trackingUrl,
    'captureUrl': ?captureUrl,
    'orderedAt': ?orderedAt?.toUtc().toIso8601String(),
  };
}

/// Colis resté à quai (lot 5) : ce que l'expéditeur a choisi, et le prochain
/// voyage publié du même voyageur. Nul dès que le colis n'est plus reporté, et
/// avec un back antérieur : aucun des deux choix n'est alors proposé.
class ShoppingNextTrip {
  /// Moment où l'expéditeur a choisi d'attendre, nul sans choix.
  final DateTime? waitChosenAt;

  /// Départ du prochain voyage où le colis tient, nul si aucun n'est publié :
  /// l'app dit alors « pas encore de date », jamais une date inventée.
  final DateTime? departureDate;

  const ShoppingNextTrip({this.waitChosenAt, this.departureDate});

  bool get waiting => waitChosenAt != null;

  static ShoppingNextTrip? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ShoppingNextTrip(
      waitChosenAt: _asInstant(json['waitChosenAt']),
      departureDate: _asDate(json['departureDate']),
    );
  }

  Map<String, dynamic> toJson() => {
    'waitChosenAt': ?waitChosenAt?.toUtc().toIso8601String(),
    'departureDate': ?_dateOnly(departureDate),
  };
}

/// Réception du colis par le voyageur (photos, poids, conformité).
class ShoppingReception {
  final DateTime? receivedAt;
  final double? weightKg;
  final List<String> photoUrls;
  final bool? conform;
  final ShoppingProblemReason? problemReason;
  final String? problemComment;

  const ShoppingReception({
    this.receivedAt,
    this.weightKg,
    this.photoUrls = const [],
    this.conform,
    this.problemReason,
    this.problemComment,
  });

  static ShoppingReception? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final photos = json['photoUrls'];
    return ShoppingReception(
      receivedAt: _asInstant(json['receivedAt']),
      weightKg: _asDouble(json['weightKg']),
      photoUrls: photos is List
          ? [for (final p in photos) ?_asString(p)]
          : const [],
      conform: json['conform'] is bool ? json['conform'] as bool : null,
      problemReason: ShoppingProblemReason.fromApi(
        _asString(json['problemReason']),
      ),
      problemComment: _asString(json['problemComment']),
    );
  }

  Map<String, dynamic> toJson() => {
    'receivedAt': ?receivedAt?.toUtc().toIso8601String(),
    'weightKg': ?weightKg,
    'conform': ?conform,
    'problemReason': ?problemReason?.wire,
    'problemComment': ?problemComment,
  };
}

/// Longueur maximale du lien d'un article (règle du back).
const int kShoppingItemUrlMaxLength = 500;

/// Quantité maximale et longueur maximale des précisions d'un article servi
/// par le back (lot 2c). Les modèles de `data/` ne dépendent pas du
/// domaine : mêmes valeurs que `kShoppingItemQuantityMax` et
/// `kShoppingItemOptionsMaxChars`.
const int _kItemQuantityMax = 99;
const int _kItemOptionsMaxChars = 120;

/// Lien d'article recevable : `https`, hôte non vide, sans espace, sans
/// fragment, sans identifiant avant l'hôte (`user:pass@`, ou un `@` seul),
/// 500 caractères au plus. Même règle que le back (A1) et que l'envoi de la
/// demande : l'app la revérifie à la lecture et au moment d'ouvrir le lien,
/// sans faire confiance au serveur.
bool isValidShoppingItemUrl(String raw) {
  final url = raw.trim();
  if (url.isEmpty || url.length > kShoppingItemUrlMaxLength) return false;
  if (RegExp(r'\s').hasMatch(url) || url.contains('#')) return false;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
  return uri.userInfo.isEmpty && !shoppingUrlAuthorityHasAt(url);
}

/// Un `@` dans l'autorité du lien brut `https://…` : `Uri` oublie un
/// identifiant vide (`https://@zara.com` n'a pas de `userInfo`). Seule
/// vérification de ce genre de l'app : [isValidShoppingItemUrl] et
/// `isValidShoppingCartUrl` s'y appuient. Définie ici, dans `data/`, parce que
/// les modèles de `data/` ne dépendent pas du domaine.
bool shoppingUrlAuthorityHasAt(String url) {
  final rest = url.substring(url.indexOf('//') + 2);
  final end = rest.indexOf(RegExp('[/?#]'));
  return (end < 0 ? rest : rest.substring(0, end)).contains('@');
}

/// Article de la sélection de l'expéditeur, tel que le back le sert au
/// voyageur et à l'expéditeur du colis (yadony-back #846).
///
/// [imageUrl] est une URL SIGNÉE d'une heure : jamais gardée durablement
/// ([toJson] ne l'écrit pas), jamais mise dans une mesure ni un journal.
class ShoppingItem {
  final String id;
  final int position;
  final String name;
  final double? priceAmount;
  final String? priceCurrency;
  final Uri productUrl;
  final String? imageUrl;

  /// Quantité voulue, 1 à 99 (absente d'un back antérieur au lot 2c : 1).
  final int quantity;

  /// Taille, couleur ou autre précision, 120 caractères au plus, ou nulle.
  final String? options;

  /// Code de la boutique de l'article (lot 3), nul pour une saisie libre ou
  /// avec un back antérieur.
  final String? merchantCode;

  const ShoppingItem({
    required this.id,
    required this.position,
    required this.name,
    this.priceAmount,
    this.priceCurrency,
    required this.productUrl,
    this.imageUrl,
    this.quantity = 1,
    this.options,
    this.merchantCode,
  });

  /// `null` si l'article est mal formé, sans nom, ou si son lien n'est pas un
  /// `https` sûr ([isValidShoppingItemUrl]) : il est écarté à la lecture,
  /// jamais affiché ni ouvert. Un prix demande son montant (positif) ET sa
  /// devise, sinon l'article est sans prix. Une image qui n'est pas en
  /// `https` est ignorée. Quantité absente, non entière ou hors [1 ; 99] :
  /// 1 ; précisions rognées, vides : nulles, coupées à 120 caractères.
  static ShoppingItem? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final rawUrl = _asString(json['productUrl'])?.trim() ?? '';
    if (!isValidShoppingItemUrl(rawUrl)) return null;
    final name = _asString(json['name'])?.trim() ?? '';
    if (name.isEmpty) return null;
    final amount = _asDouble(json['priceAmount']);
    final currency = _asString(json['priceCurrency'])?.trim();
    final priced =
        amount != null &&
        amount.isFinite &&
        amount > 0 &&
        currency != null &&
        currency.isNotEmpty;
    final image = _asString(json['imageUrl'])?.trim() ?? '';
    final position = json['position'];
    return ShoppingItem(
      id: _asString(json['id']) ?? '',
      position: position is num ? position.toInt() : 0,
      name: name,
      priceAmount: priced ? amount : null,
      priceCurrency: priced ? currency : null,
      productUrl: Uri.parse(rawUrl),
      imageUrl: image.startsWith('https://') ? image : null,
      quantity: _itemQuantity(json['quantity']),
      options: _itemOptions(json['options']),
      merchantCode: _nonBlank(json['merchantCode']),
    );
  }

  static int _itemQuantity(Object? raw) {
    final q = raw is int
        ? raw
        : raw is double && raw == raw.truncateToDouble() && raw.isFinite
        ? raw.toInt()
        : null;
    return q != null && q >= 1 && q <= _kItemQuantityMax ? q : 1;
  }

  static String? _itemOptions(Object? raw) {
    var text = _asString(raw)?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.length > _kItemOptionsMaxChars) {
      text = text.substring(0, _kItemOptionsMaxChars);
      // Jamais une moitié de caractère (paire de substitution coupée).
      final last = text.codeUnitAt(text.length - 1);
      if (last >= 0xD800 && last <= 0xDBFF) {
        text = text.substring(0, text.length - 1);
      }
      text = text.trimRight();
    }
    return text.isEmpty ? null : text;
  }

  /// Liste servie par le back : articles valides seulement, dans l'ordre de
  /// `position`. Clé absente ou de mauvais type (back antérieur) : liste vide.
  static List<ShoppingItem> listFromJson(Object? json) {
    if (json is! List) return const [];
    final items = [for (final i in json) ?ShoppingItem.fromJsonOrNull(i)];
    items.sort((a, b) => a.position.compareTo(b.position));
    return List.unmodifiable(items);
  }

  /// Sans l'URL signée de l'image (aller-retour de `BidModel.toJson`).
  Map<String, dynamic> toJson() => {
    'id': id,
    'position': position,
    'name': name,
    'priceAmount': ?priceAmount,
    'priceCurrency': ?priceCurrency,
    'productUrl': productUrl.toString(),
    'quantity': quantity,
    'options': ?options,
    'merchantCode': ?merchantCode,
  };

  /// Jamais le nom, le lien ni les précisions d'un article dans un journal.
  @override
  String toString() => 'ShoppingItem(…)';
}

/// Bloc `shopping` d'un colis achat en ligne.
class ShoppingView {
  final ShoppingState state;
  final String? merchantCode;
  final String merchantName;
  final DateTime expectedDeliveryDate;
  final bool consentGiven;

  /// Nulle avant l'acceptation du voyageur, et pour un expéditeur qui n'y a
  /// pas droit : le back ne la sert pas.
  final ShoppingReceptionAddress? receptionAddress;
  final List<ShoppingOrder> orders;
  final ShoppingReception? reception;
  final DateTime? deferredAt;
  final String? cartUrl;
  final String? cartCaptureUrl;

  /// Articles de la sélection de l'expéditeur, dans l'ordre. Vide avec un
  /// back antérieur (clé absente) ou pour une demande sans sélection.
  final List<ShoppingItem> items;
  final DateTime? strayArrivalAt;
  final bool strayDeclarable;

  /// Qui achète chez le marchand (lot 3) : `SENDER` (mode 1, seul construit)
  /// ou `TRAVELER` (mode 2, préparé). Absent d'un back antérieur : `SENDER`.
  /// L'app lit cette valeur, jamais « l'expéditeur achète » en dur.
  final String purchaser;

  /// Dernier jour pour commander chez le marchand (lot 4), servi à
  /// l'expéditeur sur la fiche d'un colis isolé. Nul sinon, et avec un back
  /// antérieur : la ligne « À commander jusqu'au… » n'existe pas.
  final DateTime? orderBefore;

  /// Choix et date d'un colis resté à quai (lot 5), nul sinon.
  final ShoppingNextTrip? nextTrip;

  const ShoppingView({
    required this.state,
    this.merchantCode,
    required this.merchantName,
    required this.expectedDeliveryDate,
    this.consentGiven = false,
    this.receptionAddress,
    this.orders = const [],
    this.reception,
    this.deferredAt,
    this.cartUrl,
    this.cartCaptureUrl,
    this.items = const [],
    this.strayArrivalAt,
    this.strayDeclarable = false,
    this.purchaser = kShoppingPurchaserSender,
    this.orderBefore,
    this.nextTrip,
  });

  /// Faux quand le back n'a pas envoyé la date de livraison attendue (la date
  /// vaut alors l'epoch, 1970).
  bool get hasExpectedDeliveryDate => expectedDeliveryDate.year > 1970;

  /// `null` si le bloc est absent (colis ordinaire) ou mal formé.
  static ShoppingView? fromJsonOrNull(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final rawOrders = json['orders'];
    return ShoppingView(
      state: ShoppingState.fromApi(_asString(json['state'])),
      merchantCode: _asString(json['merchantCode']),
      merchantName: _asString(json['merchantName']) ?? '',
      expectedDeliveryDate:
          _asDate(json['expectedDeliveryDate']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      consentGiven: json['consentGiven'] == true,
      receptionAddress: ShoppingReceptionAddress.fromJsonOrNull(
        json['receptionAddress'],
      ),
      orders: rawOrders is List
          ? [for (final o in rawOrders) ?ShoppingOrder.fromJsonOrNull(o)]
          : const [],
      reception: ShoppingReception.fromJsonOrNull(json['reception']),
      deferredAt: _asInstant(json['deferredAt']),
      cartUrl: _asString(json['cartUrl']),
      cartCaptureUrl: _asString(json['cartCaptureUrl']),
      items: ShoppingItem.listFromJson(json['items']),
      strayArrivalAt: _asInstant(json['strayArrivalAt']),
      strayDeclarable: json['strayDeclarable'] == true,
      purchaser:
          _nonBlank(json['purchaser'])?.toUpperCase() ??
          kShoppingPurchaserSender,
      orderBefore: _asDate(json['orderBefore']),
      nextTrip: ShoppingNextTrip.fromJsonOrNull(json['nextTrip']),
    );
  }

  /// Sérialisation de secours (aller-retour de `BidModel.toJson`). Vie privée :
  /// ni l'adresse de réception ni les photos signées ne sont sérialisées. Un
  /// état inconnu repart sans valeur : il relit `unknown`.
  Map<String, dynamic> toJson() => {
    'state': state.wire,
    'merchantCode': ?merchantCode,
    'merchantName': merchantName,
    'expectedDeliveryDate': ?_dateOnly(expectedDeliveryDate),
    'consentGiven': consentGiven,
    'orders': [for (final o in orders) o.toJson()],
    'reception': ?reception?.toJson(),
    'cartUrl': ?cartUrl,
    'cartCaptureUrl': ?cartCaptureUrl,
    if (items.isNotEmpty) 'items': [for (final i in items) i.toJson()],
    'deferredAt': ?deferredAt?.toUtc().toIso8601String(),
    'strayArrivalAt': ?strayArrivalAt?.toUtc().toIso8601String(),
    'strayDeclarable': strayDeclarable,
    'purchaser': purchaser,
    if (orderBefore case final day?) 'orderBefore': ?_dateOnly(day),
    'nextTrip': ?nextTrip?.toJson(),
  };
}

/// Valeur de `purchaser` du mode 1 : l'expéditeur paie lui-même le marchand.
const String kShoppingPurchaserSender = 'SENDER';

String? _nonBlank(Object? raw) {
  if (raw is! String) return null;
  final text = raw.trim();
  return text.isEmpty ? null : text;
}
