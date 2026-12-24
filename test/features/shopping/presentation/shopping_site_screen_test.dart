import 'dart:async';
import 'dart:convert';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_cart_checks_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_card_refused_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_selection_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_site_bottom_card.dart';
import 'package:dony/features/shopping/presentation/shopping_site_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mocktail/mocktail.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/fake_web_view_platform.dart';
import '../../../helpers/form_draft_test_doubles.dart';
import '../../../helpers/recording_url_launcher.dart';
import '../../../helpers/shopping_departures_test_helpers.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRepository extends Mock implements IShoppingMerchantsRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

final _zaraArgs = ShoppingSiteArgs(
  merchantCode: 'zara',
  startUrl: Uri.parse('https://www.zara.com/fr/'),
);

/// Lien d'un « Autre site » qui porte un jeton : il ne doit jamais
/// s'afficher, seul l'hôte le peut.
final _otherArgs = ShoppingSiteArgs(
  startUrl: Uri.parse('https://shop.example.com/robe-rouge?token=secret123'),
);

final _help = find.byKey(const Key('shopping-site-help'));
final _reminder = find.byKey(const Key('shopping-site-reminder'));
final _reminderClose = find.byKey(const Key('shopping-site-reminder-close'));
final _hostLine = find.byKey(const Key('shopping-site-host'));
final _selectionBar = find.byKey(const Key('shopping-selection-bar'));
final _page = find.byKey(const Key('shopping-site-page'));
final _error = find.byKey(const Key('shopping-site-error'));
final _retry = find.byKey(const Key('shopping-site-retry'));
final _openInBrowser = find.byKey(const Key('shopping-site-open-browser'));

const _reminderFr =
    'Vous payez Zara directement, avec votre carte. Votre carte va chez le '
    'marchand, pas chez Yadony.';

void main() {
  late _MockAnalytics analytics;
  late ShoppingSiteBannerMemory memory;
  late _MockBidRepository bids;

  /// Trousseau des articles cochés.
  late InMemoryFormDraftStorage checks;

  /// Carte du bas créée par l'écran (dernière instance).
  ShoppingSiteCardCubit? cardCubit;

  /// `extra` reçu par « Choisir un voyageur » (« Trouver un
  /// voyageur »).
  Object? searchExtra;

  setUpAll(() async {
    WebViewPlatform.instance = FakeWebViewPlatform();
    await loadAppFonts();
    registerFallbackValue(const ShoppingOrderInput(amount: 1, currency: 'EUR'));
  });

  setUp(() async {
    FakeWebViewPlatform.reset();
    DonySnackbar.clearDedup();
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
    // Compte dans la liste du drapeau PostHog `shopping-achat-en-ligne` :
    // l'interrupteur du back décide, sauf dans les tests « compte hors de la
    // liste ».
    setShoppingAccountFlag(true);
    searchExtra = null;
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    memory = ShoppingSiteBannerMemory();
    final repository = _MockRepository();
    when(
      repository.merchants,
    ).thenAnswer((_) async => kEmbeddedShoppingMerchants);
    bids = _MockBidRepository();
    checks = InMemoryFormDraftStorage();
    when(
      () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
    ).thenAnswer((_) async => const []);
    await getIt.reset();
    getIt
      ..registerFactory<ShoppingMerchantsCubit>(
        () => ShoppingMerchantsCubit(repository),
      )
      ..registerFactory<ShoppingSiteCubit>(
        () => ShoppingSiteCubit(analytics, memory),
      )
      ..registerFactory<ShoppingSiteCardCubit>(
        () => cardCubit = ShoppingSiteCardCubit(
          bids,
          analytics,
          hasRealSession: () => true,
        ),
      )
      ..registerFactory<ContactRevealBloc>(() => ContactRevealBloc(bids))
      ..registerFactory<ShoppingCartChecksCubit>(
        () => ShoppingCartChecksCubit(
          ShoppingCartChecksVault(storage: checks, currentUid: () => 'awa'),
          analytics,
        ),
      )
      ..registerFactory<ShoppingSelectionCubit>(
        () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
      );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    ShoppingTripChoiceStore.clear();
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Monte l'écran sur `/shopping/site`, poussé par-dessus `/host` (comme
  /// depuis la vitrine) ou seul dans la pile ([pushed] faux).
  Future<GoRouter> pump(
    WidgetTester tester, {
    ShoppingSiteArgs? args,
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 900),
    bool pushed = true,
    double pixelRatio = 3,
  }) async {
    tester.view.physicalSize = size * pixelRatio;
    tester.view.devicePixelRatio = pixelRatio;
    addTearDown(tester.view.reset);
    final siteArgs = args ?? _zaraArgs;
    final router = GoRouter(
      initialLocation: pushed ? '/host' : kShoppingSiteRoute,
      initialExtra: pushed ? null : siteArgs,
      routes: [
        GoRoute(path: '/host', builder: (_, _) => const Text('page hôte')),
        GoRoute(
          path: kShoppingHomeRoute,
          builder: (_, _) => const Text('vitrine'),
        ),
        GoRoute(
          path: kShoppingSiteRoute,
          builder: (_, state) =>
              ShoppingSiteScreen(args: state.extra! as ShoppingSiteArgs),
        ),
        GoRoute(
          path: kShoppingTripsRoute,
          builder: (_, state) {
            searchExtra = state.extra;
            return const Text('voyageurs');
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
    if (pushed) {
      unawaited(router.push<Object?>(kShoppingSiteRoute, extra: siteArgs));
      await settle(tester);
    }
    return router;
  }

  /// La page de départ a fini de charger (l'indicateur s'arrête).
  Future<void> pageLoaded(WidgetTester tester) async {
    FakeWebViewPlatform.onPageFinished!('https://www.zara.com/fr/');
    await settle(tester);
  }

  ShoppingSelectionItem article(
    String id, {
    String merchant = 'zara',
    String url = 'https://www.zara.com/fr/fr/robe-p1.html',
  }) => ShoppingSelectionItem(
    localId: id,
    merchantKey: merchant,
    merchantCode: merchant,
    merchantName: merchant,
    name: 'Article $id',
    priceAmount: 39.95,
    priceCurrency: 'EUR',
    productUrl: Uri.parse(url),
    imageSourceUrl: null,
    source: ShoppingItemSource.page,
    addedAt: DateTime(2026, 12, 14, 10),
  );

  List<Map<String, Object>> emitted(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.cast<Map<String, Object>>();

  group('étapes', () {
    testWidgets('Choisir ; Commander quand le site s’ouvre pour un colis', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      expect(find.bySemanticsLabel('Étape 1 sur 3 : Choisir'), findsOneWidget);

      await pump(
        tester,
        args: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'b',
        ),
      );
      expect(
        find.bySemanticsLabel('Étape 3 sur 3 : Commander'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('effacées clavier ouvert', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('shopping-steps-bar')), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await settle(tester);
      expect(find.byKey(const Key('shopping-steps-bar')), findsNothing);
    });
  });

  group('voyageur choisi', () {
    final strip = find.byKey(const Key('shopping-traveler-strip'));

    /// Zara à commander dans [days] jours ; Shein trop tard.
    ShoppingTripChoice choice({int days = 5}) {
      final now = DateTime.now().toUtc();
      return ShoppingTripChoice(
        tripId: 'moussa',
        travelerName: 'Moussa D.',
        departureDate: DateTime(now.year, now.month, now.day + 20),
        destination: abidjan,
        orderBefore: {'zara': DateTime(now.year, now.month, now.day + days)},
        lateMerchants: const {'shein'},
      );
    }

    void visible() => setShoppingConfig(const ShoppingConfig(enabled: true));

    testWidgets('rappelé sous les étapes, avec le dernier jour', (
      tester,
    ) async {
      visible();
      ShoppingTripChoiceStore.choose(choice());
      await pump(tester);
      final day = DateFormat.MMMd(
        'fr',
      ).format(choice().orderBefore.values.single);
      expect(
        find.text('Avec Moussa, à commander avant le $day'),
        findsOneWidget,
      );
      expect(
        find.ancestor(of: strip, matching: find.byType(DonyReplayMask)),
        findsWidgets,
      );
    });

    testWidgets('dernier jour passé depuis, ou boutique trop lente : dit', (
      tester,
    ) async {
      visible();
      ShoppingTripChoiceStore.choose(choice(days: -1));
      await pump(tester);
      expect(find.text('Zara livre trop tard pour Moussa'), findsOneWidget);
      expect(find.textContaining('à commander avant'), findsNothing);
    });

    testWidgets('rien sans choix, pour un colis déjà accepté, ni clavier '
        'ouvert', (tester) async {
      visible();
      await pump(tester);
      expect(strip, findsNothing);

      ShoppingTripChoiceStore.choose(choice());
      await settle(tester);
      expect(strip, findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await settle(tester);
      expect(strip, findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;

      await pump(
        tester,
        args: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'b',
        ),
      );
      expect(strip, findsNothing);
    });

    testWidgets('compte hors de la liste : rien', (tester) async {
      visible();
      setShoppingAccountFlag(false);
      ShoppingTripChoiceStore.choose(choice());
      await pump(tester);
      expect(strip, findsNothing);
    });

    testWidgets('« Réserver » sans voyageur : la ville de l accueil part '
        'quand même', (tester) async {
      visible();
      getIt.registerSingleton<ShoppingDestinationMemory>(
        ShoppingDestinationMemory()..use(dakar),
      );
      ShoppingSelectionStore.add(article('a'));
      await pump(tester);
      await tester.tap(find.byKey(const Key('shopping-selection-reserve')));
      await settle(tester);
      final args = searchExtra! as ShoppingTripsArgs;
      expect(args.choice, isNull);
      expect(args.destination, dakar);
    });

    testWidgets('« Réserver » part avec lui', (tester) async {
      visible();
      ShoppingTripChoiceStore.choose(choice());
      ShoppingSelectionStore.add(article('a'));
      await pump(tester);
      await tester.tap(find.byKey(const Key('shopping-selection-reserve')));
      await settle(tester);
      expect((searchExtra! as ShoppingTripsArgs).choice?.tripId, 'moussa');
    });
  });

  group('barre du haut', () {
    testWidgets('boutique connue : son nom ; sur son propre site, pas de '
        'ligne d hôte', (tester) async {
      await pump(tester);
      await pageLoaded(tester);

      expect(find.text('Zara'), findsOneWidget);
      expect(_hostLine, findsNothing);
    });

    testWidgets("host line hidden on the merchant's own site and shown on "
        'another host', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      final appBarOwn = tester.getSize(find.byType(AppBar)).height;
      expect(_hostLine, findsNothing);

      // Sous-domaine du même site : toujours masquée.
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://m.zara.com/fr/robe'),
      );
      await settle(tester);
      expect(_hostLine, findsNothing);

      // Banque du 3-D Secure : la ligne au cadenas revient.
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://acs.banque.fr/3ds'),
      );
      await settle(tester);
      expect(find.text('acs.banque.fr dans Yadony'), findsOneWidget);
      expect(tester.getSize(find.byType(AppBar)).height, appBarOwn + 29);

      // Retour sur le site de la boutique : masquée de nouveau.
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://www.zara.com/fr/panier'),
      );
      await settle(tester);
      expect(_hostLine, findsNothing);
    });

    group('ligne d hôte d un « Autre site » : hôte lié seulement', () {
      final shopify = ShoppingSiteArgs(
        startUrl: Uri.parse('https://maboutique.myshopify.com/'),
      );

      testWidgets('autre sous-domaine du même hébergeur : ligne affichée', (
        tester,
      ) async {
        await pump(tester, args: shopify);
        FakeWebViewPlatform.onUrlChange!(
          const UrlChange(url: 'https://attaque.myshopify.com/checkout'),
        );
        await settle(tester);
        expect(find.text('attaque.myshopify.com dans Yadony'), findsOneWidget);
      });

      testWidgets('même hôte : ligne masquée', (tester) async {
        await pump(tester, args: shopify);
        FakeWebViewPlatform.onUrlChange!(
          const UrlChange(url: 'https://maboutique.myshopify.com/robe'),
        );
        await settle(tester);
        expect(_hostLine, findsNothing);
      });

      testWidgets('boutique de la vitrine : m.zara.com reste masquée', (
        tester,
      ) async {
        await pump(tester);
        FakeWebViewPlatform.onUrlChange!(
          const UrlChange(url: 'https://m.zara.com/fr/robe'),
        );
        await settle(tester);
        expect(_hostLine, findsNothing);
      });
    });

    testWidgets('autre site : hôte seul, jamais l adresse ni le jeton', (
      tester,
    ) async {
      await pump(tester, args: _otherArgs);
      FakeWebViewPlatform.onPageStarted!(
        'https://shop.example.com/caisse?session=secret456',
      );
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(
          url: 'https://shop.example.com/caisse?session=secret456',
        ),
      );
      await settle(tester);

      expect(find.text('shop.example.com'), findsOneWidget);
      // Même site que celui ouvert : pas de ligne d'hôte.
      expect(_hostLine, findsNothing);
      for (final leak in ['token', 'secret', 'robe', 'caisse', 'https']) {
        expect(find.textContaining(leak), findsNothing, reason: leak);
      }
    });

    testWidgets('la page change de site : la ligne suit l hôte, le titre '
        'reste', (tester) async {
      await pump(tester);
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://pay.banque.fr/3ds?t=secret'),
      );
      await settle(tester);

      expect(find.text('Zara'), findsOneWidget);
      expect(find.text('pay.banque.fr dans Yadony'), findsOneWidget);
      expect(find.textContaining('secret'), findsNothing);
    });

    // iOS : le début de page est provisoire et ne suit pas les redirections
    // du serveur. zara.com → 302 → autre-site.example ne doit jamais
    // afficher « zara.com » sur la page d'autre-site.example.
    testWidgets('redirection : la ligne montre le site affiché, pas celui '
        'demandé', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.onPageStarted!('https://piege.example/');
      await settle(tester);
      // Le début seul ne change rien : la page affichée n'a pas changé
      // (site de la boutique, ligne masquée).
      expect(_hostLine, findsNothing);
      expect(find.textContaining('piege'), findsNothing);

      FakeWebViewPlatform.currentUrl = 'https://autre-site.example/page?t=x';
      FakeWebViewPlatform.onPageFinished!('https://piege.example/');
      await settle(tester);

      expect(find.text('autre-site.example dans Yadony'), findsOneWidget);
      expect(find.text('zara.com dans Yadony'), findsNothing);
      expect(find.textContaining('piege'), findsNothing);
    });

    testWidgets('redirection signalée en cours de chargement (onUrlChange) : '
        'la ligne suit', (tester) async {
      await pump(tester);
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://autre-site.example/'),
      );
      await settle(tester);
      expect(find.text('autre-site.example dans Yadony'), findsOneWidget);
    });

    testWidgets('pas de scarabée de signalement (capture envoyée à Sentry)', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(find.byType(DonyFeedbackButton), findsNothing);
    });
  });

  group('WebView', () {
    testWidgets('page de départ chargée, JavaScript actif, aucun script ni '
        'canal, même après chargement', (tester) async {
      await pump(tester);
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
      await pageLoaded(tester);

      expect(FakeWebViewPlatform.loadedUrls, [_zaraArgs.startUrl]);
      expect(FakeWebViewPlatform.javaScriptMode, JavaScriptMode.unrestricted);
      expect(FakeWebViewPlatform.scripts, isEmpty);
      expect(FakeWebViewPlatform.channels, isEmpty);
    });

    testWidgets('indicateur de chargement jusqu à la fin de la page', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await pageLoaded(tester);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('protège le bas de la WebView de la barre de navigation', (
      tester,
    ) async {
      await pump(tester);
      final zones = tester.widgetList<SafeArea>(
        find.ancestor(
          of: find.byType(WebViewWidget),
          matching: find.byType(SafeArea),
        ),
      );
      expect(zones.any((zone) => zone.bottom), isTrue);
    });

    testWidgets('lien refusé : un avis discret, une seule fois par rafale', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);

      final decision = FakeWebViewPlatform.onNavigationRequest!(
        const NavigationRequest(url: 'mailto:a@b.fr', isMainFrame: true),
      );
      FakeWebViewPlatform.onNavigationRequest!(
        const NavigationRequest(url: 'tel:+33612345678', isMainFrame: true),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(decision, NavigationDecision.prevent);
      expect(find.text('Ce lien ne peut pas s\'ouvrir ici'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('lien d un cadre intérieur refusé : aucun avis', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.onNavigationRequest!(
        const NavigationRequest(
          url: 'intent://x#Intent;end',
          isMainFrame: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Ce lien ne peut pas s\'ouvrir ici'), findsNothing);
    });
  });

  group('navigation abandonnée (iOS)', () {
    void abandon(int code) => FakeWebViewPlatform.onWebResourceError!(
      WebResourceError(
        errorCode: code,
        description: 'cancelled',
        isForMainFrame: true,
      ),
    );

    for (final code in [-999, 102]) {
      testWidgets('$code après une page affichée : la barre s arrête, pas '
          'd erreur, ligne relue', (tester) async {
        await pump(tester);
        await pageLoaded(tester);
        // Page affichée hors du site de la boutique : la ligne au cadenas
        // doit la refléter.
        FakeWebViewPlatform.currentUrl = 'https://acs.banque.fr/3ds';
        // Lien touché (ouvert par une autre appli, téléchargement non
        // affichable) : la page commence puis s'abandonne, sans fin.
        FakeWebViewPlatform.onPageStarted!('https://autre.example/offre');
        await settle(tester);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        abandon(code);
        await settle(tester);

        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(_error, findsNothing);
        expect(find.text('acs.banque.fr dans Yadony'), findsOneWidget);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.shoppingSiteLoadFailed,
            properties: any(named: 'properties'),
          ),
        );
      });

      testWidgets('$code au premier chargement (aucune page) : vue d erreur, '
          'Réessayer redemande la page de départ', (tester) async {
        await pump(tester);
        FakeWebViewPlatform.currentUrl = null;
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
        abandon(code);
        await settle(tester);

        expect(_error, findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);

        await tester.tap(_retry);
        await settle(tester);
        expect(FakeWebViewPlatform.loadedUrls, [
          _zaraArgs.startUrl,
          _zaraArgs.startUrl,
        ]);
        expect(_error, findsNothing);
      });

      // iOS peut signaler le début de la page suivante avant l'abandon de
      // la précédente : celle-ci est remplacée, la suivante charge.
      testWidgets('$code d une page remplacée par une autre déjà commencée, '
          'premier chargement : ni vue d erreur, ni mesure, la barre '
          'continue', (tester) async {
        await pump(tester);
        FakeWebViewPlatform.currentUrl = null;
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/home');
        abandon(code);
        await settle(tester);

        expect(_error, findsNothing);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.shoppingSiteLoadFailed,
            properties: any(named: 'properties'),
          ),
        );

        await pageLoaded(tester);
        expect(_error, findsNothing);
        expect(find.byType(LinearProgressIndicator), findsNothing);
      });

      testWidgets('$code d une page remplacée par une autre déjà commencée, '
          'page affichée : la barre continue, ni erreur ni mesure', (
        tester,
      ) async {
        await pump(tester);
        await pageLoaded(tester);
        FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/';
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/b');
        FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/c');
        abandon(code);
        await settle(tester);

        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(_error, findsNothing);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.shoppingSiteLoadFailed,
            properties: any(named: 'properties'),
          ),
        );
      });
    }
  });

  group('erreur de la page', () {
    void failMainFrame() => FakeWebViewPlatform.onWebResourceError!(
      const WebResourceError(
        errorCode: -2,
        description: 'net::ERR_INTERNET_DISCONNECTED',
        isForMainFrame: true,
      ),
    );

    testWidgets('page principale en échec : vue d erreur, Réessayer '
        'recharge', (tester) async {
      await pump(tester);
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/panier';
      failMainFrame();
      await settle(tester);

      expect(_error, findsOneWidget);
      expect(find.text('Impossible d\'afficher ce site'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.tap(_retry);
      await settle(tester);

      expect(FakeWebViewPlatform.reloads, 1);
      expect(_error, findsNothing);
      expect(
        emitted(AnalyticsEvents.shoppingSiteLoadFailed).single['error_code'],
        -2,
      );
    });

    testWidgets('sous-ressource en échec : rien ne change', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.onWebResourceError!(
        const WebResourceError(
          errorCode: -1,
          description: 'net::ERR_FAILED',
          isForMainFrame: false,
        ),
      );
      await settle(tester);
      expect(_error, findsNothing);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingSiteLoadFailed,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('« Ouvrir dans le navigateur » : la page dans le navigateur '
        'externe', (tester) async {
      final launcher = RecordingUrlLauncher();
      installUrlLauncher(launcher, addTearDown);
      await pump(tester);
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/panier';
      failMainFrame();
      await settle(tester);

      await tester.tap(_openInBrowser);
      await settle(tester);

      expect(launcher.urls, ['https://www.zara.com/fr/panier']);
      expect(launcher.modes, [PreferredLaunchMode.externalApplication]);
      expect(emitted(AnalyticsEvents.shoppingSiteBrowserOpened), [
        {'merchant': 'zara', 'surface': 'error'},
      ]);
    });

    // 3-D Secure en échec : l'adresse de la banque, sans les données du
    // paiement, n'ouvrirait qu'une page d'erreur.
    testWidgets('page de la banque en échec : le navigateur s ouvre sur la '
        'boutique', (tester) async {
      final launcher = RecordingUrlLauncher();
      installUrlLauncher(launcher, addTearDown);
      await pump(tester);
      FakeWebViewPlatform.currentUrl = 'https://acs.banque.fr/3ds?t=secret';
      failMainFrame();
      await settle(tester);

      await tester.tap(_openInBrowser);
      await settle(tester);

      expect(launcher.urls, ['https://www.zara.com/fr/']);
    });

    testWidgets('navigateur qui ne s ouvre pas : un message', (tester) async {
      final launcher = RecordingUrlLauncher(result: false);
      installUrlLauncher(launcher, addTearDown);
      await pump(tester);
      failMainFrame();
      await settle(tester);

      await tester.tap(_openInBrowser);
      await settle(tester);

      // Sans page affichée, l'adresse de départ.
      expect(launcher.urls, ['https://www.zara.com/fr/']);
      expect(find.text('Impossible d\'ouvrir le navigateur'), findsOneWidget);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingSiteBrowserOpened,
          properties: any(named: 'properties'),
        ),
      );
      await tester.pump(const Duration(seconds: 6));
    });
  });

  group('sortie', () {
    testWidgets('retour système : d abord la page précédente du site', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.canGoBack = true;

      await tester.binding.handlePopRoute();
      await settle(tester);

      expect(FakeWebViewPlatform.goBacks, 1);
      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
    });

    testWidgets('retour système sans page précédente : sortie', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.canGoBack = false;

      await tester.binding.handlePopRoute();
      await settle(tester);

      expect(find.byType(ShoppingSiteScreen), findsNothing);
      expect(find.text('page hôte'), findsOneWidget);
    });

    testWidgets('la croix sort aussitôt, sans reculer dans le site', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.canGoBack = true;

      await tester.tap(find.byTooltip('Fermer'));
      await settle(tester);

      expect(FakeWebViewPlatform.goBacks, 0);
      expect(find.byType(ShoppingSiteScreen), findsNothing);
      expect(find.text('page hôte'), findsOneWidget);
    });

    testWidgets('seul dans la pile : la sortie mène à la vitrine', (
      tester,
    ) async {
      await pump(tester, pushed: false);
      await pageLoaded(tester);

      await tester.tap(find.byTooltip('Fermer'));
      await settle(tester);

      expect(find.text('vitrine'), findsOneWidget);
    });
  });

  group('rappel de paiement', () {
    testWidgets('reminder shows on the first visit only', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(find.text(_reminderFr), findsOneWidget);
      expect(memory.seen, isTrue);

      // Changer de page ne le cache pas pendant cette visite.
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://www.zara.com/fr/robe-p1.html'),
      );
      await settle(tester);
      expect(find.text(_reminderFr), findsOneWidget);

      // Second écran, même mémoire : plus de rappel (il reste dans l'aide).
      await pump(tester);
      await pageLoaded(tester);
      expect(_reminder, findsNothing);
    });

    testWidgets('reminder close button has a tooltip and hides it', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(find.byTooltip('Fermer le rappel'), findsOneWidget);
      expect(
        tester.widget<IconButton>(_reminderClose).tooltip,
        'Fermer le rappel',
      );

      await tester.tap(_reminderClose);
      await settle(tester);
      expect(_reminder, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('autre site : « ce marchand »', (tester) async {
      await pump(tester, args: _otherArgs);
      await pageLoaded(tester);
      expect(
        find.text(
          'Vous payez ce marchand directement, avec votre carte. Votre carte '
          'va chez le marchand, pas chez Yadony.',
        ),
        findsOneWidget,
      );
    });
  });

  group('aide', () {
    testWidgets('« Aide » ouvre la feuille « carte refusée » et le mesure', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);

      await tester.tap(_help);
      await settle(tester);

      expect(find.byType(ShoppingCardRefusedContent), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(emitted(AnalyticsEvents.shoppingSiteHelpOpened).single, {
        'merchant': 'zara',
      });
    });

    testWidgets('help sheet opens the browser and measures it', (tester) async {
      final launcher = RecordingUrlLauncher();
      installUrlLauncher(launcher, addTearDown);
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/robe-p1.html';

      await tester.tap(_help);
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-card-refused-browser')));
      await settle(tester);

      expect(launcher.urls, ['https://www.zara.com/fr/robe-p1.html']);
      expect(launcher.modes, [PreferredLaunchMode.externalApplication]);
      expect(emitted(AnalyticsEvents.shoppingSiteBrowserOpened), [
        {'merchant': 'zara', 'surface': 'help'},
      ]);
      // La feuille est fermée, le site reste ouvert dessous.
      expect(find.byType(ShoppingCardRefusedContent), findsNothing);
      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
    });

    for (final (name, args, page, expected) in [
      (
        'page de la banque : la boutique, jamais la banque',
        _zaraArgs,
        'https://acs.banque.fr/3ds?t=secret',
        'https://www.zara.com/fr/',
      ),
      (
        'autre site de l hébergeur : la page de départ',
        _otherArgs,
        'https://autre.example.com/robe',
        'https://shop.example.com/robe-rouge?token=secret123',
      ),
      (
        'sous-domaine de la boutique : la page affichée',
        _zaraArgs,
        'https://m.zara.com/fr/panier',
        'https://m.zara.com/fr/panier',
      ),
    ]) {
      testWidgets('navigateur depuis l aide, $name', (tester) async {
        final launcher = RecordingUrlLauncher();
        installUrlLauncher(launcher, addTearDown);
        await pump(tester, args: args);
        await pageLoaded(tester);
        FakeWebViewPlatform.currentUrl = page;

        await tester.tap(_help);
        await settle(tester);
        await tester.tap(
          find.byKey(const Key('shopping-card-refused-browser')),
        );
        await settle(tester);

        expect(launcher.urls, [expected]);
      });
    }
  });

  group('trouver un voyageur', () {
    final findTraveler = find.byKey(
      const Key('shopping-selection-find-traveler'),
    );
    final bag = find.byKey(const Key('shopping-selection-open'));

    ShoppingSelectionItem item(String id, {String key = 'zara'}) =>
        ShoppingSelectionItem(
          localId: id,
          merchantKey: key,
          merchantCode: key == 'zara' ? 'zara' : null,
          merchantName: key == 'zara' ? 'Zara' : key,
          name: 'Robe midi satinée',
          priceAmount: 39.95,
          priceCurrency: 'EUR',
          productUrl: Uri.parse('https://$key/p/$id'),
          imageSourceUrl: null,
          source: ShoppingItemSource.page,
          addedAt: DateTime(2026, 12, 14, 10),
        );

    setUp(() => setShoppingConfig(const ShoppingConfig(enabled: true)));

    testWidgets('« Réserver » : les voyageurs avec les seuls articles de la '
        'boutique, une fois même en double appui', (tester) async {
      ShoppingSelectionStore.add(item('z1'));
      ShoppingSelectionStore.add(item('o1', key: 'shop.example.com'));
      await pump(tester);
      await pageLoaded(tester);

      final reserve = find.byKey(const Key('shopping-selection-reserve'));
      await tester.tap(reserve);
      await tester.tap(reserve, warnIfMissed: false);
      await settle(tester);

      expect(find.text('voyageurs'), findsOneWidget);
      final draft = (searchExtra! as ShoppingTripsArgs).draft;
      expect(draft.merchantKey, 'zara');
      expect(draft.items.map((i) => i.localId), ['z1']);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped), [
        {'merchant': 'zara', 'items': 1, 'surface': 'site_bar'},
      ]);
    });

    testWidgets('« Réserver » au retour des voyageurs : marche de nouveau', (
      tester,
    ) async {
      ShoppingSelectionStore.add(item('z1'));
      final router = await pump(tester);
      await pageLoaded(tester);
      final reserve = find.byKey(const Key('shopping-selection-reserve'));
      await tester.tap(reserve);
      await settle(tester);
      router.pop();
      await settle(tester);
      await tester.tap(reserve);
      await settle(tester);
      expect(find.text('voyageurs'), findsOneWidget);
    });

    testWidgets('« Trouver un voyageur » : seulement dans « Ma liste »', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(findTraveler, findsNothing);
      expect(find.text('Trouver un voyageur'), findsNothing);

      await tester.tap(bag);
      await settle(tester);
      expect(findTraveler, findsOneWidget);
    });

    testWidgets('dans « Ma liste » : garde les articles de la boutique, '
        'ne lit pas l adresse de la page, ouvre les voyageurs de la commande', (
      tester,
    ) async {
      ShoppingSelectionStore.add(item('z1'));
      ShoppingSelectionStore.add(item('o1', key: 'shop.example.com'));
      await pump(tester);
      await pageLoaded(tester);

      FakeWebViewPlatform.currentUrl =
          'https://www.zara.com/fr/panier?session=secret';
      await tester.tap(bag);
      await settle(tester);
      await tester.tap(findTraveler);
      await settle(tester);

      final draft = (searchExtra! as ShoppingTripsArgs).draft;
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.items.map((i) => i.localId), ['z1']);
      expect(find.text('voyageurs'), findsOneWidget);
    });

    testWidgets('sans article, sur le site de la boutique : actif, et '
        'aucune adresse dans les mesures', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.currentUrl =
          'https://www.zara.com/fr/panier?session=secret';
      await tester.tap(bag);
      await settle(tester);
      await tester.tap(findTraveler);
      await settle(tester);

      final draft = (searchExtra! as ShoppingTripsArgs).draft;
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      // Toutes les mesures de l'écran (nom puis propriétés, à la suite).
      final captured = verify(
        () => analytics.logEvent(
          captureAny(),
          properties: captureAny(named: 'properties'),
        ),
      ).captured;
      final index = captured.indexOf(
        AnalyticsEvents.shoppingFindTravelerTapped,
      );
      expect(index, isNot(-1));
      expect(captured[index + 1], {
        'merchant': 'zara',
        'items': 0,
        'surface': 'sheet',
      });
      final all = captured.map((value) => '$value').join('|');
      for (final leak in ['http', 'zara.com', 'panier', 'secret']) {
        expect(all, isNot(contains(leak)), reason: all);
      }
    });

    testWidgets('autre site : la boutique est l hôte affiché, ni code ni nom '
        'dans le brouillon', (tester) async {
      ShoppingSelectionStore.add(item('o1', key: 'shop.example.com'));
      await pump(tester, args: _otherArgs);
      await tester.tap(bag);
      await settle(tester);
      await tester.tap(findTraveler);
      await settle(tester);

      final draft = (searchExtra! as ShoppingTripsArgs).draft;
      expect(draft.merchantKey, 'shop.example.com');
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(draft.items, hasLength(1));
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'items': 1,
        'surface': 'sheet',
      });
    });
  });

  group('carte du bas', () {
    final card = find.byKey(const Key('shopping-site-card'));
    final header = find.byKey(const Key('shopping-site-card-header'));

    /// Colis de la liste (sans adresse) et sa fiche relue (avec adresse).
    BidModel listed(String id, {String traveler = 'Moussa Koné'}) =>
        shoppingTestBid(
          id: id,
          travelerName: traveler,
          shopping: shoppingTestView(receptionAddress: null),
        );
    BidModel detailed(String id, {String traveler = 'Moussa Koné'}) =>
        shoppingTestBid(id: id, travelerName: traveler);

    testWidgets('drapeau éteint : état 1, aucun colis lu, ni carte ni '
        'barre', (tester) async {
      await pump(tester);
      await pageLoaded(tester);

      expect(card, findsNothing);
      expect(_selectionBar, findsNothing);
      verifyNever(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      );
    });

    testWidgets('un colis à commander : « Livrer chez Moussa » sous la page '
        'à la place de « Trouver un voyageur »', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) async => [listed('a')]);
      when(() => bids.getBidById('a')).thenAnswer((_) async => detailed('a'));
      await pump(tester);
      await pageLoaded(tester);

      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      // Repliée sur une ligne : l'adresse au premier tap.
      expect(find.text('24 rue des Pyrénées'), findsNothing);
      await tester.tap(header);
      await settle(tester);
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      expect(
        tester.getTopLeft(card).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(WebViewWidget)).dy,
        ),
      );
      expect(
        find.ancestor(of: card, matching: find.byType(DonyReplayMask)),
        findsOneWidget,
      );
    });

    testWidgets('site Zara, colis Amazon seulement : « Trouver un voyageur » '
        'reste, aucune adresse lue', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer(
        (_) async => [
          shoppingTestBid(
            id: 'b',
            shopping: shoppingTestView(
              merchantName: 'Amazon',
              merchantCode: 'amazon',
              receptionAddress: null,
            ),
          ),
        ],
      );
      await pump(tester);
      await pageLoaded(tester);

      expect(card, findsNothing);
      verifyNever(() => bids.getBidById(any()));
    });

    testWidgets('ouvert pour un colis (« Commander chez ») : ce colis est '
        'déjà choisi', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) async => [listed('a'), listed('b', traveler: 'Awa')]);
      when(
        () => bids.getBidById('b'),
      ).thenAnswer((_) async => detailed('b', traveler: 'Awa'));
      await pump(
        tester,
        args: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'b',
        ),
      );
      await pageLoaded(tester);

      expect(find.text('À livrer chez Awa, à Paris'), findsOneWidget);
      expect(card, findsNothing);
      verifyNever(() => bids.getBidById('a'));
      expect(emitted(AnalyticsEvents.shoppingSiteOpened).single, {
        'merchant': 'zara',
        'with_parcel': true,
      });
    });

    testWidgets('compte hors de la liste du drapeau PostHog (back allumé), '
        'ouvert par « Commander chez » : l adresse et « C est commandé » '
        'restent, sans « Ma liste »', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(false);
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) async => [listed('b', traveler: 'Awa')]);
      when(
        () => bids.getBidById('b'),
      ).thenAnswer((_) async => detailed('b', traveler: 'Awa'));
      await pump(
        tester,
        args: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'b',
        ),
      );
      await pageLoaded(tester);

      expect(find.text('À livrer chez Awa, à Paris'), findsOneWidget);
      expect(find.byKey(const Key('shopping-parcel-bar')), findsOneWidget);
      // Point d'entrée d'un nouvel achat : caché pour ce compte.
      expect(_selectionBar, findsNothing);
      expect(find.byKey(const Key('shopping-selection-open')), findsNothing);
    });

    testWidgets('compte ajouté à la liste pendant la visite : « Ma '
        'sélection » apparaît, puis disparaît s il en est retiré', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(false);
      await pump(tester);
      await pageLoaded(tester);
      expect(_selectionBar, findsNothing);

      setShoppingAccountFlag(true);
      await settle(tester);
      expect(_selectionBar, findsOneWidget);

      setShoppingAccountFlag(false);
      await settle(tester);
      expect(_selectionBar, findsNothing);
    });

    testWidgets('state 1 shows the bar at the bottom and no card', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      await pageLoaded(tester);

      expect(card, findsNothing);
      expect(_selectionBar, findsOneWidget);
      expect(tester.getSize(_selectionBar).height, lessThanOrEqualTo(108));
      // La barre est tout en bas, sous la page.
      expect(
        tester.getTopLeft(_selectionBar).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(_page).dy),
      );
    });

    testWidgets('no bar in state 1 : clavier ouvert, la barre de sélection '
        's efface, aucune barre de copie, la page garde toute la place ; '
        'clavier fermé : elle revient', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      await pageLoaded(tester);
      expect(_selectionBar, findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await settle(tester);
      expect(card, findsNothing);
      expect(_selectionBar, findsNothing);
      expect(_reminder, findsNothing);
      expect(find.byType(ShoppingCopyBar), findsNothing);
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await settle(tester);
      expect(_selectionBar, findsOneWidget);
      expect(_reminder, findsOneWidget);
    });

    group('barre de copie', () {
      final copyBar = find.byType(ShoppingCopyBar);

      void keyboardOpen(WidgetTester tester) =>
          tester.view.viewInsets = const FakeViewPadding(bottom: 900);

      testWidgets('keyboard open on the site shows the copy bar, not the '
          'card : juste au-dessus du clavier, masquée du replay ; clavier '
          'fermé, la carte revient', (tester) async {
        setShoppingConfig(const ShoppingConfig(enabled: true));
        when(
          () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
        ).thenAnswer((_) async => [listed('a')]);
        when(() => bids.getBidById('a')).thenAnswer((_) async => detailed('a'));
        await pump(tester);
        await pageLoaded(tester);
        expect(find.text('Livrer chez Moussa'), findsOneWidget);
        expect(_reminder, findsOneWidget);
        expect(copyBar, findsNothing);

        keyboardOpen(tester);
        await settle(tester);

        expect(copyBar, findsOneWidget);
        expect(find.byType(ShoppingSiteBottomCard), findsNothing);
        expect(_selectionBar, findsNothing);
        // Rappel de paiement retiré pendant la saisie : la page garde la
        // place pour le champ du marchand.
        expect(_reminder, findsNothing);
        expect(
          tester.getTopLeft(find.byType(WebViewWidget)).dy,
          lessThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
        );
        expect(tester.widget<ShoppingCopyBar>(copyBar).bid.id, 'a');
        // 900 dp d'écran, 300 dp de clavier : la barre finit au bord du
        // clavier, sous la page.
        expect(tester.getBottomLeft(copyBar).dy, lessThanOrEqualTo(600));
        expect(tester.getBottomLeft(copyBar).dy, greaterThan(590));
        expect(
          tester.getTopLeft(copyBar).dy,
          greaterThanOrEqualTo(
            tester.getBottomLeft(find.byType(WebViewWidget)).dy,
          ),
        );
        expect(
          find.ancestor(
            of: find.byKey(const Key('shopping-copy-bar')),
            matching: find.byType(DonyReplayMask),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        // Rien de plus n'est lu pour la barre : la fiche déjà relue sert.
        verify(() => bids.getBidById('a')).called(1);
        verifyNever(() => bids.getCounterpartyContact(any()));

        tester.view.resetViewInsets();
        await settle(tester);
        expect(copyBar, findsNothing);
        expect(find.text('Livrer chez Moussa'), findsOneWidget);
        expect(_reminder, findsOneWidget);
      });

      testWidgets('le colis change clavier ouvert : la barre repart de zéro, '
          'le numéro copié est celui du nouveau colis', (tester) async {
        final clipboard = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              clipboard.add((call.arguments as Map)['text'] as String);
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        setShoppingConfig(const ShoppingConfig(enabled: true));
        when(
          () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
        ).thenAnswer((_) async => [listed('a'), listed('b', traveler: 'Awa')]);
        when(
          () => bids.getBidById('b'),
        ).thenAnswer((_) async => detailed('b', traveler: 'Awa'));
        when(() => bids.getCounterpartyContact('b')).thenAnswer(
          (_) async => const ContactPhoneModel(phoneNumber: '+33611111111'),
        );
        when(() => bids.getCounterpartyContact('a')).thenAnswer(
          (_) async => const ContactPhoneModel(phoneNumber: '+33622222222'),
        );
        await pump(
          tester,
          size: const Size(1000, 900),
          args: ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
            bidId: 'b',
          ),
        );
        await pageLoaded(tester);
        keyboardOpen(tester);
        await settle(tester);
        final phone = find.byKey(const Key('shopping-copy-bar-phone'));

        expect(tester.widget<ShoppingCopyBar>(copyBar).bid.id, 'b');
        final copy = find.byKey(const Key('shopping-copy-bar-copy'));
        await tester.tap(phone);
        await settle(tester);
        await tester.tap(copy);
        await settle(tester);
        expect(clipboard, ['+33611111111']);

        // Commande de b enregistrée (feuille de commande, clavier encore
        // ouvert) : la carte passe d'elle-même au colis a.
        when(() => bids.getBidById('a')).thenAnswer((_) async => detailed('a'));
        unawaited(
          cardCubit!.orderFinished(
            shoppingTestBid(
              id: 'b',
              travelerName: 'Awa',
              shopping: shoppingTestView(orders: [shoppingTestOrder()]),
            ),
          ),
        );
        await settle(tester);
        expect(tester.widget<ShoppingCopyBar>(copyBar).bid.id, 'a');

        await tester.tap(phone);
        await settle(tester);
        await tester.tap(copy);
        await settle(tester);
        verify(() => bids.getCounterpartyContact('a')).called(1);
        expect(clipboard, ['+33611111111', '+33622222222']);
        await tester.pump(const Duration(seconds: 3));
      });

      testWidgets('plusieurs colis, l un choisi : la barre porte son adresse', (
        tester,
      ) async {
        setShoppingConfig(const ShoppingConfig(enabled: true));
        when(
          () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
        ).thenAnswer((_) async => [listed('a'), listed('b', traveler: 'Awa')]);
        when(
          () => bids.getBidById('b'),
        ).thenAnswer((_) async => detailed('b', traveler: 'Awa'));
        await pump(
          tester,
          args: ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
            bidId: 'b',
          ),
        );
        await pageLoaded(tester);

        keyboardOpen(tester);
        await settle(tester);

        expect(tester.widget<ShoppingCopyBar>(copyBar).bid.id, 'b');
        expect(card, findsNothing);
      });

      testWidgets('plusieurs colis, aucun choisi : aucune barre (aucune '
          'adresse lue)', (tester) async {
        setShoppingConfig(const ShoppingConfig(enabled: true));
        when(
          () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
        ).thenAnswer((_) async => [listed('a'), listed('b', traveler: 'Awa')]);
        await pump(tester);
        await pageLoaded(tester);
        expect(find.text('Quel colis commandez-vous ?'), findsOneWidget);

        keyboardOpen(tester);
        await settle(tester);

        expect(copyBar, findsNothing);
        expect(card, findsNothing);
        verifyNever(() => bids.getBidById(any()));
      });

      testWidgets('drapeau éteint : aucune barre, rien n est lu', (
        tester,
      ) async {
        await pump(tester);
        await pageLoaded(tester);
        keyboardOpen(tester);
        await settle(tester);
        expect(copyBar, findsNothing);
        verifyNever(
          () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
        );
      });
    });
  });

  group('commander un colis', () {
    final panel = find.byKey(const Key('shopping-cart-panel'));
    final parcelBar = find.byKey(const Key('shopping-parcel-bar'));
    final ordered = find.byKey(const Key('shopping-parcel-bar-ordered'));
    final args = ShoppingSiteArgs(
      merchantCode: 'zara',
      startUrl: Uri.parse('https://www.zara.com/fr/'),
      bidId: 'a',
    );
    final items = [
      shoppingTestItem(
        id: 'robe',
        name: 'Robe longue plissée',
        productUrl: 'https://www.zara.com/fr/robe-p1.html',
        options: 'M',
      ),
      shoppingTestItem(
        id: 'baskets',
        position: 1,
        name: 'Baskets en toile',
        productUrl: 'https://www.zara.com/fr/baskets-p2.html',
        options: '39',
      ),
    ];

    void given() {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      memory.markSeen();
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer(
        (_) async => [
          shoppingTestBid(
            id: 'a',
            shopping: shoppingTestView(receptionAddress: null),
          ),
        ],
      );
      when(() => bids.getBidById('a')).thenAnswer(
        (_) async => shoppingTestBid(
          id: 'a',
          shopping: shoppingTestView(items: items),
        ),
      );
    }

    testWidgets('la liste à cocher au-dessus, « Son adresse » et « C est '
        'commandé » dessous, plus « Ajouter » ni « Réserver »', (tester) async {
      given();
      await pump(tester, args: args);
      await pageLoaded(tester);
      expect(find.text('Mettez ces articles dans le panier'), findsOneWidget);
      expect(find.text('0 sur 2'), findsOneWidget);
      expect(find.text('Robe longue plissée'), findsOneWidget);
      expect(find.text('À livrer chez Moussa, à Paris'), findsOneWidget);
      expect(find.text('Son adresse'), findsOneWidget);
      expect(find.text("C'est commandé"), findsOneWidget);
      expect(_selectionBar, findsNothing);
      expect(
        tester.getBottomLeft(panel).dy,
        lessThanOrEqualTo(tester.getTopLeft(_page).dy),
      );
      expect(
        tester.getTopLeft(parcelBar).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(_page).dy),
      );
      for (final part in [panel, parcelBar]) {
        expect(
          find.ancestor(of: part, matching: find.byType(DonyReplayMask)),
          findsOneWidget,
        );
      }
    });

    testWidgets('colis encore en lecture : ni « Ajouter » ni « Réserver » qui '
        'disparaîtraient aussitôt', (tester) async {
      given();
      final reading = Completer<BidModel>();
      when(() => bids.getBidById('a')).thenAnswer((_) => reading.future);
      await pump(tester, args: args);
      await pageLoaded(tester);
      expect(_selectionBar, findsNothing);
      reading.complete(shoppingTestBid(id: 'a'));
      await settle(tester);
      expect(parcelBar, findsOneWidget);
    });

    testWidgets('« Ouvrir » charge la page de l article dans le même écran', (
      tester,
    ) async {
      given();
      await pump(tester, args: args);
      await pageLoaded(tester);
      await tester.tap(find.byKey(const Key('shopping-cart-open-baskets')));
      await settle(tester);
      expect(
        FakeWebViewPlatform.loadedUrls.last,
        Uri.parse('https://www.zara.com/fr/baskets-p2.html'),
      );
      expect(find.byType(WebViewWidget), findsOneWidget);
    });

    testWidgets('tout coché : « Vos 2 articles sont dans le panier », et '
        'c est encore vrai app rouverte', (tester) async {
      given();
      await pump(tester, args: args);
      await pageLoaded(tester);
      await tester.tap(find.byKey(const Key('shopping-cart-check-robe')));
      await settle(tester);
      expect(find.text('1 sur 2'), findsOneWidget);
      expect(find.text('Fait'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shopping-cart-check-baskets')));
      await settle(tester);
      expect(find.text('Vos 2 articles sont dans le panier'), findsOneWidget);
      expect(find.text('Robe longue plissée'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pump(tester, args: args);
      await pageLoaded(tester);
      expect(find.text('Vos 2 articles sont dans le panier'), findsOneWidget);
    });

    testWidgets('clavier refermé puis rouvert : la barre de copie reprend à la '
        'ligne suivante', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (_) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      given();
      await pump(tester, args: args);
      await pageLoaded(tester);
      final current = find.byKey(const Key('shopping-copy-bar-current'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await settle(tester);
      expect(
        find.descendant(of: current, matching: find.text('Moussa Koné')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('shopping-copy-bar-copy')));
      await settle(tester);
      expect(
        find.descendant(of: current, matching: find.text('Moussa Koné')),
        findsNothing,
      );

      tester.view.viewInsets = FakeViewPadding.zero;
      await settle(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await settle(tester);

      expect(current, findsOneWidget);
      expect(
        find.descendant(of: current, matching: find.text('Moussa Koné')),
        findsNothing,
      );
    });

    testWidgets('dernier jour pour commander passé : la barre du site le dit '
        'avant le paiement', (tester) async {
      given();
      when(() => bids.getBidById('a')).thenAnswer(
        (_) async => shoppingTestBid(
          id: 'a',
          shopping: shoppingTestView(
            items: items,
            orderBefore: DateTime(2020, 1, 14),
          ),
        ),
      );
      await pump(tester, args: args);
      await pageLoaded(tester);
      expect(
        find.descendant(
          of: parcelBar,
          matching: find.textContaining('est passée'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('« Son adresse » : chaque ligne à copier, par-dessus le site', (
      tester,
    ) async {
      given();
      await pump(tester, args: args);
      await pageLoaded(tester);
      await tester.tap(find.byKey(const Key('shopping-parcel-bar-address')));
      await settle(tester);
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      verifyNever(() => bids.getCounterpartyContact(any()));
    });

    testWidgets('« C est commandé » enregistré : retour à l écran d où le site '
        'a été ouvert, qui sait que c est fait ; « Pas encore » : on reste', (
      tester,
    ) async {
      given();
      final orders = _MockShoppingRepository();
      when(() => orders.addOrder(any(), any())).thenAnswer(
        (_) async => shoppingTestBid(
          id: 'a',
          shopping: shoppingTestView(orders: [shoppingTestOrder()]),
        ),
      );
      getIt.registerFactory<ShoppingOrderCubit>(
        () => ShoppingOrderCubit(orders),
      );
      final router = await pump(tester, args: args);
      await pageLoaded(tester);
      await tester.tap(ordered);
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-order-not-yet')));
      await settle(tester);
      expect(parcelBar, findsOneWidget);
      expect(tester.widget<DonyButton>(ordered).onPressed, isNotNull);

      await tester.tap(ordered);
      await settle(tester);
      await tester.tap(find.byKey(const Key('shopping-order-save')));
      await settle(tester);
      await settle(tester);
      verify(() => orders.addOrder('a', any())).called(1);
      expect(find.byType(WebViewWidget), findsNothing);
      expect(router.canPop(), isFalse);
    });

    testWidgets('« Commander chez » un colis qui n attend plus sa commande : '
        'ni liste ni barre du colis', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) async => const []);
      await pump(tester, args: args);
      await pageLoaded(tester);
      expect(panel, findsNothing);
      expect(parcelBar, findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360×640 ${locale.languageCode} : liste repliée, la page '
          'garde 45 % ; dépliée, un tiers ; boutons à leur taille', (
        tester,
      ) async {
        given();
        await pump(
          tester,
          args: args,
          locale: locale,
          size: const Size(360, 640),
          pixelRatio: 1,
        );
        await pageLoaded(tester);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(_page).height,
          greaterThanOrEqualTo(640 / 3),
          reason: 'dépliée',
        );
        await tester.tap(find.byKey(const Key('shopping-cart-panel-toggle')));
        await settle(tester);
        expect(
          tester.getSize(_page).height,
          greaterThanOrEqualTo(640 * 0.45),
          reason: 'repliée',
        );
        expectDonyButtonLabelsFit(tester, parcelBar);
      });
    }
  });

  group('sélection', () {
    final bar = find.byKey(const Key('shopping-selection-bar'));
    final add = find.byKey(const Key('shopping-selection-add'));
    const product = 'https://www.zara.com/fr/fr/robe-midi-p1.html?v1=2';

    String envelope(String page) => jsonEncode({
      'v': 1,
      'blocked': false,
      'page': page,
      'ld': [
        {
          '@type': 'Product',
          'name': 'Robe midi satinée',
          'offers': {'price': '39.95', 'priceCurrency': 'EUR'},
        },
      ],
      'meta': <String, String>{},
      'canonical': null,
    });

    testWidgets('drapeau éteint : pas de barre de sélection', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(bar, findsNothing);
    });

    testWidgets('drapeau allumé : barre en bas, sous la page, et aucun '
        'script tant que personne ne la touche', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
      await pageLoaded(tester);

      expect(bar, findsOneWidget);
      expect(
        tester.getTopLeft(bar).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(WebViewWidget)).dy,
        ),
      );
      expect(
        tester.getBottomLeft(bar).dy,
        tester.getBottomLeft(find.byType(Scaffold)).dy,
      );
      expect(FakeWebViewPlatform.scripts, isEmpty);
      expect(FakeWebViewPlatform.channels, isEmpty);
    });

    testWidgets('tap sur une fiche produit : le script constant, une seule '
        'fois, et l article entre dans la sélection', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.currentUrl = product;
      FakeWebViewPlatform.scriptResult = envelope(
        'https://www.zara.com/fr/fr/robe-midi-p1.html',
      );

      await tester.tap(add);
      await settle(tester);

      expect(FakeWebViewPlatform.scripts, [kShoppingProductReaderScript]);
      expect(FakeWebViewPlatform.channels, isEmpty);
      final item = ShoppingSelectionStore.items.single;
      expect(item.merchantKey, 'zara');
      expect(item.merchantName, 'Zara');
      expect(item.name, 'Robe midi satinée');
      // La feuille de précisions s'ouvre : son titre confirme l'ajout.
      expect(find.text('Ajouté à votre liste'), findsOneWidget);
      expect(
        emitted(AnalyticsEvents.shoppingSelectionItemAdded).single['merchant'],
        'zara',
      );
    });

    testWidgets('page affichée = panier : barre grisée sans indice, le tap '
        'ne lance aucun script', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/fr/shop/cart';
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://www.zara.com/fr/fr/shop/cart'),
      );
      await settle(tester);
      expect(find.byKey(const Key('shopping-selection-hint')), findsNothing);

      await tester.tap(add);
      await settle(tester);

      expect(FakeWebViewPlatform.scripts, isEmpty);
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(emitted(AnalyticsEvents.shoppingSelectionReadFailed).single, {
        'merchant': 'zara',
        'reason': 'blockedPage',
      });
    });

    // Recette du 15/12 (E1) : la page de résultats ajoutait « Moteur de
    // recherche | ZARA France », sans prix.
    testWidgets('page de résultats de recherche : barre grisée, le tap '
        'n\'ajoute rien et demande la fiche d\'un article', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      await pageLoaded(tester);
      const search =
          'https://www.zara.com/fr/fr/search?searchTerm=robe%20noire'
          '&section=WOMAN';
      FakeWebViewPlatform.currentUrl = search;
      FakeWebViewPlatform.title = 'Moteur de recherche | ZARA France';
      FakeWebViewPlatform.onUrlChange!(const UrlChange(url: search));
      await settle(tester);
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: add, matching: find.byType(Opacity)).first,
      );
      expect(opacity.opacity, 0.5);

      await tester.tap(add);
      await settle(tester);

      expect(FakeWebViewPlatform.scripts, isEmpty);
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(
        find.text("Ouvrez la fiche d'un article pour l'ajouter."),
        findsOneWidget,
      );
      expect(find.text('Ajouté à votre liste'), findsNothing);
      expect(emitted(AnalyticsEvents.shoppingSelectionReadFailed).single, {
        'merchant': 'zara',
        'reason': 'listingPage',
      });
    });

    testWidgets('le sac ouvre « Ma liste » sur la boutique du site', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      ShoppingSelectionStore.add(
        ShoppingSelectionItem(
          localId: 'z1',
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
        ),
      );
      await pump(tester);
      await pageLoaded(tester);

      await tester.tap(find.byKey(const Key('shopping-selection-open')));
      await settle(tester);

      expect(find.text('Ma liste'), findsOneWidget);
      expect(
        find.byKey(const Key('shopping-selection-item-z1')),
        findsOneWidget,
      );
      expect(emitted(AnalyticsEvents.shoppingSelectionOpened).single, {
        'count': 1,
        'merchants': 1,
      });
    });

    testWidgets('autre site : la boutique est l hôte affiché, jamais mesuré', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester, args: _otherArgs);
      FakeWebViewPlatform.currentUrl =
          'https://shop.example.com/robe-rouge?token=secret123';
      FakeWebViewPlatform.scriptResult = envelope(
        'https://shop.example.com/robe-rouge',
      );

      await tester.tap(add);
      await settle(tester);

      final item = ShoppingSelectionStore.items.single;
      expect(item.merchantKey, 'shop.example.com');
      expect(item.merchantCode, isNull);
      expect(item.merchantName, 'shop.example.com');
      expect(item.productUrl, Uri.parse('https://shop.example.com/robe-rouge'));
      expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded).single, {
        'source': 'page',
        'variant': false,
        'with_price': true,
        'with_image': false,
        'count': 1,
      });
    });
  });

  testWidgets('mesure d ouverture : le code seulement', (tester) async {
    await pump(tester);
    expect(emitted(AnalyticsEvents.shoppingSiteOpened).single, {
      'merchant': 'zara',
      'with_parcel': false,
    });
  });

  group('360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : barre, rappel et erreur sans '
          'débordement, bouton à sa taille', (tester) async {
        setShoppingConfig(const ShoppingConfig(enabled: true));
        await pump(
          tester,
          locale: locale,
          size: const Size(360, 640),
          args: ShoppingSiteArgs(
            startUrl: Uri.parse(
              'https://www.boutique-de-vetements-tres-longue.example.com/',
            ),
          ),
        );
        await pageLoaded(tester);
        expect(tester.takeException(), isNull);
        expect(_reminder, findsOneWidget);
        expectDonyButtonLabelsFit(tester, find.byType(ShoppingSelectionBar));

        FakeWebViewPlatform.onWebResourceError!(
          const WebResourceError(
            errorCode: -2,
            description: 'x',
            isForMainFrame: true,
          ),
        );
        await settle(tester);
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, _error);
        // Lien sur une ligne, entier : sa largeur naturelle tient dans la
        // place reçue (sans retour à la ligne, un texte trop long serait
        // coupé, pas replié).
        final link = tester.renderObject<RenderParagraph>(
          find.descendant(of: _openInBrowser, matching: find.byType(RichText)),
        );
        expect(
          link.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(link.size.width + 0.5),
        );

        await tester.tap(_reminderClose);
        await settle(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('alerte avant de payer sans voyageur', () {
    final guard = find.text('Attendez avant de payer');

    /// Le site passe à la page de paiement sans recharger la page.
    Future<void> toCheckout(
      WidgetTester tester, {
      String url = 'https://www.zara.com/fr/checkout',
    }) async {
      FakeWebViewPlatform.onUrlChange!(UrlChange(url: url));
      await settle(tester);
    }

    Future<void> toArticle(WidgetTester tester) async {
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://www.zara.com/fr/robe-p1.html'),
      );
      await settle(tester);
    }

    BidModel parcel({bool address = false}) => shoppingTestBid(
      id: 'a',
      shopping: address
          ? shoppingTestView()
          : shoppingTestView(receptionAddress: null),
    );

    void acceptedAtZara() {
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) async => [parcel()]);
      when(
        () => bids.getBidById('a'),
      ).thenAnswer((_) async => parcel(address: true));
    }

    setUp(() => setShoppingConfig(const ShoppingConfig(enabled: true)));

    testWidgets('aucun colis accepté : la feuille s’ouvre, mesurée une fois', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(guard, findsNothing);
      await toCheckout(tester);
      expect(guard, findsOneWidget);
      expect(emitted(AnalyticsEvents.shoppingPayGuardShown), [
        {'merchant': 'zara'},
      ]);
    });

    testWidgets('colis Zara accepté : rien chez Zara, la feuille chez Amazon', (
      tester,
    ) async {
      acceptedAtZara();
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester);
      expect(guard, findsNothing);

      await pump(
        tester,
        args: ShoppingSiteArgs(
          merchantCode: 'amazon',
          startUrl: Uri.parse('https://www.amazon.fr/'),
        ),
      );
      await toCheckout(tester, url: 'https://www.amazon.fr/gp/buy/spc');
      expect(guard, findsOneWidget);
    });

    testWidgets('site ouvert par « Commander chez » : rien', (tester) async {
      await pump(
        tester,
        args: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'a',
        ),
      );
      await pageLoaded(tester);
      await toCheckout(tester);
      expect(guard, findsNothing);
    });

    testWidgets('colis encore en lecture : la feuille attend la réponse', (
      tester,
    ) async {
      final listed = Completer<List<BidModel>>();
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) => listed.future);
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester);
      expect(guard, findsNothing);
      listed.complete(const []);
      await settle(tester);
      expect(guard, findsOneWidget);
    });

    testWidgets('« Payer sans Yadony » : elle ne revient pas pendant cette '
        'visite', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester);
      await tester.tap(find.byKey(const Key('shopping-pay-guard-pay')));
      await settle(tester);
      expect(guard, findsNothing);
      expect(
        emitted(AnalyticsEvents.shoppingPayGuardChoice).single['choice'],
        'pay_anyway',
      );
      await toArticle(tester);
      await toCheckout(tester);
      expect(guard, findsNothing);
    });

    testWidgets('page de la banque (3-D Secure) : jamais, la validation '
        'n’est pas coupée', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester, url: 'https://secure.banque.fr/payment/3ds');
      expect(guard, findsNothing);
      // L'alerte n'a pas été consommée : la vraie caisse prévient.
      await toCheckout(tester);
      expect(guard, findsOneWidget);
    });

    testWidgets('un autre écran est devant : rien, et l’alerte reste '
        'disponible', (tester) async {
      final router = await pump(tester);
      await pageLoaded(tester);
      unawaited(router.push<Object?>(kShoppingTripsRoute));
      await settle(tester);
      await toCheckout(tester);
      expect(guard, findsNothing);
      router.pop();
      await settle(tester);
      await toArticle(tester);
      await toCheckout(tester);
      expect(guard, findsOneWidget);
    });

    testWidgets('compte hors du drapeau : rien', (tester) async {
      setShoppingAccountFlag(false);
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester);
      expect(guard, findsNothing);
    });

    testWidgets('« Trouver un voyageur » : les voyageurs, avec les articles '
        'de la boutique', (tester) async {
      ShoppingSelectionStore.add(article('a'));
      ShoppingSelectionStore.add(
        article('b', merchant: 'amazon', url: 'https://www.amazon.fr/dp/B1'),
      );
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester);
      await tester.tap(find.text('Trouver un voyageur'));
      await settle(tester);
      expect(find.text('voyageurs'), findsOneWidget);
      final draft = (searchExtra! as ShoppingTripsArgs).draft;
      expect(draft.items.map((i) => i.localId), ['a']);
      expect(
        emitted(AnalyticsEvents.shoppingFindTravelerTapped).single['surface'],
        'pay_guard',
      );
    });

    testWidgets('liste vide : « Faire ma liste » ramène à l’entrée de la '
        'boutique', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      await toCheckout(tester);
      FakeWebViewPlatform.loadedUrls.clear();
      await tester.tap(find.text('Faire ma liste'));
      await settle(tester);
      expect(guard, findsNothing);
      expect(FakeWebViewPlatform.loadedUrls, [_zaraArgs.startUrl]);
    });
  });

  group('hauteur de la page à 360×640', () {
    // Les étapes et « Réserver » toujours visible (Shopping en 3 étapes,
    // lot 1) prennent de la place à la page : elle garde au moins 45 % de
    // l'écran, carte du colis repliée.
    const minPage = 640 * 0.45;

    /// Colis accepté à commander : liste sans adresse, fiche avec.
    void oneParcel() {
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer(
        (_) async => [
          shoppingTestBid(
            id: 'a',
            shopping: shoppingTestView(receptionAddress: null),
          ),
        ],
      );
      when(
        () => bids.getBidById('a'),
      ).thenAnswer((_) async => shoppingTestBid(id: 'a'));
    }

    Future<double> pageHeight(WidgetTester tester) async {
      await pump(tester, size: const Size(360, 640), pixelRatio: 1);
      await pageLoaded(tester);
      expect(tester.takeException(), isNull);
      return tester.getSize(_page).height;
    }

    // Avant le lot 2c (même mesure, commit eeec8db72) : état 1 271 dp avec
    // le rappel déplié (295 replié), état 2 99 dp carte dépliée (385
    // repliée), clavier ouvert (280 dp) 223 dp.
    testWidgets('page keeps at least 45 % of 360x640 in states 1 and 2', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      memory.markSeen();

      final state1 = await pageHeight(tester);
      expect(state1, greaterThanOrEqualTo(minPage), reason: 'état 1 : $state1');

      oneParcel();
      final state2 = await pageHeight(tester);
      expect(find.text('Livrer chez Moussa'), findsOneWidget);
      expect(state2, greaterThanOrEqualTo(minPage), reason: 'état 2 : $state2');
    });

    testWidgets('first visit : the reminder costs its height once', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final withReminder = await pageHeight(tester);
      expect(_reminder, findsOneWidget);
      final seen = await pageHeight(tester);
      expect(_reminder, findsNothing);
      expect(
        withReminder,
        greaterThanOrEqualTo(minPage),
        reason: 'état 1, rappel affiché : $withReminder',
      );
      expect(seen, greaterThan(withReminder));
    });

    testWidgets('voyageur choisi rappelé : la page garde 45 %, rappel de '
        'paiement compris', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final now = DateTime.now().toUtc();
      ShoppingTripChoiceStore.choose(
        ShoppingTripChoice(
          tripId: 'moussa',
          travelerName: 'Moussa D.',
          departureDate: DateTime(now.year, now.month, now.day + 20),
          destination: abidjan,
          orderBefore: {'zara': DateTime(now.year, now.month, now.day + 5)},
        ),
      );
      final first = await pageHeight(tester);
      expect(_reminder, findsOneWidget);
      expect(first, greaterThanOrEqualTo(minPage), reason: 'rappel : $first');
      final next = await pageHeight(tester);
      expect(next, greaterThanOrEqualTo(minPage), reason: 'ensuite : $next');
    });

    testWidgets('keyboard open shows the copy bar, never the bar nor the '
        'card', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      memory.markSeen();
      oneParcel();
      await pageHeight(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await settle(tester);

      expect(find.byType(ShoppingCopyBar), findsOneWidget);
      expect(_selectionBar, findsNothing);
      expect(find.byKey(const Key('shopping-site-card')), findsNothing);
      expect(tester.takeException(), isNull);
      final keyboard = tester.getSize(_page).height;
      // 640 - 280 de clavier - barre du haut - barre de copie : rien d'autre.
      // La barre a deux rangées depuis le lot 5 (la ligne à copier et sa
      // valeur) : le champ du marchand et son libellé restent visibles.
      expect(keyboard, greaterThanOrEqualTo(190), reason: '$keyboard');
    });
  });
}
