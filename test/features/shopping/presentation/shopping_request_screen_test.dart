// La demande d'un achat en ligne vue par le client : la conversation du colis,
// avec son résumé, ses étapes et sa barre de décision, à chaque moment.
import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/screens/bid_negotiation_thread_screen.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_reached_log.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_deal_test_helpers.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_request_test_helpers.dart';

const _settle = Duration(milliseconds: 600);

void main() {
  late ShoppingDealFakes fakes;
  late List<Object?> searches;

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
    DonySnackbar.clearDedup();
    ShoppingReachedLog.clear();
    debugShoppingReaderCurrency = () => null;
    fakes = ShoppingDealFakes()..register();
    fakes.conversation(ConversationOpenSuccess(dealConversation()));
    searches = [];
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    debugShoppingReaderCurrency = null;
    await getIt.reset();
  });

  Finder k(String key) => find.byKey(Key(key));
  String textOf(WidgetTester tester, String key) =>
      tester.widget<Text>(k(key)).data!.replaceAll('\u00A0', ' ');
  Finder text(String value) => find.byWidgetPredicate(
    (w) => w is Text && (w.data ?? '').replaceAll('\u00A0', ' ') == value,
  );

  Widget page(String text) => Scaffold(body: Text(text));

  Future<GoRouter> pump(
    WidgetTester tester,
    BidNegotiation thread, {
    Stream<BidNegotiationState>? states,
    Locale locale = AppL10n.fr,
    Size size = const Size(400, 1400),
    double textScale = 1,
    double keyboard = 0,
    bool dark = false,
    bool paid = true,
  }) => pumpShoppingDeal(
    tester,
    fakes,
    thread: thread,
    states: states,
    locale: locale,
    size: size,
    textScale: textScale,
    keyboard: keyboard,
    dark: dark,
    routes: [
      GoRoute(
        path: '/bids/:id/mobile-money/awaiting',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.pop(paid),
            child: const Text('fin du paiement'),
          ),
        ),
      ),
      GoRoute(path: '/bids/:id', builder: (_, _) => page('fiche du colis')),
      GoRoute(path: '/profile/public', builder: (_, _) => page('profil')),
      GoRoute(
        path: kShoppingTripsRoute,
        builder: (_, s) {
          searches.add(s.extra);
          return page('voyageurs');
        },
      ),
    ],
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump(_settle);
    await tester.pump(_settle);
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pump();
    await tester.pump(_settle);
  }

  Future<void> choose(WidgetTester tester, String entry) async {
    await tester.tap(find.text(entry));
    await tester.pump(_settle);
    await tester.pump(_settle);
  }

  DateTime inHours(int hours) =>
      DateTime.now().toUtc().add(Duration(hours: hours));
  final today = DateTime.now();
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(today.year, today.month, today.day, hour, minute).toUtc();

  BidNegotiationMessage sent({String? body}) => BidNegotiationMessage(
    id: 'm1',
    kind: BidNegotiationMessageKind.proposal,
    authorId: 'u-1',
    proposedGrossEur: 32.1,
    body: body,
    createdAt: at(8),
  );

  /// Bas de la discussion : l'ordre des lignes à l'écran, de haut en bas.
  void expectInOrder(WidgetTester tester, List<Finder> finders) {
    final tops = [for (final f in finders) tester.getTopLeft(f).dy];
    expect(tops, [...tops]..sort());
  }

  group('B1, demande envoyée', () {
    testWidgets('résumé replié, demande et mot du client, rien à payer', (
      tester,
    ) async {
      await pump(
        tester,
        requestThread(
          replyDueAt: inHours(24),
          messages: [sent(body: 'Tout tient dans un petit carton.')],
        ),
      );
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(
        textOf(tester, 'chat-participant-subtitle'),
        startsWith('Répond avant demain, '),
      );
      expect(textOf(tester, 'shopping-request-parcel'), '1 article, 1,5 kg');
      expect(find.text('Départ mar. 5 janv.'), findsOneWidget);
      expect(textOf(tester, 'nego-total-amount'), '32,10 €');
      expect(find.text('En attente'), findsOneWidget);
      expect(find.text('Votre demande'), findsOneWidget);
      expect(find.text('1 article Zara'), findsOneWidget);
      expect(text('Transport : 32,10 €'), findsOneWidget);
      expect(find.text('Tout tient dans un petit carton.'), findsOneWidget);
      expect(
        find.text('Ne payez rien chez Zara avant sa réponse.'),
        findsOneWidget,
      );
      // Rien à décider : pas de barre, aucun bouton de réponse.
      expect(k('chat-deal-bar'), findsNothing);
      expect(k('shopping-request-details'), findsNothing);
      expect(k('chat-retention-banner'), findsNothing);
      expect(find.textContaining('supprimés 3 jours'), findsOneWidget);
    });

    testWidgets('le résumé se déplie, se replie, et le dit', (tester) async {
      await pump(tester, requestThread());
      await tap(tester, k('shopping-request-summary'));
      expect(k('shopping-request-details'), findsOneWidget);
      expect(find.text('Robe en lin'), findsOneWidget);
      expect(find.text('Par carte'), findsOneWidget);
      expect(k('nego-shopping-expiry'), findsOneWidget);
      await tap(tester, k('shopping-request-summary'));
      expect(k('shopping-request-details'), findsNothing);
      expect(fakes.loggedAs('shopping_request_summary_toggled'), [
        {'expanded': true, 'role': 'sender'},
        {'expanded': false, 'role': 'sender'},
      ]);
    });

    testWidgets('sans l heure du back : « Regarde votre liste »', (
      tester,
    ) async {
      await pump(tester, requestThread(traveler: null));
      expect(
        textOf(tester, 'chat-participant-subtitle'),
        'Regarde votre liste',
      );
    });

    testWidgets('phrases toutes prêtes : elles remplissent la saisie, sans '
        'envoyer, et leur texte n est pas mesuré', (tester) async {
      await pump(tester, requestThread());
      expect(find.text('Avez-vous encore de la place ?'), findsOneWidget);
      await tap(tester, k('chat-quick-reply-1'));
      final field = tester.widget<TextField>(k('chat-composer-field'));
      expect(
        field.controller!.text,
        'Le carton arrive vers le 29 déc., ça va ?',
      );
      expect(fakes.chatted.whereType<ChatTextSendRequested>(), isEmpty);
      expect(fakes.loggedAs('shopping_quick_reply_used'), [
        {'position': 2},
      ]);
      await tester.tap(k('chat-send-button'));
      await tester.pump();
      expect(
        fakes.chatted.whereType<ChatTextSendRequested>().single.body,
        'Le carton arrive vers le 29 déc., ça va ?',
      );
    });

    testWidgets('dès que le client a écrit, elles s effacent ; un message du '
        'voyageur ne les retire pas', (tester) async {
      fakes.messages([dealMessage('a', 'Bonjour', at(9))]);
      await pump(tester, requestThread());
      expect(k('chat-quick-replies'), findsOneWidget);
      fakes.messages([
        dealMessage('a', 'Bonjour', at(9)),
        dealMessage('b', 'Merci', at(10), mine: true),
      ]);
      await pump(tester, requestThread());
      expect(k('chat-quick-replies'), findsNothing);
    });

    testWidgets('annuler, depuis le menu : confirmation, puis la barre le dit '
        'et la discussion reste', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(tester, requestThread(), states: states.stream);
      await openMenu(tester);
      await choose(tester, 'Annuler ma demande');
      expect(find.text('Annuler votre demande ?'), findsOneWidget);
      expect(
        find.text("Rien n'a été payé. Nous prévenons Moussa."),
        findsOneWidget,
      );
      await tap(tester, k('nego-cancel-keep'));
      expect(fakes.askedFor<BidNegotiationCancelRequested>(), isEmpty);
      await openMenu(tester);
      await choose(tester, 'Annuler ma demande');
      await tap(tester, k('nego-cancel-confirm'));
      expect(fakes.askedFor<BidNegotiationCancelRequested>(), hasLength(1));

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
      expect(find.byType(ChatScreen), findsOneWidget);
      // Dans la barre, et dans le fil.
      expect(find.text('Vous avez arrêté cette demande'), findsNWidgets(2));
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      expect(find.text('Trouver un autre voyageur'), findsOneWidget);
    });

    testWidgets('espèces : qui paie et combien, dans le résumé', (
      tester,
    ) async {
      await pump(tester, requestThread(method: BidPaymentMethod.cash));
      await tap(tester, k('shopping-request-summary'));
      expect(k('shopping-cash-notice'), findsOneWidget);
      expect(find.text('En espèces, à la livraison'), findsOneWidget);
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
    await openMenu(tester);
    expect(find.text('Annuler ma demande'), findsOneWidget);
    await tester.tapAt(const Offset(5, 700));
    await tester.pump(_settle);
    await tester.tap(find.text('Trouver un autre voyageur'));
    await tester.pumpAndSettle();
    expect(
      (searches.single! as ShoppingTripsArgs).draft.items.single.name,
      'Robe en lin',
    );
  });

  testWidgets('24 heures, Shopping fermé pour ce compte : attendre, sans '
      'parler d un autre voyageur', (tester) async {
    setShoppingAccountFlag(false);
    await pump(tester, requestThread(replyDueAt: inHours(-2)));
    expect(find.textContaining("quelqu'un d'autre"), findsNothing);
    expect(find.textContaining('Vous pouvez encore attendre'), findsOneWidget);
    expect(find.text('Trouver un autre voyageur'), findsNothing);
  });

  group('B2, autre prix du voyageur', () {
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

    testWidgets('le prix, celui d avant, ses mots, et trois réponses', (
      tester,
    ) async {
      await pump(tester, offer(body: 'Il me reste peu de place.'));
      expect(find.text('Propose un autre prix'), findsOneWidget);
      expect(textOf(tester, 'shopping-request-title'), 'Vous acceptez 40 € ?');
      expect(
        textOf(tester, 'shopping-request-body'),
        'Avec vos articles : 115,90 €',
      );
      expect(find.text('Moussa propose'), findsOneWidget);
      expect(text('au lieu de 32,10 €'), findsOneWidget);
      expect(find.text('Il me reste peu de place.'), findsOneWidget);
      expect(k('chat-quick-replies'), findsNothing);
      await tap(tester, k('nego-accept-btn'));
      expect(fakes.askedFor<BidNegotiationAcceptRequested>(), hasLength(1));
      await tap(tester, k('nego-reject-btn'));
      expect(fakes.askedFor<BidNegotiationRejectRequested>(), hasLength(1));
      await tap(tester, k('nego-counter-btn'));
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
      expect(
        textOf(tester, 'shopping-request-body'),
        'Avec vos articles : ≈ 115,90 €',
      );
    });

    testWidgets('plus de contre-offre possible : le bouton s efface', (
      tester,
    ) async {
      await pump(tester, offer(canCounter: false));
      expect(k('nego-counter-btn'), findsNothing);
      expect(k('nego-accept-btn'), findsOneWidget);
    });

    testWidgets('réponse en route : la discussion reste, les boutons '
        'attendent', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(tester, offer(), states: states.stream);
      states.add(const BidNegotiationLoading());
      await tester.pump();
      await tester.pump(_settle);
      expect(find.byType(ChatScreen), findsOneWidget);
      for (final key in ['nego-accept-btn', 'nego-reject-btn']) {
        expect(tester.widget<DonyButton>(k(key)).onPressed, isNull);
      }
      expect(fakes.loggedAs('conversation_opened'), hasLength(1));
    });

    testWidgets('messagerie coupée : la contre-offre refusée revient avec sa '
        'saisie, et dit quoi faire', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(tester, offer(), states: states.stream);
      await tap(tester, k('nego-counter-btn'));
      await tester.enterText(
        find.descendant(
          of: k('nego-counter-amount'),
          matching: find.byType(EditableText),
        ),
        '35',
      );
      await tester.enterText(
        find.descendant(
          of: k('nego-counter-body'),
          matching: find.byType(EditableText),
        ),
        'Je peux faire 35.',
      );
      await tester.pump();
      await tap(tester, k('nego-counter-submit'));
      expect(
        fakes.askedFor<BidNegotiationCounterRequested>().single.body,
        'Je peux faire 35.',
      );
      states.add(
        BidNegotiationError(
          const ForbiddenException(
            'Votre messagerie est temporairement suspendue. Envoyez votre prix '
                'sans message.',
            'messaging-muted',
          ),
          negotiation: offer(),
        ),
      );
      await tester.pump();
      await tester.pump(_settle);
      expect(k('nego-counter-notice'), findsOneWidget);
      expect(
        find.textContaining('Envoyez votre prix sans message'),
        findsOneWidget,
      );
      expect(find.text('35'), findsOneWidget);
      expect(find.text('Je peux faire 35.'), findsOneWidget);
      // Le mot effacé, le prix part.
      await tester.enterText(
        find.descendant(
          of: k('nego-counter-body'),
          matching: find.byType(EditableText),
        ),
        '',
      );
      await tap(tester, k('nego-counter-submit'));
      final last = fakes.askedFor<BidNegotiationCounterRequested>().last;
      expect((last.proposedTotalEur, last.body), (35, null));
    });
  });

  group('B3, accordé', () {
    BidNegotiation agreed(BidPaymentMethod method, {String? status}) =>
        requestThread(
          status: status ?? 'AWAITING_PAYMENT',
          method: method,
          gross: 40,
          messages: [requestProposal, requestCounter('t-1', 40), requestAccept],
        );

    testWidgets('carte : ce qu on obtient en payant, et le montant', (
      tester,
    ) async {
      await pump(tester, agreed(BidPaymentMethod.stripe));
      expect(find.text('A accepté'), findsOneWidget);
      expect(find.text('Accepté'), findsOneWidget);
      expect(text('Prix accepté : 40 €'), findsOneWidget);
      expect(
        find.text('Payez le transport pour voir son adresse.'),
        findsOneWidget,
      );
      expect(find.textContaining('Apple Pay'), findsOneWidget);
      expect(text('Payer 40 €'), findsOneWidget);
      await tap(tester, k('nego-pay-btn'));
      expect(fakes.askedFor<BidNegotiationCheckoutRequested>(), hasLength(1));
    });

    testWidgets('Mobile Money payé : la discussion reste, le bouton s efface, '
        'la demande se relit jusqu à ce que le back le sache', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      await pump(
        tester,
        agreed(BidPaymentMethod.mobileMoney),
        states: states.stream,
      );
      expect(find.textContaining('Par Mobile Money.'), findsOneWidget);
      await tester.tap(k('nego-pay-btn'));
      await tester.tap(k('nego-pay-btn'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('fin du paiement'), findsOneWidget);
      await tester.tap(find.text('fin du paiement'));
      await tester.pump();
      await tester.pump(_settle);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.text('Paiement reçu'), findsOneWidget);
      expect(k('nego-pay-btn'), findsNothing);
      final asked = fakes.askedFor<BidNegotiationRefreshRequested>().length;
      await tester.pump(BidNegotiationThreadScreen.settleInterval);
      expect(
        fakes.askedFor<BidNegotiationRefreshRequested>().length,
        greaterThan(asked),
      );
      states.add(
        BidNegotiationLoaded(
          agreed(BidPaymentMethod.mobileMoney, status: 'ACCEPTED'),
        ),
      );
      await tester.pump();
      await tester.pump(_settle);
      expect(find.text('Paiement reçu'), findsNothing);
      verify(() => fakes.address.load('bid1')).called(1);
      final settled = fakes.askedFor<BidNegotiationRefreshRequested>().length;
      await tester.pump(BidNegotiationThreadScreen.settleInterval * 3);
      expect(
        fakes.askedFor<BidNegotiationRefreshRequested>(),
        hasLength(settled),
      );
    });

    testWidgets('paiement abandonné : la demande est relue, le bouton reste', (
      tester,
    ) async {
      await pump(tester, agreed(BidPaymentMethod.mobileMoney), paid: false);
      await tester.tap(k('nego-pay-btn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('fin du paiement'));
      await tester.pump(_settle);
      await tester.pump(_settle);
      expect(k('nego-pay-btn'), findsOneWidget);
      expect(fakes.askedFor<BidNegotiationRefreshRequested>(), isNotEmpty);
    });

    testWidgets('espèces : aucun bouton, le montant à remettre', (
      tester,
    ) async {
      await pump(tester, agreed(BidPaymentMethod.cash, status: 'PENDING'));
      expect(find.text('Moussa doit confirmer le colis'), findsOneWidget);
      expect(
        textOf(tester, 'shopping-request-body'),
        'Rien à payer ici : 40 € en espèces, à remettre à la livraison. Ne '
        'commandez rien avant.',
      );
      expect(k('nego-pay-btn'), findsNothing);
      expect(
        find.descendant(
          of: k('chat-deal-bar'),
          matching: find.byType(DonyButton),
        ),
        findsNothing,
      );
    });

    testWidgets('payé, pas encore confirmé : ne rien commander, pas d adresse, '
        'le colis à portée', (tester) async {
      await pump(tester, requestThread(status: 'PAYMENT_ESCROWED'));
      expect(find.text('Payé'), findsOneWidget);
      expect(find.text('Moussa doit confirmer le colis'), findsOneWidget);
      expect(find.text('Ne commandez rien avant.'), findsOneWidget);
      verifyNever(() => fakes.address.load(any()));
      await tap(tester, k('shopping-request-parcel-link'));
      expect(find.text('fiche du colis'), findsOneWidget);
    });
  });

  group('B4, réservé', () {
    final soon = DateTime.now().add(const Duration(days: 3));

    void ready({DateTime? orderBefore, bool withPhone = true}) => fakes.show(
      address: ShoppingAddressReady(
        shoppingTestBid(
          id: 'bid1',
          shopping: shoppingTestView(
            receptionAddress: withPhone
                ? shoppingTestAddressWithPhone
                : shoppingTestAddress,
            orderBefore: orderBefore,
          ),
        ),
      ),
    );

    testWidgets('l adresse arrive une fois dans le fil, après le paiement, se '
        'copie ; puis « Commander chez Zara »', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      fakes.messages([
        dealMessage('a', 'À très vite.', at(9)),
        dealMessage(
          'shopping-settled',
          'Le transport est payé.',
          at(10),
          system: true,
        ),
        dealMessage('b', 'Merci ! Je commande ce soir.', at(11), mine: true),
      ]);
      ready(orderBefore: soon);
      await pump(
        tester,
        requestThread(status: 'ACCEPTED', messages: [sent(), requestAccept]),
      );
      expect(k('shopping-request-address'), findsOneWidget);
      expect(find.text('Faites livrer chez Moussa'), findsOneWidget);
      expect(find.text('24 rue des Pyrénées'), findsOneWidget);
      expect(find.text('75020 Paris, France'), findsOneWidget);
      expect(find.text('+33700000000 pour le livreur'), findsOneWidget);
      expectInOrder(tester, [
        find.text('Votre demande'),
        find.textContaining('Prix accepté'),
        find.text('À très vite.'),
        find.text('Le transport est payé.'),
        k('shopping-request-address'),
        find.text('Merci ! Je commande ce soir.'),
      ]);
      expect(
        find.ancestor(
          of: find.text('24 rue des Pyrénées'),
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
      );
      await tap(tester, k('shopping-copy-all'));
      expect(copied.single, contains('24 rue des Pyrénées'));
      expect(copied.single, contains('+33700000000'));
      expect(fakes.loggedAs('shopping_address_copied'), [
        {'merchant': 'zara', 'field': 'all', 'surface': 'card'},
      ]);

      expect(
        textOf(tester, 'shopping-address-order-before'),
        startsWith("Commandez jusqu'au "),
      );
      expect(find.text('Commander chez Zara'), findsOneWidget);
      expect(find.text("C'est commandé"), findsOneWidget);
      await openMenu(tester);
      expect(find.text('Voir mon colis'), findsOneWidget);
    });

    testWidgets('Shopping plus visible pour ce compte : l achat déjà créé se '
        'commande quand même', (tester) async {
      setShoppingAccountFlag(false);
      ready(orderBefore: soon);
      await pump(tester, requestThread(status: 'ACCEPTED'));
      expect(k('shopping-request-address'), findsOneWidget);
      expect(find.text('Commander chez Zara'), findsOneWidget);
    });

    testWidgets('dernier jour passé : dit en clair', (tester) async {
      ready(orderBefore: DateTime.now().subtract(const Duration(days: 3)));
      await pump(tester, requestThread(status: 'ACCEPTED'));
      expect(
        textOf(tester, 'shopping-address-order-before'),
        startsWith('La date limite pour commander'),
      );
    });

    testWidgets('sans numéro pour la livraison : celui du compte se demande', (
      tester,
    ) async {
      ready(withPhone: false);
      await pump(tester, requestThread(status: 'ACCEPTED'));
      expect(k('shopping-phone-reveal'), findsOneWidget);
      expect(find.text('Vous pouvez commander'), findsOneWidget);
    });

    testWidgets('adresse en route, puis illisible : un nouvel essai', (
      tester,
    ) async {
      await pump(tester, requestThread(status: 'ACCEPTED'));
      expect(
        find.text("L'adresse de livraison arrive ici dans un instant."),
        findsOneWidget,
      );
      fakes.show(address: const ShoppingAddressFailed(OfflineException()));
      await pump(tester, requestThread(status: 'ACCEPTED'));
      expect(find.text("Impossible d'afficher l'adresse"), findsOneWidget);
      clearInteractions(fakes.address);
      await tap(tester, k('shopping-address-retry'));
      verify(() => fakes.address.load('bid1')).called(1);
    });

    testWidgets('commandé : plus de barre, un lien vers la fiche, l adresse '
        'reste dans le fil', (tester) async {
      fakes.show(
        address: ShoppingAddressMoved(
          shoppingTestBid(
            id: 'bid1',
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
        ),
      );
      await pump(tester, requestThread(status: 'ACCEPTED'));
      expect(k('chat-deal-bar'), findsNothing);
      expect(find.text('Commandé'), findsOneWidget);
      expect(k('shopping-request-address'), findsOneWidget);
      await tap(tester, k('shopping-request-parcel-link'));
      expect(find.text('fiche du colis'), findsOneWidget);
    });

    testWidgets('en route, livré, annulé : l histoire reste, la fiche à '
        'portée', (tester) async {
      for (final (status, state) in [
        ('IN_TRANSIT', 'En route'),
        ('COMPLETED', 'Livré'),
        ('CANCELLED', 'Annulé'),
        ('PARCEL_REFUSED', 'Colis refusé'),
      ]) {
        await pump(
          tester,
          requestThread(
            status: status,
            messages: [
              sent(body: 'Bonjour'),
              requestAccept,
            ],
          ),
        );
        expect(textOf(tester, 'shopping-request-state'), state);
        expect(find.text('Bonjour'), findsOneWidget);
        expect(find.textContaining('Prix accepté'), findsOneWidget);
        expect(k('shopping-request-parcel-link'), findsOneWidget);
        // Le client a pu payer le marchand.
        expect(find.text("Rien n'a été payé ni commandé."), findsNothing);
      }
    });
  });

  group('fermée', () {
    testWidgets('refus du voyageur : rien payé, un autre voyageur, le fil '
        'reste lisible', (tester) async {
      fakes.messages([dealMessage('a', 'Désolé, plus de place.', at(9))]);
      await pump(
        tester,
        requestThread(
          status: 'NEGOTIATION_CLOSED',
          messages: [requestProposal, requestReject('t-1')],
        ),
      );
      expect(find.text('Demande fermée'), findsOneWidget);
      expect(
        find.text('Moussa ne peut pas prendre votre colis'),
        findsOneWidget,
      );
      expect(find.text('Moussa a refusé la demande'), findsOneWidget);
      expect(find.text('Désolé, plus de place.'), findsOneWidget);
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
      expect(find.textContaining('vous est rendu.'), findsOneWidget);
    });

    testWidgets('Shopping plus visible pour ce compte : ce qui s est passé, '
        'aucun bouton', (tester) async {
      setShoppingAccountFlag(false);
      await pump(tester, requestThread(status: 'NEGOTIATION_CLOSED'));
      expect(find.text('Cette demande est fermée'), findsOneWidget);
      expect(find.byType(DonyButton), findsNothing);
    });
  });

  group('la demande ne dépend pas de la messagerie', () {
    final offer = requestThread(
      myTurn: true,
      gross: 40,
      messages: [requestProposal, requestCounter('t-1', 40)],
    );

    testWidgets('conversation en route : résumé et décision déjà là', (
      tester,
    ) async {
      fakes.conversation(const ConversationOpenLoading());
      await pump(tester, offer);
      expect(k('chat-deal-loading'), findsOneWidget);
      expect(find.text('Moussa Diallo'), findsOneWidget);
      expect(find.text('Propose un autre prix'), findsOneWidget);
      expect(textOf(tester, 'nego-total-amount'), '40 €');
      await tester.tap(k('nego-accept-btn'));
      await tester.pump();
      expect(fakes.askedFor<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('conversation illisible : on décide quand même, et on '
        'réessaie', (tester) async {
      fakes.conversation(const ConversationOpenError(OfflineException()));
      await pump(tester, offer);
      expect(k('chat-deal-error'), findsOneWidget);
      await tester.tap(k('nego-accept-btn'));
      await tester.pump();
      expect(fakes.askedFor<BidNegotiationAcceptRequested>(), hasLength(1));
      expect(fakes.opened, hasLength(1));
      await tap(tester, find.text('Réessayer'));
      expect(fakes.opened, hasLength(2));
      expect(
        fakes.opened.last,
        isA<ShoppingThreadChatOpenRequested>()
            .having((e) => e.bidId, 'bid', 'bid1')
            .having((e) => e.role, 'role', 'sender'),
      );
    });

    testWidgets('annuler reste possible sans la conversation', (tester) async {
      fakes.conversation(const ConversationOpenError(OfflineException()));
      await pump(tester, requestThread());
      await openMenu(tester);
      await choose(tester, 'Annuler ma demande');
      await tap(tester, k('nego-cancel-confirm'));
      expect(fakes.askedFor<BidNegotiationCancelRequested>(), hasLength(1));
    });
  });

  testWidgets('accord du voyageur vu par le client : mesuré ; en attente, '
      'rien ; la conversation, une fois par ouverture', (tester) async {
    List<Object?> steps() => [
      for (final p in fakes.loggedAs('shopping_step_reached')) p?['step'],
    ];
    await pump(tester, requestThread());
    expect(steps(), isEmpty);
    expect(fakes.loggedAs('conversation_opened'), [
      {'context': 'conversation', 'kind': 'SENDER_TRAVELER'},
    ]);
    await pump(tester, requestThread(status: 'AWAITING_PAYMENT'));
    expect(steps(), ['agreed']);
    await pump(tester, requestThread(status: 'ACCEPTED'));
    expect(steps(), ['agreed', 'booked']);
  });

  group('la place de chacun', () {
    /// Hauteur visible au-dessus du clavier.
    const visible = 640.0;

    testWidgets('360x640, clavier ouvert : résumé sur une ligne, barre et '
        'saisie visibles, la barre sous le tiers', (tester) async {
      await pump(
        tester,
        requestThread(
          myTurn: true,
          gross: 40,
          messages: [requestProposal, requestCounter('t-1', 40)],
        ),
        size: const Size(360, visible),
        keyboard: 280,
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('supprimés 3 jours'), findsNothing);
      final bar = tester.getRect(k('chat-deal-bar'));
      final field = tester.getRect(k('chat-composer-pill'));
      expect(bar.height, lessThanOrEqualTo((visible - 280) / 3));
      expect(field.bottom, lessThanOrEqualTo(visible - 280));
      expect(bar.bottom, lessThanOrEqualTo(field.top + 1));
      for (final key in ['nego-reject-btn', 'nego-counter-btn']) {
        expect(
          tester.getTopLeft(k(key)).dy,
          tester.getTopLeft(k('nego-accept-btn')).dy,
        );
      }
      expectDonyButtonLabelsFit(tester, k('chat-deal-bar'));
    });

    testWidgets('résumé déplié puis clavier : il se replie, et revient', (
      tester,
    ) async {
      await pump(tester, requestThread(), size: const Size(360, visible));
      await tap(tester, k('shopping-request-summary'));
      expect(k('shopping-request-details'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280 * 3);
      await tester.pump();
      expect(k('shopping-request-details'), findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      expect(k('shopping-request-details'), findsOneWidget);
    });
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
    'en route': requestThread(status: 'IN_TRANSIT'),
  };
  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final MapEntry(key: name, value: thread) in moments.entries) {
      testWidgets('360 dp, $name (${locale.languageCode}) : une ligne par '
          'bouton, rien ne déborde, en grand texte, en sombre et au clavier', (
        tester,
      ) async {
        fakes.show(
          address: ShoppingAddressReady(
            shoppingTestBid(
              id: 'bid1',
              shopping: shoppingTestView(
                receptionAddress: shoppingTestAddressWithPhone,
                orderBefore: DateTime.now().add(const Duration(days: 3)),
              ),
            ),
          ),
        );
        const size = Size(360, 640);
        await pump(tester, thread, locale: locale, size: size);
        expect(tester.takeException(), isNull);
        if (tester.any(
          find.descendant(
            of: k('chat-deal-bar'),
            matching: find.byType(DonyButton),
          ),
        )) {
          expectDonyButtonLabelsFit(tester, k('chat-deal-bar'));
        }
        final bar = k('chat-deal-bar');
        if (tester.any(bar)) {
          expect(tester.getSize(bar).height, lessThanOrEqualTo(640 / 3));
        }
        await pump(
          tester,
          thread,
          locale: locale,
          size: size,
          textScale: 1.5,
          dark: true,
        );
        expect(tester.takeException(), isNull);
        await tap(tester, k('shopping-request-summary'));
        expect(tester.takeException(), isNull);
        await pump(
          tester,
          thread,
          locale: locale,
          size: size,
          textScale: 1.5,
          keyboard: 280,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
