import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/pending_spin_store.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../rewards_test_doubles.dart';

void main() {
  late MockRewardsRepository repository;
  late RecordingAnalytics analytics;
  late WheelsCubit cubit;
  // Téléphone en avance de deux heures sur le serveur.
  final phone = DateTime.utc(2026, 12, 23, 12);

  setUp(() {
    repository = MockRewardsRepository();
    analytics = RecordingAnalytics();
    var keys = 0;
    cubit = WheelsCubit(
      repository,
      analytics,
      now: () => phone,
      newKey: () => 'cle-${++keys}',
    );
    addTearDown(cubit.close);
  });

  void answer(WheelsOverview overview) =>
      when(repository.getWheels).thenAnswer((_) async => overview);

  test('lecture réussie : visible, heure calée sur le serveur', () async {
    answer(overviewOf());
    expect(cubit.state.wheelVisible, isFalse);
    await cubit.load();
    expect(cubit.state.status, WheelsStatus.loaded);
    expect(cubit.state.wheelVisible, isTrue);
    expect(cubit.serverNow(), kServerTime);
  });

  test('les deux roues fermées : rien à montrer', () async {
    answer(
      overviewOf(normal: const Wheel.closed(), gold: const Wheel.closed()),
    );
    await cubit.load();
    expect(cubit.state.wheelVisible, isFalse);
  });

  test(
    'roues fermées avec un code : récompenses gardées, roue masquée',
    () async {
      const closed = Wheel.closed();
      answer(overviewOf(normal: closed, gold: closed));
      await cubit.load();
      expect(cubit.state.rewardsVisible, isFalse);
      answer(overviewOf(normal: closed, gold: closed, rewardsToUse: 1));
      await cubit.load();
      expect(cubit.state.wheelVisible, isFalse);
      expect(cubit.state.rewardsVisible, isTrue);
      // Code utilisé depuis : la ligne reste pour cette session.
      answer(overviewOf(normal: closed, gold: closed));
      await cubit.load();
      expect(cubit.state.rewardsVisible, isTrue);
      when(repository.getWheels).thenThrow(const NotFoundException());
      await cubit.load();
      expect(cubit.state.rewardsVisible, isFalse);
    },
  );

  test('roues fermées, codes tous utilisés : l\'historique du serveur garde '
      'les récompenses', () async {
    answer(
      WheelsOverview.fromJson(const {'rewardsToUse': 0, 'hasRewards': true}),
    );
    await cubit.load();
    expect(cubit.state.wheelVisible, isFalse);
    expect(cubit.state.rewardsVisible, isTrue);
  });

  test('champ `hasRewards` absent : aucun historique', () async {
    answer(WheelsOverview.fromJson(const {'rewardsToUse': 0}));
    await cubit.load();
    expect(cubit.state.rewardsVisible, isFalse);
  });

  test('majorité confirmée : enregistrée, puis roue relue', () async {
    answer(overviewOf(normal: const Wheel(status: WheelStatus.ageRequired)));
    await cubit.load();
    final saved = Completer<void>();
    when(repository.confirmAdult).thenAnswer((_) => saved.future);
    answer(overviewOf());
    final result = cubit.confirmAdult();
    expect(cubit.state.ageBusy, isTrue);
    expect(await cubit.confirmAdult(), isNull);
    saved.complete();
    expect(await result, isNull);
    expect(cubit.state.ageBusy, isFalse);
    expect(cubit.state.overview!.normal, kReady);
    verify(repository.confirmAdult).called(1);
    expect(analytics.names, ['wheel_age_confirmed']);
  });

  test('majorité : échec rendu, rien ne change', () async {
    answer(overviewOf(normal: const Wheel(status: WheelStatus.ageRequired)));
    await cubit.load();
    when(repository.confirmAdult).thenThrow(const OfflineException());
    expect(await cubit.confirmAdult(), isA<OfflineException>());
    expect(cubit.state.ageBusy, isFalse);
    expect(cubit.state.overview!.normal.status, WheelStatus.ageRequired);
  });

  test('404 : indisponible, même après une lecture réussie', () async {
    answer(overviewOf());
    await cubit.load();
    when(repository.getWheels).thenThrow(const NotFoundException());
    await cubit.load();
    expect(cubit.state.status, WheelsStatus.unavailable);
    expect(cubit.state.wheelVisible, isFalse);
  });

  test('échec avant toute lecture : masqué ; après : état gardé', () async {
    when(repository.getWheels).thenThrow(const OfflineException());
    await cubit.load();
    expect(cubit.state.status, WheelsStatus.failure);
    expect(cubit.state.error, isA<OfflineException>());
    expect(cubit.state.wheelVisible, isFalse);

    answer(overviewOf());
    await cubit.load();
    when(repository.getWheels).thenThrow(const OfflineException());
    await cubit.load();
    expect(cubit.state.wheelVisible, isTrue);
  });

  group('clé d\'un tour', () {
    WheelsCubit forAccount(String? Function() account) {
      var keys = 0;
      final wheels = WheelsCubit(
        repository,
        analytics,
        accountId: account,
        newKey: () => '${account()}-${++keys}',
      );
      addTearDown(wheels.close);
      return wheels;
    }

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('gardée jusqu\'au résultat montré, par roue', () async {
      final first = await cubit.beginSpin(WheelKind.normal);
      expect(first.key, 'cle-1');
      expect(first.replayed, isFalse);
      final again = await cubit.beginSpin(WheelKind.normal);
      expect(again.key, 'cle-1');
      expect(again.replayed, isTrue);
      expect((await cubit.beginSpin(WheelKind.gold)).key, 'cle-2');
      cubit.settleSpin(again);
      expect(await cubit.pendingSpin(WheelKind.normal), isNull);
      expect((await cubit.beginSpin(WheelKind.normal)).key, 'cle-3');
    });

    test('survit à l\'app fermée, jamais au changement de compte', () async {
      var account = 'awa';
      final before = forAccount(() => account);
      await before.beginSpin(WheelKind.normal);

      final after = forAccount(() => account);
      final ticket = (await after.pendingSpin(WheelKind.normal))!;
      expect(ticket.key, 'awa-1');
      expect(ticket.replayed, isTrue);
      expect(await after.pendingSpin(WheelKind.gold), isNull);

      account = 'moussa';
      after.reset();
      expect(await after.pendingSpin(WheelKind.normal), isNull);
      expect(after.isCurrent(ticket), isFalse);

      account = 'awa';
      final back = forAccount(() => account);
      final kept = (await back.pendingSpin(WheelKind.normal))!;
      back.settleSpin(kept);
      await Future<void>.delayed(Duration.zero);
      expect(
        await forAccount(() => account).pendingSpin(WheelKind.normal),
        isNull,
      );
    });

    test('stockage en panne : la clé vit en mémoire', () async {
      final wheels = WheelsCubit(
        repository,
        analytics,
        accountId: () => 'awa',
        pendingSpins: PendingSpinStore(prefs: () => throw StateError('disque')),
        newKey: () => 'k',
      );
      addTearDown(wheels.close);
      await wheels.beginSpin(WheelKind.normal);
      expect((await wheels.pendingSpin(WheelKind.normal))!.key, 'k');
    });
  });

  test(
    'résultat pas vu : gardé une fois, oublié au changement de compte',
    () async {
      answer(overviewOf());
      final ticket = await cubit.beginSpin(WheelKind.normal);
      cubit.keepUnseen(ticket, kWin80);
      expect(cubit.takeUnseen(WheelKind.normal), kWin80);
      expect(cubit.takeUnseen(WheelKind.normal), isNull);
      cubit
        ..keepUnseen(ticket, kWin80)
        ..reset();
      expect(cubit.takeUnseen(WheelKind.normal), isNull);
      cubit.keepUnseen(ticket, kWin80);
      expect(cubit.takeUnseen(WheelKind.normal), isNull);
    },
  );

  test('un gain avance la roue, puis relit les récompenses', () async {
    answer(overviewOf(rewardsToUse: 1));
    await cubit.load();
    answer(overviewOf(normal: waiting(), rewardsToUse: 5));
    cubit.applySpin(WheelKind.normal, kWin80);
    expect(cubit.state.overview!.normal.status, WheelStatus.waiting);
    expect(cubit.state.overview!.gold, kGoldLocked);
    expect(cubit.state.overview!.rewardsToUse, 1);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.overview!.rewardsToUse, 5);
  });

  test('un tour perdu avance la roue sans rien relire', () async {
    answer(overviewOf());
    await cubit.load();
    clearInteractions(repository);
    cubit.applySpin(WheelKind.gold, lostWith(kGoldReady));
    expect(cubit.state.overview!.gold, kGoldReady);
    verifyNever(repository.getWheels);
  });

  test('une lecture partie avant le tour ne l\'écrase pas', () async {
    answer(overviewOf());
    await cubit.load();
    final late = Completer<WheelsOverview>();
    when(repository.getWheels).thenAnswer((_) => late.future);
    final loading = cubit.load();
    cubit.applySpin(WheelKind.normal, lostWith(waiting()));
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

    test('gagne sur une lecture partie avant', () async {
      final late = Completer<WheelsOverview>();
      when(repository.getWheels).thenAnswer((_) => late.future);
      final loading = cubit.load();
      when(
        () => repository.setReminder(enabled: true),
      ).thenAnswer((_) async {});
      await cubit.setReminder(enabled: true);
      late.complete(overviewOf());
      await loading;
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
      await cubit.beginSpin(WheelKind.normal);
      cubit.reset();
      late.complete(overviewOf());
      await loading;
      expect(cubit.state, const WheelsState());
      expect(await cubit.pendingSpin(WheelKind.normal), isNull);
    },
  );

  test('compte rendu d\'une fenêtre : un échec ne remonte jamais', () async {
    when(
      () => repository.recordDisplay(any(), any()),
    ).thenThrow(const OfflineException());
    await cubit.recordDisplay('APP_OPEN', 'SHOWN');
    verify(() => repository.recordDisplay('APP_OPEN', 'SHOWN')).called(1);
  });

  test('sans lecture : ni tour appliqué ni rappel', () async {
    cubit.applySpin(WheelKind.normal, kWin80);
    expect(await cubit.setReminder(enabled: true), isNull);
    expect(cubit.state, const WheelsState());
  });
}
