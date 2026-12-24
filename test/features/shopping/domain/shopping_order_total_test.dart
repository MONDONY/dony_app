import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/features/shopping/domain/shopping_order_total.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_reserve_test_helpers.dart';

void main() {
  tearDown(ActiveRates.resetForTest);

  test('même devise que le trajet : somme exacte, quantités comprises', () {
    expect(
      ShoppingItemsTotal.of([
        reserveItem('Robe'),
        reserveItem('Baskets', price: 17.99, quantity: 2),
      ], currencyCode: 'eur'),
      const ShoppingItemsPriced(75.93),
    );
  });

  test('un article sans prix : pas de total, et combien il en manque', () {
    expect(
      ShoppingItemsTotal.of([
        reserveItem('Robe'),
        reserveItem('Baskets', price: null),
      ], currencyCode: 'EUR'),
      const ShoppingItemsUnpriced(1),
    );
    expect(
      ShoppingItemsTotal.of(const [], currencyCode: 'EUR'),
      const ShoppingItemsUnpriced(0),
    );
  });

  test('autre devise : converti au taux du serveur, « environ »', () {
    ActiveRates.setServerRates({'XOF': 655.957});
    expect(
      ShoppingItemsTotal.of([
        reserveItem('Robe', price: 10),
        reserveItem('Sac', price: 5000, currency: 'XOF'),
      ], currencyCode: 'XOF'),
      const ShoppingItemsPriced(11560, approximate: true),
    );
  });

  test('taux inconnu ou devise hors catalogue : pas de total inventé', () {
    expect(
      ShoppingItemsTotal.of([reserveItem('Robe')], currencyCode: 'XOF'),
      const ShoppingItemsUnpriced(0),
    );
    expect(
      ShoppingItemsTotal.of([
        reserveItem('Robe', currency: 'SEK'),
      ], currencyCode: 'EUR'),
      const ShoppingItemsUnpriced(0),
    );
  });
}
