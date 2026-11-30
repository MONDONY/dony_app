import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/network/connect_account_creator.dart';

/// Lien de connexion à l'espace Stripe Express du voyageur, où il change son
/// compte bancaire (IBAN). Route unique, à aligner sur la PR jumelle
/// yadony-back si elle change.
const kConnectDashboardLinkPath = '/payments/connect/dashboard-link';

class ConnectOnboardingDatasource {
  final ApiClient _client;
  final ConnectAccountCreator _accountCreator;

  ConnectOnboardingDatasource(
    ApiClient client, {
    ConnectAccountCreator? accountCreator,
  }) : _client = client,
       _accountCreator = accountCreator ?? ConnectAccountCreator(client);

  Future<ConnectAccountStatus> getAccountStatus() async {
    final response = await _client.dio.get('/payments/connect/account');
    final data = response.data as Map<String, dynamic>;
    return ConnectAccountStatus.fromJson(data);
  }

  /// Crée le compte Stripe Connect, ou renvoie celui qui existe déjà.
  ///
  /// Le serveur est idempotent : il vérifie le compte existant auprès de
  /// Stripe et n'en provisionne un nouveau que s'il n'y en a pas (ou si
  /// l'ancien a disparu). Les États-Unis et le Canada passent par un account
  /// token créé sur l'appareil (voir [ConnectAccountCreator]).
  Future<ConnectAccountStatus> createConnectAccount() async {
    return ConnectAccountStatus.fromJson(await _accountCreator.create());
  }

  Future<String> createOnboardingLink() async {
    final response = await _client.dio.post(
      '/payments/connect/onboarding-link',
    );
    final data = response.data as Map<String, dynamic>;
    return data['url'] as String;
  }

  /// Lien à usage unique vers l'espace Stripe Express : jamais mis en cache,
  /// Stripe le fait expirer en quelques minutes.
  Future<String> createDashboardLink() async {
    final response = await _client.dio.post(kConnectDashboardLinkPath);
    final data = response.data as Map<String, dynamic>;
    return data['url'] as String;
  }
}
