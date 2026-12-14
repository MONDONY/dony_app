import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../helpers/mock_analytics_backend.dart';

class _MockBidRepo extends Mock implements BidRepository {}

void _setUpFallbacks() {
  registerFallbackValue(BidPaymentMethod.stripe);
}

BidModel _buildBid({
  String id = 'bid1',
  String announcementId = 'ann1',
  double? weightKg = 5.0,
  double? pricePerKg = 12.0,
}) => BidModel(
  id: id,
  announcementId: announcementId,
  senderId: 'sender1',
  weightKg: weightKg,
  pricePerKg: pricePerKg,
  status: 'PENDING',
  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
  updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
);

void main() {
  late _MockBidRepo repo;
  late MockAnalyticsBackend backend;

  setUpAll(() {
    _setUpFallbacks();
  });

  setUp(() {
    repo = _MockBidRepo();
    backend = MockAnalyticsBackend();
  });

  BidBloc makeBloc({bool enabled = true}) {
    final a = enabled
        ? makeEnabledAnalytics(backend)
        : makeDisabledAnalytics(backend);
    a.onConfigured();
    return BidBloc(repo, a);
  }

  test(
    'bid_submitted fires with correct properties on BidCreateRequested',
    () async {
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
          countryCode: any(named: 'countryCode'),
          gridItems: any(named: 'gridItems'),
        ),
      ).thenAnswer((_) async => _buildBid());

      final bloc = makeBloc();
      bloc.add(
        BidCreateRequested(
          parcelValue: 120,
          customsRiskAcknowledged: false,
          announcementId: 'ann1',
          weightKg: 5.0,
          description: 'test',
          contentCategory: 'OTHER',
          recipientName: 'Test',
          recipientPhone: '+221700000000',
        ),
      );
      await bloc.stream.firstWhere((s) => s is BidCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.bidSubmitted, {
          'announcement_id': 'ann1',
          'weight_kg': 5.0,
          'price_per_kg': 12.0,
          'payment_method': 'stripe',
        }),
      ).called(1);
    },
  );

  test('bid_submit_failed : moyen et code métier', () async {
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
        countryCode: any(named: 'countryCode'),
        gridItems: any(named: 'gridItems'),
      ),
    ).thenThrow(
      const ValidationException('Prix trop bas', code: 'bid-below-min-price'),
    );

    final bloc = makeBloc();
    bloc.add(
      BidCreateRequested(
        parcelValue: 120,
        customsRiskAcknowledged: false,
        announcementId: 'ann1',
        weightKg: 5.0,
        description: 'test',
        contentCategory: 'OTHER',
        recipientName: 'Test',
        recipientPhone: '+221700000000',
        paymentMethod: BidPaymentMethod.cash,
      ),
    );
    await bloc.stream.firstWhere((s) => s is BidError);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => backend.capture(AnalyticsEvents.bidSubmitFailed, {
        'payment_method': 'cash',
        'error_code': 'bid-below-min-price',
      }),
    ).called(1);
    verifyNever(() => backend.capture(AnalyticsEvents.bidSubmitted, any()));
  });

  group('offre carte (checkout)', () {
    When<Future<BidCheckoutResponseModel>> stubCheckout() => when(
      () => repo.checkoutBid(
        parcelValue: any(named: 'parcelValue'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        announcementId: any(named: 'announcementId'),
        weightKg: any(named: 'weightKg'),
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: any(named: 'recipientName'),
        recipientPhone: any(named: 'recipientPhone'),
        photoKeys: any(named: 'photoKeys'),
        gridItems: any(named: 'gridItems'),
      ),
    );

    BidCheckoutRequested request() => BidCheckoutRequested(
      parcelValue: 120,
      customsRiskAcknowledged: false,
      announcementId: 'ann1',
      weightKg: 3.0,
      description: 'test',
      contentCategory: 'OTHER',
      recipientName: 'Test',
      recipientPhone: '+221700000000',
    );

    test('bid_checkout_started : offre carte en attente de paiement', () async {
      stubCheckout().thenAnswer(
        (_) async => BidCheckoutResponseModel(
          bidId: 'bid9',
          clientSecret: 'pi_9_secret_x',
          publishableKey: 'pk_test',
          expiresAt: DateTime(2026, 10, 18),
          currency: 'XOF',
          paymentMethodTypes: const ['card'],
        ),
      );

      final bloc = makeBloc();
      bloc.add(request());
      await bloc.stream.firstWhere((s) => s is BidCheckoutReady);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.bidCheckoutStarted, {
          'announcement_id': 'ann1',
          'bid_id': 'bid9',
          'weight_kg': 3.0,
          'currency': 'XOF',
          'payment_method': 'card',
        }),
      ).called(1);
    });

    test('checkout refusé : bid_submit_failed en card', () async {
      stubCheckout().thenThrow(Exception('réseau'));

      final bloc = makeBloc();
      bloc.add(request());
      await bloc.stream.firstWhere((s) => s is BidError);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.bidSubmitFailed, {
          'payment_method': 'card',
          'error_code': 'unknown',
        }),
      ).called(1);
    });
  });

  test(
    'bid_cancelled_before_payment fires with rail and fallback=false',
    () async {
      when(
        () => repo.cancelBeforePayment('bid1'),
      ).thenAnswer((_) async => false);

      final bloc = makeBloc();
      bloc.add(
        BidCancelBeforePaymentRequested('bid1', paymentMethod: 'mobile_money'),
      );
      await bloc.stream.firstWhere((s) => s is BidCancelledBeforePayment);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.bidCancelledBeforePayment, {
          'payment_method': 'mobile_money',
          'already_cancelled': false,
          'fallback': false,
        }),
      ).called(1);
    },
  );

  test('bid_cancelled_before_payment marks the legacy fallback', () async {
    when(() => repo.cancelBeforePayment('bid1')).thenThrow(
      const NotFoundException(message: 'No endpoint matches this path'),
    );
    when(() => repo.hideBid('bid1')).thenAnswer((_) async {});

    final bloc = makeBloc();
    bloc.add(BidCancelBeforePaymentRequested('bid1', paymentMethod: 'stripe'));
    await bloc.stream.firstWhere((s) => s is BidDeleted);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => backend.capture(AnalyticsEvents.bidCancelledBeforePayment, {
        'payment_method': 'stripe',
        'fallback': true,
      }),
    ).called(1);
  });

  test('bid_accepted fires on BidAcceptRequested', () async {
    when(() => repo.acceptBid('bid1')).thenAnswer((_) async => _buildBid());

    final bloc = makeBloc();
    bloc.add(BidAcceptRequested('bid1'));
    await bloc.stream.firstWhere((s) => s is BidAccepted);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => backend.capture(AnalyticsEvents.bidAccepted, {'bid_id': 'bid1'}),
    ).called(1);
  });

  test('bid_rejected fires on BidRejectRequested', () async {
    when(
      () => repo.rejectBid('bid1', reason: any(named: 'reason')),
    ).thenAnswer((_) async => _buildBid());

    final bloc = makeBloc();
    bloc.add(BidRejectRequested('bid1'));
    await bloc.stream.firstWhere((s) => s is BidRejected);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => backend.capture(AnalyticsEvents.bidRejected, {'bid_id': 'bid1'}),
    ).called(1);
  });

  test('bid_rejected carries the closed reason code', () async {
    when(
      () => repo.rejectBid('bid1', reason: 'TRIP_CHANGED'),
    ).thenAnswer((_) async => _buildBid());

    final bloc = makeBloc();
    bloc.add(BidRejectRequested('bid1', reason: 'TRIP_CHANGED'));
    await bloc.stream.firstWhere((s) => s is BidRejected);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => backend.capture(AnalyticsEvents.bidRejected, {
        'bid_id': 'bid1',
        'reason': 'TRIP_CHANGED',
      }),
    ).called(1);
  });

  test('bid_cancelled fires with actor on BidCancelRequested', () async {
    when(
      () => repo.cancelBid('bid1', reason: any(named: 'reason')),
    ).thenAnswer((_) async => _buildBid());

    final bloc = makeBloc();
    bloc.add(BidCancelRequested('bid1', actor: 'sender'));
    await bloc.stream.firstWhere((s) => s is BidCancelled);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => backend.capture(AnalyticsEvents.bidCancelled, {
        'actor': 'sender',
        'status': 'PENDING',
      }),
    ).called(1);
  });

  test('bid_cancelled absent when the cancellation fails', () async {
    when(
      () => repo.cancelBid('bid1', reason: any(named: 'reason')),
    ).thenThrow(Exception('boom'));

    final bloc = makeBloc();
    bloc.add(BidCancelRequested('bid1', actor: 'traveler'));
    await bloc.stream.firstWhere((s) => s is BidError);
    await Future<void>.delayed(Duration.zero);

    verifyNever(() => backend.capture(AnalyticsEvents.bidCancelled, any()));
  });

  test('no events when disabled', () async {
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
        countryCode: any(named: 'countryCode'),
        gridItems: any(named: 'gridItems'),
      ),
    ).thenAnswer((_) async => _buildBid());
    final bloc = makeBloc(enabled: false);
    bloc.add(
      BidCreateRequested(
        parcelValue: 120,
        customsRiskAcknowledged: false,
        announcementId: 'ann1',
        weightKg: 5.0,
        description: 'test',
        contentCategory: 'OTHER',
        recipientName: 'Test',
        recipientPhone: '+221700000000',
      ),
    );
    await bloc.stream.firstWhere((s) => s is BidCreated);
    await Future<void>.delayed(Duration.zero);
    verifyNever(() => backend.capture(any(), any()));
  });
  group('achat en ligne', () {
    final shopping = ShoppingDetails(
      merchantCode: 'zara',
      merchantName: 'Zara',
      expectedDeliveryDate: DateTime(2026, 12, 20),
      cartCaptureKey: 'bids/sender1/panier.jpg',
    );
    final freeShop = ShoppingDetails(
      merchantName: 'Chez Awa Diop',
      expectedDeliveryDate: DateTime(2026, 12, 20),
      cartUrl: 'https://boutique.example/panier/secret-1234',
    );

    When<Future<BidModel>> stubCreate() => when(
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
        countryCode: any(named: 'countryCode'),
        gridItems: any(named: 'gridItems'),
        shopping: any(named: 'shopping'),
      ),
    );

    BidCreateRequested create(ShoppingDetails? details) => BidCreateRequested(
      parcelValue: 120,
      customsRiskAcknowledged: false,
      announcementId: 'ann1',
      weightKg: 5.0,
      description: 'test',
      contentCategory: 'OTHER',
      recipientName: 'Test',
      recipientPhone: '+221700000000',
      shopping: details,
    );

    test(
      'création : shopping_parcel_created et bid_submitted marqué',
      () async {
        stubCreate().thenAnswer((_) async => _buildBid());

        final bloc = makeBloc();
        bloc.add(create(shopping));
        await bloc.stream.firstWhere((s) => s is BidCreated);
        await Future<void>.delayed(Duration.zero);

        verify(
          () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
            'merchant': 'zara',
            'weight': 5.0,
            'items': 0,
            'proof': 'capture',
          }),
        ).called(1);
        verify(
          () => backend.capture(AnalyticsEvents.bidSubmitted, {
            'announcement_id': 'ann1',
            'weight_kg': 5.0,
            'price_per_kg': 12.0,
            'payment_method': 'stripe',
            'parcel_kind': 'shopping',
          }),
        ).called(1);
      },
    );

    test('boutique de la vitrine servie par le back : même code que '
        'shopping_merchant_opened', () async {
      stubCreate().thenAnswer((_) async => _buildBid());

      final bloc = makeBloc();
      bloc.add(
        create(
          ShoppingDetails(
            merchantCode: 'decathlon',
            merchantName: 'Decathlon',
            expectedDeliveryDate: DateTime(2026, 12, 20),
            cartCaptureKey: 'bids/sender1/panier.jpg',
          ),
        ),
      );
      await bloc.stream.firstWhere((s) => s is BidCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
          'merchant': 'decathlon',
          'weight': 5.0,
          'items': 0,
          'proof': 'capture',
        }),
      ).called(1);
    });

    test('code qui n a pas la forme d un code : jamais mesuré', () async {
      stubCreate().thenAnswer((_) async => _buildBid());

      final bloc = makeBloc();
      bloc.add(
        create(
          ShoppingDetails(
            merchantCode: 'https://boutique.example',
            merchantName: 'Boutique',
            expectedDeliveryDate: DateTime(2026, 12, 20),
            cartCaptureKey: 'bids/sender1/panier.jpg',
          ),
        ),
      );
      await bloc.stream.firstWhere((s) => s is BidCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
          'weight': 5.0,
          'items': 0,
          'proof': 'capture',
        }),
      ).called(1);
    });

    test('boutique libre : ni nom, ni lien dans aucune mesure', () async {
      stubCreate().thenAnswer((_) async => _buildBid());

      final bloc = makeBloc();
      bloc.add(create(freeShop));
      await bloc.stream.firstWhere((s) => s is BidCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
          'weight': 5.0,
          'items': 0,
        }),
      ).called(1);
      final all = verify(
        () => backend.capture(any(), captureAny()),
      ).captured.map((p) => '$p').join('|');
      expect(all, isNot(contains('Awa')));
      expect(all, isNot(contains('secret')));
      expect(all, isNot(contains('boutique.example')));
    });

    test('shopping_parcel_created carries items and proof', () async {
      stubCreate().thenAnswer((_) async => _buildBid());
      ShoppingDetails withItems({String? capture}) => ShoppingDetails(
        merchantCode: 'zara',
        merchantName: 'Zara',
        expectedDeliveryDate: DateTime(2026, 12, 20),
        cartCaptureKey: capture,
        items: const [
          ShoppingItemDetails(
            name: 'Robe midi satinée',
            productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
            imageKey: 'bids/sender1/robe.jpg',
          ),
          ShoppingItemDetails(
            name: 'Sac cabas',
            productUrl: 'https://www.zara.com/fr/fr/sac-p2.html',
          ),
        ],
      );

      final bloc = makeBloc();
      bloc.add(create(withItems()));
      await bloc.stream.firstWhere((s) => s is BidCreated);
      bloc.add(create(withItems(capture: 'bids/sender1/panier.jpg')));
      await bloc.stream.firstWhere((s) => s is BidCreated);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
          'merchant': 'zara',
          'weight': 5.0,
          'items': 2,
          'proof': 'items',
        }),
      ).called(1);
      verify(
        () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
          'merchant': 'zara',
          'weight': 5.0,
          'items': 2,
          'proof': 'both',
        }),
      ).called(1);
      // Ni nom d'article, ni lien, ni clé d'image dans une mesure.
      final all = verify(
        () => backend.capture(any(), captureAny()),
      ).captured.map((p) => '$p').join('|');
      expect(all, isNot(contains('Robe')));
      expect(all, isNot(contains('zara.com')));
      expect(all, isNot(contains('bids/')));
    });

    test(
      'colis ordinaire : aucun événement shopping, propriétés inchangées',
      () async {
        stubCreate().thenAnswer((_) async => _buildBid());

        final bloc = makeBloc();
        bloc.add(create(null));
        await bloc.stream.firstWhere((s) => s is BidCreated);
        await Future<void>.delayed(Duration.zero);

        verifyNever(
          () => backend.capture(AnalyticsEvents.shoppingParcelCreated, any()),
        );
        verify(
          () => backend.capture(AnalyticsEvents.bidSubmitted, {
            'announcement_id': 'ann1',
            'weight_kg': 5.0,
            'price_per_kg': 12.0,
            'payment_method': 'stripe',
          }),
        ).called(1);
      },
    );

    test(
      'refus : bid_submit_failed marqué, pas de shopping_parcel_created',
      () async {
        stubCreate().thenThrow(
          const ValidationException(
            'trop tard',
            code: 'shopping-delivery-too-late',
          ),
        );

        final bloc = makeBloc();
        bloc.add(create(shopping));
        await bloc.stream.firstWhere((s) => s is BidError);
        await Future<void>.delayed(Duration.zero);

        verify(
          () => backend.capture(AnalyticsEvents.bidSubmitFailed, {
            'payment_method': 'stripe',
            'error_code': 'shopping-delivery-too-late',
            'parcel_kind': 'shopping',
          }),
        ).called(1);
        verifyNever(
          () => backend.capture(AnalyticsEvents.shoppingParcelCreated, any()),
        );
      },
    );

    test(
      'offre carte : shopping_parcel_created et bid_checkout_started marqué',
      () async {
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
            photoKeys: any(named: 'photoKeys'),
            gridItems: any(named: 'gridItems'),
            shopping: any(named: 'shopping'),
          ),
        ).thenAnswer(
          (_) async => BidCheckoutResponseModel(
            bidId: 'bid9',
            clientSecret: 'pi_9_secret_x',
            publishableKey: 'pk_test',
            expiresAt: DateTime(2026, 10, 18),
            paymentMethodTypes: const ['card'],
          ),
        );

        final bloc = makeBloc();
        bloc.add(
          BidCheckoutRequested(
            parcelValue: 120,
            customsRiskAcknowledged: false,
            announcementId: 'ann1',
            weightKg: 3.0,
            description: 'test',
            contentCategory: 'OTHER',
            recipientName: 'Test',
            recipientPhone: '+221700000000',
            shopping: shopping,
          ),
        );
        await bloc.stream.firstWhere((s) => s is BidCheckoutReady);
        await Future<void>.delayed(Duration.zero);

        verify(
          () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
            'merchant': 'zara',
            'weight': 3.0,
            'items': 0,
            'proof': 'capture',
          }),
        ).called(1);
        verify(
          () => backend.capture(AnalyticsEvents.bidCheckoutStarted, {
            'announcement_id': 'ann1',
            'bid_id': 'bid9',
            'weight_kg': 3.0,
            'currency': 'EUR',
            'payment_method': 'card',
            'parcel_kind': 'shopping',
          }),
        ).called(1);
      },
    );

    test('offre carte avec les articles de la sélection : '
        'shopping_parcel_created carries items and proof', () async {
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
          photoKeys: any(named: 'photoKeys'),
          gridItems: any(named: 'gridItems'),
          shopping: any(named: 'shopping'),
        ),
      ).thenAnswer(
        (_) async => BidCheckoutResponseModel(
          bidId: 'bid10',
          clientSecret: 'pi_10_secret_x',
          publishableKey: 'pk_test',
          expiresAt: DateTime(2026, 10, 18),
          paymentMethodTypes: const ['card'],
        ),
      );

      final bloc = makeBloc();
      bloc.add(
        BidCheckoutRequested(
          parcelValue: 120,
          customsRiskAcknowledged: false,
          announcementId: 'ann1',
          weightKg: 3.0,
          description: 'test',
          contentCategory: 'OTHER',
          recipientName: 'Test',
          recipientPhone: '+221700000000',
          shopping: ShoppingDetails(
            merchantCode: 'zara',
            merchantName: 'Zara',
            expectedDeliveryDate: DateTime(2026, 12, 20),
            items: const [
              ShoppingItemDetails(
                name: 'Robe midi satinée',
                productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
              ),
              ShoppingItemDetails(
                name: 'Sac cabas',
                productUrl: 'https://www.zara.com/fr/fr/sac-p2.html',
              ),
              ShoppingItemDetails(
                name: 'Pull',
                productUrl: 'https://www.zara.com/fr/fr/pull-p3.html',
              ),
            ],
          ),
        ),
      );
      await bloc.stream.firstWhere((s) => s is BidCheckoutReady);
      await Future<void>.delayed(Duration.zero);

      verify(
        () => backend.capture(AnalyticsEvents.shoppingParcelCreated, {
          'merchant': 'zara',
          'weight': 3.0,
          'items': 3,
          'proof': 'items',
        }),
      ).called(1);
    });
  });
}
