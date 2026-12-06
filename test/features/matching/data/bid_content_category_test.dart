import 'package:dony/features/matching/data/bid_content_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('joinBidContentCategories', () {
    test('joint par « , » quand tout tient', () {
      expect(
        joinBidContentCategories(['Vêtements', 'Documents', 'Valise']),
        'Vêtements, Documents, Valise',
      );
    });

    test('vide sans partie', () {
      expect(joinBidContentCategories(const []), '');
    });

    test('ne dépasse jamais 500 caractères (limite du back)', () {
      final parts = [
        for (var i = 0; i < 6; i++) 'Catégorie $i ${'x' * 80}',
        'y' * 150,
      ];
      final joined = joinBidContentCategories(parts);
      expect(joined.length, lessThanOrEqualTo(kBidContentCategoryMaxLength));
      // Les premières parties restent entières.
      expect(joined, startsWith('${parts[0]}, ${parts[1]}'));
    });

    test('coupe la partie qui déborde, laisse les suivantes', () {
      final joined = joinBidContentCategories([
        'aaaa',
        'bbbbbbbb',
        'cc',
      ], max: 10);
      expect(joined, 'aaaa, bbbb');
    });

    test('limite atteinte pile : les suivantes sont ignorées', () {
      expect(joinBidContentCategories(['abcd', 'ef'], max: 4), 'abcd');
    });
  });
}
