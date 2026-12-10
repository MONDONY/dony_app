import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _paris = StoreModel(id: 's1', name: 'Paris 18e');
const _old = StoreModel(id: 's2', name: 'Ancien', status: 'ARCHIVED');

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  TripStoresCubit build() => TripStoresCubit(repo, analytics);

  group(
    'picker_shows_my_stores_section_only_for_company_and_when_available',
    () {
      blocTest<TripStoresCubit, TripStoresState>(
        'pas une société : aucun appel, aucun magasin, lecture finie',
        build: build,
        act: (c) => c.load(isCompany: false),
        expect: () => [const TripStoresState(loaded: true)],
        verify: (c) {
          expect(c.state.stores, isEmpty);
          verifyNever(() => repo.listStores());
        },
      );

      blocTest<TripStoresCubit, TripStoresState>(
        'fonction absente (404) : rien, sans erreur',
        setUp: () => when(
          () => repo.listStores(),
        ).thenThrow(const StoresUnavailableException(status: 404)),
        build: build,
        act: (c) => c.load(isCompany: true),
        verify: (c) {
          expect(c.state.stores, isEmpty);
          expect(c.state.loaded, isTrue);
        },
      );

      blocTest<TripStoresCubit, TripStoresState>(
        'lecture ratée : la feuille reste celle d’hier',
        setUp: () => when(
          () => repo.listStores(),
        ).thenThrow(const NetworkException('x')),
        build: build,
        act: (c) => c.load(isCompany: true),
        verify: (c) {
          expect(c.state.stores, isEmpty);
          expect(c.state.loaded, isTrue);
        },
      );

      blocTest<TripStoresCubit, TripStoresState>(
        'société : ses magasins actifs seulement',
        setUp: () => when(
          () => repo.listStores(),
        ).thenAnswer((_) async => [_paris, _old]),
        build: build,
        act: (c) => c.load(isCompany: true),
        expect: () => [
          const TripStoresState(stores: [_paris], loaded: true),
        ],
      );
    },
  );

  group('reprise d’un brouillon', () {
    test('activeStore : le magasin s’il est encore actif, sinon null', () {
      const state = TripStoresState(stores: [_paris], loaded: true);
      expect(state.activeStore('s1'), _paris);
      expect(state.activeStore('s2'), isNull, reason: 'archivé ou retiré');
      expect(state.activeStore(null), isNull);
    });

    test('whenLoaded attend la fin de la lecture', () async {
      final c = build();
      when(() => repo.listStores()).thenAnswer((_) async => [_paris]);
      final waiting = c.whenLoaded();
      await c.load(isCompany: true);
      expect((await waiting).stores, [_paris]);
      // Déjà lue : rendue tout de suite.
      expect((await c.whenLoaded()).loaded, isTrue);
    });
  });

  test('magasin choisi : tracé avec le côté et le parcours', () {
    build().storeChosen(TripStoreSide.arrival, edit: true);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripStoreChosen,
        properties: {'side': 'arrival', 'mode': 'edit'},
      ),
    ).called(1);
  });

  group('verrou du magasin après un refus du serveur', () {
    test('departure-store-locked fige le départ', () {
      final c = build();
      final handled = c.lockFromError(
        const ConflictException('x', code: 'departure-store-locked'),
      );
      expect(handled, TripStoreSide.departure);
      expect(c.state.departureLocked, isTrue);
      expect(c.state.arrivalLocked, isFalse);
    });

    test('arrival-store-locked fige l’arrivée', () {
      final c = build();
      expect(
        c.lockFromError(
          const ConflictException('x', code: 'arrival-store-locked'),
        ),
        TripStoreSide.arrival,
      );
      expect(c.state.arrivalLocked, isTrue);
    });

    test('autre refus : rien ne change', () {
      final c = build();
      expect(
        c.lockFromError(const ConflictException('x', code: 'other')),
        isNull,
      );
      expect(c.state, const TripStoresState());
    });
  });
}
