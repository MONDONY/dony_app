import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_refused_notice.dart';
import 'package:dony/features/shopping/presentation/shopping_request_block.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

const _capture =
    'https://cdn.test/bids/sender-1/panier.jpg?X-Amz-Signature=aaa&X-Amz-Date=1';

BidModel _bid({
  String status = 'PAYMENT_ESCROWED',
  String? cartUrl = 'https://www.zara.com/fr/panier',
  String? cartCaptureUrl = _capture,
  String kind = 'SHOPPING',
  bool withShopping = true,
  List<ShoppingItem> items = const [],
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
          items: items,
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
    testWidgets('boutique, valeur, date, vérification et capture du panier', (
      tester,
    ) async {
      await pump(tester, ShoppingRequestBlock.ofBid(_bid(cartUrl: null)));

      expect(find.text('Achat en ligne Zara · 79,90\u00A0€'), findsOneWidget);
      expect(find.text('Livré chez vous vers le 15 déc.'), findsOneWidget);
      expect(find.textContaining('15 déc.'), findsOneWidget);
      expect(
        find.text('Vous ouvrez et vérifiez le contenu avant de le prendre'),
        findsOneWidget,
      );
      expect(find.text("Panier d'Awa"), findsOneWidget);
      expect(
        find.byKey(const Key('shopping-request-cart-capture')),
        findsOneWidget,
      );
      expect(find.byType(ShoppingItemsList), findsNothing);
    });

    testWidgets('items replace the cart link (a served link is ignored)', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofBid(
          _bid(
            cartCaptureUrl: null,
            items: [
              shoppingTestItem(),
              shoppingTestItem(
                id: 'item-2',
                position: 1,
                name: 'Sac cabas',
                productUrl: 'https://shop.example/p/2',
              ),
            ],
          ),
        ),
      );

      expect(find.text("Sélection d'Awa · 2 articles"), findsOneWidget);
      expect(find.text('Robe en lin'), findsOneWidget);
      expect(find.text('Sac cabas'), findsOneWidget);
      expect(find.text("Panier d'Awa"), findsNothing);
      expect(find.text('Ouvrir le panier'), findsNothing);
    });

    testWidgets('legacy cartUrl is not shown', (tester) async {
      await pump(tester, ShoppingRequestBlock.ofBid(_bid()));

      expect(find.text('Ouvrir le panier'), findsNothing);
      expect(find.byKey(const Key('shopping-request-open-cart')), findsNothing);
      // La capture reste la vignette de la demande.
      expect(
        find.byKey(const Key('shopping-request-cart-capture')),
        findsOneWidget,
      );
    });

    testWidgets('capture still shown next to items', (tester) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofBid(_bid(items: [shoppingTestItem()])),
      );

      expect(find.text("Sélection d'Awa · 1 article"), findsOneWidget);
      expect(find.text('Robe en lin'), findsOneWidget);
      expect(
        find.byKey(const Key('shopping-request-cart-capture')),
        findsOneWidget,
      );
      // Le lien du panier servi par défaut dans `_bid` n'est pas montré.
      expect(find.text('Ouvrir le panier'), findsNothing);
      expect(find.byKey(const Key('shopping-request-open-cart')), findsNothing);
    });

    testWidgets('traveler without a sender name : generic title', (
      tester,
    ) async {
      await pump(
        tester,
        ShoppingRequestBlock(merchantName: 'Zara', items: [shoppingTestItem()]),
      );
      expect(find.text('Articles demandés · 1 article'), findsOneWidget);
    });

    testWidgets('sender sees Votre sélection', (tester) async {
      await pump(
        tester,
        ShoppingRequestBlock.ofBid(
          _bid(cartUrl: null, items: [shoppingTestItem()]),
          forTraveler: false,
        ),
      );
      expect(find.text('Votre sélection'), findsOneWidget);
      expect(find.text('Robe en lin'), findsOneWidget);
    });

    testWidgets('ni capture ni article : pas de ligne panier', (tester) async {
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

    testWidgets('discussion : les articles du fil, côté voyageur', (
      tester,
    ) async {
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
            shoppingItems: [shoppingTestItem()],
            counterpartyName: 'Awa T.',
          ),
        ),
      );
      expect(find.text("Sélection d'Awa · 1 article"), findsOneWidget);
      expect(find.text('Robe en lin'), findsOneWidget);
    });

    testWidgets('sender reads an estimated delivery, « Votre sélection », '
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
            shoppingItems: [shoppingTestItem()],
          ),
        ),
      );

      expect(find.text('Achat en ligne Zara'), findsOneWidget);
      expect(
        find.text('Livraison estimée chez le voyageur vers le 15 déc.'),
        findsOneWidget,
      );
      expect(find.text('Votre sélection'), findsOneWidget);
      expect(find.text('Ouvrir le panier'), findsNothing);
      expect(find.textContaining('vérifiez le contenu'), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : aucun débordement', (
        tester,
      ) async {
        await pump(
          tester,
          ShoppingRequestBlock.ofBid(
            _bid(
              items: [
                for (var i = 0; i < 4; i++)
                  shoppingTestItem(
                    id: 'i$i',
                    position: i,
                    productUrl: 'https://shop.example/p/$i',
                  ),
              ],
            ),
          ),
          locale: locale,
          width: 360,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ShoppingRefusedNotice (expéditeur)', () {
    // Shopping visible pour ce compte (back + drapeau PostHog
    // `shopping-achat-en-ligne`) : le bouton est un point d'entrée.
    setUp(() {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
    });
    tearDown(resetShoppingFlagForTest);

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
            path: kShoppingHomeRoute,
            builder: (_, state) {
              opened.add(state.extra);
              return const Scaffold(body: Text('vitrine'));
            },
          ),
          GoRoute(
            path: kShoppingTripsRoute,
            builder: (_, state) {
              opened.add(state.extra);
              return const Scaffold(body: Text('voyageurs'));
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
        'voyageur » rouvre les voyageurs avec les mêmes articles, le retour '
        'revient à la fiche', (tester) async {
      final opened = await pumpRouted(
        tester,
        ShoppingRefusedNotice.ofBid(
          _bid(
            status: 'REJECTED',
            items: [shoppingTestItem(quantity: 2, options: 'Taille M')],
          ),
        ),
      );

      expect(
        find.text('Moussa ne peut pas recevoir votre colis.'),
        findsOneWidget,
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);

      await tester.tap(find.text('Trouver un autre voyageur'));
      await tester.pumpAndSettle();

      expect(find.text('voyageurs'), findsOneWidget);
      final item = (opened.single! as ShoppingTripsArgs).draft.items.single;
      expect((item.quantity, item.options), (2, 'Taille M'));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });

    testWidgets('colis sans article : « Refaire ma sélection » vers la '
        'vitrine', (tester) async {
      final opened = await pumpRouted(
        tester,
        ShoppingRefusedNotice.ofBid(_bid(status: 'REJECTED')),
      );
      expect(find.text('Trouver un autre voyageur'), findsNothing);
      await tester.tap(find.text('Refaire ma sélection'));
      await tester.pumpAndSettle();
      expect(find.text('vitrine'), findsOneWidget);
      expect(opened.single, isNull);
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

    testWidgets('Shopping invisible pour ce compte : l’avis reste, sans '
        'bouton ni espace laissé vide', (tester) async {
      setShoppingAccountFlag(false);
      await pumpRouted(
        tester,
        ShoppingRefusedNotice.ofBid(
          _bid(status: 'REJECTED', items: [shoppingTestItem()]),
        ),
      );

      expect(
        find.text('Moussa ne peut pas recevoir votre colis.'),
        findsOneWidget,
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      expect(find.text('Trouver un autre voyageur'), findsNothing);
      expect(find.byType(DonyButton), findsNothing);
      // Le bas de l'avis suit la ligne « Rien n'a été payé », marge
      // intérieure comprise.
      final noticeBottom = tester
          .getBottomLeft(find.byKey(const Key('shopping-refused-notice')))
          .dy;
      final lineBottom = tester
          .getBottomLeft(find.text("Rien n'a été payé ni commandé."))
          .dy;
      expect(
        noticeBottom - lineBottom,
        lessThanOrEqualTo(DonySpacing.base + 2),
      );

      // Ajouté à la liste pendant que la fiche est ouverte : le bouton
      // apparaît sans rouvrir l'écran.
      setShoppingAccountFlag(true);
      await tester.pump();
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });

    testWidgets('sans titre (discussion fermée) : ligne et bouton seuls', (
      tester,
    ) async {
      await pumpRouted(
        tester,
        ShoppingRefusedNotice(
          parcelId: 'bid-1',
          items: [shoppingTestItem()],
          showTitle: false,
        ),
      );

      expect(find.textContaining('ne peut pas recevoir'), findsNothing);
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : libellés sur une ligne, '
          'à taille normale', (tester) async {
        for (final items in [
          [shoppingTestItem()],
          const <ShoppingItem>[],
        ]) {
          await pumpRouted(
            tester,
            ShoppingRefusedNotice.ofBid(_bid(status: 'REJECTED', items: items)),
            locale: locale,
            width: 360,
          );
          expect(tester.takeException(), isNull);
          expectDonyButtonLabelsFit(tester, find.byType(ShoppingRefusedNotice));
        }
      });
    }
  });

  group('lot 2c : valeur dans la devise du lecteur', () {
    tearDown(() {
      ActiveRates.resetForTest();
      debugShoppingReaderCurrency = null;
    });

    String plain(String s) => s.replaceAll(RegExp('[\u00A0\u202F]'), ' ');

    test('title converts the value for the reader', () async {
      final l = await AppLocalizations.delegate.load(AppL10n.fr);
      ActiveRates.setServerRates({'XOF': 655.957});
      expect(
        plain(
          shoppingRequestTitleText(
            l,
            merchantName: 'Zara',
            value: 39.95,
            currency: 'EUR',
            reader: SupportedCurrency.xof,
          ),
        ),
        'Achat en ligne Zara · ≈ 26 205 F CFA (39,95 €)',
      );
      // Sans lecteur : valeur du trajet seule.
      expect(
        plain(
          shoppingRequestTitleText(
            l,
            merchantName: 'Zara',
            value: 39.95,
            currency: 'EUR',
          ),
        ),
        'Achat en ligne Zara · 39,95 €',
      );
    });

    testWidgets('block title uses the reader currency', (tester) async {
      ActiveRates.setServerRates({'XOF': 655.957});
      debugShoppingReaderCurrency = () => SupportedCurrency.xof;
      await pump(tester, ShoppingRequestBlock.ofBid(_bid(cartUrl: null)));

      final title = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => plain(t.data ?? ''))
          .firstWhere((t) => t.startsWith('Achat en ligne Zara'));
      expect(title, startsWith('Achat en ligne Zara · ≈ '));
      expect(title, endsWith('(79,90 €)'));
    });
  });
}
