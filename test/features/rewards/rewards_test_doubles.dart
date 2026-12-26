import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRewardsRepository extends Mock implements RewardsRepository {}

class SentEvent extends Equatable {
  const SentEvent(this.name, this.properties);

  final String name;
  final Map<String, Object> properties;

  @override
  List<Object?> get props => [name, properties];
}

/// Mesures envoyées, dans l'ordre.
class RecordingAnalytics extends Mock implements AnalyticsService {
  final List<SentEvent> events = [];

  Iterable<String> get names => events.map((e) => e.name);

  @override
  Future<void> logEvent(
    String eventName, {
    Map<String, Object>? properties,
  }) async => events.add(SentEvent(eventName, properties ?? const {}));
}

void registerRewardsFallbacks() {
  registerFallbackValue(WheelKind.normal);
  registerFallbackValue(RewardStatusFilter.toUse);
}

const kSegments = [
  WheelPrize.none(),
  WheelPrize.feeCode(20),
  WheelPrize.none(),
  WheelPrize.feeCode(50),
  WheelPrize.none(),
  WheelPrize.feeCode(20),
  WheelPrize.none(),
  WheelPrize.feeCode(80),
  WheelPrize.none(),
  WheelPrize.feeCode(100),
];

const kGoldSegments = [
  WheelPrize.none(),
  WheelPrize.wallet(1, 'EUR'),
  WheelPrize.feeCode(80),
  WheelPrize.none(),
  WheelPrize.wallet(2, 'EUR'),
  WheelPrize.feeCode(100),
  WheelPrize.none(),
  WheelPrize.wallet(1, 'EUR'),
  WheelPrize.feeCode(80),
  WheelPrize.wallet(5, 'EUR'),
];

final kServerTime = DateTime.utc(2026, 12, 23, 10);

const kReady = Wheel(
  status: WheelStatus.ready,
  chancesLeft: 3,
  chancesTotal: 3,
  segments: kSegments,
);

Wheel waiting({List<WheelObjective> objectives = const []}) => Wheel(
  status: WheelStatus.waiting,
  chancesTotal: 3,
  nextAt: DateTime.utc(2026, 12, 23, 15),
  segments: kSegments,
  objectives: objectives,
);

const kGoldLocked = Wheel(status: WheelStatus.locked);
const kGoldReady = Wheel(
  status: WheelStatus.ready,
  chancesLeft: 3,
  chancesTotal: 3,
  segments: kGoldSegments,
);

WheelsOverview overviewOf({
  Wheel normal = kReady,
  Wheel gold = kGoldLocked,
  int rewardsToUse = 0,
  bool reminderEnabled = false,
}) => WheelsOverview(
  serverTime: kServerTime,
  normal: normal,
  gold: gold,
  rewardsToUse: rewardsToUse,
  reminderEnabled: reminderEnabled,
);

const kRules = WheelRules(
  chances: 3,
  cooldownMinutes: 300,
  monthlyWinCap: 2,
  minAge: 18,
  codeValidityDays: 14,
  chancesExpiryDays: 30,
  minimumFeeAmount: 1,
  minimumFeeCurrency: 'EUR',
  odds: [
    WheelOdds(prize: WheelPrize.feeCode(100), probabilityBp: 200),
    WheelOdds(prize: WheelPrize.feeCode(80), probabilityBp: 650),
    WheelOdds(prize: WheelPrize.none(), probabilityBp: 9150),
  ],
);

final kWin80 = WheelSpin(
  segmentIndex: 7,
  won: true,
  prize: const WheelPrize.feeCode(80),
  code: 'ROUE-AISS-7K2F',
  expiresAt: DateTime.utc(2027, 1, 6, 10),
  wheel: waiting(),
);

WheelSpin lostWith(Wheel wheel) => WheelSpin(
  segmentIndex: 2,
  won: false,
  prize: const WheelPrize.none(),
  wheel: wheel,
);

final kCode = Reward(
  id: 'r1',
  type: RewardType.feeCode,
  origin: RewardOrigin.wheel,
  code: 'ROUE-AISS7K',
  percent: 80,
  obtainedAt: kServerTime,
  expiresAt: DateTime.utc(2027, 6, 22, 10),
);

/// Écran étroit de référence (360 dp).
void useSmallPhone(WidgetTester tester, {Size size = const Size(360, 640)}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
