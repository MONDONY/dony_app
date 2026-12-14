import 'dart:async';
import 'dart:typed_data';

import 'package:dony/features/messaging/data/voice_player.dart';
import 'package:dony/features/messaging/data/voice_recorder_service.dart';

/// Micro simulé : la durée écoulée et les interruptions du système sont pilotées
/// par le test.
class FakeVoiceRecorder implements VoiceRecorderService {
  MicPermission permission = MicPermission.granted;
  bool startFails = false;
  VoiceRecording? next;
  final elapsedController = StreamController<Duration>.broadcast(sync: true);
  final interruptedController = StreamController<void>.broadcast(sync: true);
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

  Future<void> close() async {
    await elapsedController.close();
    await interruptedController.close();
  }
}

/// Lecteur simulé : position et fin de lecture pilotées par le test.
class FakeVoicePlayer implements VoicePlayer {
  final positionController = StreamController<Duration>.broadcast(sync: true);
  final completedController = StreamController<void>.broadcast(sync: true);
  final played = <Uint8List>[];
  int paused = 0;
  int resumed = 0;
  int stopped = 0;
  int disposed = 0;
  bool playFails = false;

  @override
  Stream<Duration> get position => positionController.stream;

  @override
  Stream<void> get completed => completedController.stream;

  @override
  Future<void> play(Uint8List bytes) async {
    if (playFails) throw StateError('format illisible');
    played.add(bytes);
  }

  @override
  Future<void> pause() async => paused++;

  @override
  Future<void> resume() async => resumed++;

  @override
  Future<void> stop() async => stopped++;

  @override
  Future<void> dispose() async => disposed++;

  Future<void> close() async {
    await positionController.close();
    await completedController.close();
  }
}
