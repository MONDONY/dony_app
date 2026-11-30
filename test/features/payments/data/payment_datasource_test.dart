import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/network/connect_account_creator.dart';
import 'package:dony/features/payments/data/datasources/payment_remote_datasource.dart';
import 'package:dony/features/payments/data/models/connect_account_model.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/models/payment_status.dart';
import 'package:dony/features/payments/data/payment_gateway.dart'
    show kStripeEphemeralKeyApiVersion;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockDio extends Mock implements Dio {}

class MockConnectAccountCreator extends Mock implements ConnectAccountCreator {}

Response<dynamic> _ok(dynamic data, String path) => Response(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: path),
);

final _connectJson = {
  'stripeAccountId': 'acct_123',
  'stripeAccountStatus': 'ONBOARDING_COMPLETE',
};

final _paymentJson = {
  'id': 'pay-001',
  'bidId': 'bid-001',
  'clientSecret': 'pi_secret',
  'amount': 120.0,
  'commissionAmount': 14.4,
  'currency': 'CAD',
  'status': 'PENDING',
};

void main() {
  late MockApiClient mockClient;
  late MockDio mockDio;
  late PaymentRemoteDatasource datasource;

  setUp(() {
    mockClient = MockApiClient();
    mockDio = MockDio();
    when(() => mockClient.dio).thenReturn(mockDio);
    datasource = PaymentRemoteDatasource(mockClient);
  });

  // ── ConnectAccountModel.fromJson ─────────────────────────────────────────────

  group('ConnectAccountModel.fromJson', () {
    test('parses stripeAccountId and stripeOnboarded=true', () {
      // ignore: prefer_const_constructors
      final m = ConnectAccountModel.fromJson(_connectJson);
      expect(m.stripeAccountId, 'acct_123');
      expect(m.stripeOnboarded, isTrue);
    });

    test('defaults stripeOnboarded to false when absent', () {
      // ignore: prefer_const_constructors
      final m = ConnectAccountModel.fromJson({'stripeAccountId': 'acct_x'});
      expect(m.stripeOnboarded, isFalse);
    });
  });

  // ── PaymentModel ─────────────────────────────────────────────────────────────

  group('PaymentModel.fromJson / toJson', () {
    test('fromJson parses all fields', () {
      final m = PaymentModel.fromJson(_paymentJson);
      expect(m.id, 'pay-001');
      expect(m.bidId, 'bid-001');
      expect(m.clientSecret, 'pi_secret');
      expect(m.amount, 120.0);
      expect(m.commissionAmount, 14.4);
      expect(m.currency, 'CAD');
      expect(m.status, PaymentStatus.pending);
    });

    test('fromJson with null clientSecret', () {
      final m = PaymentModel.fromJson({..._paymentJson, 'clientSecret': null});
      expect(m.clientSecret, isNull);
    });

    test('fromJson with missing clientSecret', () {
      final json = Map<String, dynamic>.from(_paymentJson)
        ..remove('clientSecret');
      final m = PaymentModel.fromJson(json);
      expect(m.clientSecret, isNull);
    });

    test('fromJson defaults historical payments without currency to EUR', () {
      final json = Map<String, dynamic>.from(_paymentJson)..remove('currency');
      expect(PaymentModel.fromJson(json).currency, 'EUR');
    });

    // Montant réellement remboursé (frais d'annulation déduits) : champ
    // facultatif, absent d'un back antérieur.
    test('refundedAmount absent (back antérieur) ou nul → null', () {
      expect(PaymentModel.fromJson(_paymentJson).refundedAmount, isNull);
      expect(
        PaymentModel.fromJson({
          ..._paymentJson,
          'refundedAmount': null,
        }).refundedAmount,
        isNull,
      );
    });

    test('refundedAmount en nombre ou en texte décimal', () {
      expect(
        PaymentModel.fromJson({
          ..._paymentJson,
          'refundedAmount': 96.5,
        }).refundedAmount,
        96.5,
      );
      expect(
        PaymentModel.fromJson({
          ..._paymentJson,
          'refundedAmount': 100,
        }).refundedAmount,
        100,
      );
      expect(
        PaymentModel.fromJson({
          ..._paymentJson,
          'refundedAmount': ' 84.00 ',
        }).refundedAmount,
        84,
      );
    });

    test('refundedAmount illisible → null, le reste du paiement est lu', () {
      final m = PaymentModel.fromJson({
        ..._paymentJson,
        'refundedAmount': 'beaucoup',
      });
      expect(m.refundedAmount, isNull);
      expect(m.amount, 120.0);
      expect(
        PaymentModel.fromJson({
          ..._paymentJson,
          'refundedAmount': true,
        }).refundedAmount,
        isNull,
      );
    });

    test('toJson garde refundedAmount', () {
      final m = PaymentModel.fromJson({..._paymentJson, 'refundedAmount': 84});
      expect(m.toJson()['refundedAmount'], 84);
    });

    test('toJson round-trips correctly', () {
      final m = PaymentModel.fromJson(_paymentJson);
      final json = m.toJson();
      expect(json['id'], 'pay-001');
      expect(json['status'], 'PENDING');
    });

    // Régression : un colis payé via la négociation (trajet dédié / lié, Stripe)
    // a son paiement rattaché au THREAD avec bid_id = NULL → le backend renvoie
    // "bidId": null. Avant le fix, le cast non-nullable jetait, l'erreur était
    // avalée et l'écran retombait sur le bouton "Payer mon envoi" sur un colis
    // pourtant déjà payé (escrow).
    test(
      'fromJson parses a negotiation/thread payment with null bidId (ESCROW)',
      () {
        final m = PaymentModel.fromJson({
          ..._paymentJson,
          'bidId': null,
          'status': 'ESCROW',
        });
        expect(m.bidId, isNull);
        expect(m.status, PaymentStatus.escrow);
        expect(m.amount, 120.0);
      },
    );

    test('fromJson with missing bidId does not throw', () {
      final json = Map<String, dynamic>.from(_paymentJson)..remove('bidId');
      final m = PaymentModel.fromJson(json);
      expect(m.bidId, isNull);
    });

    test('int amounts coerce to double', () {
      final m = PaymentModel.fromJson({
        ..._paymentJson,
        'amount': 100,
        'commissionAmount': 12,
      });
      expect(m.amount, 100.0);
      expect(m.commissionAmount, 12.0);
    });
  });

  // ── createConnectAccount ──────────────────────────────────────────────────────

  group('createConnectAccount', () {
    test('returns ConnectAccountModel on success', () async {
      when(
        () => mockDio.post('/payments/connect/account'),
      ).thenAnswer((_) async => _ok(_connectJson, '/payments/connect/account'));

      final result = await datasource.createConnectAccount();

      expect(result.stripeAccountId, 'acct_123');
      expect(result.stripeOnboarded, isTrue);
    });

    test('délègue au créateur partagé (token US/CA)', () async {
      final creator = MockConnectAccountCreator();
      when(creator.create).thenAnswer((_) async => _connectJson);

      final result = await PaymentRemoteDatasource(
        mockClient,
        accountCreator: creator,
      ).createConnectAccount();

      expect(result.stripeAccountId, 'acct_123');
      verify(creator.create).called(1);
      verifyNever(() => mockDio.post(any()));
    });
  });

  // ── createOnboardingLink ──────────────────────────────────────────────────────

  group('createOnboardingLink', () {
    test('returns url string', () async {
      when(() => mockDio.post('/payments/connect/onboarding-link')).thenAnswer(
        (_) async => _ok({
          'url': 'https://connect.stripe.com/setup/e/abc',
        }, '/payments/connect/onboarding-link'),
      );

      final url = await datasource.createOnboardingLink();

      expect(url, startsWith('https://connect.stripe.com'));
    });
  });

  // ── refreshConnectAccount ────────────────────────────────────────────────────

  group('refreshConnectAccount', () {
    test(
      'returns ConnectAccountModel reflecting current Stripe state',
      () async {
        when(() => mockDio.post('/payments/connect/refresh')).thenAnswer(
          (_) async => _ok(_connectJson, '/payments/connect/refresh'),
        );

        final result = await datasource.refreshConnectAccount();

        expect(result.stripeAccountId, 'acct_123');
        expect(result.stripeOnboarded, isTrue);
      },
    );
  });

  // ── createPayment ─────────────────────────────────────────────────────────────

  group('createPayment', () {
    test('returns PaymentModel on success', () async {
      when(
        () => mockDio.post('/payments', data: any(named: 'data')),
      ).thenAnswer((_) async => _ok(_paymentJson, '/payments'));

      final result = await datasource.createPayment('bid-001');

      expect(result.id, 'pay-001');
      expect(result.status, PaymentStatus.pending);
    });
  });

  // ── getPaymentForBid ──────────────────────────────────────────────────────────

  group('getPaymentForBid', () {
    test('returns PaymentModel when found', () async {
      when(
        () => mockDio.get('/payments/bid/bid-001'),
      ).thenAnswer((_) async => _ok(_paymentJson, '/payments/bid/bid-001'));

      final result = await datasource.getPaymentForBid('bid-001');

      expect(result, isNotNull);
      expect(result!.bidId, 'bid-001');
    });

    test('returns null on 404', () async {
      when(() => mockDio.get('/payments/bid/bid-999')).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/payments/bid/bid-999'),
          response: Response(
            requestOptions: RequestOptions(path: '/payments/bid/bid-999'),
            statusCode: 404,
          ),
        ),
      );

      final result = await datasource.getPaymentForBid('bid-999');

      expect(result, isNull);
    });

    test('rethrows DioException when not 404', () async {
      when(() => mockDio.get('/payments/bid/bid-err')).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/payments/bid/bid-err'),
          response: Response(
            requestOptions: RequestOptions(path: '/payments/bid/bid-err'),
            statusCode: 500,
          ),
        ),
      );

      expect(
        () => datasource.getPaymentForBid('bid-err'),
        throwsA(isA<DioException>()),
      );
    });
  });

  // ── createEphemeralKey ───────────────────────────────────────────────────────

  group('createEphemeralKey', () {
    test(
      'POST avec la version d\'API du SDK natif, parse la réponse',
      () async {
        when(
          () => mockDio.post(
            '/payments/me/ephemeral-key',
            data: {'stripeVersion': kStripeEphemeralKeyApiVersion},
          ),
        ).thenAnswer(
          (_) async => _ok({
            'ephemeralKeySecret': 'ek_test_secret',
            'customerId': 'cus_123',
          }, '/payments/me/ephemeral-key'),
        );

        final result = await datasource.createEphemeralKey();

        expect(result.ephemeralKeySecret, 'ek_test_secret');
        expect(result.customerId, 'cus_123');
        verify(
          () => mockDio.post(
            '/payments/me/ephemeral-key',
            data: {'stripeVersion': kStripeEphemeralKeyApiVersion},
          ),
        ).called(1);
      },
    );
  });
}
