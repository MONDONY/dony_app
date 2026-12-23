import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/rewards/bloc/reward_codes_cubit.dart';
import 'package:dony/features/rewards/bloc/rewards_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_rules_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/rewards_datasource.dart';
import 'package:dony/features/rewards/data/datasources/wheel_moment_memory.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

/// Compte connecté, visiteur exclu : range par compte ce que la roue garde sur
/// le téléphone.
String? currentAccountUid() {
  try {
    final user = FirebaseAuth.instance.currentUser;
    return user == null || user.isAnonymous ? null : user.uid;
  } on Object {
    return null;
  }
}

/// Roue des récompenses et « Mes récompenses ». Appelé par
/// `setupDependencies` (`lib/core/di/injection.dart`).
void registerRewardsDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<RewardsRepository>(
      () => RewardsRepository(RewardsDatasource(getIt<ApiClient>())),
    )
    // Partagé par Moi, la roue et ses fenêtres ; vidé avec le compte
    // (`AccountResetGuard`, app.dart).
    ..registerLazySingleton<WheelsCubit>(
      () => WheelsCubit(
        getIt<RewardsRepository>(),
        getIt<AnalyticsService>(),
        accountId: currentAccountUid,
      ),
      dispose: (cubit) => cubit.close(),
    )
    // Second paramètre : surface mesurée (`modal`), l'écran à défaut.
    ..registerFactoryParam<WheelSpinCubit, WheelKind, String?>(
      (kind, source) => WheelSpinCubit(
        getIt<RewardsRepository>(),
        getIt<WheelsCubit>(),
        kind,
        source: source ?? 'screen',
      ),
    )
    ..registerFactoryParam<WheelRulesCubit, WheelKind, void>(
      (kind, _) => WheelRulesCubit(getIt<RewardsRepository>(), kind),
    )
    ..registerLazySingleton<WheelMomentMemory>(WheelMomentMemory.new)
    ..registerFactory<RewardsCubit>(
      () => RewardsCubit(getIt<RewardsRepository>()),
    )
    ..registerFactory<RewardCodesCubit>(
      () => RewardCodesCubit(getIt<RewardsRepository>()),
    );
}
