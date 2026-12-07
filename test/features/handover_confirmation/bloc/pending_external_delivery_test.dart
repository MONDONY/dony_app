import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/pending_fakes.dart';

/// Question « Avez-vous livré ce colis ? » d'un colis hors Yadony
/// (`ASK_EXTERNAL_DELIVERY`) : lignes sans déclaration ni offre.
void main() {
  setUpAll(setUpPendingFakes);

  late MockHandoverDeclarationRepository repository;
  late MockExternalParcelRepository external;
  late MockAnalyticsService analytics;
  late StreamController<Map<String, dynamic>> pushes;

  setUp(() {
    repository = MockHandoverDeclarationRepository();
    external = MockExternalParcelRepository();
    analytics = MockAnalyticsService();
    pushes = StreamController<Map<String, dynamic>>.broadcast();
    stubAnalytics(analytics);
    when(
      () => external.answerDelivery(any(), any()),
    ).thenAnswer((_) async => kExternalParcelOk);
  });

  tearDown(() => pushes.close());

  Future<PendingConfirmationBloc> started(
    List<List<PendingConfirmation>> lists, {
    bool live = true,
    MockDonyMediaService? media,
  }) async {
    stubPendingSequence(repository, lists);
    final bloc = buildPendingBloc(
      repository: repository,
      analytics: analytics,
      externalRepository: external,
      media: media,
      pushes: pushes.stream,
      live: live,
    );
    bloc.add(const PendingConfirmationsSessionStarted());
    await settle();
    return bloc;
  }

  Future<void> answer(
    PendingConfirmationBloc bloc,
    PendingAnswer answer,
  ) async {
    bloc.add(PendingAnswerSubmitted(answer));
    await settle();
    await settle();
  }

  final ask = fakeExternalPending();

  test('la ligne hors Yadony ouvre son écran, mesuré', () async {
    final bloc = await started([
      [ask],
    ]);
    expect(bloc.state.screen, isA<SinglePendingScreen>());
    expect(
      bloc.state.screen!.kind,
      PendingConfirmationKind.askExternalDelivery,
    );
    expect(bloc.state.blocking, isTrue);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.pendingConfirmationShown,
        properties: {'kind': 'ask_external_delivery', 'count': 1},
      ),
    ).called(1);
    verify(
      () => analytics.logScreen('confirmations/external-delivery'),
    ).called(1);
    await bloc.close();
  });

  test('regroupements : identifiants nuls sans exception', () {
    final screen = resolvePendingScreen(
      [ask, fakePending()],
      supported: kSupportedPendingKinds,
      now: kPendingNow,
    )!;
    expect(screen, isA<SinglePendingScreen>());
    expect(screen.bidIds, isEmpty);
    expect(screen.declarationIds, isEmpty);
    expect(screen.rowKeys, ['e1']);
  });

  test('« Livré » : answerDelivery(delivered) puis ligne suivante', () async {
    final next = fakeExternalPending(
      parcelId: 'e2',
      counterpartName: 'Moussa D.',
    );
    final bloc = await started([
      [ask, next],
      [next],
    ]);
    await answer(bloc, PendingAnswer.delivered);
    verify(
      () => external.answerDelivery('e1', ExternalDeliveryAnswer.delivered),
    ).called(1);
    verifyNever(() => repository.declare(any(), any()));
    verify(repository.fetchPending).called(2);
    expect(
      (bloc.state.screen as SinglePendingScreen).item.externalParcelId,
      'e2',
    );
    expect(bloc.state.submitting, isFalse);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.pendingConfirmationAnswered,
        properties: {
          'kind': 'ask_external_delivery',
          'answer': 'delivered',
          'count': 1,
        },
      ),
    ).called(1);
    await bloc.close();
  });

  test('« Pas encore » : answerDelivery(notYet), la ligne sort jusqu à '
      'snoozedUntil', () async {
    final until = kPendingNow.add(const Duration(hours: 24));
    final bloc = await started([
      [ask],
      [fakeExternalPending(snoozedUntil: until)],
    ]);
    await answer(bloc, PendingAnswer.notYet);
    verify(
      () => external.answerDelivery('e1', ExternalDeliveryAnswer.notYet),
    ).called(1);
    verifyNever(() => repository.respond(any(), any()));
    expect(bloc.state.screen, isNull);
    expect(bloc.state.blocking, isFalse);
    expect(bloc.state.items.single.snoozedUntil, until);
    await bloc.close();
  });

  test('« Rendu à l expéditeur » : answerDelivery(returned)', () async {
    final bloc = await started([
      [ask],
      const [],
    ]);
    await answer(bloc, PendingAnswer.returned);
    verify(
      () => external.answerDelivery('e1', ExternalDeliveryAnswer.returned),
    ).called(1);
    expect(PendingAnswer.returned.analytics, 'returned');
    expect(bloc.state.screen, isNull);
    await bloc.close();
  });

  test('409 transition invalide : ligne retirée, liste relue, rien n est '
      'affiché en erreur', () async {
    when(() => external.answerDelivery(any(), any())).thenThrow(
      const ConflictException(
        'conflict',
        code: 'external-parcel-invalid-transition',
      ),
    );
    final next = fakeExternalPending(parcelId: 'e2');
    final bloc = await started([
      [ask, next],
      [next],
    ]);
    await answer(bloc, PendingAnswer.delivered);
    verify(repository.fetchPending).called(2);
    expect(
      (bloc.state.screen as SinglePendingScreen).item.externalParcelId,
      'e2',
    );
    expect(bloc.state.error, isNull);
    expect(bloc.state.listChanged, isTrue);
    expect(bloc.state.submitting, isFalse);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.pendingConfirmationFailed,
        properties: {
          'kind': 'ask_external_delivery',
          'answer': 'delivered',
          'error_code': 'external-parcel-invalid-transition',
        },
      ),
    ).called(1);
    await bloc.close();
  });

  test('autre échec : message affiché, la ligne reste', () async {
    when(
      () => external.answerDelivery(any(), any()),
    ).thenThrow(const OfflineException('offline'));
    final bloc = await started([
      [ask],
      [ask],
    ]);
    await answer(bloc, PendingAnswer.notYet);
    expect(bloc.state.error, isA<OfflineException>());
    expect(bloc.state.screen, isNotNull);
    expect(bloc.state.submitting, isFalse);
    await bloc.close();
  });

  test('plusieurs colis du même trajet : un écran à la fois', () async {
    final e2 = fakeExternalPending(parcelId: 'e2');
    final e3 = fakeExternalPending(parcelId: 'e3');
    final bloc = await started([
      [ask, e2, e3],
      [e2, e3],
      [e3],
      const [],
    ]);
    String shown() =>
        (bloc.state.screen as SinglePendingScreen).item.externalParcelId!;
    expect(shown(), 'e1');
    await answer(bloc, PendingAnswer.delivered);
    expect(shown(), 'e2');
    await answer(bloc, PendingAnswer.returned);
    expect(shown(), 'e3');
    await answer(bloc, PendingAnswer.delivered);
    expect(bloc.state.screen, isNull);
    await bloc.close();
  });

  test('une réponse sans effet sur ce kind est ignorée', () async {
    final bloc = await started([
      [ask],
    ]);
    await answer(bloc, PendingAnswer.received);
    verifyNever(() => external.answerDelivery(any(), any()));
    verifyNever(() => repository.respond(any(), any()));
    await bloc.close();
  });

  test('« Livré » hors Yadony n efface pas la photo de l écran 6', () async {
    final media = MockDonyMediaService();
    when(
      () => media.pick(source: any(named: 'source')),
    ).thenAnswer((_) async => XFile('/tmp/livraison.jpg'));
    final traveler = fakePending(
      kind: PendingConfirmationKind.askTravelerDelivery,
      bidId: 'b1',
    );
    final bloc = await started([
      [traveler],
      [ask],
      const [],
    ], media: media);
    // Photo prise pour la livraison d'un colis Yadony (écran 6)...
    bloc.add(const PendingPhotoRequested());
    await settle();
    expect(bloc.state.deliveryPhotoPath, '/tmp/livraison.jpg');
    // ... puis la question du colis hors Yadony arrive et reçoit « Livré ».
    pushes.add({'type': 'EXTERNAL_DELIVERY_QUESTION'});
    await settle();
    await settle();
    expect(
      bloc.state.screen!.kind,
      PendingConfirmationKind.askExternalDelivery,
    );

    await answer(bloc, PendingAnswer.delivered);

    verify(
      () => external.answerDelivery('e1', ExternalDeliveryAnswer.delivered),
    ).called(1);
    expect(bloc.state.deliveryPhotoPath, '/tmp/livraison.jpg');
    await bloc.close();
  });

  test('push EXTERNAL_DELIVERY_QUESTION relit la liste', () async {
    final bloc = await started([
      const [],
      [ask],
    ]);
    expect(bloc.state.screen, isNull);
    pushes.add({
      'type': 'EXTERNAL_DELIVERY_QUESTION',
      'announcementId': 'a1',
      'count': '1',
    });
    await settle();
    await settle();
    verify(repository.fetchPending).called(2);
    expect(
      bloc.state.screen!.kind,
      PendingConfirmationKind.askExternalDelivery,
    );
    await bloc.close();
  });

  test('interrupteur éteint : rien n est lu, la question non plus', () async {
    final bloc = await started([
      [ask],
    ], live: false);
    pushes.add({'type': 'EXTERNAL_DELIVERY_QUESTION'});
    await settle();
    verifyNever(repository.fetchPending);
    expect(bloc.state.screen, isNull);
    expect(bloc.state.blocking, isFalse);
    await bloc.close();
  });
}
