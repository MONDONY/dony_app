import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';
import 'package:flutter_test/flutter_test.dart';

AnnouncementModel _trip(
  String departure,
  String arrival, {
  String? from = 'FR',
  String? to = 'SN',
}) => AnnouncementModel(
  id: 'a1',
  travelerId: 'trav-1',
  departureCity: departure,
  arrivalCity: arrival,
  departureCountryCode: from,
  arrivalCountryCode: to,
  departureDate: DateTime(2026, 9),
  availableKg: 20,
  totalKg: 23,
  pricePerKg: 7,
  status: 'ACTIVE',
  transportMode: TransportMode.plane,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  group('isNearbyTrip', () {
    bool nearby(
      AnnouncementModel trip,
      String departure,
      String arrival, {
      String? from = 'FR',
      String? to = 'SN',
    }) => isNearbyTrip(
      trip,
      departureCity: departure,
      arrivalCity: arrival,
      departureCountryCode: from,
      arrivalCountryCode: to,
    );
    final parisDakar = _trip('Paris', 'Dakar');

    test('une ville identique, l\'autre dans le même pays', () {
      expect(nearby(parisDakar, 'Paris', 'Thiès'), isTrue);
      expect(nearby(parisDakar, 'Lyon', 'Dakar'), isTrue);
      expect(nearby(parisDakar, ' paris , France', 'Thiès'), isTrue);
      expect(
        nearby(_trip('Paris', 'Dakar', from: 'fr', to: 'sn'), 'Paris', 'Thiès'),
        isTrue,
      );
    });

    test('mêmes villes, ou deux villes différentes', () {
      expect(nearby(parisDakar, 'Paris', 'Dakar'), isFalse);
      expect(nearby(parisDakar, 'Lyon', 'Thiès'), isFalse);
    });

    test('autre pays, sens inverse ou pays inconnu', () {
      expect(nearby(parisDakar, 'Paris', 'Abidjan', to: 'CI'), isFalse);
      expect(
        nearby(parisDakar, 'Dakar', 'Paris', from: 'SN', to: 'FR'),
        isFalse,
      );
      expect(nearby(parisDakar, 'Paris', 'Thiès', to: null), isFalse);
      expect(
        nearby(_trip('Paris', 'Dakar', from: null), 'Paris', 'Thiès'),
        isFalse,
      );
    });

    test('trajet à l\'intérieur d\'un seul pays', () {
      expect(
        nearby(
          _trip('Paris', 'Lyon', to: 'FR'),
          'Paris',
          'Marseille',
          to: 'FR',
        ),
        isFalse,
      );
    });
  });

  group('TripCityGap.between', () {
    TripCityGap? gap(
      String? tripFrom,
      String? tripTo,
      String from,
      String to,
    ) => TripCityGap.between(
      tripDeparture: tripFrom,
      tripArrival: tripTo,
      requestDeparture: from,
      requestArrival: to,
    );

    test('nomme la ville qui diffère, sans le pays', () {
      expect(
        gap('Paris', 'Dakar, Sénégal', 'Paris', 'Thiès'),
        const TripCityGap(
          side: TripCityGapSide.arrival,
          tripCity: 'Dakar',
          requestCity: 'Thiès',
        ),
      );
      expect(
        gap('Paris', 'Dakar', 'Lyon', 'Dakar'),
        const TripCityGap(
          side: TripCityGapSide.departure,
          tripCity: 'Paris',
          requestCity: 'Lyon',
        ),
      );
    });

    test('rien à signaler', () {
      expect(gap('Paris', 'Dakar', 'paris', 'DAKAR'), isNull);
      expect(gap('Paris', 'Dakar', 'Lyon', 'Thiès'), isNull);
      expect(gap(null, 'Dakar', 'Paris', 'Thiès'), isNull);
      expect(gap('Paris', '', 'Paris', 'Thiès'), isNull);
    });
  });
}
