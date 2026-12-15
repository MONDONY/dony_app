import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

// Libellé du prix d'un article : « ≈ converti (original) » ou le prix
// d'origine seul ; ligne d'extras « Quantité 2 · M, bleu ».
void main() {
  late AppLocalizations fr;
  late AppLocalizations en;

  setUpAll(() async {
    fr = await AppLocalizations.delegate.load(AppL10n.fr);
    en = await AppLocalizations.delegate.load(AppL10n.en);
  });

  tearDown(ActiveRates.resetForTest);

  String nbsp(String s) => s.replaceAll(RegExp('[  ]'), ' ');

  test('FR label is exactly ≈ 26 205 F CFA (39,95 €)', () {
    ActiveRates.setServerRates({'XOF': 655.957});
    final label = shoppingPriceLabel(
      fr,
      39.95,
      'EUR',
      reader: SupportedCurrency.xof,
    );
    expect(nbsp(label), nbsp('≈ 26 205 F CFA (39,95 €)'));
  });

  test('EN label keeps ≈ converted (original)', () {
    ActiveRates.setServerRates({'XOF': 655.957});
    final label = shoppingPriceLabel(
      en,
      39.95,
      'EUR',
      reader: SupportedCurrency.xof,
    );
    expect(label, startsWith('≈ '));
    expect(label, endsWith('(${shoppingFormatPrice(39.95, 'EUR')})'));
  });

  test('without conversion the original price shows alone, no ≈', () {
    final label = shoppingPriceLabel(
      fr,
      39.95,
      'EUR',
      reader: SupportedCurrency.usd,
    );
    expect(label, shoppingFormatPrice(39.95, 'EUR'));
    expect(label, isNot(contains('≈')));
    expect(
      shoppingPriceLabel(fr, 120, 'SEK', reader: SupportedCurrency.xof),
      shoppingFormatPrice(120, 'SEK'),
    );
    // Relais gardé sur la ligne d'article.
    expect(
      ShoppingItemRow.formatPrice(120, 'SEK'),
      shoppingFormatPrice(120, 'SEK'),
    );
  });

  test('extras label', () {
    expect(shoppingItemExtrasLabel(fr, quantity: 1), isNull);
    expect(shoppingItemExtrasLabel(fr, quantity: 1, options: '  '), isNull);
    expect(
      shoppingItemExtrasLabel(fr, quantity: 2, options: 'M, bleu'),
      'Quantité 2 · M, bleu',
    );
    expect(shoppingItemExtrasLabel(fr, quantity: 2), 'Quantité 2');
    expect(
      shoppingItemExtrasLabel(fr, quantity: 1, options: 'M, bleu'),
      'M, bleu',
    );
    expect(shoppingItemExtrasLabel(en, quantity: 3, options: 'L'), 'Qty 3 · L');
  });
}
