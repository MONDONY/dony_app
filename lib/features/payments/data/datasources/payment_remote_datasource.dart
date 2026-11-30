import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/network/connect_account_creator.dart';
import 'package:dony/features/payments/data/models/connect_account_model.dart';
import 'package:dony/features/payments/data/models/ephemeral_key_model.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/payment_gateway.dart'
    show kStripeEphemeralKeyApiVersion;

class PaymentRemoteDatasource {
  final ApiClient _client;
  final ConnectAccountCreator _accountCreator;

  PaymentRemoteDatasource(
    ApiClient client, {
    ConnectAccountCreator? accountCreator,
  }) : _client = client,
       _accountCreator = accountCreator ?? ConnectAccountCreator(client);

  /// Création idempotente du compte Connect. Les États-Unis et le Canada
  /// passent par un account token créé sur l'appareil (voir
  /// [ConnectAccountCreator]).
  Future<ConnectAccountModel> createConnectAccount() async {
    return ConnectAccountModel.fromJson(await _accountCreator.create());
  }

  Future<String> createOnboardingLink() async {
    final response = await _client.dio.post(
      '/payments/connect/onboarding-link',
    );
    return response.data['url'] as String;
  }

  Future<ConnectAccountModel> refreshConnectAccount() async {
    final response = await _client.dio.post('/payments/connect/refresh');
    return ConnectAccountModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<PaymentModel> createPayment(String bidId) async {
    final response = await _client.dio.post(
      '/payments',
      data: {'bidId': bidId},
    );
    return PaymentModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<EphemeralKeyModel> createEphemeralKey() async {
    final response = await _client.dio.post(
      '/payments/me/ephemeral-key',
      data: {'stripeVersion': kStripeEphemeralKeyApiVersion},
    );
    return EphemeralKeyModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<PaymentModel?> getPaymentForBid(String bidId) async {
    try {
      final response = await _client.dio.get('/payments/bid/$bidId');
      return PaymentModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }
}
