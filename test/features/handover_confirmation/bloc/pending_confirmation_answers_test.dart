import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/pending_fakes.dart';

void main() {
  setUpAll(setUpPendingFakes);

  late MockHandoverDeclarationRepository repository;
  late MockAnalyticsService analytics;
  late MockDonyMediaService media;
  late DateTime now;

  setUp(() {
    repository = MockHandoverDeclarationRepository();
    analytics = MockAnalyticsService();
    media = MockDonyMediaService();
    stubAnalytics(analytics);
    now = kPendingNow;
    when(
      () => repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
    ).thenAnswer((_) async => kDeclarationOk);
    when(
      () => repository.respond(any(), any(), photoKey: any(named: 'photoKey')),
    ).thenAnswer((_) async => kDeclarationOk);
  });

  Future<PendingConfirmationBloc> started(
    List<List<PendingConfirmation>> lists,
  ) async {
    stubPendingSequence(repository, lists);
    final bloc = buildPendingBloc(
      repository: repository,
      analytics: analytics,
      media: media,
      now: () => now,
    );
    bloc.add(const PendingConfirmationsSessionStarted());
    await settle();
    return bloc;
  }

  Future<void> answer(
    PendingConfirmationBloc bloc,
    PendingAnswer answer, {
    String? id,
  }) async {
    bloc.add(PendingAnswerSubmitted(answer, declarationId: id));
    await settle();
    await settle();
  }

  group('écran 1 : remise', () {
    final ask = fakePending(
      kind: PendingConfirmationKind.askSenderHandover,
      bidId: 'b1',
    );

    test('oui_declare_la_remise_puis_relit', () async {
      final bloc = await started([
        [ask],
        const [],
      ]);
      await answer(bloc, PendingAnswer.handedOver);
      verify(
        () => repository.declare('b1', DeclareAction.handedOver),
      ).called(1);
      verify(repository.fetchPending).called(2);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationAnswered,
          properties: {
            'kind': 'ask_sender_handover',
            'answer': 'handed_over',
            'count': 1,
          },
        ),
      ).called(1);
      expect(bloc.state.blocking, isFalse);
      expect(bloc.state.submitting, isFalse);
      await bloc.close();
    });

    test('pas_encore_ferme_puis_revient_apres_snoozedUntil', () async {
      final until = kPendingNow.add(const Duration(hours: 2));
      final snoozed = fakePending(
        kind: PendingConfirmationKind.askSenderHandover,
        bidId: 'b1',
        snoozedUntil: until,
      );
      final bloc = await started([
        [ask],
        [snoozed],
      ]);
      await answer(bloc, PendingAnswer.notYet);
      verify(() => repository.respond('d1', RespondAction.notYet)).called(1);
      expect(bloc.state.screen, isNull);
      expect(bloc.state.blocking, isFalse);
      expect(bloc.state.items.single.snoozedUntil, until);

      // Reprise avant la relance : toujours rien.
      bloc.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.resume,
        ),
      );
      await settle();
      expect(bloc.state.screen, isNull);

      // Reprise après la relance : la question revient.
      now = until.add(const Duration(minutes: 1));
      bloc.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.resume,
        ),
      );
      await settle();
      expect(bloc.state.screen, SinglePendingScreen(snoozed));
      await bloc.close();
    });

    test('back_ancien_sans_snoozedUntil_revient_a_la_reprise', () async {
      final bloc = await started([
        [ask],
      ]);
      await answer(bloc, PendingAnswer.notYet);
      expect(bloc.state.screen, SinglePendingScreen(ask));
      await bloc.close();
    });

    test('double_appui_un_seul_appel', () async {
      final bloc = await started([
        [ask],
        const [],
      ]);
      bloc
        ..add(const PendingAnswerSubmitted(PendingAnswer.handedOver))
        ..add(const PendingAnswerSubmitted(PendingAnswer.handedOver))
        ..add(const PendingAnswerSubmitted(PendingAnswer.notYet));
      await settle();
      await settle();
      verify(() => repository.declare(any(), any())).called(1);
      verifyNever(() => repository.respond(any(), any()));
      await bloc.close();
    });

    test('pendant l envoi, la réponse en cours est connue', () async {
      final bloc = await started([
        [ask],
      ]);
      final states = <bool>[];
      final sub = bloc.stream.listen(
        (s) => states.add(s.busyAnswer == PendingAnswer.handedOver),
      );
      await answer(bloc, PendingAnswer.handedOver);
      expect(states.first, isTrue);
      expect(bloc.state.busyAnswer, isNull);
      await sub.cancel();
      await bloc.close();
    });

    test('echec_reseau_garde_l_ecran_et_mesure', () async {
      when(
        () => repository.declare(any(), any()),
      ).thenThrow(const OfflineException());
      final bloc = await started([
        [ask],
      ]);
      await answer(bloc, PendingAnswer.handedOver);
      expect(bloc.state.screen, SinglePendingScreen(ask));
      expect(bloc.state.error, const OfflineException());
      expect(bloc.state.submitting, isFalse);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationFailed,
          properties: {
            'kind': 'ask_sender_handover',
            'answer': 'handed_over',
            'error_code': 'OFFLINE',
          },
        ),
      ).called(1);
      // Une nouvelle réponse efface l'erreur.
      when(
        () => repository.declare(any(), any()),
      ).thenAnswer((_) async => kDeclarationOk);
      await answer(bloc, PendingAnswer.handedOver);
      expect(bloc.state.error, isNull);
      await bloc.close();
    });

    test('réponse sans rapport avec l écran ignorée', () async {
      final bloc = await started([
        [ask],
      ]);
      await answer(bloc, PendingAnswer.contest);
      verifyNever(() => repository.respond(any(), any()));
      verifyNever(() => repository.declare(any(), any()));
      await bloc.close();
    });
  });

  group('écrans 2, 3 et 3b : le voyageur répond', () {
    final d1 = fakePending(bidId: 'b1');
    final d2 = fakePending(id: 'd2', counterpartName: 'Awa S.');

    test('recu_confirme_puis_passe_aux_photos', () async {
      final bloc = await started([
        [d1, d2],
        [d2],
      ]);
      bloc.add(const PendingStepRequested(PendingConfirmOne('d1')));
      await settle();
      await answer(bloc, PendingAnswer.received, id: 'd1');
      verify(() => repository.respond('d1', RespondAction.confirm)).called(1);
      expect(bloc.state.step, PendingPhotos([PhotoTarget.of(d1)]));
      expect(bloc.state.blocking, isTrue);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationAnswered,
          properties: {
            'kind': 'confirm_handover',
            'answer': 'received',
            'count': 1,
          },
        ),
      ).called(1);
      verify(() => analytics.logScreen('confirmations/photos')).called(1);
      await bloc.close();
    });

    test('pas_recu_dement_puis_relit', () async {
      final bloc = await started([
        [d1, d2],
        [d2],
      ]);
      bloc.add(const PendingStepRequested(PendingDenyOne('d1')));
      await settle();
      await answer(bloc, PendingAnswer.notReceived, id: 'd1');
      verify(() => repository.respond('d1', RespondAction.deny)).called(1);
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.listChanged, isFalse);
      expect(bloc.state.screen!.items, [d2]);
      await bloc.close();
    });

    test('reponse_perimee_relit_la_liste', () async {
      when(
        () => repository.respond(any(), any()),
      ).thenThrow(const ConflictException('x', code: 'declaration-not-open'));
      final bloc = await started([
        [d1, d2],
        [d2],
      ]);
      bloc.add(const PendingStepRequested(PendingConfirmOne('d1')));
      await settle();
      await answer(bloc, PendingAnswer.received, id: 'd1');
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.listChanged, isTrue);
      expect(bloc.state.error, isNull);
      expect(bloc.state.submitting, isFalse);
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('absence_report_open_affiche_l_erreur_et_relit', () async {
      const error = ValidationException('x', code: 'absence-report-open');
      when(() => repository.respond(any(), any())).thenThrow(error);
      final bloc = await started([
        [d1, d2],
      ]);
      bloc.add(const PendingStepRequested(PendingDenyOne('d1')));
      await settle();
      await answer(bloc, PendingAnswer.notReceived, id: 'd1');
      expect(bloc.state.error, error);
      expect(bloc.state.step, const PendingDenyOne('d1'));
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('retour_revient_a_la_liste', () async {
      final bloc = await started([
        [d1, d2],
      ]);
      bloc.add(const PendingStepRequested(PendingDenyOne('d1')));
      await settle();
      bloc.add(const PendingStepRequested(PendingOverview()));
      await settle();
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.screen, isA<HandoverGroupScreen>());
      await bloc.close();
    });
  });
}
