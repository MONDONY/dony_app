import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:flutter/foundation.dart';

/// Taille de page demandée à `GET /announcements/shopping-trips` (défaut du
/// back, 1 à 50).
const int kShoppingTripsPageSize = 20;

/// Trajets compatibles avec une commande en ligne (`GET
/// /announcements/shopping-trips`, yadony-back #848), ou leur repli local sur
/// un back antérieur.
///
/// [deliveryDate] est la date de livraison retenue chez le voyageur (fin de
/// fourchette par défaut, imposée quand [slowDelivery]) ; [deliveryDateMin]
/// et [deliveryDateMax] la fourchette dont elle sort ; [earliestDeparture]
/// le premier départ accepté. Tout est calculé par le back : l'app ne lui
/// envoie jamais de date de départ minimale. [trips] arrive trié (départ
/// puis prix au kilo), sans adresse.
@immutable
class ShoppingTripsPage {
  ShoppingTripsPage({
    required this.deliveryDate,
    required this.deliveryDateMin,
    required this.deliveryDateMax,
    required this.earliestDeparture,
    required this.slowDelivery,
    List<AnnouncementModel> trips = const [],
    this.hasMore = false,
    this.page = 0,
    Map<String, double> maxKgByTrip = const {},
  }) : trips = List.unmodifiable(trips),
       maxKgByTrip = Map.unmodifiable(maxKgByTrip);

  final DateTime deliveryDate;
  final DateTime deliveryDateMin;
  final DateTime deliveryDateMax;
  final DateTime earliestDeparture;
  final bool slowDelivery;
  final List<AnnouncementModel> trips;
  final bool hasMore;

  /// Numéro de la page lue (à partir de 0).
  final int page;

  /// Poids maximum d'une commande, par trajet dont le voyageur en a dit un.
  final Map<String, double> maxKgByTrip;

  /// Lit la réponse 200 du back. Lève une [FormatException] quand une date
  /// manque ou est illisible ; un trajet illisible est écarté, jamais
  /// affiché. `trips` est une page (`content`, `page`, `size`,
  /// `totalElements`, `totalPages`).
  factory ShoppingTripsPage.fromJson(Map<String, dynamic> json) {
    final rawTrips = json['trips'];
    final tripsJson = rawTrips is Map ? rawTrips : const {};
    final content = tripsJson['content'];
    final trips = <AnnouncementModel>[];
    if (content is List) {
      for (final raw in content) {
        if (raw is! Map<String, dynamic>) continue;
        try {
          trips.add(AnnouncementModel.fromJson(raw));
        } on Object {
          // Trajet illisible : écarté, le reste de la page reste utile.
        }
      }
    }
    final options = json['options'];
    final maxKgByTrip = <String, double>{};
    if (options is List) {
      for (final option in options) {
        if (option is! Map) continue;
        final tripId = option['tripId'];
        final maxKg = option['maxKg'];
        if (tripId is String && maxKg is num) {
          maxKgByTrip[tripId] = maxKg.toDouble();
        }
      }
    }
    final page = _int(tripsJson['page']) ?? 0;
    final totalPages = _int(tripsJson['totalPages']);
    final size = _int(tripsJson['size']) ?? kShoppingTripsPageSize;
    return ShoppingTripsPage(
      deliveryDate: _date(json, 'deliveryDate'),
      deliveryDateMin: _date(json, 'deliveryDateMin'),
      deliveryDateMax: _date(json, 'deliveryDateMax'),
      earliestDeparture: _date(json, 'earliestDeparture'),
      slowDelivery: json['slowDelivery'] == true,
      trips: trips,
      maxKgByTrip: maxKgByTrip,
      page: page,
      hasMore: totalPages != null
          ? page + 1 < totalPages
          : size > 0 && trips.length >= size,
    );
  }

  @override
  String toString() =>
      'ShoppingTripsPage(trips: ${trips.length}, slow: $slowDelivery, '
      'hasMore: $hasMore)';
}

int? _int(Object? raw) => raw is num ? raw.toInt() : null;

/// Date seule `YYYY-MM-DD` du back, en jour local sans heure.
DateTime _date(Map<String, dynamic> json, String key) {
  final raw = json[key];
  final parsed = raw is String ? DateTime.tryParse(raw.trim()) : null;
  if (parsed == null) {
    throw FormatException('shopping-trips: $key'); // i18n-ignore
  }
  return DateTime(parsed.year, parsed.month, parsed.day);
}
