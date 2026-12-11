import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_city.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockPickups extends Mock implements PickupAddressRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

AddressData _addr(
  String label, {
  String? city = 'Paris',
  double lat = 48.8566,
  double lng = 2.3522,
}) => AddressData(label: label, lat: lat, lng: lng, city: city);

AnnouncementModel _trip(
  String id, {
  AddressData? pickup,
  AddressData? delivery,
  required DateTime createdAt,
}) => AnnouncementModel(
  id: id,
  travelerId: 'me',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2027),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 5,
  status: 'ACTIVE',
  createdAt: createdAt,
  updatedAt: createdAt,
  pickupAddress: pickup,
  deliveryAddress: delivery,
);

PickupAddress _saved(
  String id,
  String label, {
  String city = 'Paris',
  bool isDefault = false,
  double? lat,
  double? lng,
}) => PickupAddress(
  id: id,
  label: label,
  street: '',
  postalCode: '',
  city: city,
  country: 'FR',
  latitude: lat,
  longitude: lng,
  isDefault: isDefault,
);

StoreModel _store(String id, String city, {String status = 'ACTIVE'}) =>
    StoreModel(
      id: id,
      name: 'Magasin $id',
      addressLabel: '$id rue du Magasin, $city',
      city: city,
      lat: 10.0 + id.length,
      lng: 20.0,
      status: status,
    );

void main() {
  late _MockPickups pickups;
  late _MockAnnouncements announcements;
  late _MockAnalytics analytics;

  setUp(() {
    pickups = _MockPickups();
    announcements = _MockAnnouncements();
    analytics = _MockAnalytics();
    when(() => pickups.getAll()).thenAnswer((_) async => const []);
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
    );
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  TripAddressSuggestionsCubit build() =>
      TripAddressSuggestionsCubit(pickups, announcements, analytics);

  void trips(List<AnnouncementModel> list) {
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async => (announcements: list, totalElements: list.length),
    );
  }

  group('options', () {
    test('options keep only arrival city', () async {
      trips([
        _trip(
          't1',
          createdAt: DateTime(2026, 5),
          delivery: _addr('Almadies, Dakar', city: 'Dakar', lat: 14.74),
        ),
        _trip(
          't2',
          createdAt: DateTime(2026, 6),
          delivery: _addr('Rue Mouzinho, Abidjan', city: 'Abidjan', lat: 5.3),
        ),
      ]);
      final c = build();
      await c.load();

      final dakar = c.optionsFor(city: 'Dakar', side: TripAddressSide.delivery);
      expect(dakar.map((o) => o.address.label), ['Almadies, Dakar']);
      expect(
        c.optionsFor(city: 'Abidjan', side: TripAddressSide.delivery),
        hasLength(1),
      );
      expect(
        c.optionsFor(city: 'Bamako', side: TripAddressSide.delivery),
        isEmpty,
      );
    });

    test(
      'city match ignores case, accents and what follows the comma',
      () async {
        trips([
          _trip(
            't1',
            createdAt: DateTime(2026, 5),
            pickup: _addr('1 rue A', city: 'Saint-Étienne'),
          ),
        ]);
        final c = build();
        await c.load();

        expect(
          c.optionsFor(
            city: 'saint-etienne, France',
            side: TripAddressSide.pickup,
          ),
          hasLength(1),
        );
      },
    );

    test('address without a city is matched on its label', () async {
      trips([
        _trip(
          't1',
          createdAt: DateTime(2026, 5),
          pickup: _addr('12 rue de la Paix, 75002 Paris, France', city: null),
        ),
        _trip(
          't2',
          createdAt: DateTime(2026, 4),
          pickup: _addr('3 chemin des Vignes, Lyon', city: null, lat: 45.7),
        ),
      ]);
      final c = build();
      await c.load();

      expect(
        c
            .optionsFor(city: 'Paris', side: TripAddressSide.pickup)
            .map((o) => o.address.label),
        ['12 rue de la Paix, 75002 Paris, France'],
      );
    });

    test(
      'pickup side reads pickup addresses, delivery side delivery ones',
      () async {
        trips([
          _trip(
            't1',
            createdAt: DateTime(2026, 5),
            pickup: _addr('Dépôt Paris'),
            delivery: _addr('Retrait Paris', lat: 48.9),
          ),
        ]);
        final c = build();
        await c.load();

        expect(
          c
              .optionsFor(city: 'Paris', side: TripAddressSide.pickup)
              .map((o) => o.address.label),
          ['Dépôt Paris'],
        );
        expect(
          c
              .optionsFor(city: 'Paris', side: TripAddressSide.delivery)
              .map((o) => o.address.label),
          ['Retrait Paris'],
        );
      },
    );

    test('stores first for company, then trips, then saved', () async {
      trips([
        _trip(
          't1',
          createdAt: DateTime(2026, 5),
          pickup: _addr('Ancien dépôt'),
        ),
      ]);
      when(
        () => pickups.getAll(),
      ).thenAnswer((_) async => [_saved('s1', 'Maison', lat: 48.9, lng: 2.4)]);
      final c = build();
      await c.load();

      final options = c.optionsFor(
        city: 'Paris',
        side: TripAddressSide.pickup,
        stores: [_store('m1', 'Paris'), _store('x', 'Lyon')],
      );

      expect(options.map((o) => o.source), [
        AddressOptionSource.store,
        AddressOptionSource.recent,
        AddressOptionSource.saved,
      ]);
      expect(options.first.address, isA<StoreAddressData>());
      expect(storeIdOf(options.first.address), 'm1');
    });

    test('archived stores are not proposed', () async {
      final c = build();
      await c.load();

      expect(
        c.optionsFor(
          city: 'Paris',
          side: TripAddressSide.pickup,
          stores: [_store('m1', 'Paris', status: 'ARCHIVED')],
        ),
        isEmpty,
      );
    });

    test('default saved address comes first', () async {
      when(() => pickups.getAll()).thenAnswer(
        (_) async => [
          _saved('s1', 'Bureau', lat: 48.9, lng: 2.4),
          _saved('s2', 'Maison', isDefault: true, lat: 48.8, lng: 2.3),
        ],
      );
      final c = build();
      await c.load();

      final labels = c
          .optionsFor(city: 'Paris', side: TripAddressSide.pickup)
          .map((o) => o.address.label)
          .toList();
      expect(labels, ['Maison, Paris', 'Bureau, Paris']);
    });

    test('dedupes same place (label or less than 50 m)', () async {
      trips([
        _trip(
          't1',
          createdAt: DateTime(2026, 6),
          pickup: _addr('12 Rue de la Paix'),
        ),
        // Même libellé, casse et ponctuation différentes, ailleurs.
        _trip(
          't2',
          createdAt: DateTime(2026, 5),
          pickup: _addr('12 rue de la paix!', lat: 48.9, lng: 2.4),
        ),
        // Libellé différent mais à 20 m.
        _trip(
          't3',
          createdAt: DateTime(2026, 4),
          pickup: _addr('Près de la Paix', lat: 48.85678, lng: 2.35222),
        ),
        // Libellé différent, à 1 km.
        _trip(
          't4',
          createdAt: DateTime(2026, 3),
          pickup: _addr('Autre rue', lat: 48.8666),
        ),
      ]);
      final c = build();
      await c.load();

      final labels = c
          .optionsFor(city: 'Paris', side: TripAddressSide.pickup)
          .map((o) => o.address.label)
          .toList();
      expect(labels, ['12 Rue de la Paix', 'Autre rue']);
    });

    test('a saved address equal to a trip address is not repeated', () async {
      trips([
        _trip(
          't1',
          createdAt: DateTime(2026, 5),
          pickup: _addr('Maison, Paris'),
        ),
      ]);
      when(
        () => pickups.getAll(),
      ).thenAnswer((_) async => [_saved('s1', 'Maison')]);
      final c = build();
      await c.load();

      expect(
        c.optionsFor(city: 'Paris', side: TripAddressSide.pickup),
        hasLength(1),
      );
    });

    test(
      'saved addresses without coordinates are deduped by label only',
      () async {
        when(() => pickups.getAll()).thenAnswer(
          (_) async => [_saved('s1', 'Maison'), _saved('s2', 'Bureau')],
        );
        final c = build();
        await c.load();

        expect(
          c.optionsFor(city: 'Paris', side: TripAddressSide.pickup),
          hasLength(2),
        );
      },
    );

    test('max 3', () async {
      trips([
        for (var i = 0; i < 5; i++)
          _trip(
            't$i',
            createdAt: DateTime(2026, i + 1),
            pickup: _addr('Adresse $i', lat: 48.0 + i, lng: 2.0),
          ),
      ]);
      final c = build();
      await c.load();

      expect(
        c.optionsFor(city: 'Paris', side: TripAddressSide.pickup),
        hasLength(3),
      );
    });

    test('last used is newest trip', () async {
      trips([
        _trip(
          'old',
          createdAt: DateTime(2026),
          pickup: _addr('Vieux dépôt', lat: 48.0),
        ),
        _trip(
          'new',
          createdAt: DateTime(2026, 9),
          pickup: _addr('Dépôt récent', lat: 49.0),
        ),
      ]);
      final c = build();
      await c.load();

      final options = c.optionsFor(city: 'Paris', side: TripAddressSide.pickup);
      expect(options.map((o) => o.address.label), [
        'Dépôt récent',
        'Vieux dépôt',
      ]);
      expect(options.map((o) => o.lastUsed), [true, false]);
    });

    test('no city, no options', () async {
      trips([_trip('t', createdAt: DateTime(2026), pickup: _addr('A'))]);
      final c = build();
      await c.load();

      expect(c.optionsFor(city: '  ', side: TripAddressSide.pickup), isEmpty);
    });
  });

  group('loading', () {
    test('repository failure yields no options and search field', () async {
      when(() => pickups.getAll()).thenThrow(Exception('boom'));
      when(() => announcements.getMyAnnouncements()).thenThrow(Exception('x'));
      final c = build();
      await c.load();

      expect(c.state.loaded, isTrue);
      expect(
        c.optionsFor(city: 'Paris', side: TripAddressSide.pickup),
        isEmpty,
      );
    });

    test('one failing source does not hide the other', () async {
      when(() => announcements.getMyAnnouncements()).thenThrow(Exception('x'));
      when(
        () => pickups.getAll(),
      ).thenAnswer((_) async => [_saved('s1', 'Maison', lat: 48.9, lng: 2.4)]);
      final c = build();
      await c.load();

      expect(
        c.optionsFor(city: 'Paris', side: TripAddressSide.pickup),
        hasLength(1),
      );

      // Et l'inverse.
      when(() => pickups.getAll()).thenThrow(Exception('boom'));
      trips([_trip('t1', createdAt: DateTime(2026), pickup: _addr('Dépôt'))]);
      final d = build();
      await d.load();
      expect(
        d.optionsFor(city: 'Paris', side: TripAddressSide.pickup),
        hasLength(1),
      );
    });

    test('company without stores gets no store option', () async {
      final c = build();
      await c.load();

      expect(
        c.optionsFor(
          city: 'Paris',
          side: TripAddressSide.pickup,
        ),
        isEmpty,
      );
    });

    test('loads once', () async {
      final c = build();
      await c.load();
      await c.load();

      verify(() => pickups.getAll()).called(1);
      verify(() => announcements.getMyAnnouncements()).called(1);
    });

    test('does not emit once closed', () async {
      final c = build();
      final future = c.load();
      await c.close();
      await future;

      expect(c.state.loaded, isFalse);
    });
  });

  group('analytics', () {
    test('chosen emits trip_address_option_chosen with side and source', () {
      build().chosen(TripAddressSide.delivery, TripAddressChoice.search);

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripAddressOptionChosen,
          properties: {'side': 'delivery', 'source': 'search'},
        ),
      ).called(1);
    });

    test('option sources map to analytics sources', () {
      expect(
        TripAddressChoice.fromOption(AddressOptionSource.store).analytics,
        'store',
      );
      expect(
        TripAddressChoice.fromOption(AddressOptionSource.recent).analytics,
        'recent',
      );
      expect(
        TripAddressChoice.fromOption(AddressOptionSource.saved).analytics,
        'saved',
      );
      expect(TripAddressChoice.position.analytics, 'position');
      expect(TripAddressSide.pickup.analytics, 'pickup');
    });
  });

  group('city helpers', () {
    test('sameTripCity accepts whole-word containment only', () {
      expect(sameTripCity('Paris', 'Paris 8e Arrondissement'), isTrue);
      expect(sameTripCity('Dakar', 'Dakar, Sénégal'), isTrue);
      expect(sameTripCity('Lyon', 'Villeurbanne'), isFalse);
      expect(sameTripCity('Paris', 'Parisot'), isFalse);
      expect(sameTripCity('', 'Paris'), isFalse);
      expect(sameTripCity(null, null), isFalse);
    });

    test('addressMatchesCity keeps everything when the city is empty', () {
      expect(addressMatchesCity(_addr('X', city: 'Lyon'), null), isTrue);
      expect(addressMatchesCity(_addr('X', city: 'Lyon'), ' '), isTrue);
      expect(addressMatchesCity(_addr('X', city: 'Lyon'), 'Paris'), isFalse);
    });

    test('sameTripPlace ignores unknown positions', () {
      final a = _addr('Adresse A', lat: 0, lng: 0);
      final b = _addr('Adresse B', lat: 0, lng: 0);
      expect(sameTripPlace(a, b), isFalse);
      expect(sameTripPlace(a, _addr('adresse a', lat: 0, lng: 0)), isTrue);
    });

    test('distanceInMeters is about 111 km per degree of latitude', () {
      final d = distanceInMeters(0, 0, 1, 0);
      expect(d, closeTo(111195, 200));
    });
  });
}
