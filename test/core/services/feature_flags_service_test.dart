import 'dart:async';

import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_analytics_backend.dart';

class _MockFlagBackend extends Mock implements FeatureFlagBackend {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockFlagBackend flags;
  late MockAnalyticsBackend backend;

  setUp(() {
    flags = _MockFlagBackend();
    backend = MockAnalyticsBackend();
  });

  Future<FeatureFlagsService> enabledService({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final analytics = makeEnabledAnalytics(backend);
    await analytics.onConfigured();
    return FeatureFlagsService(analytics, backend: flags, timeout: timeout);
  }

  group('enabled (interrupteur)', () {
    test(
      'true pour un booléen vrai ou une variante autre que control',
      () async {
        final service = await enabledService();
        when(() => flags.flag('k')).thenAnswer((_) async => true);
        expect(await service.enabled('k'), isTrue);
        when(() => flags.flag('k')).thenAnswer((_) async => 'test');
        expect(await service.enabled('k'), isTrue);
      },
    );

    test('false pour faux, control, vide, absent ou autre type', () async {
      final service = await enabledService();
      for (final value in <Object?>[false, 'control', '', null, 3]) {
        when(() => flags.flag('k')).thenAnswer((_) async => value);
        expect(await service.enabled('k'), isFalse, reason: '$value');
      }
    });

    test('false sur erreur ou délai dépassé', () async {
      final service = await enabledService(
        timeout: const Duration(milliseconds: 10),
      );
      when(() => flags.flag('k')).thenThrow(PlatformException(code: 'x'));
      expect(await service.enabled('k'), isFalse);
      when(
        () => flags.flag('k'),
      ).thenAnswer((_) => Completer<Object?>().future);
      expect(await service.enabled('k'), isFalse);
    });

    test('réponse arrivée après le délai : rendue à onLate', () async {
      final service = await enabledService(
        timeout: const Duration(milliseconds: 10),
      );
      final slow = Completer<Object?>();
      final late = <bool>[];
      when(() => flags.flag('k')).thenAnswer((_) => slow.future);

      expect(await service.enabled('k', onLate: late.add), isFalse);
      expect(late, isEmpty);
      slow.complete(true);
      await pumpEventQueue();

      expect(late, [true]);
    });

    test('réponse à temps ou erreur tardive : onLate jamais appelé', () async {
      final service = await enabledService(
        timeout: const Duration(milliseconds: 10),
      );
      final late = <bool>[];
      when(() => flags.flag('k')).thenAnswer((_) async => true);
      expect(await service.enabled('k', onLate: late.add), isTrue);

      final slow = Completer<Object?>();
      when(() => flags.flag('k')).thenAnswer((_) => slow.future);
      expect(await service.enabled('k', onLate: late.add), isFalse);
      slow.completeError(PlatformException(code: 'x'));
      await pumpEventQueue();

      expect(late, isEmpty);
    });

    test('consentement retiré avant la réponse tardive : ignorée', () async {
      final analytics = _MockAnalytics();
      var granted = true;
      when(() => analytics.isEnabled).thenAnswer((_) => granted);
      final service = FeatureFlagsService(
        analytics,
        backend: flags,
        timeout: const Duration(milliseconds: 10),
      );
      final slow = Completer<Object?>();
      final late = <bool>[];
      when(() => flags.flag('k')).thenAnswer((_) => slow.future);

      expect(await service.enabled('k', onLate: late.add), isFalse);
      granted = false;
      slow.complete(true);
      await pumpEventQueue();

      expect(late, isEmpty);
    });

    test('false sans mesure active : le flag n’est pas lu', () async {
      final analytics = makeDisabledAnalytics(backend);
      await analytics.onConfigured();
      final service = FeatureFlagsService(analytics, backend: flags);

      expect(await service.enabled('k'), isFalse);
      verifyNever(() => flags.flag(any()));
    });
  });

  test('rend la variante reçue du flag', () async {
    when(() => flags.flag('k')).thenAnswer((_) async => 'test');
    final service = await enabledService();

    expect(await service.variant('k'), 'test');
  });

  test('ne lit pas le flag sans mesure active', () async {
    final analytics = makeDisabledAnalytics(backend);
    await analytics.onConfigured();
    final service = FeatureFlagsService(analytics, backend: flags);

    expect(await service.variant('k'), isNull);
    verifyNever(() => flags.flag(any()));
  });

  test('ne lit pas le flag quand PostHog n est pas configuré', () async {
    final service = FeatureFlagsService(
      makeEnabledAnalytics(backend),
      backend: flags,
    );

    expect(await service.variant('k'), isNull);
    verifyNever(() => flags.flag(any()));
  });

  for (final value in <Object?>[null, false, true, '', 3]) {
    test('rend null pour une valeur sans variante ($value)', () async {
      when(() => flags.flag('k')).thenAnswer((_) async => value);
      final service = await enabledService();

      expect(await service.variant('k'), isNull);
    });
  }

  test('rend null quand le SDK échoue', () async {
    when(() => flags.flag('k')).thenThrow(PlatformException(code: 'x'));
    final service = await enabledService();

    expect(await service.variant('k'), isNull);
  });

  test('rend null quand le flag répond trop tard', () async {
    final never = Completer<Object?>();
    when(() => flags.flag('k')).thenAnswer((_) => never.future);
    final service = await enabledService(
      timeout: const Duration(milliseconds: 10),
    );

    expect(await service.variant('k'), isNull);
  });

  group('PosthogFlagBackend', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('posthog_flutter');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('relaie la lecture au SDK PostHog', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'getFeatureFlag' ? 'test' : null;
      });

      final value = await const PosthogFlagBackend().flag('k');

      expect(value, 'test');
      expect(calls.single.method, 'getFeatureFlag');
    });
  });

  test('notifyReloaded prévient les abonnés de reloaded', () async {
    final service = await enabledService();
    final seen = <void>[];
    final sub = service.reloaded.listen(seen.add);
    addTearDown(sub.cancel);

    service
      ..notifyReloaded()
      ..notifyReloaded();
    await pumpEventQueue();

    expect(seen, hasLength(2));
  });
}
