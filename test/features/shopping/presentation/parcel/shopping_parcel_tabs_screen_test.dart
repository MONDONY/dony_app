// Fiche du colis d'un achat en ligne : barre du haut, onglets « Colis » et
// « Discussion », pour le client et pour le voyageur. Un colis ordinaire et un
// achat pas encore accepté gardent leur fiche.
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_detail_body.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_sticky_bar.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/traveler_detail_body.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_app_bar.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_body.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_discussion.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_tabs.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/button_label_fit.dart';
import '../../../../helpers/shopping_deal_test_helpers.dart';
import '../../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../../helpers/shopping_parcel_tabs_test_helpers.dart';

void main() {
  late ShoppingParcelFakes fakes;
  late List<String> pushed;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
    ShoppingParcelFakes.registerFallbacks();
  });

  setUp(() async {
    await getIt.reset();
    DonySnackbar.clearDedup();
    fakes = ShoppingParcelFakes();
    pushed = [];
  });

  tearDown(() => fakes.dispose());

  Finder k(String key) => find.byKey(Key(key));
  final parcelTab = k('shopping-parcel-tab-parcel');
  final discussionTab = k('shopping-parcel-tab-discussion');
  final badge = k('shopping-parcel-unread');

  Future<void> openDiscussion(WidgetTester tester) async {
    await tester.tap(discussionTab);
    await settleParcel(tester);
  }

  List<Map<String, Object>?> tabsLogged() =>
      fakes.deal.loggedAs('shopping_parcel_tab_opened');

  group('quand', () {
    for (final status in [
      'ACCEPTED',
      'HANDED_OVER',
      'IN_TRANSIT',
      'ARRIVED',
      'COMPLETED',
      'DELIVERED',
    ]) {
      for (final traveler in [false, true]) {
        testWidgets('$status, ${traveler ? 'voyageur' : 'client'} : deux '
            'onglets, le contenu de la fiche dans « Colis »', (tester) async {
          fakes.register();
          await pumpShoppingParcel(
            tester,
            fakes,
            bid: shoppingTestBid(status: status),
            traveler: traveler,
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(ShoppingParcelTabs), findsOneWidget);
          expect(find.text('Colis Zara'), findsOneWidget);
          expect(
            find.byType(traveler ? TravelerDetailBody : ShoppingParcelBody),
            findsOneWidget,
          );
          expect(find.byType(ShoppingParcelDiscussion), findsNothing);
          await closeParcel(tester);
        });
      }
    }

    for (final status in [
      'PENDING',
      'AWAITING_PAYMENT',
      'PAYMENT_ESCROWED',
      'CANCELLED',
      'REJECTED',
      'PARCEL_REFUSED',
    ]) {
      testWidgets('achat $status : la fiche d avant', (tester) async {
        fakes.register();
        await pumpShoppingParcel(
          tester,
          fakes,
          bid: shoppingTestBid(status: status),
        );
        expect(find.byType(ShoppingParcelTabs), findsNothing);
        expect(find.byType(ShoppingParcelAppBar), findsNothing);
        expect(find.byType(DonyAppBar), findsOneWidget);
        expect(find.text('#DON-K4P8TR2M'), findsOneWidget);
        await closeParcel(tester);
      });
    }

    testWidgets('colis ordinaire : la fiche d avant, « Contacter » ouvre '
        'toujours la conversation', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        initialTab: ShoppingParcelTab.discussion,
      );
      expect(find.byType(ShoppingParcelTabs), findsNothing);
      expect(find.text('#DON-K4P8TR2M'), findsOneWidget);
      expect(find.byType(SenderDetailBody), findsOneWidget);
      expect(fakes.watched, isEmpty);

      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contacter le voyageur'));
      await settleParcel(tester);
      expect(fakes.screenOpened.single, isA<ConversationOpenRequested>());
      await closeParcel(tester);
    });

    testWidgets('accepté sous les yeux du client : les onglets arrivent', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(status: 'PAYMENT_ESCROWED'),
      );
      expect(find.byType(ShoppingParcelTabs), findsNothing);

      fakes.bidStates.add(BidDetailLoaded(shoppingTestBid()));
      await settleParcel(tester);
      expect(find.byType(ShoppingParcelTabs), findsOneWidget);

      fakes.bidStates.add(
        BidDetailLoaded(shoppingTestBid(status: 'CANCELLED')),
      );
      await settleParcel(tester);
      expect(find.byType(ShoppingParcelTabs), findsNothing);
      await closeParcel(tester);
    });
  });

  group('barre du haut', () {
    testWidgets('le numéro de suivi se copie, avec un message', (tester) async {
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
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final semantics = tester.ensureSemantics();
      fakes.register();
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());

      final number = k('shopping-parcel-number');
      expect(tester.getSize(number).height, greaterThanOrEqualTo(44));
      expect(
        tester.getSemantics(number),
        isSemantics(
          label: 'Colis Zara, copier le numéro de suivi DON-K4P8TR2M',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(number);
      await tester.pump();
      expect(copied, ['DON-K4P8TR2M']);
      expect(find.text('Numéro copié'), findsOneWidget);
      semantics.dispose();
      await closeParcel(tester);
    });

    testWidgets('sans nom de boutique : « Achat en ligne »', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(
          trackingNumber: null,
          shopping: shoppingTestView(merchantName: ' ', merchantCode: null),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(ShoppingParcelAppBar),
          matching: find.text('Achat en ligne'),
        ),
        findsOneWidget,
      );
      expect(k('shopping-parcel-number'), findsNothing);
      await closeParcel(tester);
    });

    testWidgets('le voyageur ne voit le numéro qu une fois le colis remis', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        traveler: true,
      );
      expect(k('shopping-parcel-number'), findsNothing);

      fakes.bidStates.add(
        BidDetailLoaded(shoppingTestBid(status: 'HANDED_OVER')),
      );
      await settleParcel(tester);
      expect(k('shopping-parcel-number'), findsOneWidget);
      await closeParcel(tester);
    });

    testWidgets('le menu et le scarabée restent, sur les deux onglets', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
      for (var i = 0; i < 2; i++) {
        expect(find.byTooltip('Options'), findsOneWidget);
        expect(find.byType(DonyFeedbackButton), findsOneWidget);
        await openDiscussion(tester);
      }
      await closeParcel(tester);
    });
  });

  group('pastille', () {
    testWidgets('aucun message non lu : pas de pastille', (tester) async {
      fakes.register();
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
      expect(badge, findsNothing);
      expect(fakes.watched, ['bid-shop-1']);
      await closeParcel(tester);
    });

    testWidgets('le nombre s affiche, suit les messages, se lit, et disparaît '
        'quand la discussion est ouverte', (tester) async {
      final semantics = tester.ensureSemantics();
      fakes.register(unreadCount: 1);
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
      Finder count(String value) =>
          find.descendant(of: badge, matching: find.text(value));
      expect(count('1'), findsOneWidget);
      // Deux pilules pleines de la hauteur d'un doigt, une pastille ronde.
      for (final tab in [parcelTab, discussionTab]) {
        final pill = find.descendant(of: tab, matching: find.byType(InkWell));
        expect(tester.getSize(pill).height, kDonyMinTapTarget);
      }
      expect(tester.getSize(badge), const Size.square(20));
      expect(
        tester.getSemantics(discussionTab),
        isSemantics(
          label: 'Discussion, 1 message non lu',
          isButton: true,
          isSelected: false,
        ),
      );
      expect(
        tester.getSemantics(parcelTab),
        isSemantics(label: 'Colis', isButton: true, isSelected: true),
      );

      fakes.unread.add(99);
      await tester.pump();
      await tester.pump();
      expect(count('99'), findsOneWidget);
      fakes.unread.add(100);
      await tester.pump();
      await tester.pump();
      expect(count('99+'), findsOneWidget);

      await openDiscussion(tester);
      expect(badge, findsNothing);
      expect(
        tester.getSemantics(discussionTab),
        isSemantics(label: 'Discussion', isSelected: true),
      );

      await tester.tap(parcelTab);
      await settleParcel(tester);
      expect(count('99+'), findsOneWidget);
      semantics.dispose();
      await closeParcel(tester);
    });
  });

  group('discussion', () {
    testWidgets('construite au toucher seulement, démontée au départ ; le '
        'colis garde sa place', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        size: const Size(390, 500),
      );
      expect(find.byType(ChatScreen), findsNothing);
      expect(fakes.deal.opened, isEmpty);
      expect(fakes.deal.chatted, isEmpty);
      await tester.drag(find.byType(ShoppingParcelBody), const Offset(0, -300));
      await settleParcel(tester);
      final scrolled = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ShoppingParcelBody),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .pixels;
      expect(scrolled, greaterThan(0));

      await openDiscussion(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.byType(ShoppingParcelBody), findsNothing);
      expect(
        fakes.deal.opened.map((e) => (e as ConversationOpenRequested).bidId),
        ['bid-shop-1'],
      );
      expect(
        fakes.deal.chatted.whereType<ChatSubscribeRequested>(),
        hasLength(1),
      );
      expect(fakes.deal.askedFor<BidNegotiationFetchRequested>(), hasLength(1));

      await tester.tap(parcelTab);
      await settleParcel(tester);
      expect(find.byType(ChatScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ShoppingParcelBody), findsOneWidget);
      expect(
        tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(ShoppingParcelBody),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .pixels,
        scrolled,
      );
      expect(tabsLogged(), [
        {'tab': 'discussion', 'role': 'sender'},
        {'tab': 'parcel', 'role': 'sender'},
      ]);
      // La demande de R3 garde sa propre mesure.
      expect(fakes.deal.loggedAs('shopping_thread_chat_opened'), isEmpty);
      await closeParcel(tester);
    });

    testWidgets('D4 : la bande, les étapes de la demande dans le fil, ni '
        'résumé ni décision ni barre d action', (tester) async {
      fakes.register();
      fakes.deal.messages([
        dealMessage('m', 'Merci !', DateTime.utc(2026, 12, 24, 18), mine: true),
      ]);
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
      expect(find.byType(SenderStickyBar), findsOneWidget);

      await openDiscussion(tester);
      expect(k('chat-embed-band'), findsOneWidget);
      expect(find.text('Moussa Diallo'), findsOneWidget);
      expect(find.text('Part le jeu. 10 janv.'), findsOneWidget);
      expect(find.text('Appeler'), findsOneWidget);
      expect(k('nego-bubble-m1'), findsOneWidget);
      expect(find.textContaining('Prix accepté'), findsOneWidget);
      expect(find.text('Merci !'), findsOneWidget);
      expect(k('chat-composer-field'), findsOneWidget);
      expect(k('shopping-request-summary'), findsNothing);
      expect(k('chat-deal-bar'), findsNothing);
      // L'adresse est dans l'onglet « Colis ».
      expect(k('shopping-request-address'), findsNothing);
      expect(find.byType(SenderStickyBar), findsNothing);
      expect(find.byType(AppBar), findsOneWidget);
      await closeParcel(tester);
    });

    testWidgets('vue du voyageur : le client, son départ à lui, son rôle dans '
        'la mesure', (tester) async {
      fakes.register(
        conversation: ConversationOpenSuccess(
          parcelConversation(fromTraveler: true, call: false),
        ),
        request: BidNegotiationLoaded(parcelRequest(role: 'TRAVELER')),
      );
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        traveler: true,
      );
      await openDiscussion(tester);
      expect(find.text('Awa Koné'), findsOneWidget);
      expect(find.text('Vous partez le jeu. 10 janv.'), findsOneWidget);
      expect(find.text('Appeler'), findsNothing);
      expect(tabsLogged(), [
        {'tab': 'discussion', 'role': 'traveler'},
      ]);
      await closeParcel(tester);
    });

    testWidgets('voyageur déjà parti : la date au passé', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(
          status: 'IN_TRANSIT',
          departureDate: DateTime(2026, 1, 5),
        ),
      );
      await openDiscussion(tester);
      expect(find.text('Départ le lun. 5 janv.'), findsOneWidget);
      await closeParcel(tester);
    });

    testWidgets('?tab=discussion : la discussion tout de suite, sans mesure '
        'd onglet, le colis monté à sa première ouverture', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        initialTab: ShoppingParcelTab.discussion,
      );
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(
        find.byType(ShoppingParcelBody, skipOffstage: false),
        findsNothing,
      );
      expect(tabsLogged(), isEmpty);

      await tester.tap(parcelTab);
      await settleParcel(tester);
      expect(find.byType(ShoppingParcelBody), findsOneWidget);
      await closeParcel(tester);
    });

    testWidgets('demande illisible : les messages restent', (tester) async {
      fakes.register(request: const BidNegotiationError(OfflineException()));
      fakes.deal.messages([
        dealMessage('m', 'Bonjour', DateTime.utc(2026, 12, 24, 18)),
      ]);
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        initialTab: ShoppingParcelTab.discussion,
      );
      expect(find.text('Bonjour'), findsOneWidget);
      expect(k('chat-composer-field'), findsOneWidget);
      expect(k('nego-bubble-m1'), findsNothing);
      await closeParcel(tester);
    });

    testWidgets('conversation illisible : « Réessayer » la relit, le colis '
        'reste accessible', (tester) async {
      fakes.register(
        conversation: const ConversationOpenError(OfflineException()),
      );
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        initialTab: ShoppingParcelTab.discussion,
      );
      expect(find.byType(ChatScreen), findsNothing);
      expect(find.text('Moussa Koné'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      expect(fakes.deal.opened, hasLength(2));

      fakes.openings.add(ConversationOpenSuccess(parcelConversation()));
      await settleParcel(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
      await tester.tap(parcelTab);
      await settleParcel(tester);
      expect(find.byType(ShoppingParcelBody), findsOneWidget);
      await closeParcel(tester);
    });

    testWidgets('personne bloquée : la conversation se relit sur place, avec '
        'ses nouveaux droits', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        initialTab: ShoppingParcelTab.discussion,
        pushed: pushed,
      );
      expect(find.text('Appeler'), findsOneWidget);
      expect(fakes.deal.opened, hasLength(1));

      fakes.blocks.notifyBlocked('other');
      await tester.pump();
      expect(fakes.deal.opened, hasLength(2));
      fakes.openings.add(const ConversationOpenLoading());
      await tester.pump();
      expect(find.byType(ChatScreen), findsOneWidget);

      fakes.openings.add(
        ConversationOpenSuccess(parcelConversation(call: false)),
      );
      await settleParcel(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.text('Appeler'), findsNothing);
      expect(pushed, isEmpty);
      await closeParcel(tester);
    });

    testWidgets('le colis avance pendant la discussion : la conversation est '
        'relue, une fois', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        initialTab: ShoppingParcelTab.discussion,
      );
      expect(fakes.deal.chatted.whereType<ChatBidDecided>(), isEmpty);
      for (var i = 0; i < 2; i++) {
        fakes.bidStates.add(
          BidDetailLoaded(shoppingTestBid(status: 'HANDED_OVER')),
        );
        await settleParcel(tester);
      }
      expect(fakes.deal.chatted.whereType<ChatBidDecided>(), hasLength(1));
      await closeParcel(tester);
    });
  });

  group('boutons de la fiche', () {
    testWidgets('« Contacter le voyageur » passe à l onglet, sans écran de '
        'plus', (tester) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        pushed: pushed,
      );
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contacter le voyageur'));
      await settleParcel(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(fakes.screenOpened, isEmpty);
      expect(pushed, isEmpty);
      // Pas un toucher d'onglet.
      expect(tabsLogged(), isEmpty);
      await closeParcel(tester);
    });

    testWidgets('« Contacter l expéditeur », du menu et de la carte', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        traveler: true,
        size: const Size(390, 2600),
      );
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Contacter l'expéditeur"));
      await settleParcel(tester);
      expect(find.byType(ChatScreen), findsOneWidget);

      await tester.tap(parcelTab);
      await settleParcel(tester);
      final card = find.bySemanticsLabel("Contacter l'expéditeur");
      await tester.ensureVisible(card.first);
      await tester.tap(card.first);
      await settleParcel(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(fakes.screenOpened, isEmpty);
      await closeParcel(tester);
    });
  });

  group('retour', () {
    testWidgets('Android : de la discussion au colis, puis la fiche se ferme', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
      await openDiscussion(tester);

      await tester.binding.handlePopRoute();
      await settleParcel(tester);
      expect(find.byType(ShoppingParcelBody), findsOneWidget);
      expect(find.byType(ChatScreen), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('liste'), findsOneWidget);
    });

    testWidgets('la flèche fait de même', (tester) async {
      fakes.register();
      await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
      await openDiscussion(tester);
      await tester.tap(find.byType(DonyAppBarBackButton));
      await settleParcel(tester);
      expect(find.byType(ShoppingParcelBody), findsOneWidget);
      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      expect(find.text('liste'), findsOneWidget);
    });

    testWidgets('ouverte par un lien : le retour quitte la fiche', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        initialTab: ShoppingParcelTab.discussion,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('liste'), findsOneWidget);
    });

    testWidgets(
      'iPhone : le geste au bord quitte la fiche, jamais coupé',
      (tester) async {
        fakes.register();
        await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
        await openDiscussion(tester);
        await tester.dragFrom(const Offset(2, 400), const Offset(350, 0));
        await tester.pumpAndSettle();
        expect(find.text('liste'), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group('clavier', () {
    testWidgets('la saisie se pose juste au-dessus, une seule fois', (
      tester,
    ) async {
      fakes.register();
      await pumpShoppingParcel(
        tester,
        fakes,
        bid: shoppingTestBid(),
        size: const Size(360, 640),
      );
      await openDiscussion(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280 * 3);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final field = tester.getRect(k('chat-composer-field'));
      expect(field.bottom, lessThanOrEqualTo(640 - 280));
      expect(field.bottom, greaterThan(640 - 280 - 40));

      // Un message refusé le dit au-dessus du clavier, pas dessous.
      await tester.enterText(
        k('chat-composer-field'),
        'Mon numéro : 06 12 34 56 78',
      );
      await tester.pump();
      await tester.tap(k('chat-send-button'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.getRect(find.byType(SnackBar)).bottom,
        lessThanOrEqualTo(640 - 280 + 0.5),
      );
      await closeParcel(tester);
    });
  });

  testWidgets('nom, numéro et messages sous le masque du replay ; mesures sans '
      'rien de personnel', (tester) async {
    fakes.register();
    await pumpShoppingParcel(tester, fakes, bid: shoppingTestBid());
    Finder masked(Finder of) =>
        find.ancestor(of: of, matching: find.byType(DonyReplayMask));
    expect(masked(k('shopping-parcel-number')), findsWidgets);
    await openDiscussion(tester);
    expect(masked(find.text('Moussa Diallo')), findsWidgets);
    expect(masked(k('nego-bubble-m1')), findsWidgets);
    for (final (_, properties) in fakes.deal.logged) {
      for (final leak in ['Moussa', 'Awa', 'DON-', 'Zara', '40', 'bid-shop']) {
        expect('$properties', isNot(contains(leak)));
      }
    }
    await closeParcel(tester);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    for (final traveler in [false, true]) {
      testWidgets('360 × 640, ${locale.languageCode}, sombre, × 1,5, '
          '${traveler ? 'voyageur' : 'client'} : rien de coupé dans la barre '
          'ni les onglets', (tester) async {
        fakes.register(
          unreadCount: 120,
          request: BidNegotiationLoaded(
            parcelRequest(role: traveler ? 'TRAVELER' : 'SENDER'),
          ),
        );
        await pumpShoppingParcel(
          tester,
          fakes,
          bid: shoppingTestBid(
            status: 'HANDED_OVER',
            departureDate: DateTime(2030, 9, 25),
          ),
          traveler: traveler,
          locale: locale,
          size: const Size(360, 640),
          textScale: 1.5,
          dark: true,
        );
        void nothingCut(Finder scope) {
          for (final paragraph in renderedParagraphs(tester, scope)) {
            final text = paragraph.text.toPlainText();
            expect(paragraph.didExceedMaxLines, isFalse, reason: text);
            expect(
              paragraph.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(paragraph.size.width + 0.5),
              reason: text,
            );
          }
        }

        expect(tester.takeException(), isNull);
        nothingCut(find.byType(ShoppingParcelAppBar));
        await openDiscussion(tester);
        expect(tester.takeException(), isNull);
        nothingCut(k('chat-embed-band'));
        await closeParcel(tester);
      });
    }
  }
}
