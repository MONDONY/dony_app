import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_proposal_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/commission_grid_test_doubles.dart';

class _MockNegotiations extends Mock implements BidNegotiationRepository {}

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _MockInvitationRepo extends Mock
    implements RecipientInvitationRepository {}

ShoppingSelectionItem _item(String id) => ShoppingSelectionItem(
  localId: id,
  merchantKey: 'zara',
  merchantCode: 'zara',
  merchantName: 'Zara',
  name: 'Robe midi satinée',
  priceAmount: 39.95,
  priceCurrency: 'EUR',
  productUrl: Uri.parse('https://www.zara.com/fr/robe-p1.html'),
  imageSourceUrl: null,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 14, 10),
);

AnnouncementModel _trip({
  String currency = 'EUR',
  double price = 20,
  BidPaymentMethod online = BidPaymentMethod.stripe,
  Set<BidPaymentMethod>? methods,
}) => AnnouncementModel(
  id: 'trip-1',
  travelerId: 't-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 12, 30),
  availableKg: 10,
  totalKg: 20,
  // Sous grille, le serveur sert le prix affiché au NET : le total proposé
  // ajoute les frais de service (7 % de la grille de test).
  pricePerKg: price,
  pricePerKgDisplay: price,
  currency: currency,
  arrivalCountryCode: 'SN',
  status: 'ACTIVE',
  acceptedPaymentMethods: methods ?? {online, BidPaymentMethod.cash},
  // Profils non vérifiés acceptés : pas de porte d'identité dans ces tests.
  traveler: const TravelerProfile(
    id: 't-1',
    displayName: 'Moussa',
    acceptsUnverified: true,
  ),
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

ShoppingProposalArgs _args({
  List<ShoppingSelectionItem>? items,
  AnnouncementModel? trip,
  double? maxKg,
}) => ShoppingProposalArgs(
  draft: ShoppingCartDraft(
    merchantKey: 'zara',
    merchantCode: 'zara',
    merchantName: 'Zara',
    items: items ?? [_item('a')],
    createdAt: DateTime(2026, 12, 15),
  ),
  trip: trip ?? _trip(),
  deliveryDate: DateTime(2026, 12, 22),
  maxKg: maxKg,
);

void main() {
  late _MockNegotiations negotiations;
  late _MockShopping shopping;
  late _MockAnalytics analytics;
  late _MockRecipientBloc recipientBloc;
  late List<String> openedThreads;

  setUpAll(() async {
    registerFallbackValue(_FakeRecipientEvent());
    registerFallbackValue(BidPaymentMethod.stripe);
    // Vraies polices : la mesure du libellé à 360 dp en dépend.
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() async {
    negotiations = _MockNegotiations();
    shopping = _MockShopping();
    analytics = _MockAnalytics();
    recipientBloc = _MockRecipientBloc();
    openedThreads = [];
    useTestCommissionGrid();
    when(() => recipientBloc.state).thenReturn(const RecipientState());
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    await getIt.reset();
    final invitations = _MockInvitationRepo();
    when(() => invitations.parcelDesignationOffered).thenReturn(false);
    getIt
      ..registerSingleton<RecipientInvitationRepository>(invitations)
      ..registerFactory<ShoppingProposalCubit>(
        () => ShoppingProposalCubit(negotiations, shopping, analytics),
      );
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  void allowCash() =>
      setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));

  void stubPropose(Future<BidNegotiation> Function() answer) {
    when(
      () => negotiations.propose(
        announcementId: any(named: 'announcementId'),
        weightKg: any(named: 'weightKg'),
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: any(named: 'recipientName'),
        recipientPhone: any(named: 'recipientPhone'),
        recipientUsername: any(named: 'recipientUsername'),
        proposedTotalEur: any(named: 'proposedTotalEur'),
        paymentMethod: any(named: 'paymentMethod'),
        parcelValue: any(named: 'parcelValue'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        shopping: any(named: 'shopping'),
      ),
    ).thenAnswer((_) => answer());
  }

  Widget screen(ShoppingProposalArgs args) => ShoppingProposalScreen(
    args: args,
    openThread: (_, bidId) => openedThreads.add(bidId),
    createRecipientBloc: () => recipientBloc,
  );

  Future<void> pump(
    WidgetTester tester, {
    ShoppingProposalArgs? args,
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen(args ?? _args()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder sendButton() => find.byKey(const Key('shopping-proposal-send'));

  bool sendEnabled(WidgetTester tester) =>
      tester.widget<DonyButton>(sendButton()).onPressed != null;

  Future<void> fillRecipientAndCustoms(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const Key('recipient-step-name-field')),
      'Awa Diop',
    );
    await tester.enterText(
      find.byKey(const Key('recipient-step-phone-field')),
      '+221771234567',
    );
    final check = find.descendant(
      of: find.byType(CustomsNoticeCard),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
  }

  testWidgets('étape en cours : Réserver, effacée clavier ouvert', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsLabel('Étape 2 sur 3 : Réserver'), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shopping-steps-bar')), findsNothing);
    handle.dispose();
  });

  testWidgets('price prefilled to price per kg times weight, service fee '
      'included', (tester) async {
    await pump(tester);
    final price = find.byKey(const Key('shopping-proposal-price-field'));
    // 1 kg à 20 € net : 20 € + 7 % = 21,40 € payés par l'expéditeur.
    expect(
      find.descendant(of: price, matching: find.text('21.40')),
      findsOneWidget,
    );
    expect(
      find.text('Tarif du voyageur : 21,40 € le kilo, frais de service inclus'),
      findsOneWidget,
    );
    // Valeur de la commande préremplie avec la somme des articles.
    expect(find.textContaining('39,95'), findsWidgets);

    await tester.tap(find.byKey(const Key('bid-weight-increment')));
    await tester.pumpAndSettle();
    // 1,5 kg : 30 € net + 2,10 € de frais.
    expect(
      find.descendant(of: price, matching: find.text('32.10')),
      findsOneWidget,
    );

    // Une saisie de l'expéditeur n'est jamais écrasée.
    await tester.enterText(
      find.descendant(of: price, matching: find.byType(TextField)),
      '12',
    );
    await tester.tap(find.byKey(const Key('bid-weight-increment')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: price, matching: find.text('12')), findsOne);
  });

  testWidgets('poids borné à ce que le voyageur accepte par commande', (
    tester,
  ) async {
    await pump(tester, args: _args(maxKg: 1.5));
    final more = find.byKey(const Key('bid-weight-increment'));
    await tester.ensureVisible(more);
    for (var i = 0; i < 4; i++) {
      await tester.tap(more, warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    // 1,5 kg au plus : 30 € net + 7 %.
    expect(
      find.descendant(
        of: find.byKey(const Key('shopping-proposal-price-field')),
        matching: find.text('32.10'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('delivery is an estimate, read only', (tester) async {
    await pump(tester);
    expect(
      find.text('Livraison estimée chez le voyageur vers le 22 déc.'),
      findsOneWidget,
    );
    expect(find.text('Avec Moussa, départ le 30 déc.'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Avec Moussa, départ le 30 déc.'),
        matching: find.byType(DonyReplayMask),
      ),
      findsWidgets,
    );
  });

  testWidgets('photo gardée sur le téléphone : montrée avant l envoi', (
    tester,
  ) async {
    await pump(
      tester,
      args: _args(
        items: [
          _item('a').copyWith(localImagePath: '/tmp/a.jpg'),
          _item('b'),
        ],
      ),
    );
    final row = find.byKey(const Key('shopping-items-row-a'));
    final image = tester.widget<Image>(
      find.descendant(of: row, matching: find.byType(Image)),
    );
    final provider = image.image;
    final file = provider is ResizeImage ? provider.imageProvider : provider;
    expect((file as FileImage).file.path, '/tmp/a.jpg');
    // Sans photo : l'icône.
    expect(
      find.descendant(
        of: find.byKey(const Key('shopping-items-row-b')),
        matching: find.byKey(const Key('shopping-items-placeholder')),
      ),
      findsOneWidget,
    );
  });

  // Back antérieur (sans `cashAllowed`) ou interrupteur fermé.
  testWidgets('cash hidden when the back does not allow it', (tester) async {
    await pump(tester);
    expect(
      find.byKey(const Key('shopping-proposal-method-STRIPE')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('shopping-proposal-method-CASH')),
      findsNothing,
    );
    expect(find.text('Espèces à la livraison'), findsNothing);
  });

  testWidgets('cash offered last, card preselected', (tester) async {
    allowCash();
    await pump(tester);
    final card = find.byKey(const Key('shopping-proposal-method-STRIPE'));
    final cash = find.byKey(const Key('shopping-proposal-method-CASH'));
    expect(cash, findsOneWidget);
    expect(
      find.descendant(of: cash, matching: find.text('Espèces à la livraison')),
      findsOneWidget,
    );
    // En dernier, sous la carte.
    expect(tester.getTopLeft(cash).dy, greaterThan(tester.getTopLeft(card).dy));
    // La carte reste choisie : pas de note espèces, phrase habituelle.
    expect(
      find.descendant(
        of: card,
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shopping-proposal-cash-note')), findsNothing);
    expect(
      find.text(
        'Vous ne payez rien maintenant : vous paierez le transport après '
        "l'accord du voyageur.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('cash only trip preselects cash', (tester) async {
    allowCash();
    await pump(
      tester,
      args: _args(trip: _trip(methods: const {BidPaymentMethod.cash})),
    );
    expect(
      find.byKey(const Key('shopping-proposal-method-STRIPE')),
      findsNothing,
    );
    expect(find.byKey(const Key('shopping-proposal-cash-note')), findsOne);
  });

  testWidgets('choosing cash explains who pays and when, never a mobile '
      'money number', (tester) async {
    allowCash();
    await pump(tester);
    final cash = find.byKey(const Key('shopping-proposal-method-CASH'));
    await tester.ensureVisible(cash);
    await tester.tap(cash);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'La personne qui reçoit le colis remettra le prix du transport au '
        'voyageur, en main propre. Le voyageur le sait avant d\'accepter. '
        'Yadony ne garde pas cet argent et ne peut pas le rembourser.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Vous ne payez rien maintenant : le transport se paie en espèces, à '
        'la livraison.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shopping-proposal-mm-note')), findsNothing);
    // Le prix proposé reste celui du voyageur, frais compris, comme la carte.
    expect(
      find.descendant(
        of: find.byKey(const Key('shopping-proposal-price-field')),
        matching: find.text('21.40'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sending cash calls propose only : aucun checkout', (
    tester,
  ) async {
    allowCash();
    stubPropose(
      () async => BidNegotiation.fromJson(const {
        'bidId': 'bid-1',
        'announcementId': 'trip-1',
        'status': 'NEGOTIATING',
      }),
    );
    await pump(tester);
    final cash = find.byKey(const Key('shopping-proposal-method-CASH'));
    await tester.ensureVisible(cash);
    await tester.tap(cash);
    await tester.pumpAndSettle();
    await fillRecipientAndCustoms(tester);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(openedThreads, ['bid-1']);
    verify(
      () => negotiations.propose(
        announcementId: 'trip-1',
        weightKg: 1,
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: 'Awa Diop',
        recipientPhone: '+221771234567',
        proposedTotalEur: 21.4,
        paymentMethod: BidPaymentMethod.cash,
        parcelValue: 39.95,
        customsRiskAcknowledged: true,
        shopping: any(named: 'shopping'),
      ),
    ).called(1);
    verifyNever(() => negotiations.negotiationCheckout(any()));
  });

  testWidgets('422 shopping-cash-not-allowed : message, espèces retirées, '
      'carte présélectionnée', (tester) async {
    allowCash();
    stubPropose(
      () async => throw const ValidationException(
        'espèces refusées',
        code: kShoppingCashNotAllowedCode,
      ),
    );
    await pump(tester);
    final cash = find.byKey(const Key('shopping-proposal-method-CASH'));
    await tester.ensureVisible(cash);
    await tester.tap(cash);
    await tester.pumpAndSettle();
    await fillRecipientAndCustoms(tester);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Les espèces ne sont pas disponibles pour cette commande. Choisissez '
        'un autre moyen.',
      ),
      findsOneWidget,
    );
    expect(cash, findsNothing);
    expect(find.byKey(const Key('shopping-proposal-cash-note')), findsNothing);
    expect(
      find.byKey(const Key('shopping-proposal-method-STRIPE')),
      findsOneWidget,
    );
    // La saisie reste : la proposition repart par carte d'un geste.
    expect(sendEnabled(tester), isTrue);
    expect(openedThreads, isEmpty);
  });

  testWidgets('422 shopping-cash-not-allowed on a cash only trip : back to '
      'the trips view', (tester) async {
    allowCash();
    stubPropose(
      () async => throw const ValidationException(
        'espèces refusées',
        code: kShoppingCashNotAllowedCode,
      ),
    );
    ShoppingProposalResult? result;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await context
                  .push<ShoppingProposalResult>(kShoppingProposalRoute),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingProposalRoute,
          builder: (_, _) => screen(
            _args(trip: _trip(methods: const {BidPaymentMethod.cash})),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(1200, 7800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await fillRecipientAndCustoms(tester);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(result, ShoppingProposalResult.reloadTrips);
    expect(find.byType(ShoppingProposalScreen), findsNothing);
    // Retour aux voyageurs : jamais « Choisissez un autre moyen ».
    expect(
      find.text(
        'Les espèces ne sont pas disponibles pour cette commande. Choisissez '
        'un autre voyageur.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('recipient required like the classic form', (tester) async {
    await pump(tester);
    expect(sendEnabled(tester), isFalse);
    expect(
      find.byKey(const Key('shopping-proposal-incomplete')),
      findsOneWidget,
    );

    final check = find.descendant(
      of: find.byType(CustomsNoticeCard),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    // Case cochée mais destinataire vide : toujours pas.
    expect(sendEnabled(tester), isFalse);

    await tester.enterText(
      find.byKey(const Key('recipient-step-name-field')),
      'Awa Diop',
    );
    await tester.enterText(
      find.byKey(const Key('recipient-step-phone-field')),
      '12',
    );
    await tester.pumpAndSettle();
    // Numéro invalide : refusé comme dans le formulaire classique.
    expect(sendEnabled(tester), isFalse);

    await tester.enterText(
      find.byKey(const Key('recipient-step-phone-field')),
      '771234567',
    );
    await tester.pumpAndSettle();
    // Indicatif du pays d'arrivée ajouté (SN) : numéro valide.
    expect(sendEnabled(tester), isTrue);
  });

  testWidgets('submit never calls checkout nor Stripe : le fil s\'ouvre', (
    tester,
  ) async {
    stubPropose(
      () async => BidNegotiation.fromJson(const {
        'bidId': 'bid-1',
        'announcementId': 'trip-1',
        'status': 'NEGOTIATING',
      }),
    );
    await pump(tester);
    await fillRecipientAndCustoms(tester);
    expect(find.byKey(const Key('shopping-proposal-no-payment')), findsOne);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(openedThreads, ['bid-1']);
    verify(
      () => negotiations.propose(
        announcementId: 'trip-1',
        weightKg: 1,
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: 'Awa Diop',
        recipientPhone: '+221771234567',
        proposedTotalEur: 21.4,
        parcelValue: 39.95,
        customsRiskAcknowledged: true,
        shopping: any(named: 'shopping'),
      ),
    ).called(1);
    verifyNever(() => negotiations.negotiationCheckout(any()));
  });

  testWidgets('francs CFA : prix prérempli sans décimales', (tester) async {
    await pump(
      tester,
      args: _args(
        trip: _trip(
          currency: 'XOF',
          price: 5000,
          online: BidPaymentMethod.mobileMoney,
        ),
      ),
    );
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('shopping-proposal-price-field')),
        matching: find.byType(TextField),
      ),
    );
    expect(field.controller!.text, matches(RegExp(r'^\d{4,}$')));
  });

  testWidgets('envoi réussi : le fil remplace la pile, aucun retour vers les '
      'voyageurs ni le formulaire', (tester) async {
    stubPropose(
      () async => BidNegotiation.fromJson(const {
        'bidId': 'bid-1',
        'announcementId': 'trip-1',
        'status': 'NEGOTIATING',
      }),
    );
    GoRoute page(String path, String text) => GoRoute(
      path: path,
      builder: (_, _) => Scaffold(body: Text(text)),
    );
    final router = GoRouter(
      initialLocation: '/home',
      // Redirection asynchrone : la pile n'est pas à jour aussitôt `go`.
      redirect: (_, _) async => null,
      routes: [
        page('/home', 'accueil'),
        page(kShoppingTripsRoute, 'voyageurs'),
        GoRoute(
          path: kShoppingProposalRoute,
          builder: (_, _) => ShoppingProposalScreen(
            args: _args(),
            createRecipientBloc: () => recipientBloc,
          ),
        ),
        page(kShoppingHomeRoute, 'vitrine'),
        page('/bids/:id/negotiation', 'fil'),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(1200, 7800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push(kShoppingTripsRoute));
    await tester.pumpAndSettle();
    unawaited(router.push(kShoppingProposalRoute));
    await tester.pumpAndSettle();
    await fillRecipientAndCustoms(tester);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(find.text('fil'), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.matches.map(
        (m) => m.matchedLocation,
      ),
      [kShoppingHomeRoute, '/bids/bid-1/negotiation'],
    );

    // Retour système : la vitrine, et plus rien derrière.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('vitrine'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  testWidgets('delivery too early sends back to the trips view', (
    tester,
  ) async {
    stubPropose(
      () async => throw const ValidationException(
        'trop tôt',
        code: kShoppingDeliveryTooEarlyCode,
      ),
    );
    ShoppingProposalResult? result;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await context
                  .push<ShoppingProposalResult>(kShoppingProposalRoute),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(
          path: kShoppingProposalRoute,
          builder: (_, _) => screen(_args()),
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(1200, 7800);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await fillRecipientAndCustoms(tester);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(result, ShoppingProposalResult.reloadTrips);
    expect(find.byType(ShoppingProposalScreen), findsNothing);
    expect(openedThreads, isEmpty);
  });

  testWidgets('409 already-bid : message puis fil existant', (tester) async {
    stubPropose(
      () async => throw const ConflictException('déjà', code: 'already-bid'),
    );
    when(() => negotiations.myNegotiations()).thenAnswer(
      (_) async => [
        BidNegotiationSummary.fromJson(const {
          'bidId': 'bid-0',
          'announcementId': 'trip-1',
          'status': 'NEGOTIATING',
        }),
      ],
    );
    await pump(tester);
    await fillRecipientAndCustoms(tester);
    await tester.tap(sendButton());
    await tester.pumpAndSettle();

    expect(
      find.text('Vous avez déjà une proposition en cours sur ce trajet.'),
      findsOneWidget,
    );
    expect(openedThreads, ['bid-0']);
  });

  testWidgets('clavier ouvert : le bouton reste au-dessus', (tester) async {
    await pump(tester);
    final before = tester.getBottomLeft(sendButton()).dy;
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(sendButton()).dy, lessThan(before - 250));
  });

  testWidgets('sans article : bandeau, bouton inactif', (tester) async {
    await pump(tester, args: _args(items: const []));
    expect(find.byKey(const Key('shopping-proposal-no-items')), findsOne);
    expect(sendEnabled(tester), isFalse);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('labels fit on one line at 360 dp, cash chosen '
        '(${locale.languageCode})', (tester) async {
      allowCash();
      await pump(tester, locale: locale, width: 360);
      final cash = find.byKey(const Key('shopping-proposal-method-CASH'));
      await tester.ensureVisible(cash);
      await tester.tap(cash);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(tester, find.byType(ShoppingProposalScreen));
      // Nom du moyen : une ligne, jamais coupé par des points de suspension.
      for (final key in ['STRIPE', 'CASH']) {
        final label = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: find.byKey(Key('shopping-proposal-method-$key')),
                matching: find.byType(RichText),
              )
              .first,
        );
        expect(label.didExceedMaxLines, isFalse, reason: key);
      }
    });

    testWidgets('button in stickyBottom, label on one line at 360 dp '
        '(${locale.languageCode})', (tester) async {
      await pump(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
      // Bouton fixe en bas, hors du contenu défilant.
      expect(
        find.ancestor(of: sendButton(), matching: find.byType(ListView)),
        findsNothing,
      );
      expectDonyButtonLabelsFit(tester, find.byType(ShoppingProposalScreen));
      // Livraison estimée : une ligne aussi.
      final delivery = tester.renderObject<RenderParagraph>(
        find.byKey(const Key('shopping-proposal-delivery')),
      );
      final style = delivery.text.style!;
      expect(
        delivery.size.height,
        lessThan(style.fontSize! * style.height! * 1.5),
      );
      // Liste des articles masquée dans les replays.
      expect(
        find.ancestor(
          of: find.text('Robe midi satinée'),
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
      );
    });
  }
}
