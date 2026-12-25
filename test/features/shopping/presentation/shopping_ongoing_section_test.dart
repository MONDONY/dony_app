// Section « En cours » de la vitrine Shopping : colis à commander, transport
// à payer, sélection par boutique, propositions en discussion. Chaque geste
// ouvre un seul écran, et le retour relit ce qui est en cours.
import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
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
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_ongoing_section.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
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

/// La date ne se coupe pas en fin de ligne.
const _leaves = 'Moussa part le jeu.\u00A010\u00A0janv.';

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
    // Lu par la feuille « Ma liste ».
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
    double textScale = 1,
    bool dark = false,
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
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(textScale),
          ),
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

      expect(find.text('Votre liste chez Zara'), findsOneWidget);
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
        find.text('Votre liste chez Zara'),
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

  testWidgets('one line per purchase, one button at most each', (tester) async {
    ShoppingSelectionStore.add(_pick('z1'));
    ShoppingSelectionStore.add(_pick('z2', name: 'Jupe'));
    list([
      _bid('order', items: [for (var i = 1; i <= 7; i++) _article(i)]),
      _bid('pay', status: 'AWAITING_PAYMENT'),
      _bid('talk', status: 'NEGOTIATING'),
    ]);
    await pump(tester);

    Finder buttonsOf(String row) =>
        find.descendant(of: _key(row), matching: find.byType(DonyButton));
    expect(buttonsOf('shopping-ongoing-order-order'), findsOneWidget);
    expect(buttonsOf('shopping-ongoing-pay-pay'), findsOneWidget);
    expect(buttonsOf('shopping-ongoing-selection-zara'), findsOneWidget);
    expect(buttonsOf('shopping-ongoing-talk-talk'), findsNothing);
    expect(find.byType(DonyCard), findsNWidgets(4));
    // Les articles sont dans le colis et dans « Ma liste ».
    expect(find.textContaining('Article numéro'), findsNothing);
    expect(find.text('Robe midi satinée'), findsNothing);
    expect(find.byType(TextButton), findsNothing);
  });

  group('à commander', () {
    testWidgets('accepted parcel: « Commander » opens the site with the '
        'parcel', (tester) async {
      list([
        _bid('a', items: [_article(1), _article(2)]),
      ]);
      await pump(tester);

      expect(find.text('À commander chez Zara'), findsOneWidget);
      expect(find.text(_leaves), findsOneWidget);
      expect(find.textContaining('en espèces'), findsNothing);

      await tap(tester, find.text('Commander'));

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

    testWidgets('the line opens the parcel', (tester) async {
      final parcel = _bid('a');
      list([parcel]);
      await pump(tester);

      await tap(tester, find.text('À commander chez Zara'));

      expect(opened, [('/bids/a', parcel)]);
      expect(tapped(), [
        {'action': 'parcel', 'merchant': 'zara'},
      ]);
    });

    testWidgets('without a date or a name: who accepted', (tester) async {
      final base = _bid('a', travelerName: null);
      list([
        BidModel(
          id: base.id,
          announcementId: base.announcementId,
          senderId: base.senderId,
          status: base.status,
          parcelKind: base.parcelKind,
          shopping: base.shopping,
          createdAt: base.createdAt,
          updatedAt: base.updatedAt,
        ),
      ]);
      await pump(tester);
      expect(find.text('Accepté par le voyageur'), findsOneWidget);
    });

    testWidgets('a shop only the back knows: its site, from the first item', (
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

      await tap(tester, find.text('Commander'));

      expect(opened, [
        (
          kShoppingSiteRoute,
          ShoppingSiteArgs(
            startUrl: Uri.parse('https://www.kiabi.com/'),
            bidId: 'a',
          ),
        ),
      ]);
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

      await tap(tester, find.text('Commander'));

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
      await tap(tester, find.text('Commander'));
      expect(platform.urls, hasLength(2));
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('no site at all: no button, the line still opens the parcel', (
      tester,
    ) async {
      list([_bid('a', merchantName: '', merchantCode: null, items: const [])]);
      await pump(tester);

      expect(find.byType(DonyButton), findsNothing);
      await tap(tester, find.text('À commander chez le marchand'));
      expect(opened.single.$1, '/bids/a');
    });

    testWidgets('cash on delivery: the amount is in the parcel, not here', (
      tester,
    ) async {
      list([_bid('a', paymentMethod: BidPaymentMethod.cash, senderTotal: 45)]);
      await pump(tester);

      expect(find.text('À commander chez Zara'), findsOneWidget);
      expect(find.textContaining('45'), findsNothing);
    });
  });

  group('transport à payer', () {
    for (final (what, finder, action) in [
      ('« Payer »', find.text('Payer'), 'pay'),
      ('the line', find.text('Transport à payer pour Zara'), 'thread'),
    ]) {
      testWidgets('$what opens the request', (tester) async {
        list([_bid('a', status: 'AWAITING_PAYMENT')]);
        await pump(tester);
        expect(find.text('Accepté par Moussa'), findsOneWidget);

        await tap(tester, finder);

        expect(opened.single.$1, '/bids/a/negotiation');
        expect(tapped(), [
          {'action': action, 'merchant': 'zara'},
        ]);
      });
    }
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
      expect(find.text('Commander'), findsNothing);
    });
  });

  group('sélection', () {
    setUp(() => list(const []));

    testWidgets('one line per shop with its number of items', (tester) async {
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
      Finder inRow(Finder row, String text) =>
          find.descendant(of: row, matching: find.text(text));
      expect(inRow(zara, 'Votre liste chez Zara'), findsOneWidget);
      expect(inRow(zara, '2 articles'), findsOneWidget);
      expect(inRow(zara, 'Réserver'), findsOneWidget);
      expect(inRow(amazon, 'Votre liste chez Amazon'), findsOneWidget);
      expect(inRow(amazon, '1 article'), findsOneWidget);
      // Rien ne pousse à payer.
      expect(find.text('Commander'), findsNothing);
      expect(find.text('Payer'), findsNothing);
    });

    testWidgets('the selection is shown before the parcels are read', (
      tester,
    ) async {
      final answer = Completer<List<BidModel>>();
      when(listCall).thenAnswer((_) => answer.future);
      ShoppingSelectionStore.add(_pick('z1'));
      await pump(tester, settled: false);
      await tester.pump();

      expect(find.text('Votre liste chez Zara'), findsOneWidget);
      answer.complete([_bid('a')]);
      await settle(tester);
      expect(find.text('À commander chez Zara'), findsOneWidget);
    });

    testWidgets('an item removed elsewhere leaves the count, then the line '
        'leaves', (tester) async {
      ShoppingSelectionStore.add(_pick('z1'));
      ShoppingSelectionStore.add(_pick('z2', name: 'Jupe'));
      await pump(tester);
      expect(find.text('2 articles'), findsOneWidget);

      ShoppingSelectionStore.remove('z1');
      await settle(tester);
      expect(find.text('1 article'), findsOneWidget);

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

    testWidgets('the line opens Ma liste on that shop', (tester) async {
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

      await tap(tester, find.text('Votre liste chez Zara'));
      expect(find.text('Ma liste'), findsOneWidget);
      expect(find.text('Pièce 6'), findsOneWidget);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);

      await tap(tester, find.text('Votre liste chez Amazon'));
      expect(_key('shopping-selection-item-a1'), findsOneWidget);
      expect(tapped(), [
        {'action': 'edit', 'merchant': 'zara'},
        {'action': 'edit', 'merchant': 'amazon'},
      ]);
    });

    testWidgets('from Ma liste, « Reprendre chez » opens the shop again, '
        'without a parcel, over the home', (tester) async {
      ShoppingSelectionStore.add(_pick('z1'));
      await pump(tester);

      await tap(tester, find.text('Votre liste chez Zara'));
      await tap(tester, find.text('Reprendre chez Zara'));

      expect(find.text('Ma liste'), findsNothing);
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
        {'action': 'edit', 'merchant': 'zara'},
        {'action': 'resume', 'merchant': 'zara'},
      ]);
      router.pop();
      await settle(tester);
      expect(_title, findsOneWidget);
    });

    testWidgets('a shop outside the list is reopened too, its host never '
        'measured', (tester) async {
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

      await tap(tester, find.text('Votre liste chez shop.example.com'));
      await tap(tester, _key('shopping-selection-resume'));

      expect(opened, [
        (
          kShoppingSiteRoute,
          ShoppingSiteArgs(startUrl: Uri.parse('https://shop.example.com/')),
        ),
      ]);
      expect(tapped(), [
        {'action': 'edit'},
        {'action': 'resume'},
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
      await tester.tap(find.text('À commander chez Zara'), warnIfMissed: false);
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

      await tap(tester, find.text('À commander chez Zara'));
      router.pop();
      await settle(tester);

      verify(() => bids.getBidById('a')).called(1);
      await tap(tester, _key('shopping-ongoing-shop-a'));
      expect(opened.last.$1, kShoppingSiteRoute);
    });

    // « Ma liste » du site remplace l'écran du site par celui d'une autre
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
      await tap(tester, find.text('À commander chez Zara'));
      expect(opened.last.$1, '/bids/a');
    });

    // Une boutique ouverte par sa tuile propose aussi « C'est commandé »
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

    testWidgets('closing Ma liste leaves the section usable', (tester) async {
      list(const []);
      ShoppingSelectionStore.add(_pick('z1'));
      await pump(tester);

      await tap(tester, find.text('Votre liste chez Zara'));
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
      await tap(tester, _key('shopping-ongoing-find-zara'));

      expect(opened.single.$1, kShoppingTripsRoute);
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
      expect(find.text('Payer'), findsOneWidget);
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
      find.text('Votre liste chez Zara'),
      find.text(_leaves),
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
    for (final target in [
      _key('shopping-ongoing-shop-a'),
      find.text('À commander chez Zara'),
      _key('shopping-ongoing-find-zara'),
    ]) {
      await tap(tester, target);
      router.pop();
      await settle(tester);
    }
    await tap(tester, find.text('Votre liste chez Zara'));
    await tap(tester, _key('shopping-selection-resume'));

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

  testWidgets('a screen reader hears the line, then its button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    list([_bid('a')]);
    await pump(tester);

    expect(
      tester.getSemantics(find.text('À commander chez Zara')),
      isSemantics(label: 'À commander chez Zara\n$_leaves', hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Commander')),
      isSemantics(label: 'Commander', hasTapAction: true),
    );
    semantics.dispose();
  });

  group('360 dp: nothing cut, buttons on one line', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final scale in [1.0, 1.5]) {
        testWidgets('${locale.languageCode}, × $scale', (tester) async {
          ShoppingSelectionStore.add(
            _pick(
              's1',
              key: 'aliexpress',
              code: 'aliexpress',
              shop: 'AliExpress',
            ),
          );
          list([
            _bid(
              'a',
              merchantName: 'AliExpress',
              travelerName: 'Abdoulaye-Mohamed Koné',
            ),
            _bid('b', status: 'AWAITING_PAYMENT', merchantName: 'AliExpress'),
            _bid('c', status: 'NEGOTIATING', merchantName: 'AliExpress'),
            _bid('d', status: 'PENDING', paymentMethod: BidPaymentMethod.cash),
          ]);
          await pump(
            tester,
            locale: locale,
            size: const Size(360, 2400),
            textScale: scale,
            dark: true,
          );

          expect(tester.takeException(), isNull);
          expectDonyButtonLabelsFit(tester, _section);
          for (final paragraph in renderedParagraphs(tester, _section)) {
            final text = paragraph.text.toPlainText();
            expect(paragraph.didExceedMaxLines, isFalse, reason: text);
            // Aucun mot coupé en deux.
            expect(
              paragraph.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(paragraph.size.width + 0.5),
              reason: text,
            );
          }
          for (final button in find.byType(DonyButton).evaluate()) {
            expect(
              button.size!.height,
              greaterThanOrEqualTo(kDonyMinTapTarget),
            );
          }
        });
      }

      testWidgets(
        '${locale.languageCode}, a very long shop name: no overflow',
        (tester) async {
          ShoppingSelectionStore.add(
            _pick('s1', key: 'longue', code: null, shop: _longShop),
          );
          list([
            _bid('a', merchantName: _longShop),
            _bid('b', status: 'AWAITING_PAYMENT', merchantName: _longShop),
            _bid('c', status: 'NEGOTIATING', merchantName: _longShop),
          ]);
          await pump(tester, locale: locale, size: const Size(360, 2400));
          expect(tester.takeException(), isNull);
          expectDonyButtonLabelsFit(tester, _section);
        },
      );
    }
  });
}
