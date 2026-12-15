import 'dart:async';
import 'dart:convert';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_card_refused_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_copy_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_find_traveler_button.dart';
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
import 'package:mocktail/mocktail.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/fake_web_view_platform.dart';
import '../../../helpers/recording_url_launcher.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRepository extends Mock implements IShoppingMerchantsRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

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
final _reminderToggle = find.byKey(const Key('shopping-site-reminder-toggle'));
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

  /// Carte du bas créée par l'écran (dernière instance).
  ShoppingSiteCardCubit? cardCubit;

  /// `extra` reçu par la recherche des trajets (« Trouver un voyageur »).
  Object? searchExtra;

  setUpAll(() async {
    WebViewPlatform.instance = FakeWebViewPlatform();
    await loadAppFonts();
  });

  setUp(() async {
    FakeWebViewPlatform.reset();
    DonySnackbar.clearDedup();
    ShoppingCartDraftStore.clear();
    ShoppingSelectionStore.clear();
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
      ..registerFactory<ShoppingSelectionCubit>(
        () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
      );
  });

  tearDown(() async {
    ShoppingCartDraftStore.clear();
    ShoppingSelectionStore.clear();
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
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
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
          path: kShoppingFindTravelerRoute,
          builder: (_, state) {
            searchExtra = state.extra;
            return const Text('recherche');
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

  List<Map<String, Object>> emitted(String event) => verify(
    () =>
        analytics.logEvent(event, properties: captureAny(named: 'properties')),
  ).captured.cast<Map<String, Object>>();

  group('barre du haut', () {
    testWidgets('boutique connue : son nom, et l hôte de la page', (
      tester,
    ) async {
      await pump(tester);
      await pageLoaded(tester);

      expect(find.text('Zara'), findsOneWidget);
      expect(find.text('zara.com dans Yadony'), findsOneWidget);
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
      expect(find.text('shop.example.com dans Yadony'), findsOneWidget);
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
      // Le début seul ne change rien : la page affichée n'a pas changé.
      expect(find.text('zara.com dans Yadony'), findsOneWidget);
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
        FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/panier';
        // Lien touché (ouvert par une autre appli, téléchargement non
        // affichable) : la page commence puis s'abandonne, sans fin.
        FakeWebViewPlatform.onPageStarted!('https://autre.example/offre');
        await settle(tester);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        abandon(code);
        await settle(tester);

        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(_error, findsNothing);
        expect(find.text('zara.com dans Yadony'), findsOneWidget);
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
    testWidgets('déplié par défaut, replié d un geste, gardé en changeant '
        'de page', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      expect(find.text(_reminderFr), findsOneWidget);

      await tester.tap(_reminderToggle);
      await settle(tester);
      expect(find.text(_reminderFr), findsNothing);
      expect(find.text('Vous payez Zara directement'), findsOneWidget);

      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/caisse');
      await pageLoaded(tester);
      expect(find.text(_reminderFr), findsNothing);

      await tester.tap(_reminderToggle);
      await settle(tester);
      expect(find.text(_reminderFr), findsOneWidget);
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
  });

  group('trouver un voyageur', () {
    final findTraveler = find.byKey(const Key('shopping-find-traveler'));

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

    testWidgets('sous la page : garde les articles de la boutique, ne lit '
        'plus l adresse de la page, ouvre la recherche en avion', (
      tester,
    ) async {
      ShoppingSelectionStore.add(item('z1'));
      ShoppingSelectionStore.add(item('o1', key: 'shop.example.com'));
      await pump(tester);
      await pageLoaded(tester);
      expect(find.text('Trouver un voyageur'), findsOneWidget);
      // Sous la page, jamais par-dessus.
      expect(
        tester.getTopLeft(findTraveler).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(WebViewWidget)).dy,
        ),
      );

      FakeWebViewPlatform.currentUrl =
          'https://www.zara.com/fr/panier?session=secret';
      await tester.tap(findTraveler);
      await settle(tester);

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.items.map((i) => i.localId), ['z1']);
      expect(find.text('recherche'), findsOneWidget);
      expect(
        (searchExtra! as HomeSearchFilters).transportMode,
        TransportMode.plane,
      );
    });

    testWidgets('aucune adresse dans les mesures', (tester) async {
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.currentUrl =
          'https://www.zara.com/fr/panier?session=secret';
      await tester.tap(findTraveler);
      await settle(tester);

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
      expect(captured[index + 1], {'merchant': 'zara', 'items': 0});
      final all = captured.map((value) => '$value').join('|');
      for (final leak in ['http', 'zara.com', 'panier', 'secret']) {
        expect(all, isNot(contains(leak)), reason: all);
      }
    });

    testWidgets('autre site : la boutique est l hôte affiché, ni code ni nom '
        'dans le brouillon', (tester) async {
      ShoppingSelectionStore.add(item('o1', key: 'shop.example.com'));
      await pump(tester, args: _otherArgs);
      await tester.tap(findTraveler);
      await settle(tester);

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantKey, 'shop.example.com');
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(draft.items, hasLength(1));
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'items': 1,
      });
    });
  });

  group('carte du bas', () {
    final card = find.byKey(const Key('shopping-site-card'));
    final findTraveler = find.byKey(const Key('shopping-find-traveler'));

    /// Colis de la liste (sans adresse) et sa fiche relue (avec adresse).
    BidModel listed(String id, {String traveler = 'Moussa Koné'}) =>
        shoppingTestBid(
          id: id,
          travelerName: traveler,
          shopping: shoppingTestView(receptionAddress: null),
        );
    BidModel detailed(String id, {String traveler = 'Moussa Koné'}) =>
        shoppingTestBid(id: id, travelerName: traveler);

    testWidgets('drapeau éteint : état 1, aucun colis lu', (tester) async {
      await pump(tester);
      await pageLoaded(tester);

      expect(find.text('Avant de payer, trouvez un voyageur'), findsOneWidget);
      expect(findTraveler, findsOneWidget);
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
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      expect(findTraveler, findsNothing);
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

      expect(find.text('Avant de payer, trouvez un voyageur'), findsOneWidget);
      expect(findTraveler, findsOneWidget);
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

      expect(find.text('Livrer chez Awa'), findsOneWidget);
      verifyNever(() => bids.getBidById('a'));
      expect(emitted(AnalyticsEvents.shoppingSiteOpened).single, {
        'merchant': 'zara',
        'with_parcel': true,
      });
    });

    testWidgets('no bar in state 1 : clavier ouvert, la carte et la barre de '
        'sélection s effacent, aucune barre de copie, la page garde toute la '
        'place ; clavier fermé : elles reviennent', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final bar = find.byType(ShoppingSelectionBar);
      await pump(tester);
      await pageLoaded(tester);
      expect(card, findsOneWidget);
      expect(bar, findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await settle(tester);
      expect(card, findsNothing);
      expect(bar, findsNothing);
      expect(_reminder, findsNothing);
      expect(find.byType(ShoppingCopyBar), findsNothing);
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await settle(tester);
      expect(card, findsOneWidget);
      expect(bar, findsOneWidget);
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
        await tester.tap(phone);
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

    testWidgets('drapeau allumé : barre sous le rappel, au-dessus de la '
        'page, et aucun script tant que personne ne la touche', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      FakeWebViewPlatform.onPageStarted!('https://www.zara.com/fr/');
      await pageLoaded(tester);

      expect(bar, findsOneWidget);
      expect(
        tester.getTopLeft(bar).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(_reminder).dy),
      );
      expect(
        tester.getBottomLeft(bar).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(WebViewWidget)).dy),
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
      expect(find.text('Ajouté à votre sélection'), findsOneWidget);
      expect(
        emitted(AnalyticsEvents.shoppingSelectionItemAdded).single['merchant'],
        'zara',
      );
    });

    testWidgets('page affichée = panier : barre grisée avec l indice, le tap '
        'ne lance aucun script', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await pump(tester);
      await pageLoaded(tester);
      FakeWebViewPlatform.currentUrl = 'https://www.zara.com/fr/fr/shop/cart';
      FakeWebViewPlatform.onUrlChange!(
        const UrlChange(url: 'https://www.zara.com/fr/fr/shop/cart'),
      );
      await settle(tester);
      expect(find.byKey(const Key('shopping-selection-hint')), findsOneWidget);

      await tester.tap(add);
      await settle(tester);

      expect(FakeWebViewPlatform.scripts, isEmpty);
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(emitted(AnalyticsEvents.shoppingSelectionReadFailed).single, {
        'merchant': 'zara',
        'reason': 'blockedPage',
      });
    });

    testWidgets('le sac ouvre « Ma sélection » sur la boutique du site', (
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

      expect(find.text('Ma sélection'), findsOneWidget);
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
        expectDonyButtonLabelsFit(
          tester,
          find.byType(ShoppingFindTravelerButton),
        );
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

        await tester.tap(_reminderToggle);
        await settle(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
