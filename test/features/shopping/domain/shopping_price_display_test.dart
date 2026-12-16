import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockHive extends Mock implements HiveService {}

class _MockBox extends Mock implements Box<dynamic> {}

// Prix d'un article dans la devise du lecteur : taux serveur seulement,
// prix d'origine seul quand la conversion n'est pas sûre.
void main() {
  tearDown(ActiveRates.resetForTest);

  test('XOF reader sees ≈ 26 205 F CFA (39,95 €)', () {
    ActiveRates.setServerRates({'XOF': 655.957});
    expect(
      shoppingConvertedPrice(39.95, 'EUR', reader: SupportedCurrency.xof),
      (amount: 26205.0, currency: SupportedCurrency.xof),
    );
  });

  test('XAF reader : no decimals, same rate as XOF', () {
    ActiveRates.setServerRates({'XAF': 655.957});
    expect(
      shoppingConvertedPrice(39.95, 'EUR', reader: SupportedCurrency.xaf),
      (amount: 26205.0, currency: SupportedCurrency.xaf),
    );
  });

  test('USD reader : two decimals, rounded half up', () {
    ActiveRates.setServerRates({'USD': 1.0832});
    expect(
      shoppingConvertedPrice(39.95, 'EUR', reader: SupportedCurrency.usd),
      (amount: 43.27, currency: SupportedCurrency.usd),
    );
  });

  test('shoppingFormatPrice keeps the code of a currency outside the '
      'catalogue', () {
    expect(shoppingFormatPrice(120, 'SEK'), endsWith(' SEK'));
    expect(shoppingFormatPrice(39.95, 'EUR'), contains('€'));
  });

  test('missing server rate shows the original price only', () {
    expect(
      shoppingConvertedPrice(39.95, 'EUR', reader: SupportedCurrency.usd),
      isNull,
    );
  });

  test('same currency, unknown reader or SEK give no conversion', () {
    ActiveRates.setServerRates({'XOF': 655.957});
    expect(
      shoppingConvertedPrice(10, 'XOF', reader: SupportedCurrency.xof),
      isNull,
    );
    expect(shoppingConvertedPrice(10, 'EUR', reader: null), isNull);
    expect(
      shoppingConvertedPrice(10, 'SEK', reader: SupportedCurrency.xof),
      isNull,
    );
  });

  group('reader', () {
    late _MockHive hive;
    late _MockBox prefs;

    setUp(() {
      hive = _MockHive();
      prefs = _MockBox();
      when(() => hive.userPrefs).thenReturn(prefs);
      when(
        () => prefs.get(HiveService.kCurrencyCode, defaultValue: null),
      ).thenReturn('XOF');
    });

    test('reader follows the display preference, AUTO follows the active '
        'currency', () {
      when(() => prefs.get(HiveService.kDisplayCurrencyCode)).thenReturn('CAD');
      expect(shoppingReaderCurrency(hive: hive), SupportedCurrency.cad);

      when(
        () => prefs.get(HiveService.kDisplayCurrencyCode),
      ).thenReturn('AUTO');
      expect(shoppingReaderCurrency(hive: hive), SupportedCurrency.xof);

      when(() => prefs.get(HiveService.kDisplayCurrencyCode)).thenReturn(null);
      expect(shoppingReaderCurrency(hive: hive), SupportedCurrency.xof);
    });

    test('an invalid display preference falls back to the active '
        'currency', () {
      for (final bad in <Object>['ZZZ', '', 'EURO', 42]) {
        when(() => prefs.get(HiveService.kDisplayCurrencyCode)).thenReturn(bad);
        expect(
          shoppingReaderCurrency(hive: hive),
          SupportedCurrency.xof,
          reason: '$bad',
        );
      }
    });

    test('AUTO follows the residence country, not the wallet currency', () {
      // Compte abou57 : pays de résidence Côte d'Ivoire, portefeuille en EUR.
      when(
        () => prefs.get(HiveService.kCurrencyCode, defaultValue: null),
      ).thenReturn('EUR');
      when(() => prefs.get(HiveService.kCountryCode)).thenReturn('CI');
      for (final auto in <Object?>['AUTO', null, 'ZZZ']) {
        when(
          () => prefs.get(HiveService.kDisplayCurrencyCode),
        ).thenReturn(auto);
        expect(
          shoppingReaderCurrency(hive: hive),
          SupportedCurrency.xof,
          reason: '$auto',
        );
      }
      // Un choix explicite dans Réglages l'emporte sur le pays.
      when(() => prefs.get(HiveService.kDisplayCurrencyCode)).thenReturn('USD');
      expect(shoppingReaderCurrency(hive: hive), SupportedCurrency.usd);
    });

    test('an unknown or missing residence country falls back to the active '
        'currency', () {
      when(
        () => prefs.get(HiveService.kDisplayCurrencyCode),
      ).thenReturn('AUTO');
      for (final country in <Object?>[null, '', 'ZZ', 42]) {
        when(() => prefs.get(HiveService.kCountryCode)).thenReturn(country);
        expect(
          shoppingReaderCurrency(hive: hive),
          SupportedCurrency.xof,
          reason: '$country',
        );
      }
    });

    test('no stored currency gives no reader', () {
      when(() => prefs.get(HiveService.kDisplayCurrencyCode)).thenReturn(null);
      when(
        () => prefs.get(HiveService.kCurrencyCode, defaultValue: null),
      ).thenReturn(null);
      expect(shoppingReaderCurrency(hive: hive), isNull);
    });

    test('test override wins', () {
      debugShoppingReaderCurrency = () => SupportedCurrency.gbp;
      addTearDown(() => debugShoppingReaderCurrency = null);
      expect(shoppingReaderCurrency(hive: hive), SupportedCurrency.gbp);
    });
  });
}
