import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Lecture d'un message vocal, isolée du plugin pour les tests.
abstract interface class VoicePlayer {
  /// Position de lecture, émise régulièrement pendant la lecture.
  Stream<Duration> get position;

  /// Émis quand la lecture arrive à la fin.
  Stream<void> get completed;

  /// Joue [bytes] (M4A) depuis le début.
  Future<void> play(Uint8List bytes);

  Future<void> pause();

  Future<void> resume();

  /// Arrête la lecture (position remise à zéro).
  Future<void> stop();

  Future<void> dispose();
}

/// Type MIME des vocaux (AAC dans un conteneur M4A, voir `VoiceLimits`).
///
/// Obligatoire sur iOS : `audioplayers` y écrit les octets dans un fichier
/// temporaire sans extension, et AVPlayer ne sait pas en reconnaître le
/// format sans ce type (« Failed to set playerItem », FLUTTER-1MS).
const kVoiceMimeType = 'audio/mp4';

/// Implémentation `audioplayers` : le vocal se joue depuis la mémoire
/// (`BytesSource`), le fichier temporaire éventuel étant géré par le plugin.
class AudioplayersVoicePlayer implements VoicePlayer {
  AudioplayersVoicePlayer({AudioPlayer? player})
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<Duration> get position => _player.onPositionChanged;

  @override
  Stream<void> get completed => _player.onPlayerComplete;

  @override
  Future<void> play(Uint8List bytes) =>
      _player.play(BytesSource(bytes, mimeType: kVoiceMimeType));

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}
