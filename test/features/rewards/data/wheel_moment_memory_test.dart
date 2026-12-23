import 'package:dony/features/rewards/data/datasources/wheel_moment_memory.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late WheelMomentMemory memory;
  final monday = DateTime(2026, 12, 21, 9);

  WheelMoment moment(String frequency, [String name = 'APP_OPEN']) =>
      WheelMoment(moment: name, content: 'NORMAL', frequency: frequency);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    memory = WheelMomentMemory();
  });

  test(
    'ouverture : jamais la première du compte, puis une par lancement',
    () async {
      expect(await memory.claimAppOpen('awa'), isFalse);
      expect(await memory.claimAppOpen('awa'), isFalse);

      final secondLaunch = WheelMomentMemory();
      expect(await secondLaunch.claimAppOpen('awa'), isTrue);
      expect(await secondLaunch.claimAppOpen('awa'), isFalse);
      // Un autre compte a sa propre première ouverture.
      expect(await WheelMomentMemory().claimAppOpen('moussa'), isFalse);
    },
  );

  test('visiteur : jamais', () async {
    expect(await memory.claimAppOpen(null), isFalse);
  });

  test('DAILY : un jour du calendrier, par compte et par moment', () async {
    expect(await memory.isDue('awa', moment('DAILY'), monday), isTrue);
    await memory.markShown('awa', 'APP_OPEN', monday);
    final evening = DateTime(2026, 12, 21, 23);
    expect(await memory.isDue('awa', moment('DAILY'), evening), isFalse);
    expect(
      await memory.isDue('awa', moment('DAILY'), DateTime(2026, 12, 22, 0, 5)),
      isTrue,
    );
    expect(await memory.isDue('moussa', moment('DAILY'), evening), isTrue);
    expect(
      await memory.isDue('awa', moment('DAILY', 'TRIP_PUBLISHED'), evening),
      isTrue,
    );
  });

  test('WEEKLY, ALWAYS, horloge reculée', () async {
    await memory.markShown('awa', 'APP_OPEN', monday);
    Future<bool> due(String frequency, DateTime now) =>
        memory.isDue('awa', moment(frequency), now);
    expect(await due('WEEKLY', DateTime(2026, 12, 27, 23)), isFalse);
    expect(await due('WEEKLY', DateTime(2026, 12, 28, 1)), isTrue);
    expect(await due('ALWAYS', monday), isTrue);
    expect(await due('WEEKLY', DateTime(2026, 12)), isTrue);
  });

  test('un colis accepté n\'ouvre la roue qu\'une fois', () async {
    final accepted = moment('ALWAYS', 'PARCEL_ACCEPTED');
    await memory.markShown('awa', 'PARCEL_ACCEPTED', monday, bidId: 'b0');
    expect(await memory.isDue('awa', accepted, monday, bidId: 'b0'), isFalse);
    expect(await memory.isDue('awa', accepted, monday, bidId: 'b1'), isTrue);
    for (var i = 1; i <= 100; i++) {
      await memory.markShown('awa', 'PARCEL_ACCEPTED', monday, bidId: 'b$i');
    }
    expect(await memory.isDue('awa', accepted, monday, bidId: 'b100'), isFalse);
    expect(await memory.isDue('awa', accepted, monday, bidId: 'b0'), isTrue);
  });

  test('stockage en panne : la roue se tait', () async {
    final broken = WheelMomentMemory(prefs: () => throw StateError('disque'));
    expect(await broken.claimAppOpen('awa'), isFalse);
    expect(await broken.isDue('awa', moment('ALWAYS'), monday), isFalse);
    await broken.markShown('awa', 'APP_OPEN', monday);
  });
}
