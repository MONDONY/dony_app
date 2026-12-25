import 'dart:async';

import 'package:dony/app/router.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/matching/bloc/trip_mobile_money_networks_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_departures_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_home_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_ongoing_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_card_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_trips_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_address_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_home_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_reserve_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_site_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_trips_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../helpers/fake_web_view_platform.dart';
import '../helpers/shopping_departures_test_helpers.dart';
import '../helpers/shopping_fiche_test_helpers.dart';
import '../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRepository extends Mock implements IShoppingMerchantsRepository {}

class _MockBidRepository extends Mock implements BidRepository {}

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _MockNegotiationRepository extends Mock
    implements BidNegotiationRepository {}

AnnouncementModel _trip() => AnnouncementModel(
  id: 'trip-1',
  travelerId: 't-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 30),
  availableKg: 10,
  totalKg: 20,
  pricePerKg: 8,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

ShoppingProposalArgs _proposalArgs() => ShoppingProposalArgs(
  draft: ShoppingCartDraft(
    merchantKey: 'zara',
    merchantCode: 'zara',
    merchantName: 'Zara',
    createdAt: DateTime(2026, 12, 15),
  ),
  trip: _trip(),
  deliveryDate: DateTime(2026, 12, 22),
);

/// Partie Shopping : la vitrine `/shopping` et le site du marchand
/// `/shopping/site` (WebView, jouée par la fausse plateforme). Tout reste
/// fermé tant que le drapeau est éteint.
void main() {
  // PosthogObserver (observers du routeur) lit WidgetsBinding.instance.
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => WebViewPlatform.instance = FakeWebViewPlatform());

  test('chemins des routes', () {
    expect(kShoppingHomeRoute, '/shopping');
    expect(kShoppingSiteRoute, '/shopping/site');
    expect(kShoppingTripsRoute, '/shopping/voyageurs');
    expect(kShoppingProposalRoute, '/shopping/proposer');
    expect(buildShoppingRoutes().map((r) => r.path), [
      kShoppingSiteRoute,
      kShoppingTripsRoute,
      kShoppingProposalRoute,
      kShoppingAddressRoute,
      kShoppingHomeRoute,
    ]);
    expect(shoppingAddressLocation('b-1'), '/shopping/adresse/b-1');
    for (final route in buildShoppingRoutes()) {
      expect(route.name, route.path, reason: route.path);
    }
  });

  test('/shopping, /shopping/site, /shopping/voyageurs et /shopping/proposer '
      'sont résolues par leurs routes', () {
    for (final path in [
      kShoppingHomeRoute,
      kShoppingSiteRoute,
      kShoppingTripsRoute,
      kShoppingProposalRoute,
    ]) {
      final match = appRouter.configuration.findMatch(Uri.parse(path));
      expect((match.matches.last.route as GoRoute).path, path);
    }
  });

  test('ShoppingTripsArgs : ni nom ni adresse dans toString', () {
    final args = ShoppingTripsArgs(
      draft: ShoppingCartDraft(
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara Secret',
        createdAt: DateTime(2026, 12, 15),
      ),
    );
    expect(args.toString(), contains('zara'));
    expect(args.toString(), isNot(contains('Secret')));
  });

  test('ShoppingProposalArgs : ni nom ni adresse dans toString', () {
    final args = ShoppingProposalArgs(
      draft: ShoppingCartDraft(
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara Secret',
        createdAt: DateTime(2026, 12, 15),
      ),
      trip: _trip(),
      deliveryDate: DateTime(2026, 12, 22),
    );
    expect(args.toString(), contains('trip-1'));
    expect(args.toString(), isNot(contains('Secret')));
    expect(args.toString(), isNot(contains('Paris')));
  });

  test('ShoppingSiteArgs : égalité, et jamais l URL dans toString', () {
    final a = ShoppingSiteArgs(
      merchantCode: 'zara',
      startUrl: Uri.parse('https://www.zara.com/fr/?token=secret'),
      bidId: 'b-1',
    );
    final b = ShoppingSiteArgs(
      merchantCode: 'zara',
      startUrl: Uri.parse('https://www.zara.com/fr/?token=secret'),
      bidId: 'b-1',
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(ShoppingSiteArgs(startUrl: Uri.parse('https://www.zara.com/fr/'))),
    );
    expect(a.toString(), isNot(contains('zara.com')));
    expect(a.toString(), isNot(contains('secret')));
  });

  group('shoppingSiteRouteOpen', () {
    tearDown(resetShoppingFlagForTest);

    final fromVitrine = ShoppingSiteArgs(
      startUrl: Uri.parse('https://www.zara.com/'),
    );
    final forParcel = ShoppingSiteArgs(
      startUrl: Uri.parse('https://www.zara.com/'),
      bidId: 'bid-1',
    );

    for (final (back, account, vitrine, parcel) in [
      (true, true, true, true),
      (true, false, false, true),
      (false, true, false, false),
      (false, false, false, false),
    ]) {
      test('back=$back, compte=$account : vitrine $vitrine, colis $parcel', () {
        setShoppingConfig(ShoppingConfig(enabled: back));
        setShoppingAccountFlag(account);

        expect(shoppingSiteRouteOpen(fromVitrine), vitrine);
        // Sans `extra` (restauration, lien) : point d'entrée.
        expect(shoppingSiteRouteOpen(null), vitrine);
        expect(shoppingSiteRouteOpen(forParcel), parcel);
      });
    }
  });

  group('navigation', () {
    late List<String> visited;

    late _MockBidRepository bidRepository;

    setUp(() async {
      visited = [];
      FakeWebViewPlatform.reset();
      // Compte de la liste du drapeau PostHog `shopping-achat-en-ligne` :
      // seul l'interrupteur du back décide, sauf dans le groupe « compte
      // hors de la liste ».
      setShoppingAccountFlag(true);
      await getIt.reset();
      final analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      final repository = _MockRepository();
      when(
        repository.merchants,
      ).thenAnswer((_) async => kEmbeddedShoppingMerchants);
      final shopping = _MockShoppingRepository();
      when(
        () => shopping.shoppingTrips(
          merchantCodes: any(named: 'merchantCodes'),
          deliveryDate: any(named: 'deliveryDate'),
          arrivalCountry: any(named: 'arrivalCountry'),
          page: any(named: 'page'),
        ),
      ).thenAnswer(
        (_) async => ShoppingTripsPage(
          deliveryDate: DateTime(2026, 12, 22),
          deliveryDateMin: DateTime(2026, 12, 18),
          deliveryDateMax: DateTime(2026, 12, 22),
          earliestDeparture: DateTime(2026, 12, 24),
          slowDelivery: false,
        ),
      );
      final auth = _MockAuthRepository();
      when(auth.getProfile).thenThrow(Exception('hors ligne'));
      final bids = bidRepository = _MockBidRepository();
      when(
        () => bids.getMyBidsFiltered(statuses: any(named: 'statuses')),
      ).thenAnswer((_) async => const []);
      when(
        () => bids.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          includeNegotiating: any(named: 'includeNegotiating'),
          maxPages: any(named: 'maxPages'),
        ),
      ).thenAnswer((_) async => const []);
      getIt
        // « En cours » de la vitrine.
        ..registerFactory<ShoppingOngoingCubit>(
          () =>
              ShoppingOngoingCubit(bids, analytics, hasRealSession: () => true),
        )
        ..registerFactory<ShoppingMerchantsCubit>(
          () => ShoppingMerchantsCubit(repository),
        )
        ..registerFactory<ShoppingDeparturesCubit>(
          () => SeededDeparturesCubit(_MockShoppingRepository(), analytics),
        )
        ..registerFactory<ShoppingHomeCubit>(() => ShoppingHomeCubit(analytics))
        ..registerFactory<ShoppingSiteCubit>(
          () => ShoppingSiteCubit(analytics, ShoppingSiteBannerMemory()),
        )
        ..registerFactory<ShoppingSiteCardCubit>(
          () => ShoppingSiteCardCubit(
            bids,
            analytics,
            hasRealSession: () => true,
          ),
        )
        // Drapeau allumé : la barre « Ajouter » lit ce cubit.
        ..registerFactory<ShoppingSelectionCubit>(
          () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
        )
        // « Choisir un voyageur » : aucun trajet, pays du profil.
        ..registerFactory<ShoppingTripsCubit>(
          () => ShoppingTripsCubit(shopping, auth, analytics),
        )
        // « Réserver » : rien n'est envoyé dans ces tests.
        ..registerSingleton<AnalyticsService>(analytics)
        ..registerFactory<TripMobileMoneyNetworksCubit>(
          () => TripMobileMoneyNetworksCubit(_MockAnnouncementRepository()),
        )
        ..registerFactory<ShoppingProposalCubit>(
          () => ShoppingProposalCubit(
            _MockNegotiationRepository(),
            shopping,
            analytics,
          ),
        );
    });

    tearDown(() async {
      resetShoppingFlagForTest();
      await getIt.reset();
    });

    Future<GoRouter> pump(WidgetTester tester, String location) async {
      final router = GoRouter(
        initialLocation: '/host',
        routes: [
          GoRoute(path: '/host', builder: (_, _) => const SizedBox()),
          GoRoute(
            path: '/home',
            builder: (_, _) {
              visited.add('/home');
              return const Text('home');
            },
          ),
          ...buildShoppingRoutes(),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    /// Le site affiche un indicateur de chargement qui tourne tant que la
    /// page n'a pas fini : `pumpAndSettle` n'en verrait jamais la fin.
    Future<void> settleSite(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('drapeau éteint : /shopping renvoie à l accueil', (
      tester,
    ) async {
      final router = await pump(tester, '/host');
      router.go(kShoppingHomeRoute);
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingHomeScreen), findsNothing);
      expect(visited, ['/home']);
    });

    testWidgets('drapeau éteint : /shopping/site renvoie aussi à l accueil', (
      tester,
    ) async {
      final router = await pump(tester, '/host');
      router.go(
        kShoppingSiteRoute,
        extra: ShoppingSiteArgs(startUrl: Uri.parse('https://www.zara.com/')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingSiteScreen), findsNothing);
      expect(FakeWebViewPlatform.loadedUrls, isEmpty);
      expect(visited, ['/home']);
    });

    testWidgets('drapeau allumé : /shopping ouvre la vitrine', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(kShoppingHomeRoute);
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingHomeScreen), findsOneWidget);
    });

    testWidgets('drapeau allumé : la vitrine reprend la sélection, cubits '
        'lus dans GetIt', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      ShoppingSelectionStore.clear();
      addTearDown(ShoppingSelectionStore.clear);
      ShoppingSelectionStore.add(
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
      final router = await pump(tester, '/host');
      // Comme depuis la tuile de l'accueil : la vitrine est poussée.
      unawaited(router.push(kShoppingHomeRoute));
      await tester.pumpAndSettle();
      expect(find.text('En cours'), findsOneWidget);

      final resume = find.byKey(const Key('shopping-ongoing-resume-zara'));
      await tester.ensureVisible(resume);
      await tester.tap(resume);
      await settleSite(tester);

      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        isNot(contains('zara')),
      );
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('En cours'), findsOneWidget);

      // Le retour est vu : le bouton sert encore.
      await tester.ensureVisible(resume);
      await tester.tap(resume);
      await settleSite(tester);
      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
    });

    testWidgets('/shopping/site sans ShoppingSiteArgs : retour à la vitrine', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(kShoppingSiteRoute);
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingSiteScreen), findsNothing);
      expect(find.byType(ShoppingHomeScreen), findsOneWidget);
    });

    testWidgets('/shopping/site avec ShoppingSiteArgs : site du marchand au '
        'nom de la boutique, jamais l URL', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(
        kShoppingSiteRoute,
        extra: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/?session=abc'),
        ),
      );
      await settleSite(tester);

      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
      expect(find.text('Zara'), findsOneWidget);
      expect(find.textContaining('session'), findsNothing);
      // L'adresse arrive en `extra`, jamais dans l'adresse de la route.
      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        kShoppingSiteRoute,
      );
      expect(FakeWebViewPlatform.loadedUrls, [
        Uri.parse('https://www.zara.com/fr/?session=abc'),
      ]);
    });

    testWidgets('switching shop replaces /shopping/site : same depth, new '
        'shop, selection kept', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      ShoppingSelectionStore.clear();
      addTearDown(ShoppingSelectionStore.clear);
      ShoppingSelectionStore.add(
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
      final router = await pump(tester, '/host');
      router.go(kShoppingHomeRoute);
      await tester.pumpAndSettle();
      unawaited(
        router.push(
          kShoppingSiteRoute,
          extra: ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
          ),
        ),
      );
      await settleSite(tester);
      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
      int depth() => router.routerDelegate.currentConfiguration.matches.length;
      final before = depth();

      await tester.tap(find.byKey(const Key('shopping-selection-open')));
      await settleSite(tester);
      await tester.ensureVisible(
        find.byKey(const Key('shopping-selection-switch-shein')),
      );
      await tester.tap(
        find.byKey(const Key('shopping-selection-switch-shein')),
      );
      await settleSite(tester);

      expect(find.byType(ShoppingSiteScreen), findsOneWidget);
      expect(
        tester
            .widget<ShoppingSiteScreen>(find.byType(ShoppingSiteScreen))
            .args
            .merchantCode,
        'shein',
      );
      expect(find.text('Ma liste'), findsNothing);
      expect(depth(), before);
      expect(ShoppingSelectionStore.items.map((i) => i.localId), ['z1']);
      expect(FakeWebViewPlatform.loadedUrls.last.host, 'fr.shein.com');

      // Retour du téléphone : la vitrine d'où le premier site est parti.
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(ShoppingSiteScreen), findsNothing);
      expect(find.byType(ShoppingHomeScreen), findsOneWidget);
    });

    testWidgets('/shopping/voyageurs sans brouillon : retour à la vitrine', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(kShoppingTripsRoute);
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingTripsScreen), findsNothing);
      expect(find.byType(ShoppingHomeScreen), findsOneWidget);
    });

    testWidgets('drapeau éteint : /shopping/voyageurs renvoie à l accueil', (
      tester,
    ) async {
      final router = await pump(tester, '/host');
      router.go(
        kShoppingTripsRoute,
        extra: ShoppingTripsArgs(
          draft: ShoppingCartDraft(
            merchantKey: 'zara',
            merchantCode: 'zara',
            createdAt: DateTime(2026, 12, 15),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingTripsScreen), findsNothing);
      expect(visited, ['/home']);
    });

    testWidgets('/shopping/voyageurs avec brouillon : écran des voyageurs, '
        'cubit lu dans GetIt', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(
        kShoppingTripsRoute,
        extra: ShoppingTripsArgs(
          draft: ShoppingCartDraft(
            merchantKey: 'zara',
            merchantCode: 'zara',
            merchantName: 'Zara',
            createdAt: DateTime(2026, 12, 15),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(ShoppingTripsScreen), findsOneWidget);
      expect(find.text('Choisir un voyageur'), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        kShoppingTripsRoute,
      );
    });

    testWidgets('/shopping/proposer sans arguments : retour à la vitrine', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(kShoppingProposalRoute);
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingReserveScreen), findsNothing);
      expect(find.byType(ShoppingHomeScreen), findsOneWidget);
    });

    testWidgets('drapeau éteint : /shopping/proposer renvoie à l accueil', (
      tester,
    ) async {
      final router = await pump(tester, '/host');
      router.go(kShoppingProposalRoute, extra: _proposalArgs());
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingReserveScreen), findsNothing);
      expect(visited, ['/home']);
    });

    testWidgets('/shopping/proposer avec arguments : proposition, cubit lu '
        'dans GetIt', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(kShoppingProposalRoute, extra: _proposalArgs());
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingReserveScreen), findsOneWidget);
      expect(find.text('Réserver ce voyageur'), findsWidgets);
      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        kShoppingProposalRoute,
      );
    });

    group('compte hors de la liste du drapeau PostHog, back allumé', () {
      setUp(() {
        setShoppingConfig(const ShoppingConfig(enabled: true));
        setShoppingAccountFlag(false);
      });

      testWidgets('/shopping renvoie à l accueil', (tester) async {
        final router = await pump(tester, '/host');
        router.go(kShoppingHomeRoute);
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingHomeScreen), findsNothing);
        expect(visited, ['/home']);
      });

      testWidgets('le site ouvert depuis la vitrine renvoie à l accueil', (
        tester,
      ) async {
        final router = await pump(tester, '/host');
        router.go(
          kShoppingSiteRoute,
          extra: ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingSiteScreen), findsNothing);
        expect(FakeWebViewPlatform.loadedUrls, isEmpty);
        expect(visited, ['/home']);
      });

      testWidgets('/shopping/voyageurs renvoie à l accueil', (tester) async {
        final router = await pump(tester, '/host');
        router.go(
          kShoppingTripsRoute,
          extra: ShoppingTripsArgs(
            draft: ShoppingCartDraft(
              merchantKey: 'zara',
              merchantCode: 'zara',
              createdAt: DateTime(2026, 12, 15),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingTripsScreen), findsNothing);
        expect(visited, ['/home']);
      });

      testWidgets('/shopping/proposer renvoie à l accueil', (tester) async {
        final router = await pump(tester, '/host');
        router.go(kShoppingProposalRoute, extra: _proposalArgs());
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingReserveScreen), findsNothing);
        expect(visited, ['/home']);
      });

      testWidgets('l adresse d un colis déjà créé s ouvre quand même', (
        tester,
      ) async {
        when(() => bidRepository.getBidById('b-1')).thenAnswer(
          (_) async => shoppingTestBid(
            shopping: shoppingTestView(),
            travelerPhoneAvailable: false,
          ),
        );
        getIt.registerFactory<ShoppingAddressCubit>(
          () => ShoppingAddressCubit(bidRepository),
        );
        final router = await pump(tester, '/host');
        router.go(shoppingAddressLocation('b-1'));
        await tester.pumpAndSettle();

        expect(find.byType(ShoppingAddressScreen), findsOneWidget);
        expect(visited, isEmpty);
      });

      testWidgets('« Commander chez » d un colis déjà créé : le site s ouvre '
          'quand même, sans « Ma liste »', (tester) async {
        final router = await pump(tester, '/host');
        router.go(
          kShoppingSiteRoute,
          extra: ShoppingSiteArgs(
            merchantCode: 'zara',
            startUrl: Uri.parse('https://www.zara.com/fr/'),
            bidId: 'bid-1',
          ),
        );
        await settleSite(tester);

        expect(find.byType(ShoppingSiteScreen), findsOneWidget);
        expect(visited, isEmpty);
        expect(FakeWebViewPlatform.loadedUrls, [
          Uri.parse('https://www.zara.com/fr/'),
        ]);
        // Point d'entrée d'un nouvel achat : caché pour ce compte.
        expect(find.byKey(const Key('shopping-selection-open')), findsNothing);
      });
    });

    testWidgets('back éteint : « Commander chez » renvoie aussi à l accueil, '
        'comme avant', (tester) async {
      final router = await pump(tester, '/host');
      router.go(
        kShoppingSiteRoute,
        extra: ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'bid-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ShoppingSiteScreen), findsNothing);
      expect(visited, ['/home']);
    });

    testWidgets('/shopping/site d un autre site : seul l hôte en titre', (
      tester,
    ) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      final router = await pump(tester, '/host');
      router.go(
        kShoppingSiteRoute,
        extra: ShoppingSiteArgs(
          startUrl: Uri.parse('https://shop.example.com/robe?token=abc'),
        ),
      );
      await settleSite(tester);

      expect(find.text('shop.example.com'), findsOneWidget);
      expect(find.textContaining('token'), findsNothing);
      expect(find.textContaining('robe'), findsNothing);
    });
  });
}
