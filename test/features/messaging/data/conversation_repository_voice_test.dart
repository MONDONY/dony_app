import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

/// Messages vocaux de la messagerie (YADO-2249) : envoi par le back, lecture
/// par l'API (jamais d'URL publique).
void main() {
  late _MockDio dio;
  late ConversationRepository repository;

  setUpAll(() {
    registerFallbackValue(Options());
  });

  setUp(() {
    final client = _MockApiClient();
    dio = _MockDio();
    when(() => client.dio).thenReturn(dio);
    repository = ConversationRepository(client);
  });

  group('sendVoice', () {
    test(
      'POST multipart sur /voice avec la durée, rend le messageId du back',
      () async {
        when(
          () => dio.post<dynamic>(any(), data: any(named: 'data')),
        ).thenAnswer(
          (_) async => Response<dynamic>(
            data: {'messageId': 'voc123'},
            statusCode: 201,
            requestOptions: RequestOptions(path: '/conversations/c1/voice'),
          ),
        );

        final id = await repository.sendVoice(
          'c1',
          Uint8List.fromList([0, 0, 0, 0x20, 0x66, 0x74, 0x79, 0x70]),
          12000,
          replyToId: 'm1',
        );

        expect(id, 'voc123');
        final captured =
            verify(
                  () => dio.post<dynamic>(
                    '/conversations/c1/voice',
                    data: captureAny(named: 'data'),
                  ),
                ).captured.single
                as FormData;
        expect(captured.fields.map((f) => '${f.key}=${f.value}'), [
          'durationMs=12000',
          'replyToId=m1',
        ]);
        final file = captured.files.single;
        expect(file.key, 'file');
        expect(file.value.filename, 'voice.m4a');
        expect(file.value.contentType?.mimeType, 'audio/mp4');
      },
    );

    test(
      'sans citation : aucun champ replyToId ; corps illisible → ""',
      () async {
        when(
          () => dio.post<dynamic>(any(), data: any(named: 'data')),
        ).thenAnswer(
          (_) async => Response<dynamic>(
            data: 'oops',
            statusCode: 201,
            requestOptions: RequestOptions(path: '/x'),
          ),
        );

        final id = await repository.sendVoice(
          'c1',
          Uint8List.fromList([1]),
          5000,
        );

        expect(id, '');
        final captured =
            verify(
                  () =>
                      dio.post<dynamic>(any(), data: captureAny(named: 'data')),
                ).captured.single
                as FormData;
        expect(captured.fields.map((f) => f.key), ['durationMs']);
      },
    );
  });

  group('fetchVoice', () {
    test('GET des octets sur /voice', () async {
      when(
        () => dio.get<List<int>>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          data: [1, 2, 3],
          statusCode: 200,
          requestOptions: RequestOptions(path: '/x'),
        ),
      );

      final bytes = await repository.fetchVoice('c1', 'm1');

      expect(bytes, Uint8List.fromList([1, 2, 3]));
      final options =
          verify(
                () => dio.get<List<int>>(
                  '/conversations/c1/messages/m1/voice',
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.responseType, ResponseType.bytes);
    });

    test('corps vide → octets vides', () async {
      when(
        () => dio.get<List<int>>(any(), options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          statusCode: 200,
          requestOptions: RequestOptions(path: '/x'),
        ),
      );

      expect(await repository.fetchVoice('c1', 'm1'), isEmpty);
    });
  });
}
