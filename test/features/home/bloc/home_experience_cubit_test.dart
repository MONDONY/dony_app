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
  late StreamController<void> reloads;
  Object? stored;

  setUp(() {
    flags = _MockFlags();
    reloads = StreamController<void>.broadcast();
    addTearDown(reloads.close);
    when(() => flags.reloaded).thenAnswer((_) => reloads.stream);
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

  void flagAnswers(String? value) => when(
    () => flags.variant(kHomeExperienceFlag),
  ).thenAnswer((_) async => value);

  test('prend la variante du flag et la garde dans Hive', () async {
    flagAnswers('test');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
    expect(cubit.isResolved, isTrue);
    expect(stored, 'test');
  });

  test('garde aussi control reçu du flag', () async {
    flagAnswers('control');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
    expect(cubit.isResolved, isTrue);
    expect(stored, 'control');
  });

  test('le flag prime sur le groupe gardé (arrêt d urgence)', () async {
    stored = 'test';
    flagAnswers('control');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
    expect(stored, 'control');
  });

  test('n écrit pas Hive quand le groupe gardé est déjà le bon', () async {
    stored = 'test';
    flagAnswers('test');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
    verifyNever(() => box.put(HiveService.kHomeExperience, any()));
  });

  test(
    'flag muet : le groupe gardé sert de secours, le flag sera relu',
    () async {
      stored = 'test';
      flagAnswers(null);
      final cubit = build();

      await cubit.resolve();

      expect(cubit.state, HomeExperience.test);
      expect(cubit.isResolved, isFalse);

      flagAnswers('control');
      await cubit.resolve();

      expect(cubit.state, HomeExperience.control);
      expect(cubit.isResolved, isTrue);
    },
  );

  test('flag muet sans secours : reste control sans rien garder', () async {
    flagAnswers(null);
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
    expect(cubit.isResolved, isFalse);
    expect(stored, isNull);
  });

  test('ignore une variante inconnue et garde le secours', () async {
    stored = 'test';
    flagAnswers('autre');
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.test);
    expect(cubit.isResolved, isFalse);
    expect(stored, 'test');
  });

  test('ignore un secours illisible', () async {
    stored = 42;
    flagAnswers(null);
    final cubit = build();

    await cubit.resolve();

    expect(cubit.state, HomeExperience.control);
  });

  test('une fois le flag lu, ne relit plus rien pendant la session', () async {
    flagAnswers('test');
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

  group('connexion après l ouverture', () {
    test('groupe inconnu à l ouverture (visiteur anonyme) : relu au '
        'rechargement des flags, après la connexion', () async {
      flagAnswers(null);
      final cubit = build();
      await cubit.resolve();
      expect(cubit.isResolved, isFalse);
      expect(cubit.state, HomeExperience.control);

      // Connexion : le SDK recharge les flags pour le compte identifié.
      flagAnswers('test');
      reloads.add(null);
      await pumpEventQueue();

      expect(cubit.state, HomeExperience.test);
      expect(cubit.isResolved, isTrue);
      expect(stored, 'test');
    });

    test('groupe déjà connu : un rechargement ne le relit pas', () async {
      flagAnswers('test');
      final cubit = build();
      await cubit.resolve();

      flagAnswers('control');
      reloads.add(null);
      await pumpEventQueue();

      expect(cubit.state, HomeExperience.test);
      verify(() => flags.variant(kHomeExperienceFlag)).called(1);
    });

    test('déconnexion : reset revient à control, le compte suivant relit '
        'son groupe à sa connexion', () async {
      flagAnswers('test');
      final cubit = build();
      await cubit.resolve();

      cubit.reset();
      expect(cubit.state, HomeExperience.control);
      expect(cubit.isResolved, isFalse);

      flagAnswers('control');
      reloads.add(null);
      await pumpEventQueue();

      expect(cubit.state, HomeExperience.control);
      expect(cubit.isResolved, isTrue);
      verify(() => flags.variant(kHomeExperienceFlag)).called(2);
    });

    test('fermé : n écoute plus les rechargements', () async {
      flagAnswers(null);
      final cubit = build();
      await cubit.close();

      reloads.add(null);
      await pumpEventQueue();

      verifyNever(() => flags.variant(kHomeExperienceFlag));
    });
  });
}
