import 'package:dony/features/corridor_alerts/data/corridor_alert_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/home/data/home_route_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _MockBox extends Mock implements Box<dynamic> {}

class _MockRequests extends Mock implements PackageRequestRepository {}

class _MockAlerts extends Mock implements CorridorAlertRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

/// Box Hive en mémoire.
_MockBox _memoryBox(Map<dynamic, dynamic> content) {
  final box = _MockBox();
  when(
    () => box.get(any(), defaultValue: any(named: 'defaultValue')),
  ).thenAnswer((inv) => content[inv.positionalArguments.first]);
  when(() => box.put(any(), any())).thenAnswer((inv) async {
    content[inv.positionalArguments[0]] = inv.positionalArguments[1];
  });
  return box;
}

PackageRequest _request(String from, String to) => PackageRequest(
  id: 'r-$from-$to',
  senderId: 's',
  departureCity: from,
  arrivalCity: to,
  dateToleranceDays: 0,
  weightKg: 2,
  parcelSize: ParcelSize.small,
  transportMode: TransportMode.plane,
  status: PackageRequestStatus.cancelled,
  createdAt: DateTime(2026, 12),
);

CorridorAlertModel _alert(
  String from,
  String to, {
  bool active = true,
  DateTime? dateTo,
}) => CorridorAlertModel(
  id: 'a-$from-$to',
  departureCity: from,
  arrivalCity: to,
  active: active,
  dateTo: dateTo,
  createdAt: DateTime(2026, 12),
);

AnnouncementModel _trip(
  String from,
  String to,
  DateTime date, {
  String status = 'ACTIVE',
}) => AnnouncementModel(
  id: 't-$from-$to-$date',
  travelerId: 'v',
  departureCity: from,
  arrivalCity: to,
  departureDate: date,
  availableKg: 10,
  totalKg: 10,
  status: status,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

void main() {
  final now = DateTime(2026, 12, 29, 15, 30);

  late SearchRecentsStore recents;
  late _MockRequests requests;
  late _MockAlerts alerts;
  late _MockAnnouncements announcements;
  late HomeRouteRepository sut;

  void stubRequests(List<PackageRequest> list) =>
      when(() => requests.findMine()).thenAnswer(
        (_) async => PackageRequestPage(
          content: list,
          totalElements: list.length,
          page: 0,
          size: 20,
        ),
      );

  void stubAlerts(AlertDirection direction, List<CorridorAlertModel> list) =>
      when(
        () => alerts.getMyAlerts(direction: direction),
      ).thenAnswer((_) async => list);

  void stubTrips(List<AnnouncementModel> list) => when(
    () => announcements.getMyAnnouncements(),
  ).thenAnswer((_) async => (announcements: list, totalElements: list.length));

  Future<void> addRecent(
    String? from,
    String? to, {
    SearchMode mode = SearchMode.trips,
  }) => recents.add(
    SearchRecent.corridor(mode: mode, departureCity: from, arrivalCity: to),
  );

  setUp(() {
    recents = SearchRecentsStore(_memoryBox({}));
    requests = _MockRequests();
    alerts = _MockAlerts();
    announcements = _MockAnnouncements();
    stubRequests(const []);
    stubAlerts(AlertDirection.senderWantsTrips, const []);
    stubAlerts(AlertDirection.travelerWantsPackages, const []);
    stubTrips(const []);
    sut = HomeRouteRepository(
      recents: recents,
      requests: requests,
      alerts: alerts,
      announcements: announcements,
      now: () => now,
    );
  });

  test('local : la première recherche à deux villes du mode, sans appel '
      'réseau', () async {
    expect(sut.local(SearchMode.trips), isNull);
    await addRecent('Paris', 'Abidjan');
    await addRecent('Lyon', null);

    expect(
      sut.local(SearchMode.trips),
      const HomeRoute(
        departureCity: 'Paris',
        arrivalCity: 'Abidjan',
        source: HomeRouteSource.recent,
      ),
    );
    expect(sut.local(SearchMode.parcels), isNull);
    verifyZeroInteractions(requests);
    verifyZeroInteractions(alerts);
    verifyZeroInteractions(announcements);
  });

  group('primary', () {
    test('une recherche récente gagne, sans aucun appel réseau', () async {
      await addRecent('Paris', 'Abidjan');

      final route = (await sut.primary(SearchMode.trips, signedIn: true)).route;

      expect(
        route,
        const HomeRoute(
          departureCity: 'Paris',
          arrivalCity: 'Abidjan',
          source: HomeRouteSource.recent,
        ),
      );
      verifyNever(() => requests.findMine());
      verifyZeroInteractions(alerts);
      verifyZeroInteractions(announcements);
    });

    test('une recherche avec une seule ville est ignorée', () async {
      await addRecent('Paris', 'Dakar');
      await addRecent('Lyon', null);
      await addRecent(null, 'Bamako');
      await recents.add(
        const SearchRecent.person(
          mode: SearchMode.trips,
          personId: 'p',
          personName: 'Awa D.',
        ),
      );

      final route = (await sut.primary(SearchMode.trips, signedIn: true)).route;

      expect(route?.arrivalCity, 'Dakar');
    });

    test('sans recherche : la dernière demande, puis l\'alerte '
        'senderWantsTrips active', () async {
      stubRequests([_request('Paris', 'Douala'), _request('Paris', 'Dakar')]);
      stubAlerts(AlertDirection.senderWantsTrips, [_alert('Lyon', 'Bamako')]);

      final fromRequest = (await sut.primary(
        SearchMode.trips,
        signedIn: true,
      )).route;
      stubRequests(const []);
      final fromAlert = (await sut.primary(
        SearchMode.trips,
        signedIn: true,
      )).route;

      expect(fromRequest?.arrivalCity, 'Douala');
      expect(fromRequest?.source, HomeRouteSource.request);
      expect(fromAlert?.arrivalCity, 'Bamako');
      expect(fromAlert?.source, HomeRouteSource.alert);
    });

    test('une alerte en pause ou expirée est ignorée', () async {
      stubAlerts(AlertDirection.senderWantsTrips, [
        _alert('Paris', 'Dakar', active: false),
        _alert('Paris', 'Douala', dateTo: DateTime(2026, 12, 28)),
        _alert('Paris', 'Bamako', dateTo: DateTime(2026, 12, 29)),
      ]);

      final route = (await sut.primary(SearchMode.trips, signedIn: true)).route;

      expect(route?.arrivalCity, 'Bamako');
    });

    test('mode colis : le prochain trajet ACTIVE ou FULL à venir passe avant '
        'les recherches', () async {
      await addRecent('Paris', 'Douala', mode: SearchMode.parcels);
      stubTrips([
        _trip('Paris', 'Dakar', DateTime(2026, 12, 20)),
        _trip('Paris', 'Bamako', DateTime(2027, 1, 10)),
        _trip('Paris', 'Abidjan', DateTime(2027, 1, 2), status: 'FULL'),
        _trip('Lyon', 'Dakar', DateTime(2026, 12, 30), status: 'CANCELLED'),
      ]);

      final route = (await sut.primary(
        SearchMode.parcels,
        signedIn: true,
      )).route;

      expect(
        route,
        HomeRoute(
          departureCity: 'Paris',
          arrivalCity: 'Abidjan',
          source: HomeRouteSource.trip,
          departureDate: DateTime(2027, 1, 2),
        ),
      );
      verifyZeroInteractions(alerts);
    });

    test('mode colis : un trajet parti aujourd\'hui compte encore', () async {
      stubTrips([_trip('Paris', 'Dakar', DateTime(2026, 12, 29))]);

      final route = (await sut.primary(
        SearchMode.parcels,
        signedIn: true,
      )).route;

      expect(route?.source, HomeRouteSource.trip);
    });

    test('mode colis sans trajet ni recherche : l\'alerte '
        'travelerWantsPackages', () async {
      await addRecent('Paris', 'Douala');
      stubAlerts(AlertDirection.travelerWantsPackages, [
        _alert('Paris', 'Dakar'),
      ]);

      final route = (await sut.primary(
        SearchMode.parcels,
        signedIn: true,
      )).route;

      expect(route?.arrivalCity, 'Dakar');
      expect(route?.source, HomeRouteSource.alert);
      verifyNever(() => requests.findMine());
    });

    test('une source en erreur laisse la main à la suivante, et le '
        'dit', () async {
      when(() => requests.findMine()).thenThrow(Exception('réseau'));
      stubAlerts(AlertDirection.senderWantsTrips, [_alert('Paris', 'Dakar')]);

      final found = await sut.primary(SearchMode.trips, signedIn: true);

      expect(found.route?.source, HomeRouteSource.alert);
      expect(found.failed, isTrue);
    });

    test(
      'toutes les sources en erreur : aucune route, mais un échec',
      () async {
        when(() => requests.findMine()).thenThrow(Exception('réseau'));
        when(
          () => alerts.getMyAlerts(direction: AlertDirection.senderWantsTrips),
        ).thenThrow(Exception('réseau'));

        final found = await sut.primary(SearchMode.trips, signedIn: true);

        expect(found.route, isNull);
        expect(found.failed, isTrue);
      },
    );

    test('une source jamais consultée ne compte pas', () async {
      await addRecent('Paris', 'Abidjan');
      when(() => requests.findMine()).thenThrow(Exception('réseau'));

      final found = await sut.primary(SearchMode.trips, signedIn: true);

      expect(found.failed, isFalse);
    });

    test('rien nulle part : null', () async {
      final found = await sut.primary(SearchMode.trips, signedIn: true);

      expect(found.route, isNull);
      expect(found.failed, isFalse);
    });

    test('visiteur : seulement les recherches récentes', () async {
      for (final mode in SearchMode.values) {
        expect((await sut.primary(mode, signedIn: false)).route, isNull);
        expect(await sut.known(mode, signedIn: false), isEmpty);
      }
      await addRecent('Paris', 'Dakar');

      final route = (await sut.primary(
        SearchMode.trips,
        signedIn: false,
      )).route;

      expect(route?.source, HomeRouteSource.recent);
      verifyZeroInteractions(requests);
      verifyZeroInteractions(alerts);
      verifyZeroInteractions(announcements);
    });
  });

  group('known', () {
    test('« Paris » et « paris  » ne font qu\'une route', () async {
      await addRecent('Paris', 'Dakar');
      stubRequests([_request('paris ', ' DAKAR'), _request('Dakar', 'Paris')]);

      final routes = await sut.known(SearchMode.trips, signedIn: true);

      expect(routes, const [
        HomeRoute(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          source: HomeRouteSource.recent,
        ),
        HomeRoute(
          departureCity: 'Dakar',
          arrivalCity: 'Paris',
          source: HomeRouteSource.request,
        ),
      ]);
    });

    test('5 routes au plus', () async {
      stubRequests([for (var i = 0; i < 8; i++) _request('Paris', 'Ville $i')]);

      final routes = await sut.known(SearchMode.trips, signedIn: true);

      expect(routes.map((r) => r.arrivalCity), [
        for (var i = 0; i < 5; i++) 'Ville $i',
      ]);
    });

    test('mode colis : trajets par date croissante, puis recherches, puis '
        'alertes', () async {
      await addRecent('Paris', 'Douala', mode: SearchMode.parcels);
      stubAlerts(AlertDirection.travelerWantsPackages, [
        _alert('Lyon', 'Bamako'),
      ]);
      stubTrips([
        _trip('Paris', 'Dakar', DateTime(2027, 1, 10)),
        _trip('Paris', 'Abidjan', DateTime(2027, 1, 2)),
      ]);

      final routes = await sut.known(SearchMode.parcels, signedIn: true);

      expect(routes.map((r) => r.arrivalCity), [
        'Abidjan',
        'Dakar',
        'Douala',
        'Bamako',
      ]);
      verifyNever(() => requests.findMine());
    });

    test('une source en erreur est ignorée', () async {
      when(() => requests.findMine()).thenThrow(Exception('réseau'));
      await addRecent('Paris', 'Dakar');
      stubAlerts(AlertDirection.senderWantsTrips, [_alert('Lyon', 'Bamako')]);

      final routes = await sut.known(SearchMode.trips, signedIn: true);

      expect(routes.map((r) => r.arrivalCity), ['Dakar', 'Bamako']);
    });
  });

  test(
    'remember met la route en tête des recherches récentes du mode',
    () async {
      await addRecent('Paris', 'Dakar');

      await sut.remember(
        SearchMode.trips,
        const HomeRoute(
          departureCity: 'Lyon',
          arrivalCity: 'Bamako',
          source: HomeRouteSource.alert,
        ),
      );

      expect(recents.forMode(SearchMode.trips).first.departureCity, 'Lyon');
      expect(recents.forMode(SearchMode.parcels), isEmpty);
    },
  );

  group('hasActiveAlert', () {
    const route = HomeRoute(
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      source: HomeRouteSource.recent,
    );

    test('ignore la casse', () async {
      stubAlerts(AlertDirection.senderWantsTrips, [_alert('PARIS ', 'dakar')]);

      expect(await sut.hasActiveAlert(SearchMode.trips, route), isTrue);
      expect(await sut.hasActiveAlert(SearchMode.parcels, route), isFalse);
    });

    test('faux pour une alerte en pause, expirée ou en sens inverse', () async {
      stubAlerts(AlertDirection.senderWantsTrips, [
        _alert('Paris', 'Dakar', active: false),
        _alert('Paris', 'Dakar', dateTo: DateTime(2026, 12, 28)),
        _alert('Dakar', 'Paris'),
      ]);

      expect(await sut.hasActiveAlert(SearchMode.trips, route), isFalse);
    });

    test('illisible (null) en cas d\'erreur', () async {
      when(
        () => alerts.getMyAlerts(direction: AlertDirection.senderWantsTrips),
      ).thenThrow(Exception('réseau'));

      expect(await sut.hasActiveAlert(SearchMode.trips, route), isNull);
    });
  });
}
