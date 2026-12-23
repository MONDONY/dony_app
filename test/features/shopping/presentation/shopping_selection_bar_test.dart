import 'dart:convert';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _product = Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2');
final _cart = Uri.parse('https://www.zara.com/fr/fr/shop/cart');

final _bar = find.byKey(const Key('shopping-selection-bar'));
final _add = find.byKey(const Key('shopping-selection-add'));
final _open = find.byKey(const Key('shopping-selection-open'));
final _hint = find.byKey(const Key('shopping-selection-hint'));
final _already = find.byKey(const Key('shopping-selection-already'));
final _reserve = find.byKey(const Key('shopping-selection-reserve'));
final _skip = find.byKey(const Key('shopping-details-skip'));

const _notProductFr =
    "Ouvrez la page d'un article pour l'ajouter. Le panier, la caisse et "
    'votre compte ne sont jamais lus.';

/// Barre du bas du site marchand : bouton qui lit la
/// fiche produit au tap puis ouvre ses précisions, « Ajouté » sur une page
/// déjà dans la liste, ligne « Ma liste : N articles » et « Réserver »
/// toujours visibles, effacée clavier ouvert.
void main() {
  late _MockAnalytics analytics;
  late ShoppingSiteCubit site;
  late ShoppingSelectionCubit selection;
  late List<String> scripts;
  late int pageReads;
  late Uri? currentPage;
  late bool paymentFrame;
  late String? pageTitle;
  late bool noProductData;

  setUpAll(loadAppFonts);

  setUp(() async {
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
    pageTitle = null;
    noProductData = false;
    // Feuilles de précisions et « Dans votre liste » : leur propre
    // cubit.
    await getIt.reset();
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
    );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    await getIt.reset();
  });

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
          if (!noProductData) {'@type': 'Product', 'name': 'Robe midi satinée'},
        ],
        'meta': <String, String>{},
        'canonical': null,
      });
    },
    currentUrl: () async {
      pageReads++;
      return currentPage;
    },
    title: () async => pageTitle,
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
    VoidCallback? onOpenSelection,
    VoidCallback? onReserve,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    site = ShoppingSiteCubit(analytics, ShoppingSiteBannerMemory())
      ..opened(merchantCode: 'zara', startUrl: _product, withParcel: false);
    if (shown != null) site.pageShown(shown);
    selection = ShoppingSelectionCubit(analytics, FakeShoppingImages());
    addTearDown(site.close);
    addTearDown(selection.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: app!,
        ),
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
                  onOpenSelection: onOpenSelection,
                  onReserve: onReserve,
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

  /// Chaque texte de [finder] est peint à sa largeur intrinsèque, sur une
  /// ligne : ni coupé, ni rapetissé par un `FittedBox`.
  void expectPaintedAtIntrinsicWidth(WidgetTester tester, Finder text) {
    final paragraph = tester.renderObject<RenderParagraph>(text);
    expect(paragraph.didExceedMaxLines, isFalse);
    final intrinsic = paragraph.getMaxIntrinsicWidth(double.infinity);
    expect(paragraph.size.width, greaterThanOrEqualTo(intrinsic - 0.5));
    // Aucun FittedBox qui rapetisse : la largeur peinte (transformée) est
    // celle du texte.
    final painted = tester.getSize(text).width;
    final fitted = find.ancestor(of: text, matching: find.byType(FittedBox));
    if (fitted.evaluate().isNotEmpty) {
      expect(
        painted,
        lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
      );
    }
  }

  group('labels painted at intrinsic width at 360 dp FR and EN', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(locale.languageCode, (tester) async {
        await pump(tester, locale: locale, size: const Size(360, 640));
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, _bar);
        for (final label
            in locale == AppL10n.fr
                ? ['Ajouter', 'Réserver']
                : ['Add', 'Book']) {
          expectPaintedAtIntrinsicWidth(tester, find.text(label));
        }
        expect(tester.getSize(_add).height, 44);
        expect(tester.getSize(_open).height, greaterThanOrEqualTo(44));
        final height = tester.getSize(_bar).height;
        expect(height, lessThanOrEqualTo(108));

        // Grisée hors fiche : aucun indice sous la barre, même hauteur.
        site.pageShown(_cart);
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(_hint, findsNothing);
        expect(tester.getSize(_bar).height, height);
        expectDonyButtonLabelsFit(tester, _bar);
      });
    }
  });

  Future<void> skipDetails(WidgetTester tester) async {
    await tester.tap(_skip);
    await settle(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('Ajouter opens the details sheet titled Ajouté à votre '
      'sélection', (tester) async {
    await pump(tester);
    expect(find.bySemanticsLabel('Ma liste : aucun article'), findsOneWidget);
    expect(_hint, findsNothing);

    await tester.tap(_add);
    await settle(tester);

    expect(scripts, [kShoppingProductReaderScript]);
    expect(ShoppingSelectionStore.items, hasLength(1));
    // Le titre de la feuille sert de confirmation : aucun message en bas.
    expect(find.text('Ajouté à votre liste'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    // Le lien affiché est celui de l'article, déjà nettoyé.
    expect(
      find.text('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
      findsOneWidget,
    );

    await skipDetails(tester);
    expect(find.text('Ajouté à votre liste'), findsNothing);
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(find.bySemanticsLabel('Ma liste : 1 article'), findsOneWidget);
  });

  testWidgets('page already in the selection shows Ajouté', (tester) async {
    await pump(tester);
    expect(_already, findsNothing);
    await tester.tap(_add);
    await settle(tester);
    await skipDetails(tester);

    expect(_add, findsNothing);
    expect(_already, findsOneWidget);
    expect(find.text('Ajouté'), findsOneWidget);
    expect(_reserve, findsOneWidget);

    // Une autre page : de nouveau « Ajouter ».
    site.pageShown(Uri.parse('https://www.zara.com/fr/fr/jupe-p2.html'));
    await settle(tester);
    expect(_already, findsNothing);
    expect(_add, findsOneWidget);

    // Retour sur la page de l'article, adresse brute avec suivi.
    site.pageShown(
      Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2&utm_source=y'),
    );
    await settle(tester);
    expect(_already, findsOneWidget);
  });

  testWidgets('re-tap on a page already in the selection never adds a line', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(_add);
    await settle(tester);
    await skipDetails(tester);
    final scriptsBefore = scripts.length;

    await tester.tap(_already);
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.text('Dans votre liste'), findsOneWidget);
    expect(
      find.byKey(
        Key(
          'shopping-page-lines-item-'
          '${ShoppingSelectionStore.items.single.localId}',
        ),
      ),
      findsOneWidget,
    );
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(scripts, hasLength(scriptsBefore));
  });

  testWidgets('Ajouter une autre taille then Passer : one line, quantity 2', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(_add);
    await settle(tester);
    await skipDetails(tester);

    await tester.tap(_already);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shopping-page-lines-add-another')));
    await settle(tester);
    await tester.pumpAndSettle();

    // Nouvelle ligne, puis ses précisions.
    expect(ShoppingSelectionStore.items, hasLength(2));
    expect(find.text('Ajouté à votre liste'), findsOneWidget);
    await skipDetails(tester);

    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(ShoppingSelectionStore.items.single.quantity, 2);
    expect(
      find.text('Même article, mêmes précisions : la quantité est mise à jour'),
      findsOneWidget,
    );
  });

  testWidgets('merge announced even when the keyboard hides the bar', (
    tester,
  ) async {
    await pump(tester, resizeForKeyboard: false);
    await tester.tap(_add);
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('shopping-details-options')),
      'M',
    );
    await tester.tap(find.byKey(const Key('shopping-details-save')));
    await tester.pumpAndSettle();
    await tester.tap(_already);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shopping-page-lines-add-another')));
    await settle(tester);
    await tester.pumpAndSettle();

    // Clavier ouvert : la barre (et le contexte qui a ouvert la feuille)
    // disparaît.
    await tester.enterText(
      find.byKey(const Key('shopping-details-options')),
      'm',
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pump();
    expect(_bar, findsNothing);
    await tester.tap(find.byKey(const Key('shopping-details-save')));
    await tester.pumpAndSettle();

    expect(ShoppingSelectionStore.items.single.quantity, 2);
    expect(
      find.text('Même article, mêmes précisions : la quantité est mise à jour'),
      findsOneWidget,
    );
    tester.view.resetViewInsets();
  });

  testWidgets('« Ajouté » ouvre les lignes de la page, où « Retirer » '
      'marche', (tester) async {
    await pump(tester);
    await tester.tap(_add);
    await settle(tester);
    await skipDetails(tester);

    await tester.tap(_already);
    await tester.pumpAndSettle();
    final id = ShoppingSelectionStore.items.single.localId;
    await tester.tap(find.byKey(Key('shopping-page-lines-remove-$id')));
    await tester.pumpAndSettle();

    expect(ShoppingSelectionStore.items, isEmpty);
    expect(_add, findsOneWidget);
    expect(_already, findsNothing);
  });

  group('already state fits at 360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(locale.languageCode, (tester) async {
        await pump(tester, locale: locale, size: const Size(360, 640));
        await tester.tap(_add);
        await settle(tester);
        await skipDetails(tester);
        expect(tester.takeException(), isNull);
        expect(_already, findsOneWidget);
        expectDonyButtonLabelsFit(
          tester,
          find.ancestor(of: _already, matching: find.byType(Expanded)).first,
        );
        expect(tester.getSize(_already).height, 44);
        expect(tester.getSize(_already).width, tester.getSize(_reserve).width);
        expectPaintedAtIntrinsicWidth(
          tester,
          find.descendant(
            of: _already,
            matching: find.text(locale == AppL10n.fr ? 'Ajouté' : 'Added'),
          ),
        );
      });
    }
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

  testWidgets('outside a product page the button is dimmed and tapping '
      'shows the message', (tester) async {
    currentPage = _cart;
    await pump(tester, shown: _cart);
    expect(_hint, findsNothing);
    expect(find.text(_notProductFr), findsNothing);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: _add, matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, 0.5);

    await tester.tap(_add);
    await settle(tester);
    expect(pageReads, 1);
    expect(scripts, isEmpty);
    expect(find.text(_notProductFr), findsOneWidget);
  });

  testWidgets('dimmed off a product page, the tap still reads the page', (
    tester,
  ) async {
    await pump(tester, shown: _cart);
    // La page a changé sans que l'écran le sache encore : le tap relit.
    await tester.tap(_add);
    await settle(tester);
    expect(pageReads, 1);
    expect(scripts, [kShoppingProductReaderScript]);
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(find.text('Ajouté à votre liste'), findsOneWidget);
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

  testWidgets('bag without onOpenSelection stays inert', (tester) async {
    await pump(tester);
    await tester.tap(_open, warnIfMissed: false);
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bag opens the selection', (tester) async {
    var opened = 0;
    await pump(tester, onOpenSelection: () => opened++);
    await tester.tap(_open);
    await settle(tester);
    expect(opened, 1);
  });

  group('no Ajouter à la main anywhere', () {
    const manualFr = 'Ajouter à la main';

    testWidgets('payment frame : added under the page title', (tester) async {
      pageTitle = 'Robe midi satinée | ZARA';
      await pump(tester);
      paymentFrame = true;
      await tester.tap(_add);
      await settle(tester);

      expect(scripts, [kShoppingProductReaderScript]);
      final item = ShoppingSelectionStore.items.single;
      expect(item.source, ShoppingItemSource.title);
      expect(item.name, 'Robe midi satinée | ZARA');
      expect(find.text('Ajouté à votre liste'), findsOneWidget);
      // Nom et prix à compléter dans la feuille.
      expect(find.byKey(const Key('shopping-details-name')), findsOneWidget);
      expect(find.byKey(const Key('shopping-details-price')), findsOneWidget);
      expect(find.textContaining(manualFr), findsNothing);
    });

    testWidgets('page without the item details : added under the page '
        'title', (tester) async {
      await pump(tester);
      noProductData = true;
      await tester.tap(_add);
      await settle(tester);
      // Sans titre : le nom de la boutique.
      expect(ShoppingSelectionStore.items.single.name, 'Zara');
      expect(find.text('Ajouté à votre liste'), findsOneWidget);
      expect(find.textContaining(manualFr), findsNothing);
    });

    testWidgets('cart page : refusal only', (tester) async {
      await pump(tester);
      currentPage = _cart;
      await tester.tap(_add);
      await settle(tester);
      expect(find.text(_notProductFr), findsOneWidget);
      expect(find.textContaining(manualFr), findsNothing);
    });

    testWidgets('unreadable address : read failure message', (tester) async {
      await pump(tester);
      currentPage = null;
      await tester.tap(_add);
      await settle(tester);
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(
        find.text('Impossible de lire cette page. Réessayez.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('english semantics of the bag', (tester) async {
    await pump(tester, locale: AppL10n.en);
    expect(find.bySemanticsLabel('My list: no items'), findsOneWidget);
  });

  testWidgets('list line reads Ma liste : 3 articles', (tester) async {
    for (final id in ['a', 'b', 'c']) {
      ShoppingSelectionStore.add(
        ShoppingSelectionItem(
          localId: id,
          merchantKey: 'zara',
          merchantCode: 'zara',
          merchantName: 'Zara',
          name: 'Article $id',
          priceAmount: null,
          priceCurrency: null,
          productUrl: Uri.parse('https://www.zara.com/fr/fr/a-$id.html'),
          imageSourceUrl: null,
          source: ShoppingItemSource.page,
          addedAt: DateTime(2026, 12, 15),
        ),
      );
    }
    var opened = 0;
    await pump(tester, onOpenSelection: () => opened++);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Ma liste : 3 articles'), findsOneWidget);
    expect(
      tester.getSemantics(_open),
      matchesSemantics(
        label: 'Ma liste : 3 articles',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
    );
    // Le nombre se voit, en chiffres tabulaires ; aucun IconButton.
    final count = find.descendant(
      of: _open,
      matching: find.text('Ma liste : 3 articles'),
    );
    expect(count, findsOneWidget);
    expect(
      tester.widget<Text>(count).style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(
      find.descendant(of: _bar, matching: find.byType(IconButton)),
      findsNothing,
    );
    final size = tester.getSize(_open);
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.width, greaterThanOrEqualTo(64));
    await tester.tap(_open);
    await settle(tester);
    expect(opened, 1);
    handle.dispose();
  });

  group('Réserver', () {
    void addItem(String id, {String merchant = 'zara'}) =>
        ShoppingSelectionStore.add(
          ShoppingSelectionItem(
            localId: id,
            merchantKey: merchant,
            merchantCode: merchant,
            merchantName: merchant,
            name: 'Article $id',
            priceAmount: null,
            priceCurrency: null,
            productUrl: Uri.parse('https://www.$merchant.com/fr/a-$id.html'),
            imageSourceUrl: null,
            source: ShoppingItemSource.page,
            addedAt: DateTime(2026, 12, 15),
          ),
        );

    bool enabled(WidgetTester tester) =>
        tester.widget<DonyButton>(_reserve).onPressed != null;

    testWidgets('grisé seulement tant que toute la liste est vide', (
      tester,
    ) async {
      var reserved = 0;
      await pump(tester, onReserve: () => reserved++, onOpenSelection: () {});
      expect(enabled(tester), isFalse);

      addItem('z');
      await settle(tester);
      expect(enabled(tester), isTrue);
      await tester.tap(_reserve);
      expect(reserved, 1);

      ShoppingSelectionStore.remove('z');
      await settle(tester);
      expect(enabled(tester), isFalse);
    });

    // Essai du 23/12 : chez Amazon avec un article Zara, la barre disait
    // « Ma liste : 1 article » et « Réserver » restait grisé sans raison.
    testWidgets('rien de cette boutique mais un article d’une autre : ouvre '
        '« Ma liste »', (tester) async {
      addItem('x', merchant: 'amazon');
      var reserved = 0;
      var opened = 0;
      await pump(
        tester,
        onReserve: () => reserved++,
        onOpenSelection: () => opened++,
      );
      expect(find.text('Ma liste : 1 article'), findsOneWidget);
      expect(enabled(tester), isTrue);

      await tester.tap(_reserve);

      expect(opened, 1);
      expect(reserved, 0);
    });

    testWidgets('même largeur que « Ajouter »', (tester) async {
      await pump(tester, size: const Size(360, 640));
      expect(tester.getSize(_reserve).width, tester.getSize(_add).width);
      expect(tester.getSize(_reserve).height, 44);
    });

    testWidgets('texte à 200 % : aucun débordement', (tester) async {
      addItem('z');
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        await pump(
          tester,
          locale: locale,
          size: const Size(360, 640),
          textScale: 2,
          onReserve: () {},
        );
        expect(tester.takeException(), isNull, reason: '$locale');
      }
    });
  });
}
