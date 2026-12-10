import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/home/bloc/composer_quick_search_cubit.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _MockCities extends Mock implements CityRepository {}

class _MockPeople extends Mock implements PeopleSearchRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MemoryBox extends Fake implements Box<dynamic> {
  final map = <dynamic, dynamic>{};
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) => map[key] ?? defaultValue;
  @override
  Future<void> put(dynamic key, dynamic value) async => map[key] = value;
}

const _dakar = CityModel(
  name: 'Dakar',
  countryCode: 'SN',
  countryName: 'Sénégal',
  lat: 0,
  lng: 0,
);

const _koro = PersonHit(
  id: 'u-koro',
  displayName: 'Koro D.',
  listingCount: 1,
  listings: [],
);

void main() {
  late _MockCities cities;
  late _MockPeople people;
  late _MockAnalytics analytics;
  late _MemoryBox box;

  setUp(() {
    cities = _MockCities();
    people = _MockPeople();
    analytics = _MockAnalytics();
    box = _MemoryBox();
    when(() => cities.searchCities(any())).thenAnswer((_) async => [_dakar]);
    when(() => people.travelers(any())).thenAnswer((_) async => [_koro]);
    when(() => people.authors(any())).thenAnswer((_) async => [_koro]);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  ComposerQuickSearchCubit build({SearchMode mode = SearchMode.trips}) =>
      ComposerQuickSearchCubit(
        mode: mode,
        cities: cities,
        people: people,
        recents: SearchRecentsStore(box),
        analytics: analytics,
        debounce: Duration.zero,
      );

  test('trajets : villes et voyageurs après la frappe', () async {
    final cubit = build();
    cubit.queryChanged(' ko ');
    await pumpEventQueue();
    expect(cubit.state.query, 'ko');
    expect(cubit.state.cities, [_dakar]);
    expect(cubit.state.people, [_koro]);
    verify(() => people.travelers('ko')).called(1);
    verifyNever(() => people.authors(any()));
  });

  test('colis : auteurs des demandes, pas les voyageurs', () async {
    final cubit = build(mode: SearchMode.parcels);
    cubit.queryChanged('nd');
    await pumpEventQueue();
    verify(() => people.authors('nd')).called(1);
    verifyNever(() => people.travelers(any()));
  });

  test('un caractère : rien n est demandé', () async {
    final cubit = build();
    cubit.queryChanged('k');
    await pumpEventQueue();
    verifyNever(() => cities.searchCities(any()));
    expect(cubit.state.active, isTrue);
  });

  test('numéro DON reconnu, sans requête', () async {
    final cubit = build();
    cubit.queryChanged('don-ab1234');
    await pumpEventQueue();
    expect(cubit.state.trackingNumber, 'DON-AB1234');
    verifyNever(() => cities.searchCities(any()));
  });

  test(
    'recherche par nom indisponible : section masquée pour la session',
    () async {
      when(() => people.travelers(any())).thenAnswer((_) async => null);
      final cubit = build();
      cubit.queryChanged('ko');
      await pumpEventQueue();
      expect(cubit.state.peopleAvailable, isFalse);
      expect(cubit.state.cities, [_dakar]);
    },
  );

  test(
    'échec des villes ou des personnes : pas d exception, listes vides',
    () async {
      when(() => cities.searchCities(any())).thenThrow(Exception('x'));
      when(() => people.travelers(any())).thenThrow(Exception('y'));
      final cubit = build();
      cubit.queryChanged('ko');
      await pumpEventQueue();
      expect(cubit.state.cities, isEmpty);
      expect(cubit.state.people, isEmpty);
      expect(cubit.state.peopleAvailable, isTrue);
    },
  );

  test('frappe plus récente : l ancienne réponse est ignorée', () async {
    final cubit = ComposerQuickSearchCubit(
      mode: SearchMode.trips,
      cities: cities,
      people: people,
      recents: SearchRecentsStore(box),
      analytics: analytics,
      debounce: const Duration(milliseconds: 20),
    );
    cubit
      ..queryChanged('ko')
      ..queryChanged('');
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cubit.state.query, '');
    expect(cubit.state.cities, isEmpty);
    verifyNever(() => cities.searchCities(any()));
  });

  test(
    'Récemment : voyageur gardé en trajets, jamais un auteur en colis',
    () async {
      final trips = build();
      await trips.rememberPerson(_koro);
      expect(trips.state.recents.single.personId, 'u-koro');

      final parcels = build(mode: SearchMode.parcels);
      await parcels.rememberPerson(_koro);
      expect(parcels.state.recents, isEmpty);
    },
  );

  test(
    'Récemment : une recherche de villes, sans doublon, six au plus',
    () async {
      final cubit = build();
      for (var i = 0; i < 8; i++) {
        await cubit.rememberCorridor(departure: 'Paris', arrival: 'Ville $i');
      }
      await cubit.rememberCorridor(departure: 'Paris', arrival: 'Ville 7');
      await cubit.rememberCorridor();
      expect(cubit.state.recents, hasLength(SearchRecentsStore.max));
      expect(cubit.state.recents.first.arrivalCity, 'Ville 7');
      expect(box.map[HiveService.kSearchRecents], isA<List<dynamic>>());
    },
  );

  test('mesure : suggestion, raccourci et destination', () {
    final cubit = build()
      ..resultTapped('city')
      ..recentTapped(
        const SearchRecent.corridor(mode: SearchMode.trips, arrivalCity: 'D'),
      )
      ..destinationTapped();
    expect(cubit.mode, SearchMode.trips);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.searchQuickResultTapped,
        properties: {'kind': 'city', 'mode': 'trips', 'experience': 'test'},
      ),
    ).called(1);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.searchRecentTapped,
        properties: {'kind': 'corridor', 'mode': 'trips', 'experience': 'test'},
      ),
    ).called(1);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.searchDestinationTapped,
        properties: {'mode': 'trips', 'experience': 'test'},
      ),
    ).called(1);
  });

  test('SearchRecent : carte relue, carte illisible ignorée', () {
    expect(SearchRecent.fromMap({'mode': 'nope'}), isNull);
    expect(SearchRecent.fromMap({'mode': 'trips'}), isNull);
    const person = SearchRecent.person(
      mode: SearchMode.trips,
      personId: 'p',
      personName: 'A B.',
    );
    expect(SearchRecent.fromMap(person.toMap()), person);
    box.map[HiveService.kSearchRecents] = 'pas une liste';
    expect(SearchRecentsStore(box).all(), isEmpty);
  });
}
