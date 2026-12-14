import 'package:dony/features/shopping/domain/shopping_merchant_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  const expected = {
    'fashion': ('Mode', 'Fashion'),
    'electronics': ('Électronique', 'Electronics'),
    'beauty': ('Beauté', 'Beauty'),
    'home': ('Maison', 'Home'),
    'sport': ('Sport', 'Sports'),
    'other': ('Autre', 'Other'),
  };

  group('shoppingCategoryLabel', () {
    for (final entry in expected.entries) {
      test('${entry.key} : français et anglais, deux mots différents', () {
        expect(shoppingCategoryLabel(fr, entry.key), entry.value.$1);
        expect(shoppingCategoryLabel(en, entry.key), entry.value.$2);
        expect(
          shoppingCategoryLabel(en, entry.key),
          isNot(shoppingCategoryLabel(fr, entry.key)),
        );
      });
    }

    test('un code inconnu est affiché tel quel dans les deux langues', () {
      expect(shoppingCategoryLabel(fr, 'garden'), 'garden');
      expect(shoppingCategoryLabel(en, 'garden'), 'garden');
      expect(shoppingCategoryLabel(fr, ''), '');
    });
  });
}
