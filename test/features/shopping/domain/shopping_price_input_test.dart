import 'package:dony/features/shopping/domain/shopping_price_input.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

/// Recette du 17/12 (SEL-10, SEL-11) : prix saisi à la main dans la feuille
/// de précisions d'un article.
void main() {
  group('shoppingSeparatedAmount : règle des fiches produit', () {
    test('le dernier séparateur suivi de 1 ou 2 chiffres est décimal', () {
      expect(shoppingSeparatedAmount('1.299,00'), 1299);
      expect(shoppingSeparatedAmount('1,299.00'), 1299);
      expect(shoppingSeparatedAmount('39.95'), 39.95);
      expect(shoppingSeparatedAmount('39,9'), 39.9);
    });

    test('suivi de 3 chiffres ou plus, il sépare les milliers', () {
      expect(shoppingSeparatedAmount('1.299'), 1299);
      expect(shoppingSeparatedAmount('1,299,000'), 1299000);
    });

    test('autre chose que des chiffres et des séparateurs : nul', () {
      expect(shoppingSeparatedAmount(''), isNull);
      expect(shoppingSeparatedAmount('.5'), isNull);
      expect(shoppingSeparatedAmount('12 €'), isNull);
      expect(shoppingSeparatedAmount('-5'), isNull);
    });
  });

  group('parseShoppingTypedAmount', () {
    test('« 1.299,00 », « 1,299.00 », « 1 299,00 » et « 1299,00 » : 1299', () {
      for (final input in ['1.299,00', '1,299.00', '1 299,00', '1299,00']) {
        expect(parseShoppingTypedAmount(input), 1299, reason: input);
      }
      // Espaces insécables d'un prix copié.
      expect(parseShoppingTypedAmount('1 299,00'), 1299);
      expect(parseShoppingTypedAmount('1 299,00'), 1299);
    });

    test('un seul séparateur est décimal : la touche du clavier', () {
      expect(parseShoppingTypedAmount('39.955'), 39.955);
      expect(parseShoppingTypedAmount('39,955'), 39.955);
      expect(parseShoppingTypedAmount('29,99'), 29.99);
      // Même forme que « 39.955 » : lu 1,299, jamais 1299.
      expect(parseShoppingTypedAmount('1.299'), 1.299);
    });

    test('plusieurs séparateurs : règle des fiches produit', () {
      expect(parseShoppingTypedAmount('1.299.000'), 1299000);
      expect(parseShoppingTypedAmount('1.299.00'), 1299);
      // Pendant la frappe de « 1.299,00 » : aucun refus en chemin.
      expect(parseShoppingTypedAmount('1.299,'), 1299);
      expect(parseShoppingTypedAmount('1.299,0'), 1299);
    });

    test('illisible : nul', () {
      for (final input in ['', '   ', ',', '.', '1,,', '1.,5', 'abc', ',5']) {
        expect(parseShoppingTypedAmount(input), isNull, reason: input);
      }
    });
  });

  group('readShoppingPriceInput', () {
    ShoppingPriceInput read(String raw) =>
        readShoppingPriceInput(raw, max: kShoppingItemMaxPrice);

    test('champ vide : ni montant ni raison', () {
      expect(read(''), (amount: null, issue: null));
      expect(read('  '), (amount: null, issue: null));
    });

    test('montant recevable, arrondi au centime', () {
      expect(read('1.299,00'), (amount: 1299.0, issue: null));
      expect(read('1,299.00'), (amount: 1299.0, issue: null));
      expect(read('1 299,00'), (amount: 1299.0, issue: null));
      expect(read('100000'), (amount: 100000.0, issue: null));
      expect(read('39.955'), (amount: 39.96, issue: null));
    });

    test('au-delà de 100 000 : plafond, distinct du montant nul', () {
      expect(read('100000,01'), (
        amount: null,
        issue: ShoppingPriceInputIssue.tooHigh,
      ));
      expect(read('1.299.000'), (
        amount: null,
        issue: ShoppingPriceInputIssue.tooHigh,
      ));
    });

    test('nul, arrondi à 0 ou illisible : supérieur à 0', () {
      for (final input in ['0', '0,00', '0,004', ',', '1,,']) {
        expect(read(input), (
          amount: null,
          issue: ShoppingPriceInputIssue.notPositive,
        ), reason: input);
      }
    });

    test('sans plafond : aucun montant n est trop haut', () {
      expect(readShoppingPriceInput('250000'), (amount: 250000.0, issue: null));
    });
  });
}
