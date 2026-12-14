import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_state.dart';
import 'package:dony/features/messaging/data/chat_voice_cache.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/voice_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockRepo extends Mock implements ConversationRepository {}

/// Lecteur simulé : position et fin de lecture pilotées par le test.
class _FakePlayer implements VoicePlayer {
  final positionController = StreamController<Duration>.broadcast();
  final completedController = StreamController<void>.broadcast();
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
}

DioException _http(int status) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response<dynamic>(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
  ),
);

/// Lecture des vocaux (YADO-2249) : un seul à la fois, expiré, échec.
void main() {
  late _MockRepo repo;
  late _FakePlayer player;
  late MockAnalyticsBackend backend;
  late VoicePlaybackCubit cubit;

  final a = Uint8List.fromList([1, 2, 3]);
  final b = Uint8List.fromList([4, 5, 6]);

  setUp(() {
    repo = _MockRepo();
    player = _FakePlayer();
    backend = MockAnalyticsBackend();
    final analytics = makeEnabledAnalytics(backend)..onConfigured();
    cubit = VoicePlaybackCubit(player, ChatVoiceCache(repo), analytics);
    when(() => repo.fetchVoice('c1', 'a')).thenAnswer((_) async => a);
    when(() => repo.fetchVoice('c1', 'b')).thenAnswer((_) async => b);
  });

  tearDown(() async {
    await cubit.close();
    await player.positionController.close();
    await player.completedController.close();
  });

  Future<void> tap(String id) =>
      cubit.toggle(conversationId: 'c1', messageId: id);

  test('un tap télécharge le vocal, le joue et mesure la lecture', () async {
    await tap('a');

    expect(player.played, [a]);
    expect(cubit.state.status, VoicePlaybackStatus.playing);
    expect(cubit.state.messageId, 'a');
    expect(cubit.state.isPlaying('a'), isTrue);
    verify(
      () => backend.capture(AnalyticsEvents.chatVoicePlayed, any()),
    ).called(1);
  });

  test('la position suit le lecteur, puis la fin remet au repos', () async {
    await tap('a');

    player.positionController.add(const Duration(seconds: 3));
    await pumpEventQueue();
    expect(cubit.state.position, const Duration(seconds: 3));

    player.completedController.add(null);
    await pumpEventQueue();
    expect(cubit.state.status, VoicePlaybackStatus.idle);
    expect(cubit.state.messageId, isNull);
    expect(cubit.state.position, Duration.zero);
  });

  test('toucher le vocal courant le met en pause, puis le reprend', () async {
    await tap('a');

    await tap('a');
    expect(cubit.state.status, VoicePlaybackStatus.paused);
    expect(cubit.state.isCurrent('a'), isTrue);
    expect(player.paused, 1);

    await tap('a');
    expect(cubit.state.status, VoicePlaybackStatus.playing);
    expect(player.resumed, 1);
    // Une pause n'est pas une nouvelle lecture.
    verify(
      () => backend.capture(AnalyticsEvents.chatVoicePlayed, any()),
    ).called(1);
  });

  test('un second vocal arrête le premier : un seul à la fois', () async {
    await tap('a');

    await tap('b');

    expect(player.stopped, 1);
    expect(player.played, [a, b]);
    expect(cubit.state.messageId, 'b');
    expect(cubit.state.isPlaying('a'), isFalse);
    expect(cubit.state.isPlaying('b'), isTrue);
  });

  test('un vocal touché pendant le chargement d’un autre l’emporte', () async {
    final slow = Completer<Uint8List>();
    when(() => repo.fetchVoice('c1', 'a')).thenAnswer((_) => slow.future);
    final first = tap('a');
    await pumpEventQueue();
    expect(cubit.state.isLoading('a'), isTrue);

    await tap('b');
    slow.complete(a);
    await first;

    expect(player.played, [b]);
    expect(cubit.state.messageId, 'b');
  });

  test('un second tap pendant le chargement est ignoré', () async {
    final slow = Completer<Uint8List>();
    when(() => repo.fetchVoice('c1', 'a')).thenAnswer((_) => slow.future);
    final first = tap('a');
    await pumpEventQueue();

    await tap('a');
    slow.complete(a);
    await first;

    verify(() => repo.fetchVoice('c1', 'a')).called(1);
    expect(player.played, [a]);
  });

  test(
    '410 : le vocal est noté expiré, rien ne joue, plus de requête',
    () async {
      when(
        () => repo.fetchVoice('c1', 'a'),
      ).thenAnswer((_) async => throw _http(410));

      await tap('a');

      expect(cubit.state.expiredIds, {'a'});
      expect(cubit.state.status, VoicePlaybackStatus.idle);
      expect(player.played, isEmpty);

      await tap('a');
      verify(() => repo.fetchVoice('c1', 'a')).called(1);
    },
  );

  test('échec réseau : failedId posé, un nouveau tap réessaie', () async {
    var calls = 0;
    when(() => repo.fetchVoice('c1', 'a')).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw _http(500);
      return a;
    });

    await tap('a');
    expect(cubit.state.failedId, 'a');
    expect(cubit.state.messageId, isNull);
    expect(cubit.state.expiredIds, isEmpty);

    await tap('a');
    expect(cubit.state.failedId, isNull);
    expect(cubit.state.isPlaying('a'), isTrue);
  });

  test('un corps vide est un échec, pas un vocal', () async {
    when(
      () => repo.fetchVoice('c1', 'a'),
    ).thenAnswer((_) async => Uint8List(0));

    await tap('a');

    expect(cubit.state.failedId, 'a');
    expect(player.played, isEmpty);
  });

  test('un lecteur qui refuse le fichier : échec réessayable', () async {
    player.playFails = true;

    await tap('a');

    expect(cubit.state.failedId, 'a');
    expect(cubit.state.status, VoicePlaybackStatus.idle);
  });

  test('stop (arrière-plan, fermeture de l’écran) coupe la lecture', () async {
    await tap('a');

    await cubit.stop();

    expect(cubit.state.status, VoicePlaybackStatus.idle);
    expect(cubit.state.messageId, isNull);
    expect(player.stopped, 1);

    await cubit.stop(); // au repos : sans effet
    expect(player.stopped, 1);
  });

  test('un vocal déjà téléchargé n’est pas redemandé au serveur', () async {
    await tap('a');
    player.completedController.add(null);
    await pumpEventQueue();

    await tap('a');

    verify(() => repo.fetchVoice('c1', 'a')).called(1);
    expect(player.played, [a, a]);
  });

  test('fermer le cubit libère le lecteur', () async {
    await cubit.close();

    expect(player.disposed, 1);
  });
}
