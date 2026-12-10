import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/summary_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../../helpers/app_fonts.dart';

/// Pièces du récapitulatif reprises de l'ancien formulaire (R16) : le détail
/// du prix ([PriceBreakdown]), les opérateurs mobile money ([OperatorChips])
/// et l'avertissement des espèces ([CashEscrowWarning]).

Widget _host(Widget child, {Locale locale = AppL10n.fr, double width = 360}) =>
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

/// Espaces insécables de `NumberFormat` ramenées à des espaces simples.
String _squash(String s) => s.replaceAll(RegExp(r'\s'), ' ');

String _text(WidgetTester tester, Key key) =>
    _squash(tester.widget<Text>(find.byKey(key)).data!);

Finder get _struck => find.byWidgetPredicate(
  (w) => w is Text && w.style?.decoration == TextDecoration.lineThrough,
);

void main() {
  group('PriceBreakdown', () {
    testWidgets('sans grille : ligne poids commission comprise, total, '
        '« Frais de service Yadony inclus », aucune ligne de frais', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 5,
            pricePerKg: 13.44,
            kgDisplay: 67.2,
            gridDisplay: 0,
            totalPrice: 67.2,
            currency: 'EUR',
          ),
        ),
      );

      expect(find.textContaining('5 kg × 13,44'), findsOneWidget);
      expect(_text(tester, const Key('bid-total-amount')), '67,20 €');
      expect(find.text('Frais de service Yadony inclus'), findsOneWidget);
      expect(find.byKey(const Key('bid-service-fee-amount')), findsNothing);
      expect(find.text('Articles'), findsNothing);
      expect(find.text('Promo'), findsNothing);
      expect(_struck, findsNothing);
      expect(find.byType(Divider), findsOneWidget);
    });

    testWidgets('sous grille : lignes au net, ligne « Frais de service », '
        'pas de mention « inclus »', (tester) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 8,
            pricePerKg: 2.5,
            kgDisplay: 20,
            gridDisplay: 11.2,
            totalPrice: 32.6,
            currency: 'EUR',
            serviceFee: 1.4,
          ),
        ),
      );

      expect(find.textContaining('8 kg × 2,50'), findsOneWidget);
      expect(find.text('Articles'), findsOneWidget);
      expect(find.text('Frais de service'), findsOneWidget);
      expect(_text(tester, const Key('bid-service-fee-amount')), '1,40 €');
      expect(_text(tester, const Key('bid-total-amount')), '32,60 €');
      expect(find.text('Frais de service Yadony inclus'), findsNothing);
    });

    testWidgets('code promo qui baisse le total, sans grille : ligne de '
        'réduction, badge « Promo » et ancien total barré', (tester) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 5,
            pricePerKg: 12.72,
            kgDisplay: 63.6,
            gridDisplay: 0,
            totalPrice: 63.6,
            originalTotal: 67.2,
            promoApplied: true,
            currency: 'EUR',
          ),
        ),
      );

      expect(find.text('Réduction code promo'), findsOneWidget);
      expect(find.textContaining('−3,60'), findsOneWidget);
      expect(find.text('Promo'), findsOneWidget);
      expect(_squash(tester.widget<Text>(_struck).data!), '67,20 €');
      expect(_text(tester, const Key('bid-total-amount')), '63,60 €');
    });

    testWidgets('code promo sous grille : prix barré, mais pas de ligne de '
        'réduction (elle compterait la remise deux fois)', (tester) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 8,
            pricePerKg: 2.5,
            kgDisplay: 20,
            gridDisplay: 0,
            totalPrice: 21.1,
            originalTotal: 21.4,
            promoApplied: true,
            currency: 'EUR',
            serviceFee: 1.1,
          ),
        ),
      );

      expect(find.text('Réduction code promo'), findsNothing);
      expect(_squash(tester.widget<Text>(_struck).data!), '21,40 €');
      expect(find.text('Promo'), findsOneWidget);
    });

    testWidgets('code au même taux : ni badge, ni prix barré, ni réduction', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 5,
            pricePerKg: 13.44,
            kgDisplay: 67.2,
            gridDisplay: 0,
            totalPrice: 67.2,
            originalTotal: 67.2,
            promoApplied: true,
            currency: 'EUR',
          ),
        ),
      );

      expect(find.text('Promo'), findsNothing);
      expect(_struck, findsNothing);
      expect(find.text('Réduction code promo'), findsNothing);
    });

    testWidgets('articles seuls (poids nul) : pas de ligne poids', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 0,
            pricePerKg: 8,
            kgDisplay: 0,
            gridDisplay: 22.4,
            totalPrice: 22.4,
            currency: 'EUR',
          ),
        ),
      );

      expect(find.textContaining(' kg × '), findsNothing);
      expect(find.text('Articles'), findsOneWidget);
      expect(_text(tester, const Key('bid-total-amount')), '22,40 €');
    });

    testWidgets('aucune ligne : ni séparateur ni ligne, le total seul', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 0,
            pricePerKg: 8,
            kgDisplay: 0,
            gridDisplay: 0,
            totalPrice: 0,
            currency: 'EUR',
          ),
        ),
      );

      expect(find.byType(Divider), findsNothing);
      expect(find.text('Total'), findsOneWidget);
    });

    testWidgets('devise du trajet : francs CFA sans décimales', (tester) async {
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 5,
            pricePerKg: 7800,
            kgDisplay: 39000,
            gridDisplay: 0,
            totalPrice: 43680,
            currency: 'XOF',
          ),
        ),
      );

      final total = _text(tester, const Key('bid-total-amount'));
      expect(total, contains('F CFA'));
      expect(total, isNot(contains('€')));
      expect(total.replaceAll(' ', ''), contains('43680'));
    });

    testWidgets('en anglais, 360 dp, texte x2, vraies polices : rien ne '
        'déborde', (tester) async {
      await loadAppFonts();
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        _host(
          const PriceBreakdown(
            weightKg: 5,
            pricePerKg: 12.72,
            kgDisplay: 63.6,
            gridDisplay: 11.2,
            totalPrice: 74.8,
            originalTotal: 78.4,
            promoApplied: true,
            currency: 'EUR',
          ),
          locale: AppL10n.en,
        ),
      );

      expect(find.text('Promo code discount'), findsOneWidget);
      expect(find.text('Items'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('OperatorChips', () {
    testWidgets('trois opérateurs, chacun lu seul', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_host(const OperatorChips()));

      for (final name in ['Orange Money', 'MTN', 'Moov']) {
        expect(find.text(name), findsOneWidget);
        expect(find.bySemanticsLabel(name), findsOneWidget);
      }
      // Une pastille de couleur de marque par opérateur.
      final dots = tester
          .widgetList<Container>(find.byType(Container))
          .where(
            (c) =>
                c.decoration is BoxDecoration &&
                (c.decoration! as BoxDecoration).shape == BoxShape.circle,
          );
      expect(dots, hasLength(3));
      semantics.dispose();
    });

    testWidgets('place étroite : les puces passent à la ligne sans déborder', (
      tester,
    ) async {
      await loadAppFonts();
      await tester.pumpWidget(_host(const OperatorChips(), width: 160));
      expect(tester.takeException(), isNull);
      final orange = tester.getRect(find.text('Orange Money'));
      final moov = tester.getRect(find.text('Moov'));
      expect(moov.top, greaterThan(orange.top));
    });
  });

  group('CashEscrowWarning', () {
    testWidgets('icône d\'alerte et texte des espèces, en français', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const CashEscrowWarning()));

      expect(
        find.text(
          'Paiement en espèces : pas de séquestre, vous payez le voyageur '
          'directement, sans garantie de remboursement par Yadony.',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is DonyIcon && w.name == 'triangle-alert',
        ),
        findsOneWidget,
      );
    });

    testWidgets('en anglais, 360 dp : sans débordement', (tester) async {
      await tester.pumpWidget(
        _host(const CashEscrowWarning(), locale: AppL10n.en),
      );

      expect(find.textContaining('no payment on hold'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
