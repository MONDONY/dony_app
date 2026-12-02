import 'package:dony/features/company_stores/data/datasources/company_stores_datasource.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/data/datasources/store_work_datasource.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

const _path = '/company/stores/s1/parcels';

Map<String, Object?> _row(String id, {String status = 'ACCEPTED'}) => {
  'bidId': id,
  'trackingNumber': 'DON-$id',
  'content': 'Vêtements',
  'weightKg': 6.5,
  'senderShortName': 'Awa S.',
  'recipientShortName': null,
  'status': status,
  'departureDate': '2026-12-04',
  'routeLabel': 'Paris → Abidjan',
  'canNotifyRecipient': false,
};

void main() {
  late RecordingApi api;
  late StoreWorkRepository repo;

  setUp(() {
    api = RecordingApi();
    repo = StoreWorkRepository(
      StoreWorkDatasource(api.client),
      CompanyStoresRepository(CompanyStoresDatasource(api.client)),
    );
  });

  test('parcels_pagination_reads_content_and_last', () async {
    api.on('GET', _path, {
      'content': [_row('a'), _row('b')],
      'page': 1,
      'size': 2,
      'totalElements': 5,
      'totalPages': 3,
      'last': false,
    });

    final page = await repo.listStoreParcels(
      's1',
      tab: StoreParcelTab.toReceive,
      query: '  awa ',
      page: 1,
      size: 2,
    );

    expect(page.content.map((p) => p.bidId), ['a', 'b']);
    expect(page.page, 1);
    expect(page.last, isFalse);
    expect(page.totalElements, 5);
    expect(page.content.first.weightKg, 6.5);
    expect(page.content.first.departureDate, DateTime(2026, 12, 4));
    expect(api.last.queryParameters, {
      'tab': 'TO_RECEIVE',
      'q': 'awa',
      'page': 1,
      'size': 2,
    });
  });

  test(
    'lit side, announcementId et tripParcelCount du back (contrat a)',
    () async {
      api.on('GET', _path, {
        'content': [
          {
            ..._row('dep', status: 'HANDED_OVER'),
            'side': 'DEPARTURE',
            'announcementId': '3f0c2a64-9d1e-4b7a-a2a1-0c9e8f7d6b5a',
            'tripParcelCount': 2,
          },
          {..._row('arr', status: 'IN_TRANSIT'), 'side': 'ARRIVAL'},
          // Ancien back : aucun des trois champs.
          _row('old', status: 'HANDED_OVER'),
        ],
        'last': true,
      });
      final rows = (await repo.listStoreParcels(
        's1',
        tab: StoreParcelTab.toReceive,
      )).content;

      expect(rows[0].side, 'DEPARTURE');
      expect(rows[0].announcementId, '3f0c2a64-9d1e-4b7a-a2a1-0c9e8f7d6b5a');
      expect(rows[0].tripParcelCount, 2);
      expect(rows[0].isArrivalSide, isFalse);
      expect(rows[0].isToHandOver, isTrue);
      expect(rows[1].side, 'ARRIVAL');
      expect(rows[1].tripParcelCount, isNull);
      expect(rows[1].isToHandOver, isFalse);
      expect(rows[2].side, isNull);
      expect(rows[2].announcementId, isNull);
      expect(rows[2].tripParcelCount, isNull);
      expect(rows[2].isArrivalSide, isTrue);
      expect(rows[2].isToHandOver, isFalse);
    },
  );

  test('page sans champs : vide et dernière', () async {
    api.on('GET', _path, <String, Object?>{});
    final page = await repo.listStoreParcels(
      's1',
      tab: StoreParcelTab.toDeliver,
    );
    expect(page.content, isEmpty);
    expect(page.last, isTrue);
    expect(page.totalElements, 0);
    expect(api.last.queryParameters['tab'], 'TO_DELIVER');
    expect(api.last.queryParameters.containsKey('q'), isFalse);
  });

  test('parcelCount lit totalElements avec une page d’un colis', () async {
    api.on('GET', _path, {
      'content': [_row('a')],
      'totalElements': 7,
      'last': false,
    });
    expect(await repo.parcelCount('s1', StoreParcelTab.toReceive), 7);
    expect(api.last.queryParameters['size'], 1);
  });

  group('unavailable_404_hides_everything', () {
    for (final body in [
      {'code': 'store-not-found', 'status': 404},
      {'status': 404},
      {'type': 'https://api.yadony.com/problems/not-found'},
    ]) {
      test('404 $body → StoresUnavailableException', () async {
        api.on('GET', _path, body, status: 404);
        await expectLater(
          repo.listStoreParcels('s1', tab: StoreParcelTab.toReceive),
          throwsA(isA<StoresUnavailableException>()),
        );
      });
    }

    test('/me/memberships absent → StoresUnavailableException', () async {
      api.on('GET', '/me/memberships', {'status': 404}, status: 404);
      await expectLater(
        repo.myMemberships(),
        throwsA(isA<StoresUnavailableException>()),
      );
    });
  });

  test('parcel_row_shows_no_phone_and_short_names_only (modèle)', () {
    final parcel = StoreParcelModel.fromJson({
      ..._row('a', status: 'ARRIVED'),
      'recipientShortName': 'Moussa K.',
      // Champs qu'un back ne doit pas envoyer : jamais lus.
      'recipientPhone': '+2250700000000',
      'senderPhone': '+33600000000',
      'recipientName': 'Moussa Koné',
    });
    expect(parcel.visibleRecipientName, 'Moussa K.');
    expect(parcel.isArrivalSide, isTrue);
  });

  test('recipient_name_absent_on_departure_side_rows (modèle)', () {
    final parcel = StoreParcelModel.fromJson({
      ..._row('a'),
      'recipientShortName': 'Moussa K.',
    });
    expect(parcel.isArrivalSide, isFalse);
    expect(parcel.visibleRecipientName, isNull);
  });

  test('statut inconnu et champs absents ne cassent rien', () {
    final parcel = StoreParcelModel.fromJson({'bidId': 'x', 'status': 'NEW'});
    expect(parcel.trackingNumber, '');
    expect(parcel.weightKg, isNull);
    expect(parcel.departureDate, isNull);
    expect(parcel.isArrivalSide, isFalse);
    expect(parcel.canNotifyRecipient, isFalse);
  });

  group('trajets confiés au voyageur d’équipe', () {
    test(
      'carrierTrips lit la liste et ignore ce qui n’est pas un objet',
      () async {
        api.on('GET', '/me/carrier-assignments', [
          {
            'announcementId': 'a1',
            'companyId': 'c1',
            'companyName': 'Awa Express',
            'departureCity': 'Paris',
            'arrivalCity': 'Abidjan',
            'departureDate': '2026-12-04',
            'status': 'ACTIVE',
          },
          'intrus',
          {'announcementId': 'a2'},
        ]);
        final trips = await repo.carrierTrips();
        expect(trips.map((t) => t.announcementId), ['a1', 'a2']);
        expect(trips.first.companyName, 'Awa Express');
        expect(trips.first.departureDate, DateTime(2026, 12, 4));
        expect(trips.last.departureCity, isEmpty);
      },
    );

    test(
      'carrierTrips : corps qui n’est pas une liste = aucun trajet',
      () async {
        api.on('GET', '/me/carrier-assignments', <String, Object?>{});
        expect(await repo.carrierTrips(), isEmpty);
      },
    );

    test('carrierTrips : route absente = fonction absente', () async {
      api.on('GET', '/me/carrier-assignments', {'status': 404}, status: 404);
      await expectLater(
        repo.carrierTrips(),
        throwsA(isA<StoresUnavailableException>()),
      );
    });

    test('carrierTrip lit le détail, les magasins et les colis', () async {
      api.on('GET', '/me/carrier-assignments/a1', {
        'trip': {'announcementId': 'a1', 'companyName': 'Awa Express'},
        'departureStore': {'id': 's1', 'name': 'Marcadet', 'city': 'Paris'},
        'arrivalStore': {'id': 's2', 'name': 'Cocody'},
        'parcelCount': 2,
        'totalWeightKg': 12.5,
        'parcels': [
          {'trackingNumber': 'DON-1', 'status': 'HANDED_OVER', 'weightKg': 6},
          {'trackingNumber': 'DON-2', 'status': 'IN_TRANSIT'},
          'intrus',
        ],
      });
      final detail = await repo.carrierTrip('a1');
      expect(detail.trip.announcementId, 'a1');
      expect(detail.parcels, hasLength(2));
      expect(detail.parcelCount, 2);
      expect(detail.totalWeightKg, 12.5);
      expect(detail.canTakeParcels, isTrue);
      expect(detail.canArrive, isTrue);
      expect(detail.departureStore?.displayLabel, 'Marcadet');
    });

    test('carrierTrip : corps illisible = détail vide', () async {
      api.on('GET', '/me/carrier-assignments/a1', ['x']);
      final detail = await repo.carrierTrip('a1');
      expect(detail.parcels, isEmpty);
      expect(detail.canTakeParcels, isFalse);
      expect(detail.canArrive, isFalse);
    });
  });
}
