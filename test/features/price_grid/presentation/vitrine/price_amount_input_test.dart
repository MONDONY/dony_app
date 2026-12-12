import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_keypad.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_amount_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/commission_grid_test_doubles.dart';
import '../../../../helpers/currency_test_doubles.dart';
import '../../../../helpers/l10n_test_helpers.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

/// Tape une suite de chiffres sur le pavé.
Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, d).last);
    await tester.pump();
  }
}

Future<ValueNotifier<String>> _pump(
  WidgetTester tester, {
  String initial = '',
  bool compactDisplay = false,
}) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final raw = ValueNotifier<String>(initial);
  addTearDown(raw.dispose);
  await tester.pumpWidget(
    _wrap(PriceAmountField(raw: raw, compactDisplay: compactDisplay)),
  );
  // Le pavé joue une animation d'entrée (flutter_animate) : la laisser finir.
  await tester.pumpAndSettle();
  return raw;
}

void main() {
  group('parsePriceAmount', () {
    test('vide, zéro et négatif : null', () {
      expect(parsePriceAmount(''), isNull);
      expect(parsePriceAmount('0'), isNull);
      expect(parsePriceAmount('0,'), isNull);
      expect(parsePriceAmount(','), isNull);
      expect(parsePriceAmount('-3'), isNull);
      expect(parsePriceAmount('abc'), isNull);
    });

    test('séparateur final ignoré, virgule et point acceptés', () {
      expect(parsePriceAmount('15,'), 15);
      expect(parsePriceAmount('15.'), 15);
      expect(parsePriceAmount('12.5'), 12.5);
      expect(parsePriceAmount('12,5'), 12.5);
      expect(parsePriceAmount('12,50'), 12.5);
    });

    test('aucun plafond : 2 500 acceptés, 10 aussi', () {
      expect(parsePriceAmount('2500'), 2500);
      expect(parsePriceAmount('10'), 10);
    });
  });

  group('appendPriceDigit', () {
    test('ajoute un chiffre', () {
      expect(appendPriceDigit('', '1', ','), '1');
      expect(appendPriceDigit('1', '5', ','), '15');
    });

    test('un zéro de tête est remplacé', () {
      expect(appendPriceDigit('0', '7', ','), '7');
      expect(appendPriceDigit('0,', '7', ','), '0,7');
    });

    test('deux décimales au maximum', () {
      expect(appendPriceDigit('15,5', '6', ','), '15,56');
      expect(appendPriceDigit('15,56', '7', ','), '15,56');
      expect(appendPriceDigit('12.50', '1', '.'), '12.50');
    });

    test('six chiffres au maximum, séparateur non compté', () {
      expect(appendPriceDigit('123456', '7', ','), '123456');
      expect(appendPriceDigit('12345,', '6', ','), '12345,6');
      expect(appendPriceDigit('1234,56', '7', ','), '1234,56');
    });
  });

  group('appendPriceDecimal', () {
    test('séparateur ajouté, un seul', () {
      expect(appendPriceDecimal('15', ','), '15,');
      expect(appendPriceDecimal('15,', ','), '15,');
      expect(appendPriceDecimal('12.5', '.'), '12.5');
    });

    test('saisie vide : « 0 » devant', () {
      expect(appendPriceDecimal('', ','), '0,');
      expect(appendPriceDecimal('', '.'), '0.');
    });
  });

  group('formatPriceInitial', () {
    test('entier sans décimales, décimaux à deux chiffres', () {
      expect(formatPriceInitial(15, ','), '15');
      expect(formatPriceInitial(12.5, ','), '12,50');
      expect(formatPriceInitial(12.5, '.'), '12.50');
    });
  });

  group('PriceAmountField', () {
    testWidgets('vide : « 0 » grisé et écho d\'invitation', (tester) async {
      await _pump(tester);

      final amount = tester.widget<Text>(find.byKey(const Key('price-amount')));
      expect(amount.data, '0');
      expect(find.textContaining('Saisissez le montant'), findsOneWidget);
    });

    testWidgets('EUR : touche décimale présente', (tester) async {
      await _pump(tester);

      expect(
        tester.widget<DonyKeypad>(find.byType(DonyKeypad)).onDecimal,
        isNotNull,
      );
      expect(tester.widget<DonyKeypad>(find.byType(DonyKeypad)).compact, true);
    });

    testWidgets('XOF : pas de touche décimale', (tester) async {
      registerCurrencyPreference('XOF');
      await _pump(tester);

      expect(
        tester.widget<DonyKeypad>(find.byType(DonyKeypad)).onDecimal,
        isNull,
      );
    });

    testWidgets('XAF : pas de touche décimale', (tester) async {
      registerCurrencyPreference('XAF');
      await _pump(tester);

      expect(
        tester.widget<DonyKeypad>(find.byType(DonyKeypad)).onDecimal,
        isNull,
      );
    });

    testWidgets('le pavé alimente le notifier et le montant affiché', (
      tester,
    ) async {
      final raw = await _pump(tester);

      await _type(tester, '15');

      expect(raw.value, '15');
      expect(find.text('15'), findsOneWidget);
    });

    testWidgets('deux décimales au maximum', (tester) async {
      final raw = await _pump(tester);

      await _type(tester, '15');
      await tester.tap(find.widgetWithText(InkWell, ',').last);
      await tester.pump();
      await _type(tester, '567');

      expect(raw.value, '15,56');
      expect(find.text('15,56'), findsOneWidget);
    });

    testWidgets('suppression : retire le dernier caractère, vide reste vide', (
      tester,
    ) async {
      final raw = await _pump(tester, initial: '15');
      final deleteKey = find.byWidgetPredicate((w) => w is DonyKeypad);
      expect(deleteKey, findsOneWidget);

      tester.widget<DonyKeypad>(deleteKey).onDelete();
      await tester.pump();
      expect(raw.value, '1');

      tester.widget<DonyKeypad>(deleteKey).onDelete();
      await tester.pump();
      expect(raw.value, '');

      tester.widget<DonyKeypad>(deleteKey).onDelete();
      await tester.pump();
      expect(raw.value, '');
      expect(
        tester.widget<Text>(find.byKey(const Key('price-amount'))).data,
        '0',
      );
    });

    testWidgets('changement du notifier : montant et écho suivent', (
      tester,
    ) async {
      final raw = await _pump(tester);

      raw.value = '35';
      await tester.pump();

      expect(
        tester.widget<Text>(find.byKey(const Key('price-amount'))).data,
        '35',
      );
      expect(find.textContaining('L\'expéditeur paiera'), findsOneWidget);
    });

    testWidgets('compactDisplay : montant plus petit', (tester) async {
      await _pump(tester, initial: '12');
      final normal = tester
          .widget<Text>(find.byKey(const Key('price-amount')))
          .style
          ?.fontSize;

      await _pump(tester, initial: '12', compactDisplay: true);
      final compact = tester
          .widget<Text>(find.byKey(const Key('price-amount')))
          .style
          ?.fontSize;

      expect(compact, isNotNull);
      expect(normal, isNotNull);
      expect(compact! < normal!, isTrue);
    });

    testWidgets(
      'en anglais : le point s\'affiche et se saisit au lieu de la virgule',
      (tester) async {
        useEnglish();
        final raw = await _pump(tester);

        expect(find.widgetWithText(InkWell, '.'), findsOneWidget);
        expect(find.widgetWithText(InkWell, ','), findsNothing);

        await _type(tester, '12');
        await tester.tap(find.widgetWithText(InkWell, '.').last);
        await tester.pump();
        await _type(tester, '5');

        expect(raw.value, '12.5');
        expect(find.text('12.5'), findsOneWidget);
      },
    );
  });

  group('PriceSenderEcho', () {
    testWidgets('sans montant : invitation à saisir', (tester) async {
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '')));

      expect(find.textContaining('Saisissez le montant'), findsOneWidget);
    });

    testWidgets('un montant nul reste une invitation', (tester) async {
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '0')));

      expect(find.textContaining('Saisissez le montant'), findsOneWidget);
      expect(find.textContaining('L\'expéditeur paiera'), findsNothing);
    });

    testWidgets('annonce ce que paiera l\'expéditeur, frais en montant', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '15')));

      expect(
        find.text(
          'L\'expéditeur paiera ${formatPriceActive(15 * (1 + donyCommissionRate))}, '
          'dont ${formatPriceActive(15 * (1 + donyCommissionRate) - 15)} de frais de service '
          'Yadony.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('sous grille, 5 € : 6,00 € dont 1,00 € (minimum)', (
      tester,
    ) async {
      useTestCommissionGrid();
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '5')));

      expect(
        find.text(
          'L\'expéditeur paiera 6,00 €, dont 1,00 € '
          'de frais de service Yadony.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('commission'), findsNothing);
    });

    testWidgets('sous grille, 20 € : 21,40 € dont 1,40 €', (tester) async {
      useTestCommissionGrid();
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '20')));

      expect(
        find.text(
          'L\'expéditeur paiera 21,40 €, dont 1,40 € de frais de '
          'service Yadony.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('en F CFA : 10 F CFA accepté, sans message d\'erreur', (
      tester,
    ) async {
      registerCurrencyPreference('XOF');
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '10')));

      expect(find.textContaining('Minimum'), findsNothing);
      expect(find.textContaining('Maximum'), findsNothing);
      expect(find.textContaining('L\'expéditeur paiera'), findsOneWidget);
    });

    testWidgets('un montant élevé (2 500 €) est accepté', (tester) async {
      await tester.pumpWidget(_wrap(const PriceSenderEcho(raw: '2500')));

      expect(find.textContaining('Maximum'), findsNothing);
      expect(find.textContaining('L\'expéditeur paiera'), findsOneWidget);
    });
  });
}
