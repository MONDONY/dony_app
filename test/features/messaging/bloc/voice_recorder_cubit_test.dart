import 'dart:async';
import 'dart:typed_data';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_state.dart';
import 'package:dony/features/messaging/data/voice_limits.dart';
import 'package:dony/features/messaging/data/voice_recorder_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

/// Micro simulé : la durée écoulée et les interruptions du système sont pilotées
/// par le test.
class _FakeRecorder implements VoiceRecorderService {
  MicPermission permission = MicPermission.granted;
  bool startFails = false;
  VoiceRecording? next;
  final elapsedController = StreamController<Duration>.broadcast();
  final interruptedController = StreamController<void>.broadcast();
  int started = 0;
  int stopped = 0;
  int cancelled = 0;
  int disposed = 0;
  int settingsOpened = 0;

  @override
  Future<MicPermission> ensurePermission() async => permission;

  @override
  Future<void> start() async {
    if (startFails) throw StateError('micro pris');
    started++;
  }

  @override
  Stream<Duration> get elapsed => elapsedController.stream;

  @override
  Stream<void> get interrupted => interruptedController.stream;

  @override
  Future<VoiceRecording?> stop() async {
    stopped++;
    return next;
  }

  @override
  Future<void> cancel() async => cancelled++;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> dispose() async => disposed++;
}

/// Enregistrement du vocal (YADO-2249) : durée, abandon, permissions.
void main() {
  late _FakeRecorder recorder;
  late MockAnalyticsBackend backend;
  late VoiceRecorderCubit cubit;
  late List<VoiceRecorderState> seen;

  final bytes = Uint8List.fromList([1, 2, 3, 4]);

  setUp(() {
    recorder = _FakeRecorder();
    backend = MockAnalyticsBackend();
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    cubit = VoiceRecorderCubit(recorder, analytics);
    seen = [];
    cubit.stream.listen(seen.add);
  });

  tearDown(() async {
    await cubit.close();
    await recorder.elapsedController.close();
    await recorder.interruptedController.close();
  });

  List<String> loggedEvents() => verify(
    () => backend.capture(captureAny(), any()),
  ).captured.cast<String>();

  Future<void> startRecording() async {
    await cubit.start();
    await pumpEventQueue();
  }

  test(
    'start : micro autorisé → enregistrement à 0:00, mesure émise',
    () async {
      await startRecording();

      expect(cubit.state, const VoiceRecorderRecording(Duration.zero));
      expect(recorder.started, 1);
      expect(loggedEvents(), contains(AnalyticsEvents.chatVoiceRecordStarted));
    },
  );

  test('le chrono suit la durée écoulée', () async {
    await startRecording();

    recorder.elapsedController.add(const Duration(seconds: 12));
    await pumpEventQueue();

    expect(cubit.state, const VoiceRecorderRecording(Duration(seconds: 12)));
  });

  test('un second tap pendant l’enregistrement ne le relance pas', () async {
    await startRecording();

    await cubit.start();

    expect(recorder.started, 1);
  });

  group('permission du micro', () {
    test('refusée cette fois → signal puis retour au repos', () async {
      recorder.permission = MicPermission.denied;

      await cubit.start();
      await pumpEventQueue();

      expect(seen, [
        const VoiceRecorderFailed(VoiceRecorderProblem.permissionDenied),
        const VoiceRecorderIdle(),
      ]);
      expect(recorder.started, 0);
      expect(
        loggedEvents(),
        contains(AnalyticsEvents.chatVoicePermissionDenied),
      );
    });

    test('refusée pour de bon → signal distinct', () async {
      recorder.permission = MicPermission.permanentlyDenied;

      await cubit.start();
      await pumpEventQueue();

      expect(
        seen.first,
        const VoiceRecorderFailed(
          VoiceRecorderProblem.permissionPermanentlyDenied,
        ),
      );
      expect(cubit.state, const VoiceRecorderIdle());
    });

    test('micro indisponible (pris par un appel) → unavailable', () async {
      recorder.startFails = true;

      await cubit.start();
      await pumpEventQueue();

      expect(seen, [
        const VoiceRecorderFailed(VoiceRecorderProblem.unavailable),
        const VoiceRecorderIdle(),
      ]);
    });
  });

  group('envoi', () {
    test(
      'cinq secondes → Finished avec les octets et la durée, puis repos',
      () async {
        recorder.next = VoiceRecording(bytes, 5000);
        await startRecording();
        seen.clear();

        await cubit.send();
        await pumpEventQueue();

        expect(seen, [
          VoiceRecorderFinished(bytes, 5000),
          const VoiceRecorderIdle(),
        ]);
        expect(recorder.stopped, 1);
      },
    );

    test('moins d’une seconde → tooShort, rien n’est envoyé', () async {
      recorder.next = VoiceRecording(bytes, 600);
      await startRecording();
      seen.clear();

      await cubit.send();
      await pumpEventQueue();

      expect(seen, [
        const VoiceRecorderFailed(VoiceRecorderProblem.tooShort),
        const VoiceRecorderIdle(),
      ]);
      expect(
        loggedEvents(),
        contains(AnalyticsEvents.chatVoiceRecordCancelled),
      );
    });

    test('pile une seconde est accepté', () async {
      recorder.next = VoiceRecording(bytes, kVoiceMinDuration.inMilliseconds);
      await startRecording();
      seen.clear();

      await cubit.send();
      await pumpEventQueue();

      expect(seen.first, isA<VoiceRecorderFinished>());
    });

    test('rien de capté (fichier vide) → unavailable', () async {
      recorder.next = null;
      await startRecording();
      seen.clear();

      await cubit.send();
      await pumpEventQueue();

      expect(
        seen.first,
        const VoiceRecorderFailed(VoiceRecorderProblem.unavailable),
      );
    });

    test(
      'une durée mesurée un peu au-dessus de la limite est ramenée à 60 s',
      () async {
        recorder.next = VoiceRecording(bytes, 60180);
        await startRecording();
        seen.clear();

        await cubit.send();
        await pumpEventQueue();

        expect(
          (seen.first as VoiceRecorderFinished).durationMs,
          kVoiceMaxDuration.inMilliseconds,
        );
      },
    );

    test('sans enregistrement en cours, send est sans effet', () async {
      await cubit.send();
      await pumpEventQueue();

      expect(seen, isEmpty);
      expect(recorder.stopped, 0);
    });
  });

  group('durée maximale', () {
    test('à 1:00 l’enregistrement s’arrête seul et attend le choix', () async {
      recorder.next = VoiceRecording(bytes, 60050);
      await startRecording();

      recorder.elapsedController.add(kVoiceMaxDuration);
      await pumpEventQueue();

      expect(
        cubit.state,
        VoiceRecorderStopped(bytes, kVoiceMaxDuration.inMilliseconds),
      );
      expect(recorder.stopped, 1);
    });

    test(
      'puis « envoyer » le fait partir, « corbeille » l’abandonne',
      () async {
        recorder.next = VoiceRecording(bytes, 60000);
        await startRecording();
        recorder.elapsedController.add(kVoiceMaxDuration);
        await pumpEventQueue();
        seen.clear();

        await cubit.send();
        await pumpEventQueue();
        expect(seen, [
          VoiceRecorderFinished(bytes, 60000),
          const VoiceRecorderIdle(),
        ]);

        recorder.next = VoiceRecording(bytes, 60000);
        await startRecording();
        recorder.elapsedController.add(kVoiceMaxDuration);
        await pumpEventQueue();
        await cubit.cancel();
        expect(cubit.state, const VoiceRecorderIdle());
      },
    );

    test('rien de capté à l’arrêt automatique → unavailable', () async {
      recorder.next = null;
      await startRecording();
      seen.clear();

      recorder.elapsedController.add(kVoiceMaxDuration);
      await pumpEventQueue();

      expect(
        seen.first,
        const VoiceRecorderFailed(VoiceRecorderProblem.unavailable),
      );
    });
  });

  group('abandon', () {
    test('corbeille : le micro est coupé, rien n’est envoyé', () async {
      await startRecording();

      await cubit.cancel();

      expect(cubit.state, const VoiceRecorderIdle());
      expect(recorder.cancelled, 1);
      expect(seen.whereType<VoiceRecorderFinished>(), isEmpty);
    });

    test(
      'app passée en arrière-plan : abandonné, jamais envoyé à moitié',
      () async {
        await startRecording();
        recorder.elapsedController.add(const Duration(seconds: 8));
        await pumpEventQueue();

        await cubit.onAppPaused();

        expect(cubit.state, const VoiceRecorderIdle());
        expect(recorder.cancelled, 1);
        expect(seen.whereType<VoiceRecorderFinished>(), isEmpty);
        expect(
          loggedEvents(),
          contains(AnalyticsEvents.chatVoiceRecordCancelled),
        );
      },
    );

    test('arrière-plan au repos : sans effet', () async {
      await cubit.onAppPaused();

      expect(recorder.cancelled, 0);
      expect(seen, isEmpty);
    });

    test('appel entrant (micro repris par le système) : abandonné', () async {
      await startRecording();

      recorder.interruptedController.add(null);
      await pumpEventQueue();

      expect(cubit.state, const VoiceRecorderIdle());
      expect(recorder.cancelled, 1);
      expect(seen.whereType<VoiceRecorderFinished>(), isEmpty);
    });

    test('fermer l’écran pendant l’enregistrement coupe le micro', () async {
      await startRecording();

      await cubit.close();

      expect(recorder.cancelled, 1);
      expect(recorder.disposed, 1);
    });
  });
}
