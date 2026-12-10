import 'dart:async';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mock_analytics_backend.dart';

class _MockFlagBackend extends Mock implements FeatureFlagBackend {}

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
