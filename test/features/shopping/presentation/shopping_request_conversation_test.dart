// Un seul écran pour la demande d'un achat en ligne et la conversation de son
// colis : les deux entrées (demande, Messages), les droits (micro, appel), le
// voyageur, la messagerie coupée, et les conversations qui ne changent pas.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/screens/bid_negotiation_thread_screen.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_bid_decision_bar.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_consent_test_helpers.dart';
import '../../../helpers/shopping_deal_test_helpers.dart';
import '../../../helpers/shopping_option_test_helpers.dart'
    show readyShoppingOption, registerShoppingOptionFakes;
import '../../../helpers/shopping_request_test_helpers.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _settle = Duration(milliseconds: 600);

void main() {
  late ShoppingDealFakes fakes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    ShoppingDealFakes.registerFallbacks();
  });

  setUp(() async {
    await getIt.reset();
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(true);
    resetShoppingConsentMemory();
    DonySnackbar.clearDedup();
    fakes = ShoppingDealFakes()..register();
    fakes.conversation(ConversationOpenSuccess(dealConversation()));
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  Finder k(String key) => find.byKey(Key(key));
  Finder text(String value) => find.byWidgetPredicate(
    (w) => w is Text && (w.data ?? '').replaceAll('\u00A0', ' ') == value,
  );

  final offer = requestThread(
    myTurn: true,
    gross: 40,
    messages: [requestProposal, requestCounter('t-1', 40)],
  );

  Future<GoRouter> pump(
    WidgetTester tester, {
    BidNegotiation? thread,
    BidNegotiationState? state,
    Stream<BidNegotiationState>? states,
    ConversationModel? from,
    Size size = const Size(400, 1200),
    Locale locale = AppL10n.fr,
    double textScale = 1,
    double keyboard = 0,
    Widget Function(Widget child)? wrap,
  }) => pumpShoppingDeal(
    tester,
    fakes,
    thread: thread,
    state: state,
    states: states,
    from: from,
    size: size,
    locale: locale,
    textScale: textScale,
    keyboard: keyboard,
    wrap: wrap,
    routes: [
      GoRoute(
        path: '/bids/:id',
        builder: (_, _) => const Scaffold(body: Text('fiche du colis')),
      ),
      GoRoute(
        path: '/profile/public',
        builder: (_, _) => const Scaffold(body: Text('profil')),
      ),
      GoRoute(
        path: '/bids/:id/accepted',
        builder: (_, _) => const Scaffold(body: Text('colis confirmé')),
      ),
    ],
  );

  group('ouverte depuis Messages ou une notification', () {
    testWidgets('achat en ligne : le même écran que depuis la demande, la '
        'conversation tout de suite', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      fakes.messages([dealMessage('a', 'Bonjour', DateTime.utc(2026, 12, 24))]);
      await pump(tester, states: states.stream, from: dealConversation());
      expect(find.text('Bonjour'), findsOneWidget);
      expect(k('shopping-request-loading'), findsOneWidget);
      expect(k('chat-trip-banner'), findsNothing);
      expect(fakes.askedFor<BidNegotiationFetchRequested>(), hasLength(1));
      // La conversation est là : elle n'est pas relue.
      expect(fakes.opened, isEmpty);

      states.add(BidNegotiationLoaded(offer));
      await tester.pump();
      await tester.pump(_settle);
      expect(k('shopping-request-loading'), findsNothing);
      expect(k('shopping-request-summary'), findsOneWidget);
      expect(text('Vous acceptez 40 € ?'), findsOneWidget);
      expect(find.text('Bonjour'), findsOneWidget);
      expect(k('chat-shopping-negotiation-banner'), findsNothing);
      await tester.tap(k('nego-accept-btn'));
      await tester.pump();
      expect(fakes.askedFor<BidNegotiationAcceptRequested>(), hasLength(1));
      // Une ouverture, une mesure, même quand la demande arrive après.
      expect(fakes.loggedAs('conversation_opened'), hasLength(1));
      expect(fakes.loggedAs('shopping_thread_chat_opened'), isEmpty);
    });

    testWidgets('ancien back (sans la nature du colis) : la conversation '
        'd avant, bandeau « Commande en discussion » compris', (tester) async {
      await pump(tester, thread: offer, from: dealConversation(kind: null));
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.byType(BidNegotiationThreadScreen), findsNothing);
      expect(k('chat-shopping-negotiation-banner'), findsOneWidget);
      expect(k('chat-trip-banner'), findsOneWidget);
      expect(k('shopping-request-summary'), findsNothing);
      expect(k('chat-deal-bar'), findsNothing);
      expect(find.text('Voyageur'), findsOneWidget);
    });

    testWidgets('colis ordinaire : la conversation d avant', (tester) async {
      await pump(
        tester,
        thread: offer,
        from: dealConversation(kind: 'STANDARD', status: 'ACCEPTED'),
      );
      expect(find.byType(BidNegotiationThreadScreen), findsNothing);
      expect(k('chat-trip-banner'), findsOneWidget);
      expect(k('chat-deal-bar'), findsNothing);
    });

    testWidgets('demande illisible : la conversation s affiche comme une '
        'autre, et la demande se relit au retour', (tester) async {
      await pump(
        tester,
        state: const BidNegotiationError(OfflineException()),
        from: dealConversation(),
      );
      expect(k('chat-composer-field'), findsOneWidget);
      expect(k('chat-trip-banner'), findsOneWidget);
      expect(k('nego-error'), findsNothing);
      final asked = fakes.askedFor<BidNegotiationFetchRequested>().length;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(
        fakes.askedFor<BidNegotiationFetchRequested>().length,
        greaterThan(asked),
      );
    });
  });

  group('droits', () {
    testWidgets('avant le paiement : photos permises, micro grisé qui '
        's explique, aucun appel', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, thread: requestThread());
      expect(find.byTooltip('Appeler'), findsNothing);
      expect(
        tester.getSemantics(k('chat-attach-button')),
        isSemantics(label: 'Envoyer une photo', isButton: true),
      );
      handle.dispose();
      await tester.tap(k('chat-mic-button'));
      await tester.pump();
      await tester.pump(_settle);
      // En espèces, le transport se paie à la livraison : la confirmation ouvre
      // les vocaux, pas le paiement.
      expect(find.text('Messages vocaux pas encore ouverts'), findsOneWidget);
      expect(
        find.text(
          "Les messages vocaux et les appels s'ouvrent une fois la demande "
          'confirmée.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('paiement'), findsNothing);
      expect(fakes.recorder.started, 0);
    });

    testWidgets('transport payé : appel visible, le micro enregistre', (
      tester,
    ) async {
      fakes.messages(
        const [],
        conversation: dealConversation(
          call: true,
          voice: true,
          status: 'ACCEPTED',
        ),
        voice: true,
      );
      await pump(tester, thread: requestThread(status: 'ACCEPTED'));
      expect(find.byTooltip('Appeler'), findsOneWidget);
      await tester.tap(k('chat-mic-button'));
      await tester.pump();
      await tester.pump();
      expect(fakes.recorder.started, 1);
      await tester.pump(_settle);
    });

    testWidgets('la conversation est relue une fois par changement de statut, '
        'jamais si elle le connaît déjà', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      int read() => fakes.chatted.whereType<ChatBidDecided>().length;
      await pump(tester, thread: requestThread(), states: states.stream);
      expect(read(), 0);
      for (var i = 0; i < 2; i++) {
        states.add(BidNegotiationLoaded(requestThread(status: 'ACCEPTED')));
        await tester.pump();
        states.add(
          BidNegotiationLoaded(
            requestThread(status: 'ACCEPTED', orderBefore: DateTime(2027)),
          ),
        );
        await tester.pump();
      }
      expect(read(), 1);
    });
  });

  testWidgets('le nom ouvre le profil, avec ou sans la conversation', (
    tester,
  ) async {
    const known = BidNegotiation(
      bidId: 'bid1',
      announcementId: 'ann1',
      status: 'NEGOTIATING',
      counterpartyName: 'Moussa Diallo',
      counterpartyId: 'other',
      parcelKind: 'SHOPPING',
      messages: [requestProposal],
    );
    for (final conversation in [
      ConversationOpenSuccess(dealConversation()),
      const ConversationOpenError(OfflineException()),
    ]) {
      fakes.conversation(conversation);
      await pump(tester, thread: known);
      await tester.tap(find.text('Moussa Diallo'));
      await tester.pumpAndSettle();
      expect(find.text('profil'), findsOneWidget);
    }
  });

  group('messagerie coupée par l équipe', () {
    testWidgets('le bandeau habituel à la place de la saisie, la décision '
        'reste', (tester) async {
      final auth = _MockAuthBloc();
      when(() => auth.isClosed).thenReturn(false);
      final now = DateTime.now();
      whenListen(
        auth,
        const Stream<AuthState>.empty(),
        initialState: AuthAuthenticated(
          UserModel(
            id: 'u-1',
            roles: const ['SENDER'],
            kycStatus: 'VERIFIED',
            status: 'ACTIVE',
            messagingMutedUntil: now.add(const Duration(days: 2)),
          ),
        ),
      );
      await pump(
        tester,
        thread: offer,
        size: const Size(360, 640),
        wrap: (child) =>
            BlocProvider<AuthBloc>.value(value: auth, child: child),
      );
      expect(tester.takeException(), isNull);
      expect(k('chat-messaging-muted'), findsOneWidget);
      expect(k('chat-composer-field'), findsNothing);
      await tester.tap(k('nego-accept-btn'));
      await tester.pump();
      expect(fakes.askedFor<BidNegotiationAcceptRequested>(), hasLength(1));

      await pump(
        tester,
        thread: requestThread(),
        wrap: (child) =>
            BlocProvider<AuthBloc>.value(value: auth, child: child),
      );
      expect(k('chat-quick-replies'), findsNothing);
    });
  });

  testWidgets('messages en route, puis illisibles : rien ne déborde sous un '
      'résumé déplié, sur un petit écran', (tester) async {
    for (final state in [
      const ChatLoading(),
      const ChatError(OfflineException()),
    ]) {
      fakes.chatState(state);
      await pump(
        tester,
        thread: requestThread(
          role: 'TRAVELER',
          myTurn: true,
          net: 30,
          traveler: 'Awa Koné',
        ),
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull, reason: '$state');
      expect(k('nego-accept-btn'), findsOneWidget);
    }
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('fil fermé à l écriture : il se lit, la barre dit pourquoi', (
    tester,
  ) async {
    final closed = dealConversation(readOnly: true, status: 'REJECTED');
    fakes.conversation(ConversationOpenSuccess(closed));
    await pump(
      tester,
      thread: requestThread(
        status: 'NEGOTIATION_CLOSED',
        messages: [requestProposal, requestReject('t-1')],
      ),
    );
    expect(find.text('Moussa ne peut pas prendre votre colis'), findsOneWidget);
    expect(k('chat-quick-replies'), findsNothing);
  });

  group('C1, le voyageur', () {
    final demand = requestThread(
      role: 'TRAVELER',
      myTurn: true,
      traveler: 'Awa Koné',
      messages: const [
        BidNegotiationMessage(
          id: 'm1',
          kind: BidNegotiationMessageKind.proposal,
          authorId: 'u-1',
          proposedGrossEur: 32.1,
          proposedNetEur: 30,
          body: 'Tout tient dans un petit carton.',
        ),
      ],
      net: 30,
    );

    setUp(() {
      final shopping = registerShoppingConsentFakes();
      when(
        () => shopping.tripOption('ann1'),
      ).thenAnswer((_) async => readyShoppingOption);
      registerShoppingOptionFakes(shopping: shopping);
      fakes.register();
      fakes.conversation(
        ConversationOpenSuccess(dealConversation(fromTraveler: true)),
      );
    });

    testWidgets(
      'résumé déplié, son net, ce à quoi il s engage, et sa réponse',
      (tester) async {
        await pump(tester, thread: demand);
        expect(find.text('Attend votre réponse'), findsOneWidget);
        expect(find.text("Demande d'Awa"), findsOneWidget);
        expect(find.text('Tout tient dans un petit carton.'), findsOneWidget);
        expect(text('Pour vous : 30 €'), findsOneWidget);
        expect(text('30 € pour vous'), findsOneWidget);
        expect(find.textContaining('32,10'), findsNothing);
        expect(k('shopping-decision-address'), findsOneWidget);
        expect(find.text('Vous ouvrez et vérifiez le colis'), findsOneWidget);
        expect(k('shopping-decision-commitment'), findsOneWidget);
        expect(
          find.text(
            'Le carton arrive chez vous vers le 29\u00A0déc., 7 jours avant '
            'votre départ',
          ),
          findsOneWidget,
        );
        expect(k('chat-quick-replies'), findsNothing);
        // Une adresse est à l'écran : jamais dans le replay.
        expect(
          find.ancestor(
            of: k('shopping-decision-address'),
            matching: find.byType(DonyReplayMask),
          ),
          findsWidgets,
        );
        await tester.tap(k('nego-accept-btn'));
        await tester.pump(_settle);
        await tester.pump(_settle);
        expect(consentSheetTitle, findsNothing);
        expect(fakes.askedFor<BidNegotiationAcceptRequested>(), hasLength(1));
      },
    );

    testWidgets('accepté : la discussion reste, le client doit payer', (
      tester,
    ) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(tester, thread: demand, states: states.stream);
      states.add(
        BidNegotiationLoaded(
          requestThread(
            role: 'TRAVELER',
            status: 'AWAITING_PAYMENT',
            traveler: 'Awa Koné',
            net: 30,
          ),
          action: BidNegotiationAction.accepted,
        ),
      );
      await tester.pump();
      await tester.pump(_settle);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.text('Awa doit payer le transport'), findsOneWidget);
      // Il a répondu : le résumé se replie seul.
      expect(k('shopping-request-details'), findsNothing);
      expect(k('nego-pay-btn'), findsNothing);
    });

    testWidgets('demande déjà payée : la barre Accepter / Refuser habituelle, '
        'une seule fois', (tester) async {
      fakes.conversation(
        ConversationOpenSuccess(
          dealConversation(fromTraveler: true, status: 'PAYMENT_ESCROWED'),
        ),
      );
      await pump(
        tester,
        thread: requestThread(
          role: 'TRAVELER',
          status: 'PAYMENT_ESCROWED',
          traveler: 'Awa Koné',
        ),
      );
      expect(find.byType(ChatBidDecisionBar), findsOneWidget);
      expect(find.text('Attend votre confirmation'), findsOneWidget);
    });

    testWidgets('espèces : les frais se règlent dans la discussion, bouton '
        'seul au clavier', (tester) async {
      final cash = requestThread(
        role: 'TRAVELER',
        status: 'PENDING',
        gross: 40,
        net: 37.4,
        traveler: 'Awa Koné',
        method: BidPaymentMethod.cash,
      );
      await pump(tester, thread: cash, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      expect(k('nego-settle-commission-btn'), findsOneWidget);
      expect(text('Frais de service Yadony : 2,60 €'), findsOneWidget);
      expect(k('nego-decline-parcel-btn'), findsOneWidget);
      expect(
        tester.getSize(k('chat-deal-bar')).height,
        lessThanOrEqualTo(640 * 0.36),
      );
      expect(find.byType(ChatBidDecisionBar), findsNothing);
      await pump(
        tester,
        thread: cash,
        size: const Size(360, 640),
        keyboard: 280,
      );
      expect(tester.takeException(), isNull);
      expect(k('nego-settle-commission-btn'), findsOneWidget);
      expect(k('nego-decline-parcel-btn'), findsNothing);
    });

    testWidgets('sans son net (ancien back) : aucun montant, jamais le brut', (
      tester,
    ) async {
      await pump(
        tester,
        thread: requestThread(
          role: 'TRAVELER',
          myTurn: true,
          traveler: 'Awa Koné',
        ),
      );
      expect(find.textContaining('32,10'), findsNothing);
      expect(find.text('Attend votre réponse'), findsNWidgets(2));
    });

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('360 dp (${locale.languageCode}) : trois boutons sur une '
          'ligne, sous le tiers de l écran, rien ne déborde', (tester) async {
        const size = Size(360, 640);
        await pump(tester, thread: demand, size: size, locale: locale);
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, k('chat-deal-bar'));
        expect(
          tester.getTopLeft(k('nego-reject-btn')).dy,
          tester.getTopLeft(k('nego-accept-btn')).dy,
        );
        expect(
          tester.getSize(k('chat-deal-bar')).height,
          lessThanOrEqualTo(640 / 3),
        );
        // Grand texte : « Accepter » en pleine largeur, au-dessus des autres,
        // jamais un libellé rétréci.
        await pump(
          tester,
          thread: demand,
          size: size,
          locale: locale,
          textScale: 1.5,
        );
        expect(tester.takeException(), isNull);
        expectDonyButtonLabelsFit(tester, k('chat-deal-bar'));
        expect(
          tester.getTopLeft(k('nego-accept-btn')).dy,
          lessThan(tester.getTopLeft(k('nego-reject-btn')).dy),
        );
        await pump(
          tester,
          thread: demand,
          size: size,
          locale: locale,
          textScale: 1.5,
          keyboard: 280,
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(k('chat-composer-pill')).bottom,
          lessThanOrEqualTo(360),
        );
      });
    }
  });

  testWidgets('colis ordinaire négocié : son écran, sans conversation', (
    tester,
  ) async {
    await pump(tester, thread: requestThread(shopping: false, myTurn: true));
    expect(find.byType(ChatScreen), findsNothing);
    expect(k('nego-hero'), findsOneWidget);
    expect(k('nego-accept-btn'), findsOneWidget);
    expect(find.text('Contre-proposer'), findsOneWidget);
    expect(fakes.opened, isEmpty);
    expect(k('shopping-items-row-item-1'), findsNothing);
  });
}
