import 'dart:async';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockFlags extends Mock implements FeatureFlagsService {}

void main() {
  late _MockFlags flags;
  late MockHiveService hive;
  late MockBox box;
  Object? stored;

  setUp(() {
    flags = _MockFlags();
    hive = MockHiveService();
    box = MockBox();
    stored = null;
    when(() => hive.userPrefs).thenReturn(box);
    when(() => box.get(HiveService.kHomeExperience)).thenAnswer((_) => stored);
    when(() => box.put(HiveService.kHomeExperience, any())).thenAnswer((
      invocation,
    ) async {
      stored = invocation.positionalArguments[1];
    });
  });

  HomeExperienceCubit build() => HomeExperienceCubit(flags, hive);

  test('commence en control, non résolu', () {
    final cubit = build();

    expect(cubit.state, HomeExperience.control);
    expect(cubit.isResolved, isFalse);
  });

  test('prend la variante du flag et la garde dans Hive', () async {
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => 'test');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
    expect(cubit.isResolved, isTrue);
    expect(stored, 'test');
  });

  test('garde aussi control reçu du flag', () async {
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => 'control');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
    expect(cubit.isResolved, isTrue);
    expect(stored, 'control');
  });

  test('relit le groupe gardé sans interroger le flag', () async {
    stored = 'test';
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
    verifyNever(() => flags.variant(any()));
  });

  test('sans variante, reste control sans rien garder et réessaie', () async {
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => null);
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
    expect(cubit.isResolved, isFalse);
    expect(stored, isNull);

    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => 'test');
    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
  });

  test('ignore une variante inconnue', () async {
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => 'autre');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
    expect(cubit.isResolved, isFalse);
    expect(stored, isNull);
  });

  test('ignore une valeur gardée illisible et relit le flag', () async {
    stored = 42;
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => 'test');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
  });

  test('une fois résolu, ne relit plus rien', () async {
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) async => 'test');
    final cubit = build();
    await cubit.resolve();

    await cubit.resolve();

    verify(() => flags.variant(kHomeExperienceFlag)).called(1);
  });

  test('deux appels simultanés partagent la même lecture', () async {
    final answer = Completer<String?>();
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) => answer.future);
    final cubit = build();

    final first = cubit.resolve();
    final second = cubit.resolve();
    answer.complete('test');
    await Future.wait([first, second]);

    verify(() => flags.variant(kHomeExperienceFlag)).called(1);
    expect(cubit.state, HomeExperience.test);
  });

  test('n émet plus après la fermeture', () async {
    final answer = Completer<String?>();
    when(
      () => flags.variant(kHomeExperienceFlag),
    ).thenAnswer((_) => answer.future);
    final cubit = build();

    final pending = cubit.resolve();
    await cubit.close();
    answer.complete('test');
    await pending;

    expect(cubit.isResolved, isTrue);
    expect(cubit.state, HomeExperience.control);
  });
}
