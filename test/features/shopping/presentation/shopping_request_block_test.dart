import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/presentation/home_hub_screen.dart'
    show kHomeHubSearchRoute;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_refused_notice.dart';
import 'package:dony/features/shopping/presentation/shopping_request_block.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/recording_url_launcher.dart';

const _capture =
    'https://cdn.test/bids/sender-1/panier.jpg?X-Amz-Signature=aaa&X-Amz-Date=1';

BidModel _bid({
  String status = 'PAYMENT_ESCROWED',
  String? cartUrl = 'https://www.zara.com/fr/panier',
  String? cartCaptureUrl = _capture,
  String kind = 'SHOPPING',
  bool withShopping = true,
}) => BidModel(
  id: 'bid-1',
  announcementId: 'a1',
  senderId: 's1',
  senderName: 'Awa Traoré',
  travelerName: 'Moussa Koné',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  weightKg: 2,
  status: status,
  parcelValue: 79.9,
  parcelValueCurrency: 'EUR',
  parcelKind: kind,
  shopping: withShopping
      ? ShoppingView(
          state: ShoppingState.awaitingConsent,
          merchantName: 'Zara',
          expectedDeliveryDate: DateTime(2026, 12, 15),
          cartUrl: cartUrl,
          cartCaptureUrl: cartCaptureUrl,
        )
      : null,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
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

  group('ShoppingRequestBlock (voyageur)', () {
    testWidgets('boutique, valeur, date, vérification et panier', (
      tester,
    ) async {
      await pump(tester, ShoppingRequestBlock.ofBid(_bid()));

      expect(find.text('Achat en ligne Zara · 79,90\u00A0€'), findsOneWidget);
      expect(find.textContaining('Livré chez vous vers le'), findsOneWidget);
      expect(find.textContaining('15 déc.'), findsOneWidget);
      expect(
        find.text('Vous ouvrez et vérifiez le contenu avant de le prendre'),
        findsOneWidget,
      );
      expect(find.text("Panier d'Awa"), findsOneWidget);
      expect(find.text('Ouvrir le panier'), findsOneWidget);
      expect(
        find.byKey(const Key('shopping-request-cart-capture')),
        findsOneWidget,
      );
    });

    testWidgets('« Ouvrir le panier » ouvre le lien hors de l’app', (
      tester,
    ) async {
      final launcher = RecordingUrlLauncher();
      installUrlLauncher(launcher, addTearDown);
      await pump(
        tester,
        ShoppingRequestBlock.ofBid(_bid(), launcher: ExternalUrlLauncher()),
      );

      await tester.tap(find.text('Ouvrir le panier'));
      await tester.pump();

      expect(launcher.urls, ['https://www.zara.com/fr/panier']);
      expect(launcher.modes, [PreferredLaunchMode.externalApplication]);
    });

    testWidgets('lien non https : pas de bouton, la capture reste', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofBid(_bid(cartUrl: 'http://zara.com/panier')),
      );

      expect(find.text('Ouvrir le panier'), findsNothing);
      expect(
        find.byKey(const Key('shopping-request-cart-capture')),
        findsOneWidget,
      );
    });

    testWidgets('ni capture ni lien : pas de ligne panier', (tester) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofBid(_bid(cartUrl: null, cartCaptureUrl: null)),
      );

      expect(find.text("Panier d'Awa"), findsNothing);
      expect(find.text('Achat en ligne Zara · 79,90\u00A0€'), findsOneWidget);
    });

    testWidgets('capture : clé de cache stable (une nouvelle signature ne '
        'recharge pas l’image)', (tester) async {
      await pump(tester, ShoppingRequestBlock.ofBid(_bid()));
      final first = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );

      await pump(
        tester,
        ShoppingRequestBlock.ofBid(
          _bid(
            cartCaptureUrl:
                'https://cdn.test/bids/sender-1/panier.jpg?X-Amz-Signature=bbb',
          ),
        ),
      );
      final second = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );

      expect(first.cacheKey, 'https://cdn.test/bids/sender-1/panier.jpg');
      expect(second.cacheKey, first.cacheKey);
    });

    testWidgets('colis ordinaire ou bloc absent : rien n’est rendu', (
      tester,
    ) async {
      await pump(
        tester,
        Column(
          children: [
            ShoppingRequestBlock.ofBid(_bid(kind: 'STANDARD')),
            ShoppingRequestBlock.ofBid(_bid(withShopping: false)),
          ],
        ),
      );

      expect(find.byKey(const Key('shopping-request-block')), findsNothing);
    });

    testWidgets('discussion : même bloc depuis le fil', (tester) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofNegotiation(
          BidNegotiation(
            bidId: 'bid-1',
            announcementId: 'a1',
            status: 'NEGOTIATING',
            role: 'TRAVELER',
            parcelKind: 'SHOPPING',
            shoppingMerchantName: 'Zara',
            shoppingExpectedDeliveryDate: DateTime(2026, 12, 15),
            shoppingParcelValue: 79.9,
            shoppingParcelValueCurrency: 'EUR',
            shoppingCartCaptureUrl: _capture,
            counterpartyName: 'Awa T.',
          ),
        ),
      );

      expect(find.text('Achat en ligne Zara · 79,90\u00A0€'), findsOneWidget);
      expect(find.text("Panier d'Awa"), findsOneWidget);
      expect(find.text('Ouvrir le panier'), findsNothing);
    });

    testWidgets('vue expéditeur : date chez le voyageur, « Votre panier », '
        'pas de consigne de vérification', (tester) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofNegotiation(
          BidNegotiation(
            bidId: 'bid-1',
            announcementId: 'a1',
            status: 'NEGOTIATING',
            parcelKind: 'SHOPPING',
            shoppingMerchantName: 'Zara',
            shoppingExpectedDeliveryDate: DateTime(2026, 12, 15),
            shoppingCartUrl: 'https://www.zara.com/fr/panier',
          ),
        ),
      );

      expect(find.text('Achat en ligne Zara'), findsOneWidget);
      expect(
        find.textContaining('Livraison prévue chez le voyageur'),
        findsOneWidget,
      );
      expect(find.text('Votre panier'), findsOneWidget);
      expect(find.textContaining('vérifiez le contenu'), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : aucun débordement', (
        tester,
      ) async {
        await pump(
          tester,
          ShoppingRequestBlock.ofBid(_bid()),
          locale: locale,
          width: 360,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ShoppingRefusedNotice (expéditeur)', () {
    Future<List<Object?>> pumpRouted(
      WidgetTester tester,
      Widget child, {
      Locale locale = AppL10n.fr,
      double width = 400,
    }) async {
      tester.view.physicalSize = Size(width * 3, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final opened = <Object?>[];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(DonySpacing.base),
                child: child,
              ),
            ),
          ),
          GoRoute(
            path: '/home/recherche',
            builder: (_, state) {
              opened.add(state.extra);
              return const Scaffold(body: Text('recherche'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pump();
      return opened;
    }

    testWidgets('demande refusée : rien payé ni commandé, « Trouver un autre '
        'voyageur » ouvre la recherche du même trajet en avion', (
      tester,
    ) async {
      final opened = await pumpRouted(
        tester,
        ShoppingRefusedNotice.ofBid(_bid(status: 'REJECTED')),
      );

      expect(
        find.text('Moussa ne peut pas recevoir votre colis.'),
        findsOneWidget,
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);

      await tester.tap(find.text('Trouver un autre voyageur'));
      await tester.pumpAndSettle();

      expect(find.text('recherche'), findsOneWidget);
      final filters = opened.single! as HomeSearchFilters;
      expect(filters.departureCity, 'Paris');
      expect(filters.arrivalCity, 'Abidjan');
      expect(filters.transportMode, TransportMode.plane);
    });

    test('la route de « Trouver un autre voyageur » est celle de la '
        'recherche de l’accueil', () {
      expect(kShoppingFindTravelerRoute, kHomeHubSearchRoute);
    });

    test('affichée seulement pour un achat en ligne refusé', () {
      expect(ShoppingRefusedNotice.showsFor(_bid(status: 'REJECTED')), isTrue);
      expect(ShoppingRefusedNotice.showsFor(_bid()), isFalse);
      // Après un accord, l'expéditeur a pu payer le marchand.
      for (final status in ['ACCEPTED', 'CANCELLED', 'DISPUTED']) {
        expect(
          ShoppingRefusedNotice.showsFor(_bid(status: status)),
          isFalse,
          reason: status,
        );
      }
      expect(
        ShoppingRefusedNotice.showsFor(
          _bid(status: 'REJECTED', kind: 'STANDARD', withShopping: false),
        ),
        isFalse,
      );
    });

    testWidgets('sans titre (discussion fermée) : ligne et bouton seuls', (
      tester,
    ) async {
      await pumpRouted(
        tester,
        const ShoppingRefusedNotice(
          departureCity: 'Paris',
          arrivalCity: 'Abidjan',
          showTitle: false,
        ),
      );

      expect(find.textContaining('ne peut pas recevoir'), findsNothing);
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : libellé sur une ligne, '
          'aucun débordement', (tester) async {
        await pumpRouted(
          tester,
          ShoppingRefusedNotice.ofBid(_bid(status: 'REJECTED')),
          locale: locale,
          width: 360,
        );
        expect(tester.takeException(), isNull);
        final button = find.byKey(const Key('shopping-refused-find-another'));
        expect(tester.getSize(button).height, lessThan(60));
      });
    }
  });
}
