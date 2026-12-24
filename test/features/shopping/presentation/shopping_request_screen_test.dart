// « Votre demande » : l'écran de la discussion d'un achat en ligne, vu par le
// client, à chaque moment de sa demande.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/screens/bid_negotiation_thread_screen.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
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
import '../../../helpers/error_reporting_test_doubles.dart';
import '../../../helpers/reached_steps_recorder.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_request_test_helpers.dart';

class _MockNegotiationBloc
    extends MockBloc<BidNegotiationEvent, BidNegotiationState>
    implements BidNegotiationBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockAcceptance
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

class _MockConversationOpen
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

const _settle = Duration(milliseconds: 600);

void main() {
  late _MockNegotiationBloc bloc;
  late _MockConversationOpen conversation;
  late List<BidNegotiationEvent> events;
  late List<String> visited;
  late List<Object?> searches;
  late bool paid;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    registerFallbackValue(const BidNegotiationFetchRequested('fallback'));
    registerFallbackValue(const ConversationOpenRequested('fallback'));
  });

  setUp(() async {
    await getIt.reset();
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(true);
    registerNoopErrorReporting();
    DonySnackbar.clearDedup();
    debugShoppingReaderCurrency = () => null;
    bloc = _MockNegotiationBloc();
    conversation = _MockConversationOpen();
    whenListen(
      conversation,
      const Stream<ConversationOpenState>.empty(),
      initialState: const ConversationOpenInitial(),
    );
    final payment = _MockPaymentBloc();
    when(() => payment.state).thenReturn(const PaymentInitial());
    getIt
      ..registerFactory<PaymentBloc>(() => payment)
      ..registerFactory<ConversationOpenBloc>(() => conversation);
    events = [];
    visited = [];
    searches = [];
    paid = true;
    when(() => bloc.add(any())).thenAnswer(
      (i) => events.add(i.positionalArguments.first as BidNegotiationEvent),
    );
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    debugShoppingReaderCurrency = null;
    await getIt.reset();
  });

  Future<GoRouter> pump(
    WidgetTester tester,
    BidNegotiation thread, {
    Stream<BidNegotiationState>? states,
    Locale locale = AppL10n.fr,
    double width = 400,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width * 3, 1800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(
      bloc,
      states ?? const Stream<BidNegotiationState>.empty(),
      initialState: BidNegotiationLoaded(thread),
    );
    final acceptance = _MockAcceptance();
    when(() => acceptance.state).thenReturn(acs.BidAcceptanceInitial());
    Widget page(GoRouterState s, String text) {
      visited.add(s.uri.path);
      return Scaffold(body: Text(text));
    }

    final router = GoRouter(
      initialLocation: '/bids/bid1/negotiation',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, s) => page(s, 'liste'),
          routes: [
            GoRoute(
              path: 'bids/bid1/negotiation',
              builder: (_, _) =>
                  const BidNegotiationThreadScreen(bidId: 'bid1'),
            ),
          ],
        ),
        GoRoute(
          path: '/bids/:id/mobile-money/awaiting',
          builder: (context, s) {
            visited.add(s.uri.path);
            return Scaffold(
              body: TextButton(
                onPressed: () => context.pop(paid),
                child: const Text('fin du paiement'),
              ),
            );
          },
        ),
        GoRoute(
          path: kShoppingAddressRoute,
          builder: (_, s) => page(s, 'adresse'),
        ),
        GoRoute(
          path: kShoppingTripsRoute,
          builder: (_, s) {
            searches.add(s.extra);
            return page(s, 'voyageurs');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<BidNegotiationBloc>.value(value: bloc),
          BlocProvider<BidAcceptanceBloc>.value(value: acceptance),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump(_settle);
    visited.clear();
    return router;
  }

  Finder k(String key) => find.byKey(Key(key));
  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!.replaceAll('\u00A0', ' ');
  List<T> added<T>() => events.whereType<T>().toList();
  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(k(key));
    await tester.tap(k(key));
    await tester.pump(_settle);
    await tester.pump(_settle);
  }

  DateTime inHours(int hours) =>
      DateTime.now().toUtc().add(Duration(hours: hours));

  group('en attente', () {
    testWidgets('ce qui suivra, l heure de relance, écrire et annuler', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        requestThread(
          replyDueAt: inHours(20),
          orderBefore: DateTime(2026, 12, 27),
        ),
      );
      expect(find.text('Votre demande'), findsOneWidget);
      expect(find.bySemanticsLabel('Étape 2 sur 3 : Réserver'), findsOneWidget);
      expect(find.text('Moussa regarde votre liste'), findsOneWidget);
      expect(
        find.text(
          "Nous vous prévenons dès sa réponse. Ne payez rien chez Zara d'ici "
          'là.',
        ),
        findsOneWidget,
      );
      expect(find.text('Vous payez le transport'), findsOneWidget);
      expect(find.text('Vous recevez son adresse'), findsOneWidget);
      expect(find.text('Vous commandez chez Zara'), findsOneWidget);
      expect(find.text("Jusqu'au 27 déc."), findsOneWidget);
      final due = tester.widget<Text>(
        find.descendant(
          of: k('shopping-request-reply-due'),
          matching: find.byType(Text),
        ),
      );
      expect(due.data, startsWith('Sans accord '));
      expect(due.data, endsWith('nous vous proposerons un autre voyageur.'));
      expect(k('nego-accept-btn'), findsNothing);
      expect(find.text('Trouver un autre voyageur'), findsNothing);
      handle.dispose();
    });

    testWidgets('ancien back : ni heure ni dernier jour, rien ne casse', (
      tester,
    ) async {
      await pump(tester, requestThread());
      expect(k('shopping-request-reply-due'), findsNothing);
      expect(find.textContaining("Jusqu'au"), findsNothing);
      expect(find.text('Vous pourrez alors commander'), findsOneWidget);
    });

    testWidgets('espèces : rien à payer dans l app, le voyageur confirme', (
      tester,
    ) async {
      await pump(tester, requestThread(method: BidPaymentMethod.cash));
      expect(find.text('Vous payez le transport'), findsNothing);
      expect(find.text('Moussa confirme le colis'), findsOneWidget);
      expect(k('shopping-cash-notice'), findsOneWidget);
    });

    testWidgets('« Écrire à Moussa » ouvre la conversation du colis', (
      tester,
    ) async {
      await pump(tester, requestThread());
      expect(find.text('Écrire à Moussa'), findsOneWidget);
      // Une seule entrée vers la conversation.
      expect(k('nego-shopping-chat-btn'), findsNothing);
      await tap(tester, 'shopping-request-write');
      verify(
        () =>
            conversation.add(any(that: isA<ShoppingThreadChatOpenRequested>())),
      ).called(1);
    });

    testWidgets('annuler : confirmation, puis l écran reste et le dit', (
      tester,
    ) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(tester, requestThread(), states: states.stream);
      await tap(tester, 'nego-cancel-btn');
      expect(find.text('Annuler votre demande ?'), findsOneWidget);
      expect(
        find.text("Rien n'a été payé. Nous prévenons Moussa."),
        findsOneWidget,
      );
      await tap(tester, 'nego-cancel-keep');
      expect(added<BidNegotiationCancelRequested>(), isEmpty);
      await tap(tester, 'nego-cancel-btn');
      await tap(tester, 'nego-cancel-confirm');
      expect(added<BidNegotiationCancelRequested>(), hasLength(1));

      states.add(
        BidNegotiationLoaded(
          requestThread(
            status: 'NEGOTIATION_CLOSED',
            messages: [requestProposal, requestReject('u-1')],
          ),
          action: BidNegotiationAction.cancelled,
        ),
      );
      await tester.pump();
      await tester.pump(_settle);
      expect(find.text('Vous avez arrêté cette demande'), findsOneWidget);
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });
  });

  testWidgets('24 heures sans accord : un autre voyageur, sans fermer', (
    tester,
  ) async {
    await pump(tester, requestThread(replyDueAt: inHours(-2)));
    expect(find.text("Moussa n'a pas encore accepté"), findsOneWidget);
    expect(find.textContaining("n'a pas répondu"), findsNothing);
    // Le back ferme la demande au bout de 7 jours : on ne promet pas plus.
    expect(find.textContaining('reste ouverte 7 jours'), findsOneWidget);
    expect(k('shopping-request-reply-due'), findsNothing);
    expect(k('nego-cancel-btn'), findsOneWidget);
    await tester.tap(find.text('Trouver un autre voyageur'));
    await tester.pumpAndSettle();
    expect(find.text('voyageurs'), findsOneWidget);
    expect(
      (searches.single! as ShoppingTripsArgs).draft.items.single.name,
      'Robe en lin',
    );
    expect(events.whereType<BidNegotiationCancelRequested>(), isEmpty);
  });

  testWidgets('24 heures, Shopping fermé pour ce compte : attendre, sans '
      'parler d un autre voyageur', (tester) async {
    setShoppingAccountFlag(false);
    await pump(tester, requestThread(replyDueAt: inHours(-2)));
    expect(find.textContaining("quelqu'un d'autre"), findsNothing);
    expect(find.textContaining('Vous pouvez encore attendre'), findsOneWidget);
    expect(find.text('Trouver un autre voyageur'), findsNothing);
  });

  group('autre prix du voyageur', () {
    BidNegotiation offer({String? body, bool canCounter = true}) =>
        requestThread(
          myTurn: true,
          gross: 40,
          canCounter: canCounter,
          messages: [
            requestProposal,
            requestCounter('t-1', 40, body: body),
          ],
        );

    testWidgets('les deux prix, ses mots, et trois réponses', (tester) async {
      await pump(tester, offer(body: 'Il me reste peu de place.'));
      expect(textOf(tester, 'shopping-request-title'), contains('40 €'));
      expect(find.text('« Il me reste peu de place. »'), findsOneWidget);
      expect(textOf(tester, 'shopping-request-mine'), '32,10 €');
      expect(textOf(tester, 'shopping-request-theirs'), '40 €');
      expect(textOf(tester, 'shopping-request-with-items'), '115,90 €');
      await tap(tester, 'nego-accept-btn');
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
      await tap(tester, 'nego-reject-btn');
      expect(added<BidNegotiationRejectRequested>(), hasLength(1));
      await tap(tester, 'nego-counter-btn');
      expect(k('nego-counter-submit'), findsOneWidget);
    });

    testWidgets('article dans une autre devise : « ≈ » devant le total', (
      tester,
    ) async {
      await pump(
        tester,
        requestThread(
          myTurn: true,
          gross: 40,
          messages: [requestProposal, requestCounter('t-1', 40)],
          items: [shoppingTestItem(priceCurrency: 'GBP')],
        ),
      );
      expect(textOf(tester, 'shopping-request-with-items'), '≈ 115,90 €');
    });

    testWidgets('plus de contre-offre possible : le bouton s efface', (
      tester,
    ) async {
      await pump(tester, offer(canCounter: false));
      expect(k('nego-counter-btn'), findsNothing);
      expect(k('nego-accept-btn'), findsOneWidget);
    });

    testWidgets('accepté en espèces : l écran reste, et dit d attendre', (
      tester,
    ) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(tester, offer(), states: states.stream);
      states.add(
        BidNegotiationLoaded(
          requestThread(status: 'PENDING', method: BidPaymentMethod.cash),
          action: BidNegotiationAction.accepted,
        ),
      );
      await tester.pump();
      await tester.pump(_settle);
      expect(find.text("Moussa est d'accord sur le prix"), findsOneWidget);
      expect(
        find.text(
          'Le colis doit encore être confirmé. Ne commandez rien chez Zara '
          'avant.',
        ),
        findsOneWidget,
      );
      expect(k('nego-pay-btn'), findsNothing);
      expect(k('shopping-request-address'), findsNothing);
    });
  });

  group('fermée', () {
    testWidgets('refus du voyageur : rien payé, un autre voyageur', (
      tester,
    ) async {
      await pump(
        tester,
        requestThread(
          status: 'NEGOTIATION_CLOSED',
          messages: [requestProposal, requestReject('t-1')],
        ),
      );
      expect(
        find.text('Moussa ne peut pas prendre votre colis'),
        findsOneWidget,
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });

    testWidgets('refus après le paiement : jamais « rien payé »', (
      tester,
    ) async {
      await pump(
        tester,
        requestThread(
          status: 'REJECTED',
          messages: const [requestProposal, requestAccept],
        ),
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsNothing);
      expect(
        find.text(
          "Rien n'a été commandé. Le transport que vous avez payé vous est "
          'rendu.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Shopping plus visible pour ce compte : aucun bouton', (
      tester,
    ) async {
      setShoppingAccountFlag(false);
      await pump(tester, requestThread(status: 'NEGOTIATION_CLOSED'));
      expect(find.text('Cette demande est fermée'), findsOneWidget);
      expect(find.byType(DonyButton), findsNothing);
    });
  });

  testWidgets('accord du voyageur vu par le client : mesuré ; en attente, '
      'rien', (tester) async {
    final steps = recordReachedSteps();
    await pump(tester, requestThread());
    expect(steps, isEmpty);
    await pump(tester, requestThread(status: 'AWAITING_PAYMENT'));
    expect(steps, ['agreed']);
    await pump(tester, requestThread(status: 'ACCEPTED'));
    expect(steps, ['agreed', 'booked']);
  });

  group('à payer', () {
    testWidgets('prix du voyageur, frais, transport, moyen déjà choisi', (
      tester,
    ) async {
      await pump(tester, requestThread(status: 'AWAITING_PAYMENT'));
      expect(find.text('Moussa a accepté'), findsOneWidget);
      expect(find.text('Prix du voyageur, 1,5 kg'), findsOneWidget);
      expect(textOf(tester, 'shopping-request-net'), '30 €');
      expect(textOf(tester, 'shopping-request-fee'), '2,10 €');
      expect(textOf(tester, 'shopping-request-total'), '32,10 €');
      expect(find.text('Par carte'), findsOneWidget);
      expect(find.text('Choisi quand vous avez réservé'), findsOneWidget);
      expect(
        find.text('Vos articles se paient ensuite, chez Zara.'),
        findsOneWidget,
      );
      await tap(tester, 'nego-pay-btn');
      expect(added<BidNegotiationCheckoutRequested>(), hasLength(1));
    });

    testWidgets('sans le détail des frais : le total seul, rien de recalculé', (
      tester,
    ) async {
      await pump(tester, requestThread(status: 'AWAITING_PAYMENT', fee: null));
      expect(k('shopping-request-net'), findsNothing);
      expect(textOf(tester, 'shopping-request-total'), '32,10 €');
    });

    testWidgets('payé par Mobile Money : l adresse, avant le site', (
      tester,
    ) async {
      final router = await pump(
        tester,
        requestThread(
          status: 'AWAITING_PAYMENT',
          method: BidPaymentMethod.mobileMoney,
        ),
      );
      expect(find.text('Par Mobile Money'), findsOneWidget);
      await tester.tap(k('nego-pay-btn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fin du paiement'));
      await tester.pumpAndSettle();
      expect(find.text('adresse'), findsOneWidget);
      expect(router.state.uri.path, '/shopping/adresse/bid1');
    });

    testWidgets('paiement abandonné : la demande est relue', (tester) async {
      paid = false;
      await pump(
        tester,
        requestThread(
          status: 'AWAITING_PAYMENT',
          method: BidPaymentMethod.mobileMoney,
        ),
      );
      await tester.tap(k('nego-pay-btn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fin du paiement'));
      await tester.pumpAndSettle();
      expect(find.text('Moussa a accepté'), findsOneWidget);
      expect(added<BidNegotiationRefreshRequested>(), isNotEmpty);
    });
  });

  testWidgets('payé, pas encore confirmé : ne rien commander, pas d adresse', (
    tester,
  ) async {
    await pump(tester, requestThread(status: 'PAYMENT_ESCROWED'));
    expect(find.text('Transport payé'), findsOneWidget);
    expect(find.textContaining('Ne commandez rien chez Zara'), findsOneWidget);
    expect(find.text('Moussa confirme le colis'), findsOneWidget);
    expect(k('shopping-request-address'), findsNothing);
    expect(k('shopping-request-write'), findsOneWidget);
  });

  testWidgets('place réservée : « Voir l adresse »', (tester) async {
    await pump(tester, requestThread(status: 'ACCEPTED'));
    expect(find.text('Votre place est réservée'), findsOneWidget);
    await tester.tap(k('shopping-request-address'));
    await tester.pumpAndSettle();
    expect(find.text('adresse'), findsOneWidget);
  });

  testWidgets('prénom inconnu : jamais « de le voyageur »', (tester) async {
    await pump(tester, requestThread(traveler: null));
    expect(find.text('Le voyageur regarde votre liste'), findsOneWidget);
    expect(find.text('Écrire au voyageur'), findsOneWidget);
  });

  final moments = <String, BidNegotiation>{
    'en attente': requestThread(
      replyDueAt: DateTime.now().toUtc().add(const Duration(hours: 20)),
      orderBefore: DateTime(2026, 12, 27),
    ),
    '24 h': requestThread(
      replyDueAt: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
    ),
    'autre prix': requestThread(
      myTurn: true,
      gross: 1234.56,
      messages: [requestProposal, requestCounter('t-1', 1234.56)],
    ),
    'fermée': requestThread(status: 'NEGOTIATION_CLOSED'),
    'à payer': requestThread(status: 'AWAITING_PAYMENT', gross: 1234.56),
    'espèces': requestThread(status: 'PENDING', method: BidPaymentMethod.cash),
    'payée': requestThread(status: 'PAYMENT_ESCROWED'),
    'réservée': requestThread(status: 'ACCEPTED'),
  };
  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final MapEntry(key: name, value: thread) in moments.entries) {
      testWidgets('360 dp, $name (${locale.languageCode}) : une ligne par '
          'bouton, rien ne déborde', (tester) async {
        await pump(tester, thread, locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(
          tester,
          find.byType(BidNegotiationThreadScreen),
        );
        await pump(tester, thread, locale: locale, width: 360, textScale: 1.5);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
