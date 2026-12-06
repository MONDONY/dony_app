import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/external_parcels/data/datasources/external_parcel_datasource.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/recording_dio.dart';

Map<String, Object?> _parcel({String status = 'AT_DEPARTURE_STORE'}) => {
  'id': 'p1',
  'announcementId': 'a1',
  'trackingNumber': 'DON-HY-123456',
  'status': status,
  'weightKg': 4.5,
  'contentCategory': 'CLOTHES',
  'photoUrl': null,
  'senderName': 'Awa',
  'senderPhone': '+33612345678',
  'recipientName': 'Moussa',
  'recipientPhone': '+221771234567',
  'createdAt': '2026-12-06T10:30:00',
  'arrivedAt': null,
  'deliveredAt': null,
};

Map<String, Object?> _mine() => {
  'id': 'm1',
  'trackingNumber': 'DON-HY-123456',
  'role': 'SENDER',
  'status': 'WITH_TRAVELER',
  'departureCity': 'Paris',
  'arrivalCity': 'Dakar',
  'departureAt': '2026-12-07T09:00:00',
  'weightKg': 4.5,
  'contentCategory': 'CLOTHES',
  'photoUrl': null,
  'counterpartFirstName': 'Moussa',
  'travelerFirstName': 'Ibrahima',
  'trackingUrl': 'https://yadony.com/t/abc',
  'steps': <Object?>[],
};

const _draft = ExternalParcelDraft(
  photoKey: 'k1',
  weightKg: 4.5,
  contentCategory: 'CLOTHES',
  senderName: 'Awa',
  senderPhone: '+33612345678',
  recipientName: 'Moussa',
  recipientPhone: '+221771234567',
);

/// Datasource dont le décodage plante sur un type inattendu.
class _TypeErrorDatasource extends ExternalParcelDatasource {
  _TypeErrorDatasource(RecordingApi api) : super(api.client);

  @override
  Future<List<MyExternalParcel>> mine() async => throw TypeError();
}

void main() {
  late RecordingApi api;
  late ExternalParcelRepository repo;

  setUp(() {
    api = RecordingApi();
    repo = ExternalParcelRepository(ExternalParcelDatasource(api.client));
  });

  test(
    'uploadPhoto envoie FormData (champ file) avec announcementId en query',
    () async {
      api.on('POST', '/external-parcels/photos', {
        'key': 'external-parcels/a1/1.jpg',
        'url': 'https://cdn.test/1.jpg',
      });

      final key = await repo.uploadPhoto('a1', 'pubspec.yaml');

      expect(key, 'external-parcels/a1/1.jpg');
      expect(api.last.method, 'POST');
      expect(api.last.path, '/external-parcels/photos');
      expect(api.last.queryParameters, {'announcementId': 'a1'});
      final form = api.last.data as FormData;
      expect(form.files.map((f) => f.key), ['file']);
      expect(form.files.single.value.filename, 'parcel.jpg');
    },
  );

  test('create poste le brouillon et décode le colis', () async {
    api.on(
      'POST',
      '/announcements/a1/external-parcels',
      _parcel(),
      status: 201,
    );

    final p = await repo.create('a1', _draft);

    expect(p.id, 'p1');
    expect(p.status, ExternalParcelStatus.atDepartureStore);
    expect(api.last.method, 'POST');
    expect(api.last.path, '/announcements/a1/external-parcels');
    expect(api.last.data, _draft.toJson());
  });

  test('listForTrip lit la liste et ignore les lignes invalides', () async {
    api.on('GET', '/announcements/a1/external-parcels', [
      _parcel(),
      {'foo': 'bar'},
      'x',
      {..._parcel(), 'id': 'p2'},
    ]);

    final list = await repo.listForTrip('a1');

    expect(list.map((p) => p.id), ['p1', 'p2']);
    expect(api.last.method, 'GET');
    expect(api.last.path, '/announcements/a1/external-parcels');
  });

  test('listForTrip : corps inattendu = liste vide', () async {
    api.on('GET', '/announcements/a1/external-parcels', {'a': 1});

    expect(await repo.listForTrip('a1'), isEmpty);
  });

  test('share lit les messages et téléphones', () async {
    api.on('GET', '/external-parcels/p1/share', {
      'trackingUrl': 'https://yadony.com/t/abc',
      'appUrl': 'https://yadony.com/app/abc',
      'senderMessage': 'm1',
      'recipientArrivalMessage': 'm2',
      'senderPhone': '+33612345678',
      'recipientPhone': '+221771234567',
    });

    final s = await repo.share('p1');

    expect(s.recipientArrivalMessage, 'm2');
    expect(api.last.method, 'GET');
    expect(api.last.path, '/external-parcels/p1/share');
  });

  group('transition', () {
    const expected = {
      ExternalParcelAction.handover: 'handover',
      ExternalParcelAction.arrive: 'arrive',
      ExternalParcelAction.deliver: 'deliver',
      ExternalParcelAction.returnToSender: 'return',
      ExternalParcelAction.cancel: 'cancel',
    };
    for (final entry in expected.entries) {
      test(
        '${entry.key.name} : POST /external-parcels/p1/${entry.value}',
        () async {
          api.on(
            'POST',
            '/external-parcels/p1/${entry.value}',
            _parcel(status: 'WITH_TRAVELER'),
          );

          final p = await repo.transition('p1', entry.key);

          expect(p.status, ExternalParcelStatus.withTraveler);
          expect(api.last.method, 'POST');
          expect(api.last.path, '/external-parcels/p1/${entry.value}');
        },
      );
    }
  });

  test('answerDelivery envoie {"answer":"NOT_YET"}', () async {
    api.on(
      'POST',
      '/external-parcels/p1/delivery-answer',
      _parcel(status: 'ARRIVED'),
    );

    final p = await repo.answerDelivery('p1', ExternalDeliveryAnswer.notYet);

    expect(p.status, ExternalParcelStatus.arrived);
    expect(api.last.method, 'POST');
    expect(api.last.path, '/external-parcels/p1/delivery-answer');
    expect(api.last.data, {'answer': 'NOT_YET'});
  });

  test('answerDelivery : DELIVERED et RETURNED', () async {
    api.on('POST', '/external-parcels/p1/delivery-answer', _parcel());

    await repo.answerDelivery('p1', ExternalDeliveryAnswer.delivered);
    expect(api.last.data, {'answer': 'DELIVERED'});
    await repo.answerDelivery('p1', ExternalDeliveryAnswer.returned);
    expect(api.last.data, {'answer': 'RETURNED'});
  });

  test('claimByNumber envoie {"trackingNumber": …}', () async {
    api.on('POST', '/me/external-parcels/claim', _mine());

    final p = await repo.claimByNumber('DON-HY-123456');

    expect(p.id, 'm1');
    expect(api.last.method, 'POST');
    expect(api.last.path, '/me/external-parcels/claim');
    expect(api.last.data, {'trackingNumber': 'DON-HY-123456'});
  });

  test('claimByToken envoie {"token": …} et rien d\'autre', () async {
    api.on('POST', '/me/external-parcels/claim', _mine());

    await repo.claimByToken('tok123');

    expect(api.last.path, '/me/external-parcels/claim');
    expect(api.last.data, {'token': 'tok123'});
  });

  test('mine lit la liste', () async {
    api.on('GET', '/me/external-parcels', [
      _mine(),
      {'x': 1},
    ]);

    final list = await repo.mine();

    expect(list.map((p) => p.id), ['m1']);
    expect(api.last.method, 'GET');
    expect(api.last.path, '/me/external-parcels');
  });

  group('réponse illisible', () {
    void expectInvalidPayload(Future<Object?> Function() call) => expect(
      call,
      throwsA(
        isA<NetworkException>().having(
          (e) => e.code,
          'code',
          ExternalParcelRepository.invalidPayloadCode,
        ),
      ),
    );

    test('colis unique sans id : AppException invalid_payload', () {
      api.on('POST', '/external-parcels/p1/arrive', {'foo': 'bar'});

      expectInvalidPayload(
        () => repo.transition('p1', ExternalParcelAction.arrive),
      );
    });

    test('clé de photo absente : AppException invalid_payload', () {
      api.on('POST', '/external-parcels/photos', {'url': 'x'});

      expectInvalidPayload(() => repo.uploadPhoto('a1', 'pubspec.yaml'));
    });

    test('TypeError du datasource : AppException invalid_payload', () {
      final failing = ExternalParcelRepository(_TypeErrorDatasource(api));

      expectInvalidPayload(failing.mine);
    });

    test('corps non objet sur un rattachement : invalid_payload', () {
      api.on('POST', '/me/external-parcels/claim', 'pas un objet');

      expectInvalidPayload(() => repo.claimByNumber('DON-HY-1'));
    });

    test('share sans trackingUrl : AppException invalid_payload', () {
      api.on('GET', '/external-parcels/p1/share', {'senderMessage': 'x'});

      expectInvalidPayload(() => repo.share('p1'));
    });

    test('share avec un corps non objet : AppException invalid_payload', () {
      api.on('GET', '/external-parcels/p1/share', ['x']);

      expectInvalidPayload(() => repo.share('p1'));
    });
  });

  test('statut et rôle numériques ne font pas planter le décodage', () async {
    api.on('POST', '/external-parcels/p1/arrive', {..._parcel(), 'status': 3});
    api.on('POST', '/me/external-parcels/claim', {
      ..._mine(),
      'role': 1,
      'status': 2,
    });

    final p = await repo.transition('p1', ExternalParcelAction.arrive);
    final m = await repo.claimByNumber('DON-HY-1');

    expect(p.status, ExternalParcelStatus.unknown);
    expect(m.status, ExternalParcelStatus.unknown);
  });

  group('erreurs', () {
    test('AppException de l\'intercepteur : relayée telle quelle', () async {
      const original = ForbiddenException('refus', 'external-parcel-not-yours');
      api.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) =>
              h.reject(DioException(requestOptions: o, error: original)),
        ),
      );

      await expectLater(
        repo.claimByNumber('DON-HY-1'),
        throwsA(same(original)),
      );
    });

    test('404 feature-disabled de l\'intercepteur : même instance', () async {
      const original = NotFoundException(apiCode: 'feature-disabled');
      api.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) =>
              h.reject(DioException(requestOptions: o, error: original)),
        ),
      );

      await expectLater(
        repo.listForTrip('a1'),
        throwsA(
          allOf(
            same(original),
            isA<NotFoundException>().having(
              (e) => e.code,
              'code',
              'feature-disabled',
            ),
          ),
        ),
      );
    });

    test('coupure réseau : AppException typée, pas DioException', () async {
      api.adapter.failWith = DioExceptionType.connectionTimeout;

      await expectLater(repo.mine(), throwsA(isA<TimeoutException>()));
    });
  });
}
