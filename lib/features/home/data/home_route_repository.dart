import 'package:dony/core/services/app_log.dart';
import 'package:dony/features/corridor_alerts/data/corridor_alert_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';

typedef _Source = Future<List<HomeRoute>> Function();

/// Trouve la route habituelle d'une personne à partir de ce que l'app connaît
/// déjà : recherches récentes, demandes d'envoi, alertes et trajets.
///
/// Une source en erreur est ignorée : l'accueil ne doit jamais échouer parce
/// qu'il devine mal.
class HomeRouteRepository {
  HomeRouteRepository({
    required SearchRecentsStore recents,
    required PackageRequestRepository requests,
    required CorridorAlertRepository alerts,
    required AnnouncementRepository announcements,
    required DateTime Function() now,
  }) : _recents = recents,
       _requests = requests,
       _alerts = alerts,
       _announcements = announcements,
       _now = now;

  final SearchRecentsStore _recents;
  final PackageRequestRepository _requests;
  final CorridorAlertRepository _alerts;
  final AnnouncementRepository _announcements;
  final DateTime Function() _now;

  static const _maxKnown = 5;

  /// La première route trouvée ; les sources suivantes ne sont pas appelées.
  ///
  /// `failed` : une des sources consultées n'a pas pu être lue. La réponse,
  /// route ou `null`, n'est alors pas sûre.
  Future<({HomeRoute? route, bool failed})> primary(
    SearchMode mode, {
    required bool signedIn,
  }) async {
    var failed = false;
    for (final source in _sources(mode, signedIn: signedIn)) {
      final routes = await _safe(source);
      if (routes == null) {
        failed = true;
      } else if (routes.isNotEmpty) {
        return (route: routes.first, failed: failed);
      }
    }
    return (route: null, failed: failed);
  }

  /// Les routes connues, dans l'ordre des sources, 5 au plus. Une route venue
  /// de deux sources garde la première.
  Future<List<HomeRoute>> known(
    SearchMode mode, {
    required bool signedIn,
  }) async {
    final found = await Future.wait(
      _sources(mode, signedIn: signedIn).map(_safe),
    );
    final unique = <HomeRoute>[];
    for (final route in found.expand((routes) => routes ?? <HomeRoute>[])) {
      if (unique.any(
        (r) => r.sameCorridor(route.departureCity, route.arrivalCity),
      )) {
        continue;
      }
      unique.add(route);
    }
    return unique.take(_maxKnown).toList();
  }

  /// La dernière recherche à deux villes du mode, lue sur le téléphone sans
  /// aucun appel.
  HomeRoute? local(SearchMode mode) => _fromRecents(mode).firstOrNull;

  /// Met la route en tête des recherches récentes du mode.
  Future<void> remember(SearchMode mode, HomeRoute route) => _recents.add(
    SearchRecent.corridor(
      mode: mode,
      departureCity: route.departureCity,
      arrivalCity: route.arrivalCity,
    ),
  );

  /// Une alerte active et non expirée couvre-t-elle déjà cette route ? `null`
  /// si les alertes ne peuvent pas être lues.
  Future<bool?> hasActiveAlert(SearchMode mode, HomeRoute route) async {
    try {
      final alerts = await _activeAlerts(mode);
      return alerts.any(
        (a) => route.sameCorridor(a.departureCity, a.arrivalCity),
      );
    } catch (e) {
      _logFailure('home.route_alert_unreadable', e);
      return null;
    }
  }

  /// Les sources du mode, par priorité. Un visiteur n'a que ses recherches.
  List<_Source> _sources(SearchMode mode, {required bool signedIn}) {
    Future<List<HomeRoute>> recent() async => _fromRecents(mode);
    if (!signedIn) return [recent];
    Future<List<HomeRoute>> alert() => _fromAlerts(mode);
    return mode.isTrips
        ? [recent, _fromRequests, alert]
        : [_fromTrips, recent, alert];
  }

  /// `null` si la source ne peut pas être lue.
  static Future<List<HomeRoute>?> _safe(_Source source) async {
    try {
      return await source();
    } catch (e) {
      _logFailure('home.route_source_unreadable', e);
      return null;
    }
  }

  /// Le type de l'erreur seulement : son message peut porter une ville ou un
  /// identifiant.
  static void _logFailure(String message, Object error) =>
      AppLog.warn(message, data: {'error': '${error.runtimeType}'});

  /// Les personnes ouvertes et les recherches à une seule ville ne font pas
  /// une route.
  List<HomeRoute> _fromRecents(SearchMode mode) => [
    for (final r in _recents.forMode(mode))
      if ((r.departureCity, r.arrivalCity) case (
        final String from,
        final String to,
      ))
        HomeRoute(
          departureCity: from,
          arrivalCity: to,
          source: HomeRouteSource.recent,
        ),
  ];

  /// Toutes les demandes comptent, quel que soit leur statut ; le back les rend
  /// de la plus récente à la plus ancienne.
  Future<List<HomeRoute>> _fromRequests() async {
    final page = await _requests.findMine();
    return [
      for (final r in page.content)
        HomeRoute(
          departureCity: r.departureCity,
          arrivalCity: r.arrivalCity,
          source: HomeRouteSource.request,
        ),
    ];
  }

  Future<List<HomeRoute>> _fromAlerts(SearchMode mode) async => [
    for (final a in await _activeAlerts(mode))
      HomeRoute(
        departureCity: a.departureCity,
        arrivalCity: a.arrivalCity,
        source: HomeRouteSource.alert,
      ),
  ];

  Future<List<CorridorAlertModel>> _activeAlerts(SearchMode mode) async {
    final alerts = await _alerts.getMyAlerts(
      direction: mode.isTrips
          ? AlertDirection.senderWantsTrips
          : AlertDirection.travelerWantsPackages,
    );
    final now = _now();
    return alerts.where((a) => a.active && !a.isExpiredAt(now)).toList();
  }

  /// Les trajets `ACTIVE` ou `FULL` qui partent aujourd'hui ou plus tard, le
  /// plus proche d'abord.
  Future<List<HomeRoute>> _fromTrips() async {
    final mine = await _announcements.getMyAnnouncements();
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final upcoming =
        mine.announcements
            .where(
              (a) =>
                  (a.status == 'ACTIVE' || a.status == 'FULL') &&
                  !a.departureDate.isBefore(today),
            )
            .toList()
          ..sort((a, b) => a.departureDate.compareTo(b.departureDate));
    return [
      for (final a in upcoming)
        HomeRoute(
          departureCity: a.departureCity,
          arrivalCity: a.arrivalCity,
          source: HomeRouteSource.trip,
          departureDate: a.departureDate,
        ),
    ];
  }
}
