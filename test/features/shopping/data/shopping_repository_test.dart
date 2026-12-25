import 'package:dio/dio.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/announcement_search_page.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_remote_datasource.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/recording_dio.dart';
import '../../../helpers/shopping_option_test_helpers.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _MockMerchantsRepository extends Mock
    implements IShoppingMerchantsRepository {}

AnnouncementModel _legacyTrip(
  String id, {
  required DateTime departure,
  String? from = 'FR',
  String? to = 'CI',
  TransportMode mode = TransportMode.plane,
  Set<BidPaymentMethod> methods = const {BidPaymentMethod.stripe},
  double price = 12,
}) => AnnouncementModel(
  id: id,
  travelerId: 'trav-$id',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureCountryCode: from,
  arrivalCountryCode: to,
  departureDate: departure,
  availableKg: 10,
  totalKg: 10,
  pricePerKg: price,
  status: 'ACTIVE',
  transportMode: mode,
  acceptedPaymentMethods: methods,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Map<String, dynamic> _tripsBody() => {
  'deliveryDate': '2026-12-22',
  'deliveryDateMin': '2026-12-18',
  'deliveryDateMax': '2026-12-22',
  'earliestDeparture': '2026-12-24',
  'slowDelivery': false,
  'trips': {
    'content': <Object>[],
    'page': 0,
    'size': 20,
    'totalElements': 0,
    'totalPages': 0,
  },
};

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

    test('numéro à appeler : envoyé seulement s\'il est donné', () {
      const input = ReceptionConsentInput(
        pickupAddressId: 'addr-1',
        recipientName: 'Aïcha Diallo',
        phone: '+33612345678',
      );
      expect(input.toJson()['phone'], '+33612345678');
      expect(
        const ReceptionConsentInput(
          pickupAddressId: 'addr-1',
          recipientName: 'Aïcha Diallo',
        ).toJson().containsKey('phone'),
        isFalse,
      );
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

  group('shoppingTrips', () {
    late _MockAnnouncementRepository announcements;
    late _MockMerchantsRepository merchants;
    late ShoppingRepository withFallback;

    setUpAll(() {
      registerFallbackValue(TransportMode.plane);
      registerFallbackValue(DateTime(2026));
    });

    setUp(() {
      announcements = _MockAnnouncementRepository();
      merchants = _MockMerchantsRepository();
      when(
        () => merchants.merchants(),
      ).thenAnswer((_) async => kEmbeddedShoppingMerchants);
      withFallback = ShoppingRepository(
        ShoppingRemoteDatasource(api.client),
        tracking,
        bids,
        announcements: announcements,
        merchants: merchants,
        config: () => const ShoppingConfig(enabled: true),
        clock: () => DateTime.utc(2026, 12, 15, 9),
      );
    });

    Future<AnnouncementSearchPage> search() =>
        announcements.searchAnnouncementsPage(
          transportMode: any(named: 'transportMode'),
          departureDateFrom: any(named: 'departureDateFrom'),
          sortBy: any(named: 'sortBy'),
          page: any(named: 'page'),
        );

    /// Pages du serveur, par numéro ; [total] = `totalElements` servi.
    void stubPages(Map<int, List<AnnouncementModel>> pages, {int? total}) {
      final all = pages.values.fold<int>(0, (n, p) => n + p.length);
      when(search).thenAnswer((invocation) async {
        final page = invocation.namedArguments[#page] as int;
        return AnnouncementSearchPage(
          content: pages[page] ?? const [],
          totalElements: total ?? all,
          page: page,
        );
      });
    }

    void stubSearch(List<AnnouncementModel> trips, {int? total}) =>
        stubPages({0: trips}, total: total);

    // Réponse exacte d'un back antérieur au lot 3 : la route `/{id}` reçoit
    // « shopping-trips » comme UUID (GlobalExceptionHandler.handleTypeMismatch).
    Map<String, Object?> oldBackBadParameter({String parameter = 'id'}) => {
      'type': 'https://yadony.app/errors/bad-parameter',
      'title': 'Bad Request',
      'status': 400,
      'detail': "Invalid value for parameter '$parameter'",
      'instance': '/api/v1/announcements/shopping-trips',
      'parameter': parameter,
    };

    List<AnnouncementModel> compatibleTrips(int n, {int fromDay = 1}) => [
      for (var i = 0; i < n; i++)
        _legacyTrip('t$fromDay-$i', departure: DateTime(2027, 1, fromDay)),
    ];

    test('lot 3 back: GET with repeated codes, date and country', () async {
      api.on('GET', '/announcements/shopping-trips', _tripsBody());

      final page = await withFallback.shoppingTrips(
        merchantCodes: const ['zara', 'shein'],
        deliveryDate: DateTime(2026, 12, 22),
        arrivalCountry: 'CI',
        page: 1,
      );

      expect(api.last.method, 'GET');
      expect(api.last.queryParameters, {
        'merchantCodes': ['zara', 'shein'],
        'deliveryDate': '2026-12-22',
        'arrivalCountry': 'CI',
        'page': 1,
        'size': 20,
      });
      // Paramètre répété (`a=1&a=2`), jamais `merchantCodes[]=`.
      expect(
        api.last.uri.query,
        contains('merchantCodes=zara&merchantCodes=shein'),
      );
      expect(api.last.uri.query, isNot(contains('%5B')));
      expect(
        api.last.queryParameters.containsKey('departureDateFrom'),
        isFalse,
      );
      expect(page.earliestDeparture, DateTime(2026, 12, 24));
      verifyNever(search);
    });

    test('datasource contract: includeCash leaves only when asked', () async {
      api.on('GET', '/announcements/shopping-trips', _tripsBody());
      final datasource = ShoppingRemoteDatasource(api.client);

      await datasource.getShoppingTrips(merchantCodes: const ['zara']);
      expect(api.last.queryParameters.containsKey('includeCash'), isFalse);

      await datasource.getShoppingTrips(
        merchantCodes: const ['zara'],
        includeCash: true,
      );
      expect(api.last.queryParameters, {
        'merchantCodes': ['zara'],
        'includeCash': true,
        'page': 0,
        'size': 20,
      });
      expect(api.last.uri.query, contains('includeCash=true'));
    });

    test('includeCash is sent only when the back allows cash', () async {
      api.on('GET', '/announcements/shopping-trips', _tripsBody());
      ShoppingRepository repositoryWith(ShoppingConfig config) =>
          ShoppingRepository(
            ShoppingRemoteDatasource(api.client),
            tracking,
            bids,
            config: () => config,
          );

      await repositoryWith(
        const ShoppingConfig(enabled: true, cashAllowed: true),
      ).shoppingTrips(merchantCodes: const ['zara']);
      expect(api.last.queryParameters, {
        'merchantCodes': ['zara'],
        'includeCash': true,
        'page': 0,
        'size': 20,
      });

      // Back antérieur (champ absent) ou interrupteur fermé : la requête du
      // lot 3, sans le paramètre.
      await repositoryWith(
        const ShoppingConfig(enabled: true),
      ).shoppingTrips(merchantCodes: const ['zara']);
      expect(api.last.queryParameters, {
        'merchantCodes': ['zara'],
        'page': 0,
        'size': 20,
      });
    });

    test('feature-disabled 404 is rethrown, never a fallback', () async {
      api.on('GET', '/announcements/shopping-trips', {
        'type': 'https://yadony.app/errors/feature-disabled',
        'code': 'feature-disabled',
        'status': 404,
      }, status: 404);

      await expectLater(
        withFallback.shoppingTrips(merchantCodes: const ['zara']),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<NotFoundException>().having(
              (e) => e.code,
              'code',
              'feature-disabled',
            ),
          ),
        ),
      );
      verifyNever(search);
    });

    test(
      'feature-disabled carried by the type only is never a fallback',
      () async {
        api.on('GET', '/announcements/shopping-trips', {
          'type': 'https://yadony.app/errors/feature-disabled',
          'status': 404,
        }, status: 404);

        await expectLater(
          withFallback.shoppingTrips(merchantCodes: const ['zara']),
          throwsA(isA<DioException>()),
        );
        verifyNever(search);
      },
    );

    test('422 too-early is rethrown untouched', () async {
      api.on('GET', '/announcements/shopping-trips', {
        'type': 'https://yadony.app/errors/shopping-delivery-too-early',
        'code': 'shopping-delivery-too-early',
        'status': 422,
        'earliestDeliveryDate': '2026-12-18',
      }, status: 422);

      await expectLater(
        withFallback.shoppingTrips(merchantCodes: const ['zara']),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<ValidationException>()
                .having((e) => e.code, 'code', 'shopping-delivery-too-early')
                .having(
                  (e) => e.extensions?['earliestDeliveryDate'],
                  'earliestDeliveryDate',
                  '2026-12-18',
                ),
          ),
        ),
      );
      verifyNever(search);
    });

    test('old back 400 bad-parameter on /{id} falls back to the local '
        'search', () async {
      api.on(
        'GET',
        '/announcements/shopping-trips',
        oldBackBadParameter(),
        status: 400,
      );
      stubSearch(compatibleTrips(2));

      final page = await withFallback.shoppingTrips(
        merchantCodes: const ['zara'],
      );

      expect(page.trips, hasLength(2));
      verify(search).called(1);
    });

    test(
      'a bad-parameter on another parameter (new back) is rethrown',
      () async {
        api.on(
          'GET',
          '/announcements/shopping-trips',
          oldBackBadParameter(parameter: 'deliveryDate'),
          status: 400,
        );

        await expectLater(
          withFallback.shoppingTrips(merchantCodes: const ['zara']),
          throwsA(isA<DioException>()),
        );
        verifyNever(search);
      },
    );

    test('isLegacyShoppingTripsError: 400 id or 404 bare, nothing else', () {
      DioException err(int status, Object? body) => DioException(
        requestOptions: RequestOptions(path: '/announcements/shopping-trips'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: status,
          data: body,
        ),
        error: status == 404
            ? NotFoundException(
                extensions: body is Map
                    ? Map<String, Object?>.from(body)
                    : null,
                apiCode: body is Map ? body['code'] as String? : null,
              )
            : const ValidationException('x'),
      );
      expect(
        isLegacyShoppingTripsError(err(400, oldBackBadParameter())),
        isTrue,
      );
      expect(
        isLegacyShoppingTripsError(err(400, {'code': 'bad-parameter'})),
        isTrue,
      );
      expect(
        isLegacyShoppingTripsError(
          err(400, oldBackBadParameter(parameter: 'page')),
        ),
        isFalse,
      );
      expect(isLegacyShoppingTripsError(err(400, {'code': 'other'})), isFalse);
      expect(isLegacyShoppingTripsError(err(400, null)), isFalse);
      expect(isLegacyShoppingTripsError(err(404, null)), isTrue);
      expect(
        isLegacyShoppingTripsError(err(404, {'code': 'feature-disabled'})),
        isFalse,
      );
      expect(isLegacyShoppingTripsError(const OfflineException()), isFalse);
    });

    test('old back 404 falls back to local filter and never lists a trip '
        'before earliest departure', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);
      // Shein 7-14 : livraison le 29/12, premier départ le 31/12.
      stubSearch([
        _legacyTrip('late-cheap', departure: DateTime(2027, 1, 5), price: 8),
        _legacyTrip('too-early', departure: DateTime(2026, 12, 30)),
        _legacyTrip('first', departure: DateTime(2026, 12, 31)),
        _legacyTrip('late-dear', departure: DateTime(2027, 1, 5), price: 20),
        _legacyTrip(
          'cash-only',
          departure: DateTime(2027, 1, 2),
          methods: const {BidPaymentMethod.cash},
        ),
        _legacyTrip('from-be', departure: DateTime(2027, 1, 2), from: 'BE'),
        _legacyTrip('to-sn', departure: DateTime(2027, 1, 2), to: 'SN'),
        _legacyTrip(
          'boat',
          departure: DateTime(2027, 1, 2),
          mode: TransportMode.boat,
        ),
        _legacyTrip(
          'unknown-countries',
          departure: DateTime(2027, 1, 3),
          from: null,
          to: null,
        ),
      ]);

      final page = await withFallback.shoppingTrips(
        merchantCodes: const ['shein'],
        arrivalCountry: 'ci',
      );

      expect(
        [for (final t in page.trips) t.id],
        ['first', 'unknown-countries', 'late-cheap', 'late-dear'],
      );
      expect(page.deliveryDate, DateTime(2026, 12, 29));
      expect(page.deliveryDateMin, DateTime(2026, 12, 22));
      expect(page.earliestDeparture, DateTime(2026, 12, 31));
      expect(page.slowDelivery, isFalse);
      expect(page.hasMore, isFalse);
      final captured = verify(
        () => announcements.searchAnnouncementsPage(
          transportMode: captureAny(named: 'transportMode'),
          departureDateFrom: captureAny(named: 'departureDateFrom'),
          sortBy: captureAny(named: 'sortBy'),
          page: captureAny(named: 'page'),
        ),
      ).captured;
      // Ordre des captures nommées non garanti : le contenu seul compte.
      expect(
        captured,
        unorderedEquals([
          TransportMode.plane,
          DateTime(2026, 12, 31),
          'date',
          0,
        ]),
      );
    });

    test('fallback lists a cash only trip only when the back allows '
        'cash', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);
      stubSearch([
        _legacyTrip(
          'cash-only',
          departure: DateTime(2027, 1, 2),
          methods: const {BidPaymentMethod.cash},
        ),
        _legacyTrip('with-card', departure: DateTime(2027, 1, 2)),
      ]);
      final cashAllowed = ShoppingRepository(
        ShoppingRemoteDatasource(api.client),
        tracking,
        bids,
        announcements: announcements,
        merchants: merchants,
        config: () => const ShoppingConfig(enabled: true, cashAllowed: true),
        clock: () => DateTime.utc(2026, 12, 15, 9),
      );

      final page = await cashAllowed.shoppingTrips(
        merchantCodes: const ['shein'],
      );
      expect([
        for (final t in page.trips) t.id,
      ], unorderedEquals(['cash-only', 'with-card']));

      // Interrupteur fermé : jamais un trajet en espèces seules.
      final closed = await withFallback.shoppingTrips(
        merchantCodes: const ['shein'],
      );
      expect([for (final t in closed.trips) t.id], ['with-card']);
    });

    test('fallback reads further server pages until a full page, hasMore '
        'follows the last server page read', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);
      final incompatible = [
        for (var i = 0; i < 20; i++)
          _legacyTrip('be-$i', departure: DateTime(2027, 1, 2), from: 'BE'),
      ];
      stubPages({
        0: incompatible,
        1: compatibleTrips(12, fromDay: 3),
        2: compatibleTrips(12, fromDay: 4),
        3: compatibleTrips(5, fromDay: 5),
      }, total: 69);

      final first = await withFallback.shoppingTrips(
        merchantCodes: const ['zara'],
      );
      // Page 0 vide une fois filtrée : jamais rendue seule avec « suite ».
      expect(first.trips, hasLength(24));
      expect(first.page, 2);
      expect(first.hasMore, isTrue);

      final next = await withFallback.shoppingTrips(
        merchantCodes: const ['zara'],
        page: first.page + 1,
      );
      expect(next.trips, hasLength(5));
      expect(next.page, 3);
      expect(next.hasMore, isFalse);
    });

    test('fallback stops after the server page cap', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);
      stubPages({
        for (var p = 0; p < 10; p++)
          p: [
            for (var i = 0; i < 20; i++)
              _legacyTrip(
                'be-$p-$i',
                departure: DateTime(2027, 1, 2),
                from: 'BE',
              ),
          ],
      });

      final page = await withFallback.shoppingTrips(
        merchantCodes: const ['zara'],
      );
      expect(page.trips, isEmpty);
      expect(page.page, kShoppingLegacyMaxServerPages - 1);
      // La page suivante à demander reprend juste après la dernière lue.
      expect(page.hasMore, isTrue);
      verify(search).called(kShoppingLegacyMaxServerPages);
    });

    test('fallback counts today as the UTC calendar day', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);
      stubSearch(const []);
      final lateUtc = ShoppingRepository(
        ShoppingRemoteDatasource(api.client),
        tracking,
        bids,
        announcements: announcements,
        merchants: merchants,
        config: () => const ShoppingConfig(enabled: true),
        // 23 h 30 UTC le 14 : déjà le 15 à Paris, encore le 14 pour le back.
        clock: () => DateTime.utc(2026, 12, 14, 23, 30),
      );

      final page = await lateUtc.shoppingTrips(merchantCodes: const ['shein']);

      expect(page.deliveryDateMin, DateTime(2026, 12, 21));
      expect(page.deliveryDate, DateTime(2026, 12, 28));
    });

    test('fallback for other site is fixed at today + 25', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);
      stubSearch(const []);

      final page = await withFallback.shoppingTrips(
        merchantCodes: const ['other'],
        deliveryDate: DateTime(2026, 12, 20),
      );

      expect(page.slowDelivery, isTrue);
      expect(page.deliveryDate, DateTime(2027, 1, 9));
      expect(page.earliestDeparture, DateTime(2027, 1, 11));
      expect(page.hasMore, isFalse);
    });

    test('without the fallback wiring, the old back 404 is rethrown', () async {
      api.on('GET', '/announcements/shopping-trips', null, status: 404);

      await expectLater(
        repository.shoppingTrips(merchantCodes: const ['zara']),
        throwsA(isA<DioException>()),
      );
    });

    test('unreadable 200 body is an invalid payload', () async {
      api.on('GET', '/announcements/shopping-trips', {'trips': 1});

      await expectLater(
        repository.shoppingTrips(merchantCodes: const ['zara']),
        throwsA(
          isA<ServerException>().having(
            (e) => e.code,
            'code',
            ShoppingRemoteDatasource.invalidPayloadCode,
          ),
        ),
      );
    });
  });

  group('accueil Shopping : prochains départs', () {
    tearDown(resetShoppingFlagForTest);

    test(
      'ville, pays et taille ; espèces seulement si le back les permet',
      () async {
        api.on('GET', '/announcements/shopping-departures', {
          'departures': <Object>[],
          'page': 0,
          'hasMore': false,
        });
        final page = await repository.shoppingDepartures(
          arrivalCity: 'Abidjan',
          arrivalCountry: 'CI',
          size: 20,
        );
        expect(page.departures, isEmpty);
        expect(api.last.queryParameters, {
          'arrivalCity': 'Abidjan',
          'arrivalCountry': 'CI',
          'page': 0,
          'size': 20,
        });

        setShoppingConfig(
          const ShoppingConfig(enabled: true, cashAllowed: true),
        );
        await repository.shoppingDepartures(arrivalCity: 'Dakar');
        expect(api.last.queryParameters, {
          'arrivalCity': 'Dakar',
          'includeCash': true,
          'page': 0,
          'size': 50,
        });
      },
    );

    test('corps illisible : erreur, jamais une liste vide', () async {
      api.on('GET', '/announcements/shopping-departures', {'x': 1});
      await expectLater(
        repository.shoppingDepartures(arrivalCity: 'Abidjan'),
        throwsA(isA<ServerException>()),
      );
    });

    test('trajet choisi relu : lui seul, avec la date du back', () async {
      api.on('GET', '/announcements/shopping-trips', {
        ..._tripsBody(),
        'options': [
          {'tripId': 'autre', 'maxKg': 5},
        ],
        'trips': {
          'content': [
            {
              'id': 'autre',
              'travelerId': 't1',
              'departureCity': 'Paris',
              'arrivalCity': 'Abidjan',
              'departureDate': '2027-01-05',
              'availableKg': 8,
              'totalKg': 20,
              'pricePerKg': 12,
              'status': 'ACTIVE',
              'createdAt': '2026-12-01T10:00:00Z',
              'updatedAt': '2026-12-01T10:00:00Z',
            },
          ],
          'page': 0,
          'size': 20,
          'totalElements': 1,
          'totalPages': 1,
        },
      });

      final found = await repository.recheckTrip(
        'autre',
        merchantCodes: const ['zara'],
        arrivalCountry: 'CI',
        arrivalCity: 'Abidjan',
      );
      expect(found?.trip.id, 'autre');
      expect(found?.deliveryDate, DateTime(2026, 12, 22));
      expect(api.last.queryParameters['tripId'], 'autre');
      expect(api.last.queryParameters['arrivalCity'], 'Abidjan');
      expect(found?.maxKg, 5);

      // Un back qui ignore `tripId` rend d'autres trajets : pas le bon.
      expect(
        await repository.recheckTrip('moussa', merchantCodes: const ['zara']),
        isNull,
      );
    });
  });

  group('option « Je reçois des achats en ligne »', () {
    const path = '/announcements/t1/shopping-option';
    const last = '/announcements/shopping-option/last';
    Map<String, dynamic> body({bool enabled = true}) => {
      'enabled': enabled,
      'available': true,
      'maxKg': 5,
      'pickupAddressId': 'addr-1',
      'address': {
        'label': 'Maison',
        'street': '24 rue des Pyrénées',
        'postalCode': '75020',
        'city': 'Paris',
        'country': 'FR',
        'recipientName': 'Moussa Koné',
      },
      'recipientName': 'Moussa Koné',
    };

    test('lue et enregistrée sur le trajet', () async {
      api
        ..on('GET', path, body())
        ..on('PUT', path, body(enabled: false));
      final option = await repository.tripOption('t1');
      expect(option, readyShoppingOption);

      final saved = await repository.saveTripOption('t1', option);
      expect(saved.enabled, isFalse);
      expect(api.last.method, 'PUT');
      expect(api.last.data, readyShoppingOption.toRequest());
    });

    test('dernier réglage : 204 ou corps vide, jamais réglée', () async {
      api.on('GET', last, body());
      expect(await repository.lastTripOption(), readyShoppingOption);
      api.on('GET', last, null, status: 204);
      expect(await repository.lastTripOption(), isNull);
      api.on('GET', last, '');
      expect(await repository.lastTripOption(), isNull);
    });

    test(
      'réponse illisible : erreur dédiée, jamais une option éteinte',
      () async {
        api.on('GET', path, {'maxKg': 5});
        await expectLater(
          repository.tripOption('t1'),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              ShoppingRemoteDatasource.invalidPayloadCode,
            ),
          ),
        );
      },
    );
  });
}
