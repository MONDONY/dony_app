import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/supported_currency.dart';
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
import 'package:dony/features/matching/bloc/trip_mobile_money_networks_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/models/mobile_money_network.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/recipients/bloc/recipient_bloc.dart';
import 'package:dony/features/recipients/data/models/recipient.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_proposal_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_cards.dart';
import 'package:dony/features/shopping/presentation/reserve/reserve_steps.dart'
    show kShoppingReserveWordMax;
import 'package:dony/features/shopping/presentation/shopping_reserve_screen.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/features/shopping/presentation/shopping_steps_header.dart';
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

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

void main() {
  late _MockAnnouncements announcements;
  late _MockNegotiations negotiations;
  late _MockAnalytics analytics;
  late _MockRecipientBloc recipientBloc;
  late _MockAuth auth;
  late _MockKyc kyc;
  late List<String> opened;

  /// Mot du client de chaque demande partie.
  late List<String?> words;

  setUpAll(() async {
    registerFallbackValue(_FakeRecipientEvent());
    registerFallbackValue(BidPaymentMethod.stripe);
    // Vraies polices : la mesure des libellés à 360 dp en dépend.
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() async {
    announcements = _MockAnnouncements();
    when(
      () => announcements.getAnnouncementDetail(any()),
    ).thenThrow(Exception('hors ligne'));
    negotiations = _MockNegotiations();
    analytics = _MockAnalytics();
    recipientBloc = _MockRecipientBloc();
    auth = _MockAuth();
    kyc = _MockKyc();
    when(() => kyc.state).thenReturn(const KycInitial());
    opened = [];
    words = [];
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
      ..registerSingleton<AnalyticsService>(analytics)
      ..registerFactory<TripMobileMoneyNetworksCubit>(
        () => TripMobileMoneyNetworksCubit(announcements),
      )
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

  void stubPropose(Future<BidNegotiation> Function() answer) =>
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
          message: any(named: 'message'),
        ),
      ).thenAnswer((call) {
        words.add(call.namedArguments[#message] as String?);
        return answer();
      });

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
    double height = 1400,
    double textScale = 1,
    ThemeData? theme,
  }) async {
    phone(tester, width: width, height: height);
    await tester.pumpWidget(
      signedIn(
        MaterialApp(
          theme: theme ?? AppTheme.light(),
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
  final next = k('shopping-reserve-next');
  bool enabled(WidgetTester tester, Finder button) =>
      tester.widget<DonyButton>(button).onPressed != null;
  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!.replaceAll('\u00A0', ' ');

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(k(key));
    await tester.tap(k(key));
    await tester.pumpAndSettle();
  }

  /// « Continuer », [times] fois.
  Future<void> go(WidgetTester tester, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Une demande est déjà partie vers la Côte d'Ivoire : l'écran s'ouvre sur
  /// la relecture.
  void alreadySent({
    ShoppingRecipient recipient = const ShoppingRecipient.person(
      name: 'Fatou Koné',
      phone: '+2250700000012',
    ),
    BidPaymentMethod method = BidPaymentMethod.stripe,
  }) => ShoppingReservationMemory.rememberSent(
    'CI',
    recipient: recipient,
    method: method,
  );

  group('les quatre étapes', () {
    testWidgets('le colis d abord : la liste et le poids, rien d autre', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      expect(find.bySemanticsLabel('Étape 2 sur 3 : Réserver'), findsOneWidget);
      expect(find.text('Réserver Moussa'), findsOneWidget);
      expect(find.text('Paris vers Abidjan, mar. 5 janv.'), findsOneWidget);
      expect(find.text('Que transporte Moussa ?'), findsOneWidget);
      expect(find.text('1 sur 4'), findsOneWidget);
      expect(
        tester.widget<ShoppingStepsBar>(find.byType(ShoppingStepsBar)).progress,
        (filled: 1, total: 4),
      );
      expect(find.text('Ma liste chez Zara'), findsOneWidget);
      expect(find.text('Taille M'), findsOneWidget);
      expect(find.textContaining('39,95'), findsOneWidget);
      expect(find.text("D'après vos articles"), findsOneWidget);
      expect(textOf(tester, 'bid-weight-value'), '1,5 kg');
      expect(k('shopping-reserve-note'), findsNothing);
      expect(send, findsNothing);
      expect(enabled(tester, next), isTrue);
      handle.dispose();
    });

    testWidgets('la personne, le paiement, puis la relecture', (tester) async {
      await pump(tester);
      await go(tester);
      expect(find.text('Qui récupère le colis à Abidjan ?'), findsOneWidget);
      expect(find.text('2 sur 4'), findsOneWidget);
      expect(find.text('Moi, Awa Koné'), findsOneWidget);
      expect(find.text('+2250708123456'), findsOneWidget);
      expect(k('shopping-reserve-recipient-name'), findsNothing);

      await go(tester);
      expect(find.text('Comment payer le transport ?'), findsOneWidget);
      expect(find.text('3 sur 4'), findsOneWidget);
      expect(find.text('Transport, 1,5 kg, frais compris'), findsOneWidget);
      expect(textOf(tester, 'shopping-reserve-price'), '32,10 €');
      expect(find.text('Vous ne payez rien maintenant.'), findsOneWidget);

      await go(tester);
      expect(find.text('Vérifiez et envoyez'), findsOneWidget);
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(
        textOf(tester, 'shopping-reserve-parcel'),
        'Zara, 2 articles, 1,5 kg',
      );
      expect(find.text('Remis à Abidjan à'), findsOneWidget);
      expect(textOf(tester, 'shopping-reserve-recipient'), 'Moi, Awa Koné');
      expect(
        textOf(tester, 'shopping-reserve-method'),
        'Par carte, après son accord',
      );
      expect(textOf(tester, 'shopping-reserve-items-total'), '75,90 €');
      expect(textOf(tester, 'shopping-reserve-transport'), '32,10 €');
      expect(textOf(tester, 'shopping-reserve-total'), '108 €');
      expect(next, findsNothing);
      expect(find.text('Envoyer à Moussa'), findsOneWidget);
      expect(enabled(tester, send), isTrue);
      expect(find.byType(CustomsNoticeCard), findsNothing);
      // Lue avant d'envoyer : au-dessus du bouton, jamais dans ce qui défile.
      expect(
        find.text(
          "En envoyant, vous confirmez : rien d'interdit, et la douane à votre "
          'charge.',
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: k('shopping-reserve-customs-line'),
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
    });

    testWidgets('retour du téléphone et flèche : l étape d avant, puis on '
        'quitte', (tester) async {
      await pumpPushed(tester);
      await go(tester, 3);
      await back(tester);
      expect(find.text('3 sur 4'), findsOneWidget);
      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      expect(find.text('2 sur 4'), findsOneWidget);
      await back(tester);
      expect(find.text('1 sur 4'), findsOneWidget);
      await back(tester);
      expect(find.byType(ShoppingReserveScreen), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('la flèche de la première étape quitte aussi', (tester) async {
      await pumpPushed(tester);
      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ShoppingReserveScreen), findsNothing);
    });

    testWidgets(
      'iPhone : glisser depuis le bord ramène à l étape d avant',
      (tester) async {
        await pump(tester);
        await go(tester);
        await tester.flingFrom(const Offset(4, 700), const Offset(220, 0), 900);
        await tester.pumpAndSettle();
        expect(find.text('1 sur 4'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets('chaque ligne de la relecture se corrige, puis on y revient', (
      tester,
    ) async {
      allowCash();
      await pump(tester);
      await go(tester, 3);

      await tap(tester, 'shopping-reserve-review-parcel');
      expect(find.text('1 sur 4'), findsOneWidget);
      await tap(tester, 'bid-weight-increment');
      await go(tester);
      expect(
        textOf(tester, 'shopping-reserve-parcel'),
        'Zara, 2 articles, 2 kg',
      );
      expect(textOf(tester, 'shopping-reserve-total'), '118,70 €');

      await tap(tester, 'shopping-reserve-review-method');
      await tap(tester, 'shopping-reserve-method-CASH');
      await go(tester);
      expect(
        textOf(tester, 'shopping-reserve-method'),
        'En espèces, à la livraison',
      );

      await tap(tester, 'shopping-reserve-review-recipient');
      expect(find.text('2 sur 4'), findsOneWidget);
      // Le retour aussi ramène à la relecture.
      await back(tester);
      expect(find.text('4 sur 4'), findsOneWidget);
    });

    testWidgets('petit écran : chaque étape s ouvre en haut de page', (
      tester,
    ) async {
      await pump(
        tester,
        args: argsOf(items: [for (var i = 0; i < 9; i++) reserveItem('$i')]),
        user: reserveUser(country: 'FR'),
        width: 360,
        height: 640,
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 sur 4').hitTestable(), findsNothing);
      await go(tester);
      expect(find.text('2 sur 4').hitTestable(), findsOneWidget);
    });

    // « Continuer » et « Envoyer » sont au même endroit.
    testWidgets('double appui : une seule étape, et rien ne part sans '
        'relecture', (tester) async {
      stubSent();
      await pump(tester);
      Future<void> doubleTap() async {
        final at = tester.getCenter(next);
        await tester.tapAt(at);
        await tester.pump(const Duration(milliseconds: 120));
        await tester.tapAt(at);
        await tester.pumpAndSettle();
      }

      await doubleTap();
      expect(find.text('2 sur 4'), findsOneWidget);
      await doubleTap();
      expect(find.text('3 sur 4'), findsOneWidget);
      await doubleTap();
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(opened, isEmpty);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(opened, ['bid-1']);
    });

    testWidgets('chaque étape affichée est mesurée, sans rien de personnel', (
      tester,
    ) async {
      await pump(tester);
      await go(tester, 3);
      await back(tester);
      final sent = verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingReserveStepViewed,
          properties: captureAny(named: 'properties'),
        ),
      ).captured;
      expect(sent, [
        for (final step in [1, 2, 3, 4, 3]) {'step': step, 'merchant': 'zara'},
      ]);
    });
  });

  group('deuxième demande de la session', () {
    testWidgets('la relecture d abord, déjà remplie : un seul toucher', (
      tester,
    ) async {
      alreadySent();
      stubSent();
      await pump(tester);
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(textOf(tester, 'shopping-reserve-recipient'), 'Fatou Koné');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(opened, ['bid-1']);
    });

    testWidgets('envoi réussi : la suivante s ouvre sur la relecture', (
      tester,
    ) async {
      stubSent();
      await pump(tester);
      await go(tester, 3);
      await tester.tap(send);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await pump(tester);
      expect(find.text('4 sur 4'), findsOneWidget);
    });

    testWidgets('une ligne se corrige : les champs du proche sont remplis', (
      tester,
    ) async {
      alreadySent();
      await pump(tester);
      await tap(tester, 'shopping-reserve-review-recipient');
      TextField field(String key) => tester.widget<TextField>(k(key));
      expect(
        field('shopping-reserve-recipient-name').controller!.text,
        'Fatou Koné',
      );
      expect(
        field('shopping-reserve-recipient-phone').controller!.text,
        '+2250700000012',
      );
    });
  });

  testWidgets('la demande part une seule fois, sans aucun paiement', (
    tester,
  ) async {
    final answer = Completer<BidNegotiation>();
    stubPropose(() => answer.future);
    await pump(tester);
    await go(tester, 3);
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

  group('un mot pour le voyageur', () {
    final word = k('shopping-reserve-word');

    setUp(() {
      alreadySent();
      stubSent();
    });

    Future<void> write(WidgetTester tester, String value) async {
      await tester.ensureVisible(word);
      await tester.enterText(word, value);
      await tester.pumpAndSettle();
    }

    testWidgets('facultatif : sans rien écrire, la demande part sans lui', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Un mot pour Moussa (facultatif)'), findsOneWidget);
      await tap(tester, 'shopping-reserve-send');
      expect(words, [null]);
    });

    testWidgets('écrit : il part avec la demande, sans blancs autour, et '
        'n est jamais mesuré', (tester) async {
      await pump(tester);
      await write(tester, '  Tout tient dans un petit carton. ');
      await tap(tester, 'shopping-reserve-send');
      expect(words, ['Tout tient dans un petit carton.']);
      for (final call in verify(
        () => analytics.logEvent(
          any(),
          properties: captureAny(named: 'properties'),
        ),
      ).captured) {
        expect('$call', isNot(contains('carton')));
      }
    });

    testWidgets('une coordonnée, comme dans la discussion : dite, rien ne '
        'part, la saisie reste', (tester) async {
      await pump(tester);
      await write(tester, 'Appelez-moi au 06 12 34 56 78');
      await tap(tester, 'shopping-reserve-send');
      expect(words, isEmpty);
      expect(find.textContaining('06 12 34 56 78'), findsWidgets);
      await write(tester, 'Bonjour');
      await tester.pump(const Duration(seconds: 5));
      await tap(tester, 'shopping-reserve-send');
      expect(words, ['Bonjour']);
    });

    testWidgets('il s agrandit, et son compteur n apparaît que près de la '
        'fin', (tester) async {
      await pump(tester, width: 360);
      final empty = tester.getSize(word).height;
      await write(tester, 'a' * 200);
      expect(tester.getSize(word).height, greaterThan(empty));
      expect(find.textContaining('/280'), findsNothing);
      await write(tester, 'a' * 270);
      expect(find.text('270/280'), findsOneWidget);
      await write(tester, 'a' * 400);
      expect(
        tester.widget<TextField>(word).controller!.text,
        hasLength(kShoppingReserveWordMax),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('messagerie coupée : le refus est dit, la saisie reste ; le '
        'mot effacé, la demande part', (tester) async {
      var muted = true;
      stubPropose(() async {
        if (muted) {
          throw const ForbiddenException(
            'Votre messagerie est temporairement suspendue. Envoyez votre prix '
                'sans message.',
            'messaging-muted',
          );
        }
        return BidNegotiation.fromJson(const {
          'bidId': 'bid-1',
          'announcementId': 'trip-1',
          'status': 'NEGOTIATING',
        });
      });
      await pump(tester);
      await write(tester, 'Bonjour');
      await tester.tap(send);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Messagerie suspendue'), findsOneWidget);
      expect(
        find.textContaining('Envoyez votre prix sans message'),
        findsOneWidget,
      );
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(tester.widget<TextField>(word).controller!.text, 'Bonjour');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      muted = false;
      await write(tester, '');
      await tap(tester, 'shopping-reserve-send');
      expect(words, ['Bonjour', null]);
      expect(opened, ['bid-1']);
    });
  });

  group('la personne', () {
    testWidgets('client d un autre pays : un proche à indiquer, champ par '
        'champ', (tester) async {
      stubSent();
      await pump(tester, user: reserveUser(country: 'FR'));
      await go(tester);
      expect(find.text('Un proche'), findsOneWidget);
      expect(
        textOf(tester, 'shopping-reserve-note'),
        'Indiquez son prénom et son nom.',
      );
      expect(enabled(tester, next), isFalse);
      await tester.enterText(
        k('shopping-reserve-recipient-name'),
        'Ibrahim Koné',
      );
      await tester.enterText(k('shopping-reserve-recipient-phone'), '12');
      await tester.pumpAndSettle();
      expect(
        textOf(tester, 'shopping-reserve-note'),
        'Indiquez son numéro de téléphone complet.',
      );
      expect(enabled(tester, next), isFalse);
      await tester.enterText(
        k('shopping-reserve-recipient-phone'),
        '0544210987',
      );
      await tester.pumpAndSettle();
      expect(k('shopping-reserve-note'), findsNothing);
      await go(tester, 2);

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
      await go(tester);
      await tester.enterText(
        k('shopping-reserve-recipient-name'),
        'Ibrahim Koné',
      );
      // Le champ garde le focus jusqu'à « Continuer ».
      await tester.enterText(
        k('shopping-reserve-recipient-phone'),
        '0544210987',
      );
      await tester.pumpAndSettle();
      await go(tester);
      final saved = verify(
        () => recipientBloc.add(captureAny()),
      ).captured.whereType<RecipientCreated>();
      expect(saved.single.phoneE164, '+2250544210987');
      expect(saved.single.fullName, 'Ibrahim Koné');
    });

    testWidgets('« Moi », un proche, puis « Moi » : le choix suit', (
      tester,
    ) async {
      await pump(tester);
      await go(tester);
      await tap(tester, 'shopping-reserve-recipient-other');
      expect(k('shopping-reserve-recipient-name'), findsOneWidget);
      expect(enabled(tester, next), isFalse);
      await tap(tester, 'shopping-reserve-recipient-me');
      expect(k('shopping-reserve-recipient-name'), findsNothing);
      await go(tester, 2);
      expect(textOf(tester, 'shopping-reserve-recipient'), 'Moi, Awa Koné');
    });

    testWidgets('un proche récent du carnet, en un toucher', (tester) async {
      when(() => recipientBloc.state).thenReturn(
        const RecipientState(
          loaded: true,
          recipients: [
            Recipient(
              id: 'r-1',
              fullName: 'Fatou Koné',
              phoneE164: '+2250700000012',
              country: 'CI',
            ),
          ],
        ),
      );
      await pump(tester, user: reserveUser(country: 'FR'));
      await go(tester);
      await tester.tap(find.widgetWithText(DonyChip, 'Fatou'));
      await tester.pumpAndSettle();
      await go(tester, 2);
      expect(textOf(tester, 'shopping-reserve-recipient'), 'Fatou Koné');
    });

    testWidgets('sans nom ni numéro au compte : pas de « Moi »', (
      tester,
    ) async {
      await pump(tester, user: reserveUser(phone: null));
      await go(tester);
      expect(k('shopping-reserve-recipient-me'), findsNothing);
      expect(k('shopping-reserve-recipient-name'), findsOneWidget);
    });

    testWidgets('la saisie reste d une étape à l autre', (tester) async {
      await pump(tester, user: reserveUser(country: 'FR'));
      await go(tester);
      await tester.enterText(k('shopping-reserve-recipient-name'), 'Ibrahim');
      await tester.pumpAndSettle();
      await back(tester);
      await go(tester);
      expect(find.text('Ibrahim'), findsOneWidget);
    });
  });

  testWidgets('poids réglé à la main : le prix et le total suivent', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, 'bid-weight-increment');
    expect(textOf(tester, 'bid-weight-value'), '2 kg');
    expect(find.text('Réglé par vous'), findsOneWidget);
    await go(tester, 2);
    expect(find.text('Transport, 2 kg, frais compris'), findsOneWidget);
    expect(textOf(tester, 'shopping-reserve-price'), '42,80 €');
    await go(tester);
    expect(textOf(tester, 'shopping-reserve-total'), '118,70 €');
  });

  testWidgets('trop lourd pour le voyageur : l écran le dit, même à la '
      'deuxième demande', (tester) async {
    alreadySent();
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
    await pump(tester);
    await go(tester, 2);
    await tap(tester, 'shopping-reserve-offer-price');
    expect(textOf(tester, 'shopping-reserve-price-asked'), '32,10 €');
    await tap(tester, 'shopping-reserve-price-less');
    await tap(tester, 'shopping-reserve-price-less');
    await tap(tester, 'shopping-reserve-price-validate');
    expect(textOf(tester, 'shopping-reserve-price'), '30,10 €');
    expect(
      textOf(tester, 'shopping-reserve-offered'),
      'Votre prix, au lieu de 32,10 €',
    );
    // Saisie au clavier, virgule comprise.
    await tap(tester, 'shopping-reserve-offer-price');
    await tester.enterText(k('shopping-reserve-price-field'), '25,5');
    await tester.pumpAndSettle();
    await tap(tester, 'shopping-reserve-price-validate');
    expect(textOf(tester, 'shopping-reserve-price'), '25,50 €');
    // Vide : rien à valider.
    await tap(tester, 'shopping-reserve-offer-price');
    await tester.enterText(k('shopping-reserve-price-field'), '');
    await tester.pumpAndSettle();
    expect(enabled(tester, k('shopping-reserve-price-validate')), isFalse);
    Navigator.of(tester.element(k('shopping-reserve-price-field'))).pop();
    await tester.pumpAndSettle();
    await go(tester);
    expect(textOf(tester, 'shopping-reserve-total'), '101,40 €');
  });

  testWidgets('trajet sans prix : il faut en proposer un', (tester) async {
    await pump(tester, args: argsOf(trip: reserveTrip(price: null)));
    await go(tester, 2);
    expect(
      textOf(tester, 'shopping-reserve-note'),
      "Proposez d'abord un prix pour le transport.",
    );
    expect(enabled(tester, next), isFalse);
    await tap(tester, 'shopping-reserve-offer-price');
    await tester.enterText(k('shopping-reserve-price-field'), '20');
    await tester.pumpAndSettle();
    await tap(tester, 'shopping-reserve-price-validate');
    expect(enabled(tester, next), isTrue);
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
    await go(tester, 2);
    await tap(tester, 'shopping-reserve-offer-price');
    final field = tester.widget<TextField>(k('shopping-reserve-price-field'));
    final before = int.parse(field.controller!.text);
    await tap(tester, 'shopping-reserve-price-more');
    expect(int.parse(field.controller!.text), before + 500);
  });

  testWidgets('article sans prix : sa valeur à l étape du colis, et pas de '
      'total à la relecture', (tester) async {
    await pump(
      tester,
      args: argsOf(
        items: [reserveItem('Robe'), reserveItem('Sac', price: null)],
      ),
    );
    expect(find.text('Prix non lu'), findsOneWidget);
    expect(
      textOf(tester, 'shopping-reserve-note'),
      'Indiquez la valeur de votre commande.',
    );
    expect(enabled(tester, next), isFalse);
    await tester.ensureVisible(k('shopping-reserve-value-field'));
    await tester.enterText(k('shopping-reserve-value-field'), '80');
    await tester.pumpAndSettle();
    await go(tester, 3);
    expect(k('shopping-reserve-total'), findsNothing);
    expect(
      find.text("Un article n'a pas de prix : pas de total possible."),
      findsOneWidget,
    );
    expect(enabled(tester, send), isTrue);
    // Revenu au colis, la valeur tapée est toujours là.
    await tap(tester, 'shopping-reserve-review-parcel');
    expect(
      tester
          .widget<TextField>(k('shopping-reserve-value-field'))
          .controller!
          .text,
      '80',
    );
  });

  testWidgets('case douane cochée puis valeur corrigée : la case se décoche, '
      'le clavier reste', (tester) async {
    await pump(tester, args: argsOf(items: [reserveItem('Sac', price: null)]));
    await tester.enterText(k('shopping-reserve-value-field'), '600');
    await tester.pumpAndSettle();
    await go(tester, 3);
    final check = find.descendant(
      of: find.byType(CustomsNoticeCard),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    await tap(tester, 'shopping-reserve-review-parcel');
    await tester.enterText(k('shopping-reserve-value-field'), '60');
    await tester.pumpAndSettle();
    expect(
      tester
          .state<EditableTextState>(
            find.descendant(
              of: k('shopping-reserve-value-field'),
              matching: find.byType(EditableText),
            ),
          )
          .widget
          .focusNode
          .hasFocus,
      isTrue,
    );
    await tester.enterText(k('shopping-reserve-value-field'), '600');
    await tester.pumpAndSettle();
    await go(tester);
    expect(tester.widget<Checkbox>(check).value, isFalse);
    expect(enabled(tester, send), isFalse);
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
    await go(tester, 3);
    expect(textOf(tester, 'shopping-reserve-items-total'), startsWith('≈ '));
    expect(textOf(tester, 'shopping-reserve-total'), startsWith('≈ '));
  });

  testWidgets('lecteur en francs CFA : chaque prix dans sa devise', (
    tester,
  ) async {
    debugShoppingReaderCurrency = () => SupportedCurrency.xof;
    ActiveRates.setServerRates({'XOF': 655.957});
    addTearDown(ActiveRates.resetForTest);
    await pump(tester);
    expect(find.textContaining('≈ 26'), findsOneWidget);
    await go(tester, 2);
    expect(
      textOf(tester, 'shopping-reserve-reader-price'),
      allOf(startsWith('environ 21'), endsWith('F CFA')),
    );
    await go(tester);
    expect(
      textOf(tester, 'shopping-reserve-reader-total'),
      startsWith('environ 70'),
    );
  });

  testWidgets('plus de 500 € : case douane obligatoire à la relecture', (
    tester,
  ) async {
    await pump(
      tester,
      args: argsOf(items: [reserveItem('Robe de soirée', price: 564)]),
    );
    expect(find.byType(CustomsNoticeCard), findsNothing);
    await go(tester, 3);
    expect(k('shopping-reserve-customs-line'), findsNothing);
    expect(
      textOf(tester, 'shopping-reserve-note'),
      'Cochez la case pour continuer.',
    );
    expect(enabled(tester, send), isFalse);
    final check = find.descendant(
      of: find.byType(CustomsNoticeCard),
      matching: find.byType(Checkbox),
    );
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(enabled(tester, send), isTrue);
  });

  group('moyens de paiement du trajet', () {
    bool selected(WidgetTester tester, String method) => tester
        .widget<ReserveChoiceTile>(k('shopping-reserve-method-$method'))
        .selected;
    List<String> offered(WidgetTester tester) => [
      for (final t in tester.widgetList<ReserveChoiceTile>(
        find.byType(ReserveChoiceTile),
      ))
        t.title,
    ];

    Future<void> openMethods(
      WidgetTester tester, {
      required Set<BidPaymentMethod> methods,
      String currency = 'EUR',
      String traveler = 'Moussa Diallo',
    }) async {
      await pump(
        tester,
        args: argsOf(
          items: [reserveItem('Robe', price: 40, currency: currency)],
          trip: reserveTrip(
            currency: currency,
            methods: methods,
            traveler: traveler,
          ),
        ),
      );
      await go(tester, 2);
    }

    testWidgets('carte et espèces : ces deux-là, la carte choisie', (
      tester,
    ) async {
      allowCash();
      await openMethods(
        tester,
        methods: {BidPaymentMethod.cash, BidPaymentMethod.stripe},
      );
      expect(
        find.text('Ceux que Moussa accepte sur ce trajet.'),
        findsOneWidget,
      );
      expect(offered(tester), ['Par carte', 'En espèces']);
      expect(find.text('Quand Moussa aura accepté'), findsOneWidget);
      expect(find.text('À la livraison, à Abidjan'), findsOneWidget);
      expect(selected(tester, 'STRIPE'), isTrue);
      expect(selected(tester, 'CASH'), isFalse);
    });

    testWidgets('Mobile Money et espèces : les opérateurs du voyageur, relus '
        'de son trajet', (tester) async {
      allowCash();
      MobileMoneyNetwork network(String code, String label, String brand) =>
          MobileMoneyNetwork(
            code: code,
            label: label,
            brand: brand,
            country: 'CI',
          );
      when(() => announcements.getAnnouncementDetail('trip-1')).thenAnswer(
        (_) async => AnnouncementModel(
          id: 'trip-1',
          travelerId: 't-1',
          departureCity: 'Dakar',
          arrivalCity: 'Abidjan',
          departureDate: DateTime(2027, 1, 9),
          availableKg: 10,
          totalKg: 20,
          status: 'ACTIVE',
          acceptedMobileMoneyNetworks: [
            network('WAVE_CIV', 'Wave', 'WAVE'),
            network('ORANGE_CIV', 'Orange Money', 'ORANGE'),
          ],
          createdAt: DateTime(2026, 12),
          updatedAt: DateTime(2026, 12),
        ),
      );
      await openMethods(
        tester,
        currency: 'XOF',
        methods: {BidPaymentMethod.mobileMoney, BidPaymentMethod.cash},
      );
      expect(offered(tester), ['Mobile Money', 'En espèces']);
      expect(find.text('Wave, Orange Money'), findsOneWidget);
      expect(selected(tester, 'MOBILE_MONEY'), isTrue);
      await go(tester);
      expect(
        textOf(tester, 'shopping-reserve-method'),
        'Par Mobile Money, après son accord',
      );
    });

    testWidgets('opérateurs inconnus : le texte général', (tester) async {
      await openMethods(
        tester,
        currency: 'XOF',
        methods: {BidPaymentMethod.mobileMoney},
      );
      expect(
        find.text("Depuis votre numéro, ou celui d'un proche"),
        findsOneWidget,
      );
    });

    testWidgets('un seul moyen : déjà choisi, rien à toucher ; sans prénom, '
        '« le voyageur »', (tester) async {
      await openMethods(
        tester,
        methods: {BidPaymentMethod.stripe},
        traveler: '',
      );
      expect(offered(tester), ['Par carte']);
      expect(selected(tester, 'STRIPE'), isTrue);
      expect(
        find.text('Ceux que le voyageur accepte sur ce trajet.'),
        findsOneWidget,
      );
      expect(enabled(tester, next), isTrue);
      await go(tester);
      expect(find.text('Envoyer la demande'), findsOneWidget);
    });

    testWidgets('aucun moyen possible : dit au-dessus du bouton', (
      tester,
    ) async {
      await openMethods(tester, methods: const {});
      expect(offered(tester), isEmpty);
      expect(find.textContaining('Ceux que'), findsNothing);
      expect(
        textOf(tester, 'shopping-reserve-note'),
        "Ce voyageur n'accepte aucun moyen de paiement disponible ici.",
      );
      expect(enabled(tester, next), isFalse);
    });

    // Back antérieur (sans `cashAllowed`) ou interrupteur fermé.
    testWidgets('espèces jamais proposées si le back ne les autorise pas', (
      tester,
    ) async {
      await openMethods(
        tester,
        methods: {BidPaymentMethod.cash, BidPaymentMethod.stripe},
      );
      expect(offered(tester), ['Par carte']);
    });
  });

  group('espèces', () {
    testWidgets('l écran dit qui paie, où et combien, et le redit à la '
        'relecture', (tester) async {
      allowCash();
      await pump(tester);
      await go(tester, 2);
      final note = find.textContaining(
        'vous les remettez en main propre en recevant le colis, à Abidjan',
      );
      expect(note, findsNothing);
      await tap(tester, 'shopping-reserve-method-CASH');
      expect(note, findsOneWidget);
      await go(tester);
      expect(note, findsOneWidget);
      expect(textOf(tester, 'shopping-reserve-transport'), '32,10 €');
    });

    testWidgets('un proche récupère : c est lui qui paie', (tester) async {
      allowCash();
      alreadySent(method: BidPaymentMethod.cash);
      await pump(tester);
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(
        find.textContaining('la personne qui reçoit le colis les remet'),
        findsOneWidget,
      );
    });

    testWidgets('422 : elles quittent le choix, à refaire avant de relire', (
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
      await go(tester, 3);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.text('3 sur 4'), findsOneWidget);
      expect(k('shopping-reserve-method-CASH'), findsNothing);
      expect(
        tester
            .widget<ReserveChoiceTile>(k('shopping-reserve-method-STRIPE'))
            .selected,
        isTrue,
      );
      expect(k('shopping-reserve-cash-note'), findsNothing);
      expect(opened, isEmpty);
      await go(tester);
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(
        textOf(tester, 'shopping-reserve-method'),
        'Par carte, après son accord',
      );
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
      await go(tester, 3);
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
      await go(tester, 3);
      expect(
        textOf(tester, 'shopping-reserve-parcel'),
        'Zara, 1 article, 0,5 kg',
      );
      expect(textOf(tester, 'shopping-reserve-items-total'), '39,95 €');
    });

    testWidgets('articles d un colis refusé : rien à modifier', (tester) async {
      await pump(tester);
      expect(k('shopping-reserve-edit-list'), findsNothing);
    });

    testWidgets('liste vide : le bouton s éteint', (tester) async {
      await pump(tester, args: argsOf(items: const []));
      expect(k('shopping-reserve-no-items'), findsOneWidget);
      expect(k('bid-weight-value'), findsNothing);
      expect(enabled(tester, next), isFalse);
    });

    testWidgets('vidée depuis la relecture : elle le dit, rien ne part', (
      tester,
    ) async {
      reserveList.forEach(ShoppingSelectionStore.add);
      registerSelectionCubit(analytics);
      await pump(tester);
      await go(tester, 3);
      await tap(tester, 'shopping-reserve-review-parcel');
      await tap(tester, 'shopping-reserve-edit-list');
      for (final item in reserveList) {
        await tap(tester, 'shopping-selection-remove-${item.localId}');
      }
      if (k('shopping-selection-done').evaluate().isNotEmpty) {
        await tap(tester, 'shopping-selection-done');
      }
      await back(tester);
      expect(find.text('4 sur 4'), findsOneWidget);
      expect(
        textOf(tester, 'shopping-reserve-note'),
        startsWith('Aucun article de cette boutique'),
      );
      expect(k('shopping-reserve-total'), findsNothing);
      expect(enabled(tester, send), isFalse);
    });
  });

  testWidgets('voyageur qui veut un profil vérifié : la vérification à '
      'l envoi', (tester) async {
    await pump(
      tester,
      args: argsOf(trip: reserveTrip(acceptsUnverified: false)),
      user: reserveUser(kycStatus: 'NOT_STARTED'),
    );
    await go(tester, 3);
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
    await go(tester, 3);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(result(), ShoppingProposalResult.reloadTrips);
    expect(opened, isEmpty);
  });

  testWidgets('trop de demandes : le message, et la relecture reste', (
    tester,
  ) async {
    stubPropose(
      () async =>
          throw const RateLimitException('trop', kNegotiationRateLimitedCode),
    );
    await pump(tester);
    await go(tester, 3);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('4 sur 4'), findsOneWidget);
    expect(enabled(tester, send), isTrue);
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
    await go(tester, 3);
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
    await go(tester, 3);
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

  group('clavier ouvert, 360 x 640', () {
    for (final field in [
      'shopping-reserve-recipient-name',
      'shopping-reserve-recipient-phone',
    ]) {
      testWidgets('$field et « Continuer » restent visibles', (tester) async {
        await pump(
          tester,
          user: reserveUser(country: 'FR'),
          width: 360,
          height: 640,
        );
        await go(tester);
        // Clavier et barre « Terminé » (44) de `DonyKeyboardScope`.
        const keyboard = 280.0 + 44;
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tester.ensureVisible(k(field));
        await tester.showKeyboard(k(field));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(k('shopping-steps-bar'), findsNothing);

        final button = tester.getRect(next);
        expect(button.bottom, lessThanOrEqualTo(640 - keyboard));
        final input = tester.getRect(k(field));
        expect(input.bottom, lessThanOrEqualTo(button.top));
        expect(
          input.top,
          greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
        );
      });
    }
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    final lang = locale.languageCode;

    testWidgets('360 dp : une ligne par libellé ($lang)', (tester) async {
      allowCash();
      reserveList.forEach(ShoppingSelectionStore.add);
      registerSelectionCubit(analytics);
      await pump(tester, locale: locale, width: 360);
      for (var step = 0; step < 4; step++) {
        expect(tester.takeException(), isNull, reason: 'étape ${step + 1}');
        expectDonyButtonLabelsFit(tester, find.byType(ShoppingReserveScreen));
        // Bas fixe : jamais dans ce qui défile.
        expect(
          find.ancestor(
            of: step < 3 ? next : send,
            matching: find.byType(SingleChildScrollView),
          ),
          findsNothing,
        );
        if (step < 3) await go(tester);
      }
      await tap(tester, 'shopping-reserve-review-method');
      await tap(tester, 'shopping-reserve-offer-price');
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(tester, find.byType(BottomSheet));
    });

    for (final (mode, theme, scale) in [
      ('grand texte', AppTheme.light(), 1.5),
      ('très grand texte', AppTheme.light(), 2.0),
      ('sombre', AppTheme.dark(), 1.0),
    ]) {
      testWidgets('360 x 640, $mode : rien ne déborde ($lang)', (tester) async {
        allowCash();
        debugShoppingReaderCurrency = () => SupportedCurrency.xof;
        ActiveRates.setServerRates({'XOF': 655.957});
        addTearDown(ActiveRates.resetForTest);
        await pump(
          tester,
          args: argsOf(
            items: [...reserveList, reserveItem('Sac', price: null)],
          ),
          user: reserveUser(country: 'FR'),
          locale: locale,
          width: 360,
          height: 640,
          textScale: scale,
          theme: theme,
        );
        await tester.ensureVisible(k('shopping-reserve-value-field'));
        await tester.enterText(k('shopping-reserve-value-field'), '600');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'colis');
        await go(tester);
        await tester.enterText(
          k('shopping-reserve-recipient-name'),
          'Ibrahim Koné',
        );
        await tester.enterText(
          k('shopping-reserve-recipient-phone'),
          '0544210987',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'personne');
        await go(tester);
        await tap(tester, 'shopping-reserve-method-CASH');
        expect(tester.takeException(), isNull, reason: 'paiement');
        await go(tester);
        expect(tester.takeException(), isNull, reason: 'relecture');
        expect(send, findsOneWidget);
      });
    }
  }
}

/// Cubit de « Ma liste », sans téléchargement.
void registerSelectionCubit(AnalyticsService analytics) =>
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, FakeShoppingImages()),
    );
