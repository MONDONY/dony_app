import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/bloc/memberships_cubit.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _keeper = MembershipModel(
  linkId: 'l1',
  companyId: 'c1',
  companyName: 'ETS KONE',
  role: 'STOREKEEPER',
  storeId: 's1',
  storeName: 'Cocody',
);
const _traveler = MembershipModel(
  linkId: 'l2',
  companyId: 'c1',
  companyName: 'ETS KONE',
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUpAll(() => registerFallbackValue(StoreParcelTab.toReceive));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  MembershipsCubit build() => MembershipsCubit(repo, analytics);

  blocTest<MembershipsCubit, MembershipsState>(
    'work_block_hidden_without_membership : aucune équipe → hidden, rien tracé',
    setUp: () => when(() => repo.myMemberships()).thenAnswer((_) async => []),
    build: build,
    act: (c) => c.load(),
    expect: () => [
      isA<MembershipsState>()
          .having((s) => s.status, 'status', MembershipsStatus.loaded)
          .having((s) => s.isVisible, 'isVisible', isFalse),
    ],
    verify: (_) {
      verifyNever(() => repo.parcelCount(any(), any()));
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
    },
  );

  blocTest<MembershipsCubit, MembershipsState>(
    'unavailable_404_hides_everything : fonction absente → hidden',
    setUp: () => when(
      () => repo.myMemberships(),
    ).thenThrow(const StoresUnavailableException(status: 404)),
    build: build,
    act: (c) => c.load(),
    expect: () => [
      isA<MembershipsState>()
          .having((s) => s.status, 'status', MembershipsStatus.hidden)
          .having((s) => s.isVisible, 'isVisible', isFalse),
    ],
  );

  blocTest<MembershipsCubit, MembershipsState>(
    'erreur réseau → hidden (Activités inchangé)',
    setUp: () =>
        when(() => repo.myMemberships()).thenThrow(Exception('offline')),
    build: build,
    act: (c) => c.load(),
    expect: () => [
      isA<MembershipsState>().having(
        (s) => s.status,
        'status',
        MembershipsStatus.hidden,
      ),
    ],
  );

  // Revue finale : une lecture en échec (hors ligne au démarrage) se relit
  // au retour au premier plan ; une fonction absente, jamais.
  group('retryIfFailed', () {
    const keeper = MembershipModel(
      linkId: 'l1',
      companyId: 'c1',
      companyName: 'ETS KONE',
      role: 'STOREKEEPER',
      storeId: 's1',
      storeName: 'Cocody',
    );

    test('échec réseau puis retour : relit et montre le magasin', () async {
      when(() => repo.myMemberships()).thenThrow(Exception('offline'));
      final c = build();
      addTearDown(c.close);
      await c.loadLight();
      expect(c.state.retryable, isTrue);
      when(() => repo.myMemberships()).thenAnswer((_) async => [keeper]);
      await c.retryIfFailed();
      expect(c.state.isVisible, isTrue);
      expect(c.state.retryable, isFalse);
    });

    test('fonction absente (404) : aucune relecture', () async {
      when(
        () => repo.myMemberships(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      final c = build();
      addTearDown(c.close);
      await c.loadLight();
      expect(c.state.retryable, isFalse);
      await c.retryIfFailed();
      verify(() => repo.myMemberships()).called(1);
    });

    test('lecture réussie : aucune relecture', () async {
      when(() => repo.myMemberships()).thenAnswer((_) async => []);
      final c = build();
      addTearDown(c.close);
      await c.loadLight();
      await c.retryIfFailed();
      verify(() => repo.myMemberships()).called(1);
    });
  });

  blocTest<MembershipsCubit, MembershipsState>(
    'magasinier : magasins, compteurs et événement sans donnée personnelle',
    setUp: () {
      when(
        () => repo.myMemberships(),
      ).thenAnswer((_) async => [_keeper, _traveler]);
      when(
        () => repo.parcelCount('s1', StoreParcelTab.toReceive),
      ).thenAnswer((_) async => 3);
      when(
        () => repo.parcelCount('s1', StoreParcelTab.toDeliver),
      ).thenThrow(Exception('boom'));
    },
    build: build,
    act: (c) => c.load(),
    expect: () => [
      isA<MembershipsState>()
          .having((s) => s.isVisible, 'isVisible', isTrue)
          .having((s) => s.storekeeperMemberships, 'keepers', [_keeper])
          .having((s) => s.travelerMemberships, 'travelers', [_traveler])
          .having((s) => s.counts, 'counts', isEmpty),
      isA<MembershipsState>().having(
        (s) => s.counts['s1'],
        'counts',
        const StoreParcelCounts(toReceive: 3),
      ),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.storeWorkBlockShown,
        properties: {'stores': 1},
      ),
    ).called(1),
  );

  blocTest<MembershipsCubit, MembershipsState>(
    'rechargement en échec : garde les magasins déjà affichés',
    setUp: () {
      var calls = 0;
      when(() => repo.myMemberships()).thenAnswer((_) async {
        if (calls++ > 0) throw Exception('offline');
        return [_keeper];
      });
      when(() => repo.parcelCount(any(), any())).thenAnswer((_) async => 0);
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.load();
    },
    verify: (c) {
      expect(c.state.isVisible, isTrue);
      // Une seule mesure d'affichage par écran.
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeWorkBlockShown,
          properties: any(named: 'properties'),
        ),
      ).called(1);
    },
  );

  test('gestes du bloc tracés sans identifiant', () {
    final c = build();
    c
      ..trackParcelsOpened(StoreParcelTab.toDeliver)
      ..trackScanOpened();
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.storeWorkParcelsOpened,
        properties: {'tab': 'to_deliver'},
      ),
    ).called(1);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.storeWorkScanOpened,
        properties: {'source': 'activities'},
      ),
    ).called(1);
  });

  blocTest<MembershipsCubit, MembershipsState>(
    'loadLight (onglet Suivi) : appartenances seules, ni comptage ni mesure',
    setUp: () =>
        when(() => repo.myMemberships()).thenAnswer((_) async => [_keeper]),
    build: build,
    act: (c) => c.loadLight(),
    expect: () => [
      isA<MembershipsState>()
          .having((s) => s.isVisible, 'isVisible', isTrue)
          .having((s) => s.counts, 'counts', isEmpty),
    ],
    verify: (_) {
      verifyNever(() => repo.parcelCount(any(), any()));
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
    },
  );

  blocTest<MembershipsCubit, MembershipsState>(
    'rafraîchissement : les compteurs restent affichés pendant la relecture',
    setUp: () {
      when(() => repo.myMemberships()).thenAnswer((_) async => [_keeper]);
      when(() => repo.parcelCount(any(), any())).thenAnswer((_) async => 4);
    },
    build: build,
    act: (c) async {
      await c.load();
      await c.load();
    },
    verify: (c) {
      expect(c.state.counts['s1']?.toReceive, 4);
    },
    // Aucun état intermédiaire sans compteurs après le premier chargement.
    expect: () => [
      isA<MembershipsState>().having((s) => s.counts, 'counts', isEmpty),
      isA<MembershipsState>().having(
        (s) => s.counts['s1'],
        'counts',
        const StoreParcelCounts(toReceive: 4, toDeliver: 4),
      ),
    ],
  );

  group('trajets du voyageur d’équipe (T10)', () {
    const trip = CarrierTripModel(announcementId: 't1', companyId: 'c1');

    blocTest<MembershipsCubit, MembershipsState>(
      'compteurs par société',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => [trip, trip]);
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) => expect(c.state.carrierTripCounts, {'c1': 2}),
    );

    blocTest<MembershipsCubit, MembershipsState>(
      'flag_off_404_hides_row : route absente → null, rien d’affiché',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(
          () => repo.carrierTrips(),
        ).thenThrow(const StoresUnavailableException(status: 404));
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) => expect(c.state.carrierTripCounts, isNull),
    );

    blocTest<MembershipsCubit, MembershipsState>(
      'magasinier seul : jamais de lecture des trajets',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_keeper]);
        when(() => repo.parcelCount(any(), any())).thenAnswer((_) async => 1);
      },
      build: build,
      act: (c) => c.load(),
      verify: (_) => verifyNever(() => repo.carrierTrips()),
    );

    blocTest<MembershipsCubit, MembershipsState>(
      'onglet Suivi (loadLight) : pas de lecture des trajets',
      setUp: () =>
          when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]),
      build: build,
      act: (c) => c.loadLight(),
      verify: (_) => verifyNever(() => repo.carrierTrips()),
    );
  });

  group('correctif round 1 (T10)', () {
    const trip = CarrierTripModel(announcementId: 't1', companyId: 'c1');

    blocTest<MembershipsCubit, MembershipsState>(
      'drapeau éteint : liste lue mais détail 404 → ligne masquée',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => [trip]);
        when(
          () => repo.carrierTrip('t1'),
        ).thenThrow(const NotFoundException(apiCode: 'announcement-not-found'));
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.carrierTripCounts, isNull);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.storeWorkBlockShown,
            properties: any(named: 'properties'),
          ),
        );
      },
    );

    blocTest<MembershipsCubit, MembershipsState>(
      'sonde en panne réseau : la ligne reste',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => [trip]);
        when(() => repo.carrierTrip('t1')).thenThrow(const OfflineException());
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) => expect(c.state.carrierTripCounts, {'c1': 1}),
    );

    blocTest<MembershipsCubit, MembershipsState>(
      'détail lisible : ligne affichée, bloc mesuré (voyageur seul)',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => [trip]);
        when(
          () => repo.carrierTrip('t1'),
        ).thenAnswer((_) async => const CarrierTripDetailModel(trip: trip));
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.carrierTripCounts, {'c1': 1});
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeWorkBlockShown,
            properties: {'stores': 0},
          ),
        ).called(1);
      },
    );

    blocTest<MembershipsCubit, MembershipsState>(
      'aucun trajet : pas de sonde, ligne affichée',
      setUp: () {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => []);
      },
      build: build,
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.carrierTripCounts, {'c1': 0});
        verifyNever(() => repo.carrierTrip(any()));
      },
    );
  });

  group('reprise relecture T10', () {
    const trip = CarrierTripModel(announcementId: 't1', companyId: 'c1');

    test(
      'probe_runs_in_parallel_of_counts : les compteurs n’attendent pas la sonde du détail',
      () async {
        final probe = Completer<CarrierTripDetailModel>();
        when(
          () => repo.myMemberships(),
        ).thenAnswer((_) async => [_keeper, _traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => [trip]);
        when(() => repo.carrierTrip('t1')).thenAnswer((_) => probe.future);
        when(() => repo.parcelCount('s1', any())).thenAnswer((_) async => 3);
        final cubit = build();
        final done = cubit.load();
        await pumpEventQueue();
        // Sonde toujours en vol : les compteurs sont déjà là.
        expect(
          cubit.state.counts['s1'],
          const StoreParcelCounts(toReceive: 3, toDeliver: 3),
        );
        probe.complete(
          CarrierTripDetailModel.fromJson(const {
            'trip': {'announcementId': 't1', 'companyId': 'c1'},
          }),
        );
        await done;
        expect(cubit.state.carrierTripCounts, {'c1': 1});
        expect(
          cubit.state.counts['s1'],
          const StoreParcelCounts(toReceive: 3, toDeliver: 3),
        );
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeWorkBlockShown,
            properties: {'stores': 1},
          ),
        ).called(1);
        await cubit.close();
      },
    );
  });
}
