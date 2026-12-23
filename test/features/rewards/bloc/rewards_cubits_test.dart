import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/bloc/reward_codes_cubit.dart';
import 'package:dony/features/rewards/bloc/rewards_cubit.dart';
import 'package:dony/features/rewards/bloc/wheel_rules_cubit.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../rewards_test_doubles.dart';

void main() {
  late MockRewardsRepository repository;
  const wallet = Reward(id: 'r2', type: RewardType.wallet, amount: 2);

  setUpAll(registerRewardsFallbacks);
  setUp(() => repository = MockRewardsRepository());

  void page(RewardStatusFilter filter, int number, RewardPage result) => when(
    () => repository.getRewards(filter, page: number),
  ).thenAnswer((_) async => result);

  group('RewardsCubit', () {
    late RewardsCubit cubit;
    setUp(() {
      cubit = RewardsCubit(repository);
      addTearDown(cubit.close);
    });

    test('pages suivantes ajoutées, puis plus rien à demander', () async {
      page(
        RewardStatusFilter.toUse,
        0,
        RewardPage(content: [kCode], last: false),
      );
      page(
        RewardStatusFilter.toUse,
        1,
        const RewardPage(content: [wallet], page: 1),
      );
      await cubit.select(RewardStatusFilter.toUse);
      expect(cubit.state.rewards, [kCode]);
      await cubit.loadMore();
      expect(cubit.state.rewards, [kCode, wallet]);
      expect(cubit.state.last, isTrue);
      await cubit.loadMore();
      verify(
        () => repository.getRewards(any(), page: any(named: 'page')),
      ).called(2);
    });

    test('page suivante en échec : la liste reste, nouvel essai', () async {
      page(
        RewardStatusFilter.toUse,
        0,
        RewardPage(content: [kCode], last: false),
      );
      when(
        () => repository.getRewards(RewardStatusFilter.toUse, page: 1),
      ).thenThrow(const OfflineException());
      await cubit.select(RewardStatusFilter.toUse);
      await cubit.loadMore();
      expect(cubit.state.rewards, [kCode]);
      expect(cubit.state.loadingMore, isFalse);
      expect(cubit.state.last, isFalse);
    });

    test(
      'onglet changé pendant une lecture : la première est ignorée',
      () async {
        final slow = Completer<RewardPage>();
        when(
          () => repository.getRewards(RewardStatusFilter.toUse),
        ).thenAnswer((_) => slow.future);
        page(RewardStatusFilter.used, 0, const RewardPage(content: [wallet]));
        final first = cubit.select(RewardStatusFilter.toUse);
        await cubit.select(RewardStatusFilter.used);
        slow.complete(RewardPage(content: [kCode]));
        await first;
        expect(cubit.state.filter, RewardStatusFilter.used);
        expect(cubit.state.rewards, [wallet]);
      },
    );

    test(
      'échec : erreur sans liste, silence quand elle est affichée',
      () async {
        when(
          () => repository.getRewards(RewardStatusFilter.toUse),
        ).thenThrow(const OfflineException());
        await cubit.select(RewardStatusFilter.toUse);
        expect(cubit.state.error, isA<OfflineException>());

        page(RewardStatusFilter.toUse, 0, RewardPage(content: [kCode]));
        await cubit.select(RewardStatusFilter.toUse);
        when(
          () => repository.getRewards(RewardStatusFilter.toUse),
        ).thenThrow(const OfflineException());
        await cubit.select(RewardStatusFilter.toUse);
        expect(cubit.state.rewards, [kCode]);
        expect(cubit.state.error, isNull);
      },
    );
  });

  test('WheelRulesCubit : règles, puis erreur', () async {
    final cubit = WheelRulesCubit(repository, WheelKind.gold);
    addTearDown(cubit.close);
    when(
      () => repository.getRules(WheelKind.gold),
    ).thenAnswer((_) async => kRules);
    await cubit.load();
    expect(cubit.state.rules, kRules);
    when(
      () => repository.getRules(WheelKind.gold),
    ).thenThrow(const OfflineException());
    await cubit.load();
    expect(cubit.state.error, isA<OfflineException>());
  });

  group('RewardCodesCubit', () {
    late RewardCodesCubit cubit;
    setUp(() {
      cubit = RewardCodesCubit(repository);
      addTearDown(cubit.close);
      page(RewardStatusFilter.toUse, 0, RewardPage(content: [kCode, wallet]));
    });

    test('ne garde que les codes, sans lire la roue', () async {
      await cubit.load();
      expect(cubit.state, [kCode]);
      verifyNever(repository.getWheels);
    });

    for (final error in const [OfflineException(), NotFoundException()]) {
      test('${error.code} : rien à proposer', () async {
        when(() => repository.getRewards(any())).thenThrow(error);
        await cubit.load();
        expect(cubit.state, isEmpty);
      });
    }
  });
}
