import 'package:bloc_test/bloc_test.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockNegotiationRepository extends Mock
    implements BidNegotiationRepository {}

class _MockConfig extends Mock implements IConfigRepository {}

// Les BLoCs transmettent le bloc `shopping` d'un achat en ligne au repository,
// sur les trois chemins de création, sans rien changer d'autre.

final _details = ShoppingDetails(
  merchantCode: 'zara',
  merchantName: 'Zara',
  expectedDeliveryDate: DateTime(2026, 12, 15),
  cartCaptureKey: 'bids/sender-1/panier.jpg',
);

void main() {
  setUpAll(() {
    registerFallbackValue(BidPaymentMethod.stripe);
  });

  late _MockBidRepository repo;

  setUp(() => repo = _MockBidRepository());

  BidBloc buildBidBloc() =>
      BidBloc(repo, makeDisabledAnalytics(MockAnalyticsBackend()));

  blocTest<BidBloc, BidState>(
    'BidCheckoutRequested : shopping transmis à checkoutBid',
    build: () {
      when(
        () => repo.checkoutBid(
          parcelValue: any(named: 'parcelValue'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          announcementId: any(named: 'announcementId'),
          weightKg: any(named: 'weightKg'),
          description: any(named: 'description'),
          contentCategory: any(named: 'contentCategory'),
          recipientName: any(named: 'recipientName'),
          recipientPhone: any(named: 'recipientPhone'),
          shopping: any(named: 'shopping'),
        ),
      ).thenAnswer(
        (_) async => BidCheckoutResponseModel(
          bidId: 'bid-1',
          clientSecret: 'pi_secret',
          publishableKey: 'pk',
          expiresAt: DateTime(2030),
        ),
      );
      return buildBidBloc();
    },
    act: (bloc) => bloc.add(
      BidCheckoutRequested(
        announcementId: 'ann-1',
        weightKg: 2,
        description: 'Vêtements',
        contentCategory: 'Vêtements',
        recipientName: 'Awa',
        recipientPhone: '+225070000000',
        parcelValue: 79.9,
        customsRiskAcknowledged: true,
        shopping: _details,
      ),
    ),
    expect: () => [isA<BidLoading>(), isA<BidCheckoutReady>()],
    verify: (_) {
      final captured = verify(
        () => repo.checkoutBid(
          parcelValue: any(named: 'parcelValue'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          announcementId: any(named: 'announcementId'),
          weightKg: any(named: 'weightKg'),
          description: any(named: 'description'),
          contentCategory: any(named: 'contentCategory'),
          recipientName: any(named: 'recipientName'),
          recipientPhone: any(named: 'recipientPhone'),
          shopping: captureAny(named: 'shopping'),
        ),
      ).captured;
      expect(captured.single, _details);
    },
  );

  blocTest<BidBloc, BidState>(
    'BidCreateRequested : shopping et moyen choisi transmis à createBid',
    build: () {
      when(
        () => repo.createBid(
          parcelValue: any(named: 'parcelValue'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          announcementId: any(named: 'announcementId'),
          weightKg: any(named: 'weightKg'),
          description: any(named: 'description'),
          contentCategory: any(named: 'contentCategory'),
          recipientName: any(named: 'recipientName'),
          recipientPhone: any(named: 'recipientPhone'),
          paymentMethod: any(named: 'paymentMethod'),
          shopping: any(named: 'shopping'),
        ),
      ).thenAnswer(
        (_) async => BidModel(
          id: 'bid-1',
          announcementId: 'ann-1',
          senderId: 'sender-1',
          weightKg: 2,
          description: 'Vêtements',
          status: 'PENDING',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );
      return buildBidBloc();
    },
    act: (bloc) => bloc.add(
      BidCreateRequested(
        announcementId: 'ann-1',
        weightKg: 2,
        description: 'Vêtements',
        contentCategory: 'Vêtements',
        recipientName: 'Awa',
        recipientPhone: '+225070000000',
        paymentMethod: BidPaymentMethod.mobileMoney,
        parcelValue: 50000,
        customsRiskAcknowledged: true,
        shopping: _details,
      ),
    ),
    expect: () => [isA<BidLoading>(), isA<BidCreated>()],
    verify: (_) {
      final captured = verify(
        () => repo.createBid(
          parcelValue: any(named: 'parcelValue'),
          customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
          announcementId: any(named: 'announcementId'),
          weightKg: any(named: 'weightKg'),
          description: any(named: 'description'),
          contentCategory: any(named: 'contentCategory'),
          recipientName: any(named: 'recipientName'),
          recipientPhone: any(named: 'recipientPhone'),
          paymentMethod: captureAny(named: 'paymentMethod'),
          shopping: captureAny(named: 'shopping'),
        ),
      ).captured;
      expect(captured, [BidPaymentMethod.mobileMoney, _details]);
    },
  );

  group('négociation', () {
    late _MockNegotiationRepository negotiationRepo;

    setUp(() => negotiationRepo = _MockNegotiationRepository());

    blocTest<BidNegotiationBloc, BidNegotiationState>(
      'BidNegotiationProposeRequested : shopping transmis à propose',
      build: () {
        when(
          () => negotiationRepo.propose(
            parcelValue: any(named: 'parcelValue'),
            customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
            announcementId: any(named: 'announcementId'),
            weightKg: any(named: 'weightKg'),
            description: any(named: 'description'),
            contentCategory: any(named: 'contentCategory'),
            recipientName: any(named: 'recipientName'),
            recipientPhone: any(named: 'recipientPhone'),
            proposedTotalEur: any(named: 'proposedTotalEur'),
            paymentMethod: any(named: 'paymentMethod'),
            shopping: any(named: 'shopping'),
          ),
        ).thenAnswer(
          (_) async => const BidNegotiation(
            bidId: 'bid-1',
            announcementId: 'ann-1',
            status: 'NEGOTIATING',
            round: 1,
            maxRounds: 6,
            canCounter: true,
            proposedGrossEur: 32.1,
          ),
        );
        final analytics = makeDisabledAnalytics(MockAnalyticsBackend())
          ..onConfigured();
        return BidNegotiationBloc(negotiationRepo, analytics, _MockConfig());
      },
      act: (bloc) => bloc.add(
        BidNegotiationProposeRequested(
          announcementId: 'ann-1',
          weightKg: 2,
          description: 'Vêtements',
          contentCategory: 'Vêtements',
          recipientName: 'Awa',
          recipientPhone: '+225070000000',
          proposedTotalEur: 32.1,
          parcelValue: 79.9,
          customsRiskAcknowledged: true,
          shopping: _details,
        ),
      ),
      wait: const Duration(milliseconds: 1),
      expect: () => [isA<BidNegotiationLoading>(), isA<BidNegotiationLoaded>()],
      verify: (_) {
        final captured = verify(
          () => negotiationRepo.propose(
            parcelValue: any(named: 'parcelValue'),
            customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
            announcementId: any(named: 'announcementId'),
            weightKg: any(named: 'weightKg'),
            description: any(named: 'description'),
            contentCategory: any(named: 'contentCategory'),
            recipientName: any(named: 'recipientName'),
            recipientPhone: any(named: 'recipientPhone'),
            proposedTotalEur: any(named: 'proposedTotalEur'),
            paymentMethod: any(named: 'paymentMethod'),
            shopping: captureAny(named: 'shopping'),
          ),
        ).captured;
        expect(captured.single, _details);
      },
    );

    test('l\'événement de proposition compare aussi le bloc shopping', () {
      BidNegotiationProposeRequested event(ShoppingDetails? s) =>
          BidNegotiationProposeRequested(
            announcementId: 'ann-1',
            weightKg: 2,
            description: 'd',
            contentCategory: 'c',
            proposedTotalEur: 32.1,
            parcelValue: 79.9,
            customsRiskAcknowledged: true,
            shopping: s,
          );
      expect(event(_details), event(_details));
      expect(event(_details) == event(null), isFalse);
    });
  });

  blocTest<BidBloc, BidState>(
    'BidDetailReplaced : la fiche rendue par une commande remplace la '
    'fiche affichée, sans relecture',
    build: buildBidBloc,
    act: (bloc) => bloc.add(BidDetailReplaced(shoppingTestBid())),
    expect: () => [
      isA<BidDetailLoaded>().having((s) => s.bid.id, 'bid', 'bid-shop-1'),
    ],
    verify: (_) => verifyNever(() => repo.getBidById(any())),
  );
}
