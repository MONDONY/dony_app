import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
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

  group('écrans 2a, 2b et 4 : tout reçu et photos', () {
    final d1 = fakePending(bidId: 'b1');
    final d2 = fakePending(id: 'd2', bidId: 'b2', counterpartName: 'Awa S.');
    final d3 = fakePending(id: 'd3', bidId: 'b3');

    setUp(() {
      when(
        () => repository.confirmAll(any(), any()),
      ).thenAnswer((_) async => const []);
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenAnswer((_) async => 'k');
      when(() => repository.attachPhoto(any(), any())).thenAnswer((_) async {});
    });

    Future<PendingConfirmationBloc> inPhotos(
      List<PendingConfirmation> shown,
    ) async {
      final bloc = await started([shown, const []]);
      bloc.add(const PendingStepRequested(PendingCertifyAll()));
      await settle();
      await answer(bloc, PendingAnswer.certifyAll);
      return bloc;
    }

    test('tout_recu_envoie_la_liste_affichee_dans_l_ordre', () async {
      final bloc = await inPhotos([d3, d1, d2]);
      verify(() => repository.confirmAll('a1', ['d3', 'd1', 'd2'])).called(1);
      expect(
        bloc.state.step,
        PendingPhotos([
          PhotoTarget.of(d3),
          PhotoTarget.of(d1),
          PhotoTarget.of(d2),
        ]),
      );
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationAnswered,
          properties: {
            'kind': 'confirm_handover',
            'answer': 'certify_all',
            'count': 3,
          },
        ),
      ).called(1);
      await bloc.close();
    });

    test('confirm_all_liste_perimee_revient_a_la_liste', () async {
      when(() => repository.confirmAll(any(), any())).thenThrow(
        const ValidationException('x', code: 'declaration-list-stale'),
      );
      final bloc = await started([
        [d1, d2],
        [d1, d2, d3],
      ]);
      bloc.add(const PendingStepRequested(PendingCertifyAll()));
      await settle();
      await answer(bloc, PendingAnswer.certifyAll);
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.listChanged, isTrue);
      expect(bloc.state.error, isNull);
      expect(bloc.state.screen!.items, hasLength(3));
      await bloc.close();
    });

    // yadony-back #811 : 422 d'une liste vide, traité comme une liste périmée.
    test('confirm_all_liste_vide_revient_a_la_liste', () async {
      when(() => repository.confirmAll(any(), any())).thenThrow(
        const ValidationException('x', code: 'declaration-list-empty'),
      );
      final bloc = await started([
        [d1, d2],
        [d1, d2, d3],
      ]);
      bloc.add(const PendingStepRequested(PendingCertifyAll()));
      await settle();
      await answer(bloc, PendingAnswer.certifyAll);
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.listChanged, isTrue);
      expect(bloc.state.error, isNull);
      await bloc.close();
    });

    test('photo_envoyee_puis_rattachee', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/p.jpg'));
      final bloc = await inPhotos([d1, d2]);
      bloc.add(const PendingPhotoRequested(declarationId: 'd2'));
      await settle();
      await settle();
      verifyInOrder([
        () => repository.uploadPhoto('b2', '/tmp/p.jpg'),
        () => repository.attachPhoto('d2', 'k'),
      ]);
      final step = bloc.state.step as PendingPhotos;
      expect(step.targets[1].status, PhotoSlotStatus.done);
      expect(step.targets[1].localPath, '/tmp/p.jpg');
      expect(step.targets[0].status, PhotoSlotStatus.empty);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.declarationPhotoAdded,
          properties: {'stage': 'handover', 'surface': 'all'},
        ),
      ).called(1);
      await bloc.close();
    });

    test('photo_en_echec_n_empeche_pas_de_terminer', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/p.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenThrow(const OfflineException());
      final bloc = await inPhotos([d1, d2]);
      bloc.add(const PendingPhotoRequested(declarationId: 'd1'));
      await settle();
      await settle();
      final step = bloc.state.step as PendingPhotos;
      expect(step.targets.first.status, PhotoSlotStatus.failed);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.declarationPhotoFailed,
          properties: {'stage': 'handover', 'error_code': 'OFFLINE'},
        ),
      ).called(1);
      bloc.add(const PendingPhotosFinished());
      await settle();
      await settle();
      expect(bloc.state.step, const PendingOverview());
      expect(bloc.state.blocking, isFalse);
      await bloc.close();
    });

    test('prise_annulee_ne_change_rien', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => null);
      final bloc = await inPhotos([d1, d2]);
      final before = bloc.state;
      bloc.add(const PendingPhotoRequested(declarationId: 'd1'));
      await settle();
      expect(bloc.state, before);
      verifyNever(() => repository.uploadPhoto(any(), any()));
      await bloc.close();
    });

    test('appareil photo refusé ne change rien', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(Exception('permission'));
      final bloc = await inPhotos([d1, d2]);
      final before = bloc.state;
      bloc.add(const PendingPhotoRequested(declarationId: 'd1'));
      await settle();
      expect(bloc.state, before);
      await bloc.close();
    });

    test('terminer_ignore_pendant_un_envoi', () async {
      final upload = Completer<String>();
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/p.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenAnswer((_) => upload.future);
      final bloc = await inPhotos([d1, d2]);
      bloc.add(const PendingPhotoRequested(declarationId: 'd1'));
      await settle();
      expect((bloc.state.step as PendingPhotos).busy, isTrue);
      bloc.add(const PendingPhotosFinished());
      await settle();
      expect(bloc.state.step, isA<PendingPhotos>());
      // Second appui sur la même photo pendant l'envoi : ignoré.
      bloc.add(const PendingPhotoRequested(declarationId: 'd1'));
      await settle();
      verify(() => media.pick(source: any(named: 'source'))).called(1);
      upload.complete('k');
      await settle();
      await settle();
      expect((bloc.state.step as PendingPhotos).busy, isFalse);
      await bloc.close();
    });

    test('relecture_pendant_photos_garde_la_fenetre', () async {
      final bloc = await inPhotos([d1, d2]);
      bloc.add(
        const PendingConfirmationsRefreshRequested(PendingRefreshTrigger.push),
      );
      await settle();
      expect(bloc.state.screen, isNull);
      expect(bloc.state.step, isA<PendingPhotos>());
      expect(bloc.state.blocking, isTrue);
      await bloc.close();
    });

    test('terminer_relit_et_ferme', () async {
      final bloc = await inPhotos([d1, d2]);
      clearInteractions(repository);
      bloc.add(const PendingPhotosFinished());
      await settle();
      await settle();
      verify(repository.fetchPending).called(1);
      expect(bloc.state.blocking, isFalse);
      await bloc.close();
    });

    test('une seule photo après « Reçu » : surface single', () async {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/p.jpg'));
      final bloc = await started([
        [d1],
        const [],
      ]);
      bloc.add(const PendingStepRequested(PendingConfirmOne('d1')));
      await settle();
      await answer(bloc, PendingAnswer.received, id: 'd1');
      bloc.add(const PendingPhotoRequested(declarationId: 'd1'));
      await settle();
      await settle();
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.declarationPhotoAdded,
          properties: {'stage': 'handover', 'surface': 'single'},
        ),
      ).called(1);
      await bloc.close();
    });
  });

  group('écran 6 : le voyageur dit s il a livré', () {
    final ask = fakePending(
      kind: PendingConfirmationKind.askTravelerDelivery,
      bidId: 'b1',
    );

    setUp(() {
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/livraison.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenAnswer((_) async => 'tracking/b1/k.jpg');
    });

    test('livre_sans_photo_declare_directement', () async {
      final bloc = await started([
        [ask],
        const [],
      ]);
      await answer(bloc, PendingAnswer.delivered);
      verify(() => repository.declare('b1', DeclareAction.delivered)).called(1);
      verifyNever(() => repository.uploadPhoto(any(), any()));
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationAnswered,
          properties: {
            'kind': 'ask_traveler_delivery',
            'answer': 'delivered',
            'count': 1,
            'with_photo': false,
          },
        ),
      ).called(1);
      await bloc.close();
    });

    test('livre_avec_photo_envoie_puis_declare', () async {
      final bloc = await started([
        [ask],
        const [],
      ]);
      bloc.add(const PendingPhotoRequested());
      await settle();
      expect(bloc.state.deliveryPhotoPath, '/tmp/livraison.jpg');
      await answer(bloc, PendingAnswer.delivered);
      verifyInOrder([
        () => repository.uploadPhoto('b1', '/tmp/livraison.jpg'),
        () => repository.declare(
          'b1',
          DeclareAction.delivered,
          photoKey: 'tracking/b1/k.jpg',
        ),
      ]);
      expect(bloc.state.deliveryPhotoPath, isNull);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.declarationPhotoAdded,
          properties: {'stage': 'delivery', 'surface': 'window'},
        ),
      ).called(1);
      await bloc.close();
    });

    test('photo retirée avant l envoi', () async {
      final bloc = await started([
        [ask],
      ]);
      bloc.add(const PendingPhotoRequested());
      await settle();
      bloc.add(const PendingDeliveryPhotoRemoved());
      await settle();
      expect(bloc.state.deliveryPhotoPath, isNull);
      await bloc.close();
    });

    test('photo_en_echec_ne_declare_pas_et_propose_sans_photo', () async {
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenThrow(const OfflineException());
      final bloc = await started([
        [ask],
        [ask],
        const [],
      ]);
      bloc.add(const PendingPhotoRequested());
      await settle();
      await answer(bloc, PendingAnswer.delivered);
      verifyNever(
        () =>
            repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
      );
      expect(bloc.state.error?.code, kDeliveryPhotoFailedCode);
      expect(bloc.state.deliveryPhotoPath, '/tmp/livraison.jpg');
      // « Envoyer sans photo ».
      bloc
        ..add(const PendingDeliveryPhotoRemoved())
        ..add(const PendingAnswerSubmitted(PendingAnswer.delivered));
      await settle();
      await settle();
      verify(() => repository.declare('b1', DeclareAction.delivered)).called(1);
      expect(bloc.state.error, isNull);
      await bloc.close();
    });

    test('pas_encore_reporte_la_question', () async {
      final snoozed = fakePending(
        kind: PendingConfirmationKind.askTravelerDelivery,
        bidId: 'b1',
        snoozedUntil: kPendingNow.add(const Duration(hours: 1)),
      );
      final bloc = await started([
        [ask],
        [snoozed],
      ]);
      await answer(bloc, PendingAnswer.notYet);
      verify(() => repository.respond('d1', RespondAction.notYet)).called(1);
      expect(bloc.state.screen, isNull);
      expect(bloc.state.items, [snoozed]);
      await bloc.close();
    });

    test('trip_not_departed_affiche_l_erreur', () async {
      const error = ValidationException('x', code: 'trip-not-departed');
      when(
        () =>
            repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
      ).thenThrow(error);
      final bloc = await started([
        [ask],
      ]);
      await answer(bloc, PendingAnswer.delivered);
      expect(bloc.state.error, error);
      expect(bloc.state.listChanged, isFalse);
      expect(bloc.state.screen, SinglePendingScreen(ask));
      expect(bloc.state.deliveryDecidedBidIds, isEmpty);
      await bloc.close();
    });

    // yadony-back #811 : livraison déjà tranchée par l'équipe.
    test(
      'delivery_dispute_decided_garde_le_message_et_retient_le_colis',
      () async {
        const error = ConflictException('x', code: kDeliveryDisputeDecidedCode);
        when(
          () => repository.declare(
            any(),
            any(),
            photoKey: any(named: 'photoKey'),
          ),
        ).thenThrow(error);
        final bloc = await started([
          [ask],
        ]);
        await answer(bloc, PendingAnswer.delivered);
        // Le message (code de retrait, support) reste sur l'écran.
        expect(bloc.state.error, error);
        expect(bloc.state.listChanged, isFalse);
        expect(bloc.state.screen, SinglePendingScreen(ask));
        expect(bloc.state.deliveryDecidedBidIds, {'b1'});
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.pendingConfirmationFailed,
            properties: {
              'kind': 'ask_traveler_delivery',
              'answer': 'delivered',
              'error_code': kDeliveryDisputeDecidedCode,
            },
          ),
        ).called(1);
        await bloc.close();
      },
    );
  });

  group('écran 7 : l expéditeur confirme la livraison', () {
    final confirm = fakePending(kind: PendingConfirmationKind.confirmDelivery);

    test('recu_confirme_la_livraison_et_relit', () async {
      final bloc = await started([
        [confirm],
        const [],
      ]);
      await answer(bloc, PendingAnswer.received);
      verify(() => repository.respond('d1', RespondAction.confirm)).called(1);
      expect(bloc.state.blocking, isFalse);
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('recu_retient_le_colis_pour_la_file_des_avis', () async {
      final bloc = await started([
        [confirm],
        const [],
      ]);
      await answer(bloc, PendingAnswer.received);
      expect(bloc.state.receivedBidId, 'b-d1');

      bloc.add(const PendingRatingPromptConsumed());
      await settle();
      expect(bloc.state.receivedBidId, isNull);
      await bloc.close();
    });

    test('pas_recu_ne_retient_aucun_colis', () async {
      final bloc = await started([
        [confirm],
        const [],
      ]);
      await answer(bloc, PendingAnswer.notReceived);
      expect(bloc.state.receivedBidId, isNull);
      await bloc.close();
    });

    test('recu_en_echec_ne_retient_aucun_colis', () async {
      when(
        () => repository.respond(any(), any()),
      ).thenThrow(const NetworkException('hors ligne'));
      final bloc = await started([
        [confirm],
        [confirm],
      ]);
      await answer(bloc, PendingAnswer.received);
      expect(bloc.state.receivedBidId, isNull);
      await bloc.close();
    });

    test('deconnexion_oublie_le_colis_retenu', () async {
      final bloc = await started([
        [confirm],
        const [],
      ]);
      await answer(bloc, PendingAnswer.received);
      bloc.add(const PendingConfirmationsResetRequested());
      await settle();
      expect(bloc.state.receivedBidId, isNull);
      await bloc.close();
    });

    test('pas_recu_dement_et_relit', () async {
      final bloc = await started([
        [confirm],
        const [],
      ]);
      await answer(bloc, PendingAnswer.notReceived);
      verify(() => repository.respond('d1', RespondAction.deny)).called(1);
      expect(bloc.state.blocking, isFalse);
      await bloc.close();
    });

    test('deja_livre_par_code_relit_sans_erreur', () async {
      when(() => repository.respond(any(), any())).thenThrow(
        const ConflictException('x', code: 'parcel-already-delivered'),
      );
      final bloc = await started([
        [confirm],
        const [],
      ]);
      await answer(bloc, PendingAnswer.received);
      expect(bloc.state.error, isNull);
      expect(bloc.state.listChanged, isTrue);
      expect(bloc.state.blocking, isFalse);
      await bloc.close();
    });
  });

  group('écran 5 : avis de démenti de la remise', () {
    final notice = fakePending(
      kind: PendingConfirmationKind.handoverDeniedNotice,
    );

    test('compris_acquitte_et_relit', () async {
      final bloc = await started([
        [notice],
        const [],
      ]);
      await answer(bloc, PendingAnswer.acknowledge);
      verify(
        () => repository.respond('d1', RespondAction.acknowledge),
      ).called(1);
      expect(bloc.state.blocking, isFalse);
      await bloc.close();
    });

    test('erreur_retire_et_relit', () async {
      final bloc = await started([
        [notice],
        const [],
      ]);
      await answer(bloc, PendingAnswer.withdraw);
      verify(() => repository.respond('d1', RespondAction.withdraw)).called(1);
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('retrait_perime_relit', () async {
      when(
        () => repository.respond(any(), any()),
      ).thenThrow(const ConflictException('x', code: 'declaration-not-open'));
      final bloc = await started([
        [notice],
        const [],
      ]);
      await answer(bloc, PendingAnswer.withdraw);
      expect(bloc.state.error, isNull);
      expect(bloc.state.listChanged, isTrue);
      expect(bloc.state.blocking, isFalse);
      await bloc.close();
    });
  });

  group('écran 8 : livraison démentie', () {
    final denied = fakePending(kind: PendingConfirmationKind.deliveryDenied);

    test('contester_ouvre_le_litige_et_relit', () async {
      final bloc = await started([
        [denied],
        const [],
      ]);
      await answer(bloc, PendingAnswer.contest);
      verify(() => repository.respond('d1', RespondAction.contest)).called(1);
      expect(bloc.state.blocking, isFalse);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.pendingConfirmationAnswered,
          properties: {
            'kind': 'delivery_denied',
            'answer': 'contest',
            'count': 1,
          },
        ),
      ).called(1);
      await bloc.close();
    });

    test('retirer_et_relit', () async {
      final bloc = await started([
        [denied],
        const [],
      ]);
      await answer(bloc, PendingAnswer.withdraw);
      verify(() => repository.respond('d1', RespondAction.withdraw)).called(1);
      verify(repository.fetchPending).called(2);
      await bloc.close();
    });

    test('delivery_dispute_open_affiche_l_erreur', () async {
      const error = ConflictException('x', code: 'delivery-dispute-open');
      when(() => repository.respond(any(), any())).thenThrow(error);
      final bloc = await started([
        [denied],
      ]);
      await answer(bloc, PendingAnswer.contest);
      expect(bloc.state.error, error);
      expect(bloc.state.screen, SinglePendingScreen(denied));
      await bloc.close();
    });
  });
}
