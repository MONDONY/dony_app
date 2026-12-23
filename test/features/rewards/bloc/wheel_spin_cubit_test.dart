import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../rewards_test_doubles.dart';

void main() {
  late MockRewardsRepository repository;
  late WheelsCubit wheels;
  late WheelSpinCubit cubit;

  setUpAll(registerRewardsFallbacks);

  setUp(() async {
    repository = MockRewardsRepository();
    var keys = 0;
    wheels = WheelsCubit(repository, newKey: () => 'cle-${++keys}');
    when(repository.getWheels).thenAnswer((_) async => overviewOf());
    when(() => repository.getRules(any())).thenAnswer((_) async => kRules);
    await wheels.load();
    cubit = WheelSpinCubit(repository, wheels, WheelKind.normal);
    addTearDown(() async {
      await cubit.close();
      await wheels.close();
    });
  });

  void spinThrows(Object error) =>
      when(() => repository.spin(any(), any())).thenThrow(error);
  void spinAnswers(WheelSpin spin) =>
      when(() => repository.spin(any(), any())).thenAnswer((_) async => spin);
  List<Object?> usedKeys() =>
      verify(() => repository.spin(any(), captureAny())).captured;

  test('gain : tourne, ralentit, puis seulement l\'état avance', () async {
    final answer = Completer<WheelSpin>();
    when(() => repository.spin(any(), any())).thenAnswer((_) => answer.future);

    final spinning = cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.spinning);
    expect(cubit.state.segments, kSegments);
    // Un second toucher ne joue pas un second tour.
    await cubit.spin();
    answer.complete(kWin80);
    await spinning;
    expect(cubit.state.phase, WheelSpinPhase.landing);
    expect(wheels.state.overview!.normal, kReady);

    cubit.landed();
    expect(cubit.state.phase, WheelSpinPhase.settled);
    expect(cubit.state.rules, kRules);
    expect(wheels.state.overview!.normal.status, WheelStatus.waiting);
    expect(usedKeys(), ['cle-1']);

    cubit.acknowledge();
    expect(cubit.state, const WheelSpinState());
  });

  test('réseau coupé : aucun résultat, même clé au nouvel essai', () async {
    spinThrows(const OfflineException());
    await cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.failed);
    expect(cubit.state.spin, isNull);
    expect(wheels.state.overview!.normal, kReady);

    spinAnswers(lostWith(kReady));
    await cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.landing);
    cubit.landed();
    // Tour suivant : nouvelle clé.
    await cubit.spin();
    expect(usedKeys(), ['cle-1', 'cle-1', 'cle-2']);
  });

  for (final error in const [
    TimeoutException(),
    ServerException(),
    RateLimitException(),
  ]) {
    test('${error.runtimeType} : la clé reste', () async {
      spinThrows(error);
      await cubit.spin();
      expect(cubit.state.phase, WheelSpinPhase.failed);
      expect(wheels.spinKey(WheelKind.normal), 'cle-1');
    });
  }

  test('quitter après une coupure puis revenir rejoue le même tour', () async {
    spinThrows(const OfflineException());
    await cubit.spin();
    await cubit.close();
    final back = WheelSpinCubit(repository, wheels, WheelKind.normal);
    addTearDown(back.close);
    spinAnswers(kWin80);
    await back.spin();
    expect(usedKeys(), ['cle-1', 'cle-1']);
  });

  for (final error in const [
    ConflictException('x', code: 'wheel-monthly-cap'),
    ForbiddenException('x', 'wheel-closed'),
  ]) {
    test('${error.code} : clé rendue, état relu', () async {
      spinThrows(error);
      clearInteractions(repository);
      await cubit.spin();
      expect(cubit.state.phase, WheelSpinPhase.idle);
      expect(cubit.state.error, error);
      expect(wheels.spinKey(WheelKind.normal), 'cle-2');
      verify(repository.getWheels).called(1);
    });
  }

  test('sans chance : aucun appel', () async {
    when(
      repository.getWheels,
    ).thenAnswer((_) async => overviewOf(normal: waiting()));
    await wheels.load();
    await cubit.spin();
    verifyNever(() => repository.spin(any(), any()));
  });

  test('règles illisibles : le gain reste montré', () async {
    when(() => repository.getRules(any())).thenThrow(const OfflineException());
    spinAnswers(kWin80);
    await cubit.spin();
    cubit.landed();
    expect(cubit.state.phase, WheelSpinPhase.settled);
    expect(cubit.state.rules, isNull);
  });

  test('case hors de la roue : aucun résultat inventé', () async {
    spinAnswers(
      WheelSpin(
        segmentIndex: 12,
        won: false,
        prize: const WheelPrize.none(),
        wheel: waiting(),
      ),
    );
    await cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.idle);
    expect(wheels.state.overview!.normal.status, WheelStatus.waiting);
  });

  test('écran quitté pendant le ralentissement : le tour compte', () async {
    spinAnswers(kWin80);
    await cubit.spin();
    await cubit.close();
    expect(wheels.state.overview!.normal.status, WheelStatus.waiting);
  });

  test('écran quitté avant la réponse : le tour compte', () async {
    final answer = Completer<WheelSpin>();
    when(() => repository.spin(any(), any())).thenAnswer((_) => answer.future);
    final spinning = cubit.spin();
    await cubit.close();
    answer.complete(kWin80);
    await spinning;
    expect(wheels.state.overview!.normal.status, WheelStatus.waiting);
    expect(wheels.state.overview!.rewardsToUse, 1);
  });

  test('landed sans résultat : sans effet', () {
    cubit
      ..landed()
      ..acknowledge();
    expect(cubit.state, const WheelSpinState());
  });
}
