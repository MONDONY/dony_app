import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:flutter_test/flutter_test.dart';

/// Carte de trajet telle que la sert `shopping-trips` (AnnouncementSearchResponse
/// sans adresse de remise ni d'arrivée).
Map<String, dynamic> _trip(String id) => {
  'id': id,
  'travelerId': 'trav-1',
  'departureCity': 'Paris',
  'arrivalCity': 'Abidjan',
  'departureCountryCode': 'FR',
  'arrivalCountryCode': 'CI',
  'departureFlag': '🇫🇷',
  'arrivalFlag': '🇨🇮',
  'departureDate': '2027-01-12',
  'departureTime': '10:30',
  'availableKg': 10.0,
  'totalKg': 23.0,
  'pricePerKg': 12.0,
  'status': 'ACTIVE',
  'transportMode': 'PLANE',
  'acceptedPaymentMethods': ['STRIPE', 'MOBILE_MONEY'],
  'currency': 'EUR',
  'traveler': {'id': 'trav-1', 'firstName': 'Moussa', 'kycVerified': true},
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

Map<String, dynamic> _body({
  Object? trips,
  String deliveryDate = '2027-01-09',
}) => {
  'deliveryDate': deliveryDate,
  'deliveryDateMin': '2026-12-25',
  'deliveryDateMax': '2027-01-09',
  'earliestDeparture': '2027-01-11',
  'slowDelivery': true,
  'trips':
      trips ??
      {
        'content': [_trip('a'), _trip('b')],
        'page': 0,
        'size': 20,
        'totalElements': 2,
        'totalPages': 1,
      },
};

void main() {
  test('reads dates, slow flag and trips of the back response', () {
    final page = ShoppingTripsPage.fromJson(_body());
    expect(page.deliveryDate, DateTime(2027, 1, 9));
    expect(page.deliveryDateMin, DateTime(2026, 12, 25));
    expect(page.deliveryDateMax, DateTime(2027, 1, 9));
    expect(page.earliestDeparture, DateTime(2027, 1, 11));
    expect(page.slowDelivery, isTrue);
    expect([for (final t in page.trips) t.id], ['a', 'b']);
    expect(page.hasMore, isFalse);
    expect(page.page, 0);
    final first = page.trips.first;
    expect(first.departureCountryCode, 'FR');
    expect(first.arrivalCountryCode, 'CI');
    expect(first.pickupAddress, isNull);
    expect(first.deliveryAddress, isNull);
    expect(first.acceptedPaymentMethods, contains(BidPaymentMethod.stripe));
  });

  test('hasMore follows totalPages', () {
    final page = ShoppingTripsPage.fromJson(
      _body(
        trips: {
          'content': [_trip('a')],
          'page': 1,
          'size': 1,
          'totalElements': 3,
          'totalPages': 3,
        },
      ),
    );
    expect(page.hasMore, isTrue);
    expect(page.page, 1);
  });

  test('an unreadable trip is dropped, the rest is kept', () {
    final page = ShoppingTripsPage.fromJson(
      _body(
        trips: {
          'content': [
            _trip('a'),
            {'id': 42},
            'x',
          ],
          'page': 0,
          'size': 20,
          'totalPages': 1,
        },
      ),
    );
    expect([for (final t in page.trips) t.id], ['a']);
  });

  test('missing trips block gives an empty page', () {
    final body = _body()..remove('trips');
    final page = ShoppingTripsPage.fromJson(body);
    expect(page.trips, isEmpty);
    expect(page.hasMore, isFalse);
  });

  test('a missing or unreadable date is a FormatException', () {
    expect(
      () => ShoppingTripsPage.fromJson(_body()..remove('earliestDeparture')),
      throwsFormatException,
    );
    expect(
      () => ShoppingTripsPage.fromJson(_body(deliveryDate: 'demain')),
      throwsFormatException,
    );
  });

  test('toString carries no city nor id', () {
    final text = ShoppingTripsPage.fromJson(_body()).toString();
    expect(text, isNot(contains('Paris')));
    expect(text, isNot(contains('trav-1')));
  });

  test('poids maximum par commande : lu par trajet, rien pour les autres ni '
      'pour une valeur illisible', () {
    final page = ShoppingTripsPage.fromJson({
      ..._body(),
      'options': const [
        {'tripId': 'a', 'maxKg': 5},
        {'tripId': 'b', 'maxKg': null},
        {'tripId': 3, 'maxKg': 4},
        'texte',
      ],
    });
    expect(page.maxKgByTrip, {'a': 5.0});
    // Ancien back : aucune option.
    expect(ShoppingTripsPage.fromJson(_body()).maxKgByTrip, isEmpty);
  });
}
