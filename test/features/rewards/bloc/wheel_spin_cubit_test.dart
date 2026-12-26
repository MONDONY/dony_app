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
  late RecordingAnalytics analytics;
  late WheelsCubit wheels;
  late WheelSpinCubit cubit;

  setUpAll(registerRewardsFallbacks);

  setUp(() async {
    repository = MockRewardsRepository();
    analytics = RecordingAnalytics();
    var keys = 0;
    wheels = WheelsCubit(repository, analytics, newKey: () => 'cle-${++keys}');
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
    ServiceUnavailableException(),
    RateLimitException(),
  ]) {
    test('${error.runtimeType} : la clé reste', () async {
      spinThrows(error);
      await cubit.spin();
      expect(cubit.state.phase, WheelSpinPhase.failed);
      expect((await wheels.pendingSpin(WheelKind.normal))!.key, 'cle-1');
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
    ConflictException('x', code: 'wheel-key-conflict'),
    ForbiddenException('x', 'wheel-closed'),
  ]) {
    test('${error.code} : clé rendue, état relu', () async {
      spinThrows(error);
      clearInteractions(repository);
      await cubit.spin();
      expect(cubit.state.phase, WheelSpinPhase.idle);
      expect(cubit.state.error, error);
      expect(await wheels.pendingSpin(WheelKind.normal), isNull);
      verify(repository.getWheels).called(1);
    });
  }

  test('validation refusée : clé rendue', () async {
    spinThrows(const ValidationException('x'));
    await cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.idle);
    expect(await wheels.pendingSpin(WheelKind.normal), isNull);
  });

  for (final error in const [
    ForbiddenException(),
    ConflictException('x'),
    ConflictException('x', code: 'concurrent-update'),
    NotFoundException(),
  ]) {
    test('${error.runtimeType} ${error.code} : rien ne dit que le tour n\'a '
        'pas eu lieu, la clé reste', () async {
      spinThrows(error);
      await cubit.spin();
      expect(cubit.state.phase, WheelSpinPhase.failed);
      expect((await wheels.pendingSpin(WheelKind.normal))!.key, 'cle-1');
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

  for (final (name, spin) in [
    (
      'case hors de la roue',
      WheelSpin(
        segmentIndex: 12,
        won: true,
        prize: const WheelPrize.feeCode(80),
        wheel: waiting(),
      ),
    ),
    (
      'case qui porte un autre lot',
      WheelSpin(
        segmentIndex: 0,
        won: true,
        prize: const WheelPrize.feeCode(80),
        wheel: waiting(),
      ),
    ),
  ]) {
    test('$name : gain montré sans y poser la flèche, état relu', () async {
      spinAnswers(spin);
      clearInteractions(repository);
      await cubit.spin();
      expect(cubit.state.phase, WheelSpinPhase.revealed);
      expect(cubit.state.spin, spin);
      // Jamais l'état de roue porté par la réponse.
      expect(wheels.state.overview!.normal, kReady);
      verify(repository.getWheels).called(1);
      expect(await wheels.pendingSpin(WheelKind.normal), isNull);
      cubit.acknowledge();
      expect(cubit.state, const WheelSpinState());
    });
  }

  test('cases du tirage différentes de l\'écran : elles priment', () async {
    final drawn = [...kSegments.skip(1), kSegments.first];
    spinAnswers(
      WheelSpin(
        segments: drawn,
        segmentIndex: 6,
        won: true,
        prize: const WheelPrize.feeCode(80),
        wheel: waiting(),
      ),
    );
    await cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.landing);
    expect(cubit.state.segments, drawn);
    cubit.landed();
    expect(cubit.state.segments, drawn);
  });

  test('clé rejetée : le toucher suivant part avec une nouvelle', () async {
    spinThrows(const ConflictException('x', code: 'wheel-key-conflict'));
    await cubit.spin();
    spinAnswers(kWin80);
    await cubit.spin();
    expect(cubit.state.phase, WheelSpinPhase.landing);
    expect(usedKeys(), ['cle-1', 'cle-2']);
  });

  test('devise absente du lot : la case reste la bonne', () async {
    when(
      repository.getWheels,
    ).thenAnswer((_) async => overviewOf(gold: kGoldReady));
    await wheels.load();
    final gold = WheelSpinCubit(repository, wheels, WheelKind.gold);
    addTearDown(gold.close);
    spinAnswers(
      const WheelSpin(
        segmentIndex: 4,
        won: true,
        prize: WheelPrize.wallet(2),
        wheel: kGoldLocked,
      ),
    );
    await gold.spin();
    expect(gold.state.phase, WheelSpinPhase.landing);
  });

  group('résultat pas vu', () {
    Future<WheelSpinCubit> reopen() async {
      final next = WheelSpinCubit(repository, wheels, WheelKind.normal);
      addTearDown(next.close);
      await next.resolvePending();
      return next;
    }

    test('quittée pendant le ralentissement : montré au retour', () async {
      spinAnswers(kWin80);
      await cubit.spin();
      await cubit.close();
      final next = await reopen();
      expect(next.state.phase, WheelSpinPhase.revealed);
      expect(next.state.spin, kWin80);
      expect(next.state.rules, kRules);
      expect(usedKeys(), ['cle-1']);
      // Une seule fois.
      expect((await reopen()).state.phase, WheelSpinPhase.idle);
    });

    test('quittée avant la réponse : montré au retour', () async {
      final answer = Completer<WheelSpin>();
      when(
        () => repository.spin(any(), any()),
      ).thenAnswer((_) => answer.future);
      final spinning = cubit.spin();
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      answer.complete(kWin80);
      await spinning;
      expect((await reopen()).state.spin, kWin80);
    });

    test('roue en attente : la clé se rejoue quand même', () async {
      spinThrows(const TimeoutException());
      await cubit.spin();
      await cubit.close();
      when(
        repository.getWheels,
      ).thenAnswer((_) async => overviewOf(normal: waiting()));
      await wheels.load();
      spinAnswers(kWin80);
      final next = await reopen();
      expect(next.state.phase, WheelSpinPhase.revealed);
      expect(usedKeys(), ['cle-1', 'cle-1']);
    });

    test('règles lentes : le gain ne les attend pas plus de 2 s', () async {
      final ticket = await wheels.beginSpin(WheelKind.normal);
      wheels.keepUnseen(ticket, kWin80);
      when(
        () => repository.getRules(any()),
      ).thenAnswer((_) => Completer<WheelRules>().future);
      final next = await reopen();
      expect(next.state.phase, WheelSpinPhase.revealed);
      expect(next.state.rules, isNull);
    });

    test('toujours hors ligne : en silence, la clé reste', () async {
      spinThrows(const OfflineException());
      await cubit.spin();
      await cubit.close();
      final next = await reopen();
      expect(next.state, const WheelSpinState());
      expect((await wheels.pendingSpin(WheelKind.normal))!.key, 'cle-1');
    });

    test('tour refusé : jamais joué, la clé est rendue', () async {
      spinThrows(const OfflineException());
      await cubit.spin();
      await cubit.close();
      spinThrows(const ConflictException('x', code: 'wheel-not-ready'));
      final next = await reopen();
      expect(next.state, const WheelSpinState());
      expect(await wheels.pendingSpin(WheelKind.normal), isNull);
    });

    test('rien en attente : aucun appel', () async {
      final next = await reopen();
      expect(next.state, const WheelSpinState());
      verifyNever(() => repository.spin(any(), any()));
    });
  });

  test('nouvel essai arrêté sur la case : l\'état se relit', () async {
    spinThrows(const OfflineException());
    await cubit.spin();
    spinAnswers(kWin80);
    await cubit.spin();
    clearInteractions(repository);
    cubit.landed();
    expect(cubit.state.phase, WheelSpinPhase.settled);
    expect(wheels.state.overview!.normal, kReady);
    verify(repository.getWheels).called(1);
  });

  test('compte changé pendant le tour : réponse ignorée', () async {
    final answer = Completer<WheelSpin>();
    when(() => repository.spin(any(), any())).thenAnswer((_) => answer.future);
    final spinning = cubit.spin();
    await Future<void>.delayed(Duration.zero);
    wheels.reset();
    await wheels.load();
    answer.complete(kWin80);
    await spinning;
    expect(cubit.state, const WheelSpinState());
    expect(wheels.state.overview!.normal, kReady);
    expect(wheels.takeUnseen(WheelKind.normal), isNull);
  });

  group('mesure', () {
    test('un tour, une fois, sans code ni montant', () async {
      spinAnswers(kWin80);
      await cubit.spin();
      expect(analytics.names, isEmpty);
      cubit.landed();
      expect(analytics.events, [
        const SentEvent('wheel_spun', {
          'kind': 'normal',
          'source': 'screen',
          'won': true,
          'prize': 'feeCode',
          'percent': 80,
          'late': false,
        }),
      ]);
    });

    test('un tour sans réponse', () async {
      spinThrows(const OfflineException());
      await cubit.spin();
      expect(analytics.events, [
        const SentEvent('wheel_spin_failed', {
          'kind': 'normal',
          'source': 'screen',
          'error_code': 'OFFLINE',
        }),
      ]);
    });
  });

  test('landed sans résultat : sans effet', () {
    cubit
      ..landed()
      ..acknowledge();
    expect(cubit.state, const WheelSpinState());
  });
}
