import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _trip(String id) => {
  'id': id,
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
};

void main() {
  test('départs, dates limites et boutiques en retard', () {
    final page = ShoppingDeparturesPage.fromJson({
      'departures': [
        {
          'trip': _trip('a'),
          'shops': const [
            {'merchantCode': 'zara', 'orderBefore': '2026-12-27'},
            {'merchantCode': 'amazon', 'orderBefore': '2026-12-29'},
          ],
          'lateMerchantCodes': const ['shein', 'other'],
        },
      ],
      'page': 0,
      'hasMore': true,
    });

    final departure = page.departures.single;
    expect(departure.trip.id, 'a');
    expect(departure.orderBefore, {
      'zara': DateTime(2026, 12, 27),
      'amazon': DateTime(2026, 12, 29),
    });
    expect(departure.orderBefore.keys, ['zara', 'amazon']);
    expect(departure.lateMerchants, ['shein', 'other']);
    expect(page.hasMore, isTrue);
  });

  test('départ illisible ou sans boutique à temps : écarté, le reste sert', () {
    final page = ShoppingDeparturesPage.fromJson({
      'departures': [
        'texte',
        const {'trip': null, 'shops': <Object>[]},
        {'trip': _trip('sans-boutique'), 'shops': const <Object>[]},
        const {
          'trip': {'id': 3},
          'shops': [
            {'merchantCode': 'zara', 'orderBefore': '2026-12-27'},
          ],
        },
        {
          'trip': _trip('bon'),
          'shops': const [
            7,
            {'merchantCode': 'zara', 'orderBefore': 'bientôt'},
            {'merchantCode': 'hm', 'orderBefore': '2026-12-27'},
          ],
        },
      ],
    });

    expect(page.departures.map((d) => d.trip.id), ['bon']);
    expect(page.departures.single.orderBefore.keys, ['hm']);
    expect(page.hasMore, isFalse);
  });

  test('réponse sans la liste : erreur, jamais « personne ne part »', () {
    expect(
      () => ShoppingDeparturesPage.fromJson(const {'departures': null}),
      throwsFormatException,
    );
  });
}
