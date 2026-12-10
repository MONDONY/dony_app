import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

Map<String, dynamic> _row(String id) => {
  'id': id,
  'raterRole': 'TRAVELER',
  'otherParty': {
    'id': 'u2',
    'displayName': 'Awa K.',
    'avatarUrl': null,
    'identityVerified': true,
  },
  'trip': {
    'departureCity': 'Lyon',
    'arrivalCity': 'Abidjan',
    'departureDate': '2026-12-01',
  },
  'parcelCount': 1,
  'totalWeightKg': 3,
  'lastDeliveredAt': '2026-12-09T08:00:00',
  'expiresAt': '2026-12-23T08:00:00',
  'photoUrl': null,
  'bidIds': ['b1'],
};

void main() {
  late RecordingApi api;
  late RatingQueueRepository repo;

  setUp(() {
    api = RecordingApi();
    // Même conversion que l'intercepteur de l'app.
    api.dio.interceptors.add(
      InterceptorsWrapper(
        onError: (e, h) => h.next(e.copyWith(error: mapHttpError(e))),
      ),
    );
    repo = RatingQueueRepository(api.client);
  });

  group('fetchQueue', () {
    test('200 : rend la liste des avis à donner', () async {
      api.on('GET', '/ratings/requests', [_row('r1'), _row('r2')]);
      final result = await repo.fetchQueue();
      expect(api.last.method, 'GET');
      expect(result, isA<RatingQueueLoaded>());
      final items = (result as RatingQueueLoaded).requests;
      expect(items.map((r) => r.id), ['r1', 'r2']);
      expect(items.first.raterRole, RaterRole.traveler);
    });

    test('200 : une ligne illisible est ignorée', () async {
      api.on('GET', '/ratings/requests', [
        _row('r1'),
        {'id': 'cassé'},
        'pas un objet',
      ]);
      final result = await repo.fetchQueue();
      expect((result as RatingQueueLoaded).requests.map((r) => r.id), ['r1']);
    });

    test('200 : corps qui n est pas une liste rend une liste vide', () async {
      api.on('GET', '/ratings/requests', {'unexpected': true});
      final result = await repo.fetchQueue();
      expect((result as RatingQueueLoaded).requests, isEmpty);
    });

    test('404 : service indisponible', () async {
      api.on('GET', '/ratings/requests', null, status: 404);
      expect(await repo.fetchQueue(), isA<RatingQueueNotSupported>());
    });

    test('500 : lève une ServerException', () async {
      api.on('GET', '/ratings/requests', {'detail': 'boom'}, status: 500);
      await expectLater(repo.fetchQueue(), throwsA(isA<ServerException>()));
    });
  });

  group('submit', () {
    test('envoie le corps exact et rend published', () async {
      api.on('POST', '/ratings/requests/r1', {
        'ratingId': 'x',
        'published': true,
      });
      final published = await repo.submit(
        'r1',
        stars: 5,
        tags: const ['ON_TIME', 'PLEASANT'],
        comment: 'Super',
      );
      expect(published, isTrue);
      expect(api.last.method, 'POST');
      expect(api.last.path, '/ratings/requests/r1');
      expect(api.last.data, {
        'stars': 5,
        'tags': ['ON_TIME', 'PLEASANT'],
        'comment': 'Super',
      });
    });

    test('commentaire vide ou nul : clé absente', () async {
      api.on('POST', '/ratings/requests/r1', {
        'ratingId': 'x',
        'published': false,
      });
      expect(
        await repo.submit('r1', stars: 3, tags: const [], comment: ''),
        isFalse,
      );
      expect(api.last.data, {'stars': 3, 'tags': <String>[]});
      await repo.submit('r1', stars: 3, tags: const ['VERY_LATE']);
      expect(api.last.data, {
        'stars': 3,
        'tags': ['VERY_LATE'],
      });
    });

    test('409 rating-request-closed : lève avec le code', () async {
      api.on('POST', '/ratings/requests/r1', {
        'code': 'rating-request-closed',
        'detail': 'fermé',
      }, status: 409);
      await expectLater(
        repo.submit('r1', stars: 4, tags: const []),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'rating-request-closed',
          ),
        ),
      );
    });

    test('422 rating-tags-invalid : lève avec le code', () async {
      api.on('POST', '/ratings/requests/r1', {
        'code': 'rating-tags-invalid',
        'detail': 'cases',
      }, status: 422);
      await expectLater(
        repo.submit('r1', stars: 4, tags: const ['X']),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'rating-tags-invalid',
          ),
        ),
      );
    });
  });
}
