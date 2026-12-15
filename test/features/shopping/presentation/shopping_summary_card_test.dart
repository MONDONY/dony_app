import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:dony/features/shopping/presentation/shopping_summary_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

// Carte du récapitulatif d'un achat en ligne : ce qui prouve le panier
// (articles de la sélection, capture, les deux, ou rien).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  Widget card(ShoppingSummaryCard card, {Locale locale = AppL10n.fr}) =>
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(child: SizedBox(width: 360, child: card)),
        ),
      );

  ShoppingSummaryCard of({required int items, required bool capture}) =>
      ShoppingSummaryCard(
        merchantName: 'Zara',
        valueLabel: '80 €',
        deliveryDate: DateTime(2026, 12, 20),
        itemCount: items,
        withCapture: capture,
      );

  String? proof(WidgetTester tester) {
    final finder = find.byKey(const Key('shopping-summary-proof'));
    if (finder.evaluate().isEmpty) return null;
    return tester.widget<Text>(finder).data;
  }

  testWidgets('articles seuls', (tester) async {
    await tester.pumpWidget(card(of(items: 3, capture: false)));
    expect(proof(tester), '3 articles de votre sélection');
    expect(find.text('Achat en ligne Zara · 80 €'), findsOneWidget);
  });

  testWidgets('un article et la capture', (tester) async {
    await tester.pumpWidget(card(of(items: 1, capture: true)));
    expect(proof(tester), '1 article et la capture du panier');
  });

  testWidgets('capture seule', (tester) async {
    await tester.pumpWidget(card(of(items: 0, capture: true)));
    expect(proof(tester), 'Capture du panier jointe');
  });

  testWidgets('ni article ni capture : aucune ligne de preuve', (tester) async {
    await tester.pumpWidget(card(of(items: 0, capture: false)));
    expect(proof(tester), isNull);
    expect(find.text('Achat en ligne Zara · 80 €'), findsOneWidget);
  });

  testWidgets('anglais, 360 dp : sans débordement', (tester) async {
    await tester.pumpWidget(
      card(of(items: 20, capture: true), locale: AppL10n.en),
    );
    expect(proof(tester), '20 items and the cart screenshot');
    expect(tester.takeException(), isNull);
  });

  testWidgets('tirée de la saisie : ce qui part avec la demande', (
    tester,
  ) async {
    final repo = _MockBidRepository();
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    ShoppingCartDraftStore.set(
      ShoppingCartDraft(
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        items: [
          ShoppingSelectionItem(
            localId: 'item-1',
            merchantKey: 'zara',
            merchantCode: 'zara',
            merchantName: 'Zara',
            name: 'Robe midi satinée',
            priceAmount: 39.95,
            priceCurrency: 'EUR',
            productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
            imageSourceUrl: null,
            source: ShoppingItemSource.page,
            addedAt: DateTime(2026, 12, 14, 10),
            quantity: 2,
          ),
        ],
        createdAt: DateTime(2026, 12, 14, 10),
      ),
    );
    addTearDown(ShoppingCartDraftStore.clear);
    final controller = ShoppingPurchaseController(
      capture: BidPhotosCubit(repo, analytics),
    )..applyPendingDraft();
    addTearDown(controller.dispose);
    controller.deliveryDate.value = DateTime(2026, 12, 20);

    await tester.pumpWidget(
      card(ShoppingSummaryCard.of(controller, valueLabel: '39,95 €')),
    );
    expect(proof(tester), '1 article de votre sélection · 2 pièces');
  });

  testWidgets('summary card shows the value for the reader and 3 articles · '
      '5 pièces', (tester) async {
    ActiveRates.setServerRates({'XOF': 655.957});
    addTearDown(ActiveRates.resetForTest);
    final l = await AppLocalizations.delegate.load(AppL10n.fr);
    await tester.pumpWidget(
      card(
        ShoppingSummaryCard(
          merchantName: 'Zara',
          valueLabel: shoppingPriceLabel(
            l,
            39.95,
            'EUR',
            reader: SupportedCurrency.xof,
          ),
          deliveryDate: DateTime(2026, 12, 20),
          itemCount: 3,
          unitCount: 5,
          withCapture: false,
        ),
      ),
    );
    expect(proof(tester), '3 articles de votre sélection · 5 pièces');
    final title = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => (t.data ?? '').replaceAll(RegExp('[\u00A0\u202F]'), ' '))
        .firstWhere((t) => t.startsWith('Achat en ligne'));
    expect(title, 'Achat en ligne Zara · ≈ 26 205 F CFA (39,95 €)');
    expect(tester.takeException(), isNull);
  });

  testWidgets('pieces come right after the items, before the cart capture', (
    tester,
  ) async {
    await tester.pumpWidget(
      card(
        const ShoppingSummaryCard(
          merchantName: 'Zara',
          valueLabel: '80 €',
          deliveryDate: null,
          itemCount: 3,
          unitCount: 5,
          withCapture: true,
        ),
      ),
    );
    expect(proof(tester), '3 articles · 5 pièces et la capture du panier');
    await tester.pumpWidget(
      card(
        const ShoppingSummaryCard(
          merchantName: 'Zara',
          valueLabel: '80 €',
          deliveryDate: null,
          itemCount: 1,
          unitCount: 4,
          withCapture: true,
        ),
        locale: AppL10n.en,
      ),
    );
    expect(proof(tester), '1 item · 4 pieces and the cart screenshot');
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode} : long title with the reader '
        'value wraps without overflow, original price never clipped', (
      tester,
    ) async {
      ActiveRates.setServerRates({'XOF': 655.957});
      addTearDown(ActiveRates.resetForTest);
      final l = await AppLocalizations.delegate.load(locale);
      final value = shoppingPriceLabel(
        l,
        1299.99,
        'EUR',
        reader: SupportedCurrency.xof,
      );
      await tester.pumpWidget(
        card(
          ShoppingSummaryCard(
            merchantName: 'Une boutique au nom vraiment très long',
            valueLabel: value,
            deliveryDate: DateTime(2026, 12, 20),
            itemCount: 12,
            unitCount: 30,
            withCapture: true,
          ),
          locale: locale,
        ),
      );
      expect(tester.takeException(), isNull);
      final title = find.textContaining(value);
      expect(title, findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(title);
      expect(paragraph.didExceedMaxLines, isFalse);
      // Toute la hauteur voulue par le texte est peinte : aucune ligne
      // rognée, le prix d'origine entre parenthèses reste lisible.
      expect(
        paragraph.size.height,
        closeTo(paragraph.getMaxIntrinsicHeight(paragraph.size.width), 0.5),
      );
      final text = tester.widget<Text>(title).data!;
      expect(text, endsWith('(${shoppingFormatPrice(1299.99, 'EUR')})'));
    });
  }

  testWidgets('one piece per item adds no pieces count', (tester) async {
    await tester.pumpWidget(
      card(
        const ShoppingSummaryCard(
          merchantName: 'Zara',
          valueLabel: '80 €',
          deliveryDate: null,
          itemCount: 2,
          unitCount: 2,
          withCapture: true,
        ),
      ),
    );
    expect(proof(tester), '2 articles et la capture du panier');
  });
}
