import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_request_block.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_waiting_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

/// Demande d'achat en ligne envoyée, le voyageur n'a pas encore répondu.
BidModel _waiting({
  String status = 'PAYMENT_ESCROWED',
  String? travelerName = 'Moussa Koné',
  String parcelKind = 'SHOPPING',
  bool withItems = true,
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
}) => shoppingTestBid(
  status: status,
  travelerName: travelerName,
  parcelKind: parcelKind,
  paymentMethod: paymentMethod,
  shopping: shoppingTestView(
    state: ShoppingState.awaitingConsent,
    receptionAddress: null,
    cartUrl: 'https://www.zara.com/fr/panier',
    items: withItems ? [shoppingTestItem(imageUrl: null)] : const [],
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    await loadAppFonts();
  });

  // Shopping visible pour ce compte (back + drapeau PostHog
  // `shopping-achat-en-ligne`) : « Trouver un autre voyageur » est un point
  // d'entrée d'un nouvel achat.
  setUp(() {
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(true);
  });
  tearDown(resetShoppingFlagForTest);

  late Object? searchExtra;
  late String location;

  Future<void> pump(
    WidgetTester tester,
    BidModel bid, {
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    searchExtra = null;
    location = '/';
    tester.view.physicalSize = Size(width * 3, 2600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(DonySpacing.base),
              child: ShoppingWaitingCard(bid: bid),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingHomeRoute,
          builder: (_, state) {
            searchExtra = state.extra;
            location = state.uri.path;
            return const Scaffold(body: Text('Vitrine'));
          },
        ),
        GoRoute(
          path: kShoppingTripsRoute,
          builder: (_, state) {
            searchExtra = state.extra;
            location = state.uri.path;
            return const Scaffold(body: Text('Voyageurs'));
          },
        ),
        GoRoute(
          path: '/home',
          builder: (_, state) {
            location = state.uri.path;
            return const Scaffold(body: Text('Accueil'));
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
  }

  testWidgets('prénom, attente sans paiement, panier et deux boutons', (
    tester,
  ) async {
    await pump(tester, _waiting(withItems: false));

    expect(find.text('En attente de Moussa'), findsOneWidget);
    expect(
      find.text(
        'Moussa regarde votre panier. Vous serez prévenu dès sa réponse. '
        'Vous ne payez pas vos articles en attendant.',
      ),
      findsOneWidget,
    );
    // Vignette du panier, sur une clé de cache stable.
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(image.cacheKey, 'https://cdn.test/bids/sender-1/panier.jpg');
    expect(find.text('Refaire ma sélection'), findsOneWidget);
    expect(find.text("Retour à l'accueil"), findsOneWidget);
    // Aucun bouton de paiement.
    expect(find.textContaining('Payer'), findsNothing);
    expect(find.textContaining('payer'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('voyageur sans prénom : « En attente du voyageur »', (
    tester,
  ) async {
    await pump(tester, _waiting(travelerName: null));
    expect(find.text('En attente du voyageur'), findsOneWidget);
    expect(
      find.textContaining('Le voyageur regarde votre panier.'),
      findsOneWidget,
    );
  });

  testWidgets('« Trouver un autre voyageur » : voyageurs compatibles avec '
      'les mêmes articles', (tester) async {
    await pump(tester, _waiting());
    await tester.tap(find.text('Trouver un autre voyageur'));
    await tester.pumpAndSettle();

    expect(location, kShoppingTripsRoute);
    final draft = (searchExtra! as ShoppingTripsArgs).draft;
    expect(draft.merchantCode, 'zara');
    expect(draft.items.single.name, 'Robe en lin');
  });

  testWidgets('sans article (capture seule) : « Refaire ma sélection » vers '
      'la vitrine', (tester) async {
    await pump(tester, _waiting(withItems: false));
    expect(find.text('Trouver un autre voyageur'), findsNothing);
    await tester.tap(find.text('Refaire ma sélection'));
    await tester.pumpAndSettle();

    expect(location, kShoppingHomeRoute);
    expect(searchExtra, isNull);
  });

  for (final (label, back, account) in [
    ('compte hors de la liste du drapeau PostHog', true, false),
    ('interrupteur du back éteint', false, true),
  ]) {
    testWidgets('$label : la carte reste, sans « Trouver un autre '
        'voyageur » ni espace laissé vide', (tester) async {
      setShoppingConfig(ShoppingConfig(enabled: back));
      setShoppingAccountFlag(account);
      await pump(tester, _waiting());

      expect(find.text('En attente de Moussa'), findsOneWidget);
      expect(
        find.byKey(const Key('shopping-waiting-other-trips')),
        findsNothing,
      );
      expect(find.text('Trouver un autre voyageur'), findsNothing);
      final home = find.byKey(const Key('shopping-waiting-home'));
      expect(home, findsOneWidget);
      // « Retour à l'accueil » suit directement le bloc du panier, comme
      // pour un prix accepté en espèces.
      final gap =
          tester.getTopLeft(home).dy -
          tester.getBottomLeft(find.byType(ShoppingRequestBlock)).dy;
      expect(gap, DonySpacing.base);
    });
  }

  testWidgets('« Retour à l’accueil » ouvre l’accueil', (tester) async {
    await pump(tester, _waiting());
    await tester.tap(find.text("Retour à l'accueil"));
    await tester.pumpAndSettle();
    expect(location, '/home');
  });

  test('affichée seulement quand le voyageur n’a pas encore répondu', () {
    for (final status in ['PENDING', 'PAYMENT_ESCROWED', 'NEGOTIATING']) {
      expect(
        ShoppingWaitingCard.shows(_waiting(status: status)),
        isTrue,
        reason: status,
      );
    }
    // Mobile money accepté, paiement à faire : le voyageur a déjà répondu.
    expect(
      ShoppingWaitingCard.shows(_waiting(status: 'AWAITING_PAYMENT')),
      isFalse,
    );
    expect(ShoppingWaitingCard.shows(shoppingTestBid()), isFalse);
    expect(ShoppingWaitingCard.shows(_waiting(status: 'REJECTED')), isFalse);
    expect(
      ShoppingWaitingCard.shows(_waiting(parcelKind: 'STANDARD')),
      isFalse,
    );
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final withItems in [true, false]) {
      testWidgets('360 dp ${locale.languageCode}, articles $withItems : '
          'boutons sur une ligne, à taille normale', (tester) async {
        await pump(
          tester,
          _waiting(withItems: withItems),
          locale: locale,
          width: 360,
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(ShoppingWaitingCard));
      });
    }
  }

  group('espèces à la livraison (lot 4)', () {
    BidModel agreed({String? travelerName = 'Moussa Koné'}) => _waiting(
      status: 'PENDING',
      travelerName: travelerName,
      paymentMethod: BidPaymentMethod.cash,
    );

    testWidgets('agreed cash parcel tells the sender not to order yet', (
      tester,
    ) async {
      expect(ShoppingWaitingCard.shows(agreed()), isTrue);
      await pump(tester, agreed());

      expect(find.text('Prix accepté'), findsOneWidget);
      expect(
        find.text(
          'Moussa doit encore confirmer le colis. Ne commandez rien avant : '
          "son adresse s'affichera ici dès sa confirmation.",
        ),
        findsOneWidget,
      );
      // Le prix est accepté : ni autre voyageur, ni paiement.
      expect(
        find.byKey(const Key('shopping-waiting-other-trips')),
        findsNothing,
      );
      expect(find.text('Trouver un autre voyageur'), findsNothing);
      expect(find.textContaining('Payer'), findsNothing);
      expect(find.text("Retour à l'accueil"), findsOneWidget);
    });

    testWidgets('voyageur sans prénom : « Le voyageur doit encore… »', (
      tester,
    ) async {
      await pump(tester, agreed(travelerName: null));
      expect(
        find.textContaining('Le voyageur doit encore confirmer le colis.'),
        findsOneWidget,
      );
    });

    testWidgets('carte en discussion, même en espèces : la carte d’attente '
        'habituelle', (tester) async {
      await pump(
        tester,
        _waiting(status: 'NEGOTIATING', paymentMethod: BidPaymentMethod.cash),
      );
      expect(find.text('En attente de Moussa'), findsOneWidget);
      expect(find.text('Prix accepté'), findsNothing);
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp ${locale.languageCode} : boutons sur une ligne', (
        tester,
      ) async {
        await pump(tester, agreed(), locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, find.byType(ShoppingWaitingCard));
      });
    }
  });
}
