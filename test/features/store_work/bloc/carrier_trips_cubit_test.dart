import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/bloc/carrier_trip_detail_cubit.dart';
import 'package:dony/features/store_work/bloc/carrier_trips_cubit.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/scan_send_guard.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockQueue extends Mock implements OfflineSyncService {}

class _MockLocator extends Mock implements ScanLocator {}

const _trip = CarrierTripModel(
  announcementId: 't1',
  companyId: 'c1',
  companyName: 'ETS KONE',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
);

CarrierTripDetailModel _detail({
  bool departureStore = true,
  bool arrivalStore = true,
  List<CarrierParcelStatus> statuses = const [CarrierParcelStatus.atStore],
}) => CarrierTripDetailModel(
  trip: _trip,
  departureStore: departureStore
      ? const CarrierStoreModel(id: 's1', name: 'Paris 18e')
      : null,
  arrivalStore: arrivalStore
      ? const CarrierStoreModel(id: 's2', name: 'Abidjan, Cocody')
      : null,
  parcelCount: statuses.length,
  parcels: [
    for (final (i, s) in statuses.indexed)
      CarrierParcelModel(trackingNumber: 'DON-$i', status: s),
  ],
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;
  late _MockQueue queue;

  setUpAll(() {
    registerFallbackValue(QueueEntryKind.handoverBatch);
  });

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    queue = _MockQueue();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => queue.hasQueuedBatch(any(), any())).thenReturn(false);
  });

  group('CarrierTripsCubit', () {
    blocTest<CarrierTripsCubit, CarrierTripsState>(
      'trips_list_empty_state : aucun trajet → loaded vide, vue tracée',
      setUp: () => when(() => repo.carrierTrips()).thenAnswer((_) async => []),
      build: () => CarrierTripsCubit(repo, analytics),
      act: (c) => c.load(),
      expect: () => [
        isA<CarrierTripsState>()
            .having((s) => s.status, 'status', CarrierTripsStatus.loaded)
            .having((s) => s.trips, 'trips', isEmpty),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.carrierTripsViewed,
          properties: {'count': 0},
        ),
      ).called(1),
    );

    blocTest<CarrierTripsCubit, CarrierTripsState>(
      'trajets groupés par société',
      setUp: () => when(() => repo.carrierTrips()).thenAnswer(
        (_) async => [
          _trip,
          const CarrierTripModel(
            announcementId: 't2',
            companyId: 'c2',
            companyName: 'Diallo Transit',
          ),
          const CarrierTripModel(
            announcementId: 't3',
            companyId: 'c1',
            companyName: 'ETS KONE',
          ),
        ],
      ),
      build: () => CarrierTripsCubit(repo, analytics),
      act: (c) => c.load(),
      verify: (c) {
        final groups = c.state.byCompany;
        expect(groups.map((g) => g.companyId), ['c1', 'c2']);
        expect(groups.first.trips.map((t) => t.announcementId), ['t1', 't3']);
      },
    );

    blocTest<CarrierTripsCubit, CarrierTripsState>(
      'fonction absente (404 route) → unavailable, sans échec tracé',
      setUp: () => when(
        () => repo.carrierTrips(),
      ).thenThrow(const StoresUnavailableException(status: 404)),
      build: () => CarrierTripsCubit(repo, analytics),
      act: (c) => c.load(),
      expect: () => [
        isA<CarrierTripsState>().having(
          (s) => s.status,
          'status',
          CarrierTripsStatus.unavailable,
        ),
      ],
      verify: (_) => verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.carrierTripsLoadFailed,
          properties: any(named: 'properties'),
        ),
      ),
    );

    blocTest<CarrierTripsCubit, CarrierTripsState>(
      'échec réseau → failure avec code tracé',
      setUp: () => when(() => repo.carrierTrips()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/me/carrier-assignments'),
          type: DioExceptionType.connectionError,
        ),
      ),
      build: () => CarrierTripsCubit(repo, analytics),
      act: (c) => c.load(),
      expect: () => [
        isA<CarrierTripsState>().having(
          (s) => s.status,
          'status',
          CarrierTripsStatus.failure,
        ),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.carrierTripsLoadFailed,
          properties: any(named: 'properties'),
        ),
      ).called(1),
    );
  });

  group('CarrierTripDetailCubit', () {
    CarrierTripDetailCubit build() =>
        CarrierTripDetailCubit(repo, queue, analytics, 't1');

    test('arrivée proposée SEULEMENT avec un magasin d’arrivée', () {
      final withStore = _detail(
        statuses: const [CarrierParcelStatus.withCarrier],
      );
      final withoutStore = _detail(
        arrivalStore: false,
        statuses: const [CarrierParcelStatus.withCarrier],
      );
      expect(withStore.canArrive, isTrue);
      expect(withoutStore.canArrive, isFalse);
      expect(
        CarrierTripDetailState(
          status: CarrierTripDetailStatus.loaded,
          detail: withoutStore,
        ).showArrive,
        isFalse,
      );
    });

    test('« J’ai pris les colis » seulement avec un magasin de départ', () {
      expect(_detail().canTakeParcels, isTrue);
      expect(_detail(departureStore: false).canTakeParcels, isFalse);
      expect(
        _detail(statuses: const [CarrierParcelStatus.expected]).canTakeParcels,
        isFalse,
      );
    });

    blocTest<CarrierTripDetailCubit, CarrierTripDetailState>(
      'chargement : lot déjà en file → bouton masqué',
      setUp: () {
        when(() => repo.carrierTrip('t1')).thenAnswer((_) async => _detail());
        when(
          () => queue.hasQueuedBatch('t1', QueueEntryKind.handoverBatch),
        ).thenReturn(true);
      },
      build: build,
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<CarrierTripDetailState>()
            .having((s) => s.status, 'status', CarrierTripDetailStatus.loaded)
            .having((s) => s.showTake, 'showTake', isFalse)
            .having((s) => s.queuedTake, 'queuedTake', isTrue),
      ],
    );

    blocTest<CarrierTripDetailCubit, CarrierTripDetailState>(
      '404 du trajet → notFound',
      setUp: () => when(
        () => repo.carrierTrip('t1'),
      ).thenThrow(const NotFoundException(apiCode: 'announcement-not-found')),
      build: build,
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<CarrierTripDetailState>().having(
          (s) => s.status,
          'status',
          CarrierTripDetailStatus.notFound,
        ),
      ],
    );

    group('took_parcels_queues_offline_and_dedupes', () {
      late SuiviValidationCubit validations;

      setUp(() {
        when(() => repo.carrierTrip('t1')).thenAnswer((_) async => _detail());
        when(
          () => queue.queueBatch(
            announcementId: any(named: 'announcementId'),
            kind: any(named: 'kind'),
            notBefore: any(named: 'notBefore'),
          ),
        ).thenAnswer((_) async => 7);
        // Sans réseau : l'entrée reste en file.
        when(
          () => queue.sendScheduledBatch(
            any(),
            canShowRefusal: any(named: 'canShowRefusal'),
          ),
        ).thenAnswer((_) async => null);
        validations = SuiviValidationCubit(
          queue,
          _MockLocator(),
          analytics,
          guard: ScanSendGuard(),
        );
        addTearDown(validations.close);
      });

      test(
        'un seul lot programmé, puis bouton masqué une fois en file',
        () async {
          final cubit = build();
          addTearDown(cubit.close);
          await cubit.load();
          expect(cubit.state.showTake, isTrue);

          final first = cubit.schedule(
            validations,
            QueueEntryKind.handoverBatch,
            label: '1 colis',
          );
          final second = cubit.schedule(
            validations,
            QueueEntryKind.handoverBatch,
            label: '1 colis',
          );
          expect(first, isNotNull);
          expect(second, isNull, reason: 'deuxième appui ignoré');
          verify(
            () => queue.queueBatch(
              announcementId: 't1',
              kind: QueueEntryKind.handoverBatch,
              notBefore: any(named: 'notBefore'),
            ),
          ).called(1);
          verify(
            () => analytics.logEvent(
              AnalyticsEvents.carrierTripActionTapped,
              properties: {'action': 'took'},
            ),
          ).called(1);

          // Fin du délai sans réseau : le lot attend dans la file.
          await validations.flush();
          cubit.onOutcome(validations.state.outcome!);
          expect(validations.state.outcome, isA<SuiviValidationQueued>());
          expect(cubit.state.queuedTake, isTrue);
          expect(cubit.state.showTake, isFalse);
          expect(
            cubit.schedule(
              validations,
              QueueEntryKind.handoverBatch,
              label: '1 colis',
            ),
            isNull,
          );
        },
      );

      test('lot déjà en file d’un geste précédent → déjà en attente', () async {
        final cubit = build();
        addTearDown(cubit.close);
        await cubit.load();
        when(
          () => queue.hasQueuedBatch('t1', QueueEntryKind.handoverBatch),
        ).thenReturn(true);
        cubit.schedule(
          validations,
          QueueEntryKind.handoverBatch,
          label: '1 colis',
        );
        expect(validations.state.outcome, isA<SuiviValidationAlreadyQueued>());
        cubit.onOutcome(validations.state.outcome!);
        expect(cubit.state.queuedTake, isTrue);
      });
    });

    test('arrivée refusée par le cubit sans magasin d’arrivée', () async {
      when(() => repo.carrierTrip('t1')).thenAnswer(
        (_) async => _detail(
          arrivalStore: false,
          statuses: const [CarrierParcelStatus.withCarrier],
        ),
      );
      final validations = SuiviValidationCubit(
        queue,
        _MockLocator(),
        analytics,
        guard: ScanSendGuard(),
      );
      addTearDown(validations.close);
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      expect(
        cubit.schedule(validations, QueueEntryKind.arrivedBatch, label: 'x'),
        isNull,
      );
      verifyNever(
        () => queue.queueBatch(
          announcementId: any(named: 'announcementId'),
          kind: any(named: 'kind'),
          notBefore: any(named: 'notBefore'),
        ),
      );
    });

    test('envoi réussi → trajet relu', () async {
      when(() => repo.carrierTrip('t1')).thenAnswer((_) async => _detail());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      cubit.onOutcome(const SuiviValidationSent('handover_batch', '1 colis'));
      await Future<void>.delayed(Duration.zero);
      verify(() => repo.carrierTrip('t1')).called(2);
    });

    test('échec d’envoi → événement d’échec avec code', () async {
      when(() => repo.carrierTrip('t1')).thenAnswer((_) async => _detail());
      final cubit = build();
      addTearDown(cubit.close);
      await cubit.load();
      cubit.onOutcome(
        const SuiviValidationFailed(
          'arrived_batch',
          '1 colis',
          ForbiddenException('x', 'forbidden'),
        ),
      );
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.carrierTripActionFailed,
          properties: {'action': 'arrived', 'error_code': 'forbidden'},
        ),
      ).called(1);
    });
  });
}
