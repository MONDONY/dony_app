import 'package:dony/features/shopping/domain/shopping_weight_estimate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_reserve_test_helpers.dart';

void main() {
  group('poids d’un article d’après son nom', () {
    for (final (name, kg) in [
      ('Robe longue plissée', 0.4),
      ('ROBES D’ÉTÉ', 0.4),
      ('Baskets en toile', 1.0),
      ('Manteau en laine', 1.2),
      ('Manteaux femme', 1.2),
      ('T-shirt col rond', 0.2),
      ('Tee-shirt', 0.2),
      ('Oxford shirt', 0.3),
      ('Summer dresses', 0.4),
      ('Women’s watches', 0.1),
      ('Chaussettes hautes', 0.1),
      ('Bottines à talons', 1.4),
      ('Sac à dos', 0.8),
      ('Tennis blanches', 1.0),
      // Deux types dans le nom : le plus lourd.
      ('Veste en jean', 0.8),
      // Le mot entier seulement : « basketball » n'est pas une chaussure.
      ('Ballon de basketball', kShoppingDefaultItemKg),
      ('Conquérant Lot de 5 Cahiers Spirales', kShoppingDefaultItemKg),
      ('', kShoppingDefaultItemKg),
    ]) {
      test('« $name » : $kg kg', () => expect(shoppingItemKgOf(name), kg));
    }
  });

  group('poids proposé', () {
    test('une robe et des baskets : 1,5 kg', () {
      expect(
        estimateShoppingWeightKg([
          reserveItem('Robe longue plissée'),
          reserveItem('Baskets en toile'),
        ], maxKg: 23),
        1.5,
      );
    });

    test('la quantité compte, puis le demi-kilo supérieur', () {
      expect(
        estimateShoppingWeightKg([
          reserveItem('T-shirt', quantity: 6),
        ], maxKg: 23),
        1.5,
      );
      expect(estimateShoppingWeightKg([reserveItem('T-shirt')], maxKg: 23), .5);
      // Pile sur un demi-kilo : rien de plus.
      expect(estimateShoppingWeightKg([reserveItem('Baskets')], maxKg: 23), 1);
    });

    test('jamais plus que la place du voyageur ; rien sans article', () {
      final coats = [reserveItem('Manteau', quantity: 5)];
      expect(estimateShoppingWeightKg(coats, maxKg: 4), 4);
      expect(estimateShoppingWeightKg(const [], maxKg: 4), 0);
    });
  });
}
