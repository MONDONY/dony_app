import 'dart:convert';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _product = Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2');
final _cart = Uri.parse('https://www.zara.com/fr/fr/shop/cart');

final _bar = find.byKey(const Key('shopping-selection-bar'));
final _add = find.byKey(const Key('shopping-selection-add'));
final _open = find.byKey(const Key('shopping-selection-open'));
final _hint = find.byKey(const Key('shopping-selection-hint'));

const _notProductFr =
    "Ouvrez la page d'un article pour l'ajouter. Le panier, la caisse et "
    'votre compte ne sont jamais lus.';

/// Barre « Ajouter à ma sélection » du site marchand : bouton qui lit la
/// fiche produit au tap, sac avec le nombre d'articles, grisée hors fiche,
/// effacée clavier ouvert.
void main() {
  late _MockAnalytics analytics;
  late ShoppingSiteCubit site;
  late ShoppingSelectionCubit selection;
  late List<String> scripts;
  late int pageReads;
  late Uri? currentPage;
  late bool paymentFrame;

  setUpAll(loadAppFonts);

  setUp(() {
    ShoppingSelectionStore.clear();
    DonySnackbar.clearDedup();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    scripts = [];
    pageReads = 0;
    currentPage = _product;
    paymentFrame = false;
  });

  tearDown(ShoppingSelectionStore.clear);

  ShoppingProductReader reader() => ShoppingProductReader(
    runScript: (script) async {
      scripts.add(script);
      final page = currentPage!;
      if (paymentFrame) {
        return jsonEncode({
          'v': 1,
          'blocked': true,
          'page': 'https://${page.host}${page.path}',
        });
      }
      return jsonEncode({
        'v': 1,
        'blocked': false,
        'page': 'https://${page.host}${page.path}',
        'ld': [
          {'@type': 'Product', 'name': 'Robe midi satinée'},
        ],
        'meta': <String, String>{},
        'canonical': null,
      });
    },
    currentUrl: () async {
      pageReads++;
      return currentPage;
    },
    title: () async => null,
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// [resizeForKeyboard] faux : le corps du `Scaffold` voit le clavier
  /// (vrai, il le retire de son `MediaQuery`, et c'est l'écran du site qui
  /// efface la barre).
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 800),
    Uri? shown,
    bool resizeForKeyboard = true,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    site = ShoppingSiteCubit(analytics, ShoppingSiteBannerMemory())
      ..opened(merchantCode: 'zara', startUrl: _product, withParcel: false);
    if (shown != null) site.pageShown(shown);
    selection = ShoppingSelectionCubit(analytics);
    addTearDown(site.close);
    addTearDown(selection.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ShoppingSiteCubit>.value(value: site),
            BlocProvider<ShoppingSelectionCubit>.value(value: selection),
          ],
          child: Scaffold(
            resizeToAvoidBottomInset: resizeForKeyboard,
            body: Column(
              children: [
                ShoppingSelectionBar(
                  reader: reader(),
                  merchantKey: 'zara',
                  merchantCode: 'zara',
                  merchantName: 'Zara',
                ),
                const Expanded(child: SizedBox.expand()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('label fits on one line at 360 dp in '
          '${locale.languageCode}', (tester) async {
        await pump(tester, locale: locale, size: const Size(360, 640));
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, _bar);
        final label = locale == AppL10n.fr
            ? 'Ajouter à ma sélection'
            : 'Add to my selection';
        expect(find.text(label), findsOneWidget);
        expect(tester.getSize(find.byType(DonyButton)).height, 54);

        // Grisée hors fiche : l'indice sous le bouton ne déborde pas non
        // plus, le libellé garde sa taille.
        site.pageShown(_cart);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(_hint, findsOneWidget);
        expectDonyButtonLabelsFit(tester, _bar);
      });
    }
  });

  testWidgets('tap on a product page adds and badge shows 1', (tester) async {
    await pump(tester);
    expect(
      find.bySemanticsLabel('Ma sélection, aucun article'),
      findsOneWidget,
    );
    expect(_hint, findsNothing);

    await tester.tap(_add);
    await settle(tester);

    expect(scripts, [kShoppingProductReaderScript]);
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(
      find.descendant(of: _open, matching: find.text('1')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Ma sélection, 1 article'), findsOneWidget);
    expect(find.text('Article ajouté à votre sélection'), findsOneWidget);

    // Le même article une seconde fois : remplacé, toujours 1.
    await tester.tap(_add);
    await settle(tester);
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(
      find.text(
        'Cet article était déjà dans votre sélection, il est mis à jour',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tap on a cart page shows the refusal and runs no script', (
    tester,
  ) async {
    await pump(tester);
    // L'état de l'écran croit encore à une fiche : le lecteur relit la page
    // au tap et refuse le panier sans lancer le script.
    currentPage = _cart;
    await tester.tap(_add);
    await settle(tester);

    expect(scripts, isEmpty);
    expect(pageReads, 1);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(find.text(_notProductFr), findsOneWidget);
  });

  testWidgets('product page with a payment frame : dedicated message, '
      'nothing added', (tester) async {
    await pump(tester);
    paymentFrame = true;
    await tester.tap(_add);
    await settle(tester);

    expect(scripts, [kShoppingProductReaderScript]);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(
      find.text(
        "Cette page contient un paiement : elle n'est pas lue. Ajoutez "
        "l'article à la main.",
      ),
      findsOneWidget,
    );
    expect(find.text(_notProductFr), findsNothing);
  });

  testWidgets('greyed with the hint off a product page, the tap still reads '
      'the page', (tester) async {
    await pump(tester, shown: _cart);
    expect(_hint, findsOneWidget);
    expect(find.text(_notProductFr), findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: _add, matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, lessThan(1));

    // La page a changé sans que l'écran le sache encore : le tap relit.
    await tester.tap(_add);
    await settle(tester);
    expect(pageReads, 1);
    expect(scripts, [kShoppingProductReaderScript]);
    expect(ShoppingSelectionStore.items, hasLength(1));
  });

  testWidgets('hidden when the keyboard is open', (tester) async {
    await pump(tester, resizeForKeyboard: false);
    expect(_add, findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await settle(tester);
    expect(_add, findsNothing);
    expect(_open, findsNothing);
    expect(tester.takeException(), isNull);

    tester.view.resetViewInsets();
    await settle(tester);
    expect(_add, findsOneWidget);
  });

  testWidgets('bag stays inert until the selection sheet exists', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(_open, warnIfMissed: false);
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('english semantics of the bag', (tester) async {
    await pump(tester, locale: AppL10n.en);
    expect(find.bySemanticsLabel('My selection, no items'), findsOneWidget);
  });
}
