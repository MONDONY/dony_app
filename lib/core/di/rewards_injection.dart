import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/rewards/bloc/reward_codes_cubit.dart';
import 'package:dony/features/rewards/bloc/rewards_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_rules_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/rewards_datasource.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:get_it/get_it.dart';

/// Roue des récompenses et « Mes récompenses ». Appelé par
/// `setupDependencies` (`lib/core/di/injection.dart`).
void registerRewardsDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<RewardsRepository>(
      () => RewardsRepository(RewardsDatasource(getIt<ApiClient>())),
    )
    // Partagé par Moi, la roue et le code promo ; vidé avec le compte
    // (`AccountResetGuard`, app.dart).
    ..registerLazySingleton<WheelsCubit>(
      () => WheelsCubit(getIt<RewardsRepository>()),
      dispose: (cubit) => cubit.close(),
    )
    ..registerFactoryParam<WheelSpinCubit, WheelKind, void>(
      (kind, _) => WheelSpinCubit(
        getIt<RewardsRepository>(),
        getIt<WheelsCubit>(),
        kind,
      ),
    )
    ..registerFactoryParam<WheelRulesCubit, WheelKind, void>(
      (kind, _) => WheelRulesCubit(getIt<RewardsRepository>(), kind),
    )
    ..registerFactory<RewardsCubit>(
      () => RewardsCubit(getIt<RewardsRepository>()),
    )
    ..registerFactory<RewardCodesCubit>(
      () => RewardCodesCubit(getIt<RewardsRepository>(), getIt<WheelsCubit>()),
    );
}
