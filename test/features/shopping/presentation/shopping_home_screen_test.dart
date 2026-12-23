import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_home_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_home_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_ongoing_section.dart';
import 'package:dony/features/shopping/presentation/shopping_other_site_field.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_departures_test_helpers.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRepository extends Mock implements IShoppingMerchantsRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

class _MockShopping extends Mock implements ShoppingRepository {}

ShoppingMerchant _m(
  String code,
  String name,
  int order, {
  List<String> categories = const ['fashion'],
  int? deliveryDays,
  String? url,
}) => ShoppingMerchant(
  code: code,
  name: name,
  startUrl: Uri.parse(url ?? 'https://www.$code.fr/'),
  categories: categories,
  deliveryDays: deliveryDays,
  order: order,
);

final _merchants = [
  _m('shein', 'Shein', 1, url: 'https://fr.shein.com/'),
  _m('zara', 'Zara', 2, deliveryDays: 5, url: 'https://www.zara.com/fr/'),
  _m(
    'amazon',
    'Amazon',
    3,
    categories: const ['fashion', 'electronics', 'home'],
    deliveryDays: 1,
    url: 'https://www.amazon.fr/',
  ),
  _m('zalando', 'Zalando', 4),
];

final _search = find.descendant(
  of: find.byKey(const Key('shopping-home-search')),
  matching: find.byType(EditableText),
);
final _otherSite = find.byKey(const Key('shopping-other-site'));
final _openLink = find.byKey(const Key('shopping-open-link'));
final _linkError = find.byKey(const Key('shopping-link-error'));
final _linkPending = find.byKey(const Key('shopping-link-pending'));
final _sheetField = find.descendant(
  of: find.byKey(const Key('shopping-other-site-field')),
  matching: find.byType(EditableText),
);
final _sheetOpen = find.byKey(const Key('shopping-other-site-open'));

Finder _merchant(String code) => find.byKey(Key('shopping-merchant-$code'));

/// Messages de refus affichés, par raison (français).
const _messages = {
  'notHttps':
      "Yadony n'ouvre que les sites sécurisés. Collez une adresse qui "
      'commence par https://',
  'tooLong': 'Ce lien est trop long. Collez un lien plus court.',
  'hasCredentials':
      'Ce lien contient un identifiant avant le signe @. Collez '
      "l'adresse du site sans cette partie.",
  'hasFragment':
      'Retirez ce qui suit le signe # à la fin du lien, puis réessayez.',
  'hasSpaces':
      "Ce lien contient des espaces. Collez seulement l'adresse du site, "
      'sans autre texte.',
  'notWebsite':
      'Ce lien ne ressemble pas à un site web sécurisé. Vérifiez '
      "l'adresse, par exemple www.zara.com/fr.",
};

void main() {
  late _MockAnalytics analytics;
  late _MockRepository repository;
  late _MockBidRepository bids;

  /// Session d'un vrai compte (faux : visiteur).
  late bool realSession;

  /// Colis servis par `GET /bids/me`.
  late List<BidModel> parcels;
  late List<Object?> opened;

  setUpAll(loadAppFonts);

  setUp(() async {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    repository = _MockRepository();
    when(repository.merchants).thenAnswer((_) async => _merchants);
    bids = _MockBidRepository();
    realSession = true;
    parcels = [];
    when(
      () => bids.getMyBidsFiltered(
        statuses: any(named: 'statuses'),
        includeNegotiating: any(named: 'includeNegotiating'),
        maxPages: any(named: 'maxPages'),
      ),
    ).thenAnswer((_) async => parcels);
    opened = [];
    ShoppingSelectionStore.clear();
    _SeededMerchantsCubit.loads = 0;
    await getIt.reset();
    getIt
      ..registerFactory<ShoppingOngoingCubit>(
        () => ShoppingOngoingCubit(
          bids,
          analytics,
          hasRealSession: () => realSession,
        ),
      )
      ..registerFactory<ShoppingSelectionCubit>(
        () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
      )
      ..registerFactory<ShoppingMerchantsCubit>(
        () => _SeededMerchantsCubit(repository, _merchants),
      )
      ..registerFactory<ShoppingHomeCubit>(() => ShoppingHomeCubit(analytics))
      // Back sans les prochains départs : la vitrine d'avant, sans message.
      ..registerFactory<ShoppingDeparturesCubit>(
        () => SeededDeparturesCubit(_MockShopping(), analytics),
      );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 1400),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: kShoppingHomeRoute,
      routes: [
        GoRoute(
          path: kShoppingHomeRoute,
          builder: (_, _) => const ShoppingHomeScreen(),
        ),
        GoRoute(
          path: kShoppingSiteRoute,
          builder: (_, state) {
            opened.add(state.extra);
            return const Scaffold(body: Text('site'));
          },
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await settle(tester);
  }

  List<Map<String, Object>?> logged(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.cast<Map<String, Object>?>();

  /// Aucune mesure ne porte d'URL ni d'hôte.
  void expectNoUrlInEvents() {
    final captured = verify(
      () => analytics.logEvent(
        captureAny(),
        properties: captureAny(named: 'properties'),
      ),
    ).captured;
    for (final value in captured) {
      final text = '$value';
      expect(text, isNot(contains('://')), reason: text);
      expect(text, isNot(contains('.com')), reason: text);
      expect(text, isNot(contains('.fr')), reason: text);
    }
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(_search, text);
    await settle(tester);
  }

  /// Frappe caractère par caractère (un changement par caractère), à
  /// l'opposé d'un collage.
  Future<void> typeSlowly(WidgetTester tester, String text) async {
    for (var i = 1; i <= text.length; i++) {
      await tester.enterText(_search, text.substring(0, i));
      await tester.pump();
    }
    await settle(tester);
  }

  group('contenu', () {
    testWidgets('étape en cours : Choisir', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      expect(find.bySemanticsLabel('Étape 1 sur 3 : Choisir'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('titre, trois étapes, champ et boutiques du cubit', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Shopping'), findsOneWidget);
      expect(find.text('Comment ça marche'), findsOneWidget);
      expect(
        find.text('Choisissez vos articles sur le site du marchand.'),
        findsOneWidget,
      );
      expect(find.text('Trouvez un voyageur avant de payer.'), findsOneWidget);
      expect(
        find.text(
          'Vous payez chez le marchand, le voyageur reçoit votre commande '
          'et vous apporte le colis.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Chercher une boutique ou coller un lien'),
        findsOneWidget,
      );
      for (final code in ['shein', 'zara', 'amazon', 'zalando']) {
        expect(_merchant(code), findsOneWidget, reason: code);
      }
      expect(_otherSite, findsOneWidget);
      expect(find.text('Autre site'), findsOneWidget);
    });

    testWidgets('boutique : catégories traduites, délai seulement s il est '
        'connu', (tester) async {
      await pump(tester);

      expect(
        find.descendant(
          of: _merchant('zara'),
          matching: find.textContaining('Livré en France en ~5 jours'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _merchant('amazon'),
          matching: find.textContaining('Mode, Électronique, Maison'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _merchant('amazon'),
          matching: find.textContaining('Livré en France en ~1 jour'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _merchant('shein'),
          matching: find.textContaining('Livré'),
        ),
        findsNothing,
      );
    });

    testWidgets('shopping_opened mesuré une fois à l ouverture', (
      tester,
    ) async {
      await pump(tester);

      verify(
        () => analytics.logEvent(AnalyticsEvents.shoppingOpened),
      ).called(1);
    });

    testWidgets('la vitrine est relue à l ouverture', (tester) async {
      await pump(tester);

      expect(_SeededMerchantsCubit.loads, 1);
    });
  });

  group('En cours', () {
    final title = find.text('En cours');

    void select() => ShoppingSelectionStore.add(
      ShoppingSelectionItem(
        localId: 'z1',
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        name: 'Robe midi satinée',
        priceAmount: 39.95,
        priceCurrency: 'EUR',
        productUrl: Uri.parse('https://www.zara.com/fr/robe-p1.html'),
        imageSourceUrl: null,
        source: ShoppingItemSource.page,
        addedAt: DateTime(2026, 12, 15, 10),
      ),
    );

    BidModel accepted() => shoppingTestBid(
      id: 'a',
      shopping: shoppingTestView(
        receptionAddress: null,
        items: [
          shoppingTestItem(
            productUrl: 'https://www.zara.com/fr/p1.html',
            imageUrl: null,
          ),
        ],
      ),
    );

    setUp(() {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      // Compte dans la liste du drapeau PostHog `shopping-achat-en-ligne`.
      setShoppingAccountFlag(true);
    });

    testWidgets('nothing to show: the screen is unchanged', (tester) async {
      resetShoppingFlagForTest();
      await pump(tester);
      final before = tester.getTopLeft(find.text('Comment ça marche')).dy;

      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
      await pump(tester);

      expect(title, findsNothing);
      expect(
        tester
            .getSize(find.byType(ShoppingOngoingSection, skipOffstage: false))
            .height,
        0,
      );
      expect(tester.getTopLeft(find.text('Comment ça marche')).dy, before);
    });

    testWidgets('no section for a guest', (tester) async {
      realSession = false;
      select();
      parcels = [accepted()];
      await pump(tester);

      expect(title, findsNothing);
      expect(find.text('Robe midi satinée'), findsNothing);
      verifyZeroInteractions(bids);
    });

    testWidgets('under the introduction, above how it works', (tester) async {
      select();
      parcels = [accepted()];
      await pump(tester, size: const Size(400, 2400));

      final tops = [
        for (final finder in [
          find.textContaining('Commandez sur vos sites préférés'),
          title,
          find.text('À commander chez Zara'),
          find.text('Votre liste chez Zara'),
          find.text('Comment ça marche'),
        ])
          tester.getTopLeft(finder).dy,
      ];
      expect(tops, [...tops]..sort());
    });

    // La liste démonte ce qui sort de l'écran : la section reste montée pour
    // voir le retour d'une boutique ouverte par sa tuile.
    testWidgets('a shop opened from its tile, section scrolled away: back '
        'home, the ordered parcel is gone', (tester) async {
      parcels = [accepted()];
      when(() => bids.getBidById('a')).thenAnswer(
        (_) async => shoppingTestBid(
          id: 'a',
          shopping: shoppingTestView(orders: [shoppingTestOrder()]),
        ),
      );
      await pump(tester, size: const Size(360, 640));
      expect(title, findsOneWidget);

      await tester.scrollUntilVisible(
        _merchant('amazon'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(
        find.byKey(const Key('shopping-home-list')),
        const Offset(0, -2000),
      );
      await settle(tester);
      await tester.tap(_merchant('zalando'));
      await settle(tester);
      expect(opened, hasLength(1));

      GoRouter.of(tester.element(find.text('site'))).pop();
      await settle(tester);
      await tester.drag(
        find.byKey(const Key('shopping-home-list')),
        const Offset(0, 4000),
      );
      await settle(tester);

      verify(() => bids.getBidById('a')).called(1);
      expect(find.text('Comment ça marche'), findsOneWidget);
      expect(title, findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : sans débordement, '
          'libellés entiers', (tester) async {
        select();
        parcels = [accepted()];
        await pump(tester, locale: locale, size: const Size(360, 3000));

        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(ShoppingOngoingSection));
      });
    }
  });

  group('filtres', () {
    testWidgets('puces des catégories présentes, « Tout » par défaut', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byKey(const Key('shopping-category-all')), findsOneWidget);
      for (final c in ['fashion', 'electronics', 'home']) {
        expect(find.byKey(Key('shopping-category-$c')), findsOneWidget);
      }
      expect(find.byKey(const Key('shopping-category-beauty')), findsNothing);
    });

    testWidgets('une catégorie ne garde que ses boutiques ; « Tout » les '
        'rend', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(const Key('shopping-category-electronics')));
      await settle(tester);
      expect(_merchant('amazon'), findsOneWidget);
      expect(_merchant('zara'), findsNothing);
      expect(_otherSite, findsOneWidget);

      await tester.tap(find.byKey(const Key('shopping-category-all')));
      await settle(tester);
      expect(_merchant('zara'), findsOneWidget);
      expect(_merchant('amazon'), findsOneWidget);
    });

    testWidgets('recherche par nom', (tester) async {
      await pump(tester);

      await type(tester, 'zal');

      expect(_merchant('zalando'), findsOneWidget);
      expect(_merchant('zara'), findsNothing);
      expect(_merchant('shein'), findsNothing);
      expect(_otherSite, findsOneWidget);
      expect(_openLink, findsNothing);
      expect(_linkError, findsNothing);
    });

    testWidgets('aucune boutique trouvée : message, « Autre site » reste', (
      tester,
    ) async {
      await pump(tester);

      await type(tester, 'decathlon');

      expect(find.byKey(const Key('shopping-home-empty')), findsOneWidget);
      expect(_otherSite, findsOneWidget);
    });
  });

  group('ouvrir un site', () {
    testWidgets('boutique touchée : le site s ouvre avec ShoppingSiteArgs en '
        'extra, code mesuré', (tester) async {
      await pump(tester);

      await tester.tap(_merchant('zara'));
      await settle(tester);

      expect(opened, [
        ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
        ),
      ]);
      expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
        {'merchant': 'zara', 'source': 'merchant'},
      ]);
      expectNoUrlInEvents();
    });

    testWidgets('lien valide dans la recherche : « Ouvrir ce site » ouvre '
        'le site, sans URL dans les mesures', (tester) async {
      await pump(tester);

      await type(tester, 'www.decathlon.fr/velo?taille=m');
      expect(_openLink, findsOneWidget);
      expect(find.text('Ouvrir ce site'), findsOneWidget);
      expect(_linkError, findsNothing);

      await tester.tap(_openLink);
      await settle(tester);

      expect(opened, [
        ShoppingSiteArgs(
          startUrl: Uri.parse('https://www.decathlon.fr/velo?taille=m'),
        ),
      ]);
      expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
        {'source': 'search_link'},
      ]);
      expectNoUrlInEvents();
    });

    testWidgets('lien d une boutique connue : son code part dans l extra', (
      tester,
    ) async {
      await pump(tester);

      await type(tester, 'https://zara.com/fr/robe-p1.html');
      await tester.tap(_openLink);
      await settle(tester);

      expect(opened, [
        ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://zara.com/fr/robe-p1.html'),
        ),
      ]);
      expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
        {'merchant': 'zara', 'source': 'search_link'},
      ]);
    });

    testWidgets('lien valide puis « Rechercher » du clavier : ouvre le site', (
      tester,
    ) async {
      await pump(tester);

      await type(tester, 'www.decathlon.fr');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);

      expect(opened, hasLength(1));
    });

    testWidgets('lien refusé tapé caractère par caractère : ligne neutre, '
        'la raison à l envoi, rien ne s ouvre', (tester) async {
      await pump(tester);

      await typeSlowly(tester, 'http://x.com');
      expect(_linkError, findsNothing, reason: 'pas d erreur à la frappe');
      expect(_linkPending, findsOneWidget);
      expect(
        find.text(
          "Ce lien n'est pas encore valide. Touchez Rechercher pour savoir "
          'pourquoi.',
        ),
        findsOneWidget,
      );
      expect(_openLink, findsNothing);
      expect(find.byKey(const Key('shopping-home-empty')), findsNothing);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(_linkError, findsOneWidget);
      expect(_linkPending, findsNothing);
      expect(find.text(_messages['notHttps']!), findsOneWidget);

      // La frappe suivante remet la ligne neutre.
      await tester.enterText(_search, 'http://x.co');
      await settle(tester);
      expect(_linkError, findsNothing);
      expect(_linkPending, findsOneWidget);

      expect(opened, isEmpty);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingMerchantOpened,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('lien refusé collé : la raison s affiche aussitôt', (
      tester,
    ) async {
      await pump(tester);

      await type(tester, 'https://u:p@shop.example.com/');

      expect(_linkError, findsOneWidget);
      expect(_linkPending, findsNothing);
      expect(find.text(_messages['hasCredentials']!), findsOneWidget);
      expect(opened, isEmpty);
    });

    // Recette du 17/12 (LIEN-03).
    testWidgets('texte de partage collé avec un lien : refus pour les '
        'espaces, pas de recherche de boutique', (tester) async {
      await pump(tester);

      await type(tester, 'Regarde ça https://zara.com/fr/x');

      expect(_linkError, findsOneWidget);
      expect(find.text(_messages['hasSpaces']!), findsOneWidget);
      expect(find.byKey(const Key('shopping-home-empty')), findsNothing);
      expect(_openLink, findsNothing);

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(find.text(_messages['hasSpaces']!), findsOneWidget);
      expect(opened, isEmpty);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingMerchantOpened,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('nom avec espace sans lien : recherche de boutique', (
      tester,
    ) async {
      await pump(tester);

      await type(tester, 'h m');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);

      expect(find.byKey(const Key('shopping-home-empty')), findsOneWidget);
      expect(_linkError, findsNothing);
      expect(_linkPending, findsNothing);
      expect(opened, isEmpty);
    });

    testWidgets('lien valide tapé : « Ouvrir ce site », aucune ligne neutre', (
      tester,
    ) async {
      await pump(tester);

      await typeSlowly(tester, 'zara.fr');

      expect(_openLink, findsOneWidget);
      expect(_linkPending, findsNothing);
      expect(_linkError, findsNothing);
    });

    testWidgets('chaque raison de refus a son message', (tester) async {
      await pump(tester);
      const amazon = 'https://www.amazon.fr/dp/B0?';
      final cases = {
        'javascript:alert(1)': 'notHttps',
        amazon + 'x' * (501 - amazon.length): 'tooLong',
        'https://u:p@shop.example.com/': 'hasCredentials',
        'https://www.zara.com/fr/#panier': 'hasFragment',
        'localhost:80': 'notWebsite',
      };
      for (final MapEntry(key: input, value: reason) in cases.entries) {
        await type(tester, input);
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await settle(tester);
        expect(find.text(_messages[reason]!), findsOneWidget, reason: reason);
      }
      expect(opened, isEmpty);
    });

    testWidgets('le champ de recherche reste hors du replay', (tester) async {
      await pump(tester);

      expect(
        find.ancestor(
          of: find.byKey(const Key('shopping-home-search')),
          matching: find.byType(DonyReplayMask),
        ),
        findsOneWidget,
      );
    });

    group('« Autre site »', () {
      Future<void> openSheet(WidgetTester tester) async {
        await tester.ensureVisible(_otherSite);
        await settle(tester);
        await tester.tap(_otherSite);
        await settle(tester);
        expect(_sheetField, findsOneWidget);
      }

      testWidgets('lien refusé : message d erreur, la feuille reste, '
          'aucune navigation', (tester) async {
        await pump(tester);
        await openSheet(tester);

        expect(
          tester.widget<DonyButton>(_sheetOpen).onPressed,
          isNull,
          reason: 'champ vide : bouton inactif',
        );

        for (final (bad, reason) in [
          ('http://shop.example.com', 'notHttps'),
          ('https://u:p@shop.example.com', 'hasCredentials'),
          ('https://shop.example.com/a b', 'hasSpaces'),
          ('https://shop.example.com/#x', 'hasFragment'),
          ('https://${'a' * 500}.com', 'tooLong'),
          ('https://10.0.0.1/', 'notWebsite'),
        ]) {
          await tester.enterText(_sheetField, bad);
          await settle(tester);
          await tester.tap(_sheetOpen);
          await settle(tester);

          expect(
            find.byKey(const Key('shopping-other-site-error')),
            findsOneWidget,
            reason: bad,
          );
          expect(find.text(_messages[reason]!), findsOneWidget, reason: reason);
          expect(_sheetField, findsOneWidget, reason: bad);
        }
        expect(opened, isEmpty);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.shoppingMerchantOpened,
            properties: any(named: 'properties'),
          ),
        );
      });

      testWidgets('le message s efface dès que le lien change', (tester) async {
        await pump(tester);
        await openSheet(tester);

        await tester.enterText(_sheetField, 'http://x.com');
        await settle(tester);
        await tester.tap(_sheetOpen);
        await settle(tester);
        expect(
          find.byKey(const Key('shopping-other-site-error')),
          findsOneWidget,
        );

        await tester.enterText(_sheetField, 'https://x.com');
        await settle(tester);
        expect(
          find.byKey(const Key('shopping-other-site-error')),
          findsNothing,
        );
      });

      testWidgets('lien valide : la feuille se ferme et le site s ouvre, '
          'mesuré sans boutique ni URL', (tester) async {
        await pump(tester);
        await openSheet(tester);

        await tester.enterText(_sheetField, 'shop.example.com/robe?id=4');
        await settle(tester);
        await tester.tap(_sheetOpen);
        await settle(tester);

        expect(_sheetField, findsNothing);
        expect(opened, [
          ShoppingSiteArgs(
            startUrl: Uri.parse('https://shop.example.com/robe?id=4'),
          ),
        ]);
        expect(logged(AnalyticsEvents.shoppingMerchantOpened), [
          {'source': 'other_site'},
        ]);
        expectNoUrlInEvents();
      });

      testWidgets('feuille fermée sans lien : rien ne s ouvre', (tester) async {
        await pump(tester);
        await openSheet(tester);

        await tester.tapAt(const Offset(10, 10));
        await settle(tester);

        expect(_sheetField, findsNothing);
        expect(opened, isEmpty);
      });
    });
  });

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : écran sans débordement', (
        tester,
      ) async {
        await pump(tester, locale: locale, size: const Size(360, 760));

        expect(tester.takeException(), isNull);
        await type(tester, 'www.decathlon.fr');
        expect(tester.takeException(), isNull);
        await type(tester, 'http://x.com');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await settle(tester);
        expect(_linkError, findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('${locale.languageCode} : feuille « Autre site », '
          'bouton sur une ligne à sa taille', (tester) async {
        await pump(tester, locale: locale, size: const Size(360, 760));
        await tester.ensureVisible(_otherSite);
        await settle(tester);
        await tester.tap(_otherSite);
        await settle(tester);

        await tester.enterText(_sheetField, 'http://x.com');
        await settle(tester);
        await tester.tap(_sheetOpen);
        await settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.byType(ShoppingOtherSiteField), findsOneWidget);
        expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
      });
    }
  });
}

/// Cubit de la vitrine déjà rempli, qui compte ses lectures.
class _SeededMerchantsCubit extends ShoppingMerchantsCubit {
  _SeededMerchantsCubit(super.repository, List<ShoppingMerchant> seed) {
    emit(seed);
  }

  static int loads = 0;

  @override
  Future<void> load() async {
    loads++;
  }
}
