import 'package:dony/core/di/rewards_injection.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/rewards/bloc/reward_codes_cubit.dart';
import 'package:dony/features/rewards/bloc/rewards_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_rules_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/wheel_moment_memory.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/recording_dio.dart';
import 'rewards_test_doubles.dart';

void main() {
  test('une seule roue partagée, un tour et des règles par roue', () async {
    final getIt = GetIt.asNewInstance()
      ..registerSingleton<ApiClient>(MockApiClient())
      ..registerSingleton<AnalyticsService>(RecordingAnalytics());
    registerRewardsDependencies(getIt);

    expect(getIt<WheelsCubit>(), same(getIt<WheelsCubit>()));
    expect(getIt<WheelSpinCubit>(param1: WheelKind.gold).kind, WheelKind.gold);
    expect(getIt<WheelSpinCubit>(param1: WheelKind.gold).source, 'screen');
    expect(
      getIt<WheelSpinCubit>(param1: WheelKind.gold, param2: 'modal').source,
      'modal',
    );
    expect(getIt<WheelMomentMemory>(), same(getIt<WheelMomentMemory>()));
    expect(currentAccountUid(), isNull);
    expect(
      getIt<WheelRulesCubit>(param1: WheelKind.normal).kind,
      WheelKind.normal,
    );
    expect(getIt<RewardsCubit>(), isNot(same(getIt<RewardsCubit>())));
    expect(getIt<RewardCodesCubit>().state, isEmpty);
    await getIt.reset();
  });
}
