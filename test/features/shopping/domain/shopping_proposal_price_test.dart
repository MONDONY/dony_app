import 'package:dony/core/pricing/commission_rate.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_price.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/commission_grid_test_doubles.dart';

AnnouncementModel _trip({double? pricePerKg = 20, String currency = 'EUR'}) =>
    AnnouncementModel(
      id: 'trip-1',
      travelerId: 't-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2026, 12, 30),
      availableKg: 10,
      totalKg: 20,
      pricePerKg: pricePerKg,
      // Sous grille, le serveur sert le prix affiché AU NET : il ne doit
      // jamais servir de total.
      pricePerKgDisplay: pricePerKg,
      currency: currency,
      status: 'ACTIVE',
      createdAt: DateTime(2026, 12),
      updatedAt: DateTime(2026, 12),
    );

void main() {
  group(
    'grille de commission en vigueur : brut = net + frais de la grille',
    () {
      test('2 kg à 20 € : net 40 €, frais 7 % 2,80 €, total 42,80 €', () {
        useTestCommissionGrid();
        expect(shoppingProposalSuggestedTotal(_trip(), 2), 42.80);
        expect(shoppingProposalPricePerKg(_trip(), 2), 21.40);
      });

      test('petit poids : le minimum de frais de la devise s\'applique', () {
        useTestCommissionGrid();
        // 0,5 kg à 8 € : net 4 €, 7 % = 0,28 € sous le minimum de 1 €.
        expect(shoppingProposalSuggestedTotal(_trip(pricePerKg: 8), 0.5), 5.00);
      });

      test('net calculé comme le back (décimal exact, HALF_UP)', () {
        useTestCommissionGrid();
        // 1,15 kg à 8,50 € : 9,775 → 9,78 net (le double donnerait 9,77),
        // frais au minimum 1 €, total 10,78 €.
        expect(
          shoppingProposalSuggestedTotal(_trip(pricePerKg: 8.5), 1.15),
          10.78,
        );
      });

      test('franc CFA : unité mineure 0', () {
        useTestCommissionGrid();
        // 2 kg à 5 000 XOF : net 10 000, 7 % = 700 (au-dessus du minimum 650).
        expect(
          shoppingProposalSuggestedTotal(
            _trip(pricePerKg: 5000, currency: 'XOF'),
            2,
          ),
          10700,
        );
      });
    },
  );

  group('sans grille : taux unique historique', () {
    setUp(() => setDonyCommissionRate(0.12));
    tearDown(() => setDonyCommissionRate(kDonyCommissionRateDefault));

    test('2 kg à 8 € : 16 € × 1,12 = 17,92 €', () {
      expect(shoppingProposalSuggestedTotal(_trip(pricePerKg: 8), 2), 17.92);
    });
  });

  test('sans prix au kilo ni poids : rien à proposer', () {
    expect(shoppingProposalSuggestedTotal(_trip(pricePerKg: null), 2), isNull);
    expect(shoppingProposalSuggestedTotal(_trip(), 0), isNull);
    expect(shoppingProposalPricePerKg(_trip(pricePerKg: 0), 1), isNull);
  });
}
