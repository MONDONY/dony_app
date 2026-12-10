import 'package:dio/dio.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

Response<dynamic> _ok(Object data) => Response<dynamic>(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(),
);

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(),
  response: Response<dynamic>(
    statusCode: code,
    requestOptions: RequestOptions(),
  ),
);

void main() {
  late _MockDio dio;
  late PeopleSearchRepository repo;

  setUp(() {
    dio = _MockDio();
    repo = PeopleSearchRepository(dio);
  });

  test('voyageurs : contrat de yadony-back #831', () async {
    when(
      () => dio.get<dynamic>('/travelers/search', queryParameters: {'q': 'ko'}),
    ).thenAnswer(
      (_) async => _ok({
        'results': [
          {
            'travelerId': 't1',
            'displayName': 'Koro D.',
            'username': 'koro_d',
            'avatarUrl': null,
            'rating': 4.8,
            'ratingCount': 12,
            'openTripCount': 2,
            'gpPro': true,
            'kycVerified': true,
            'openTrips': [
              {
                'id': 'a1',
                'departureCity': 'Paris',
                'arrivalCity': 'Dakar',
                'departureDate': '2026-12-14',
              },
            ],
          },
        ],
      }),
    );
    final hits = await repo.travelers(' ko ');
    final hit = hits!.single;
    expect(hit.id, 't1');
    expect(hit.displayName, 'Koro D.');
    expect(hit.rating, 4.8);
    expect(hit.listingCount, 2);
    expect(hit.gpPro, isTrue);
    expect(hit.listings.single.date, DateTime(2026, 12, 14));
  });

  test('auteurs : date souhaitée flexible = null', () async {
    when(
      () => dio.get<dynamic>(
        '/package-requests/authors/search',
        queryParameters: {'q': 'nd'},
      ),
    ).thenAnswer(
      (_) async => _ok({
        'results': [
          {
            'userId': 'u1',
            'displayName': 'Ndèye F.',
            'openRequestCount': 1,
            'openRequests': [
              {
                'id': 'r1',
                'departureCity': 'Paris',
                'arrivalCity': 'Dakar',
                'desiredDate': null,
              },
            ],
          },
        ],
      }),
    );
    final hit = (await repo.authors('nd'))!.single;
    expect(hit.id, 'u1');
    expect(hit.listings.single.date, isNull);
    expect(hit.gpPro, isFalse);
  });

  test('moins de 2 caractères : aucun appel', () async {
    expect(await repo.travelers('k'), isEmpty);
    verifyNever(
      () => dio.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    );
  });

  for (final code in [403, 404, 429]) {
    test('$code : recherche indisponible (null)', () async {
      when(
        () => dio.get<dynamic>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(_status(code));
      expect(await repo.travelers('ko'), isNull);
    });
  }

  test('autre échec : remonte', () async {
    when(
      () => dio.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(_status(500));
    expect(() => repo.authors('ko'), throwsA(isA<DioException>()));
  });

  test('corps inattendu : liste vide', () async {
    when(
      () => dio.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => _ok('rien'));
    expect(await repo.travelers('ko'), isEmpty);
  });
}
