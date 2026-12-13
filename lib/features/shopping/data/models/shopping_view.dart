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

  const ShoppingReceptionAddress({
    this.label,
    required this.street,
    this.extra,
    required this.postalCode,
    required this.city,
    required this.country,
    required this.recipientName,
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
    );
  }

  /// « 75011 Paris ».
  String get cityLine =>
      [postalCode, city].where((p) => p.isNotEmpty).join(' ');

  /// Adresse complète à coller chez le marchand : nom, rue, complément,
  /// code postal et ville, pays, une ligne chacun (champs vides sautés).
  String get copyAllText => copyAllTextWith();

  /// [copyAllText] avec le pays écrit [country] (nom lisible du code servi
  /// par le back, « France » pour `FR`), ou le code tel quel sans lui.
  String copyAllTextWith({String? country}) => [
    recipientName,
    street,
    extra ?? '',
    cityLine,
    country ?? this.country,
  ].where((l) => l.trim().isNotEmpty).join('\n');

  /// Jamais l'adresse dans un journal : seul le nom du type s'affiche.
  @override
  String toString() => 'ShoppingReceptionAddress(…)';
}

/// Commande passée par l'expéditeur chez le marchand.
class ShoppingOrder {
  final String id;
  final String orderNumber;
  final double amount;
  final String currency;
  final DateTime? expectedDeliveryDate;
  final String? trackingUrl;
  final String? captureUrl;

  const ShoppingOrder({
    required this.id,
    required this.orderNumber,
    required this.amount,
    required this.currency,
    this.expectedDeliveryDate,
    this.trackingUrl,
    this.captureUrl,
  });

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
  final DateTime? strayArrivalAt;
  final bool strayDeclarable;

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
    this.strayArrivalAt,
    this.strayDeclarable = false,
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
      strayArrivalAt: _asInstant(json['strayArrivalAt']),
      strayDeclarable: json['strayDeclarable'] == true,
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
    'deferredAt': ?deferredAt?.toUtc().toIso8601String(),
    'strayArrivalAt': ?strayArrivalAt?.toUtc().toIso8601String(),
    'strayDeclarable': strayDeclarable,
  };
}
