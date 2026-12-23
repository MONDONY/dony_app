import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';

class RewardsDatasource {
  const RewardsDatasource(this._apiClient);

  final ApiClient _apiClient;

  static const _pageSize = 20;

  /// Attente d'un tour : au-delà, la roue s'arrête et propose de réessayer.
  static const _spinTimeout = Duration(seconds: 15);

  Dio get _dio => _apiClient.dio;

  Future<WheelsOverview> getWheels() async {
    final response = await _dio.get<Map<String, dynamic>>('/me/wheels');
    return WheelsOverview.fromJson(response.data!);
  }

  /// La même [idempotencyKey] rend toujours le même tour. Aucune relance
  /// automatique (pas d'en-tête `Idempotency-Key`) : la roue tournerait
  /// pendant les quatre tentatives, la personne relance elle-même.
  Future<WheelSpin> spin(WheelKind kind, String idempotencyKey) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/me/wheels/${kind.wire}/spins',
      data: {'idempotencyKey': idempotencyKey},
      options: Options(receiveTimeout: _spinTimeout),
    );
    return WheelSpin.fromJson(response.data!);
  }

  Future<WheelRules> getRules(WheelKind kind) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/wheels/${kind.wire}/rules',
    );
    return WheelRules.fromJson(response.data!);
  }

  Future<RewardPage> getRewards(
    RewardStatusFilter status, {
    int page = 0,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/rewards',
      queryParameters: {'status': status.wire, 'page': page, 'size': _pageSize},
    );
    return RewardPage.fromJson(response.data!);
  }

  /// Majorité confirmée sur l'écran de la roue. Rien d'autre n'est demandé.
  Future<void> confirmAdult() =>
      _dio.put<void>('/me/wheels/age-confirmation', data: {'adult': true});

  /// Fenêtre de la roue montrée ou fermée ([action] : `SHOWN`, `PLAYED`,
  /// `LATER`, `CLOSED`), pour les limites tenues par le serveur.
  Future<void> recordDisplay(String moment, String action) => _dio.post<void>(
    '/me/wheels/displays',
    data: {'moment': moment, 'action': action},
  );

  Future<void> setReminder({required bool enabled}) =>
      _dio.put<void>('/me/wheels/reminder', data: {'enabled': enabled});
}
