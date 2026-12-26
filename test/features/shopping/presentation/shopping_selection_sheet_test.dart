import 'dart:async';
import 'dart:io';

import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_item_details_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _open = find.byKey(const Key('open-selection'));
final _findTraveler = find.byKey(const Key('shopping-selection-find-traveler'));
final _footer = find.byKey(const Key('donyBottomSheetFooter'));

ShoppingSelectionItem _item(
  String id, {
  String key = 'zara',
  String? code = 'zara',
  String shop = 'Zara',
  String name = 'Robe midi satinée',
  double? price = 39.95,
  String? image,
  int quantity = 1,
  String? options,
}) => ShoppingSelectionItem(
  localId: id,
  merchantKey: key,
  merchantCode: code,
  merchantName: shop,
  name: name,
  priceAmount: price,
  priceCurrency: price == null ? null : 'EUR',
  productUrl: Uri.parse('https://$key/p/$id'),
  imageSourceUrl: null,
  localImagePath: image,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 14, 10),
  quantity: quantity,
  options: options,
);

/// Feuille « Ma liste » : articles de la boutique choisie, retrait,
/// « Trouver un voyageur » dans le pied collant.
void main() {
  late _MockAnalytics analytics;
  late FakeShoppingImages images;
  late Object? searchExtra;
  late String location;
  ShoppingSiteArgs? siteArgs;

  setUpAll(loadAppFonts);

  setUp(() async {
    ShoppingSelectionStore.clear();
    DonySnackbar.clearDedup();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    images = FakeShoppingImages();
    searchExtra = null;
    location = '/site';
    siteArgs = null;
    await getIt.reset();
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, images),
    );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester, {
    String initial = 'zara',
    ShoppingSelectionSite? site,
    Locale locale = AppL10n.fr,
    double width = 400,
    List<ShoppingMerchant> merchants = const [],
    ValueChanged<List<ShoppingSelectionItem>>? onResume,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/site',
      routes: [
        GoRoute(
          path: '/site',
          builder: (_, _) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                key: const Key('open-selection'),
                onPressed: () => unawaited(
                  ShoppingSelectionSheet.show(
                    context,
                    initialMerchantKey: initial,
                    site: site,
                    merchants: merchants,
                    onResume: onResume,
                  ),
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingSiteRoute,
          builder: (_, state) {
            siteArgs = state.extra as ShoppingSiteArgs?;
            return const Scaffold(body: Text('site'));
          },
        ),
        GoRoute(
          path: kShoppingTripsRoute,
          builder: (_, state) {
            searchExtra = state.extra;
            location = state.uri.path;
            return const Scaffold(body: Text('voyageurs'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pump();
    await tester.tap(_open);
    await tester.pumpAndSettle();
  }

  List<Map<String, Object>> emitted(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.cast<Map<String, Object>>();

  testWidgets('lists the chosen merchant\'s items', (tester) async {
    ShoppingSelectionStore.add(_item('z1'));
    ShoppingSelectionStore.add(_item('z2', name: 'Jupe plissée', price: null));
    ShoppingSelectionStore.add(
      _item(
        'a1',
        key: 'amazon',
        code: 'amazon',
        shop: 'Amazon',
        name: 'Bouilloire électrique',
      ),
    );
    await pump(tester);

    expect(find.text('Ma liste'), findsOneWidget);
    // Une puce par boutique, la boutique du site choisie.
    expect(
      find.byKey(const Key('shopping-selection-merchant-zara')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('shopping-selection-merchant-amazon')),
      findsOneWidget,
    );
    expect(find.text('Robe midi satinée'), findsOneWidget);
    expect(find.text('Jupe plissée'), findsOneWidget);
    expect(find.text('Prix non lu'), findsOneWidget);
    expect(find.text('2 articles'), findsOneWidget);
    expect(find.text('Bouilloire électrique'), findsNothing);
    expect(emitted(AnalyticsEvents.shoppingSelectionOpened).single, {
      'count': 3,
      'merchants': 2,
    });

    await tester.tap(
      find.byKey(const Key('shopping-selection-merchant-amazon')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bouilloire électrique'), findsOneWidget);
    expect(find.text('Robe midi satinée'), findsNothing);
    expect(find.text('1 article'), findsOneWidget);
  });

  testWidgets('one shop only : no chips', (tester) async {
    ShoppingSelectionStore.add(_item('z1'));
    await pump(tester);
    expect(
      find.byKey(const Key('shopping-selection-merchant-zara')),
      findsNothing,
    );
    expect(find.text('Robe midi satinée'), findsOneWidget);
  });

  testWidgets('opened from a shop without items : another shop is shown', (
    tester,
  ) async {
    ShoppingSelectionStore.add(
      _item('a1', key: 'amazon', code: 'amazon', shop: 'Amazon'),
    );
    // Ouverte depuis Zara, qui n'a aucun article.
    await pump(tester);
    expect(find.byKey(const Key('shopping-selection-item-a1')), findsOneWidget);
    expect(tester.widget<DonyButton>(_findTraveler).onPressed, isNotNull);
  });

  testWidgets('remove deletes the row and its file', (tester) async {
    final dir = Directory.systemTemp.createTempSync('shopping_sheet_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/z1.jpg')..writeAsBytesSync([1, 2, 3]);
    ShoppingSelectionStore.add(_item('z1', image: file.path));
    ShoppingSelectionStore.add(_item('z2', name: 'Jupe plissée'));
    await pump(tester);

    await tester.tap(find.byKey(const Key('shopping-selection-remove-z1')));
    await tester.pumpAndSettle();

    expect(find.text('Robe midi satinée'), findsNothing);
    expect(find.text('Jupe plissée'), findsOneWidget);
    expect(ShoppingSelectionStore.items.map((i) => i.localId), ['z2']);
    expect(images.discarded, [file.path]);
    expect(file.existsSync(), isFalse);
    expect(emitted(AnalyticsEvents.shoppingSelectionItemRemoved).single, {
      'merchant': 'zara',
      'count': 1,
    });
  });

  testWidgets('last item of a shop removed : the other shop is shown', (
    tester,
  ) async {
    ShoppingSelectionStore.add(_item('z1'));
    ShoppingSelectionStore.add(
      _item(
        'a1',
        key: 'amazon',
        code: 'amazon',
        shop: 'Amazon',
        name: 'Bouilloire électrique',
      ),
    );
    await pump(tester);
    await tester.tap(find.byKey(const Key('shopping-selection-remove-z1')));
    await tester.pumpAndSettle();
    expect(find.text('Bouilloire électrique'), findsOneWidget);
    expect(tester.widget<DonyButton>(_findTraveler).onPressed, isNotNull);
  });

  testWidgets('disabled without items', (tester) async {
    await pump(tester);
    expect(
      find.text(
        "Votre liste est vide. Ouvrez la page d'un article et touchez "
        'Ajouter.',
      ),
      findsOneWidget,
    );
    expect(tester.widget<DonyButton>(_findTraveler).onPressed, isNull);
  });

  testWidgets('Trouver un voyageur : draft of the chosen shop, travelers '
      'for the order', (tester) async {
    ShoppingSelectionStore.add(_item('z1'));
    ShoppingSelectionStore.add(
      _item('a1', key: 'amazon', code: 'amazon', shop: 'Amazon'),
    );
    await pump(tester);

    await tester.tap(_findTraveler);
    await tester.pumpAndSettle();

    final draft = (searchExtra! as ShoppingTripsArgs).draft;
    expect(draft.merchantKey, 'zara');
    expect(draft.items.map((i) => i.localId), ['z1']);
    expect(location, kShoppingTripsRoute);
    expect(find.text('Ma liste'), findsNothing);
    expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
      'merchant': 'zara',
      'items': 1,
      'surface': 'sheet',
    });
  });

  const zaraSite = (
    merchantKey: 'zara',
    merchantCode: 'zara',
    merchantName: 'Zara',
  );
  const noteFr = "Vous ne payez rien tant qu'un voyageur n'a pas accepté.";

  testWidgets('Trouver un voyageur without items drafts the site merchant '
      'with its code', (tester) async {
    await pump(tester, site: zaraSite);
    expect(tester.widget<DonyButton>(_findTraveler).onPressed, isNotNull);

    await tester.tap(_findTraveler);
    // Second appui pendant la fermeture : ni second brouillon ni seconde
    // mesure.
    await tester.tap(_findTraveler, warnIfMissed: false);
    await tester.pumpAndSettle();

    final draft = (searchExtra! as ShoppingTripsArgs).draft;
    expect(draft.merchantKey, 'zara');
    expect(draft.merchantCode, 'zara');
    expect(draft.merchantName, 'Zara');
    expect(draft.items, isEmpty);
    expect(location, kShoppingTripsRoute);
    expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
      'merchant': 'zara',
      'items': 0,
      'surface': 'sheet',
    });
  });

  testWidgets('other site without items : the host is drafted, never '
      'measured', (tester) async {
    await pump(
      tester,
      initial: 'shop.example.com',
      site: (
        merchantKey: 'shop.example.com',
        merchantCode: null,
        merchantName: 'shop.example.com',
      ),
    );
    await tester.tap(_findTraveler);
    await tester.pumpAndSettle();

    final draft = (searchExtra! as ShoppingTripsArgs).draft;
    expect(draft.merchantKey, 'shop.example.com');
    expect(draft.merchantCode, isNull);
    expect(draft.merchantName, isNull);
    expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
      'items': 0,
      'surface': 'sheet',
    });
  });

  testWidgets('disabled without items for another merchant', (tester) async {
    await pump(tester, initial: 'shein', site: zaraSite);
    expect(tester.widget<DonyButton>(_findTraveler).onPressed, isNull);
  });

  testWidgets('note Vous ne payez rien… under the list', (tester) async {
    ShoppingSelectionStore.add(_item('z1'));
    await pump(tester, site: zaraSite);
    final note = find.text(noteFr);
    expect(note, findsOneWidget);
    expect(
      tester.getTopLeft(note).dy,
      greaterThan(
        tester
            .getBottomLeft(
              find.byKey(const Key('shopping-selection-remove-z1')),
            )
            .dy,
      ),
    );
  });

  testWidgets('note under the empty selection too', (tester) async {
    await pump(tester, site: zaraSite);
    expect(find.text(noteFr), findsOneWidget);
  });

  group(
    'Trouver un voyageur lives in stickyBottom and fits at 360 dp FR/EN',
    () {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        testWidgets(locale.languageCode, (tester) async {
          ShoppingSelectionStore.add(
            _item(
              'z1',
              name:
                  'Robe midi satinée à fines bretelles, coupe ajustée et '
                  'longueur mi-mollet, coloris vert sauge',
            ),
          );
          ShoppingSelectionStore.add(
            _item('a1', key: 'amazon', code: 'amazon', shop: 'Amazon'),
          );
          await pump(tester, locale: locale, width: 360);

          expect(tester.takeException(), isNull);
          expect(
            find.descendant(of: _footer, matching: _findTraveler),
            findsOneWidget,
          );
          expect(
            find.ancestor(of: _findTraveler, matching: find.byType(Scrollable)),
            findsNothing,
          );
          expectDonyButtonLabelsFit(tester, _footer);
        });
      }
    },
  );

  group('« Reprendre chez » (ouverte depuis « En cours »)', () {
    final resume = find.byKey(const Key('shopping-selection-resume'));

    testWidgets('closes the sheet and hands the items of the shown shop', (
      tester,
    ) async {
      final resumed = <List<String>>[];
      ShoppingSelectionStore.add(_item('z1'));
      ShoppingSelectionStore.add(_item('a1', key: 'amazon', shop: 'Amazon'));
      ShoppingSelectionStore.add(_item('z2', name: 'Jupe'));
      await pump(
        tester,
        onResume: (items) => resumed.add([for (final i in items) i.localId]),
      );
      expect(find.text('Reprendre chez Zara'), findsOneWidget);
      // Le choix d'un voyageur reste le premier bouton.
      expect(
        tester.getTopLeft(_findTraveler).dy,
        lessThan(tester.getTopLeft(resume).dy),
      );

      await tester.tap(
        find.byKey(const Key('shopping-selection-merchant-amazon')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reprendre chez Amazon'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('shopping-selection-merchant-zara')),
      );
      await tester.pumpAndSettle();

      await tester.tap(resume);
      await tester.tap(resume, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(resumed, [
        ['z1', 'z2'],
      ]);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(const Key('open-selection')), findsOneWidget);
    });

    testWidgets('absent from a site and without items', (tester) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester);
      expect(resume, findsNothing);

      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
      ShoppingSelectionStore.clear();
      await tester.pumpWidget(const SizedBox());
      await pump(tester, onResume: (_) {});
      expect(resume, findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('fits on one line at 360 dp ${locale.languageCode}', (
        tester,
      ) async {
        ShoppingSelectionStore.add(
          _item('x1', key: 'x', shop: 'Une boutique au nom vraiment long'),
        );
        await pump(
          tester,
          initial: 'x',
          width: 360,
          locale: locale,
          onResume: (_) {},
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
      });
    }
  });

  group('lot 2c : changer de boutique', () {
    Key chip(String code) => Key('shopping-selection-switch-$code');
    const switchHintFr = 'Changez de boutique sans perdre votre liste';

    testWidgets('switch row lists the vitrine shops except the open one', (
      tester,
    ) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(
        tester,
        site: zaraSite,
        merchants: kEmbeddedShoppingMerchants.reversed.toList(),
      );

      expect(find.text('Continuer vos achats'), findsOneWidget);
      expect(find.text(switchHintFr), findsOneWidget);
      expect(find.byKey(chip('zara')), findsNothing);
      final shown = [
        for (final m in kEmbeddedShoppingMerchants)
          if (m.code != 'zara') m,
      ];
      for (final m in shown) {
        expect(find.byKey(chip(m.code)), findsOneWidget, reason: m.code);
      }
      // Triées par `order`, quel que soit l'ordre reçu.
      final lefts = [
        for (final m in shown) tester.getTopLeft(find.byKey(chip(m.code))).dx,
      ];
      expect(lefts, [...lefts]..sort());
      // Le nom seulement : pas de logo.
      expect(find.text('Shein'), findsOneWidget);
    });

    testWidgets('empty selection : the row is there too', (tester) async {
      await pump(tester, site: zaraSite, merchants: kEmbeddedShoppingMerchants);
      expect(find.text('Continuer vos achats'), findsOneWidget);
      expect(find.byKey(chip('shein')), findsOneWidget);
    });

    testWidgets('no switch row without merchants', (tester) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester, site: zaraSite);
      expect(find.text('Continuer vos achats'), findsNothing);
      expect(find.text(switchHintFr), findsNothing);
    });

    testWidgets('other site : every shop of the vitrine is listed', (
      tester,
    ) async {
      await pump(
        tester,
        initial: 'shop.example.com',
        site: (
          merchantKey: 'shop.example.com',
          merchantCode: null,
          merchantName: 'shop.example.com',
        ),
        merchants: kEmbeddedShoppingMerchants,
      );
      for (final m in kEmbeddedShoppingMerchants) {
        expect(find.byKey(chip(m.code)), findsOneWidget, reason: m.code);
      }
    });

    testWidgets('tap : measured, sheet closed, replacement route with the '
        'shop start page', (tester) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester, site: zaraSite, merchants: kEmbeddedShoppingMerchants);
      final shein = kEmbeddedShoppingMerchants.firstWhere(
        (m) => m.code == 'shein',
      );

      await tester.ensureVisible(find.byKey(chip('shein')));
      await tester.tap(find.byKey(chip('shein')));
      // Second appui pendant la fermeture : une seule bascule.
      await tester.tap(find.byKey(chip('shein')), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Ma liste'), findsNothing);
      expect(
        siteArgs,
        ShoppingSiteArgs(merchantCode: 'shein', startUrl: shein.startUrl),
      );
      expect(emitted(AnalyticsEvents.shoppingSelectionMerchantSwitched), [
        {'merchant': 'shein', 'count': 1},
      ]);
      expect(ShoppingSelectionStore.items.map((i) => i.localId), ['z1']);
    });

    // Ouverte depuis un site, la feuille remplace ce site ; depuis la
    // vitrine, elle la ferait disparaître de la pile.
    testWidgets('selection opened from home pushes the next shop: the way '
        'back is the home', (tester) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester, merchants: kEmbeddedShoppingMerchants);
      // Aucun site ouvert : toutes les boutiques sont proposées.
      expect(find.byKey(chip('zara')), findsOneWidget);

      await tester.ensureVisible(find.byKey(chip('shein')));
      await tester.tap(find.byKey(chip('shein')));
      await tester.pumpAndSettle();
      expect(siteArgs?.merchantCode, 'shein');

      final router = GoRouter.of(tester.element(find.text('site')));
      expect(router.canPop(), isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(_open, findsOneWidget);
    });

    testWidgets('opened from a site: that site is replaced, not stacked', (
      tester,
    ) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester, site: zaraSite, merchants: kEmbeddedShoppingMerchants);

      await tester.ensureVisible(find.byKey(chip('shein')));
      await tester.tap(find.byKey(chip('shein')));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.text('site')));
      expect(router.canPop(), isFalse);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('chips fit on one line at 360 dp ${locale.languageCode}', (
        tester,
      ) async {
        ShoppingSelectionStore.add(_item('z1'));
        await pump(
          tester,
          locale: locale,
          width: 360,
          site: zaraSite,
          merchants: [
            ...kEmbeddedShoppingMerchants,
            ShoppingMerchant(
              code: 'boutique-longue',
              name: 'Une boutique au nom vraiment très long',
              startUrl: Uri.parse('https://boutique.example/'),
              order: 99,
            ),
          ],
        );

        expect(tester.takeException(), isNull);
        final row = find.byKey(const Key('shopping-selection-switch-row'));
        expect(row, findsOneWidget);
        final chips = find.descendant(of: row, matching: find.byType(DonyChip));
        expect(chips, findsWidgets);
        for (final c in chips.evaluate()) {
          final label = find.descendant(
            of: find.byWidget(c.widget),
            matching: find.byType(Text),
          );
          for (final t in tester.widgetList<Text>(label)) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.byWidget(c.widget),
                matching: find.text(t.data!),
              ),
            );
            // Largeur illimitée : `didExceedMaxLines` ne dit rien. Le
            // libellé entier tient si la largeur peinte égale sa largeur
            // intrinsèque (ni coupé, ni rogné, ni en points de suspension).
            expect(
              paragraph.size.width,
              closeTo(paragraph.getMaxIntrinsicWidth(double.infinity), 0.5),
              reason: t.data,
            );
          }
        }
        // Le titre et l'indice tiennent aussi, sans déborder.
        expect(
          find.text(
            locale == AppL10n.fr ? 'Continuer vos achats' : 'Keep shopping',
          ),
          findsOneWidget,
        );
      });
    }
  });

  group('lot 2c : prix du lecteur, quantité et précisions', () {
    setUp(() {
      ActiveRates.setServerRates({'XOF': 655.957});
      debugShoppingReaderCurrency = () => SupportedCurrency.xof;
    });

    tearDown(() {
      ActiveRates.resetForTest();
      debugShoppingReaderCurrency = null;
    });

    String plain(String s) => s.replaceAll(RegExp('[\u00A0\u202F]'), ' ');

    bool hasText(WidgetTester tester, String expected) => tester
        .widgetList<Text>(find.byType(Text))
        .any((t) => t.data != null && plain(t.data!) == expected);

    testWidgets(
      'selection row shows Quantité 2 · M, bleu and the converted price',
      (tester) async {
        ShoppingSelectionStore.add(
          _item('z1', quantity: 2, options: 'M, bleu'),
        );
        await pump(tester);

        expect(find.text('Quantité 2 · M, bleu'), findsOneWidget);
        expect(hasText(tester, '≈ 26 205 F CFA (39,95 €)'), isTrue);
      },
    );

    testWidgets('quantity 1 without options shows no extras line', (
      tester,
    ) async {
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester);

      expect(
        find.byKey(const Key('shopping-selection-extras-z1')),
        findsNothing,
      );
    });

    testWidgets('tap on a selection row opens the details sheet', (
      tester,
    ) async {
      ShoppingSelectionStore.add(_item('z1', quantity: 2, options: 'M'));
      await pump(tester);

      await tester.tap(find.byKey(const Key('shopping-selection-edit-z1')));
      await tester.pumpAndSettle();

      expect(find.text("Précisions de l'article"), findsOneWidget);
      expect(find.byKey(const Key('shopping-details-save')), findsOneWidget);
      expect(ShoppingItemDetailsSheet.analyticsName, 'shopping/item-details');
    });

    testWidgets('the tappable row reads as a button with an edit hint', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      ShoppingSelectionStore.add(_item('z1'));
      await pump(tester);

      expect(
        tester.getSemantics(
          find.byKey(const Key('shopping-selection-edit-z1')),
        ),
        isSemantics(isButton: true, hint: 'Modifier les précisions'),
      );
      semantics.dispose();
    });

    group('price line never overflows at 360 dp with the longest label', () {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        testWidgets(locale.languageCode, (tester) async {
          ShoppingSelectionStore.add(
            _item(
              'z1',
              price: 99999.99,
              quantity: 99,
              options:
                  'Taille XXL, coloris vert sauge, manches longues, '
                  'doublure en satin, livraison avant Noël svp',
            ),
          );
          await pump(tester, locale: locale, width: 360);

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('shopping-selection-price-z1')),
            findsOneWidget,
          );
        });
      }
    });
  });
}
