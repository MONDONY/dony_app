import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

String _norm(String s) => s.replaceAll(RegExp(r'[\s  ]+'), ' ');

void main() {
  setUp(() {
    ActiveRates.resetForTest();
    ActiveRates.setServerRates({'XOF': 655.957, 'XAF': 655.957, 'USD': 1.1});
  });
  tearDown(() {
    ActiveRates.resetForTest();
    Intl.defaultLocale = null;
  });

  test('seuil fixé à 500 €', () => expect(kCustomsValueThresholdEur, 500));

  test('isHighValueParcel_500Eur_false', () {
    expect(isHighValueParcel(500, SupportedCurrency.eur), isFalse);
  });

  test('isHighValueParcel_500_01Eur_true', () {
    expect(isHighValueParcel(500.01, SupportedCurrency.eur), isTrue);
  });

  test('isHighValueParcel_xof_327_000_false_and_328_000_true', () {
    expect(isHighValueParcel(327000, SupportedCurrency.xof), isFalse);
    expect(isHighValueParcel(328000, SupportedCurrency.xof), isTrue);
  });

  test('isHighValueParcel arrondit à 4 décimales comme le back (XOF)', () {
    // 327 979 / 655,957 = 500,0008 € : grande valeur côté back.
    expect(isHighValueParcel(327979, SupportedCurrency.xof), isTrue);
    expect(isHighValueParcel(327980, SupportedCurrency.xof), isTrue);
    expect(isHighValueParcel(327981, SupportedCurrency.xof), isTrue);
    // 327 978 / 655,957 = 499,9993 €.
    expect(isHighValueParcel(327978, SupportedCurrency.xof), isFalse);
  });

  test('isHighValueParcel arrondit à 4 décimales comme le back (XAF)', () {
    expect(isHighValueParcel(327979, SupportedCurrency.xaf), isTrue);
    expect(isHighValueParcel(327978, SupportedCurrency.xaf), isFalse);
  });

  test(
    'isHighValueParcel retombe sur le taux du catalogue sans taux serveur',
    () {
      ActiveRates.resetForTest();
      expect(isHighValueParcel(327000, SupportedCurrency.xof), isFalse);
      expect(isHighValueParcel(330000, SupportedCurrency.xof), isTrue);
    },
  );

  test('customsThresholdLabel_eur_is_500_euros', () {
    expect(_norm(customsThresholdLabel(SupportedCurrency.eur)), '500 €');
  });

  test('customsThresholdLabel_xof_is_328000_fcfa_environ_500_euros', () {
    expect(
      _norm(customsThresholdLabel(SupportedCurrency.xof)),
      '328 000 F CFA (environ 500 €)',
    );
  });

  test(
    'customsThresholdLabel arrondit à la dizaine pour une devise à centimes',
    () {
      // 500 € x 1,1 = 550 USD, déjà rond à la dizaine.
      expect(
        _norm(customsThresholdLabel(SupportedCurrency.usd)),
        contains('550'),
      );
    },
  );

  test('customsThresholdLabel_en utilise « about »', () {
    Intl.defaultLocale = 'en';
    expect(
      _norm(customsThresholdLabel(SupportedCurrency.xof)),
      '328 000 F CFA (about 500 €)',
    );
  });

  test('parseParcelValue_handles_comma_and_spaces', () {
    expect(parseParcelValue('1 200,50'), 1200.5);
    expect(parseParcelValue('1 200,50'), 1200.5);
    expect(parseParcelValue(' 300 '), 300);
    expect(parseParcelValue('45.5'), 45.5);
  });

  test('parseParcelValue_rejects_zero_negative_empty', () {
    expect(parseParcelValue(''), isNull);
    expect(parseParcelValue('   '), isNull);
    expect(parseParcelValue('0'), isNull);
    expect(parseParcelValue('-5'), isNull);
    expect(parseParcelValue('abc'), isNull);
  });

  group('readParcelValue', () {
    test('XOF : 350 000 est lu 350 000', () {
      expect(readParcelValue('350 000', SupportedCurrency.xof), 350000.0);
      expect(readParcelValue('350000', SupportedCurrency.xof), 350000.0);
    });

    test('XOF : toute décimale est refusée (« 350.000 » jamais lu 350)', () {
      expect(readParcelValue('350.000', SupportedCurrency.xof), isNull);
      expect(readParcelValue('350,5', SupportedCurrency.xof), isNull);
    });

    test('EUR : 1 200,50 est lu 1200,5', () {
      expect(readParcelValue('1 200,50', SupportedCurrency.eur), 1200.5);
      expect(readParcelValue('12.5', SupportedCurrency.eur), 12.5);
    });

    test(
      'EUR : plus de deux décimales refusées (« 1,200 » jamais lu 1,20)',
      () {
        expect(readParcelValue('1,200', SupportedCurrency.eur), isNull);
        expect(readParcelValue('0,001', SupportedCurrency.eur), isNull);
      },
    );

    test('EUR : zéro, négatif, vide et illisible → null', () {
      expect(readParcelValue('0', SupportedCurrency.eur), isNull);
      expect(readParcelValue('0,00', SupportedCurrency.eur), isNull);
      expect(readParcelValue('-5', SupportedCurrency.eur), isNull);
      expect(readParcelValue('', SupportedCurrency.eur), isNull);
      expect(readParcelValue('1.200,50', SupportedCurrency.eur), isNull);
    });
  });

  test('parseParcelValue_rejects_nan_and_infinity', () {
    // `double.tryParse` lit ces mots : jamais une valeur à envoyer.
    expect(parseParcelValue('NaN'), isNull);
    expect(parseParcelValue('Infinity'), isNull);
    expect(parseParcelValue('1e400'), isNull);
  });
}
