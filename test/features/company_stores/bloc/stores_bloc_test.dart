import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _paris = StoreModel(id: 's1', name: 'Paris 18e', openNow: true);
const _abidjan = StoreModel(id: 's2', name: 'Abidjan, Cocody');
const _inUse = ConflictException('in use', code: 'store-in-use');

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

  StoresBloc build() => StoresBloc(repo, analytics);

  blocTest<StoresBloc, StoresState>(
    'bloc_loads_stores',
    setUp: () =>
        when(() => repo.listStores()).thenAnswer((_) async => [_paris]),
    build: build,
    act: (b) => b.add(const StoresListRequested(trackView: true)),
    expect: () => const [
      StoresState(status: StoresStatus.loaded, stores: [_paris]),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.companyStoresViewed,
        properties: {'count': 1},
      ),
    ).called(1),
  );

  blocTest<StoresBloc, StoresState>(
    'rechargement sans repasser par le chargement ni retracer la vue',
    setUp: () =>
        when(() => repo.listStores()).thenAnswer((_) async => [_paris]),
    build: build,
    seed: () => const StoresState(
      status: StoresStatus.loaded,
      stores: [_paris, _abidjan],
    ),
    act: (b) => b.add(const StoresListRequested()),
    expect: () => const [
      StoresState(status: StoresStatus.loaded, stores: [_paris]),
    ],
    verify: (_) => verifyNever(
      () => analytics.logEvent(
        AnalyticsEvents.companyStoresViewed,
        properties: any(named: 'properties'),
      ),
    ),
  );

  blocTest<StoresBloc, StoresState>(
    'relecture en échec d’une liste déjà chargée : la liste reste, rien '
    'ne clignote',
    setUp: () =>
        when(() => repo.listStores()).thenThrow(const OfflineException()),
    build: build,
    seed: () =>
        const StoresState(status: StoresStatus.loaded, stores: [_paris]),
    act: (b) => b.add(const StoresListRequested()),
    expect: () => const <StoresState>[],
  );

  blocTest<StoresBloc, StoresState>(
    'relecture demandée par l’écran, en échec : la liste reste et l’échec '
    'est signalé pour proposer de réessayer',
    setUp: () =>
        when(() => repo.listStores()).thenThrow(const OfflineException()),
    build: build,
    seed: () =>
        const StoresState(status: StoresStatus.loaded, stores: [_paris]),
    act: (b) => b.add(const StoresListRequested(signalRefreshFailure: true)),
    expect: () => const [
      StoresState(
        status: StoresStatus.loaded,
        stores: [_paris],
        refreshError: OfflineException(),
      ),
    ],
  );

  blocTest<StoresBloc, StoresState>(
    'nouvelle relecture réussie : le signal d’échec disparaît',
    setUp: () =>
        when(() => repo.listStores()).thenAnswer((_) async => [_paris]),
    build: build,
    seed: () => const StoresState(
      status: StoresStatus.loaded,
      stores: [_paris],
      refreshError: OfflineException(),
    ),
    act: (b) => b.add(const StoresListRequested(signalRefreshFailure: true)),
    expect: () => const [
      StoresState(status: StoresStatus.loaded, stores: [_paris]),
    ],
  );

  blocTest<StoresBloc, StoresState>(
    'bloc_goes_unavailable_on_StoresUnavailableException',
    setUp: () => when(
      () => repo.listStores(),
    ).thenThrow(const StoresUnavailableException(status: 404)),
    build: build,
    act: (b) => b.add(const StoresListRequested(trackView: true)),
    expect: () => const [StoresState(status: StoresStatus.unavailable)],
    verify: (_) => verifyNever(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ),
  );

  blocTest<StoresBloc, StoresState>(
    'nouvel essai après un échec : repasse par le chargement',
    setUp: () =>
        when(() => repo.listStores()).thenAnswer((_) async => [_paris]),
    build: build,
    seed: () => const StoresState(
      status: StoresStatus.failure,
      error: OfflineException(),
    ),
    act: (b) => b.add(const StoresListRequested(trackView: true)),
    expect: () => const [
      StoresState(),
      StoresState(status: StoresStatus.loaded, stores: [_paris]),
    ],
  );

  blocTest<StoresBloc, StoresState>(
    'échec de chargement : failure avec l’erreur, échec tracé sur l’écran',
    setUp: () =>
        when(() => repo.listStores()).thenThrow(const OfflineException()),
    build: build,
    act: (b) => b.add(const StoresListRequested(trackView: true)),
    expect: () => const [
      StoresState(status: StoresStatus.failure, error: OfflineException()),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.companyStoresLoadFailed,
        properties: {'error_code': 'OFFLINE'},
      ),
    ).called(1),
  );

  blocTest<StoresBloc, StoresState>(
    'archivage réussi : magasin retiré de la liste, tracé',
    setUp: () => when(() => repo.archiveStore('s1')).thenAnswer((_) async {}),
    build: build,
    seed: () => const StoresState(
      status: StoresStatus.loaded,
      stores: [_paris, _abidjan],
    ),
    act: (b) => b.add(const StoreArchiveRequested('s1')),
    expect: () => const [
      StoresState(
        status: StoresStatus.loaded,
        stores: [_paris, _abidjan],
        archivingId: 's1',
      ),
      StoresState(status: StoresStatus.loaded, stores: [_abidjan]),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(AnalyticsEvents.companyStoreArchived),
    ).called(1),
  );

  blocTest<StoresBloc, StoresState>(
    'archive_conflict_store_in_use_emits_failure_with_code',
    setUp: () => when(() => repo.archiveStore('s1')).thenThrow(_inUse),
    build: build,
    seed: () => const StoresState(
      status: StoresStatus.loaded,
      stores: [_paris, _abidjan],
    ),
    act: (b) => b.add(const StoreArchiveRequested('s1')),
    expect: () => [
      const StoresState(
        status: StoresStatus.loaded,
        stores: [_paris, _abidjan],
        archivingId: 's1',
      ),
      isA<StoresState>()
          .having((s) => s.status, 'status', StoresStatus.loaded)
          .having((s) => s.stores, 'stores', [_paris, _abidjan])
          .having((s) => s.archivingId, 'archivingId', isNull)
          .having((s) => s.actionError?.code, 'code', 'store-in-use'),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.companyStoreArchiveFailed,
        properties: {'error_code': 'store-in-use'},
      ),
    ).called(1),
  );

  blocTest<StoresBloc, StoresState>(
    'un second archivage pendant le premier est ignoré',
    setUp: () => when(() => repo.archiveStore(any())).thenAnswer((_) async {}),
    build: build,
    seed: () => const StoresState(
      status: StoresStatus.loaded,
      stores: [_paris, _abidjan],
      archivingId: 's2',
    ),
    act: (b) => b.add(const StoreArchiveRequested('s1')),
    expect: () => const <StoresState>[],
    verify: (_) => verifyNever(() => repo.archiveStore(any())),
  );

  blocTest<StoresBloc, StoresState>(
    'fonction retirée pendant l’archivage : unavailable',
    setUp: () => when(
      () => repo.archiveStore('s1'),
    ).thenThrow(const StoresUnavailableException(status: 404)),
    build: build,
    seed: () =>
        const StoresState(status: StoresStatus.loaded, stores: [_paris]),
    act: (b) => b.add(const StoreArchiveRequested('s1')),
    expect: () => const [
      StoresState(
        status: StoresStatus.loaded,
        stores: [_paris],
        archivingId: 's1',
      ),
      StoresState(status: StoresStatus.unavailable, stores: [_paris]),
    ],
  );
}
