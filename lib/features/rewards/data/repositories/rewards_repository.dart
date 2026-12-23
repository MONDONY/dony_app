import 'package:dony/features/rewards/data/datasources/rewards_datasource.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';

class RewardsRepository {
  const RewardsRepository(this._datasource);

  final RewardsDatasource _datasource;

  Future<WheelsOverview> getWheels() => _datasource.getWheels();

  Future<WheelSpin> spin(WheelKind kind, String idempotencyKey) =>
      _datasource.spin(kind, idempotencyKey);

  Future<WheelRules> getRules(WheelKind kind) => _datasource.getRules(kind);

  Future<RewardPage> getRewards(RewardStatusFilter status, {int page = 0}) =>
      _datasource.getRewards(status, page: page);

  Future<void> confirmAdult() => _datasource.confirmAdult();

  Future<void> recordDisplay(String moment, String action) =>
      _datasource.recordDisplay(moment, action);

  Future<void> setReminder({required bool enabled}) =>
      _datasource.setReminder(enabled: enabled);
}
