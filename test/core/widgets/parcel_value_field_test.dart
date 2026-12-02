import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/customs/customs_value.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/parcel_value_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ParcelValueField.initialText', () {
    test('devise sans sous-unité : entier groupé par trois', () {
      expect(
        ParcelValueField.initialText(450000, SupportedCurrency.xof),
        '450 000',
      );
      expect(
        ParcelValueField.initialText(1000000, SupportedCurrency.xaf),
        '1 000 000',
      );
      expect(ParcelValueField.initialText(500, SupportedCurrency.xof), '500');
    });

    test('devise à centimes : sans zéro inutile', () {
      expect(ParcelValueField.initialText(900, SupportedCurrency.eur), '900');
      expect(
        ParcelValueField.initialText(820.5, SupportedCurrency.eur),
        '820.5',
      );
      expect(
        ParcelValueField.initialText(820.55, SupportedCurrency.eur),
        '820.55',
      );
      expect(
        ParcelValueField.initialText(1000.10, SupportedCurrency.usd),
        '1000.1',
      );
    });

    test('relu tel quel par readParcelValue', () {
      for (final (value, currency) in [
        (450000.0, SupportedCurrency.xof),
        (900.0, SupportedCurrency.eur),
        (820.5, SupportedCurrency.eur),
        (0.01, SupportedCurrency.eur),
        (kParcelValueMax, SupportedCurrency.xof),
      ]) {
        expect(
          readParcelValue(
            ParcelValueField.initialText(value, currency),
            currency,
          ),
          value,
          reason: '$value ${currency.code}',
        );
      }
    });
  });

  group('fieldKey', () {
    Widget host({Key? fieldKey}) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ParcelValueField(
          controller: TextEditingController(),
          currency: SupportedCurrency.eur,
          highValue: false,
          showRequiredError: false,
          onFocusLost: () {},
          fieldKey: fieldKey,
        ),
      ),
    );

    testWidgets('la clé donnée par l’écran est posée sur le champ', (
      tester,
    ) async {
      await tester.pumpWidget(host(fieldKey: const Key('screen-value-field')));
      final field = find.byKey(const Key('screen-value-field'));
      expect(field, findsOneWidget);
      expect(tester.widget(field), isA<DonyTextField>());
    });

    testWidgets('sans clé : aucune clé d’écran figée dans le widget', (
      tester,
    ) async {
      await tester.pumpWidget(host());
      expect(find.byType(DonyTextField), findsOneWidget);
      expect(tester.widget(find.byType(DonyTextField)).key, isNull);
      expect(find.byKey(const Key('bid-parcel-value-field')), findsNothing);
    });
  });
}
