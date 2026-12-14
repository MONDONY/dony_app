import 'dart:async';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/features/messaging/bloc/voice_flag/voice_messages_flag_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockFlagBackend extends Mock implements FeatureFlagBackend {}

/// Drapeau PostHog `messages-vocaux` (YADO-2249) : éteint par défaut, relu à
/// chaque rechargement des flags.
void main() {
  late _MockFlagBackend flags;
  late FeatureFlagsService service;
  late VoiceMessagesFlagCubit cubit;

  setUp(() async {
    flags = _MockFlagBackend();
    final analytics = makeEnabledAnalytics(MockAnalyticsBackend());
    await analytics.onConfigured();
    service = FeatureFlagsService(analytics, backend: flags);
  });

  tearDown(() => cubit.close());

  test('le drapeau lu s’appelle messages-vocaux', () async {
    when(() => flags.flag(any())).thenAnswer((_) async => true);

    cubit = VoiceMessagesFlagCubit(service);
    await pumpEventQueue();

    expect(kVoiceMessagesFlag, 'messages-vocaux');
    verify(() => flags.flag('messages-vocaux')).called(1);
  });

  test('éteint tant que la réponse n’est pas arrivée, puis allumé', () async {
    when(() => flags.flag(kVoiceMessagesFlag)).thenAnswer((_) async => true);

    cubit = VoiceMessagesFlagCubit(service);
    expect(cubit.state, isFalse);

    await pumpEventQueue();
    expect(cubit.state, isTrue);
  });

  test('flag absent, éteint ou en erreur : le micro reste caché', () async {
    when(() => flags.flag(kVoiceMessagesFlag)).thenAnswer((_) async => null);
    cubit = VoiceMessagesFlagCubit(service);
    await pumpEventQueue();
    expect(cubit.state, isFalse);

    when(() => flags.flag(kVoiceMessagesFlag)).thenThrow(StateError('sdk'));
    await cubit.load();
    expect(cubit.state, isFalse);
  });

  test('un rechargement des flags relit la valeur (arrêt d’urgence)', () async {
    var value = true;
    when(() => flags.flag(kVoiceMessagesFlag)).thenAnswer((_) async => value);
    cubit = VoiceMessagesFlagCubit(service);
    await pumpEventQueue();
    expect(cubit.state, isTrue);

    value = false;
    service.notifyReloaded();
    await pumpEventQueue();

    expect(cubit.state, isFalse);
  });

  test('fermé avant la réponse : rien n’est émis, aucune erreur', () async {
    final slow = Completer<Object?>();
    when(() => flags.flag(kVoiceMessagesFlag)).thenAnswer((_) => slow.future);
    cubit = VoiceMessagesFlagCubit(service);

    await cubit.close();
    slow.complete(true);
    await pumpEventQueue();

    expect(cubit.isClosed, isTrue);
  });
}
