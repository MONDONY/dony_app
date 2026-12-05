import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_cubit.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/bid_declaration.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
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

  group('livraison', () {
    final departed = DateTime.now().subtract(const Duration(days: 2));
    final later = DateTime.now().add(const Duration(days: 2));

    test('recu_apres_le_depart', () {
      for (final status in ['HANDED_OVER', 'IN_TRANSIT', 'ARRIVED']) {
        final bid = fakeBid(status: status, departureAt: departed);
        expect(
          parcelDeclarationOfferFor(bid, isSender: true, available: true),
          ParcelDeclarationOffer.received,
          reason: status,
        );
        expect(
          parcelDeclarationOfferFor(bid, isSender: false, available: true),
          ParcelDeclarationOffer.delivered,
          reason: status,
        );
      }
    });

    test('rien_avant_le_depart', () {
      final bid = fakeBid(status: 'HANDED_OVER', departureAt: later);
      expect(
        parcelDeclarationOfferFor(bid, isSender: true, available: true),
        isNull,
      );
      expect(
        parcelDeclarationOfferFor(bid, isSender: false, available: true),
        isNull,
      );
    });

    test('livre_masque_si_signalement_d_absence_livraison', () {
      final bid = fakeBid(
        status: 'ARRIVED',
        departureAt: departed,
        deliveryNoShowStatus: 'REPORTED',
      );
      expect(
        parcelDeclarationOfferFor(bid, isSender: false, available: true),
        isNull,
      );
      expect(
        parcelDeclarationOfferFor(
          fakeBid(status: 'COMPLETED', departureAt: departed),
          isSender: false,
          available: true,
        ),
        isNull,
      );
    });

    test('declarer_livre_avec_photo', () async {
      final media = MockDonyMediaService();
      cubit = ParcelDeclarationCubit(repository, media, pending, analytics);
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/l.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenAnswer((_) async => 'k');
      await cubit.takeDeliveryPhoto();
      expect(cubit.state.photoPath, '/tmp/l.jpg');
      await cubit.declareDelivered('b1');
      verifyInOrder([
        () => repository.uploadPhoto('b1', '/tmp/l.jpg'),
        () => repository.declare('b1', DeclareAction.delivered, photoKey: 'k'),
      ]);
      expect(cubit.state.status, ParcelDeclarationStatus.success);
      expect(cubit.state.photoPath, isNull);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.parcelDeclarationSubmitted,
          properties: {
            'action': 'delivered',
            'surface': 'parcel',
            'with_photo': true,
          },
        ),
      ).called(1);
    });

    test('photo de livraison en échec : rien n est déclaré', () async {
      final media = MockDonyMediaService();
      cubit = ParcelDeclarationCubit(repository, media, pending, analytics);
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => XFile('/tmp/l.jpg'));
      when(
        () => repository.uploadPhoto(any(), any()),
      ).thenThrow(const OfflineException());
      await cubit.takeDeliveryPhoto();
      await cubit.declareDelivered('b1');
      verifyNever(
        () =>
            repository.declare(any(), any(), photoKey: any(named: 'photoKey')),
      );
      expect(cubit.state.status, ParcelDeclarationStatus.failure);
      expect(cubit.state.error?.code, 'delivery-photo-failed');
      // « Envoyer sans photo ».
      cubit.removeDeliveryPhoto();
      await cubit.declareDelivered('b1');
      verify(() => repository.declare('b1', DeclareAction.delivered)).called(1);
    });

    test('appareil photo annulé ou refusé : rien ne change', () async {
      final media = MockDonyMediaService();
      cubit = ParcelDeclarationCubit(repository, media, pending, analytics);
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenAnswer((_) async => null);
      await cubit.takeDeliveryPhoto();
      expect(cubit.state.photoPath, isNull);
      when(
        () => media.pick(source: any(named: 'source')),
      ).thenThrow(Exception('refus'));
      await cubit.takeDeliveryPhoto();
      expect(cubit.state.photoPath, isNull);
    });

    // yadony-back #811 : livraison dont un litige a déjà été tranché.
    group('litige de livraison tranché', () {
      const superseded = BidDeclaration(
        id: 'x1',
        stage: 'DELIVERY',
        status: 'SUPERSEDED',
        declaredBy: 'TRAVELER',
      );

      test('refus 409 retenu : bandeau au lieu de « J ai livré »', () {
        final bid = fakeBid(status: 'ARRIVED', departureAt: departed);
        expect(
          parcelDeclarationOfferFor(
            bid,
            isSender: false,
            available: true,
            deliveryDecided: true,
          ),
          ParcelDeclarationOffer.deliveryDecided,
        );
        // « Reçu » de l'expéditeur reste possible.
        expect(
          parcelDeclarationOfferFor(
            bid,
            isSender: true,
            available: true,
            deliveryDecided: true,
          ),
          ParcelDeclarationOffer.received,
        );
      });

      test('fiche du colis : déclaration close alors que le colis est en '
          'route', () {
        for (final status in ['HANDED_OVER', 'IN_TRANSIT', 'ARRIVED']) {
          final bid = fakeBid(
            status: status,
            departureAt: departed,
            declarations: const [superseded],
          );
          expect(deliveryDisputeDecidedOn(bid), isTrue, reason: status);
          expect(
            parcelDeclarationOfferFor(bid, isSender: false, available: true),
            ParcelDeclarationOffer.deliveryDecided,
            reason: status,
          );
          expect(
            parcelDeclarationOfferFor(bid, isSender: true, available: true),
            ParcelDeclarationOffer.received,
            reason: status,
          );
        }
      });

      test('sans déclaration close, ou close autrement : « J ai livré »', () {
        for (final declarations in [
          const <BidDeclaration>[],
          const [
            BidDeclaration(
              id: 'x1',
              stage: 'DELIVERY',
              status: 'WITHDRAWN',
              declaredBy: 'TRAVELER',
            ),
          ],
          const [
            BidDeclaration(
              id: 'x1',
              stage: 'HANDOVER',
              status: 'SUPERSEDED',
              declaredBy: 'SENDER',
            ),
          ],
        ]) {
          final bid = fakeBid(
            status: 'IN_TRANSIT',
            departureAt: departed,
            declarations: declarations,
          );
          expect(deliveryDisputeDecidedOn(bid), isFalse);
          expect(
            parcelDeclarationOfferFor(bid, isSender: false, available: true),
            ParcelDeclarationOffer.delivered,
          );
        }
      });

      test('question en cours : elle prime sur une ancienne déclaration', () {
        final bid = fakeBid(
          status: 'ARRIVED',
          departureAt: departed,
          declarations: const [
            BidDeclaration(
              id: 'x2',
              stage: 'DELIVERY',
              status: 'ASKED',
              declaredBy: 'TRAVELER',
            ),
            superseded,
          ],
        );
        expect(deliveryDisputeDecidedOn(bid), isFalse);
      });

      test('colis livré ou service éteint : rien', () {
        expect(
          deliveryDisputeDecidedOn(
            fakeBid(
              status: 'DELIVERED',
              departureAt: departed,
              declarations: const [superseded],
            ),
          ),
          isFalse,
        );
        expect(
          parcelDeclarationOfferFor(
            fakeBid(status: 'ARRIVED', departureAt: departed),
            isSender: false,
            available: false,
            deliveryDecided: true,
          ),
          isNull,
        );
      });

      test(
        'refus 409 de « J ai livré » : colis retenu, échec mesuré',
        () async {
          when(() => repository.declare(any(), any())).thenThrow(
            const ConflictException('x', code: 'delivery-dispute-decided'),
          );
          await cubit.declareDelivered('b1');
          expect(cubit.state.status, ParcelDeclarationStatus.failure);
          expect(cubit.state.error?.code, 'delivery-dispute-decided');
          final event =
              verify(() => pending.add(captureAny())).captured.single
                  as PendingDeliveryDecidedNoted;
          expect(event.bidId, 'b1');
          verify(
            () => analytics.logEvent(
              AnalyticsEvents.parcelDeclarationFailed,
              properties: {
                'action': 'delivered',
                'surface': 'parcel',
                'error_code': 'delivery-dispute-decided',
              },
            ),
          ).called(1);
        },
      );

      test('autre refus de « J ai livré » : rien de retenu', () async {
        when(() => repository.declare(any(), any())).thenThrow(
          const ConflictException('x', code: 'delivery-dispute-open'),
        );
        await cubit.declareDelivered('b1');
        expect(cubit.state.status, ParcelDeclarationStatus.failure);
        verifyNever(() => pending.add(any()));
      });
    });

    test('declarer_recu_envoie_received', () async {
      await cubit.declareReceived('b1');
      verify(() => repository.declare('b1', DeclareAction.received)).called(1);
      expect(cubit.state.lastAction, DeclareAction.received);
    });

    test('trip_not_departed_mesure_l_echec', () async {
      when(
        () => repository.declare(any(), any()),
      ).thenThrow(const ValidationException('x', code: 'trip-not-departed'));
      await cubit.declareDelivered('b1');
      expect(cubit.state.error?.code, 'trip-not-departed');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.parcelDeclarationFailed,
          properties: {
            'action': 'delivered',
            'surface': 'parcel',
            'error_code': 'trip-not-departed',
          },
        ),
      ).called(1);
    });
  });

  group('réponses depuis la fiche', () {
    test('correction envoyée et mesurée', () async {
      when(
        () => repository.respond(any(), any()),
      ).thenAnswer((_) async => kDeclarationOk);
      await cubit.respond(
        'x1',
        RespondAction.correctToReceived,
        surface: 'parcel',
      );
      expect(cubit.state.status, ParcelDeclarationStatus.success);
      expect(cubit.state.lastResponse, RespondAction.correctToReceived);
      verify(() => pending.add(any())).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.parcelDeclarationSubmitted,
          properties: {
            'action': 'correct_to_received',
            'surface': 'parcel',
            'with_photo': false,
          },
        ),
      ).called(1);
    });

    test('retrait refusé : échec mesuré', () async {
      when(
        () => repository.respond(any(), any()),
      ).thenThrow(const ConflictException('x', code: 'declaration-not-open'));
      await cubit.respond('x1', RespondAction.withdraw, surface: 'parcel');
      expect(cubit.state.status, ParcelDeclarationStatus.failure);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.parcelDeclarationFailed,
          properties: {
            'action': 'withdraw',
            'surface': 'parcel',
            'error_code': 'declaration-not-open',
          },
        ),
      ).called(1);
    });
  });
}
