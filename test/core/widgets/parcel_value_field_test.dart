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

  group('compact', () {
    Widget host({
      required TextEditingController controller,
      bool compact = true,
      bool showRequiredError = false,
      VoidCallback? onFocusLost,
    }) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Column(
          children: [
            ParcelValueField(
              compact: compact,
              controller: controller,
              currency: SupportedCurrency.xof,
              highValue: true,
              showRequiredError: showRequiredError,
              onFocusLost: onFocusLost ?? () {},
              fieldKey: const Key('compact-field'),
            ),
            const TextField(key: Key('other')),
          ],
        ),
      ),
    );

    testWidgets('une ligne : libellé à gauche, montant aligné à droite avec '
        'la devise, sans aide dessous', (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(host(controller: ctrl));

      final field = find.byKey(const Key('compact-field'));
      expect(tester.widget(field), isA<TextField>());
      expect(tester.widget<TextField>(field).textAlign, TextAlign.right);
      expect(find.text('Valeur estimée du colis'), findsOneWidget);
      expect(find.text("Prix d'achat ou de remplacement"), findsOneWidget);
      // Grande valeur : l'encart douane le dit, pas une aide sous la ligne.
      expect(
        find.text('Colis de grande valeur, voir ci-dessous.'),
        findsNothing,
      );
      expect(
        tester.getTopLeft(find.text('Valeur estimée du colis')).dx,
        lessThan(tester.getTopLeft(field).dx),
      );
      expect(
        tester.getCenter(find.text('Valeur estimée du colis')).dy,
        lessThan(tester.getBottomLeft(field).dy),
      );
      expect(find.byType(DonyTextField), findsNothing);
    });

    testWidgets('même saisie que le champ classique (groupée par trois en F '
        'CFA) et perte du focus signalée', (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      var lost = 0;
      await tester.pumpWidget(
        host(controller: ctrl, onFocusLost: () => lost++),
      );

      await tester.enterText(find.byKey(const Key('compact-field')), '450000');
      expect(ctrl.text, '450 000');
      await tester.tap(find.byKey(const Key('other')));
      await tester.pump();
      expect(lost, 1);
    });

    testWidgets('libellé sémantique et ligne entière touchable, même sans '
        'FocusNode donné', (tester) async {
      final handle = tester.ensureSemantics();
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(host(controller: ctrl));

      expect(find.bySemanticsLabel('Valeur estimée du colis'), findsOneWidget);
      await tester.tap(find.text("Prix d'achat ou de remplacement"));
      await tester.pump();
      final editable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('compact-field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.focusNode.hasFocus, isTrue);
      handle.dispose();
    });

    testWidgets('erreur demandée : message sous la ligne', (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(host(controller: ctrl, showRequiredError: true));
      expect(find.text('Indiquez la valeur estimée du colis.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('par défaut : l\'ancien champ', (tester) async {
      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(host(controller: ctrl, compact: false));
      expect(
        tester.widget(find.byKey(const Key('compact-field'))),
        isA<DonyTextField>(),
      );
      expect(find.text("Prix d'achat ou de remplacement"), findsNothing);
    });
  });
}
