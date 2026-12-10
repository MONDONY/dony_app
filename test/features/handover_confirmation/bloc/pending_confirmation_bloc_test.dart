import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/pending_fakes.dart';

void main() {
  setUpAll(setUpPendingFakes);

  late MockHandoverDeclarationRepository repository;
  late MockAnalyticsService analytics;

  setUp(() {
    repository = MockHandoverDeclarationRepository();
    analytics = MockAnalyticsService();
    stubAnalytics(analytics);
  });

  PendingConfirmationBloc build({
    bool live = true,
    Stream<Map<String, dynamic>>? pushes,
    DateTime Function()? now,
  }) => buildPendingBloc(
    repository: repository,
    analytics: analytics,
    live: live,
    pushes: pushes,
    now: now,
  );

  group('chargement', () {
    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'interrupteur_eteint_aucune_lecture',
      setUp: () => stubPending(repository, [fakePending()]),
      build: () => build(live: false),
      act: (bloc) => bloc
        ..add(const PendingConfirmationsSessionStarted())
        ..add(
          const PendingConfirmationsRefreshRequested(
            PendingRefreshTrigger.resume,
          ),
        ),
      expect: () => const <PendingConfirmationState>[],
      verify: (_) => verifyNever(repository.fetchPending),
    );

    test('interrupteur éteint par défaut', () {
      expect(kHandoverConfirmationsLive, isFalse);
    });

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'avant_la_session_aucune_lecture',
      setUp: () => stubPending(repository, [fakePending()]),
      build: build,
      act: (bloc) => bloc.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.resume,
        ),
      ),
      expect: () => const <PendingConfirmationState>[],
      verify: (_) => verifyNever(repository.fetchPending),
    );

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'session_lit_la_liste_et_calcule_l_ecran',
      setUp: () =>
          stubPending(repository, [fakePending(), fakePending(id: 'd2')]),
      build: build,
      act: (bloc) => bloc.add(const PendingConfirmationsSessionStarted()),
      expect: () => [
        isA<PendingConfirmationState>()
            .having(
              (s) => s.availability,
              'availability',
              PendingAvailability.available,
            )
            .having((s) => s.items.length, 'items', 2)
            .having((s) => s.screen, 'screen', isA<HandoverGroupScreen>())
            .having((s) => s.blocking, 'blocking', isTrue),
      ],
    );

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'introuvable_rend_indisponible',
      setUp: () => when(
        repository.fetchPending,
      ).thenAnswer((_) async => const PendingFetchUnavailable()),
      build: build,
      act: (bloc) => bloc.add(const PendingConfirmationsSessionStarted()),
      expect: () => const [
        PendingConfirmationState(availability: PendingAvailability.unavailable),
      ],
    );

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'erreur_passagere_garde_la_liste',
      build: build,
      act: (bloc) async {
        stubPending(repository, [fakePending()]);
        bloc.add(const PendingConfirmationsSessionStarted());
        await settle();
        when(repository.fetchPending).thenThrow(const OfflineException());
        bloc.add(
          const PendingConfirmationsRefreshRequested(
            PendingRefreshTrigger.resume,
          ),
        );
        await settle();
      },
      expect: () => [
        isA<PendingConfirmationState>().having(
          (s) => s.blocking,
          'blocking',
          isTrue,
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.items, hasLength(1));
        verify(repository.fetchPending).called(2);
      },
    );

    test('deux_reprises_une_seule_lecture', () async {
      final gate = Completer<PendingFetch>();
      when(repository.fetchPending).thenAnswer((_) => gate.future);
      final bloc = build();
      bloc
        ..add(const PendingConfirmationsSessionStarted())
        ..add(
          const PendingConfirmationsRefreshRequested(
            PendingRefreshTrigger.resume,
          ),
        )
        ..add(
          const PendingConfirmationsRefreshRequested(
            PendingRefreshTrigger.resume,
          ),
        );
      await settle();
      gate.complete(PendingFetchLoaded([fakePending()]));
      await settle();
      verify(repository.fetchPending).called(1);
      expect(bloc.state.items, hasLength(1));
      await bloc.close();
    });

    test(
      'relecture après réponse pendant une lecture relit une fois de plus',
      () async {
        final gate = Completer<PendingFetch>();
        var calls = 0;
        when(repository.fetchPending).thenAnswer((_) {
          calls++;
          return calls == 1
              ? gate.future
              : Future.value(const PendingFetchLoaded([]));
        });
        final bloc = build();
        bloc
          ..add(const PendingConfirmationsSessionStarted())
          ..add(
            const PendingConfirmationsRefreshRequested(
              PendingRefreshTrigger.action,
            ),
          );
        await settle();
        gate.complete(PendingFetchLoaded([fakePending()]));
        await settle();
        await settle();
        expect(calls, 2);
        expect(bloc.state.items, isEmpty);
        expect(bloc.state.blocking, isFalse);
        await bloc.close();
      },
    );

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'reset_vide_tout',
      setUp: () => stubPending(repository, [fakePending()]),
      build: build,
      act: (bloc) async {
        bloc.add(const PendingConfirmationsSessionStarted());
        await settle();
        bloc
          ..add(const PendingConfirmationsResetRequested())
          ..add(
            const PendingConfirmationsRefreshRequested(
              PendingRefreshTrigger.resume,
            ),
          );
      },
      skip: 1,
      expect: () => const [PendingConfirmationState()],
      verify: (_) => verify(repository.fetchPending).called(1),
    );

    test('lecture partie avant un reset ne s applique pas', () async {
      final gate = Completer<PendingFetch>();
      when(repository.fetchPending).thenAnswer((_) => gate.future);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      bloc.add(const PendingConfirmationsResetRequested());
      await settle();
      gate.complete(PendingFetchLoaded([fakePending()]));
      await settle();
      expect(bloc.state, const PendingConfirmationState());
      // Nouvelle session : la lecture repart, sans attendre l'ancienne.
      stubPending(repository, [fakePending(id: 'd9')]);
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      expect(bloc.state.items.single.declarationId, 'd9');
      await bloc.close();
    });

    // yadony-back #811 : refus `delivery-dispute-decided` reçu sur la fiche.
    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'livraison_tranchee_retenue_une_fois',
      build: build,
      act: (bloc) => bloc
        ..add(const PendingDeliveryDecidedNoted('b1'))
        ..add(const PendingDeliveryDecidedNoted('b1'))
        ..add(const PendingDeliveryDecidedNoted('b2')),
      expect: () => const [
        PendingConfirmationState(deliveryDecidedBidIds: {'b1'}),
        PendingConfirmationState(deliveryDecidedBidIds: {'b1', 'b2'}),
      ],
      verify: (_) => verifyNever(repository.fetchPending),
    );

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'livraison_tranchee_oubliee_au_reset',
      build: build,
      act: (bloc) => bloc
        ..add(const PendingDeliveryDecidedNoted('b1'))
        ..add(const PendingConfirmationsResetRequested()),
      expect: () => const [
        PendingConfirmationState(deliveryDecidedBidIds: {'b1'}),
        PendingConfirmationState(),
      ],
    );

    test('livraison_tranchee_gardee_par_une_lecture', () async {
      final bloc = build();
      bloc.add(const PendingDeliveryDecidedNoted('b1'));
      await settle();
      stubPending(repository, [fakePending()]);
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      expect(bloc.state.availability, PendingAvailability.available);
      expect(bloc.state.deliveryDecidedBidIds, {'b1'});
      when(
        repository.fetchPending,
      ).thenAnswer((_) async => const PendingFetchUnavailable());
      bloc.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.resume,
        ),
      );
      await settle();
      expect(bloc.state.availability, PendingAvailability.unavailable);
      expect(bloc.state.deliveryDecidedBidIds, {'b1'});
      await bloc.close();
    });

    test('aucune_lecture_de_colis', () async {
      stubPending(repository, [
        fakePending(kind: PendingConfirmationKind.confirmDelivery),
      ]);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      verify(repository.fetchPending).called(1);
      verifyNoMoreInteractions(repository);
      await bloc.close();
    });
  });

  group('push', () {
    late StreamController<Map<String, dynamic>> pushes;

    setUp(() => pushes = StreamController<Map<String, dynamic>>.broadcast());
    tearDown(() => pushes.close());

    Future<PendingConfirmationBloc> started() async {
      final bloc = build(pushes: pushes.stream);
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      return bloc;
    }

    test('push_du_type_relit', () async {
      stubPending(repository, const []);
      final bloc = await started();
      pushes.add({'type': 'HANDOVER_CONFIRMATION_PENDING', 'bidId': 'bx'});
      await settle();
      await settle();
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('push_du_type_relit_le_nouveau_snoozedUntil', () async {
      final later = kPendingNow.add(const Duration(hours: 2));
      stubPendingSequence(repository, [
        [
          fakePending(
            kind: PendingConfirmationKind.askSenderHandover,
            snoozedUntil: later,
          ),
        ],
        [fakePending(kind: PendingConfirmationKind.askSenderHandover)],
      ]);
      final bloc = await started();
      expect(bloc.state.screen, isNull);
      expect(bloc.state.items.single.snoozedUntil, later);
      pushes.add({'type': 'HANDOVER_CONFIRMATION_PENDING'});
      await settle();
      await settle();
      expect(bloc.state.items.single.snoozedUntil, isNull);
      expect(bloc.state.screen, isA<SinglePendingScreen>());
      await bloc.close();
    });

    test('push_d_un_colis_de_la_liste_relit', () async {
      stubPending(repository, [fakePending(bidId: 'b42')]);
      final bloc = await started();
      pushes.add({'type': 'BID_ACCEPTED', 'bidId': 'b42'});
      await settle();
      await settle();
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('push_sans_rapport_ignore', () async {
      stubPending(repository, [fakePending(bidId: 'b42')]);
      final bloc = await started();
      pushes.add({'type': 'BID_ACCEPTED', 'bidId': 'b7'});
      pushes.add({'type': 'MESSAGE'});
      await settle();
      verify(repository.fetchPending).called(1);
      await bloc.close();
    });

    test('push avant la session ignoré', () async {
      stubPending(repository, const []);
      final bloc = build(pushes: pushes.stream);
      pushes.add({'type': 'HANDOVER_CONFIRMATION_PENDING'});
      await settle();
      verifyNever(repository.fetchPending);
      await bloc.close();
    });
  });

  group('étapes', () {
    test('etape_dont_l_element_disparait_revient_a_la_liste', () async {
      stubPendingSequence(repository, [
        [fakePending(), fakePending(id: 'd2')],
        [fakePending(id: 'd2')],
      ]);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      bloc.add(const PendingStepRequested(PendingConfirmOne('d1')));
      await settle();
      expect(bloc.state.step, const PendingConfirmOne('d1'));
      bloc.add(
        const PendingConfirmationsRefreshRequested(PendingRefreshTrigger.push),
      );
      await settle();
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.listChanged, isTrue);
      // Une nouvelle étape efface le bandeau.
      bloc.add(const PendingStepRequested(PendingDenyOne('d2')));
      await settle();
      expect(bloc.state.listChanged, isFalse);
      await bloc.close();
    });

    test('etape toujours valable gardée', () async {
      stubPending(repository, [fakePending(), fakePending(id: 'd2')]);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      bloc.add(const PendingStepRequested(PendingCertifyAll()));
      await settle();
      bloc.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.resume,
        ),
      );
      await settle();
      expect(bloc.state.step, const PendingCertifyAll());
      expect(bloc.state.listChanged, isFalse);
      await bloc.close();
    });

    test('etape_photos_survit_a_une_liste_vide', () async {
      stubPendingSequence(repository, [
        [fakePending()],
        const [],
      ]);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      final photos = PendingPhotos([PhotoTarget.of(fakePending())]);
      bloc.add(PendingStepRequested(photos));
      await settle();
      bloc.add(
        const PendingConfirmationsRefreshRequested(PendingRefreshTrigger.push),
      );
      await settle();
      expect(bloc.state.screen, isNull);
      expect(bloc.state.step, photos);
      expect(bloc.state.blocking, isTrue);
      await bloc.close();
    });
  });

  group('mesure', () {
    test('ecran_affiche_mesure_une_fois', () async {
      stubPending(repository, [fakePending(), fakePending(id: 'd2')]);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      bloc.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.resume,
        ),
      );
      await settle();
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationShown,
          properties: {'kind': 'confirm_handover', 'count': 2},
        ),
      ).called(1);
      verify(
        () => analytics.logScreen('confirmations/confirm-handover'),
      ).called(1);
      await bloc.close();
    });

    test('chaque écran a son nom mesuré', () {
      expect(
        PendingConfirmationKind.values.map(PendingConfirmationBloc.screenName),
        [
          'ask-handover',
          'confirm-handover',
          'handover-denied',
          'ask-delivery',
          'confirm-delivery',
          'delivery-denied',
          'external-delivery',
        ],
      );
    });

    test('étape mesurée comme écran', () async {
      stubPending(repository, [fakePending(), fakePending(id: 'd2')]);
      final bloc = build();
      bloc.add(const PendingConfirmationsSessionStarted());
      await settle();
      bloc
        ..add(const PendingStepRequested(PendingDenyOne('d1')))
        ..add(const PendingStepRequested(PendingCertifyAll()))
        ..add(const PendingStepRequested(PendingConfirmOne('d1')))
        ..add(const PendingStepRequested(PendingOverview()));
      await settle();
      verify(
        () => analytics.logScreen('confirmations/confirm-handover/deny'),
      ).called(1);
      verify(
        () => analytics.logScreen('confirmations/confirm-handover/certify-all'),
      ).called(1);
      verify(
        () => analytics.logScreen('confirmations/confirm-handover/one'),
      ).called(1);
      await bloc.close();
    });

    blocTest<PendingConfirmationBloc, PendingConfirmationState>(
      'sortie mesurée sans rien changer',
      build: build,
      act: (bloc) => bloc.add(const PendingExitTapped(PendingExit.support)),
      expect: () => const <PendingConfirmationState>[],
      verify: (_) => verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationExitTapped,
          properties: {'kind': 'none', 'exit': 'support'},
        ),
      ).called(1),
    );
  });
}
