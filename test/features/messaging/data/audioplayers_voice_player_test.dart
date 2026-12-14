import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:dony/features/messaging/data/voice_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAudioPlayer extends Mock implements AudioPlayer {}

/// Enveloppe `audioplayers` des vocaux (YADO-2249) : lecture depuis la mémoire,
/// sans fichier sur le disque.
void main() {
  late _MockAudioPlayer inner;
  late AudioplayersVoicePlayer player;

  setUpAll(() => registerFallbackValue(BytesSource(Uint8List(0))));

  setUp(() {
    inner = _MockAudioPlayer();
    player = AudioplayersVoicePlayer(player: inner);
    when(() => inner.play(any())).thenAnswer((_) async {});
    when(() => inner.pause()).thenAnswer((_) async {});
    when(() => inner.resume()).thenAnswer((_) async {});
    when(() => inner.stop()).thenAnswer((_) async {});
    when(() => inner.dispose()).thenAnswer((_) async {});
  });

  test('play joue les octets depuis la mémoire (BytesSource)', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);

    await player.play(bytes);

    final source = verify(() => inner.play(captureAny())).captured.single;
    expect(source, isA<BytesSource>());
    expect((source as BytesSource).bytes, bytes);
    // Sans type MIME, AVPlayer refuse le fichier temporaire sans extension
    // que le plugin écrit sur iOS (FLUTTER-1MS).
    expect(source.mimeType, 'audio/mp4');
  });

  test('pause, reprise, arrêt et libération sont relayés', () async {
    await player.pause();
    await player.resume();
    await player.stop();
    await player.dispose();

    verify(() => inner.pause()).called(1);
    verify(() => inner.resume()).called(1);
    verify(() => inner.stop()).called(1);
    verify(() => inner.dispose()).called(1);
  });

  test('position et fin de lecture suivent les flux du plugin', () async {
    final positions = StreamController<Duration>();
    final completions = StreamController<void>();
    when(() => inner.onPositionChanged).thenAnswer((_) => positions.stream);
    when(() => inner.onPlayerComplete).thenAnswer((_) => completions.stream);

    final seen = <Duration>[];
    var done = 0;
    final subPosition = player.position.listen(seen.add);
    final subCompleted = player.completed.listen((_) => done++);
    positions.add(const Duration(seconds: 2));
    completions.add(null);
    await pumpEventQueue();

    expect(seen, [const Duration(seconds: 2)]);
    expect(done, 1);
    await subPosition.cancel();
    await subCompleted.cancel();
    await positions.close();
    await completions.close();
  });
}
