import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/models/tracking_search_model.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockStores extends Mock implements StoreWorkRepository {}

class _MockTracking extends Mock implements TrackingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockValidations extends Mock implements SuiviValidationCubit {}

class _MockQueue extends Mock implements OfflineSyncService {}

class _MockLocator extends Mock implements ScanLocator {}

const _accepted = StoreParcelModel(
  bidId: 'bid-1',
  trackingNumber: 'DON-4X7K2',
  content: 'Vêtements',
  weightKg: 12,
  senderShortName: 'Awa D.',
  status: 'ACCEPTED',
  routeLabel: 'Paris → Abidjan',
);

const _arrived = StoreParcelModel(
  bidId: 'bid-3',
  trackingNumber: 'DON-33333',
  recipientShortName: 'Mariam K.',
  status: 'ARRIVED',
  side: 'ARRIVAL',
  canNotifyRecipient: true,
);

const _inTransit = StoreParcelModel(
  bidId: 'bid-2',
  trackingNumber: 'DON-8M2PQ',
  recipientShortName: 'Mariam K.',
  status: 'IN_TRANSIT',
);

TrackingEventModel _ev(
  String step, {
  String bidId = 'bid-1',
  String? actor,
  bool replayed = false,
}) => TrackingEventModel(
  id: 'e-$step',
  bidId: bidId,
  eventType: step == 'STORE_ARRIVAL' ? 'TRANSIT' : step,
  step: step,
  scannedAt: DateTime.utc(2026, 11, 30, 14, 20),
  createdAt: DateTime.utc(2026, 11, 30, 14, 20),
  actorName: actor,
  replayed: replayed,
);

StoreParcelPage _page(List<StoreParcelModel> items) =>
    StoreParcelPage(content: items, page: 0, last: true);

void main() {
  late _MockStores stores;
  late _MockTracking tracking;
  late _MockAnalytics analytics;

  setUpAll(() {
    registerFallbackValue(StoreParcelTab.toReceive);
    registerFallbackValue(ScanMethod.qr);
    registerFallbackValue(QueueEntryKind.handoverBatch);
  });

  setUp(() {
    stores = _MockStores();
    tracking = _MockTracking();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => stores.listStoreParcels(
        any(),
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _page(const []));
    when(() => tracking.getEvents(any())).thenAnswer((_) async => const []);
    when(() => stores.myMemberships()).thenAnswer(
      (_) async => const [
        MembershipModel(
          linkId: 'l1',
          companyId: 'c1',
          companyName: 'Sama Transit',
          role: 'STOREKEEPER',
          storeId: 's1',
          storeName: 'Abidjan, Cocody',
        ),
      ],
    );
  });

  StoreScanCubit build() => StoreScanCubit(stores, tracking, analytics, 's1');

  group('lookUp', () {
    blocTest<StoreScanCubit, StoreScanState>(
      'scan_by_number_finds_parcel : numéro saisi, cherché dans la liste du '
      'magasin, colis accepté → « Colis reçu » au départ',
      setUp: () => when(
        () => stores.listStoreParcels(
          's1',
          tab: StoreParcelTab.toReceive,
          query: 'DON-4X7K2',
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _page(const [_accepted])),
      build: build,
      act: (c) => c.lookUp(number: ' don-4x7k2 ', method: ScanMethod.manual),
      expect: () => [
        isA<StoreScanState>().having(
          (s) => s.status,
          'status',
          StoreScanStatus.searching,
        ),
        isA<StoreScanState>()
            .having((s) => s.status, 'status', StoreScanStatus.ready)
            .having((s) => s.bidId, 'bidId', 'bid-1')
            .having((s) => s.parcel, 'parcel', _accepted)
            .having((s) => s.passage, 'passage', StorePassage.departureReceive),
      ],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeParcelIdentified,
          properties: {
            'method': 'manual',
            'passage': 'departure_receive',
            'source': 'list',
          },
        ),
      ).called(1),
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'numéro inconnu des deux onglets ni du back : notFound, jamais d’étape '
      'lue',
      setUp: () => when(
        () => tracking.searchByTrackingNumber(any()),
      ).thenThrow(const NotFoundException(apiCode: 'tracking-not-found')),
      build: build,
      act: (c) => c.lookUp(number: 'DON-ZZZZZ', method: ScanMethod.manual),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.notFound);
        verifyNever(() => tracking.getEvents(any()));
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'QR d’un colis en route connu de la liste : arrivée au magasin',
      build: build,
      act: (c) => c.lookUp(
        bidId: 'bid-2',
        method: ScanMethod.qr,
        known: const [_inTransit],
      ),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.arrivalReceive);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'QR hors liste, départ déjà fait : « Remettre ce colis » (étapes lues)',
      setUp: () => when(
        () => tracking.getEvents('bid-9'),
      ).thenAnswer((_) async => [_ev('DEPART', bidId: 'bid-9')]),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.handover);
        expect(c.state.canBatch, isFalse);
      },
    );

    // T9 (critère a) : un colis reçu au magasin d'arrivée attend sa
    // livraison. Le scanner ouvre le passage 4, plus « Colis déjà reçu »
    // (comportement changé exprès : ligne « T9 criteria » du suivi).
    blocTest<StoreScanCubit, StoreScanState>(
      'to_deliver_scanned_opens_delivery : QR d’un colis reçu au magasin, '
      'pas encore livré → passage 4 (livrer), pas « Colis déjà reçu »',
      setUp: () => when(() => tracking.getEvents('bid-9')).thenAnswer(
        (_) async => [
          _ev('DEPART', bidId: 'bid-9'),
          _ev('TRANSIT', bidId: 'bid-9'),
          _ev('STORE_ARRIVAL', bidId: 'bid-9'),
        ],
      ),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.deliver);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'ligne « À livrer » (ARRIVED côté arrivée) : passage 4 depuis la liste',
      setUp: () => when(
        () => stores.listStoreParcels(
          's1',
          tab: StoreParcelTab.toDeliver,
          query: any(named: 'query'),
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _page(const [_arrived])),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-3', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.deliver);
        expect(c.state.parcel?.recipientShortName, 'Mariam K.');
        verifyNever(() => tracking.getEvents(any()));
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelIdentified,
            properties: {
              'method': 'qr',
              'passage': 'deliver',
              'source': 'list',
            },
          ),
        ).called(1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'colis déjà livré (ARRIVEE) : « Colis déjà livré »',
      setUp: () => when(() => tracking.getEvents('bid-9')).thenAnswer(
        (_) async => [
          _ev('STORE_ARRIVAL', bidId: 'bid-9'),
          _ev('ARRIVEE', bidId: 'bid-9', actor: 'Awa S.'),
        ],
      ),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.alreadyDelivered);
        expect(c.state.actorName, 'Awa S.');
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'passage 4 : confirm rend null (la livraison n’entre jamais en file)',
      setUp: () => when(
        () => stores.listStoreParcels(
          's1',
          tab: StoreParcelTab.toDeliver,
          query: any(named: 'query'),
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _page(const [_arrived])),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-3', method: ScanMethod.qr),
      verify: (c) => expect(c.confirm(), isNull),
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'sans réseau, colis de la liste : passage tiré du statut',
      setUp: () => when(() => tracking.getEvents(any())).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/tracking/bid-1/events'),
          type: DioExceptionType.connectionError,
        ),
      ),
      build: build,
      act: (c) => c.lookUp(
        bidId: 'bid-1',
        method: ScanMethod.qr,
        known: const [_accepted],
      ),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.departureReceive);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'sans réseau, colis hors liste : offline (il faut du réseau)',
      setUp: () {
        when(
          () => stores.listStoreParcels(
            any(),
            tab: any(named: 'tab'),
            query: any(named: 'query'),
            page: any(named: 'page'),
            size: any(named: 'size'),
          ),
        ).thenThrow(const OfflineException());
        when(
          () => tracking.getEvents(any()),
        ).thenThrow(const OfflineException());
      },
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) => expect(c.state.status, StoreScanStatus.offline),
    );

    // Correctif round 1 : remise au voyageur par numéro saisi (le colis
    // remis au départ n'est pas dans « À recevoir »).
    blocTest<StoreScanCubit, StoreScanState>(
      'numéro d’un colis remis au départ → Remettre ce colis (recherche par '
      'numéro, puis étapes)',
      setUp: () {
        when(() => tracking.searchByTrackingNumber('DON-REMIS')).thenAnswer(
          (_) async => const TrackingSearchModel(
            trackingNumber: 'DON-REMIS',
            bidId: 'bid-7',
            departureCity: 'Paris',
            arrivalCity: 'Abidjan',
            currentStep: 'DEPART',
            stepLabel: 'Au magasin · Paris 18e',
            paymentStatus: '',
          ),
        );
        when(
          () => tracking.getEvents('bid-7'),
        ).thenAnswer((_) async => [_ev('DEPART', bidId: 'bid-7')]);
      },
      build: build,
      act: (c) => c.lookUp(number: 'don-remis', method: ScanMethod.manual),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.handover);
        expect(c.state.bidId, 'bid-7');
        expect(c.state.label, 'DON-REMIS');
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'numéro inconnu du back (404) : notFound',
      setUp: () => when(
        () => tracking.searchByTrackingNumber(any()),
      ).thenThrow(const NotFoundException(apiCode: 'tracking-not-found')),
      build: build,
      act: (c) => c.lookUp(number: 'DON-ZZZZZ', method: ScanMethod.manual),
      verify: (c) => expect(c.state.status, StoreScanStatus.notFound),
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'numéro d’un colis d’une autre société (403 à la recherche) : '
      'Mauvais magasin, sans nom',
      setUp: () => when(
        () => tracking.searchByTrackingNumber(any()),
      ).thenThrow(const ForbiddenException('x', 'tracking/forbidden')),
      build: build,
      act: (c) => c.lookUp(number: 'DON-AUTRE', method: ScanMethod.manual),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.wrongStore);
        expect(c.state.expectedStoreName, isNull);
        expect(c.state.currentStoreName, 'Abidjan, Cocody');
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'QR d’un colis d’un autre magasin : 403 forbidden sur les étapes → '
      'Mauvais magasin, sans nom',
      setUp: () => when(
        () => tracking.getEvents(any()),
      ).thenThrow(const ForbiddenException('x', 'forbidden')),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.wrongStore);
        expect(c.state.expectedStoreName, isNull);
        expect(c.state.currentStoreName, 'Abidjan, Cocody');
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelIdentifyFailed,
            properties: {
              'method': 'qr',
              'reason': 'wrong_store',
              'error_code': 'forbidden',
            },
          ),
        ).called(1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      '403 wrong-store avec expectedStoreName sur les étapes : le nom',
      setUp: () => when(() => tracking.getEvents(any())).thenThrow(
        const ForbiddenException('x', 'wrong-store', {
          'expectedStoreName': 'Paris 18e',
        }),
      ),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.wrongStore);
        expect(c.state.expectedStoreName, 'Paris 18e');
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'lecture refusée 403 storekeeper-kyc-required : kycRequired',
      setUp: () => when(
        () => tracking.getEvents(any()),
      ).thenThrow(const ForbiddenException('kyc', 'storekeeper-kyc-required')),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-9', method: ScanMethod.qr),
      verify: (c) => expect(c.state.status, StoreScanStatus.kycRequired),
    );
  });

  group('confirm → SuiviValidationCubit', () {
    late _MockValidations validations;

    setUp(() {
      validations = _MockValidations();
      when(
        () => validations.schedule(
          bidId: any(named: 'bidId'),
          step: any(named: 'step'),
          parcelLabel: any(named: 'parcelLabel'),
          method: any(named: 'method'),
          trackingNumber: any(named: 'trackingNumber'),
          atStore: any(named: 'atStore'),
        ),
      ).thenReturn(1);
      when(
        () => validations.scheduleBatch(
          announcementId: any(named: 'announcementId'),
          kind: any(named: 'kind'),
          label: any(named: 'label'),
        ),
      ).thenReturn(2);
    });

    test('arrival_scan_sends_STORE_ARRIVAL : colis en route, magasin '
        'd’arrivée, 10 s d’annulation', () async {
      final c = build();
      await c.lookUp(
        bidId: 'bid-2',
        method: ScanMethod.qr,
        known: const [_inTransit],
      );

      c.confirm()!.scheduleOn(validations, batchLabel: (n) => '$n colis');

      verify(
        () => validations.schedule(
          bidId: 'bid-2',
          step: 'STORE_ARRIVAL',
          parcelLabel: 'DON-8M2PQ',
          method: ScanMethod.qr,
          atStore: true,
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storePassageConfirmed,
          properties: {'passage': 'arrival_receive', 'batch': false},
        ),
      ).called(1);
      await c.close();
    });

    test(
      'numéro saisi au départ : DEPART avec le numéro (exigé hors QR)',
      () async {
        final c = build();
        await c.lookUp(
          number: 'DON-4X7K2',
          method: ScanMethod.manual,
          known: const [_accepted],
        );

        c.confirm()!.scheduleOn(validations, batchLabel: (n) => '$n colis');

        verify(
          () => validations.schedule(
            bidId: 'bid-1',
            step: 'DEPART',
            parcelLabel: 'DON-4X7K2',
            method: ScanMethod.manual,
            trackingNumber: 'DON-4X7K2',
            atStore: true,
          ),
        ).called(1);
        await c.close();
      },
    );

    test('rien de prêt : confirm rend null', () async {
      final c = build();
      expect(c.confirm(), isNull);
      await c.close();
    });
  });

  group('lot « Remettre les N colis »', () {
    const trip = StoreParcelModel(
      bidId: 'bid-5',
      trackingNumber: 'DON-55555',
      status: 'HANDED_OVER',
      side: 'DEPARTURE',
      announcementId: 'trip-1',
      tripParcelCount: 5,
    );

    test('batch_handover_shows_count_and_queues_when_offline : lot du trajet '
        'mis en file, une seule entrée, sans réseau', () async {
      final queue = _MockQueue();
      when(() => queue.hasQueuedBatch(any(), any())).thenReturn(false);
      when(
        () => queue.queueBatch(
          announcementId: any(named: 'announcementId'),
          kind: any(named: 'kind'),
          notBefore: any(named: 'notBefore'),
        ),
      ).thenAnswer((_) async => 11);
      // Sans réseau : l'envoi laisse le lot en file (null).
      when(
        () => queue.sendScheduledBatch(
          any(),
          canShowRefusal: any(named: 'canShowRefusal'),
        ),
      ).thenAnswer((_) async => null);
      final validations = SuiviValidationCubit(
        queue,
        _MockLocator(),
        analytics,
      );
      final c = build();
      await c.lookUp(
        bidId: 'bid-5',
        method: ScanMethod.qr,
        known: const [trip],
      );
      expect(c.state.passage, StorePassage.handover);
      expect(c.state.canBatch, isTrue);
      expect(c.state.batchCount, 5);

      c
          .confirm(batch: true)!
          .scheduleOn(validations, batchLabel: (n) => '$n colis');
      await validations.flush();

      verify(
        () => queue.queueBatch(
          announcementId: 'trip-1',
          kind: QueueEntryKind.handoverBatch,
          notBefore: any(named: 'notBefore'),
        ),
      ).called(1);
      expect(validations.state.outcome, isA<SuiviValidationQueued>());
      expect(validations.state.outcome!.parcelLabel, '5 colis');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storePassageConfirmed,
          properties: {'passage': 'handover', 'batch': true},
        ),
      ).called(1);
      await validations.close();
      await c.close();
    });
  });

  test('undo_10s_cancels : « Colis reçu » annulable 10 s, rien ne part', () {
    fakeAsync((async) {
      final queue = _MockQueue();
      when(
        () => queue.queueScan(
          bidId: any(named: 'bidId'),
          eventType: any(named: 'eventType'),
          photoPath: any(named: 'photoPath'),
          gpsLat: any(named: 'gpsLat'),
          gpsLon: any(named: 'gpsLon'),
          gpsLabel: any(named: 'gpsLabel'),
          scanMethod: any(named: 'scanMethod'),
          trackingNumber: any(named: 'trackingNumber'),
          notBefore: any(named: 'notBefore'),
        ),
      ).thenAnswer((_) async => 7);
      when(() => queue.discard(any())).thenAnswer((_) async {});
      final locator = _MockLocator();
      when(locator.capture).thenAnswer((_) async => null);
      final validations = SuiviValidationCubit(queue, locator, analytics);
      final c = build();
      unawaited(
        c.lookUp(
          bidId: 'bid-1',
          method: ScanMethod.qr,
          known: const [_accepted],
        ),
      );
      async.flushMicrotasks();

      c.confirm()!.scheduleOn(validations, batchLabel: (n) => '$n colis');
      final pending = validations.state.pending.single;
      expect(
        pending.deadline.difference(DateTime.now()).inSeconds,
        closeTo(10, 1),
      );
      async.elapse(const Duration(seconds: 9));
      expect(validations.state.pending, hasLength(1));
      validations.undo(pending.id);
      async.elapse(const Duration(seconds: 5));
      async.flushMicrotasks();

      expect(validations.state.pending, isEmpty);
      verify(() => queue.discard(7)).called(1);
      verifyNever(
        () => queue.sendScheduled(
          any(),
          position: any(named: 'position'),
          canShowRefusal: any(named: 'canShowRefusal'),
        ),
      );
      unawaited(c.close());
      unawaited(validations.close());
      async.flushMicrotasks();
    });
  });

  group('issue de l’envoi (onOutcome)', () {
    blocTest<StoreScanCubit, StoreScanState>(
      'replay_200_shows_already_received_with_actor : rejeu 200 d’une '
      'arrivée au magasin → « Colis déjà reçu », qui et quand',
      build: build,
      act: (c) => c.onOutcome(
        SuiviValidationSent(
          'STORE_ARRIVAL',
          'DON-8M2PQ',
          bidId: 'bid-2',
          event: _ev(
            'STORE_ARRIVAL',
            bidId: 'bid-2',
            actor: 'Awa S.',
            replayed: true,
          ),
        ),
      ),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.alreadyReceived);
        expect(c.state.actorName, 'Awa S.');
        expect(c.state.receivedAt, DateTime.utc(2026, 11, 30, 14, 20));
        expect(c.state.label, 'DON-8M2PQ');
        expect(c.state.noticeId, 1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storePassageAlreadyDone,
            properties: {'passage': 'arrival_receive'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'transit_replay_200_shows_already_handed_over : rejeu 200 d’une '
      'remise au voyageur → « Déjà remis », qui et quand',
      build: build,
      act: (c) => c.onOutcome(
        SuiviValidationSent(
          'TRANSIT',
          'DON-55555',
          bidId: 'bid-5',
          event: _ev(
            'TRANSIT',
            bidId: 'bid-5',
            actor: 'Ali B.',
            replayed: true,
          ),
        ),
      ),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.alreadyHandedOver);
        expect(c.state.actorName, 'Ali B.');
        expect(c.state.label, 'DON-55555');
        expect(c.state.noticeId, 1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storePassageAlreadyDone,
            properties: {'passage': 'handover'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'arrival_sent_offers_whatsapp : colis reçu au magasin d’arrivée, '
      'destinataire sans compte → « Prévenir par WhatsApp » (écran 18)',
      setUp: () => when(
        () => stores.listStoreParcels(
          's1',
          tab: StoreParcelTab.toDeliver,
          query: 'DON-33333',
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _page(const [_arrived])),
      build: build,
      act: (c) => c.onOutcome(
        SuiviValidationSent(
          'STORE_ARRIVAL',
          'DON-33333',
          bidId: 'bid-3',
          event: _ev('STORE_ARRIVAL', bidId: 'bid-3'),
        ),
      ),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.notifyRecipient);
        expect(c.state.parcel?.bidId, 'bid-3');
        expect(c.state.noticeId, 1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      '(c) une autre feuille de l’onglet est ouverte : pas de « Prévenir » '
      'par-dessus',
      setUp: () => when(
        () => stores.listStoreParcels(
          's1',
          tab: StoreParcelTab.toDeliver,
          query: 'DON-33333',
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _page(const [_arrived])),
      build: build,
      act: (c) async {
        c.sheetOpened();
        await c.onOutcome(
          SuiviValidationSent(
            'STORE_ARRIVAL',
            'DON-33333',
            bidId: 'bid-3',
            event: _ev('STORE_ARRIVAL', bidId: 'bid-3'),
          ),
        );
      },
      expect: () => const <StoreScanState>[],
    );

    blocTest<StoreScanCubit, StoreScanState>(
      '(c) feuille refermée : « Prévenir » de nouveau proposé',
      setUp: () => when(
        () => stores.listStoreParcels(
          's1',
          tab: StoreParcelTab.toDeliver,
          query: 'DON-33333',
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer((_) async => _page(const [_arrived])),
      build: build,
      act: (c) async {
        c
          ..sheetOpened()
          ..sheetClosed();
        await c.onOutcome(
          SuiviValidationSent(
            'STORE_ARRIVAL',
            'DON-33333',
            bidId: 'bid-3',
            event: _ev('STORE_ARRIVAL', bidId: 'bid-3'),
          ),
        );
      },
      verify: (c) => expect(c.state.status, StoreScanStatus.notifyRecipient),
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'colis reçu, destinataire avec compte (canNotifyRecipient faux) : rien',
      setUp: () =>
          when(
            () => stores.listStoreParcels(
              's1',
              tab: StoreParcelTab.toDeliver,
              query: 'DON-33333',
              page: any(named: 'page'),
              size: any(named: 'size'),
            ),
          ).thenAnswer(
            (_) async => _page(const [
              StoreParcelModel(
                bidId: 'bid-3',
                trackingNumber: 'DON-33333',
                status: 'ARRIVED',
              ),
            ]),
          ),
      build: build,
      act: (c) => c.onOutcome(
        SuiviValidationSent(
          'STORE_ARRIVAL',
          'DON-33333',
          bidId: 'bid-3',
          event: _ev('STORE_ARRIVAL', bidId: 'bid-3'),
        ),
      ),
      expect: () => const <StoreScanState>[],
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'étape créée (201) : aucun écran de plus',
      build: build,
      act: (c) => c.onOutcome(
        SuiviValidationSent(
          'STORE_ARRIVAL',
          'DON-8M2PQ',
          bidId: 'bid-2',
          event: _ev('STORE_ARRIVAL', bidId: 'bid-2'),
        ),
      ),
      expect: () => const <StoreScanState>[],
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'wrong_store_shows_expected_store_name : 403 wrong-store → magasin '
      'attendu et magasin du magasinier',
      build: build,
      act: (c) => c.onOutcome(
        const SuiviValidationFailed(
          'DEPART',
          'DON-8M2PQ',
          ForbiddenException('wrong', 'wrong-store', {
            'code': 'wrong-store',
            'expectedStoreName': 'Paris 18e',
          }),
          bidId: 'bid-2',
        ),
      ),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.wrongStore);
        expect(c.state.expectedStoreName, 'Paris 18e');
        expect(c.state.currentStoreName, 'Abidjan, Cocody');
        expect(c.state.noticeId, 1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storePassageRefused,
            properties: {'error_code': 'wrong-store'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      '403 storekeeper-kyc-required → kycRequired',
      build: build,
      act: (c) => c.onOutcome(
        const SuiviValidationFailed(
          'STORE_ARRIVAL',
          'DON-8M2PQ',
          ForbiddenException('kyc', 'storekeeper-kyc-required'),
          bidId: 'bid-2',
        ),
      ),
      verify: (c) => expect(c.state.status, StoreScanStatus.kycRequired),
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'autre échec : rien (le message habituel s’affiche)',
      build: build,
      act: (c) => c.onOutcome(
        const SuiviValidationFailed(
          'DEPART',
          'DON-1',
          ConflictException('x'),
          bidId: 'bid-1',
        ),
      ),
      expect: () => const <StoreScanState>[],
    );
  });

  group('avec la vraie file Hive', () {
    late Directory dir;
    late HiveService hive;

    setUpAll(() async {
      dir = await Directory.systemTemp.createTemp('store_scan_');
      Hive.init(dir.path);
      await Hive.openBox<Map>(HiveService.offlineQueueBox);
      hive = HiveService();
    });

    tearDownAll(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('depart_scan_by_departure_storekeeper_sends_DEPART_with_offline_'
        'timestamp_when_offline', () async {
      await hive.offlineQueue.clear();
      final repo = _MockTracking();
      var online = false;
      when(
        () => repo.postScan(
          bidId: any(named: 'bidId'),
          eventType: any(named: 'eventType'),
          gpsLat: any(named: 'gpsLat'),
          gpsLon: any(named: 'gpsLon'),
          gpsLabel: any(named: 'gpsLabel'),
          photoUrl: any(named: 'photoUrl'),
          scanMethod: any(named: 'scanMethod'),
          trackingNumber: any(named: 'trackingNumber'),
          offlineTimestamp: any(named: 'offlineTimestamp'),
        ),
      ).thenAnswer((_) async {
        if (!online) {
          throw DioException(
            requestOptions: RequestOptions(path: '/tracking/events'),
            type: DioExceptionType.connectionError,
          );
        }
        return _ev('DEPART');
      });
      final queue = OfflineSyncService(hive, repo);
      final locator = _MockLocator();
      when(locator.capture).thenAnswer((_) async => null);
      final validations = SuiviValidationCubit(queue, locator, analytics);
      final c = build();
      await c.lookUp(
        bidId: 'bid-1',
        method: ScanMethod.qr,
        known: const [_accepted],
      );

      c.confirm()!.scheduleOn(validations, batchLabel: (n) => '$n colis');
      // Onglet quitté : envoi immédiat, sans réseau → reste en file.
      await validations.flush();
      expect(validations.state.outcome, isA<SuiviValidationQueued>());
      final entry = Map<String, dynamic>.from(hive.offlineQueue.values.single);
      expect(entry['eventType'], 'DEPART');
      expect(entry['bidId'], 'bid-1');

      online = true;
      await queue.syncAll();

      expect(hive.offlineQueue.isEmpty, isTrue);
      verify(
        () => repo.postScan(
          bidId: 'bid-1',
          eventType: 'DEPART',
          scanMethod: ScanMethod.qr,
          offlineTimestamp: any(named: 'offlineTimestamp', that: isNotNull),
        ),
      ).called(1);
      await validations.close();
      await c.close();
      queue.dispose();
    });

    test('lot sans réseau : reste en file Hive (handover_batch)', () async {
      await hive.offlineQueue.clear();
      final repo = _MockTracking();
      when(
        () => repo.handOverToCarrier(
          any(),
          offlineTimestamp: any(named: 'offlineTimestamp'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/tracking/announcements'),
          type: DioExceptionType.connectionError,
        ),
      );
      final queue = OfflineSyncService(hive, repo);
      final validations = SuiviValidationCubit(
        queue,
        _MockLocator(),
        analytics,
      );
      const parcel = StoreParcelModel(
        bidId: 'bid-5',
        trackingNumber: 'DON-55555',
        status: 'HANDED_OVER',
        side: 'DEPARTURE',
        announcementId: 'trip-1',
        tripParcelCount: 3,
      );
      final c = build();
      await c.lookUp(bidId: 'bid-5', method: ScanMethod.qr, known: [parcel]);

      c
          .confirm(batch: true)!
          .scheduleOn(validations, batchLabel: (n) => '$n colis');
      await validations.flush();

      final entry = OfflineQueueEntry.fromRaw(hive.offlineQueue.values.single);
      expect(entry.kind, QueueEntryKind.handoverBatch);
      expect(entry.announcementId, 'trip-1');
      expect(validations.state.outcome, isA<SuiviValidationQueued>());
      await validations.close();
      await c.close();
      queue.dispose();
    });
  });

  // Contrats back « magasins et magasiniers » (correctifs a, b, e) : formes
  // exactes de `StoreParcelResponse` et des refus de lecture du suivi.
  group('contrats back : colis à remettre au voyageur (a)', () {
    // Ligne telle que la rend `GET /company/stores/{id}/parcels` côté départ.
    final handedOver = StoreParcelModel.fromJson(const {
      'bidId': 'bid-6',
      'trackingNumber': 'DON-66666',
      'status': 'HANDED_OVER',
      'side': 'DEPARTURE',
      'announcementId': 'trip-6',
      'tripParcelCount': 4,
    });

    void listToReceive(List<StoreParcelModel> rows, {String? query}) => when(
      () => stores.listStoreParcels(
        's1',
        tab: StoreParcelTab.toReceive,
        query: query ?? any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _page(rows));

    blocTest<StoreScanCubit, StoreScanState>(
      'departure_handed_over_by_number_opens_handover_without_reading_steps',
      setUp: () => listToReceive([handedOver], query: 'DON-66666'),
      build: build,
      act: (c) => c.lookUp(number: 'don-66666', method: ScanMethod.manual),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.ready);
        expect(c.state.passage, StorePassage.handover);
        expect(c.state.bidId, 'bid-6');
        expect(c.state.canBatch, isTrue);
        expect(c.state.batchCount, 4);
        verifyNever(() => tracking.getEvents(any()));
        verifyNever(() => tracking.searchByTrackingNumber(any()));
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelIdentified,
            properties: {
              'method': 'manual',
              'passage': 'handover',
              'source': 'list',
            },
          ),
        ).called(1);
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'departure_handed_over_by_qr_opens_handover_from_the_list',
      setUp: () => listToReceive([handedOver]),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-6', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.passage, StorePassage.handover);
        expect(c.state.canBatch, isTrue);
        verifyNever(() => tracking.getEvents(any()));
      },
    );

    test('lot proposé seulement avec le trajet et plus d’un colis', () async {
      for (final json in <Map<String, Object?>>[
        {'tripParcelCount': 1, 'announcementId': 'trip-6'},
        {'tripParcelCount': 0, 'announcementId': 'trip-6'},
        {'tripParcelCount': 4},
        // Ancien back : aucun des trois champs.
        <String, Object?>{},
      ]) {
        final row = StoreParcelModel.fromJson({
          'bidId': 'bid-6',
          'trackingNumber': 'DON-66666',
          'status': 'HANDED_OVER',
          'side': 'DEPARTURE',
          ...json,
        });
        final c = build();
        await c.lookUp(bidId: 'bid-6', method: ScanMethod.qr, known: [row]);
        expect(c.state.passage, StorePassage.handover, reason: '$json');
        expect(c.state.canBatch, isFalse, reason: '$json');
        expect(c.confirm(batch: true)!.isBatch, isFalse, reason: '$json');
        await c.close();
      }
    });

    blocTest<StoreScanCubit, StoreScanState>(
      'ancien back : colis remis sans side, côté arrivée (passage 3), '
      'comme avant',
      setUp: () => listToReceive([
        StoreParcelModel.fromJson(const {
          'bidId': 'bid-6',
          'trackingNumber': 'DON-66666',
          'status': 'HANDED_OVER',
        }),
      ]),
      build: build,
      act: (c) => c.lookUp(bidId: 'bid-6', method: ScanMethod.qr),
      verify: (c) {
        expect(c.state.passage, StorePassage.arrivalReceive);
        expect(c.state.canBatch, isFalse);
      },
    );

    test('batch_already_queued_is_not_queued_twice : lot déjà en file, ni '
        'seconde entrée ni « Annuler »', () async {
      final queue = _MockQueue();
      when(() => queue.hasQueuedBatch('trip-6', any())).thenReturn(true);
      final validations = SuiviValidationCubit(
        queue,
        _MockLocator(),
        analytics,
      );
      final c = build();
      await c.lookUp(
        bidId: 'bid-6',
        method: ScanMethod.qr,
        known: [handedOver],
      );
      final id = c
          .confirm(batch: true)!
          .scheduleOn(validations, batchLabel: (n) => '$n colis');
      expect(id, isNull);
      expect(validations.state.pending, isEmpty);
      expect(validations.state.outcome, isA<SuiviValidationAlreadyQueued>());
      verifyNever(
        () => queue.queueBatch(
          announcementId: any(named: 'announcementId'),
          kind: any(named: 'kind'),
          notBefore: any(named: 'notBefore'),
        ),
      );
      await validations.close();
      await c.close();
    });
  });

  group('contrats back : refus de la recherche par numéro (b, e)', () {
    blocTest<StoreScanCubit, StoreScanState>(
      'search 403 wrong-store avec expectedStoreName : Mauvais magasin avec '
      'le nom',
      setUp: () => when(() => tracking.searchByTrackingNumber(any())).thenThrow(
        const ForbiddenException('x', 'wrong-store', {
          'code': 'wrong-store',
          'expectedStoreName': 'Paris 18e',
        }),
      ),
      build: build,
      act: (c) => c.lookUp(number: 'DON-AILLEURS', method: ScanMethod.manual),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.wrongStore);
        expect(c.state.expectedStoreName, 'Paris 18e');
        expect(c.state.currentStoreName, 'Abidjan, Cocody');
      },
    );

    blocTest<StoreScanCubit, StoreScanState>(
      'search 403 storekeeper-kyc-required : vérifier son identité, jamais '
      'Mauvais magasin',
      setUp: () => when(
        () => tracking.searchByTrackingNumber(any()),
      ).thenThrow(const ForbiddenException('kyc', 'storekeeper-kyc-required')),
      build: build,
      act: (c) => c.lookUp(number: 'DON-KYC', method: ScanMethod.manual),
      verify: (c) {
        expect(c.state.status, StoreScanStatus.kycRequired);
        expect(c.state.expectedStoreName, isNull);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelIdentifyFailed,
            properties: {
              'method': 'manual',
              'reason': 'kyc_required',
              'error_code': 'storekeeper-kyc-required',
            },
          ),
        ).called(1);
      },
    );
  });
}
