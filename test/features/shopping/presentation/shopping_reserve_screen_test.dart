import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/customs_notice_card.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/kyc/bloc/kyc_bloc.dart';
import 'package:dony/features/kyc/bloc/kyc_event.dart';
import 'package:dony/features/kyc/bloc/kyc_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_reserve_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/commission_grid_test_doubles.dart';
import '../../../helpers/shopping_reserve_test_helpers.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockNegotiations extends Mock implements BidNegotiationRepository {}

class _MockShopping extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockKyc extends MockBloc<KycEvent, KycState> implements KycBloc {}

class _MockRecipientBloc extends MockBloc<RecipientEvent, RecipientState>
    implements RecipientBloc {}

class _FakeRecipientEvent extends Fake implements RecipientEvent {}

class _MockInvitationRepo extends Mock
    implements RecipientInvitationRepository {}

void main() {
  late _MockNegotiations negotiations;
  late _MockAnalytics analytics;
  late _MockRecipientBloc recipientBloc;
  late _MockAuth auth;
  late _MockKyc kyc;
  late List<String> opened;

  setUpAll(() async {
    registerFallbackValue(_FakeRecipientEvent());
    registerFallbackValue(BidPaymentMethod.stripe);
    // Vraies polices : la mesure des libellés à 360 dp en dépend.
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() async {
    negotiations = _MockNegotiations();
    analytics = _MockAnalytics();
    recipientBloc = _MockRecipientBloc();
    auth = _MockAuth();
    kyc = _MockKyc();
    when(() => kyc.state).thenReturn(const KycInitial());
    opened = [];
    useTestCommissionGrid();
    ShoppingReservationMemory.clear();
    ShoppingSelectionStore.clear();
    debugShoppingReaderCurrency = () => null;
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
        () => ShoppingProposalCubit(negotiations, _MockShopping(), analytics),
      );
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    debugShoppingReaderCurrency = null;
    ShoppingReservationMemory.clear();
    ShoppingSelectionStore.clear();
    await getIt.reset();
  });

  void allowCash() =>
      setShoppingConfig(const ShoppingConfig(enabled: true, cashAllowed: true));

  void stubPropose(Future<BidNegotiation> Function() answer) => when(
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

  void stubSent() => stubPropose(
    () async => BidNegotiation.fromJson(const {
      'bidId': 'bid-1',
      'announcementId': 'trip-1',
      'status': 'NEGOTIATING',
    }),
  );

  ShoppingProposalArgs argsOf({
    List<ShoppingSelectionItem>? items,
    AnnouncementModel? trip,
    double? maxKg,
  }) => ShoppingProposalArgs(
    draft: reserveDraft(items ?? reserveList),
    trip: trip ?? reserveTrip(),
    deliveryDate: DateTime(2026, 12, 29),
    maxKg: maxKg,
  );

  Widget signedIn(Widget child, UserModel? user) {
    when(
      () => auth.state,
    ).thenReturn(user == null ? const AuthInitial() : AuthAuthenticated(user));
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<KycBloc>.value(value: kyc),
      ],
      child: child,
    );
  }

  void phone(WidgetTester tester, {double width = 400, double height = 1400}) {
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> pump(
    WidgetTester tester, {
    ShoppingProposalArgs? args,
    UserModel? user,
    Locale locale = AppL10n.fr,
    double width = 400,
    double textScale = 1,
  }) async {
    phone(tester, width: width);
    await tester.pumpWidget(
      signedIn(
        MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: ShoppingReserveScreen(
            args: args ?? argsOf(),
            openRequest: (_, bidId) => opened.add(bidId),
            createRecipientBloc: () => recipientBloc,
          ),
        ),
        user ?? reserveUser(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Écran ouvert par un `push`, pour lire ce qu'il rend en se fermant.
  Future<ShoppingProposalResult? Function()> pumpPushed(
    WidgetTester tester, {
    ShoppingProposalArgs? args,
  }) async {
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
          builder: (_, _) => ShoppingReserveScreen(
            args: args ?? argsOf(),
            openRequest: (_, bidId) => opened.add(bidId),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    phone(tester);
    await tester.pumpWidget(
      signedIn(
        MaterialApp.router(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
        reserveUser(),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => result;
  }

  Finder k(String key) => find.byKey(Key(key));
  final send = k('shopping-reserve-send');
  bool enabled(WidgetTester tester) =>
      tester.widget<DonyButton>(send).onPressed != null;
  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!.replaceAll('\u00A0', ' ');

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(k(key));
    await tester.tap(k(key));
    await tester.pumpAndSettle();
  }

  testWidgets('tout est rempli : le bouton est actif dès l ouverture', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsLabel('Étape 2 sur 3 : Réserver'), findsOneWidget);
    expect(find.text('Réserver Moussa'), findsNWidgets(2));
    expect(
      find.text('Paris vers Abidjan, départ mar. 5 janv.'),
      findsOneWidget,
    );
    expect(find.text('Ma liste chez Zara'), findsOneWidget);
    expect(find.text("D'après vos articles"), findsOneWidget);
    expect(textOf(tester, 'bid-weight-value'), '1,5 kg');
    expect(find.text('Remis à Abidjan à'), findsOneWidget);
    expect(textOf(tester, 'shopping-reserve-recipient'), 'Moi, Awa Koné');
    expect(
      textOf(tester, 'shopping-reserve-method'),
      'Par carte, quand Moussa aura accepté',
    );
    expect(textOf(tester, 'shopping-reserve-items-total'), '75,90 €');
    expect(textOf(tester, 'shopping-reserve-transport'), '32,10 €');
    expect(textOf(tester, 'shopping-reserve-total'), '108 €');
    // La carte du voyageur annonce 20 €/kg, sans les frais.
    expect(find.text('Frais de service Yadony inclus'), findsOneWidget);
    expect(
      find.text(
        "En réservant, vous confirmez : rien d'interdit, et la douane (taxe ou "
        'saisie) à votre charge.',
      ),
      findsOneWidget,
    );
    // Lue avant d'envoyer : au-dessus du bouton, jamais dans ce qui défile.
    expect(
      find.ancestor(
        of: k('shopping-reserve-customs-line'),
        matching: find.byType(ListView),
      ),
      findsNothing,
    );
    expect(find.byType(CustomsNoticeCard), findsNothing);
    expect(
      textOf(tester, 'shopping-reserve-note'),
      'Vous ne payez rien maintenant.',
    );
    expect(enabled(tester), isTrue);
    handle.dispose();
  });

  testWidgets('la demande part une seule fois, sans aucun paiement', (
    tester,
  ) async {
    final answer = Completer<BidNegotiation>();
    stubPropose(() => answer.future);
    await pump(tester);
    await tester.tap(send);
    await tester.pump();
    await tester.tap(send, warnIfMissed: false);
    await tester.pump();
    answer.complete(
      BidNegotiation.fromJson(const {
        'bidId': 'bid-1',
        'announcementId': 'trip-1',
        'status': 'NEGOTIATING',
      }),
    );
    await tester.pumpAndSettle();

    expect(opened, ['bid-1']);
    verify(
      () => negotiations.propose(
        announcementId: 'trip-1',
        weightKg: 1.5,
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: 'Awa Koné',
        recipientPhone: '+2250708123456',
        proposedTotalEur: 32.1,
        parcelValue: 75.9,
        customsRiskAcknowledged: true,
        shopping: any(named: 'shopping'),
      ),
    ).called(1);
    verifyNever(() => negotiations.negotiationCheckout(any()));
    final sent = verify(
      () => analytics.logEvent(
        AnalyticsEvents.shoppingProposalSent,
        properties: captureAny(named: 'properties'),
      ),
    ).captured.single;
    expect(sent, containsPair('weight_by_hand', false));
    expect(sent, containsPair('price_offered', false));
    expect('$sent', isNot(contains('Awa')));
  });

  testWidgets('client d un autre pays : le bouton demande qui récupère', (
    tester,
  ) async {
    stubSent();
    await pump(tester, user: reserveUser(country: 'FR'));
    expect(textOf(tester, 'shopping-reserve-recipient'), 'À indiquer');
    expect(
      textOf(tester, 'shopping-reserve-note'),
      "Dites d'abord qui récupère le colis.",
    );
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Qui récupère le colis à Abidjan ?'), findsOneWidget);
    expect(opened, isEmpty);

    DonyButton validate() =>
        tester.widget<DonyButton>(k('shopping-reserve-recipient-validate'));
    expect(validate().onPressed, isNull);
    await tester.enterText(k('recipient-step-name-field'), 'Ibrahim Koné');
    await tester.enterText(k('recipient-step-phone-field'), '12');
    await tester.pumpAndSettle();
    expect(validate().onPressed, isNull);
    await tester.enterText(k('recipient-step-phone-field'), '0544210987');
    await tester.pumpAndSettle();
    await tap(tester, 'shopping-reserve-recipient-validate');

    expect(textOf(tester, 'shopping-reserve-recipient'), 'Ibrahim Koné');
    expect(
      find.ancestor(
        of: k('shopping-reserve-recipient'),
        matching: find.byType(DonyReplayMask),
      ),
      findsWidgets,
    );
    await tester.tap(send);
    await tester.pumpAndSettle();
    verify(
      () => negotiations.propose(
        announcementId: any(named: 'announcementId'),
        weightKg: any(named: 'weightKg'),
        description: any(named: 'description'),
        contentCategory: any(named: 'contentCategory'),
        recipientName: 'Ibrahim Koné',
        recipientPhone: '+2250544210987',
        proposedTotalEur: any(named: 'proposedTotalEur'),
        paymentMethod: any(named: 'paymentMethod'),
        parcelValue: any(named: 'parcelValue'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
        shopping: any(named: 'shopping'),
      ),
    ).called(1);
  });

  testWidgets('un proche tapé au format local est gardé dans le carnet', (
    tester,
  ) async {
    when(
      () => recipientBloc.state,
    ).thenReturn(const RecipientState(loaded: true));
    await pump(tester, user: reserveUser(country: 'FR'));
    await tester.tap(send);
    await tester.pumpAndSettle();
    await tester.enterText(k('recipient-step-name-field'), 'Ibrahim Koné');
    // Le champ garde le focus jusqu'à « Valider ».
    await tester.enterText(k('recipient-step-phone-field'), '0544210987');
    await tester.pumpAndSettle();
    await tap(tester, 'shopping-reserve-recipient-validate');
    final saved = verify(
      () => recipientBloc.add(captureAny()),
    ).captured.whereType<RecipientCreated>();
    expect(saved.single.phoneE164, '+2250544210987');
    expect(saved.single.fullName, 'Ibrahim Koné');
  });

  testWidgets('« Moi » puis un proche : la feuille garde le choix', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'shopping-reserve-change-recipient');
    expect(find.text('+2250708123456'), findsOneWidget);
    expect(k('recipient-step-name-field'), findsNothing);
    await tap(tester, 'shopping-reserve-recipient-other');
    expect(k('recipient-step-name-field'), findsOneWidget);
    await tap(tester, 'shopping-reserve-recipient-me');
    await tap(tester, 'shopping-reserve-recipient-validate');
    expect(textOf(tester, 'shopping-reserve-recipient'), 'Moi, Awa Koné');
  });

  testWidgets('poids réglé à la main : le prix et le total suivent', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'bid-weight-increment');
    expect(textOf(tester, 'bid-weight-value'), '2 kg');
    expect(find.text('Réglé par vous'), findsOneWidget);
    expect(textOf(tester, 'shopping-reserve-transport'), '42,80 €');
    expect(textOf(tester, 'shopping-reserve-total'), '118,70 €');
  });

  testWidgets('trop lourd pour le voyageur : l écran le dit', (tester) async {
    await pump(tester, args: argsOf(maxKg: 1));
    expect(find.text('Moussa prend 1 kg au plus'), findsOneWidget);
    final more = k('bid-weight-increment');
    await tester.tap(more, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'bid-weight-value'), '1 kg');
  });

  testWidgets('proposer un prix : une option, le prix demandé reste dit', (
    tester,
  ) async {
    stubSent();
    await pump(tester);
    await tap(tester, 'shopping-reserve-offer-price');
    expect(textOf(tester, 'shopping-reserve-price-asked'), '32,10 €');
    await tap(tester, 'shopping-reserve-price-less');
    await tap(tester, 'shopping-reserve-price-less');
    await tap(tester, 'shopping-reserve-price-validate');
    expect(textOf(tester, 'shopping-reserve-transport'), '30,10 €');
    expect(
      textOf(tester, 'shopping-reserve-offered'),
      'Votre prix, au lieu de 32,10 €',
    );
    expect(find.text('Frais de service Yadony inclus'), findsNothing);
    // Saisie au clavier, virgule comprise.
    await tap(tester, 'shopping-reserve-offer-price');
    await tester.enterText(k('shopping-reserve-price-field'), '25,5');
    await tester.pumpAndSettle();
    await tap(tester, 'shopping-reserve-price-validate');
    expect(textOf(tester, 'shopping-reserve-transport'), '25,50 €');
    expect(textOf(tester, 'shopping-reserve-total'), '101,40 €');
    // Vide : rien à valider.
    await tap(tester, 'shopping-reserve-offer-price');
    await tester.enterText(k('shopping-reserve-price-field'), '');
    await tester.pumpAndSettle();
    expect(
      tester.widget<DonyButton>(k('shopping-reserve-price-validate')).onPressed,
      isNull,
    );
  });

  testWidgets('francs CFA : pas de décimales, un pas de 500', (tester) async {
    await pump(
      tester,
      args: argsOf(
        items: [reserveItem('Robe', price: 15000, currency: 'XOF')],
        trip: reserveTrip(
          currency: 'XOF',
          price: 5000,
          methods: {BidPaymentMethod.mobileMoney},
        ),
      ),
    );
    expect(
      textOf(tester, 'shopping-reserve-method'),
      'Par Mobile Money, quand Moussa aura accepté',
    );
    // Un seul moyen : rien à changer.
    expect(k('shopping-reserve-change-method'), findsNothing);
    await tap(tester, 'shopping-reserve-offer-price');
    final field = tester.widget<TextField>(k('shopping-reserve-price-field'));
    final before = int.parse(field.controller!.text);
    await tap(tester, 'shopping-reserve-price-more');
    expect(int.parse(field.controller!.text), before + 500);
  });

  testWidgets('article sans prix : pas de total, et l écran dit pourquoi', (
    tester,
  ) async {
    await pump(
      tester,
      args: argsOf(
        items: [reserveItem('Robe'), reserveItem('Sac', price: null)],
      ),
    );
    expect(k('shopping-reserve-total'), findsNothing);
    expect(
      find.text("Un article n'a pas de prix : pas de total possible."),
      findsOneWidget,
    );
    expect(
      textOf(tester, 'shopping-reserve-note'),
      'Indiquez la valeur de votre commande.',
    );
    expect(enabled(tester), isFalse);
    await tester.ensureVisible(k('shopping-reserve-value-field'));
    await tester.enterText(k('shopping-reserve-value-field'), '80');
    await tester.pumpAndSettle();
    expect(enabled(tester), isTrue);
  });

  testWidgets('articles dans une autre devise : total précédé de « ≈ »', (
    tester,
  ) async {
    ActiveRates.setServerRates({'GBP': 0.85});
    addTearDown(ActiveRates.resetForTest);
    await pump(
      tester,
      args: argsOf(items: [reserveItem('Robe', currency: 'GBP')]),
    );
    expect(textOf(tester, 'shopping-reserve-items-total'), startsWith('≈ '));
    expect(textOf(tester, 'shopping-reserve-total'), startsWith('≈ '));
  });

  testWidgets('plus de 500 € : case douane obligatoire', (tester) async {
    await pump(
      tester,
      args: argsOf(items: [reserveItem('Robe de soirée', price: 564)]),
    );
    expect(k('shopping-reserve-customs-line'), findsNothing);
    expect(
      textOf(tester, 'shopping-reserve-note'),
      'Cochez la case pour continuer.',
    );
    expect(enabled(tester), isFalse);
    final check = find.descendant(
      of: find.byType(CustomsNoticeCard),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(enabled(tester), isTrue);
  });

  group('espèces', () {
    // Back antérieur (sans `cashAllowed`) ou interrupteur fermé.
    testWidgets('jamais proposées si le back ne les autorise pas', (
      tester,
    ) async {
      await pump(tester);
      expect(k('shopping-reserve-change-method'), findsNothing);
    });

    testWidgets('en dernier, et l écran dit qui paie, où et combien', (
      tester,
    ) async {
      allowCash();
      await pump(tester);
      await tap(tester, 'shopping-reserve-change-method');
      final card = k('shopping-reserve-method-STRIPE');
      final cash = k('shopping-reserve-method-CASH');
      expect(
        tester.getTopLeft(cash).dy,
        greaterThan(tester.getTopLeft(card).dy),
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byIcon(Icons.radio_button_checked),
        ),
        findsOneWidget,
      );
      await tap(tester, 'shopping-reserve-method-CASH');
      await tap(tester, 'shopping-reserve-method-validate');

      expect(
        textOf(tester, 'shopping-reserve-method'),
        'En espèces, à la livraison',
      );
      expect(find.text('Transport, en espèces'), findsOneWidget);
      expect(
        find.textContaining(
          'vous les remettez en main propre en recevant le colis, à Abidjan',
        ),
        findsOneWidget,
      );
      expect(textOf(tester, 'shopping-reserve-transport'), '32,10 €');
    });

    testWidgets('un proche récupère : c est lui qui paie', (tester) async {
      allowCash();
      ShoppingReservationMemory.update(
        'zara',
        (c) => c.copyWith(
          recipient: const ShoppingRecipient.person(
            name: 'Ibrahim',
            phone: '+2250544210987',
          ),
          recipientCountry: 'CI',
          method: BidPaymentMethod.cash,
        ),
      );
      await pump(tester);
      expect(
        find.textContaining('la personne qui reçoit le colis les remet'),
        findsOneWidget,
      );
    });

    testWidgets('422 : elles quittent l écran, la carte les remplace', (
      tester,
    ) async {
      allowCash();
      stubPropose(
        () async => throw const ValidationException(
          'espèces refusées',
          code: kShoppingCashNotAllowedCode,
        ),
      );
      ShoppingReservationMemory.update(
        'zara',
        (c) => c.copyWith(method: BidPaymentMethod.cash),
      );
      await pump(tester);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(
        textOf(tester, 'shopping-reserve-method'),
        'Par carte, quand Moussa aura accepté',
      );
      expect(k('shopping-reserve-cash-note'), findsNothing);
      expect(enabled(tester), isTrue);
      expect(opened, isEmpty);
    });

    testWidgets('422 sur un trajet en espèces seules : retour aux voyageurs', (
      tester,
    ) async {
      allowCash();
      stubPropose(
        () async => throw const ValidationException(
          'espèces refusées',
          code: kShoppingCashNotAllowedCode,
        ),
      );
      final result = await pumpPushed(
        tester,
        args: argsOf(trip: reserveTrip(methods: {BidPaymentMethod.cash})),
      );
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(result(), ShoppingProposalResult.reloadTrips);
      expect(find.byType(ShoppingReserveScreen), findsNothing);
    });
  });

  group('« Modifier » la liste', () {
    testWidgets('la feuille ne montre que cette boutique, puis tout suit', (
      tester,
    ) async {
      reserveList.forEach(ShoppingSelectionStore.add);
      registerSelectionCubit(analytics);
      await pump(tester);
      await tap(tester, 'shopping-reserve-edit-list');
      expect(k('shopping-selection-find-traveler'), findsNothing);
      await tap(
        tester,
        'shopping-selection-remove-${reserveList.last.localId}',
      );
      await tap(tester, 'shopping-selection-done');
      expect(find.text('Baskets en toile'), findsNothing);
      expect(textOf(tester, 'bid-weight-value'), '0,5 kg');
      expect(textOf(tester, 'shopping-reserve-items-total'), '39,95 €');
    });

    testWidgets('articles d un colis refusé : rien à modifier', (tester) async {
      await pump(tester);
      expect(k('shopping-reserve-edit-list'), findsNothing);
    });

    testWidgets('liste vide : le bouton s éteint', (tester) async {
      await pump(tester, args: argsOf(items: const []));
      expect(k('shopping-reserve-no-items'), findsOneWidget);
      expect(enabled(tester), isFalse);
      expect(k('shopping-reserve-total'), findsNothing);
    });
  });

  testWidgets('voyageur qui veut un profil vérifié : la vérification d abord', (
    tester,
  ) async {
    await pump(
      tester,
      args: argsOf(trip: reserveTrip(acceptsUnverified: false)),
      user: reserveUser(kycStatus: 'NOT_STARTED'),
    );
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Vérification requise'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('date refusée : retour aux voyageurs, qui se relisent', (
    tester,
  ) async {
    stubPropose(
      () async => throw const ValidationException(
        'trop tôt',
        code: kShoppingDeliveryTooEarlyCode,
      ),
    );
    final result = await pumpPushed(tester);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(result(), ShoppingProposalResult.reloadTrips);
    expect(opened, isEmpty);
  });

  testWidgets('409 already-bid : message puis demande existante', (
    tester,
  ) async {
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
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(
      find.text('Vous avez déjà une proposition en cours sur ce trajet.'),
      findsOneWidget,
    );
    expect(opened, ['bid-0']);
  });

  testWidgets('envoi réussi : la demande remplace la pile, sur la vitrine', (
    tester,
  ) async {
    stubSent();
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
          builder: (_, _) => ShoppingReserveScreen(args: argsOf()),
        ),
        page(kShoppingHomeRoute, 'vitrine'),
        page('/bids/:id/negotiation', 'demande'),
      ],
    );
    addTearDown(router.dispose);
    phone(tester);
    await tester.pumpWidget(
      signedIn(
        MaterialApp.router(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
        reserveUser(),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push(kShoppingTripsRoute));
    await tester.pumpAndSettle();
    unawaited(router.push(kShoppingProposalRoute));
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(find.text('demande'), findsOneWidget);
    expect(
      router.routerDelegate.currentConfiguration.matches.map(
        (m) => m.matchedLocation,
      ),
      [kShoppingHomeRoute, '/bids/bid-1/negotiation'],
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('vitrine'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  testWidgets('clavier ouvert : étapes effacées, bouton au-dessus', (
    tester,
  ) async {
    await pump(tester);
    final before = tester.getBottomLeft(send).dy;
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(k('shopping-steps-bar'), findsNothing);
    expect(tester.getBottomLeft(send).dy, lessThan(before - 250));
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp : une ligne par libellé (${locale.languageCode})', (
      tester,
    ) async {
      allowCash();
      reserveList.forEach(ShoppingSelectionStore.add);
      registerSelectionCubit(analytics);
      await pump(tester, locale: locale, width: 360);
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(tester, find.byType(ShoppingReserveScreen));
      expect(
        find.ancestor(of: send, matching: find.byType(ListView)),
        findsNothing,
      );
      for (final (open, close) in [
        ('shopping-reserve-change-method', 'shopping-reserve-method-validate'),
        ('shopping-reserve-offer-price', 'shopping-reserve-price-validate'),
        (
          'shopping-reserve-change-recipient',
          'shopping-reserve-recipient-validate',
        ),
        ('shopping-reserve-edit-list', 'shopping-selection-done'),
      ]) {
        await tap(tester, open);
        expect(tester.takeException(), isNull, reason: open);
        expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
        await tap(tester, close);
      }
    });

    testWidgets('360 dp, texte agrandi : rien ne déborde '
        '(${locale.languageCode})', (tester) async {
      await pump(tester, locale: locale, width: 360, textScale: 1.5);
      expect(tester.takeException(), isNull);
    });
  }
}

/// Cubit de « Ma liste », sans téléchargement.
void registerSelectionCubit(AnalyticsService analytics) =>
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
    );
