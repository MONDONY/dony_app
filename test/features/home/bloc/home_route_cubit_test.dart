import 'dart:async';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/features/home/bloc/home_route_cubit.dart';
import 'package:dony/features/home/data/home_route_repository.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/announcement_search_page.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRoutes extends Mock implements HomeRouteRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockRequests extends Mock implements PackageRequestRepository {}

class _MockFlags extends Mock implements FeatureFlagsService {}

const _route = HomeRoute(
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  source: HomeRouteSource.recent,
);

const _other = HomeRoute(
  departureCity: 'Lyon',
  arrivalCity: 'Dakar',
  source: HomeRouteSource.request,
);

/// [_other] choisie en mode trajets : mémorisée, elle est devenue une recherche
/// récente.
const _otherRecent = HomeRoute(
  departureCity: 'Lyon',
  arrivalCity: 'Dakar',
  source: HomeRouteSource.recent,
);

AnnouncementModel _trip(
  String id, {
  String travelerId = 'autre',
  String from = 'Paris',
  String to = 'Abidjan',
}) => AnnouncementModel(
  id: id,
  travelerId: travelerId,
  departureCity: from,
  arrivalCity: to,
  departureDate: DateTime(2027, 1, 5),
  availableKg: 10,
  totalKg: 10,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

PackageRequestSearchItem _parcel(String id, {String senderId = 'autre'}) =>
    PackageRequestSearchItem(
      id: id,
      departureCity: 'Paris',
      arrivalCity: 'Abidjan',
      dateToleranceDays: 0,
      weightKg: 2,
      parcelSize: ParcelSize.small,
      sender: SenderPublicProfile(
        id: senderId,
        displayName: 'Awa K.',
        averageRating: 5,
        totalRatings: 1,
        kycVerified: true,
      ),
    );

AnnouncementSearchPage _page(List<AnnouncementModel> trips, {int? total}) =>
    AnnouncementSearchPage(
      content: trips,
      totalElements: total ?? trips.length,
      page: 0,
    );

PackageRequestSearchPage _parcels(
  List<PackageRequestSearchItem> items, {
  int? total,
}) => PackageRequestSearchPage(
  content: items,
  totalElements: total ?? items.length,
  page: 0,
  size: 20,
);

typedef _Found = ({HomeRoute? route, bool failed});

_Found _found(HomeRoute? route, {bool failed = false}) =>
    (route: route, failed: failed);

void main() {
  final start = DateTime(2026, 12, 29, 15, 30);
  final today = DateTime(2026, 12, 29);

  late DateTime now;
  late _MockRoutes routes;
  late _MockAnnouncements announcements;
  late _MockRequests requests;
  late _MockFlags flags;
  late HomeRouteCubit sut;
  void Function(bool on)? late_;

  setUpAll(() {
    registerFallbackValue(SearchMode.trips);
    registerFallbackValue(_route);
  });

  /// Départs de la route demandée (`departureCity` renseignée).
  void stubTrips(Future<AnnouncementSearchPage> Function() answer) => when(
    () => announcements.searchAnnouncementsPage(
      departureCity: any(named: 'departureCity', that: isNotNull),
      arrivalCity: any(named: 'arrivalCity'),
      departureDateFrom: any(named: 'departureDateFrom'),
      sortBy: any(named: 'sortBy'),
      recordSearch: false,
    ),
  ).thenAnswer((_) => answer());

  /// Recherche par ville d'arrivée seule (les alternatives).
  void stubAlternatives(Future<AnnouncementSearchPage> Function() answer) =>
      when(
        () => announcements.searchAnnouncementsPage(
          arrivalCity: any(named: 'arrivalCity'),
          departureDateFrom: any(named: 'departureDateFrom'),
          sortBy: any(named: 'sortBy'),
          recordSearch: false,
        ),
      ).thenAnswer((_) => answer());

  void stubParcels(Future<PackageRequestSearchPage> Function() answer) => when(
    () => requests.search(
      departure: any(named: 'departure'),
      arrival: any(named: 'arrival'),
    ),
  ).thenAnswer((_) => answer());

  setUp(() {
    now = start;
    routes = _MockRoutes();
    announcements = _MockAnnouncements();
    requests = _MockRequests();
    flags = _MockFlags();
    late_ = null;

    when(() => flags.enabled(any(), onLate: any(named: 'onLate'))).thenAnswer((
      inv,
    ) async {
      late_ = inv.namedArguments[#onLate] as void Function(bool)?;
      return true;
    });
    when(
      () => routes.primary(any(), signedIn: any(named: 'signedIn')),
    ).thenAnswer((_) async => _found(_route));
    when(() => routes.remember(any(), any())).thenAnswer((_) async {});
    when(
      () => routes.hasActiveAlert(any(), any()),
    ).thenAnswer((_) async => false);
    stubTrips(() async => _page([_trip('t1')]));
    stubAlternatives(() async => _page(const []));
    stubParcels(() async => _parcels([_parcel('p1')]));

    sut = HomeRouteCubit(
      routes: routes,
      announcements: announcements,
      requests: requests,
      flags: flags,
      now: () => now,
    );
  });

  tearDown(() => sut.close());

  Future<void> trips({String? userId = 'moi'}) =>
      sut.load(SearchMode.trips, userId: userId);
  Future<void> parcels({String? userId = 'moi'}) =>
      sut.load(SearchMode.parcels, userId: userId);

  test('état de départ : section cachée', () {
    expect(sut.state.status, HomeRouteStatus.hidden);
    expect(sut.state.mode, SearchMode.trips);
  });

  test('cinq départs : ready, total 5, recherche triée par date', () async {
    stubTrips(() async => _page([for (var i = 0; i < 5; i++) _trip('t$i')]));
    final seen = <HomeRouteStatus>[];
    final sub = sut.stream.listen((s) {
      if (s.status == HomeRouteStatus.loading) expect(s.route, _route);
      seen.add(s.status);
    });

    await trips();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(seen, [HomeRouteStatus.loading, HomeRouteStatus.ready]);
    expect(sut.state.route, _route);
    expect(sut.state.trips, hasLength(5));
    expect(sut.state.total, 5);
    verify(
      () => announcements.searchAnnouncementsPage(
        departureCity: 'Paris',
        arrivalCity: 'Abidjan',
        departureDateFrom: today,
        sortBy: 'date',
        recordSearch: false,
      ),
    ).called(1);
    verifyNever(() => routes.hasActiveAlert(any(), any()));
  });

  test('ses propres trajets ne comptent pas', () async {
    stubTrips(() async => _page([_trip('t1', travelerId: 'moi')]));

    await trips();

    expect(sut.state.status, HomeRouteStatus.ready);
    expect(sut.state.trips, isEmpty);
    expect(sut.state.total, 0);
  });

  test('total : celui du serveur moins les siens de la page', () async {
    stubTrips(
      () async =>
          _page([_trip('t1', travelerId: 'moi'), _trip('t2')], total: 12),
    );

    await trips();

    expect(sut.state.total, 11);
  });

  test('total jamais inférieur au nombre de lignes gardées', () async {
    stubTrips(() async => _page([_trip('t1'), _trip('t2')], total: 0));

    await trips();

    expect(sut.state.total, 2);
  });

  test('ses propres colis ne comptent pas', () async {
    stubParcels(
      () async =>
          _parcels([_parcel('p1', senderId: 'moi'), _parcel('p2')], total: 7),
    );

    await parcels();

    expect(sut.state.parcels.map((p) => p.id), ['p2']);
    expect(sut.state.total, 6);
    verify(
      () => requests.search(departure: 'Paris', arrival: 'Abidjan'),
    ).called(1);
  });

  test('aucun départ : deux alternatives vers la même ville, et l\'alerte '
      'existante', () async {
    stubTrips(() async => _page(const []));
    stubAlternatives(
      () async => _page([
        _trip('mien', travelerId: 'moi', from: 'Lyon'),
        _trip('meme-route'),
        _trip('a1', from: 'Lyon'),
        _trip('a2', from: 'Marseille'),
        _trip('a3', from: 'Lille'),
      ]),
    );
    when(
      () => routes.hasActiveAlert(any(), any()),
    ).thenAnswer((_) async => true);

    await trips();

    expect(sut.state.alternatives.map((a) => a.id), ['a1', 'a2']);
    expect(sut.state.alertActive, isTrue);
    expect(sut.state.total, 0);
    verify(
      () => announcements.searchAnnouncementsPage(
        arrivalCity: 'Abidjan',
        departureDateFrom: today,
        sortBy: 'date',
        recordSearch: false,
      ),
    ).called(1);
    verify(() => routes.hasActiveAlert(SearchMode.trips, _route)).called(1);
  });

  test('alternatives en erreur : liste vide, section toujours là', () async {
    stubTrips(() async => _page(const []));
    stubAlternatives(() async => throw Exception('réseau'));

    await trips();

    expect(sut.state.status, HomeRouteStatus.ready);
    expect(sut.state.alternatives, isEmpty);
  });

  test('aucun colis : alerte lue, aucune alternative', () async {
    stubParcels(() async => _parcels(const []));
    when(
      () => routes.hasActiveAlert(any(), any()),
    ).thenAnswer((_) async => true);

    await parcels();

    expect(sut.state.alertActive, isTrue);
    expect(sut.state.alternatives, isEmpty);
    verify(() => routes.hasActiveAlert(SearchMode.parcels, _route)).called(1);
    verifyNever(
      () => announcements.searchAnnouncementsPage(
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        sortBy: any(named: 'sortBy'),
        recordSearch: false,
      ),
    );
  });

  test('visiteur : signedIn false, pas d\'alerte lue', () async {
    stubTrips(() async => _page(const []));

    await trips(userId: null);

    verify(() => routes.primary(SearchMode.trips, signedIn: false)).called(1);
    verifyNever(() => routes.hasActiveAlert(any(), any()));
  });

  test('aucune route : hidden', () async {
    when(
      () => routes.primary(any(), signedIn: any(named: 'signedIn')),
    ).thenAnswer((_) async => _found(null));

    await trips();

    expect(sut.state.status, HomeRouteStatus.hidden);
  });

  test('drapeau éteint : hidden, aucune recherche', () async {
    when(
      () => flags.enabled(any(), onLate: any(named: 'onLate')),
    ).thenAnswer((_) async => false);

    await trips();

    expect(sut.state.status, HomeRouteStatus.hidden);
    verify(
      () => flags.enabled(kHomeRouteFlag, onLate: any(named: 'onLate')),
    ).called(1);
    verifyZeroInteractions(announcements);
  });

  test('recherche en erreur : hidden', () async {
    stubTrips(() async => throw Exception('réseau'));

    await trips();

    expect(sut.state.status, HomeRouteStatus.hidden);
  });

  test('drapeau reçu en retard : la section apparaît', () async {
    when(() => flags.enabled(any(), onLate: any(named: 'onLate'))).thenAnswer((
      inv,
    ) async {
      late_ = inv.namedArguments[#onLate] as void Function(bool)?;
      return false;
    });
    await trips();
    expect(sut.state.status, HomeRouteStatus.hidden);

    late_!(true);
    await Future<void>.delayed(Duration.zero);

    expect(sut.state.status, HomeRouteStatus.ready);
    expect(sut.state.trips, hasLength(1));
  });

  test('la réponse de l\'ancien mode est ignorée', () async {
    final pending = Completer<AnnouncementSearchPage>();
    stubTrips(() => pending.future);
    stubParcels(() async => _parcels(const []));

    final first = trips();
    await Future<void>.delayed(Duration.zero);
    await parcels();
    pending.complete(_page([_trip('t1')]));
    await first;

    expect(sut.state.mode, SearchMode.parcels);
    expect(sut.state.trips, isEmpty);
  });

  test('changer de mode ne laisse pas l\'ancienne liste affichée', () async {
    await trips();
    final pending = Completer<_Found>();
    when(
      () => routes.primary(any(), signedIn: any(named: 'signedIn')),
    ).thenAnswer((_) => pending.future);

    final next = parcels();

    expect(sut.state.mode, SearchMode.parcels);
    expect(sut.state.status, HomeRouteStatus.hidden);
    expect(sut.state.trips, isEmpty);
    pending.complete(_found(_route));
    await next;
  });

  test(
    'rechargement de la même route : affichage et expanded gardés',
    () async {
      await trips();
      sut.expand();
      final pending = Completer<AnnouncementSearchPage>();
      stubTrips(() => pending.future);

      final reload = trips();
      await Future<void>.delayed(Duration.zero);
      expect(sut.state.status, HomeRouteStatus.ready);
      expect(sut.state.trips.single.id, 't1');

      pending.complete(_page([_trip('t2')]));
      await reload;

      expect(sut.state.trips.single.id, 't2');
      expect(sut.state.expanded, isTrue);
    },
  );

  test('rechargement en erreur : on garde l\'affichage', () async {
    await trips();
    stubTrips(() async => throw Exception('réseau'));

    await trips();

    expect(sut.state.status, HomeRouteStatus.ready);
    expect(sut.state.trips.single.id, 't1');
  });

  test('autre compte et erreur : rien de l\'ancien compte', () async {
    await trips();
    stubTrips(() async => throw Exception('réseau'));

    await trips(userId: 'quelqu-un');

    expect(sut.state.status, HomeRouteStatus.hidden);
    expect(sut.state.trips, isEmpty);
  });

  test('choose en trajets mémorise la route et la charge', () async {
    await trips();
    sut.expand();

    await sut.choose(_other);

    verify(() => routes.remember(SearchMode.trips, _other)).called(1);
    expect(sut.state.route, _otherRecent);
    expect(sut.state.expanded, isFalse);
    verify(
      () => announcements.searchAnnouncementsPage(
        departureCity: 'Lyon',
        arrivalCity: 'Dakar',
        departureDateFrom: today,
        sortBy: 'date',
        recordSearch: false,
      ),
    ).called(1);
  });

  test('choose en colis ne mémorise pas mais reste prioritaire, jusqu\'au '
      'changement de compte', () async {
    await parcels();
    await sut.choose(_other);

    verifyNever(() => routes.remember(any(), any()));
    expect(sut.state.route, _other);

    await trips();
    await parcels();
    expect(sut.state.route, _other);

    await parcels(userId: 'quelqu-un');
    expect(sut.state.route, _route);
  });

  test('choose ignore la réponse du chargement précédent', () async {
    final pending = Completer<AnnouncementSearchPage>();
    stubTrips(() => pending.future);
    final first = trips();
    await Future<void>.delayed(Duration.zero);
    stubTrips(() async => _page([_trip('choisi')]));

    await sut.choose(_other);
    pending.complete(_page([_trip('ancien')]));
    await first;

    expect(sut.state.route, _otherRecent);
    expect(sut.state.trips.single.id, 'choisi');
  });

  test('knownRoutes lit avec le mode et le compte du dernier load', () async {
    when(
      () => routes.known(any(), signedIn: any(named: 'signedIn')),
    ).thenAnswer((_) async => [_route, _other]);
    await parcels(userId: null);

    expect(await sut.knownRoutes(), [_route, _other]);
    verify(() => routes.known(SearchMode.parcels, signedIn: false)).called(1);
  });

  test('expand et alertCreated', () async {
    stubTrips(() async => _page(const []));
    await trips();
    expect(sut.state.expanded, isFalse);
    expect(sut.state.alertActive, isFalse);
    when(
      () => routes.hasActiveAlert(any(), any()),
    ).thenAnswer((_) async => true);

    sut.expand();
    await sut.alertCreated();

    expect(sut.state.expanded, isTrue);
    expect(sut.state.alertActive, isTrue);
  });

  group('route illisible au rechargement', () {
    void stubRoute(HomeRoute? route, {bool failed = false}) => when(
      () => routes.primary(any(), signedIn: any(named: 'signedIn')),
    ).thenAnswer((_) async => _found(route, failed: failed));

    Future<void> keepsDisplay(
      Future<void> Function() load, {
      required HomeRoute shown,
      required HomeRoute? fallback,
    }) async {
      stubRoute(shown);
      await load();
      sut.expand();
      final before = sut.state;
      final seen = <HomeRouteState>[];
      final sub = sut.stream.listen(seen.add);
      stubRoute(fallback, failed: true);

      await load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(seen, isEmpty);
      expect(sut.state, before);
    }

    test('trajets, route venue d\'une demande : affichage gardé', () async {
      await keepsDisplay(trips, shown: _other, fallback: null);
      expect(sut.state.trips, isNotEmpty);
    });

    test('colis, route venue d\'un trajet, recherche récente présente : pas '
        'de bascule', () async {
      final fromTrip = HomeRoute(
        departureCity: 'Paris',
        arrivalCity: 'Bamako',
        source: HomeRouteSource.trip,
        departureDate: DateTime(2027, 1, 5),
      );

      await keepsDisplay(parcels, shown: fromTrip, fallback: _route);

      expect(sut.state.route, fromTrip);
    });

    test('même route trouvée malgré un échec : résultats rafraîchis, route '
        'affichée gardée', () async {
      stubRoute(_route);
      await trips();
      stubTrips(() async => _page([_trip('t2')]));
      stubRoute(
        const HomeRoute(
          departureCity: ' paris',
          arrivalCity: 'ABIDJAN',
          source: HomeRouteSource.alert,
        ),
        failed: true,
      );

      await trips();

      expect(sut.state.trips.single.id, 't2');
      expect(sut.state.route, _route);
    });

    test('première lecture : la route trouvée malgré un échec sert', () async {
      stubRoute(_route, failed: true);

      await trips();

      expect(sut.state.status, HomeRouteStatus.ready);
      expect(sut.state.route, _route);
    });

    test('première lecture en échec sans route : hidden', () async {
      stubRoute(null, failed: true);

      await trips();

      expect(sut.state.status, HomeRouteStatus.hidden);
    });
  });

  group('drapeau', () {
    void stubFlag(Future<bool> Function() answer) =>
        when(
          () => flags.enabled(any(), onLate: any(named: 'onLate')),
        ).thenAnswer((inv) {
          late_ = inv.namedArguments[#onLate] as void Function(bool)?;
          return answer();
        });

    void verifyNoRepository() {
      verifyZeroInteractions(routes);
      verifyZeroInteractions(announcements);
      verifyZeroInteractions(requests);
    }

    test('éteint : aucun appel aux dépôts', () async {
      stubFlag(() async => false);

      await trips();
      await parcels();

      verifyNoRepository();
    });

    test('une fois vrai, il n\'est plus relu', () async {
      await trips();
      stubFlag(() async => false);

      await trips();

      expect(sut.state.status, HomeRouteStatus.ready);
      verify(
        () => flags.enabled(any(), onLate: any(named: 'onLate')),
      ).called(1);
    });

    test('changement de compte : relu pour le nouveau, éteint pour lui la '
        'section disparaît', () async {
      await trips();
      expect(sut.state.status, HomeRouteStatus.ready);
      clearInteractions(announcements);
      stubFlag(() async => false);

      await trips(userId: 'quelqu-un');

      expect(sut.state.status, HomeRouteStatus.hidden);
      verifyZeroInteractions(announcements);
    });

    test('interrupteurs rechargés : relu, affichage gardé pendant la lecture, '
        'puis caché s\'il est éteint', () async {
      await trips();
      final flag = Completer<bool>();
      stubFlag(() => flag.future);

      sut.flagsReloaded();
      final reload = sut.refresh(SearchMode.trips, userId: 'moi');
      await Future<void>.delayed(Duration.zero);
      expect(sut.state.status, HomeRouteStatus.ready);
      flag.complete(false);
      await reload;

      expect(sut.state.status, HomeRouteStatus.hidden);
    });

    test('interrupteurs rechargés, toujours allumé : chargement normal, puis '
        'gardé', () async {
      await trips();
      stubTrips(() async => _page([_trip('t2')]));

      sut.flagsReloaded();
      await sut.refresh(SearchMode.trips, userId: 'moi');
      expect(sut.state.trips.single.id, 't2');
      await trips();

      verify(
        () => flags.enabled(any(), onLate: any(named: 'onLate')),
      ).called(2);
    });

    test('relecture doublée par un changement de mode : le nouveau chargement '
        'la fait', () async {
      await trips();
      final answers = [Completer<bool>().future, Future.value(false)];
      stubFlag(() => answers.removeAt(0));

      sut.flagsReloaded();
      unawaited(trips());
      await parcels();

      expect(answers, isEmpty);
      expect(sut.state.status, HomeRouteStatus.hidden);
    });

    test('choose avec drapeau éteint mémorise et reste hidden', () async {
      stubFlag(() async => false);
      await trips();

      await sut.choose(_other);

      expect(sut.state.status, HomeRouteStatus.hidden);
      verify(() => routes.remember(SearchMode.trips, _other)).called(1);
      verifyNever(
        () => routes.primary(any(), signedIn: any(named: 'signedIn')),
      );
      verifyZeroInteractions(announcements);
    });

    test('choose pendant la lecture du drapeau : la route choisie en colis '
        's\'affiche', () async {
      final flag = Completer<bool>();
      stubFlag(() => flag.future);
      final load = parcels();

      await sut.choose(_other);
      flag.complete(true);
      await load;

      expect(sut.state.status, HomeRouteStatus.ready);
      expect(sut.state.route, _other);
    });

    for (final (change, next) in <(String, Future<void> Function())>[
      ('de mode', () => parcels()),
      ('de compte', () => trips(userId: 'quelqu-un')),
    ]) {
      test('reçu en retard après un changement $change : ignoré', () async {
        stubFlag(() async => false);
        await trips();
        final first = late_!;
        await next();
        final current = sut.state;

        first(true);
        await Future<void>.delayed(Duration.zero);

        expect(sut.state, current);
        verifyNoRepository();
      });
    }

    test('close pendant sa lecture : rien n\'est chargé', () async {
      final flag = Completer<bool>();
      stubFlag(() => flag.future);
      final load = trips();

      await sut.close();
      flag.complete(true);

      await expectLater(load, completes);
      verifyNoRepository();
    });
  });

  test('close pendant la lecture de la route', () async {
    final pending = Completer<_Found>();
    when(
      () => routes.primary(any(), signedIn: any(named: 'signedIn')),
    ).thenAnswer((_) => pending.future);
    final load = trips();
    await Future<void>.delayed(Duration.zero);

    await sut.close();
    pending.complete(_found(_route));

    await expectLater(load, completes);
    verifyZeroInteractions(announcements);
  });

  test('un load lancé pendant un choose l\'emporte', () async {
    await trips();
    final remembered = Completer<void>();
    when(
      () => routes.remember(any(), any()),
    ).thenAnswer((_) => remembered.future);

    final choose = sut.choose(_other);
    await parcels();
    remembered.complete();
    await choose;

    expect(sut.state.mode, SearchMode.parcels);
    expect(sut.state.route, _route);
    verifyNever(
      () => announcements.searchAnnouncementsPage(
        departureCity: 'Lyon',
        arrivalCity: 'Dakar',
        departureDateFrom: today,
        sortBy: 'date',
        recordSearch: false,
      ),
    );
  });

  test(
    'réponse réussie de l\'ancien compte arrivée en retard : jetée',
    () async {
      final pending = Completer<AnnouncementSearchPage>();
      stubTrips(() => pending.future);
      final first = trips();
      await Future<void>.delayed(Duration.zero);
      stubTrips(() async => _page([_trip('nouveau')]));

      await trips(userId: 'quelqu-un');
      pending.complete(_page([_trip('ancien')]));
      await first;

      expect(sut.state.trips.single.id, 'nouveau');
    },
  );

  group('alerte au rechargement', () {
    Future<void> emptyWithAlert(bool? Function() alert) async {
      stubTrips(() async => _page(const []));
      when(
        () => routes.hasActiveAlert(any(), any()),
      ).thenAnswer((_) async => alert());
      await trips();
    }

    test('créée pendant le rechargement : reste active', () async {
      await emptyWithAlert(() => false);
      final pending = Completer<AnnouncementSearchPage>();
      stubTrips(() => pending.future);

      final reload = trips();
      await Future<void>.delayed(Duration.zero);
      // La lecture faite après la création fait foi ; celle du chargement peut
      // dater d'avant.
      final answers = [true, false];
      when(
        () => routes.hasActiveAlert(any(), any()),
      ).thenAnswer((_) async => answers.removeAt(0));
      await sut.alertCreated();
      pending.complete(_page(const []));
      await reload;

      expect(answers, isEmpty);
      expect(sut.state.alertActive, isTrue);
    });

    test(
      'enregistrée pour d\'autres villes : la route reste sans alerte',
      () async {
        await emptyWithAlert(() => false);

        await sut.alertCreated();

        expect(sut.state.alertActive, isFalse);
        verify(() => routes.hasActiveAlert(SearchMode.trips, _route)).called(2);
      },
    );

    test(
      'lecture en échec après l\'enregistrement : marquée d\'office',
      () async {
        bool? read = false;
        await emptyWithAlert(() => read);
        read = null;

        await sut.alertCreated();

        expect(sut.state.alertActive, isTrue);
      },
    );

    test('réponse arrivée après un changement de route : jetée', () async {
      await emptyWithAlert(() => false);
      final answer = Completer<bool?>();
      when(
        () => routes.hasActiveAlert(any(), any()),
      ).thenAnswer((_) => answer.future);
      final created = sut.alertCreated();
      when(
        () => routes.hasActiveAlert(any(), any()),
      ).thenAnswer((_) async => false);

      await sut.choose(_other);
      answer.complete(true);
      await created;

      expect(sut.state.route, _otherRecent);
      expect(sut.state.alertActive, isFalse);
    });

    test('créée pendant un rechargement qui change de route : la nouvelle '
        'n\'est pas marquée', () async {
      await emptyWithAlert(() => false);
      final pending = Completer<_Found>();
      when(
        () => routes.primary(any(), signedIn: any(named: 'signedIn')),
      ).thenAnswer((_) => pending.future);

      bool? read = true;
      when(
        () => routes.hasActiveAlert(any(), any()),
      ).thenAnswer((_) async => read);

      final reload = trips();
      await Future<void>.delayed(Duration.zero);
      await sut.alertCreated();
      expect(sut.state.alertActive, isTrue);
      read = false;
      pending.complete(_found(_other));
      await reload;

      expect(sut.state.route, _other);
      expect(sut.state.alertActive, isFalse);
    });

    test('lecture en échec : on garde la valeur connue', () async {
      bool? read = true;
      await emptyWithAlert(() => read);
      read = null;

      await trips();

      expect(sut.state.alertActive, isTrue);
    });

    test('supprimée depuis : la lecture réussie fait foi', () async {
      bool? read = true;
      await emptyWithAlert(() => read);
      read = false;

      await trips();

      expect(sut.state.alertActive, isFalse);
    });

    test('une autre route ne reprend pas l\'alerte', () async {
      bool? read = true;
      await emptyWithAlert(() => read);
      read = null;

      await sut.choose(_other);

      expect(sut.state.alertActive, isFalse);
    });
  });

  group('retour sur l\'accueil', () {
    Future<void> back({SearchMode mode = SearchMode.trips}) =>
        sut.refresh(mode, userId: 'moi');

    void expectReads(int count) => count == 0
        ? verifyNever(
            () => routes.primary(any(), signedIn: any(named: 'signedIn')),
          )
        : verify(
            () => routes.primary(any(), signedIn: any(named: 'signedIn')),
          ).called(count);

    void stubLocal(HomeRoute? route) =>
        when(() => routes.local(any())).thenReturn(route);

    test('moins de 60 s : pas de relecture ; ensuite, si', () async {
      stubLocal(_route);
      await trips();
      expectReads(1);

      now = start.add(const Duration(seconds: 59));
      await back();
      expectReads(0);

      now = start.add(const Duration(seconds: 60));
      await back();
      expectReads(1);
    });

    test('route locale changée : relue', () async {
      stubLocal(_route);
      await trips();
      expectReads(1);
      stubLocal(_otherRecent);

      await back();

      expectReads(1);
    });

    test(
      'recherche validée (invalidate) : relue même sans changement',
      () async {
        await trips();
        expectReads(1);

        sut.invalidate();
        await back();

        expectReads(1);
      },
    );

    test('alerte créée : relue', () async {
      stubTrips(() async => _page(const []));
      await trips();
      expectReads(1);

      await sut.alertCreated();
      await back();

      expectReads(1);
    });

    test(
      'route choisie : sa lecture compte, pas de seconde au retour',
      () async {
        await parcels();
        await sut.choose(_other);
        clearInteractions(requests);

        await back(mode: SearchMode.parcels);

        verifyZeroInteractions(requests);
        expect(sut.state.route, _other);
      },
    );

    test('autre mode ou autre compte : relue', () async {
      await trips();
      expectReads(1);
      await back(mode: SearchMode.parcels);
      expectReads(1);
      await sut.refresh(SearchMode.parcels, userId: 'quelqu-un');
      expectReads(1);
    });

    test('dernière lecture en échec, ou section cachée : relue', () async {
      stubTrips(() async => throw Exception('réseau'));
      await trips();
      expectReads(1);
      expect(sut.state.status, HomeRouteStatus.hidden);

      stubTrips(() async => _page([_trip('t1')]));
      await back();
      expectReads(1);
      expect(sut.state.status, HomeRouteStatus.ready);

      now = start.add(const Duration(seconds: 70));
      stubTrips(() async => throw Exception('réseau'));
      await back();
      expectReads(1);
      await back();
      expectReads(1);
    });

    test('route trouvée avec une source illisible : relue', () async {
      when(
        () => routes.primary(any(), signedIn: any(named: 'signedIn')),
      ).thenAnswer((_) async => _found(_route, failed: true));
      await trips();
      expectReads(1);

      await back();

      expectReads(1);
    });
  });

  test('aucune émission après close', () async {
    final pending = Completer<AnnouncementSearchPage>();
    stubTrips(() => pending.future);
    final load = trips();
    await Future<void>.delayed(Duration.zero);

    await sut.close();
    pending.complete(_page([_trip('t1')]));

    await expectLater(load, completes);
    expect(() => sut.expand(), returnsNormally);
    expect(() => sut.alertCreated(), returnsNormally);
  });
}
