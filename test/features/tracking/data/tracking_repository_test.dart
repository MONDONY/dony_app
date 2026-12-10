import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late TrackingRepository repository;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    repository = TrackingRepository(apiClient);
  });

  group('getTripScanHistory', () {
    test('maps the response list to TripScanHistoryEntryModel', () async {
      when(() => dio.get('/tracking/announcements/trip-1/events')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: [
            {
              'donNumber': 'TRK000001',
              'recipientName': 'Awa Ndiaye',
              'eventType': 'DEPART',
              'scannedAt': '2026-06-20T14:32:00',
            },
          ],
        ),
      );

      final result = await repository.getTripScanHistory('trip-1');

      expect(result, hasLength(1));
      expect(result.first.donNumber, 'TRK000001');
      expect(result.first.eventType, 'DEPART');
    });
  });

  group('requestNewCode', () {
    test('poste la demande et lit les dates UTC', () async {
      when(() => dio.post('/tracking/bid-1/request-code')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {
            'requestedAt': '2026-10-09T10:00:00Z',
            'nextRequestAllowedAt': '2026-10-09T10:15:00Z',
          },
        ),
      );

      final result = await repository.requestNewCode('bid-1');

      expect(result.requestedAt, DateTime.utc(2026, 10, 9, 10));
      expect(result.nextRequestAllowedAt, DateTime.utc(2026, 10, 9, 10, 15));
    });

    test('dates absentes ou illisibles : null', () async {
      when(() => dio.post('/tracking/bid-1/request-code')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {'requestedAt': 'n/a', 'nextRequestAllowedAt': ' '},
        ),
      );

      final result = await repository.requestNewCode('bid-1');

      expect(result.requestedAt, isNull);
      expect(result.nextRequestAllowedAt, isNull);
    });

    test('corps vide : null', () async {
      when(
        () => dio.post('/tracking/bid-1/request-code'),
      ).thenAnswer((_) async => Response(requestOptions: RequestOptions()));

      final result = await repository.requestNewCode('bid-1');

      expect(result.requestedAt, isNull);
    });
  });

  // T9 : « Prévenir par WhatsApp » et problème au guichet.
  group('notifyLink', () {
    test('lit l’URL wa.me du magasin et du colis', () async {
      when(
        () => dio.get<Object?>('/company/stores/s1/parcels/bid-1/notify-link'),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          data: {'url': 'https://wa.me/2250700000000?text=Bonjour'},
        ),
      );

      final url = await repository.notifyLink(storeId: 's1', bidId: 'bid-1');

      expect(url, 'https://wa.me/2250700000000?text=Bonjour');
    });

    test('réponse sans URL : StateError (rien à ouvrir)', () async {
      when(
        () => dio.get<Object?>('/company/stores/s1/parcels/bid-1/notify-link'),
      ).thenAnswer(
        (_) async => Response(requestOptions: RequestOptions(), data: const {}),
      );

      expect(
        () => repository.notifyLink(storeId: 's1', bidId: 'bid-1'),
        throwsStateError,
      );
    });
  });

  group('parcelIssue', () {
    test(
      '201 : signalement créé, corps {bidId, reason, photoKey, side}',
      () async {
        when(
          () => dio.post<Object?>(
            '/reports/parcel-issue',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(),
            statusCode: 201,
            data: {'id': 'r1'},
          ),
        );

        final created = await repository.parcelIssue(
          bidId: 'bid-1',
          reason: 'PARCEL_DAMAGED',
          photoKey: 'reports/u/1.jpg',
          side: 'ARRIVAL',
        );

        expect(created, isTrue);
        verify(
          () => dio.post<Object?>(
            '/reports/parcel-issue',
            data: {
              'bidId': 'bid-1',
              'reason': 'PARCEL_DAMAGED',
              'photoKey': 'reports/u/1.jpg',
              'side': 'ARRIVAL',
            },
          ),
        ).called(1);
      },
    );

    test('200 : même signalement déjà ouvert, rien de créé', () async {
      when(
        () => dio.post<Object?>(
          '/reports/parcel-issue',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {'id': 'r1'},
        ),
      );

      final created = await repository.parcelIssue(
        bidId: 'bid-1',
        reason: 'PARCEL_MISSING',
      );

      expect(created, isFalse);
      verify(
        () => dio.post<Object?>(
          '/reports/parcel-issue',
          data: {'bidId': 'bid-1', 'reason': 'PARCEL_MISSING'},
        ),
      ).called(1);
    });
  });
}
