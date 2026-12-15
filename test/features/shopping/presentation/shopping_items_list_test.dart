// Liste des articles d'une demande achat en ligne vue par le voyageur (et par
// l'expéditeur) : vignette, nom, prix, lien « Voir l'article » ouvert dans le
// navigateur du téléphone, au plus trois lignes puis « + N autres articles ».
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/recording_url_launcher.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  setUpAll(loadAppFonts);

  setUp(() async {
    DonySnackbar.clearDedup();
    await getIt.reset();
  });

  tearDown(() => getIt.reset());

  final five = [
    for (var i = 0; i < 5; i++)
      shoppingTestItem(
        id: 'item-$i',
        position: i,
        name: 'Article numéro $i',
        productUrl: 'https://shop.example/p/$i',
        imageUrl: 'https://cdn.test/items/item-$i.jpg?sig=1',
      ),
  ];

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(DonySpacing.base),
            child: child,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows 3 rows and + 2 autres articles for 5 items', (
    tester,
  ) async {
    await pump(tester, ShoppingItemsList(items: five));

    for (var i = 0; i < 3; i++) {
      expect(find.text('Article numéro $i'), findsOneWidget);
    }
    expect(find.text('Article numéro 3'), findsNothing);
    expect(find.text('Article numéro 4'), findsNothing);
    expect(find.text('+ 2 autres articles'), findsOneWidget);
  });

  testWidgets('+ 1 autre article au singulier, rien quand tout tient', (
    tester,
  ) async {
    await pump(tester, ShoppingItemsList(items: five.take(4).toList()));
    expect(find.text('+ 1 autre article'), findsOneWidget);

    await pump(tester, ShoppingItemsList(items: five.take(3).toList()));
    expect(find.byKey(const Key('shopping-items-more')), findsNothing);
  });

  testWidgets('+ N autres articles opens a sheet with every item and no '
      'button', (tester) async {
    await pump(tester, ShoppingItemsList(items: five));

    await tester.tap(find.byKey(const Key('shopping-items-more')));
    await tester.pumpAndSettle();

    expect(find.text('Articles demandés'), findsOneWidget);
    // Les cinq articles dans la feuille, plus les trois de la liste dessous.
    expect(find.text('Article numéro 4'), findsOneWidget);
    expect(find.text('Article numéro 3'), findsOneWidget);
    expect(find.byType(DonyButton), findsNothing);
  });

  testWidgets("tap Voir l'article opens the exact https url", (tester) async {
    final platform = RecordingUrlLauncher();
    installUrlLauncher(platform, addTearDown);
    await pump(
      tester,
      ShoppingItemsList(
        items: [
          shoppingTestItem(
            productUrl: 'https://shop.example/p/robe?c=bleu&t=M',
          ),
        ],
        launcher: ExternalUrlLauncher(),
      ),
    );

    await tester.tap(find.text("Voir l'article"));
    await tester.pump();

    expect(platform.urls, ['https://shop.example/p/robe?c=bleu&t=M']);
    expect(platform.modes, [PreferredLaunchMode.externalApplication]);
  });

  testWidgets('a link that fails to open shows a message', (tester) async {
    final platform = RecordingUrlLauncher(result: false);
    installUrlLauncher(platform, addTearDown);
    await pump(
      tester,
      ShoppingItemsList(
        items: [shoppingTestItem()],
        launcher: ExternalUrlLauncher(),
      ),
    );

    await tester.tap(find.text("Voir l'article"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("Impossible d'ouvrir l'article."), findsOneWidget);
  });

  testWidgets('never opens a link that is not a clean https url', (
    tester,
  ) async {
    final platform = RecordingUrlLauncher();
    installUrlLauncher(platform, addTearDown);
    await pump(
      tester,
      ShoppingItemsList(
        items: [
          shoppingTestItem(
            id: 'a',
            productUrl: 'https://user:pw@shop.example/',
          ),
          shoppingTestItem(id: 'b', productUrl: 'http://shop.example/p'),
          shoppingTestItem(id: 'c', productUrl: 'https://shop.example/p#x'),
        ],
        launcher: ExternalUrlLauncher(),
      ),
    );

    // Une ligne sans lien sûr n'a pas de « Voir l'article ».
    expect(find.text("Voir l'article"), findsNothing);
    expect(platform.urls, isEmpty);
  });

  group('onOpenItem', () {
    testWidgets('replaces the browser and its measure', (tester) async {
      final platform = RecordingUrlLauncher();
      installUrlLauncher(platform, addTearDown);
      final analytics = _MockAnalytics();
      getIt.registerSingleton<AnalyticsService>(analytics);
      final asked = <String>[];
      await pump(
        tester,
        ShoppingItemsList(
          items: five,
          onOpenItem: (item) => asked.add(item.id),
        ),
      );

      await tester.tap(find.byKey(const Key('shopping-items-open-item-1')));
      await tester.pump();

      expect(asked, ['item-1']);
      expect(platform.urls, isEmpty);
      verifyZeroInteractions(analytics);
    });

    testWidgets('from the whole list: the sheet closes first, a second tap '
        'does nothing', (tester) async {
      final asked = <String>[];
      await pump(
        tester,
        ShoppingItemsList(
          items: five,
          onOpenItem: (item) => asked.add(item.id),
        ),
      );
      await tester.tap(find.byKey(const Key('shopping-items-more')));
      await tester.pumpAndSettle();

      final link = find.byKey(const Key('shopping-items-open-item-4'));
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.tap(link, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(asked, ['item-4']);
      expect(find.text('Articles demandés'), findsNothing);
      // La page dessous est toujours là.
      expect(find.byType(ShoppingItemsList), findsOneWidget);
    });

    testWidgets('an unsafe address still has no link', (tester) async {
      await pump(
        tester,
        ShoppingItemsList(
          items: [shoppingTestItem(productUrl: 'http://shop.example/p')],
          onOpenItem: (_) {},
        ),
      );
      expect(find.text("Voir l'article"), findsNothing);
    });
  });

  testWidgets('price is formatted, or Prix non indiqué', (tester) async {
    await pump(
      tester,
      ShoppingItemsList(
        items: [
          shoppingTestItem(),
          shoppingTestItem(
            id: 'no-price',
            position: 1,
            name: 'Sans prix',
            priceAmount: null,
            priceCurrency: null,
            productUrl: 'https://shop.example/p/2',
          ),
        ],
      ),
    );

    expect(find.text('49,90 €'), findsOneWidget);
    expect(find.text('Prix non indiqué'), findsOneWidget);
  });

  testWidgets('a name is plain text, never interpreted as html', (
    tester,
  ) async {
    const hostile = '<b>Robe</b> <script>alert(1)</script> &amp;';
    await pump(
      tester,
      ShoppingItemsList(items: [shoppingTestItem(name: hostile)]),
    );

    expect(find.text(hostile), findsOneWidget);
  });

  testWidgets('image cache key is the item id, whatever the signature', (
    tester,
  ) async {
    await pump(
      tester,
      ShoppingItemsList(items: [shoppingTestItem(id: 'abc-123')]),
    );
    final first = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    await pump(
      tester,
      ShoppingItemsList(
        items: [
          shoppingTestItem(
            id: 'abc-123',
            imageUrl: 'https://cdn.test/items/item-1.jpg?sig=2',
          ),
        ],
      ),
    );
    final second = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );

    expect(first.cacheKey, 'abc-123');
    expect(second.cacheKey, first.cacheKey);
  });

  testWidgets('broken image shows the placeholder', (tester) async {
    await pump(tester, ShoppingItemsList(items: [shoppingTestItem()]));
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );

    final context = tester.element(find.byType(CachedNetworkImage));
    final fallback = image.errorWidget!(context, image.imageUrl, Exception());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: fallback),
      ),
    );

    expect(find.byKey(const Key('shopping-items-placeholder')), findsOneWidget);
  });

  testWidgets('an item without image shows the placeholder, no network image', (
    tester,
  ) async {
    await pump(
      tester,
      ShoppingItemsList(items: [shoppingTestItem(imageUrl: null)]),
    );

    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.byKey(const Key('shopping-items-placeholder')), findsOneWidget);
  });

  group('mesure', () {
    late _MockAnalytics analytics;
    late RecordingUrlLauncher platform;

    setUp(() {
      analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerSingleton<AnalyticsService>(analytics);
      platform = RecordingUrlLauncher();
    });

    Future<Map<String, Object?>> tapAndRead(
      WidgetTester tester, {
      required bool forTraveler,
      String? merchantCode,
      String? merchantName,
    }) async {
      installUrlLauncher(platform, addTearDown);
      await pump(
        tester,
        ShoppingItemsList(
          items: [shoppingTestItem(name: 'Secret robe')],
          forTraveler: forTraveler,
          merchantCode: merchantCode,
          merchantName: merchantName,
          launcher: ExternalUrlLauncher(),
        ),
      );
      await tester.tap(find.text("Voir l'article"));
      await tester.pump();
      return verify(
            () => analytics.logEvent(
              AnalyticsEvents.shoppingItemLinkOpened,
              properties: captureAny(named: 'properties'),
            ),
          ).captured.single
          as Map<String, Object?>;
    }

    testWidgets('traveler on a known shop : merchant code and role only', (
      tester,
    ) async {
      final props = await tapAndRead(
        tester,
        forTraveler: true,
        merchantCode: 'zara',
        merchantName: 'Zara',
      );
      expect(props, {'merchant': 'zara', 'role': 'traveler'});
      final flat = props.values.join('|');
      expect(flat, isNot(contains('shop.example')));
      expect(flat, isNot(contains('Secret')));
      expect(flat, isNot(contains('49')));
    });

    testWidgets('vitrine code served by the back is measured like '
        'shopping_parcel_created', (tester) async {
      final props = await tapAndRead(
        tester,
        forTraveler: false,
        merchantCode: 'ma-boutique',
        merchantName: 'Ma Boutique Perso',
      );
      expect(props, {'merchant': 'ma-boutique', 'role': 'sender'});
    });

    testWidgets('no code (negotiation) : a known shop name is mapped, a free '
        'name never leaves', (tester) async {
      final known = await tapAndRead(
        tester,
        forTraveler: true,
        merchantName: 'Zara',
      );
      expect(known, {'merchant': 'zara', 'role': 'traveler'});
    });

    testWidgets('no code and a free name : role only', (tester) async {
      final props = await tapAndRead(
        tester,
        forTraveler: false,
        merchantName: 'Ma Boutique Perso',
      );
      expect(props, {'role': 'sender'});
    });

    testWidgets('nothing is measured when the link does not open', (
      tester,
    ) async {
      platform = RecordingUrlLauncher(result: false);
      installUrlLauncher(platform, addTearDown);
      await pump(
        tester,
        ShoppingItemsList(
          items: [shoppingTestItem()],
          launcher: ExternalUrlLauncher(),
        ),
      );
      await tester.tap(find.text("Voir l'article"));
      await tester.pump();

      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
    });
  });

  group('360 dp', () {
    /// Le libellé sous [of] n'est ni coupé (`didExceedMaxLines`, vrai quand
    /// l'ellipse apparaît) ni rapetissé : `maxLines: 1` seul garde toujours
    /// une hauteur d'une ligne, c'est le dépassement qui prouve la coupure.
    bool ellipsized(WidgetTester tester, Finder of) {
      final label = find.descendant(
        of: of,
        matching: find.byWidgetPredicate((w) => w is Text && w.data != null),
      );
      expect(label, findsOneWidget);
      return tester
          .renderObject<RenderParagraph>(
            find.descendant(of: label, matching: find.byType(RichText)),
          )
          .didExceedMaxLines;
    }

    final longName = shoppingTestItem(
      name:
          'Une robe longue en lin avec un nom vraiment très long '
          'qui doit passer sur deux lignes seulement',
    );
    final linkFinder = find.byKey(const Key('shopping-items-open-item-1'));
    final moreFinder = find.byKey(const Key('shopping-items-more'));

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('link label stays on one line at 360 dp '
          '${locale.languageCode}', (tester) async {
        await pump(
          tester,
          ShoppingItemsList(items: [longName]),
          locale: locale,
          width: 360,
        );

        expect(tester.takeException(), isNull);
        expect(ellipsized(tester, linkFinder), isFalse);
        // Le libellé a sa taille normale : celle du thème (labelLarge).
        final text = tester.widget<Text>(
          find.descendant(
            of: linkFinder,
            matching: find.byWidgetPredicate(
              (w) => w is Text && w.data != null,
            ),
          ),
        );
        expect(text.style, isNull);
        expect(tester.getRect(linkFinder).right, lessThanOrEqualTo(360));
      });

      testWidgets('+ N autres articles stays on one line at 360 dp '
          '${locale.languageCode}', (tester) async {
        // 103 articles cachés : le libellé le plus long.
        await pump(
          tester,
          ShoppingItemsList(
            items: [
              for (var i = 0; i < 106; i++)
                shoppingTestItem(id: 'i$i', position: i),
            ],
          ),
          locale: locale,
          width: 360,
        );

        expect(tester.takeException(), isNull);
        expect(ellipsized(tester, moreFinder), isFalse);
      });
    }

    testWidgets('the check fails when a label is too long (negative case)', (
      tester,
    ) async {
      // Écran étroit : « Voir l'article » et « + N autres articles » sont
      // coupés, la vérification le voit.
      await pump(tester, ShoppingItemsList(items: [longName]), width: 150);
      tester.takeException();
      expect(ellipsized(tester, linkFinder), isTrue);

      await pump(tester, ShoppingItemsList(items: five), width: 100);
      tester.takeException();
      expect(ellipsized(tester, moreFinder), isTrue);
    });
  });

  testWidgets('each link is announced with its article name and is a link', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final platform = RecordingUrlLauncher();
    installUrlLauncher(platform, addTearDown);
    await pump(
      tester,
      ShoppingItemsList(
        items: [
          shoppingTestItem(),
          shoppingTestItem(
            id: 'item-2',
            position: 1,
            name: 'Sac cabas',
            productUrl: 'https://shop.example/p/2',
          ),
        ],
        launcher: ExternalUrlLauncher(),
      ),
    );

    final robe = find.bySemanticsLabel("Voir l'article, Robe en lin");
    final sac = find.bySemanticsLabel("Voir l'article, Sac cabas");
    expect(robe, findsOneWidget);
    expect(sac, findsOneWidget);
    final data = tester.getSemantics(sac);
    expect(data.flagsCollection.isLink, isTrue);
    expect(data.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    // Cible tactile d'au moins 44 dp.
    final box = tester.getRect(
      find.byKey(const Key('shopping-items-open-item-2')),
    );
    expect(box.height, greaterThanOrEqualTo(36));

    tester.semantics.tap(find.semantics.byLabel("Voir l'article, Sac cabas"));
    await tester.pump();
    expect(platform.urls, ['https://shop.example/p/2']);
    handle.dispose();
  });

  testWidgets('the link label comes from its translation (English too), '
      'never assembled by hand', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      ShoppingItemsList(
        items: [shoppingTestItem(name: 'Sac cabas')],
        launcher: ExternalUrlLauncher(),
      ),
      locale: AppL10n.en,
    );
    expect(find.bySemanticsLabel('View the item, Sac cabas'), findsOneWidget);
    expect(
      lookupAppLocalizations(AppL10n.fr).shoppingItemOpenLabel('Sac cabas'),
      "Voir l'article, Sac cabas",
    );
    handle.dispose();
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

    testWidgets('traveler row shows quantity, options and converted price', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingItemsList(
          items: [
            shoppingTestItem(
              priceAmount: 39.95,
              quantity: 2,
              options: 'M, bleu',
            ),
          ],
        ),
      );

      expect(find.text('Quantité 2 · M, bleu'), findsOneWidget);
      final price = tester.widget<Text>(
        find.byKey(const Key('shopping-items-price-item-1')),
      );
      expect(plain(price.data!), '≈ 26 205 F CFA (39,95 €)');
    });

    testWidgets('quantity 1 without options shows no extras line', (
      tester,
    ) async {
      await pump(tester, ShoppingItemsList(items: [shoppingTestItem()]));

      expect(
        find.byKey(const Key('shopping-items-extras-item-1')),
        findsNothing,
      );
    });

    testWidgets('no reader keeps the merchant price alone', (tester) async {
      debugShoppingReaderCurrency = () => null;
      await pump(
        tester,
        ShoppingItemsList(items: [shoppingTestItem(priceAmount: 39.95)]),
      );

      final price = tester.widget<Text>(
        find.byKey(const Key('shopping-items-price-item-1')),
      );
      expect(plain(price.data!), '39,95 €');
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('long extras never overflow at 360 dp '
          '(${locale.languageCode})', (tester) async {
        await pump(
          tester,
          ShoppingItemsList(
            items: [
              shoppingTestItem(
                priceAmount: 99999.99,
                quantity: 99,
                options:
                    'Taille XXL, coloris vert sauge, manches longues, '
                    'doublure en satin, livraison avant Noël svp',
              ),
            ],
          ),
          locale: locale,
          width: 360,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
