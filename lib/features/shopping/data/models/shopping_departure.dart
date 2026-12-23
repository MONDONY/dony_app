import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:flutter/foundation.dart';

/// Départs demandés d'un coup à `GET /announcements/shopping-departures`.
const int kShoppingDeparturesPageSize = 10;

/// Plafond du back : au-delà, la liste ne s'allonge plus.
const int kShoppingDeparturesMax = 50;

/// Un voyageur qui part vers la ville demandée, avec le dernier jour pour
/// commander dans chaque boutique (yadony-back, `ShoppingDeparturesResponse`).
///
/// [orderBefore] : boutiques encore à temps (code de la vitrine, `other` pour
/// un site hors vitrine), dans l'ordre de la vitrine, jour compris.
/// [lateMerchants] : boutiques qui livreraient après son départ.
@immutable
class ShoppingDeparture {
  ShoppingDeparture({
    required this.trip,
    required Map<String, DateTime> orderBefore,
    List<String> lateMerchants = const [],
  }) : orderBefore = Map.unmodifiable(orderBefore),
       lateMerchants = List.unmodifiable(lateMerchants);

  final AnnouncementModel trip;
  final Map<String, DateTime> orderBefore;
  final List<String> lateMerchants;

  /// Dernier jour pour commander dans [merchantCode], nul s'il est passé au
  /// [today] (jour UTC, comme le back) ou si la boutique ne livre pas à temps.
  DateTime? orderDayFor(String merchantCode, {required DateTime today}) {
    final day = orderBefore[merchantCode];
    final start = DateTime(today.year, today.month, today.day);
    return day == null || day.isBefore(start) ? null : day;
  }

  /// Boutiques trop lentes, et celles dont le dernier jour est passé depuis la
  /// lecture (écran resté ouvert).
  List<String> lateOn(DateTime today) => [
    for (final code in orderBefore.keys)
      if (orderDayFor(code, today: today) == null) code,
    ...lateMerchants,
  ];

  /// L'identifiant technique du trajet seul : jamais un nom.
  @override
  String toString() =>
      'ShoppingDeparture(${trip.id}, on time: ${orderBefore.length}, '
      'late: ${lateMerchants.length})';
}

/// Première page des prochains départs, du plus proche au plus lointain.
@immutable
class ShoppingDeparturesPage {
  ShoppingDeparturesPage({
    required List<ShoppingDeparture> departures,
    this.hasMore = false,
  }) : departures = List.unmodifiable(departures);

  final List<ShoppingDeparture> departures;
  final bool hasMore;

  /// Lit la réponse du back. Lève une [FormatException] sans la liste des
  /// départs ; un départ ou une date illisible est écarté, jamais affiché.
  factory ShoppingDeparturesPage.fromJson(Map<String, dynamic> json) {
    final raw = json['departures'];
    if (raw is! List) {
      throw const FormatException('shopping-departures'); // i18n-ignore
    }
    return ShoppingDeparturesPage(
      departures: [for (final entry in raw) ?_departure(entry)],
      hasMore: json['hasMore'] == true,
    );
  }

  static ShoppingDeparture? _departure(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final trip = raw['trip'];
    if (trip is! Map<String, dynamic>) return null;
    final shops = raw['shops'];
    final late = raw['lateMerchantCodes'];
    final orderBefore = <String, DateTime>{};
    if (shops is List) {
      for (final shop in shops) {
        if (shop is! Map) continue;
        final code = shop['merchantCode'];
        final day = DateTime.tryParse('${shop['orderBefore']}');
        if (code is String && day != null) {
          orderBefore[code] = DateTime(day.year, day.month, day.day);
        }
      }
    }
    if (orderBefore.isEmpty) return null;
    try {
      return ShoppingDeparture(
        trip: AnnouncementModel.fromJson(trip),
        orderBefore: orderBefore,
        lateMerchants: [
          if (late is List)
            for (final code in late)
              if (code is String) code,
        ],
      );
    } on Object {
      return null;
    }
  }
}
