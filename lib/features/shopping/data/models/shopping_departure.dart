import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:flutter/foundation.dart';

/// Départs demandés d'un coup à `GET /announcements/shopping-departures`, le
/// plafond du back : un voyageur qui a beaucoup de dates ne doit pas cacher les
/// autres.
const int kShoppingDeparturesPageSize = 50;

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
    this.receivesShopping = false,
  }) : orderBefore = Map.unmodifiable(orderBefore),
       lateMerchants = List.unmodifiable(lateMerchants);

  final AnnouncementModel trip;
  final Map<String, DateTime> orderBefore;
  final List<String> lateMerchants;

  /// Le voyageur a dit « Je reçois des achats en ligne » : le back le place
  /// devant les autres.
  final bool receivesShopping;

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

/// Un voyageur et ses départs vers la ville, du plus proche au plus lointain :
/// une seule ligne de « Qui vous l'apporte ? », quel que soit le nombre de ses
/// dates.
@immutable
class ShoppingTraveler {
  ShoppingTraveler._(List<ShoppingDeparture> departures)
    : preferred = departures.first,
      departures = List.unmodifiable(
        [
          ...departures,
        ]..sort((a, b) => a.trip.departureDate.compareTo(b.trip.departureDate)),
      );

  /// Départ pris d'office : le premier du back, qui place devant les trajets
  /// où il reçoit des achats en ligne.
  final ShoppingDeparture preferred;

  /// Jamais vide, dans l'ordre du calendrier.
  final List<ShoppingDeparture> departures;

  /// Regroupe [departures] par voyageur, dans l'ordre de leur premier départ.
  ///
  /// Deux annonces du même voyageur, le même jour, depuis la même ville : une
  /// seule date, la première du back (la moins chère), ou celle qui est déjà
  /// choisie ([selectedId]).
  static List<ShoppingTraveler> group(
    List<ShoppingDeparture> departures, {
    String? selectedId,
  }) {
    final byTraveler = <String, List<ShoppingDeparture>>{};
    for (final d in departures) {
      final id = d.trip.travelerId;
      final own = byTraveler.putIfAbsent(
        id.isEmpty ? 'trip-${d.trip.id}' : id,
        () => [],
      );
      final twin = own.indexWhere(
        (o) => _sameDay(o, d) && _city(o) == _city(d),
      );
      if (twin < 0) {
        own.add(d);
      } else if (d.trip.id == selectedId) {
        own[twin] = d;
      }
    }
    return [for (final own in byTraveler.values) ShoppingTraveler._(own)];
  }

  /// Départ choisi s'il est à lui.
  ShoppingDeparture? selected(String? tripId) {
    for (final d in departures) {
      if (d.trip.id == tripId) return d;
    }
    return null;
  }

  /// Il part aussi le jour de [departure] depuis une autre ville : la date
  /// seule ne suffit pas à les départager.
  bool sameDayElsewhere(ShoppingDeparture departure) => departures.any(
    (d) => _sameDay(d, departure) && _city(d) != _city(departure),
  );

  static bool _sameDay(ShoppingDeparture a, ShoppingDeparture b) {
    final (x, y) = (a.trip.departureDate, b.trip.departureDate);
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  static String _city(ShoppingDeparture d) =>
      d.trip.departureCity.trim().toLowerCase();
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
        receivesShopping: raw['shoppingEnabled'] == true,
      );
    } on Object {
      return null;
    }
  }
}
