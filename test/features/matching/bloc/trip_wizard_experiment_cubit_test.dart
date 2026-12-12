import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/matching/bloc/trip_wizard_experiment_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockFlags extends Mock implements FeatureFlagsService {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockFlags flags;
  late _MockAnalytics analytics;
  late MockHiveService hive;
  late MockBox box;
  late StreamController<void> reloads;
  Object? stored;

  setUp(() {
    flags = _MockFlags();
    analytics = _MockAnalytics();
    reloads = StreamController<void>.broadcast();
    addTearDown(reloads.close);
    when(() => flags.reloaded).thenAnswer((_) => reloads.stream);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    hive = MockHiveService();
    box = MockBox();
    stored = null;
    when(() => hive.userPrefs).thenReturn(box);
    when(
      () => box.get(HiveService.kTripWizardExperiment),
    ).thenAnswer((_) => stored);
    when(() => box.put(HiveService.kTripWizardExperiment, any())).thenAnswer((
      invocation,
    ) async {
      stored = invocation.positionalArguments[1];
    });
    when(() => box.delete(HiveService.kTripWizardExperiment)).thenAnswer((
      _,
    ) async {
      stored = null;
    });
  });

  TripWizardExperimentCubit build() =>
      TripWizardExperimentCubit(flags, hive, analytics: analytics);

  void flagAnswers(String? value) =>
      when(() => flags.variant(kTripWizardFlag)).thenAnswer((_) async => value);

  test('le drapeau porte le bon nom', () {
    expect(kTripWizardFlag, 'creation-trajet-etapes');
  });

  test('commence en control, non résolu', () {
    final cubit = build();

    expect(cubit.state.useWizard, isFalse);
    expect(cubit.isResolved, isFalse);
  });

  test('variant test enables wizard', () async {
    flagAnswers('test');
    final cubit = build();

    await cubit.load();

    expect(cubit.state.useWizard, isTrue);
    expect(cubit.isResolved, isTrue);
    // Hive n'est écrit qu'au gel (première ouverture de `/trips/create`).
    expect(stored, isNull);
    expect(cubit.freeze(), isTrue);
    expect(stored, 'test');
  });

  test('variant control disables wizard', () async {
    flagAnswers('control');
    final cubit = build();

    await cubit.load();

    expect(cubit.state.useWizard, isFalse);
    expect(cubit.isResolved, isTrue);
    expect(cubit.freeze(), isFalse);
    expect(stored, 'control');
  });

  test('missing or boolean flag stays control', () async {
    flagAnswers(null);
    final cubit = build();

    await cubit.load();

    expect(cubit.state.useWizard, isFalse);
    expect(cubit.isResolved, isFalse);
    verifyNever(() => box.put(any<dynamic>(), any<dynamic>()));
  });

  test('variante inconnue : control', () async {
    flagAnswers('autre');
    final cubit = build();

    await cubit.load();

    expect(cubit.state.useWizard, isFalse);
    expect(cubit.isResolved, isFalse);
  });

  test('cached value used before flags load', () async {
    stored = 'test';
    final completer = Completer<String?>();
    when(
      () => flags.variant(kTripWizardFlag),
    ).thenAnswer((_) => completer.future);
    final cubit = build();

    final loading = cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.useWizard, isTrue);
    expect(cubit.isResolved, isFalse);

    completer.complete(null);
    await loading;
    expect(cubit.state.useWizard, isTrue);
  });

  test('le flag prime sur le groupe gardé (arrêt d urgence)', () async {
    stored = 'test';
    flagAnswers('control');
    final cubit = build();

    await cubit.load();

    expect(cubit.state.useWizard, isFalse);
    cubit.freeze();
    expect(stored, 'control');
  });

  test('ne réécrit pas Hive quand la valeur est la même', () async {
    stored = 'test';
    flagAnswers('test');
    final cubit = build();

    await cubit.load();
    cubit.freeze();

    verifyNever(() => box.put(any<dynamic>(), any<dynamic>()));
  });

  test('load est sans effet une fois gelé', () async {
    flagAnswers('test');
    final cubit = build();

    await cubit.load();
    cubit.freeze();
    await cubit.load();

    verify(() => flags.variant(kTripWizardFlag)).called(1);
  });

  test('deux load simultanés partagent la même lecture', () async {
    flagAnswers('test');
    final cubit = build();

    await Future.wait([cubit.load(), cubit.load()]);

    verify(() => flags.variant(kTripWizardFlag)).called(1);
  });

  test('émet trip_wizard_variant_assigned une seule fois, au gel', () async {
    flagAnswers('test');
    final cubit = build();

    await cubit.load();
    await cubit.load();
    verifyNever(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    );
    cubit.freeze();
    cubit.freeze();

    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripWizardVariantAssigned,
        properties: {'variant': 'test'},
      ),
    ).called(1);
  });

  test('émet control aussi, rien sans réponse du flag', () async {
    flagAnswers('control');
    final cubit = build();
    await cubit.load();
    cubit.freeze();
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripWizardVariantAssigned,
        properties: {'variant': 'control'},
      ),
    ).called(1);

    flagAnswers(null);
    final other = build();
    await other.load();
    expect(other.freeze(), isFalse);
    expect(other.isFrozen, isFalse);
    verifyNoMoreInteractions(analytics);
  });

  test('fonctionne sans analytics', () async {
    flagAnswers('test');
    final cubit = TripWizardExperimentCubit(flags, hive);

    await cubit.load();

    expect(cubit.state.useWizard, isTrue);
  });

  test('relit le flag au rechargement tant que non résolu', () async {
    flagAnswers(null);
    final cubit = build();
    await cubit.load();
    expect(cubit.state.useWizard, isFalse);

    flagAnswers('test');
    reloads.add(null);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.useWizard, isTrue);
    expect(cubit.isResolved, isTrue);
  });

  test('ne relit pas le flag au rechargement une fois gelé', () async {
    flagAnswers('test');
    final cubit = build();
    await cubit.load();
    cubit.freeze();

    reloads.add(null);
    await Future<void>.delayed(Duration.zero);

    verify(() => flags.variant(kTripWizardFlag)).called(1);
  });

  test('reset clears cache', () async {
    flagAnswers('test');
    final cubit = build();
    await cubit.load();
    cubit.freeze();

    await cubit.reset();

    expect(cubit.state.useWizard, isFalse);
    expect(cubit.isResolved, isFalse);
    expect(cubit.isFrozen, isFalse);
    expect(stored, isNull);

    // Le compte suivant relit, gèle et mesure de nouveau.
    flagAnswers('control');
    await cubit.load();
    cubit.freeze();
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripWizardVariantAssigned,
        properties: {'variant': 'control'},
      ),
    ).called(1);
  });

  test(
    'variante anonyme puis rechargement après identification : la nouvelle '
    'variante est prise, gelée à la première ouverture, mesurée une fois',
    () async {
      flagAnswers('control'); // visiteur anonyme
      final cubit = build();
      await cubit.load();
      expect(cubit.state.useWizard, isFalse);
      expect(stored, isNull);

      flagAnswers('test'); // compte identifié
      reloads.add(null);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.useWizard, isTrue);

      expect(cubit.freeze(), isTrue);
      expect(cubit.isFrozen, isTrue);
      expect(stored, 'test');

      // Gelé : un nouveau rechargement ne change plus rien.
      flagAnswers('control');
      reloads.add(null);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.useWizard, isTrue);
      expect(cubit.freeze(), isTrue);

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripWizardVariantAssigned,
          properties: {'variant': 'test'},
        ),
      ).called(1);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripWizardVariantAssigned,
          properties: {'variant': 'control'},
        ),
      );
    },
  );

  test('sans réponse du flag, le gel attend : le secours sert, rien n est '
      'mesuré, la variante arrivée ensuite est gelée', () async {
    stored = 'test';
    flagAnswers(null);
    final cubit = build();
    await cubit.load();
    expect(cubit.freeze(), isTrue); // secours Hive
    expect(cubit.isFrozen, isFalse);
    verifyNever(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    );

    flagAnswers('control');
    reloads.add(null);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.freeze(), isFalse);
    expect(cubit.isFrozen, isTrue);
    expect(stored, 'control');
  });

  test('close annule l écoute et ignore une lecture tardive', () async {
    final completer = Completer<String?>();
    when(
      () => flags.variant(kTripWizardFlag),
    ).thenAnswer((_) => completer.future);
    final cubit = build();
    final loading = cubit.load();
    await cubit.close();

    completer.complete('test');
    await loading;

    expect(cubit.state.useWizard, isFalse);
  });
}
