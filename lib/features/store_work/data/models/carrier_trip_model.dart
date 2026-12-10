/// Trajets confiés au voyageur d'une équipe (`GET /me/carrier-assignments`
/// et `GET /me/carrier-assignments/{announcementId}`).
///
/// Vie privée : le back n'envoie ni nom de personne, ni téléphone, ni
/// montant ; ces modèles ne lisent de toute façon que les champs ci-dessous
/// (un champ en trop, `senderName`, `phoneE164`, `price`…, n'est jamais lu
/// ni gardé). Le nom affiché est celui de la société du voyageur, déjà
/// montré dans « Je travaille pour {société} ».
library;

String _string(Object? raw) => raw is String ? raw.trim() : '';

String? _optional(Object? raw) {
  final value = _string(raw);
  return value.isEmpty ? null : value;
}

double? _double(Object? raw) => raw is num
    ? raw.toDouble()
    : raw is String
    ? double.tryParse(raw)
    : null;

/// Un trajet confié, tel que le liste « Mes trajets à faire ».
class CarrierTripModel {
  const CarrierTripModel({
    required this.announcementId,
    this.companyId = '',
    this.companyName = '',
    this.departureCity = '',
    this.arrivalCity = '',
    this.departureDate,
    this.status = '',
  });

  factory CarrierTripModel.fromJson(Map<String, dynamic> json) =>
      CarrierTripModel(
        announcementId: _string(json['announcementId']),
        companyId: _string(json['companyId']),
        companyName: _string(json['companyName']),
        departureCity: _string(json['departureCity']),
        arrivalCity: _string(json['arrivalCity']),
        departureDate: json['departureDate'] is String
            ? DateTime.tryParse(json['departureDate'] as String)
            : null,
        status: _string(json['status']),
      );

  final String announcementId;
  final String companyId;

  /// Société qui confie le trajet (jamais une personne de la course).
  final String companyName;
  final String departureCity;
  final String arrivalCity;

  /// Jour du départ (date locale du trajet, sans heure).
  final DateTime? departureDate;
  final String status;

  /// Le trajet est parti : déclaré « En cours », ou jour du départ atteint
  /// (date du téléphone). Jour inconnu et trajet pas « En cours » : faux.
  bool hasDeparted(DateTime now) {
    if (status == 'IN_PROGRESS') return true;
    final date = departureDate;
    if (date == null) return false;
    return !DateTime(
      date.year,
      date.month,
      date.day,
    ).isAfter(DateTime(now.year, now.month, now.day));
  }
}

/// Magasin où prendre ou déposer les colis : jamais de téléphone (le champ
/// n'est pas lu).
class CarrierStoreModel {
  const CarrierStoreModel({
    required this.id,
    this.name = '',
    this.city,
    this.addressLabel,
  });

  factory CarrierStoreModel.fromJson(Map<String, dynamic> json) =>
      CarrierStoreModel(
        id: _string(json['id']),
        name: _string(json['name']),
        city: _optional(json['city']),
        addressLabel: _optional(json['addressLabel']),
      );

  final String id;
  final String name;
  final String? city;
  final String? addressLabel;

  /// « Paris 18e, 12 rue Marcadet » : nom puis adresse s'ils diffèrent.
  String get displayLabel {
    final address = addressLabel ?? '';
    if (name.isEmpty) return address;
    if (address.isEmpty || address == name) return name;
    return '$name, $address';
  }
}

/// Statut d'un colis du trajet (`BidStatus` du back).
enum CarrierParcelStatus {
  /// Accepté, pas encore reçu au magasin de départ.
  expected,

  /// Reçu au magasin de départ (HANDED_OVER) : à prendre.
  atStore,

  /// Pris par le voyageur, en route (IN_TRANSIT).
  withCarrier,

  /// Déposé à l'arrivée (ARRIVED).
  arrived,

  /// Valeur inconnue d'un back plus récent : rien ne casse.
  unknown;

  static CarrierParcelStatus fromWire(String raw) => switch (raw) {
    'ACCEPTED' => expected,
    'HANDED_OVER' => atStore,
    'IN_TRANSIT' => withCarrier,
    'ARRIVED' => arrived,
    _ => unknown,
  };
}

/// Un colis du trajet : numéro, contenu, poids, quartier d'arrivée, statut.
class CarrierParcelModel {
  const CarrierParcelModel({
    this.trackingNumber = '',
    this.content,
    this.weightKg,
    this.deliveryArea,
    this.status = CarrierParcelStatus.unknown,
  });

  factory CarrierParcelModel.fromJson(Map<String, dynamic> json) =>
      CarrierParcelModel(
        trackingNumber: _string(json['trackingNumber']),
        content: _optional(json['content']),
        weightKg: _double(json['weightKg']),
        deliveryArea: _optional(json['deliveryArea']),
        status: CarrierParcelStatus.fromWire(_string(json['status'])),
      );

  final String trackingNumber;
  final String? content;
  final double? weightKg;
  final String? deliveryArea;
  final CarrierParcelStatus status;
}

/// Détail d'un trajet confié (écran « Mon trajet »).
class CarrierTripDetailModel {
  const CarrierTripDetailModel({
    required this.trip,
    this.departureStore,
    this.arrivalStore,
    this.parcelCount = 0,
    this.totalWeightKg,
    this.parcels = const [],
  });

  factory CarrierTripDetailModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(Object? raw) =>
        raw is Map ? Map<String, dynamic>.from(raw) : null;
    final trip = map(json['trip']) ?? const <String, dynamic>{};
    final departure = map(json['departureStore']);
    final arrival = map(json['arrivalStore']);
    final rawParcels = json['parcels'];
    final parcels = [
      if (rawParcels is List)
        for (final p in rawParcels)
          if (map(p) case final parcel?) CarrierParcelModel.fromJson(parcel),
    ];
    final count = json['parcelCount'];
    return CarrierTripDetailModel(
      trip: CarrierTripModel.fromJson(trip),
      departureStore: departure == null
          ? null
          : CarrierStoreModel.fromJson(departure),
      arrivalStore: arrival == null
          ? null
          : CarrierStoreModel.fromJson(arrival),
      parcelCount: count is num ? count.toInt() : parcels.length,
      totalWeightKg: _double(json['totalWeightKg']),
      parcels: parcels,
    );
  }

  final CarrierTripModel trip;
  final CarrierStoreModel? departureStore;
  final CarrierStoreModel? arrivalStore;
  final int parcelCount;
  final double? totalWeightKg;
  final List<CarrierParcelModel> parcels;

  bool _any(CarrierParcelStatus status) =>
      parcels.any((p) => p.status == status);

  /// « J'ai pris les colis » utile : un magasin de départ et des colis qui
  /// y attendent le voyageur.
  bool get canTakeParcels =>
      departureStore != null && _any(CarrierParcelStatus.atStore);

  /// « Je suis arrivé » utile pour les colis Yadony : SEULEMENT avec un magasin d'arrivée et des
  /// colis en route. Sans magasin d'arrivée, `POST …/arrived` passe par
  /// `mark-arrived` avec les instructions du corps (l'app n'en envoie pas) et
  /// effacerait les instructions de retrait du voyageur : il garde alors son
  /// parcours habituel.
  bool get canArrive =>
      arrivalStore != null && _any(CarrierParcelStatus.withCarrier);
}
