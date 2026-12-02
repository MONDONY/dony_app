import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/data/datasources/announcement_remote_datasource.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/announcement_payload.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_store_update.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

const _free = AddressData(
  label: '8 rue Oberkampf, Paris',
  lat: 48.86,
  lng: 2.37,
);
const _delivery = AddressData(label: 'Cocody, Abidjan', lat: 5.35, lng: -3.98);

const _paris18 = StoreModel(
  id: 's-paris',
  name: 'Magasin de Paris 18e',
  addressLabel: '12 rue Marcadet, 75018 Paris',
  city: 'Paris',
  country: 'FR',
  lat: 48.89,
  lng: 2.35,
  openNow: true,
);

const _cocody = StoreModel(
  id: 's-cocody',
  name: "Magasin d'Abidjan, Cocody",
  addressLabel: 'Rue des Jardins, Cocody',
  city: 'Abidjan',
  country: 'CI',
  lat: 5.36,
  lng: -3.99,
);

const _announcementJson = {
  'id': 'ann-1',
  'travelerId': 'co-1',
  'departureCity': 'Paris',
  'arrivalCity': 'Abidjan',
  'departureDate': '2026-12-04',
  'availableKg': 20,
  'totalKg': 20,
  'status': 'ACTIVE',
  'createdAt': '2026-12-01T00:00:00Z',
  'updatedAt': '2026-12-01T00:00:00Z',
};

AnnouncementPayload _payload({
  AddressData pickup = _free,
  AddressData delivery = _delivery,
  String? departureStoreId,
  String? arrivalStoreId,
  String? carrierId,
}) => AnnouncementPayload(
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureCountryCode: 'FR',
  arrivalCountryCode: 'CI',
  departureDate: DateTime(2026, 12, 4),
  departureTime: '10:00',
  pickupAddress: pickup,
  deliveryAddress: delivery,
  availableKg: 20,
  pricePerKg: 8,
  transportMode: TransportMode.plane,
  handoverDeadline: DateTime.utc(2026, 12, 3, 18),
  currency: 'EUR',
  departureStoreId: departureStoreId,
  arrivalStoreId: arrivalStoreId,
  carrierId: carrierId,
);

void main() {
  group('AnnouncementPayload (création)', () {
    test('payload_omits_store_fields_when_none_selected', () {
      // Corps d'aujourd'hui, clé par clé : rien de neuf sans magasin ni
      // voyageur choisi.
      expect(_payload().toJson(), {
        'departureCity': 'Paris',
        'arrivalCity': 'Abidjan',
        'departureCountryCode': 'FR',
        'arrivalCountryCode': 'CI',
        'departureDate': '2026-12-04',
        'departureTime': '10:00',
        'pickupAddress': _free.toJson(),
        'deliveryAddress': _delivery.toJson(),
        'availableKg': 20.0,
        'pricePerKg': 8.0,
        'transportMode': 'PLANE',
        'acceptedContentTypes': const <String>[],
        'refusedTypes': const <String>[],
        'acceptedPaymentMethods': const ['STRIPE', 'CASH'],
        'pricingMode': 'KG',
        'handoverDeadline': '2026-12-03T18:00:00.000Z',
        'negotiable': false,
        'currency': 'EUR',
      });
    });

    test(
      'payload_sends_store_id_and_not_free_address_fields_when_store_selected',
      () {
        // Le back exige une adresse (`@NotNull`) et recopie celle du magasin :
        // l'app envoie l'adresse du magasin, jamais l'adresse libre d'avant.
        final json = _payload(
          pickup: StoreAddressData(_paris18),
          delivery: StoreAddressData(_cocody),
          departureStoreId: storeIdOf(StoreAddressData(_paris18)),
          arrivalStoreId: storeIdOf(StoreAddressData(_cocody)),
        ).toJson();

        expect(json['departureStoreId'], 's-paris');
        expect(json['arrivalStoreId'], 's-cocody');
        expect(json['pickupAddress'], isNot(_free.toJson()));
        expect(json['pickupAddress'], {
          'label': '12 rue Marcadet, 75018 Paris',
          'lat': 48.89,
          'lng': 2.35,
          'street': null,
          'city': 'Paris',
          'postalCode': null,
          'country': 'FR',
        });
        expect(
          (json['deliveryAddress'] as Map)['label'],
          'Rue des Jardins, Cocody',
        );
        // Aucun champ propre au magasin (nom, horaires) dans l'adresse.
        expect((json['pickupAddress'] as Map).containsKey('name'), isFalse);
        expect(json.containsKey('carrierId'), isFalse);
      },
    );

    test('un seul côté avec magasin : seul son identifiant part', () {
      final json = _payload(departureStoreId: 's-paris').toJson();
      expect(json['departureStoreId'], 's-paris');
      expect(json.containsKey('arrivalStoreId'), isFalse);
    });

    test('voyageur du trajet choisi : carrierId part', () {
      final json = _payload(carrierId: 'u-moussa').toJson();
      expect(json['carrierId'], 'u-moussa');
    });
  });

  group('StoreAddressData', () {
    test('reprend l’adresse et la position du magasin', () {
      final a = StoreAddressData(_paris18);
      expect(a.label, '12 rue Marcadet, 75018 Paris');
      expect(a.lat, 48.89);
      expect(a.lng, 2.35);
      expect(a.city, 'Paris');
      expect(a.store.name, 'Magasin de Paris 18e');
      expect(storeIdOf(a), 's-paris');
      expect(storeIdOf(_free), isNull);
      expect(storeIdOf(null), isNull);
    });

    test('magasin sans adresse : son nom sert d’étiquette', () {
      const bare = StoreModel(id: 's-x', name: 'Magasin X');
      expect(StoreAddressData(bare).label, 'Magasin X');
    });

    test('jamais égal à l’adresse libre de même libellé', () {
      final store = StoreAddressData(_paris18);
      final plain = AddressData(
        label: store.label,
        lat: store.lat,
        lng: store.lng,
        city: store.city,
        country: store.country,
      );
      expect(store == plain, isFalse);
      expect(StoreAddressData(_paris18), StoreAddressData(_paris18));
    });
  });

  group('TripStoreUpdate (modification)', () {
    test('edit_without_store_change_sends_no_store_keys', () {
      final same = TripStoreUpdate.between(
        initialDeparture: 's-paris',
        currentDeparture: 's-paris',
        initialArrival: null,
        currentArrival: null,
      );
      expect(same.toJson(), isEmpty);
      expect(same.isEmpty, isTrue);
      expect(TripStoreUpdate.none.toJson(), isEmpty);
    });

    test('edit_remove_sends_remove_flag_not_null', () {
      final json = TripStoreUpdate.between(
        initialDeparture: 's-paris',
        currentDeparture: null,
        initialArrival: 's-cocody',
        currentArrival: null,
      ).toJson();
      expect(json, {'removeDepartureStore': true, 'removeArrivalStore': true});
      // Jamais `null` : pour le back, un identifiant nul veut dire inchangé.
      expect(json.containsKey('departureStoreId'), isFalse);
      expect(json.containsKey('arrivalStoreId'), isFalse);
    });

    test('magasin changé ou ajouté : seul le nouvel identifiant part', () {
      final json = TripStoreUpdate.between(
        initialDeparture: 's-paris',
        currentDeparture: 's-lyon',
        initialArrival: null,
        currentArrival: 's-cocody',
      ).toJson();
      expect(json, {
        'departureStoreId': 's-lyon',
        'arrivalStoreId': 's-cocody',
      });
    });
  });

  group('AnnouncementRemoteDatasource', () {
    late RecordingApi api;
    late AnnouncementRemoteDatasource ds;

    setUp(() {
      api = RecordingApi();
      ds = AnnouncementRemoteDatasource(api.client);
      api.on('POST', '/announcements', _announcementJson);
      api.on('PUT', '/announcements/ann-1', _announcementJson);
    });

    Future<void> update({TripStoreUpdate? stores}) => ds.updateAnnouncement(
      id: 'ann-1',
      departureCity: 'Paris',
      arrivalCity: 'Abidjan',
      departureDate: DateTime(2026, 12, 4),
      departureTime: '10:00',
      pickupAddress: _free,
      deliveryAddress: _delivery,
      availableKg: 20,
      pricePerKg: 8,
      transportMode: TransportMode.plane,
      handoverDeadline: DateTime.utc(2026, 12, 3, 18),
      stores: stores ?? TripStoreUpdate.none,
    );

    test('createAnnouncement envoie magasins et voyageur choisis', () async {
      await ds.createAnnouncement(
        idempotencyKey: 'k',
        departureCity: 'Paris',
        arrivalCity: 'Abidjan',
        departureDate: DateTime(2026, 12, 4),
        departureTime: '10:00',
        pickupAddress: StoreAddressData(_paris18),
        deliveryAddress: _delivery,
        availableKg: 20,
        pricePerKg: 8,
        transportMode: TransportMode.plane,
        handoverDeadline: DateTime.utc(2026, 12, 3, 18),
        departureStoreId: 's-paris',
        carrierId: 'u-moussa',
      );
      final body = api.last.data as Map<String, dynamic>;
      expect(body['departureStoreId'], 's-paris');
      expect(body.containsKey('arrivalStoreId'), isFalse);
      expect(body['carrierId'], 'u-moussa');
    });

    test(
      'updateAnnouncement sans changement de magasin : aucune clé',
      () async {
        await update();
        final body = api.last.data as Map<String, dynamic>;
        for (final key in [
          'departureStoreId',
          'arrivalStoreId',
          'removeDepartureStore',
          'removeArrivalStore',
          'carrierId',
        ]) {
          expect(body.containsKey(key), isFalse, reason: key);
        }
      },
    );

    test('updateAnnouncement retire un magasin par son drapeau', () async {
      await update(
        stores: TripStoreUpdate.between(
          initialDeparture: 's-paris',
          currentDeparture: null,
          initialArrival: null,
          currentArrival: null,
        ),
      );
      final body = api.last.data as Map<String, dynamic>;
      expect(body['removeDepartureStore'], isTrue);
      expect(body.containsKey('departureStoreId'), isFalse);
    });
  });

  group('AnnouncementModel', () {
    test('lit magasins, voyageur et état du porteur', () {
      final a = AnnouncementModel.fromJson({
        ..._announcementJson,
        'departureStore': {
          'id': 's-paris',
          'name': 'Magasin de Paris 18e',
          'addressLabel': '12 rue Marcadet',
          'openNow': true,
          'nextChangeLabel': 'jusqu’à 19h',
        },
        'arrivalStore': {'id': 's-cocody', 'name': 'Cocody'},
        'carrier': {'id': 'u-moussa', 'displayName': 'Moussa D.'},
        'carrierState': 'ASSIGNED',
      });
      expect(a.departureStore?.id, 's-paris');
      expect(a.departureStore?.openNow, isTrue);
      expect(a.arrivalStore?.name, 'Cocody');
      expect(a.carrier?.displayName, 'Moussa D.');
      expect(a.carrier?.initials, 'MD');
      expect(a.carrierState, 'ASSIGNED');
      expect(a.isCompanyTrip, isTrue);
    });

    test('magasin incomplet (sans id ni nom) : annonce lue, magasin null', () {
      final a = AnnouncementModel.fromJson({
        ..._announcementJson,
        'departureStore': {'addressLabel': '12 rue Marcadet'},
        'arrivalStore': {'id': 's-cocody'},
      });
      expect(a.id, 'ann-1');
      expect(a.departureStore, isNull);
      expect(a.arrivalStore, isNull);
    });

    test('ancien back : rien de tout cela, trajet ordinaire', () {
      final a = AnnouncementModel.fromJson(_announcementJson);
      expect(a.departureStore, isNull);
      expect(a.arrivalStore, isNull);
      expect(a.carrier, isNull);
      expect(a.carrierState, isNull);
      expect(a.isCompanyTrip, isFalse);
    });
  });
}
