import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/messaging/data/presence_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

const _signalPath = '/auth/me/presence';
const _readPath = '/conversations/presence';

Response<dynamic> _ok(dynamic data, [int code = 200]) => Response(
  data: data,
  statusCode: code,
  requestOptions: RequestOptions(path: '/'),
);

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: '/'),
  response: Response(
    statusCode: code,
    requestOptions: RequestOptions(path: '/'),
  ),
  type: DioExceptionType.badResponse,
);

void main() {
  final now = DateTime.utc(2026, 12, 27, 10);
  late _MockDio dio;
  late PresenceRepository repository;

  When<Future<Response<dynamic>>> onSignal() => when(
    () => dio.post<dynamic>(_signalPath, options: any(named: 'options')),
  );
  When<Future<Response<dynamic>>> onRead() => when(
    () => dio.get<dynamic>(
      _readPath,
      queryParameters: any(named: 'queryParameters'),
      options: any(named: 'options'),
    ),
  );
  VerificationResult verifyRead() => verify(
    () => dio.get<dynamic>(
      _readPath,
      queryParameters: captureAny(named: 'queryParameters'),
      options: captureAny(named: 'options'),
    ),
  );

  setUp(() {
    final client = _MockApiClient();
    dio = _MockDio();
    when(() => client.dio).thenReturn(dio);
    repository = PresenceRepository(client, now: () => now);
  });

  test('lit la présence par fil, datée à la réception', () async {
    onRead().thenAnswer(
      (_) async => _ok({
        'items': [
          {'conversationId': 'a', 'online': true, 'lastSeenSecondsAgo': 4},
          {'conversationId': 'b', 'online': false, 'lastSeenSecondsAgo': 720},
        ],
      }),
    );

    final presences = await repository.fetch();

    expect(presences['a']!.online, isTrue);
    expect(presences['b']!.online, isFalse);
    expect(presences['b']!.readAt, now);
    expect(
      presences['b']!.lastSeenAt,
      now.subtract(const Duration(minutes: 12)),
    );
    final captured = verifyRead().captured;
    expect(captured.first, isEmpty);
    // Un échec de présence n'est jamais un incident.
    expect(
      (captured.last as Options).extra,
      containsPair(ApiClient.skipErrorReportKey, true),
    );
  });

  test('un seul fil : son identifiant part en paramètre', () async {
    onRead().thenAnswer((_) async => _ok({'items': <dynamic>[]}));

    expect(await repository.fetch(conversationId: 'conv-1'), isEmpty);

    expect(verifyRead().captured.first, {'conversationId': 'conv-1'});
  });

  test('réponse illisible : lignes ignorées, pas d’erreur', () async {
    onRead().thenAnswer(
      (_) async => _ok({
        'items': [
          {'conversationId': 'a'},
          'x',
          {'conversationId': 'b', 'online': true, 'lastSeenSecondsAgo': -3},
        ],
      }),
    );

    final presences = await repository.fetch();

    expect(presences.keys, ['b']);
    expect(presences['b']!.lastSeenAt, now);
  });

  for (final code in [400, 404, 405]) {
    test('ancien back ($code) : plus aucune lecture ensuite', () async {
      onRead().thenThrow(_status(code));

      expect(await repository.fetch(), isEmpty);
      expect(await repository.fetch(), isEmpty);

      expect(repository.readUnsupported, isTrue);
      verifyRead().called(1);
    });
  }

  for (final code in [404, 405]) {
    test('ancien back ($code) : plus aucun signal ensuite', () async {
      onSignal().thenThrow(_status(code));

      await repository.sendSignal();
      await repository.sendSignal();

      verify(
        () => dio.post<dynamic>(_signalPath, options: any(named: 'options')),
      ).called(1);
    });
  }

  test('signal en échec : silencieux, et retenté au suivant', () async {
    onSignal().thenThrow(_status(503));

    await repository.sendSignal();
    await repository.sendSignal();

    final captured = verify(
      () =>
          dio.post<dynamic>(_signalPath, options: captureAny(named: 'options')),
    ).captured;
    expect(captured, hasLength(2));
    expect(
      (captured.first as Options).extra,
      containsPair(ApiClient.skipErrorReportKey, true),
    );
  });

  test('lecture en échec passager : l’erreur remonte à l’appelant', () async {
    onRead().thenThrow(_status(503));

    await expectLater(repository.fetch(), throwsA(isA<DioException>()));
    expect(repository.readUnsupported, isFalse);
  });
}
