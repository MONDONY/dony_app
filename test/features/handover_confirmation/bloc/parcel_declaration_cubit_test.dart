import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/bid_fakes.dart';
import '../helpers/gate_harness.dart';
import '../helpers/pending_fakes.dart';

void main() {
  setUpAll(() {
    setUpPendingFakes();
    registerFallbackValue(
      const PendingConfirmationsRefreshRequested(PendingRefreshTrigger.action),
    );
  });

  late MockHandoverDeclarationRepository repository;
  late MockAnalyticsService analytics;
  late MockPendingConfirmationBloc pending;
  late ParcelDeclarationCubit cubit;

  setUp(() {
    repository = MockHandoverDeclarationRepository();
    analytics = MockAnalyticsService();
    stubAnalytics(analytics);
    pending = mockPendingBloc();
    cubit = ParcelDeclarationCubit(
      repository,
      MockDonyMediaService(),
      pending,
      analytics,
    );
    when(
      () => repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
    ).thenAnswer((_) async => kDeclarationOk);
  });

  tearDown(() => cubit.close());

  group('offres', () {
    test('offre_masquee_si_indisponible', () {
      expect(
        parcelDeclarationOfferFor(fakeBid(), isSender: true, available: false),
        isNull,
      );
    });

    test('offre_remise_expediteur_accepte', () {
      expect(
        parcelDeclarationOfferFor(fakeBid(), isSender: true, available: true),
        ParcelDeclarationOffer.handedOver,
      );
      expect(
        parcelDeclarationOfferFor(
          fakeBid(status: 'PENDING'),
          isSender: true,
          available: true,
        ),
        isNull,
      );
    });

    test('offre_masquee_si_signalement_d_absence', () {
      expect(
        parcelDeclarationOfferFor(
          fakeBid(cancellationNoShowStatus: 'REPORTED'),
          isSender: true,
          available: true,
        ),
        isNull,
      );
    });

    test('offre_masquee_cote_voyageur', () {
      expect(
        parcelDeclarationOfferFor(fakeBid(), isSender: false, available: true),
        isNull,
      );
    });
  });

  group('cubit', () {
    test('declarer_envoie_handed_over_et_relit', () async {
      await cubit.declareHandedOver('b1', surface: 'parcel');
      verify(
        () => repository.declare('b1', DeclareAction.handedOver),
      ).called(1);
      expect(cubit.state.status, ParcelDeclarationStatus.success);
      expect(cubit.state.lastAction, DeclareAction.handedOver);
      final event =
          verify(() => pending.add(captureAny())).captured.single
              as PendingConfirmationsRefreshRequested;
      expect(event.trigger, PendingRefreshTrigger.action);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.parcelDeclarationSubmitted,
          properties: {
            'action': 'handed_over',
            'surface': 'parcel',
            'with_photo': false,
          },
        ),
      ).called(1);
    });

    test('double_appui_un_seul_appel', () async {
      final gate = Completer<DeclarationResult>();
      when(
        () => repository.declare(any(), any()),
      ).thenAnswer((_) => gate.future);
      final first = cubit.declareHandedOver('b1', surface: 'chat');
      await cubit.declareHandedOver('b1', surface: 'chat');
      gate.complete(kDeclarationOk);
      await first;
      verify(() => repository.declare(any(), any())).called(1);
    });

    test('echec_mesure_le_code', () async {
      when(
        () => repository.declare(any(), any()),
      ).thenThrow(const ValidationException('x', code: 'absence-report-open'));
      await cubit.declareHandedOver('b1', surface: 'chat');
      expect(cubit.state.status, ParcelDeclarationStatus.failure);
      expect(cubit.state.error?.code, 'absence-report-open');
      verifyNever(() => pending.add(any()));
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.parcelDeclarationFailed,
          properties: {
            'action': 'handed_over',
            'surface': 'chat',
            'error_code': 'absence-report-open',
          },
        ),
      ).called(1);
    });
  });
}
