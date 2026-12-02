import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/recording_dio.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

Map<String, dynamic> _row(String id, {String kind = 'CONFIRM_HANDOVER'}) => {
  'declarationId': id,
  'kind': kind,
  'bidId': 'b-$id',
  'announcementId': 'a1',
  'declaredAt': '2026-11-28T16:40:00',
};

void main() {
  late RecordingApi api;
  late _MockTrackingRepository tracking;
  late HandoverDeclarationRepository repository;

  setUp(() {
    api = RecordingApi();
    // Même conversion que l'intercepteur de l'app : l'erreur HTTP devient une
    // AppException typée portée par la DioException.
    api.dio.interceptors.add(
      InterceptorsWrapper(
        onError: (e, h) => h.next(e.copyWith(error: mapHttpError(e))),
      ),
    );
    tracking = _MockTrackingRepository();
    repository = HandoverDeclarationRepository(api.client, tracking);
  });

  group('fetchPending', () {
    test('liste_lue_et_elements_illisibles_ignores', () async {
      api.on('GET', '/me/pending-confirmations', [
        _row('d1'),
        {'kind': 'CONFIRM_HANDOVER', 'bidId': 'b9'},
        _row('d2', kind: 'FUTURE_KIND'),
        'pas un objet',
        _row('d3', kind: 'CONFIRM_DELIVERY'),
      ]);

      final result = await repository.fetchPending();

      expect(result, isA<PendingFetchLoaded>());
      final items = (result as PendingFetchLoaded).items;
      expect(items.map((i) => i.declarationId), ['d1', 'd3']);
      expect(items.last.kind, PendingConfirmationKind.confirmDelivery);
      expect(api.last.method, 'GET');
    });

    test('corps qui n est pas une liste rend une liste vide', () async {
      api.on('GET', '/me/pending-confirmations', {'unexpected': true});
      final result = await repository.fetchPending();
      expect((result as PendingFetchLoaded).items, isEmpty);
    });

    test('404_feature_disabled_rend_indisponible', () async {
      api.on('GET', '/me/pending-confirmations', {
        'code': 'feature-disabled',
        'detail': 'Indisponible',
      }, status: 404);
      expect(await repository.fetchPending(), isA<PendingFetchUnavailable>());
    });

    test('404_sans_corps_rend_indisponible', () async {
      api.on('GET', '/me/pending-confirmations', null, status: 404);
      expect(await repository.fetchPending(), isA<PendingFetchUnavailable>());
    });

    test('500_est_relancee', () async {
      api.on('GET', '/me/pending-confirmations', {
        'detail': 'boom',
      }, status: 500);
      await expectLater(
        repository.fetchPending(),
        throwsA(isA<ServerException>()),
      );
    });

    test('coupure réseau relancée en AppException', () async {
      api.adapter.failWith = DioExceptionType.connectionError;
      await expectLater(
        repository.fetchPending(),
        throwsA(isA<AppException>()),
      );
    });
  });

  test('declare_envoie_action_et_photo', () async {
    api.on('POST', '/tracking/b1/declarations', {
      'id': 'd1',
      'bidId': 'b1',
      'stage': 'DELIVERY',
      'status': 'PENDING',
      'autoConfirmAt': '2026-12-03T10:00:00',
    });

    final result = await repository.declare(
      'b1',
      DeclareAction.delivered,
      photoKey: 'tracking/b1/1_delivery.jpg',
    );

    expect(api.last.method, 'POST');
    expect(api.last.path, '/tracking/b1/declarations');
    expect(api.last.data, {
      'action': 'DELIVERED',
      'photoKey': 'tracking/b1/1_delivery.jpg',
    });
    expect(result.status, 'PENDING');
    expect(result.autoConfirmAt, DateTime.utc(2026, 12, 3, 10));
  });

  test('declare sans photo n envoie que l action', () async {
    api.on('POST', '/tracking/b1/declarations', {'id': 'd1', 'bidId': 'b1'});
    await repository.declare('b1', DeclareAction.handedOver);
    expect(api.last.data, {'action': 'HANDED_OVER'});
  });

  test('respond_sans_photo_n_envoie_pas_photoKey', () async {
    api.on('POST', '/tracking/declarations/d1/respond', {
      'id': 'd1',
      'bidId': 'b1',
      'stage': 'HANDOVER',
      'status': 'CONFIRMED',
    });

    final result = await repository.respond('d1', RespondAction.confirm);

    expect(api.last.path, '/tracking/declarations/d1/respond');
    expect(api.last.data, {'action': 'CONFIRM'});
    expect(result.status, 'CONFIRMED');
  });

  test('respond avec photo envoie la clé', () async {
    api.on('POST', '/tracking/declarations/d1/respond', {'id': 'd1'});
    await repository.respond(
      'd1',
      RespondAction.correctToReceived,
      photoKey: 'k1',
    );
    expect(api.last.data, {'action': 'CORRECT_TO_RECEIVED', 'photoKey': 'k1'});
  });

  test('respond 409 relancée en ConflictException avec son code', () async {
    api.on('POST', '/tracking/declarations/d1/respond', {
      'code': 'declaration-not-open',
    }, status: 409);
    await expectLater(
      repository.respond('d1', RespondAction.deny),
      throwsA(
        isA<ConflictException>().having(
          (e) => e.code,
          'code',
          'declaration-not-open',
        ),
      ),
    );
  });

  test('confirm_all_envoie_la_liste_dans_l_ordre', () async {
    api.on('POST', '/tracking/announcements/a1/declarations/confirm-all', [
      {'id': 'd3', 'bidId': 'b3', 'status': 'CONFIRMED'},
      {'id': 'd1', 'bidId': 'b1', 'status': 'CONFIRMED'},
    ]);

    final results = await repository.confirmAll('a1', ['d3', 'd1']);

    expect(api.last.data, {
      'declarationIds': ['d3', 'd1'],
    });
    expect(results.map((r) => r.id), ['d3', 'd1']);
  });

  test('attach_photo_poste_la_cle', () async {
    api.on('POST', '/tracking/declarations/d1/photo', null, status: 204);

    await repository.attachPhoto('d1', 'tracking/b1/1_handover.jpg');

    expect(api.last.path, '/tracking/declarations/d1/photo');
    expect(api.last.data, {'photoKey': 'tracking/b1/1_handover.jpg'});
  });

  test('upload_photo délègue au dépôt du suivi', () async {
    when(
      () => tracking.uploadTrackingPhoto('b1', '/tmp/p.jpg'),
    ).thenAnswer((_) async => 'tracking/b1/k.jpg');

    expect(
      await repository.uploadPhoto('b1', '/tmp/p.jpg'),
      'tracking/b1/k.jpg',
    );
  });

  test('upload_photo en échec relancé en AppException', () async {
    when(() => tracking.uploadTrackingPhoto(any(), any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/storage/upload/tracking'),
        error: const ServerException('boom'),
      ),
    );

    await expectLater(
      repository.uploadPhoto('b1', '/tmp/p.jpg'),
      throwsA(isA<ServerException>()),
    );
  });
}
