// Section « En cours » de la vitrine Shopping : colis à commander, transport
// à payer, sélection par boutique, propositions en discussion. Chaque geste
// ouvre un seul écran, et le retour relit ce qui est en cours.
import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_ongoing_section.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/recording_url_launcher.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockBidRepository extends Mock implements BidRepository {}

const _longShop = 'Une boutique au nom vraiment très long';

/// Boutique servie par le back, absente du catalogue embarqué.
final _served = ShoppingMerchant(
  code: 'kiabi',
  name: 'Kiabi',
  startUrl: Uri.parse('https://www.kiabi.com/'),
  order: 40,
);

ShoppingItem _article(int i, {String host = 'www.zara.com'}) =>
    shoppingTestItem(
      id: 'item-$i',
      position: i,
      name: 'Article numéro $i',
      productUrl: 'https://$host/fr/p$i.html',
      imageUrl: null,
    );

/// Colis de la liste `GET /bids/me` : jamais d'adresse.
BidModel _bid(
  String id, {
  String status = 'ACCEPTED',
  List<ShoppingItem>? items,
  String merchantName = 'Zara',
  String? merchantCode = 'zara',
  String? travelerName = 'Moussa Koné',
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  bool ordered = false,
  double? senderTotal,
}) {
  final base = shoppingTestBid(
    id: id,
    status: status,
    travelerName: travelerName,
    paymentMethod: paymentMethod,
    shopping: shoppingTestView(
      receptionAddress: null,
      merchantName: merchantName,
      merchantCode: merchantCode,
      orders: ordered ? [shoppingTestOrder()] : const [],
      items: items ?? [_article(1)],
    ),
  );
  if (senderTotal == null) return base;
  return BidModel(
    id: base.id,
    announcementId: base.announcementId,
    senderId: base.senderId,
    travelerName: base.travelerName,
    status: base.status,
    paymentMethod: base.paymentMethod,
    departureDate: base.departureDate,
    currency: base.currency,
    parcelKind: base.parcelKind,
    shopping: base.shopping,
    totalSenderAmountEur: senderTotal,
    createdAt: base.createdAt,
    updatedAt: base.updatedAt,
  );
}

ShoppingSelectionItem _pick(
  String id, {
  String key = 'zara',
  String? code = 'zara',
  String shop = 'Zara',
  String name = 'Robe midi satinée',
  double? price = 39.95,
  int quantity = 1,
  String? options,
  String? url,
}) => ShoppingSelectionItem(
  localId: id,
  merchantKey: key,
  merchantCode: code,
  merchantName: shop,
  name: name,
  priceAmount: price,
  priceCurrency: price == null ? null : 'EUR',
  productUrl: Uri.parse(url ?? 'https://www.zara.com/fr/$id.html'),
  imageSourceUrl: null,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 15, 10),
  quantity: quantity,
  options: options,
);

Finder _key(String key) => find.byKey(Key(key));

/// Sans hauteur, la section compte comme hors de l'écran.
final _section = find.byType(ShoppingOngoingSection, skipOffstage: false);
final _title = _key('shopping-ongoing-title');

void main() {
  late _MockAnalytics analytics;
  late _MockBidRepository bids;
  late bool realSession;

  /// Écrans ouverts, dans l'ordre : adresse et `extra`.
  late List<(String, Object?)> opened;
  late List<Map<String, Object>> events;
  late GoRouter router;

  setUpAll(loadAppFonts);

  setUp(() async {
    ShoppingSelectionStore.clear();
    DonySnackbar.clearDedup();
    analytics = _MockAnalytics();
    bids = _MockBidRepository();
    realSession = true;
    opened = [];
    events = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((call) async {
      events.add({
        'event': call.positionalArguments.single as String,
        ...?call.namedArguments[#properties] as Map<String, Object>?,
      });
    });
    setShoppingConfig(const ShoppingConfig(enabled: true));
    // Compte dans la liste du drapeau PostHog `shopping-achat-en-ligne`.
    setShoppingAccountFlag(true);
    await getIt.reset();
    // Lu par la feuille « Ma sélection ».
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
    );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  Future<List<BidModel>> listCall() => bids.getMyBidsFiltered(
    statuses: any(named: 'statuses'),
    includeNegotiating: any(named: 'includeNegotiating'),
    maxPages: any(named: 'maxPages'),
  );

  void list(List<BidModel> parcels) =>
      when(listCall).thenAnswer((_) async => parcels);

  void detail(BidModel bid) =>
      when(() => bids.getBidById(bid.id)).thenAnswer((_) async => bid);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 2400),
    bool reduceMotion = false,
    bool settled = true,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    GoRoute screen(String path) => GoRoute(
      path: path,
      builder: (_, state) {
        // Un écran se reconstruit : une seule ligne par ouverture.
        final entry = (state.uri.path, state.extra);
        if (opened.isEmpty || opened.last != entry) opened.add(entry);
        return Scaffold(body: Text('écran $path'));
      },
    );
    router = GoRouter(
      initialLocation: kShoppingHomeRoute,
      routes: [
        GoRoute(
          path: kShoppingHomeRoute,
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<ShoppingOngoingCubit>(
                create: (_) {
                  final cubit = ShoppingOngoingCubit(
                    bids,
                    analytics,
                    hasRealSession: () => realSession,
                  );
                  unawaited(cubit.load());
                  return cubit;
                },
              ),
              BlocProvider<ShoppingSelectionCubit>(
                create: (_) => getIt<ShoppingSelectionCubit>(),
              ),
            ],
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(DonySpacing.base),
                children: [
                  ShoppingOngoingSection(
                    merchants: [...kEmbeddedShoppingMerchants, _served],
                  ),
                  const Text('suite de la vitrine'),
                ],
              ),
            ),
          ),
        ),
        screen(kShoppingSiteRoute),
        screen(kShoppingTripsRoute),
        screen('/bids/:bidId/negotiation'),
        screen('/bids/:bidId'),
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
      ),
    );
    if (settled) await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  List<Map<String, Object>> tapped() => [
    for (final e in events)
      if (e['event'] == AnalyticsEvents.shoppingOngoingTapped)
        {...e}..remove('event'),
  ];

  String plain(String s) => s.replaceAll(RegExp('[  ]'), ' ');

  bool hasText(WidgetTester tester, String expected) => tester
      .widgetList<Text>(find.byType(Text))
      .any((t) => t.data != null && plain(t.data!) == expected);

  group('rien à montrer', () {
    testWidgets('nothing to show: no title, no room taken', (tester) async {
      list([_bid('a', ordered: true)]);
      await pump(tester);

      expect(_title, findsNothing);
      expect(find.byType(DonyCard), findsNothing);
      expect(tester.getSize(_section).height, 0);
      expect(
        events.where((e) => e['event'] == AnalyticsEvents.shoppingOngoingShown),
        isEmpty,
      );
    });

    testWidgets('no section for a guest, selection included', (tester) async {
      realSession = false;
      ShoppingSelectionStore.add(_pick('z1'));
      list([_bid('a')]);
      await pump(tester);

      expect(_title, findsNothing);
      expect(find.text('Robe midi satinée'), findsNothing);
      expect(tester.getSize(_section).height, 0);
      verifyNever(listCall);
      expect(events, isEmpty);
    });

    testWidgets('flag off: hidden too, and back as soon as it is on', (
      tester,
    ) async {
      resetShoppingFlagForTest();
      setShoppingAccountFlag(true);
      ShoppingSelectionStore.add(_pick('z1'));
      list(const []);
      await pump(tester);
      expect(_title, findsNothing);

      setShoppingConfig(const ShoppingConfig(enabled: true));
      await settle(tester);
      expect(_title, findsOneWidget);
    });

    testWidgets('account not in the PostHog flag (back on): hidden, nothing '
        'read, and back as soon as the flag says yes', (tester) async {
      setShoppingAccountFlag(false);
      ShoppingSelectionStore.add(_pick('z1'));
      list(const []);
      await pump(tester);
      expect(_title, findsNothing);
      verifyNever(listCall);

      setShoppingAccountFlag(true);
      await settle(tester);
      expect(_title, findsOneWidget);

      // Retiré de la liste : la section se replie aussitôt.
      setShoppingAccountFlag(false);
      await settle(tester);
      expect(_title, findsNothing);
    });

    testWidgets('a failed read shows no message, the selection stays', (
      tester,
    ) async {
      ShoppingSelectionStore.add(_pick('z1'));
      when(listCall).thenThrow(Exception('hors ligne'));
      await pump(tester);

      expect(find.text('Robe midi satinée'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  testWidgets('blocks from the most urgent to the least', (tester) async {
    ShoppingSelectionStore.add(_pick('z1'));
    list([
      _bid('talk', status: 'NEGOTIATING', travelerName: 'Awa Diop'),
      _bid('pay', status: 'AWAITING_PAYMENT'),
      _bid('order'),
    ]);
    await pump(tester);

    final tops = [
      for (final finder in [
        _title,
        find.text('À commander chez Zara'),
        find.text('Transport à payer pour Zara'),
        find.text('Votre sélection chez Zara'),
        find.text('En discussion avec Awa'),
        find.text('suite de la vitrine'),
      ])
        tester.getTopLeft(finder).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(tops.toSet(), hasLength(tops.length));
    expect(
      events.where((e) => e['event'] == AnalyticsEvents.shoppingOngoingShown),
      [
        {
          'event': AnalyticsEvents.shoppingOngoingShown,
          'selection_items': 1,
          'to_order': 1,
          'to_pay': 1,
          'in_discussion': 1,
        },
      ],
    );
  });

  testWidgets('the title is a header', (tester) async {
    final semantics = tester.ensureSemantics();
    list([_bid('a')]);
    await pump(tester);

    expect(find.text('En cours'), findsOneWidget);
    expect(tester.getSemantics(_title), isSemantics(isHeader: true));
    semantics.dispose();
  });

  group('à commander', () {
    testWidgets('accepted parcel: items and order button open the site with '
        'the parcel', (tester) async {
      list([
        _bid('a', items: [_article(1), _article(2)]),
      ]);
      await pump(tester);

      expect(find.text('À commander chez Zara'), findsOneWidget);
      expect(
        find.text('Accepté par Moussa, départ le jeu. 10 janv.'),
        findsOneWidget,
      );
      expect(find.text('Article numéro 1'), findsOneWidget);
      expect(find.text('Article numéro 2'), findsOneWidget);
      expect(
        find.text(
          "Sur le site, l'adresse à copier s'affiche au-dessus du clavier",
        ),
        findsOneWidget,
      );
      expect(find.textContaining('en espèces'), findsNothing);

      await tap(tester, find.text('Commander chez Zara'));

      expect(opened, [
        (
          kShoppingSiteRoute,
          ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
            bidId: 'a',
          ),
        ),
      ]);
      expect(tapped(), [
        {'action': 'order', 'merchant': 'zara'},
      ]);
    });

    testWidgets('Voir mon colis opens its page', (tester) async {
      final parcel = _bid('a');
      list([parcel]);
      await pump(tester);

      await tap(tester, find.text('Voir mon colis'));

      expect(opened, [('/bids/a', parcel)]);
      expect(tapped(), [
        {'action': 'parcel', 'merchant': 'zara'},
      ]);
    });

    testWidgets("Voir l'article opens the item page in the web view, with the "
        'parcel', (tester) async {
      final platform = RecordingUrlLauncher();
      installUrlLauncher(platform, addTearDown);
      list([_bid('a')]);
      await pump(tester);

      await tap(tester, find.text("Voir l'article"));

      expect(opened, [
        (
          kShoppingSiteRoute,
          ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/p1.html'),
            bidId: 'a',
          ),
        ),
      ]);
      expect(platform.urls, isEmpty);
      expect(tapped(), [
        {'action': 'item', 'merchant': 'zara'},
      ]);
      // Le lien du navigateur, lui, n'est pas mesuré.
      expect(
        events.where(
          (e) => e['event'] == AnalyticsEvents.shoppingItemLinkOpened,
        ),
        isEmpty,
      );
    });

    testWidgets('a shop only the back knows keeps its code on an item page', (
      tester,
    ) async {
      list([
        _bid(
          'a',
          merchantName: 'Kiabi',
          merchantCode: 'kiabi',
          items: [_article(1, host: 'www.kiabi.com')],
        ),
      ]);
      await pump(tester);

      await tap(tester, find.text("Voir l'article"));

      expect((opened.single.$2! as ShoppingSiteArgs).merchantCode, 'kiabi');
    });

    testWidgets('sixth item is behind the more link; from the sheet, the '
        'item opens over the home and one screen only', (tester) async {
      list([
        _bid('a', items: [for (var i = 1; i <= 7; i++) _article(i)]),
      ]);
      detail(_bid('a'));
      await pump(tester);

      for (var i = 1; i <= 5; i++) {
        expect(find.text('Article numéro $i'), findsOneWidget);
      }
      expect(find.text('Article numéro 6'), findsNothing);

      await tap(tester, find.text('+ 2 autres articles'));
      expect(find.text('Articles demandés'), findsOneWidget);
      expect(find.text('Article numéro 7'), findsOneWidget);

      final link = find.descendant(
        of: find.byType(BottomSheet),
        matching: _key('shopping-items-open-item-7'),
      );
      await tester.ensureVisible(link);
      await tester.tap(link);
      // Second appui pendant la fermeture : rien de plus, la vitrine reste.
      await tester.tap(link, warnIfMissed: false);
      await settle(tester);

      expect(opened, hasLength(1));
      expect(
        (opened.single.$2! as ShoppingSiteArgs).startUrl,
        Uri.parse('https://www.zara.com/fr/p7.html'),
      );
      router.pop();
      await settle(tester);
      expect(find.text('Articles demandés'), findsNothing);
      expect(_title, findsOneWidget);
    });

    testWidgets('no safe address: the browser, a message if it fails, and '
        'the button works again', (tester) async {
      final platform = RecordingUrlLauncher(result: false);
      installUrlLauncher(platform, addTearDown);
      // Adresse IP : jamais dans la WebView.
      list([
        _bid(
          'a',
          merchantName: 'Boutique',
          merchantCode: null,
          items: [
            shoppingTestItem(
              productUrl: 'https://10.0.0.1/p/1',
              imageUrl: null,
            ),
          ],
        ),
      ]);
      await pump(tester);
      expect(find.textContaining('au-dessus du clavier'), findsNothing);

      await tap(tester, find.text('Commander chez Boutique'));

      expect(opened, isEmpty);
      expect(platform.urls, ['https://10.0.0.1/']);
      expect(
        find.text(
          "Impossible d'ouvrir la boutique. Ouvrez-la depuis votre "
          'navigateur.',
        ),
        findsOneWidget,
      );
      platform.result = true;
      await tap(tester, find.text('Commander chez Boutique'));
      expect(platform.urls, hasLength(2));
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('no site at all: only the parcel button', (tester) async {
      list([_bid('a', merchantName: '', merchantCode: null, items: const [])]);
      await pump(tester);

      expect(find.text('À commander chez le marchand'), findsOneWidget);
      expect(_key('shopping-ongoing-shop-a'), findsNothing);
      expect(
        tester.widget<DonyButton>(_key('shopping-ongoing-parcel-a')).variant,
        DonyButtonVariant.primary,
      );
    });

    testWidgets('cash on delivery: the amount to prepare', (tester) async {
      list([_bid('a', paymentMethod: BidPaymentMethod.cash, senderTotal: 45)]);
      await pump(tester);

      expect(
        hasText(tester, 'Transport : 45 € en espèces à la livraison'),
        isTrue,
        reason: [
          for (final t in tester.widgetList<Text>(find.byType(Text))) t.data,
        ].join('\n'),
      );
    });
  });

  testWidgets('transport to pay opens the thread', (tester) async {
    list([_bid('a', status: 'AWAITING_PAYMENT')]);
    await pump(tester);

    await tap(tester, find.text('Payer le transport'));

    expect(opened.single.$1, '/bids/a/negotiation');
    expect(tapped(), [
      {'action': 'pay', 'merchant': 'zara'},
    ]);
  });

  group('en discussion', () {
    testWidgets('a proposal opens its thread', (tester) async {
      list([_bid('a', status: 'NEGOTIATING')]);
      await pump(tester);

      expect(find.text('Zara, départ le jeu. 10 janv.'), findsOneWidget);
      await tap(tester, find.text('En discussion avec Moussa'));

      expect(opened.single.$1, '/bids/a/negotiation');
      expect(tapped(), [
        {'action': 'thread', 'merchant': 'zara'},
      ]);
    });

    testWidgets('an agreed cash parcel waits for the traveler, never to '
        'order', (tester) async {
      list([
        _bid('a', status: 'PENDING', paymentMethod: BidPaymentMethod.cash),
      ]);
      await pump(tester);

      expect(find.text('Prix accepté, Moussa doit confirmer'), findsOneWidget);
      expect(find.textContaining('Commander chez'), findsNothing);
    });
  });

  group('sélection', () {
    setUp(() {
      list(const []);
      ActiveRates.setServerRates({'XOF': 655.957});
      debugShoppingReaderCurrency = () => SupportedCurrency.xof;
    });

    tearDown(() {
      ActiveRates.resetForTest();
      debugShoppingReaderCurrency = null;
    });

    testWidgets('selection card per shop with picture, quantity, options and '
        "price in the reader's currency", (tester) async {
      ShoppingSelectionStore.add(_pick('z1', quantity: 2, options: 'M, bleu'));
      ShoppingSelectionStore.add(
        _pick(
          'a1',
          key: 'amazon',
          code: 'amazon',
          shop: 'Amazon',
          name: 'Bouilloire',
          url: 'https://www.amazon.fr/dp/B0',
        ),
      );
      ShoppingSelectionStore.add(_pick('z2', name: 'Jupe', price: null));
      await pump(tester);

      final zara = _key('shopping-ongoing-selection-zara');
      final amazon = _key('shopping-ongoing-selection-amazon');
      Finder inCard(Finder card, Finder what) =>
          find.descendant(of: card, matching: what);
      expect(inCard(zara, find.text('Robe midi satinée')), findsOneWidget);
      expect(inCard(zara, find.text('Jupe')), findsOneWidget);
      expect(inCard(zara, find.text('Quantité 2 · M, bleu')), findsOneWidget);
      expect(inCard(zara, find.text('Prix non lu')), findsOneWidget);
      expect(inCard(amazon, find.text('Bouilloire')), findsOneWidget);
      expect(inCard(amazon, find.text('Jupe')), findsNothing);
      expect(hasText(tester, '≈ 26 205 F CFA (39,95 €)'), isTrue);
      expect(
        find.text("Ne payez rien chez Zara avant l'accord d'un voyageur"),
        findsOneWidget,
      );
      // Rien ne pousse à payer, rien ne se retire d'ici.
      expect(find.textContaining('Commander chez'), findsNothing);
      expect(find.text('Retirer'), findsNothing);
    });

    testWidgets('the selection is shown before the parcels are read', (
      tester,
    ) async {
      final answer = Completer<List<BidModel>>();
      when(listCall).thenAnswer((_) => answer.future);
      ShoppingSelectionStore.add(_pick('z1'));
      await pump(tester, settled: false);
      await tester.pump();

      expect(find.text('Robe midi satinée'), findsOneWidget);
      answer.complete([_bid('a')]);
      await settle(tester);
      expect(find.text('À commander chez Zara'), findsOneWidget);
    });

    testWidgets('an item removed elsewhere leaves the card, then the card '
        'leaves', (tester) async {
      ShoppingSelectionStore.add(_pick('z1'));
      ShoppingSelectionStore.add(_pick('z2', name: 'Jupe'));
      await pump(tester);

      ShoppingSelectionStore.remove('z1');
      await settle(tester);
      expect(find.text('Robe midi satinée'), findsNothing);
      expect(find.text('Jupe'), findsOneWidget);

      ShoppingSelectionStore.remove('z2');
      await settle(tester);
      expect(_title, findsNothing);
      expect(tester.getSize(_section).height, 0);
    });

    testWidgets('find a traveler from home passes the draft and surface '
        'home', (tester) async {
      ShoppingSelectionStore.add(_pick('z1'));
      ShoppingSelectionStore.add(
        _pick('a1', key: 'amazon', code: 'amazon', shop: 'Amazon'),
      );
      await pump(tester);

      await tap(tester, _key('shopping-ongoing-find-zara'));

      expect(opened.single.$1, kShoppingTripsRoute);
      final draft = (opened.single.$2! as ShoppingTripsArgs).draft;
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.items.map((i) => i.localId), ['z1']);
      expect(
        events.where(
          (e) => e['event'] == AnalyticsEvents.shoppingFindTravelerTapped,
        ),
        [
          {
            'event': AnalyticsEvents.shoppingFindTravelerTapped,
            'merchant': 'zara',
            'items': 1,
            'surface': 'home',
          },
        ],
      );
      // Mesuré une seule fois : pas de geste « En cours » en plus.
      expect(tapped(), isEmpty);
    });

    testWidgets('Reprendre chez opens the shop again, without a parcel', (
      tester,
    ) async {
      ShoppingSelectionStore.add(_pick('z1'));
      await pump(tester);

      await tap(tester, find.text('Reprendre chez Zara'));

      expect(opened, [
        (
          kShoppingSiteRoute,
          ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
          ),
        ),
      ]);
      expect(tapped(), [
        {'action': 'resume', 'merchant': 'zara'},
      ]);
    });

    testWidgets("Voir l'article of the selection: the item page, another "
        'site under its own host', (tester) async {
      ShoppingSelectionStore.add(
        _pick(
          's1',
          key: 'shop.example.com',
          code: null,
          shop: 'shop.example.com',
          url: 'https://shop.example.com/p/1',
        ),
      );
      await pump(tester);

      await tap(tester, find.text("Voir l'article"));

      expect(opened, [
        (
          kShoppingSiteRoute,
          ShoppingSiteArgs(startUrl: Uri.parse('https://shop.example.com/p/1')),
        ),
      ]);
      // L'hôte n'est jamais mesuré.
      expect(tapped(), [
        {'action': 'item'},
      ]);
    });

    testWidgets('Modifier and the more link open Ma sélection on that shop', (
      tester,
    ) async {
      for (var i = 1; i <= 6; i++) {
        ShoppingSelectionStore.add(_pick('z$i', name: 'Pièce $i'));
      }
      ShoppingSelectionStore.add(
        _pick(
          'a1',
          key: 'amazon',
          code: 'amazon',
          shop: 'Amazon',
          name: 'Bouilloire',
        ),
      );
      await pump(tester);
      expect(find.text('Pièce 5'), findsOneWidget);
      expect(find.text('Pièce 6'), findsNothing);

      await tap(tester, find.text('+ 1 autre article'));
      expect(find.text('Ma sélection'), findsOneWidget);
      expect(find.text('Pièce 6'), findsOneWidget);
      expect(tapped(), isEmpty);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);

      await tap(tester, _key('shopping-ongoing-edit-amazon'));
      expect(_key('shopping-selection-item-a1'), findsOneWidget);
      expect(tapped(), [
        {'action': 'edit', 'merchant': 'amazon'},
      ]);
    });
  });

  group('retour et double appui', () {
    testWidgets('a double tap opens the site once', (tester) async {
      list([_bid('a')]);
      await pump(tester);

      final button = _key('shopping-ongoing-shop-a');
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.tap(_key('shopping-ongoing-parcel-a'), warnIfMissed: false);
      await settle(tester);

      expect(opened, hasLength(1));
      expect(tapped(), hasLength(1));
      router.pop();
      await settle(tester);
      expect(_title, findsOneWidget);
    });

    testWidgets('coming back from the site refreshes the parcel: ordered, it '
        'leaves even if the list is stale', (tester) async {
      list([_bid('a')]);
      detail(_bid('a', ordered: true));
      await pump(tester);

      await tap(tester, _key('shopping-ongoing-shop-a'));
      verifyNever(() => bids.getBidById(any()));
      router.pop();
      await settle(tester);

      verify(() => bids.getBidById('a')).called(1);
      expect(find.text('À commander chez Zara'), findsNothing);
      expect(_title, findsNothing);
    });

    testWidgets('coming back from the parcel page refreshes it too, and the '
        'buttons work again', (tester) async {
      list([_bid('a')]);
      detail(_bid('a'));
      await pump(tester);

      await tap(tester, _key('shopping-ongoing-parcel-a'));
      router.pop();
      await settle(tester);

      verify(() => bids.getBidById('a')).called(1);
      await tap(tester, _key('shopping-ongoing-shop-a'));
      expect(opened.last.$1, kShoppingSiteRoute);
    });

    // « Ma sélection » du site remplace l'écran du site par celui d'une autre
    // boutique : l'ouverture d'origine ne se termine alors jamais.
    testWidgets('the shop was switched on the way: back home, the parcel is '
        'read and the buttons still work', (tester) async {
      list([_bid('a')]);
      detail(_bid('a'));
      await pump(tester);

      await tap(tester, _key('shopping-ongoing-shop-a'));
      unawaited(
        router.pushReplacement<void>(
          kShoppingSiteRoute,
          extra: ShoppingSiteArgs(
            merchantCode: 'shein',
            startUrl: Uri.parse('https://fr.shein.com/'),
          ),
        ),
      );
      await settle(tester);
      router.pop();
      await settle(tester);

      verify(() => bids.getBidById('a')).called(1);
      await tap(tester, _key('shopping-ongoing-parcel-a'));
      expect(opened.last.$1, '/bids/a');
    });

    // Une boutique ouverte par sa tuile propose aussi « J'ai passé commande »
    // pour le colis : au retour, il ne doit plus être « À commander ».
    testWidgets('a site opened from elsewhere on the home refreshes the '
        'parcels to order too', (tester) async {
      list([_bid('a')]);
      detail(_bid('a', ordered: true));
      await pump(tester);

      unawaited(
        router.push<void>(
          kShoppingSiteRoute,
          extra: ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
          ),
        ),
      );
      await settle(tester);
      router.pop();
      await settle(tester);

      expect(_title, findsNothing);
    });

    testWidgets('closing Ma sélection leaves the section usable', (
      tester,
    ) async {
      list(const []);
      ShoppingSelectionStore.add(_pick('z1'));
      await pump(tester);

      await tap(tester, _key('shopping-ongoing-edit-zara'));
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
      await tap(tester, _key('shopping-ongoing-resume-zara'));

      expect(opened.single.$1, kShoppingSiteRoute);
    });
  });

  group('retour au premier plan', () {
    /// L'app passe en arrière-plan puis revient.
    Future<void> leaveAndComeBack(WidgetTester tester) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
    }

    testWidgets('a parcel cancelled meanwhile is no longer to order, even if '
        'the list is stale', (tester) async {
      list([_bid('a')]);
      await pump(tester);
      expect(find.text('À commander chez Zara'), findsOneWidget);

      detail(_bid('a', status: 'CANCELLED'));
      await leaveAndComeBack(tester);

      expect(_title, findsNothing);
    });

    testWidgets('an agreement received meanwhile asks for the transport', (
      tester,
    ) async {
      list([_bid('a', status: 'NEGOTIATING')]);
      await pump(tester);
      expect(find.text('En discussion avec Moussa'), findsOneWidget);

      list([_bid('a', status: 'AWAITING_PAYMENT')]);
      await leaveAndComeBack(tester);

      expect(find.text('En discussion avec Moussa'), findsNothing);
      expect(find.text('Payer le transport'), findsOneWidget);
    });

    // Centre de contrôle, Face ID : l'app n'a pas quitté l'écran.
    testWidgets('a simple glance away reads nothing', (tester) async {
      list([_bid('a')]);
      await pump(tester);
      clearInteractions(bids);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);

      verifyNever(listCall);
    });

    testWidgets('under another screen: nothing read before the way back', (
      tester,
    ) async {
      list([_bid('a')]);
      detail(_bid('a'));
      await pump(tester);
      await tap(tester, _key('shopping-ongoing-shop-a'));
      clearInteractions(bids);

      await leaveAndComeBack(tester);
      verifyNever(listCall);

      router.pop();
      await settle(tester);
      verify(() => bids.getBidById('a')).called(1);
      // La garde tient : un seul site ouvert à la fois, et il se rouvre.
      await tap(tester, _key('shopping-ongoing-shop-a'));
      expect(opened.last.$1, kShoppingSiteRoute);
    });

    testWidgets('home gone: deaf to the app coming back', (tester) async {
      list([_bid('a')]);
      await pump(tester);
      await tester.pumpWidget(const SizedBox());
      clearInteractions(bids);
      await leaveAndComeBack(tester);
      verifyNever(listCall);
    });
  });

  testWidgets('section is masked from the replay', (tester) async {
    ShoppingSelectionStore.add(_pick('z1'));
    list([_bid('a'), _bid('b', status: 'NEGOTIATING')]);
    await pump(tester);

    for (final finder in [
      _title,
      find.text('Article numéro 1'),
      find.text('Robe midi satinée'),
      find.text('Accepté par Moussa, départ le jeu. 10 janv.'),
      find.text('En discussion avec Moussa'),
    ]) {
      expect(
        find.ancestor(of: finder, matching: find.byType(DonyReplayMask)),
        findsWidgets,
        reason: '$finder',
      );
    }
  });

  testWidgets('measures carry codes and counts only', (tester) async {
    ShoppingSelectionStore.add(_pick('z1'));
    list([_bid('a')]);
    detail(_bid('a'));
    await pump(tester);
    for (final key in ['shop-a', 'parcel-a', 'find-zara', 'resume-zara']) {
      await tap(tester, _key('shopping-ongoing-$key'));
      router.pop();
      await settle(tester);
    }

    expect(events, isNotEmpty);
    for (final event in events) {
      for (final leak in ['Moussa', 'Article', 'Robe', '.com', '://', 'bid']) {
        expect('$event', isNot(contains(leak)));
      }
    }
  });

  group('apparition', () {
    testWidgets('220 ms, then in place', (tester) async {
      final answer = Completer<List<BidModel>>();
      when(listCall).thenAnswer((_) => answer.future);
      await pump(tester);
      expect(tester.getSize(_section).height, 0);

      answer.complete([_bid('a')]);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final during = tester.getSize(_section).height;
      await tester.pump(const Duration(milliseconds: 220));
      final after = tester.getSize(_section).height;
      expect(during, greaterThan(0));
      expect(after, greaterThan(during));
      await settle(tester);
      expect(tester.getSize(_section).height, after);
    });

    testWidgets('reduced motion: at once', (tester) async {
      final answer = Completer<List<BidModel>>();
      when(listCall).thenAnswer((_) => answer.future);
      await pump(tester, reduceMotion: true);

      answer.complete([_bid('a')]);
      await tester.pump();
      await tester.pump();
      final first = tester.getSize(_section).height;
      await settle(tester);
      expect(first, greaterThan(0));
      expect(tester.getSize(_section).height, first);
    });
  });

  group('labels fit on one line at 360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode}, long shop name included', (
        tester,
      ) async {
        for (var i = 1; i <= 6; i++) {
          ShoppingSelectionStore.add(
            _pick(
              's$i',
              key: 'longue',
              code: null,
              shop: _longShop,
              name:
                  'Robe midi satinée à fines bretelles, coupe ajustée et '
                  'longueur mi-mollet $i',
              price: 99999.99,
              quantity: 99,
              options: 'Taille XXL, coloris vert sauge, manches longues',
            ),
          );
        }
        list([
          _bid(
            'a',
            merchantName: _longShop,
            travelerName: 'Abdoulaye-Mohamed Koné',
            paymentMethod: BidPaymentMethod.cash,
            senderTotal: 1234.5,
          ),
          _bid('b', status: 'AWAITING_PAYMENT', merchantName: _longShop),
          _bid('c', status: 'NEGOTIATING', merchantName: _longShop),
          _bid('d', status: 'PENDING', paymentMethod: BidPaymentMethod.cash),
        ]);
        await pump(tester, locale: locale, size: const Size(360, 3600));

        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, _section);
        // Liens texte : entiers, sur une ligne, cible d'au moins 44 dp.
        for (final button
            in find
                .descendant(of: _section, matching: find.byType(TextButton))
                .evaluate()) {
          final finder = find.byWidget(button.widget);
          final text = find.descendant(
            of: finder,
            matching: find.byType(RichText),
          );
          for (final element in text.evaluate()) {
            final paragraph = element.renderObject! as RenderParagraph;
            expect(
              paragraph.getMaxIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(paragraph.size.width + 0.5),
              reason: paragraph.text.toPlainText(),
            );
          }
          expect(
            tester.getSize(finder).height,
            greaterThanOrEqualTo(kDonyMinTapTarget),
          );
        }
      });
    }
  });
}
