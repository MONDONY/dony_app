import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

const _eventJson = {
  'id': 'ev-1',
  'bidId': 'bid-1',
  'eventType': 'DEPART',
  'scannedAt': '2026-06-01T10:00:00Z',
  'createdAt': '2026-06-01T10:00:01Z',
};

void main() {
  late RecordingApi api;
  late TrackingRepository repo;

  setUp(() {
    api = RecordingApi();
    repo = TrackingRepository(api.client);
  });

  test('postScan envoie tous les champs renseignés', () async {
    api.on('POST', '/tracking/events', _eventJson);

    final event = await repo.postScan(
      bidId: 'bid-1',
      eventType: 'DEPART',
      gpsLat: 48.8,
      gpsLon: 2.3,
      gpsLabel: 'Paris',
      photoUrl: 'tracking/bid-1/1_DEPART.jpg',
      offlineTimestamp: DateTime.utc(2026, 6, 1, 9, 59),
      scanMethod: ScanMethod.manual,
      trackingNumber: 'TRK123',
    );

    expect(event.id, 'ev-1');
    expect(api.last.data, {
      'bidId': 'bid-1',
      'eventType': 'DEPART',
      'gpsLat': 48.8,
      'gpsLon': 2.3,
      'gpsLabel': 'Paris',
      'photoUrl': 'tracking/bid-1/1_DEPART.jpg',
      'scanMethod': 'MANUAL',
      'trackingNumber': 'TRK123',
      'offlineTimestamp': '2026-06-01T09:59:00.000Z',
    });
  });

  test('uploadTrackingPhoto envoie le fichier et le bidId', () async {
    final dir = Directory.systemTemp.createTempSync('scan_photo');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/s.jpg')..writeAsBytesSync([1]);
    api.on('POST', '/storage/upload/tracking', {'key': 'tracking/bid-1/x.jpg'});

    final key = await repo.uploadTrackingPhoto('bid-1', file.path);

    expect(key, 'tracking/bid-1/x.jpg');
    final form = api.last.data as FormData;
    expect(form.fields.single.key, 'bidId');
    expect(form.fields.single.value, 'bid-1');
    expect(form.files.single.value.filename, 'scan.jpg');
  });

  group('refreshCode', () {
    test('lit le code, l’expiration et la visibilité', () async {
      api.on('POST', '/tracking/bid-1/refresh-code', {
        'confirmationCode': '123456',
        'expiresAt': '2026-06-01T12:00:00Z',
        'publicPageVisible': true,
      });
      final r = await repo.refreshCode('bid-1');
      expect(r.code, '123456');
      expect(r.expiresAt, DateTime.utc(2026, 6, 1, 12));
      expect(r.publicPageVisible, isTrue);
    });

    test('sans expiration ni visibilité', () async {
      api.on('POST', '/tracking/bid-1/refresh-code', {
        'confirmationCode': '654321',
      });
      final r = await repo.refreshCode('bid-1');
      expect(r.expiresAt, isNull);
      expect(r.publicPageVisible, isFalse);
    });
  });

  test('setConfirmationCodePublicVisible lit l’expiration', () async {
    api.on('POST', '/tracking/bid-1/confirmation-code/public', {
      'confirmationCode': '111111',
      'expiresAt': '2026-06-02T00:00:00Z',
      'publicPageVisible': false,
    });
    final r = await repo.setConfirmationCodePublicVisible(
      'bid-1',
      visible: false,
    );
    expect(api.last.queryParameters, {'visible': false});
    expect(r.expiresAt, DateTime.utc(2026, 6, 2));
    expect(r.publicPageVisible, isFalse);
  });

  // T6 : passage 3 unitaire, même route que DEPART et TRANSIT.
  test('postScan accepte STORE_ARRIVAL et lit step / stepLabel', () async {
    api.on('POST', '/tracking/events', {
      ..._eventJson,
      'eventType': 'TRANSIT',
      'step': 'STORE_ARRIVAL',
      'stepLabel': 'Arrivé au magasin · Magasin de Dakar',
      'actorName': 'Awa N.',
    });

    final event = await repo.postScan(
      bidId: 'bid-1',
      eventType: 'STORE_ARRIVAL',
      offlineTimestamp: DateTime.utc(2026, 12, 1, 9),
    );

    expect(api.last.data, {
      'bidId': 'bid-1',
      'eventType': 'STORE_ARRIVAL',
      'offlineTimestamp': '2026-12-01T09:00:00.000Z',
    });
    expect(event.stepType, 'STORE_ARRIVAL');
    expect(event.actorName, 'Awa N.');
  });

  group('lots du trajet (T6)', () {
    test(
      'handOverToCarrier : POST du trajet, heure hors ligne, réponse lue',
      () async {
        api.on('POST', '/tracking/announcements/trip-1/handover-to-carrier', {
          'handedOver': 3,
          'alreadyDone': 1,
        });

        final result = await repo.handOverToCarrier(
          'trip-1',
          offlineTimestamp: DateTime.utc(2026, 12, 1, 8, 30),
        );

        expect(api.last.data, {'offlineTimestamp': '2026-12-01T08:30:00.000Z'});
        expect(result.done, 3);
        expect(result.alreadyDone, 1);
        expect(result.viaStore, isFalse);
      },
    );

    test('handOverToCarrier sans heure hors ligne : corps vide', () async {
      api.on('POST', '/tracking/announcements/trip-1/handover-to-carrier', {
        'handedOver': 0,
        'alreadyDone': 4,
      });

      final result = await repo.handOverToCarrier('trip-1');

      expect(api.last.data, <String, dynamic>{});
      expect(result.alreadyDone, 4);
    });

    test('arrived : POST du trajet, réponse lue (arrived, viaStore)', () async {
      api.on('POST', '/tracking/announcements/trip-1/arrived', {
        'arrived': 2,
        'alreadyDone': 0,
        'viaStore': true,
      });

      final result = await repo.arrived(
        'trip-1',
        offlineTimestamp: DateTime.utc(2026, 12, 1, 18),
      );

      expect(api.last.data, {'offlineTimestamp': '2026-12-01T18:00:00.000Z'});
      expect(result.done, 2);
      expect(result.viaStore, isTrue);
    });

    test('réponse illisible : zéro, sans casser', () async {
      api.on('POST', '/tracking/announcements/trip-1/arrived', null);

      final result = await repo.arrived('trip-1');

      expect(result.done, 0);
      expect(result.alreadyDone, 0);
      expect(result.viaStore, isFalse);
    });
  });

  // T8 : écran « Colis déjà reçu » (rejeu 200) et repli `mark-arrived`.
  group('passages au magasin (T8)', () {
    test('postScan : 201 = étape créée, replayed faux', () async {
      api.on('POST', '/tracking/events', _eventJson, status: 201);

      final event = await repo.postScan(bidId: 'bid-1', eventType: 'DEPART');

      expect(event.replayed, isFalse);
    });

    test(
      'postScan : 200 = rejeu, replayed vrai avec auteur et heure',
      () async {
        api.on('POST', '/tracking/events', {
          ..._eventJson,
          'eventType': 'TRANSIT',
          'step': 'STORE_ARRIVAL',
          'actorName': 'Awa S.',
        });

        final event = await repo.postScan(
          bidId: 'bid-1',
          eventType: 'STORE_ARRIVAL',
        );

        expect(event.replayed, isTrue);
        expect(event.actorName, 'Awa S.');
        expect(event.scannedAt, DateTime.utc(2026, 6, 1, 10));
      },
    );

    test('arrived : 404 store-not-found (drapeau éteint) → repli mark-arrived '
        'qui renvoie les instructions déjà posées (jamais null)', () async {
      api.on('POST', '/tracking/announcements/trip-1/arrived', {
        'code': 'store-not-found',
      }, status: 404);
      api.on('GET', '/announcements/trip-1', {
        'id': 'trip-1',
        'arrivalInstructions': 'Marché de Cocody, 18 h',
      });
      api.on('POST', '/announcements/trip-1/mark-arrived', {'id': 'trip-1'});

      final result = await repo.arrived('trip-1');

      expect(api.requests.map((r) => '${r.method} ${r.path}'), [
        'POST /tracking/announcements/trip-1/arrived',
        'GET /announcements/trip-1',
        'POST /announcements/trip-1/mark-arrived',
      ]);
      expect(api.last.data, {'arrivalInstructions': 'Marché de Cocody, 18 h'});
      expect(result.done, 0);
      expect(result.viaStore, isFalse);
    });

    test(
      'arrived : 404 sans code (ancien back) → repli mark-arrived',
      () async {
        api.on(
          'POST',
          '/tracking/announcements/trip-1/arrived',
          null,
          status: 404,
        );
        api.on('GET', '/announcements/trip-1', {
          'arrivalInstructions': 'Gare routière',
        });
        api.on('POST', '/announcements/trip-1/mark-arrived', {'id': 'trip-1'});

        await repo.arrived('trip-1');

        expect(api.last.path, '/announcements/trip-1/mark-arrived');
        expect(api.last.data, {'arrivalInstructions': 'Gare routière'});
      },
    );

    for (final (tag, body) in const [
      ('vides', {'arrivalInstructions': '  '}),
      ('absentes', <String, Object?>{}),
    ]) {
      test('arrived : repli avec instructions $tag → mark-arrived avec un '
          'corps {} (rien à effacer, l\'arrivée reste possible)', () async {
        api.on('POST', '/tracking/announcements/trip-1/arrived', {
          'code': 'store-not-found',
        }, status: 404);
        api.on('GET', '/announcements/trip-1', body);
        api.on('POST', '/announcements/trip-1/mark-arrived', {'id': 'trip-1'});

        final result = await repo.arrived('trip-1');

        expect(api.last.path, '/announcements/trip-1/mark-arrived');
        expect(api.last.data, <String, dynamic>{});
        expect(result.done, 0);
      });
    }

    test('arrived : instructions illisibles (lecture du trajet en échec) → '
        'aucun mark-arrived', () async {
      api.on('POST', '/tracking/announcements/trip-1/arrived', {
        'code': 'store-not-found',
      }, status: 404);
      api.on('GET', '/announcements/trip-1', {'code': 'x'}, status: 500);

      await expectLater(repo.arrived('trip-1'), throwsA(anything));
      expect(
        api.requests.where((r) => r.path.endsWith('/mark-arrived')),
        isEmpty,
      );
    });

    test('arrived : autre 404 (trajet introuvable) → remonte', () async {
      api.on('POST', '/tracking/announcements/trip-1/arrived', {
        'code': 'announcement-not-found',
      }, status: 404);

      await expectLater(repo.arrived('trip-1'), throwsA(isA<DioException>()));
      expect(api.requests, hasLength(1));
    });
  });
}
