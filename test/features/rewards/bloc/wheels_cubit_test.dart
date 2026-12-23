import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../rewards_test_doubles.dart';

void main() {
  late MockRewardsRepository repository;
  late WheelsCubit cubit;
  // Téléphone en avance de deux heures sur le serveur.
  final phone = DateTime.utc(2026, 12, 23, 12);

  setUp(() {
    repository = MockRewardsRepository();
    var keys = 0;
    cubit = WheelsCubit(
      repository,
      now: () => phone,
      newKey: () => 'cle-${++keys}',
    );
    addTearDown(cubit.close);
  });

  void answer(WheelsOverview overview) =>
      when(repository.getWheels).thenAnswer((_) async => overview);

  test('lecture réussie : visible, heure calée sur le serveur', () async {
    answer(overviewOf());
    expect(cubit.state.isVisible, isFalse);
    await cubit.load();
    expect(cubit.state.status, WheelsStatus.loaded);
    expect(cubit.state.isVisible, isTrue);
    expect(cubit.serverNow(), kServerTime);
  });

  test('les deux roues fermées : rien à montrer', () async {
    answer(
      overviewOf(normal: const Wheel.closed(), gold: const Wheel.closed()),
    );
    await cubit.load();
    expect(cubit.state.isVisible, isFalse);
  });

  test('404 : indisponible, même après une lecture réussie', () async {
    answer(overviewOf());
    await cubit.load();
    when(repository.getWheels).thenThrow(const NotFoundException());
    await cubit.load();
    expect(cubit.state.status, WheelsStatus.unavailable);
    expect(cubit.state.isVisible, isFalse);
  });

  test('échec avant toute lecture : masqué ; après : état gardé', () async {
    when(repository.getWheels).thenThrow(const OfflineException());
    await cubit.load();
    expect(cubit.state.status, WheelsStatus.failure);
    expect(cubit.state.error, isA<OfflineException>());
    expect(cubit.state.isVisible, isFalse);

    answer(overviewOf());
    await cubit.load();
    when(repository.getWheels).thenThrow(const OfflineException());
    await cubit.load();
    expect(cubit.state.isVisible, isTrue);
  });

  test('la clé d\'un tour est gardée jusqu\'à sa réponse, par roue', () {
    expect(cubit.spinKey(WheelKind.normal), 'cle-1');
    expect(cubit.spinKey(WheelKind.normal), 'cle-1');
    expect(cubit.spinKey(WheelKind.gold), 'cle-2');
    cubit.clearSpinKey(WheelKind.normal);
    expect(cubit.spinKey(WheelKind.normal), 'cle-3');
  });

  test('un tour gagné avance la roue et compte le code', () async {
    answer(overviewOf(rewardsToUse: 1));
    await cubit.load();
    cubit.applySpin(WheelKind.normal, kWin80);
    expect(cubit.state.overview!.normal.status, WheelStatus.waiting);
    expect(cubit.state.overview!.gold, kGoldLocked);
    expect(cubit.state.overview!.rewardsToUse, 2);

    cubit.applySpin(WheelKind.gold, lostWith(kGoldReady));
    expect(cubit.state.overview!.gold, kGoldReady);
    expect(cubit.state.overview!.rewardsToUse, 2);
  });

  test('une lecture partie avant le tour ne l\'écrase pas', () async {
    answer(overviewOf());
    await cubit.load();
    final late = Completer<WheelsOverview>();
    when(repository.getWheels).thenAnswer((_) => late.future);
    final loading = cubit.load();
    cubit.applySpin(WheelKind.normal, kWin80);
    late.complete(overviewOf());
    await loading;
    expect(cubit.state.overview!.normal.status, WheelStatus.waiting);
  });

  group('rappel', () {
    setUp(() async {
      answer(overviewOf());
      await cubit.load();
    });

    test('bouge tout de suite, puis enregistré', () async {
      final saved = Completer<void>();
      when(
        () => repository.setReminder(enabled: true),
      ).thenAnswer((_) => saved.future);
      final result = cubit.setReminder(enabled: true);
      expect(cubit.state.overview!.reminderEnabled, isTrue);
      expect(cubit.state.reminderBusy, isTrue);
      saved.complete();
      expect(await result, isNull);
      expect(cubit.state.reminderBusy, isFalse);
      expect(cubit.state.overview!.reminderEnabled, isTrue);
    });

    test('revient si le serveur refuse', () async {
      when(
        () => repository.setReminder(enabled: true),
      ).thenThrow(const OfflineException());
      expect(await cubit.setReminder(enabled: true), isA<OfflineException>());
      expect(cubit.state.overview!.reminderEnabled, isFalse);
    });
  });

  test(
    'changement de compte : tout est oublié, réponse tardive comprise',
    () async {
      final late = Completer<WheelsOverview>();
      when(repository.getWheels).thenAnswer((_) => late.future);
      final loading = cubit.load();
      cubit
        ..spinKey(WheelKind.normal)
        ..reset();
      late.complete(overviewOf());
      await loading;
      expect(cubit.state, const WheelsState());
      expect(cubit.spinKey(WheelKind.normal), 'cle-2');
    },
  );

  test('sans lecture : ni tour appliqué ni rappel', () async {
    cubit.applySpin(WheelKind.normal, kWin80);
    expect(await cubit.setReminder(enabled: true), isNull);
    expect(cubit.state, const WheelsState());
  });
}
