import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_remote_datasource.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/recording_dio.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

const _bidId = '550e8400-e29b-41d4-a716-446655440000';
const _orderId = '7c9e6679-7425-40de-944b-e07fc1f90ae7';

Map<String, dynamic> _bid() => {
  'id': _bidId,
  'announcementId': 'ann1',
  'senderId': 'sender1',
  'weightKg': 5.0,
  'status': 'ACCEPTED',
  'parcelKind': 'SHOPPING',
  'createdAt': '2026-12-12T10:00:00Z',
  'updatedAt': '2026-12-12T10:00:00Z',
};

void main() {
  late RecordingApi api;
  late _MockTrackingRepository tracking;
  late _MockBidRepository bids;
  late ShoppingRepository repository;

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
    bids = _MockBidRepository();
    repository = ShoppingRepository(
      ShoppingRemoteDatasource(api.client),
      tracking,
      bids,
    );
  });

  group('recordConsent', () {
    test('adresse du carnet : PUT, consent true, champs nuls omis', () async {
      api.on('PUT', '/bids/$_bidId/shopping/reception-consent', {
        'bidId': _bidId,
        'state': 'CONSENTED',
        'consentAt': '2026-12-12T10:00:00',
      });

      await repository.recordConsent(
        _bidId,
        const ReceptionConsentInput(
          pickupAddressId: 'addr-1',
          recipientName: 'Aïcha Diallo',
        ),
      );

      expect(api.last.method, 'PUT');
      expect(api.last.path, '/bids/$_bidId/shopping/reception-consent');
      expect(api.last.data, {
        'pickupAddressId': 'addr-1',
        'recipientName': 'Aïcha Diallo',
        'consent': true,
      });
    });

    test('adresse saisie : champs d\'adresse envoyés, id absent', () async {
      api.on('PUT', '/bids/$_bidId/shopping/reception-consent', {
        'bidId': _bidId,
        'state': 'CONSENTED',
      });

      await repository.recordConsent(
        _bidId,
        const ReceptionConsentInput(
          label: 'Chez moi',
          street: '12 rue de Rivoli',
          extra: 'Bât. B',
          postalCode: '75001',
          city: 'Paris',
          country: 'FR',
          recipientName: 'Aïcha Diallo',
        ),
      );

      expect(api.last.data, {
        'label': 'Chez moi',
        'street': '12 rue de Rivoli',
        'extra': 'Bât. B',
        'postalCode': '75001',
        'city': 'Paris',
        'country': 'FR',
        'recipientName': 'Aïcha Diallo',
        'consent': true,
      });
    });
  });

  group('commandes', () {
    test('addOrder : POST, devise en majuscules, captureKey absente '
        'omise', () async {
      api.on('POST', '/bids/$_bidId/shopping/orders', _bid(), status: 201);

      final bid = await repository.addOrder(
        _bidId,
        const ShoppingOrderInput(
          orderNumber: 'ZA-1234',
          amount: 49.9,
          currency: 'eur',
        ),
      );

      expect(bid.id, _bidId);
      expect(api.last.method, 'POST');
      expect(api.last.path, '/bids/$_bidId/shopping/orders');
      expect(api.last.data, {
        'orderNumber': 'ZA-1234',
        'amount': 49.9,
        'currency': 'EUR',
      });
    });

    test('addOrder : date au format yyyy-MM-dd, lien et capture', () async {
      api.on('POST', '/bids/$_bidId/shopping/orders', _bid(), status: 201);

      await repository.addOrder(
        _bidId,
        ShoppingOrderInput(
          orderNumber: 'ZA-1234',
          amount: 49.9,
          currency: 'EUR',
          expectedDeliveryDate: DateTime(2026, 12, 5),
          trackingUrl: 'https://suivi.test/abc',
          captureKey: 'bids/sender1/1_capture.jpg',
        ),
      );

      expect(api.last.data, {
        'orderNumber': 'ZA-1234',
        'amount': 49.9,
        'currency': 'EUR',
        'expectedDeliveryDate': '2026-12-05',
        'trackingUrl': 'https://suivi.test/abc',
        'captureKey': 'bids/sender1/1_capture.jpg',
      });
    });

    test('updateOrder : PUT sur la commande', () async {
      api.on('PUT', '/bids/$_bidId/shopping/orders/$_orderId', _bid());

      final bid = await repository.updateOrder(
        _bidId,
        _orderId,
        const ShoppingOrderInput(
          orderNumber: 'ZA-9',
          amount: 10,
          currency: 'usd',
        ),
      );

      expect(bid.id, _bidId);
      expect(api.last.method, 'PUT');
      expect(api.last.path, '/bids/$_bidId/shopping/orders/$_orderId');
      expect((api.last.data as Map)['currency'], 'USD');
    });

    test('updateOrder : date, lien et capture, devise en majuscules', () async {
      api.on('PUT', '/bids/$_bidId/shopping/orders/$_orderId', _bid());

      await repository.updateOrder(
        _bidId,
        _orderId,
        ShoppingOrderInput(
          orderNumber: 'ZA-9',
          amount: 10.5,
          currency: 'gbp',
          expectedDeliveryDate: DateTime(2026, 1, 9),
          trackingUrl: 'https://suivi.test/z',
          captureKey: 'bids/sender1/2_capture.jpg',
        ),
      );

      expect(api.last.data, {
        'orderNumber': 'ZA-9',
        'amount': 10.5,
        'currency': 'GBP',
        'expectedDeliveryDate': '2026-01-09',
        'trackingUrl': 'https://suivi.test/z',
        'captureKey': 'bids/sender1/2_capture.jpg',
      });
    });

    test('deleteOrder : DELETE sans corps, rend le colis à jour', () async {
      api.on('DELETE', '/bids/$_bidId/shopping/orders/$_orderId', _bid());

      final bid = await repository.deleteOrder(_bidId, _orderId);

      expect(bid.id, _bidId);
      expect(api.last.method, 'DELETE');
      expect(api.last.path, '/bids/$_bidId/shopping/orders/$_orderId');
      expect(api.last.data, isNull);
    });
  });

  group('réception', () {
    test('conforme : pas de problemReason ni de commentaire', () async {
      api.on('POST', '/bids/$_bidId/shopping/reception', _bid());

      await repository.confirmReception(
        _bidId,
        const ShoppingReceptionInput(
          photoKeys: ['tracking/$_bidId/1_a.jpg'],
          weightKg: 2.5,
          conform: true,
        ),
      );

      expect(api.last.method, 'POST');
      expect(api.last.path, '/bids/$_bidId/shopping/reception');
      expect(api.last.data, {
        'photoKeys': ['tracking/$_bidId/1_a.jpg'],
        'weightKg': 2.5,
        'conform': true,
      });
    });

    test(
      'conforme avec commentaire : commentaire envoyé, pas de motif',
      () async {
        api.on('POST', '/bids/$_bidId/shopping/reception', _bid());

        await repository.confirmReception(
          _bidId,
          const ShoppingReceptionInput(
            photoKeys: ['tracking/$_bidId/1_a.jpg'],
            weightKg: 3,
            conform: true,
            problemComment: 'Colis légèrement cabossé mais complet',
          ),
        );

        expect(api.last.data, {
          'photoKeys': ['tracking/$_bidId/1_a.jpg'],
          'weightKg': 3,
          'conform': true,
          'problemComment': 'Colis légèrement cabossé mais complet',
        });
        expect((api.last.data as Map).containsKey('problemReason'), isFalse);
      },
    );

    test('non conforme : motif au format du back et commentaire', () async {
      api.on('POST', '/bids/$_bidId/shopping/reception', _bid());

      await repository.confirmReception(
        _bidId,
        const ShoppingReceptionInput(
          photoKeys: ['tracking/$_bidId/1_a.jpg', 'tracking/$_bidId/2_b.jpg'],
          weightKg: 1,
          conform: false,
          problemReason: ShoppingProblemReason.missingOrDifferent,
          problemComment: 'Il manque un article',
        ),
      );

      expect(api.last.data, {
        'photoKeys': ['tracking/$_bidId/1_a.jpg', 'tracking/$_bidId/2_b.jpg'],
        'weightKg': 1,
        'conform': false,
        'problemReason': 'MISSING_OR_DIFFERENT',
        'problemComment': 'Il manque un article',
      });
    });

    test('réception déjà enregistrée : 409 avec son code', () async {
      api.on('POST', '/bids/$_bidId/shopping/reception', {
        'code': 'shopping-already-received',
        'detail': 'déjà reçu',
      }, status: 409);

      // Comme `BidRepository` : la DioException remonte, l'AppException typée
      // de l'intercepteur est dans `error` (`unwrapDioError`).
      final error = await repository
          .confirmReception(
            _bidId,
            const ShoppingReceptionInput(
              photoKeys: ['k'],
              weightKg: 1,
              conform: true,
            ),
          )
          .then<Object?>((_) => null, onError: (Object e) => e);

      expect(error, isA<DioException>());
      final mapped = unwrapDioError(error!);
      expect(mapped, isA<ConflictException>());
      expect(mapped.code, 'shopping-already-received');
    });
  });

  group('réponse illisible', () {
    Future<Object?> failure(Future<Object?> call) =>
        call.then<Object?>((_) => null, onError: (Object e) => e);

    test(
      'corps vide : ServerException invalid_payload, pas de TypeError',
      () async {
        api.on('POST', '/bids/$_bidId/shopping/orders', null, status: 201);

        final error = await failure(
          repository.addOrder(
            _bidId,
            const ShoppingOrderInput(
              orderNumber: 'A',
              amount: 1,
              currency: 'EUR',
            ),
          ),
        );

        expect(error, isA<ServerException>());
        expect((error! as ServerException).code, 'invalid_payload');
      },
    );

    test('corps qui n\'est pas un objet : même erreur', () async {
      api.on('POST', '/bids/$_bidId/shopping/reception', [
        'pas',
        'un',
        'objet',
      ]);

      final error = await failure(
        repository.confirmReception(
          _bidId,
          const ShoppingReceptionInput(
            photoKeys: ['k'],
            weightKg: 1,
            conform: true,
          ),
        ),
      );

      expect(error, isA<ServerException>());
      expect((error! as ServerException).code, 'invalid_payload');
    });

    test('champ du mauvais type : même erreur', () async {
      api.on('DELETE', '/bids/$_bidId/shopping/orders/$_orderId', {
        'id': 12,
        'status': 'ACCEPTED',
      });

      final error = await failure(repository.deleteOrder(_bidId, _orderId));

      expect(error, isA<ServerException>());
      expect((error! as ServerException).code, 'invalid_payload');
    });
  });

  group('carton arrivé seul', () {
    test('declareStray : POST, commentaire omis quand absent', () async {
      api.on('POST', '/bids/$_bidId/shopping/stray-arrival', _bid());

      await repository.declareStray(_bidId, ['tracking/$_bidId/1_a.jpg'], null);

      expect(api.last.method, 'POST');
      expect(api.last.path, '/bids/$_bidId/shopping/stray-arrival');
      expect(api.last.data, {
        'photoKeys': ['tracking/$_bidId/1_a.jpg'],
      });
    });

    test('declareStray : sans photo, avec commentaire', () async {
      api.on('POST', '/bids/$_bidId/shopping/stray-arrival', _bid());

      await repository.declareStray(_bidId, const [], 'Carton à mon nom');

      expect(api.last.data, {
        'photoKeys': <String>[],
        'comment': 'Carton à mon nom',
      });
    });
  });

  group('envois de photos', () {
    test('uploadReceptionPhoto passe par le suivi (clé tracking/…)', () async {
      when(
        () => tracking.uploadTrackingPhoto(_bidId, '/tmp/a.jpg'),
      ).thenAnswer((_) async => 'tracking/$_bidId/1_a.jpg');

      final key = await repository.uploadReceptionPhoto(_bidId, '/tmp/a.jpg');

      expect(key, 'tracking/$_bidId/1_a.jpg');
      verify(
        () => tracking.uploadTrackingPhoto(_bidId, '/tmp/a.jpg'),
      ).called(1);
    });

    test('uploadOrderCapture passe par les photos de colis (bids/…)', () async {
      when(
        () => bids.uploadBidPhoto('/tmp/c.jpg'),
      ).thenAnswer((_) async => 'bids/sender1/1_c.jpg');

      final key = await repository.uploadOrderCapture('/tmp/c.jpg');

      expect(key, 'bids/sender1/1_c.jpg');
      verify(() => bids.uploadBidPhoto('/tmp/c.jpg')).called(1);
    });
  });
}
