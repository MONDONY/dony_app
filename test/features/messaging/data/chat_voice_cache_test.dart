import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/features/messaging/data/chat_voice_cache.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ConversationRepository {}

DioException _http(int status) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response<dynamic>(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
  ),
);

/// Cache mémoire des vocaux (YADO-2249) : un téléchargement par vocal, jamais
/// sur le disque, expiré gardé, échec non gardé.
void main() {
  late _MockRepo repo;
  late ChatVoiceCache cache;

  final bytes = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    repo = _MockRepo();
    cache = ChatVoiceCache(repo, maxEntries: 2);
    when(() => repo.fetchVoice(any(), any())).thenAnswer((_) async => bytes);
  });

  Future<ChatVoiceLoad> load(String id) =>
      cache.load(conversationId: 'c1', messageId: id);

  test(
    'premier appel : téléchargé ; second : servi depuis la mémoire',
    () async {
      final first = await load('a');
      final second = await load('a');

      expect(first, isA<ChatVoiceReady>());
      expect((second as ChatVoiceReady).bytes, bytes);
      verify(() => repo.fetchVoice('c1', 'a')).called(1);
    },
  );

  test('deux demandes simultanées ne font qu’un téléchargement', () async {
    final slow = Completer<Uint8List>();
    when(() => repo.fetchVoice('c1', 'a')).thenAnswer((_) => slow.future);

    final one = load('a');
    final two = load('a');
    slow.complete(bytes);

    expect(await one, isA<ChatVoiceReady>());
    expect(await two, isA<ChatVoiceReady>());
    verify(() => repo.fetchVoice('c1', 'a')).called(1);
  });

  test('410 et 404 : expiré, et gardé (inutile de redemander)', () async {
    when(
      () => repo.fetchVoice('c1', 'gone'),
    ).thenAnswer((_) async => throw _http(410));
    when(
      () => repo.fetchVoice('c1', 'none'),
    ).thenAnswer((_) async => throw _http(404));

    expect(await load('gone'), isA<ChatVoiceExpired>());
    expect(await load('none'), isA<ChatVoiceExpired>());
    expect(await load('gone'), isA<ChatVoiceExpired>());

    verify(() => repo.fetchVoice('c1', 'gone')).called(1);
  });

  test('échec réseau ou corps vide : non gardé, le suivant retente', () async {
    var calls = 0;
    when(() => repo.fetchVoice('c1', 'a')).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw _http(500);
      if (calls == 2) return Uint8List(0);
      return bytes;
    });

    expect(await load('a'), isA<ChatVoiceFailed>());
    expect(await load('a'), isA<ChatVoiceFailed>());
    expect(await load('a'), isA<ChatVoiceReady>());
    expect(calls, 3);
  });

  test(
    'au-delà de maxEntries, le plus anciennement consulté est oublié',
    () async {
      await load('a');
      await load('b');
      await load('a'); // a redevient le plus récent
      await load('c'); // b est oublié

      expect(cache.length, 2);
      await load('a'); // toujours en mémoire
      verify(() => repo.fetchVoice('c1', 'a')).called(1);
      await load('b'); // retéléchargé
      verify(() => repo.fetchVoice('c1', 'b')).called(2);
    },
  );

  test('clear oublie tout (déconnexion)', () async {
    await load('a');

    cache.clear();

    expect(cache.length, 0);
    await load('a');
    verify(() => repo.fetchVoice('c1', 'a')).called(2);
  });
}
