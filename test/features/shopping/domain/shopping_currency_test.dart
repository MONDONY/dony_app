import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/shopping/domain/shopping_currency.dart';
import 'package:flutter_test/flutter_test.dart';

/// Devises d'un prix d'article : codes ISO 4217 en circulation seulement, le
/// back refusant toute la demande pour une devise que Java ne connaît pas.
void main() {
  test('every code has the ISO form', () {
    final form = RegExp(r'^[A-Z]{3}$');
    for (final code in kShoppingIsoCurrencies) {
      expect(form.hasMatch(code), isTrue, reason: code);
    }
  });

  test('the currencies of the manual add sheet all keep their price', () {
    for (final currency in SupportedCurrency.values) {
      expect(kShoppingIsoCurrencies, contains(currency.code));
    }
  });

  test('shoppingIsoCurrency : known codes, case and spaces normalized', () {
    for (final code in ['EUR', 'XOF', 'XAF', 'USD', 'MAD', 'AED', 'GBP']) {
      expect(shoppingIsoCurrency(code), code);
    }
    expect(shoppingIsoCurrency(' eur '), 'EUR');
    expect(shoppingIsoCurrency('cny'), 'CNY');
  });

  test('aliases, funds, metals, retired or forged codes : null', () {
    for (final code in [
      'RMB',
      'NTD',
      'GBX',
      'XAU',
      'XDR',
      'XXX',
      'XTS',
      'HRK',
      'EURO',
      'E1R',
      '€',
      '',
    ]) {
      expect(shoppingIsoCurrency(code), isNull, reason: code);
    }
    expect(shoppingIsoCurrency(12), isNull);
    expect(shoppingIsoCurrency(null), isNull);
  });
}
