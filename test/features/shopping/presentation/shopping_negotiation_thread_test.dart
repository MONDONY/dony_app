// Demande d'un achat en ligne : accord de réception du voyageur avant
// « Accepter » et « Autre prix », feuille rouverte sur un refus 422 du back,
// ce que le voyageur sait avant de répondre, les espèces à la livraison ; et,
// côté client, demande fermée : rien de payé ni de commandé. La conversation du
// colis n'est pas lue ici : la demande n'en dépend pas.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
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
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_consent_guard.dart'
    show ensureShoppingConsent;
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/error_reporting_test_doubles.dart';
import '../../../helpers/shopping_consent_test_helpers.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';
import '../../../helpers/shopping_option_test_helpers.dart'
    show ShoppingOptionFakes, readyShoppingOption, registerShoppingOptionFakes;

class _MockNegotiationBloc
    extends MockBloc<BidNegotiationEvent, BidNegotiationState>
    implements BidNegotiationBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockBidAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

const _settle = Duration(milliseconds: 600);

extension on String {
  /// Les montants portent une espace insécable.
  String get nbsp => replaceAll(' ', '\u00A0');
}

BidNegotiation _thread({
  String role = 'TRAVELER',
  String status = 'NEGOTIATING',
  bool myTurn = true,
  bool shopping = true,
  bool consentGiven = false,
  List<ShoppingItem> items = const [],
  List<BidNegotiationMessage> messages = const [],
  bool roundsLimited = true,
  BidPaymentMethod? paymentMethod,
  DateTime? departureDate,
  String content = 'Vêtements',
  String? description,
}) => BidNegotiation(
  bidId: 'bid1',
  announcementId: 'ann1',
  status: status,
  role: role,
  round: 1,
  maxRounds: 5,
  myTurn: myTurn,
  canCounter: true,
  proposedGrossEur: 32.1,
  netEur: role == 'TRAVELER' ? 30 : null,
  weightKg: 2,
  contentCategory: content,
  description: description,
  counterpartyName: role == 'TRAVELER' ? 'Awa T.' : 'Moussa K.',
  departureCity: 'Paris',
  arrivalCity: 'Abidjan',
  departureDate: departureDate,
  messages: messages,
  parcelKind: shopping ? 'SHOPPING' : 'STANDARD',
  shoppingMerchantName: shopping ? 'Zara' : null,
  shoppingExpectedDeliveryDate: shopping ? DateTime(2026, 12, 15) : null,
  shoppingParcelValue: shopping ? 79.9 : null,
  shoppingParcelValueCurrency: shopping ? 'EUR' : null,
  shoppingCartCaptureUrl: shopping
      ? 'https://cdn.test/bids/s1/panier.jpg?sig=1'
      : null,
  shoppingConsentGiven: consentGiven,
  shoppingItems: items,
  roundsLimited: roundsLimited,
  paymentMethod: paymentMethod,
);

void main() {
  late _MockNegotiationBloc bloc;
  late _MockBidAcceptanceBloc acceptance;
  late MockShoppingRepository shopping;
  late List<Object?> searches;
  late List<BidNegotiationEvent> events;
  late _MockConversationOpenBloc conversationOpen;
  late List<String> pushed;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(const BidNegotiationFetchRequested('fallback'));
    registerFallbackValue(const ConversationOpenRequested('fallback'));
  });

  setUp(() async {
    await getIt.reset();
    // Comme en prod pour un compte NON testeur : interrupteur du back allumé,
    // drapeau PostHog `shopping-achat-en-ligne` éteint pour ce compte. Le fil
    // d'un achat déjà créé (bloc, accord de réception, avis) n'en dépend
    // jamais ; seul « Trouver un autre voyageur » (point d'entrée) le suit.
    setShoppingConfig(const ShoppingConfig(enabled: true));
    setShoppingAccountFlag(false);
    registerNoopErrorReporting();
    DonySnackbar.clearDedup();
    bloc = _MockNegotiationBloc();
    acceptance = _MockBidAcceptanceBloc();
    when(() => acceptance.state).thenReturn(acs.BidAcceptanceInitial());
    final payment = _MockPaymentBloc();
    when(() => payment.state).thenReturn(const PaymentInitial());
    getIt.registerFactory<PaymentBloc>(() => payment);
    shopping = registerShoppingConsentFakes();
    searches = [];
    events = [];
    pushed = [];
    conversationOpen = _MockConversationOpenBloc();
    whenListen(
      conversationOpen,
      const Stream<ConversationOpenState>.empty(),
      initialState: const ConversationOpenInitial(),
    );
    getIt.registerFactory<ConversationOpenBloc>(() => conversationOpen);
    when(() => bloc.add(any())).thenAnswer(
      (i) => events.add(i.positionalArguments.first as BidNegotiationEvent),
    );
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester,
    BidNegotiationState state, {
    Stream<BidNegotiationState>? states,
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      bloc,
      states ?? const Stream<BidNegotiationState>.empty(),
      initialState: state,
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const BidNegotiationThreadScreen(bidId: 'bid1'),
        ),
        GoRoute(
          path: '/conversations/:id',
          builder: (_, s) {
            pushed.add(s.uri.path);
            return const Scaffold(body: Text('conversation'));
          },
        ),
        GoRoute(
          path: '/bids/:id/mobile-money/awaiting',
          builder: (_, s) {
            pushed.add(s.uri.path);
            return const Scaffold(body: Text('mobile money'));
          },
        ),
        GoRoute(
          path: '/shopping/voyageurs',
          builder: (_, s) {
            searches.add(s.extra);
            return const Scaffold(body: Text('voyageurs'));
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
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(_settle);
  }

  List<T> added<T>() => events.whereType<T>().toList();

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settleSheet(tester);
    await tester.tap(finder);
    await settleSheet(tester);
  }

  group('voyageur', () {
    testWidgets('résumé déplié à l’ouverture : son net, la capture du panier, '
        'la vérification', (tester) async {
      await pump(tester, BidNegotiationLoaded(_thread()));

      expect(find.byKey(const Key('shopping-request-details')), findsOneWidget);
      expect(find.byKey(const Key('nego-net-amount')), findsOneWidget);
      expect(find.byKey(const Key('nego-total-amount')), findsNothing);
      expect(find.text('Attend votre réponse'), findsOneWidget);
      expect(find.text('À répondre'), findsOneWidget);
      expect(find.textContaining('30 €'.nbsp), findsNWidgets(2));
      expect(find.textContaining('32,10'), findsNothing);
      expect(
        find.byKey(const Key('shopping-request-cart-capture')),
        findsOneWidget,
      );
      expect(find.text('Vous ouvrez et vérifiez le colis'), findsOneWidget);
    });

    testWidgets('les articles sur une ligne chacun, à ouvrir d’un toucher', (
      tester,
    ) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            items: [
              shoppingTestItem(quantity: 2, options: 'Taille M'),
              shoppingTestItem(id: 'i2'),
            ],
          ),
        ),
      );

      expect(find.text('Robe en lin'), findsNWidgets(2));
      final extras = tester.widget<Text>(
        find.byKey(const Key('shopping-items-extras-item-1')),
      );
      expect(extras.data, allOf(contains('2'), contains('Taille M')));
      expect(find.byKey(const Key('shopping-items-open-i2')), findsOneWidget);
      expect(find.text('Ouvrir le panier'), findsNothing);
      expect(
        find.ancestor(
          of: find.text('Robe en lin').first,
          matching: find.byType(DonyReplayMask),
        ),
        findsWidgets,
      );
    });

    testWidgets('Accepter sans accord : la feuille d’abord ; fermée, rien '
        'n’est envoyé ; accord donné, l’acceptation part', (tester) async {
      await pump(tester, BidNegotiationLoaded(_thread()));

      await tapVisible(tester, find.byKey(const Key('nego-accept-btn')));
      expect(consentSheetTitle, findsOneWidget);
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);

      await closeConsentSheet(tester);
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);

      await tapVisible(tester, find.byKey(const Key('nego-accept-btn')));
      await completeConsentSheet(tester);

      verify(() => shopping.recordConsent('bid1', any())).called(1);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('Contre-offre sans accord : la feuille d’accord avant celle '
        'du prix', (tester) async {
      await pump(tester, BidNegotiationLoaded(_thread()));

      await tapVisible(tester, find.byKey(const Key('nego-counter-btn')));
      expect(consentSheetTitle, findsOneWidget);
      expect(find.byKey(const Key('nego-counter-submit')), findsNothing);

      await closeConsentSheet(tester);
      expect(find.byKey(const Key('nego-counter-submit')), findsNothing);

      await tapVisible(tester, find.byKey(const Key('nego-counter-btn')));
      await completeConsentSheet(tester);
      expect(find.byKey(const Key('nego-counter-submit')), findsOneWidget);
    });

    testWidgets('accord déjà donné : Accepter part sans feuille', (
      tester,
    ) async {
      await pump(tester, BidNegotiationLoaded(_thread(consentGiven: true)));

      await tapVisible(tester, find.byKey(const Key('nego-accept-btn')));

      expect(consentSheetTitle, findsNothing);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('colis ordinaire : Accepter inchangé, pas de bloc', (
      tester,
    ) async {
      await pump(tester, BidNegotiationLoaded(_thread(shopping: false)));

      expect(find.byKey(const Key('shopping-request-summary')), findsNothing);
      expect(find.byKey(const Key('nego-hero')), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('nego-accept-btn')));

      expect(consentSheetTitle, findsNothing);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('refus 422 shopping-reception-consent-required (course) : la '
        'feuille se rouvre au lieu du message, le fil est relu après '
        'l’accord', (tester) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      final thread = _thread(consentGiven: true);
      await pump(tester, BidNegotiationLoaded(thread), states: states.stream);

      states.add(
        BidNegotiationError(
          const ValidationException(
            'consent',
            code: 'shopping-reception-consent-required',
          ),
          negotiation: thread,
        ),
      );
      await settleSheet(tester);

      expect(consentSheetTitle, findsOneWidget);
      expect(find.text('Accord de réception requis'), findsNothing);

      await completeConsentSheet(tester);
      expect(added<BidNegotiationFetchRequested>(), isNotEmpty);
    });
  });

  group('option réglée sur le trajet', () {
    final change = find.byKey(const Key('shopping-decision-change'));
    final commitment = find.byKey(const Key('shopping-decision-commitment'));
    final accept = find.byKey(const Key('nego-accept-btn'));
    late ShoppingOptionFakes fakes;

    setUp(() {
      fakes = registerShoppingOptionFakes(shopping: shopping);
      when(
        () => shopping.tripOption('ann1'),
      ).thenAnswer((_) async => readyShoppingOption);
    });

    Future<void> open(WidgetTester tester, {BidNegotiation? thread}) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          thread ?? _thread(departureDate: DateTime(2026, 12, 20)),
        ),
      );
      await settleSheet(tester);
    }

    testWidgets('la demande dit tout avant le bouton : arrivée, marge, '
        'adresse masquée du replay, vérification, engagement', (tester) async {
      await open(tester);
      expect(
        find.text(
          'Le carton arrive chez vous vers le 15\u00A0déc., 5 jours avant '
          'votre départ',
        ),
        findsOneWidget,
      );
      final address = find.textContaining('24 rue des Pyrénées');
      expect(address, findsOneWidget);
      expect(
        find.ancestor(of: address, matching: find.byType(DonyReplayMask)),
        findsWidgets,
      );
      expect(
        find.text('Awa la verra après votre accord et le paiement'),
        findsOneWidget,
      );
      expect(find.text('Vous ouvrez et vérifiez le colis'), findsOneWidget);
      expect(commitment, findsOneWidget);
    });

    testWidgets('l\'adresse montrée porte le complément', (tester) async {
      when(() => shopping.tripOption('ann1')).thenAnswer(
        (_) async => const TripShoppingOption(
          enabled: true,
          pickupAddressId: 'addr-1',
          address: ShoppingReceptionAddress(
            street: '24 rue des Pyrénées',
            extra: 'Bât. C',
            postalCode: '75020',
            city: 'Paris',
            country: 'FR',
            recipientName: 'Moussa Koné',
          ),
          recipientName: 'Moussa Koné',
        ),
      );
      await open(tester);
      expect(
        find.text('24 rue des Pyrénées, Bât. C, 75020 Paris'),
        findsOneWidget,
      );
    });

    testWidgets('« Accepter » suffit : l\'accord part avec son adresse, sans '
        'feuille', (tester) async {
      await open(tester);
      await tapVisible(tester, accept);

      expect(consentSheetTitle, findsNothing);
      final input =
          verify(
                () => shopping.recordConsent('bid1', captureAny()),
              ).captured.single
              as ReceptionConsentInput;
      expect(input.pickupAddressId, 'addr-1');
      expect(input.recipientName, 'Moussa Koné');
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    group('numéro à appeler', () {
      TripShoppingOption option(String? phone) => TripShoppingOption(
        enabled: true,
        maxKg: 5,
        pickupAddressId: 'addr-1',
        address: readyShoppingOption.address,
        recipientName: 'Moussa Koné',
        phone: phone,
      );

      testWidgets('montré avec l\'adresse sous le masque du replay, il part '
          'avec l\'accord', (tester) async {
        when(
          () => shopping.tripOption('ann1'),
        ).thenAnswer((_) async => option('+33612345678'));
        await open(tester);
        final phone = find.text('Téléphone\u00A0: +33612345678');
        expect(phone, findsOneWidget);
        expect(
          find.ancestor(of: phone, matching: find.byType(DonyReplayMask)),
          findsWidgets,
        );
        await tapVisible(tester, accept);
        final input =
            verify(
                  () => shopping.recordConsent('bid1', captureAny()),
                ).captured.single
                as ReceptionConsentInput;
        expect(input.phone, '+33612345678');
      });

      testWidgets('sans numéro réglé : aucune ligne, rien n\'est envoyé', (
        tester,
      ) async {
        await open(tester);
        expect(find.textContaining('Téléphone'), findsNothing);
        await tapVisible(tester, accept);
        final input =
            verify(
                  () => shopping.recordConsent('bid1', captureAny()),
                ).captured.single
                as ReceptionConsentInput;
        expect(input.phone, isNull);
      });

      testWidgets('changé après un premier accord : l\'accord repart avec le '
          'nouveau numéro', (tester) async {
        await open(tester);
        final context = tester.element(accept);
        Future<bool> consent(String phone) => ensureShoppingConsent(
          context,
          bidId: 'bid1',
          isShopping: true,
          consentGiven: false,
          option: option(phone),
        );
        expect(await consent('+33612345678'), isTrue);
        expect(await consent('+33612345678'), isTrue);
        expect(await consent('+33700000000'), isTrue);
        final sent = verify(
          () => shopping.recordConsent('bid1', captureAny()),
        ).captured.cast<ReceptionConsentInput>();
        expect(sent.map((i) => i.phone), ['+33612345678', '+33700000000']);
      });
    });

    testWidgets('double appui : un seul accord, une seule acceptation', (
      tester,
    ) async {
      final answer = Completer<void>();
      when(
        () => shopping.recordConsent(any(), any()),
      ).thenAnswer((_) => answer.future);
      await open(tester);
      await tester.ensureVisible(accept);
      await settleSheet(tester);
      await tester.tap(accept);
      await tester.tap(accept);
      answer.complete();
      await settleSheet(tester);
      verify(() => shopping.recordConsent('bid1', any())).called(1);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('adresse supprimée du carnet : la feuille la redemande, rien '
        'n\'est accepté sans elle', (tester) async {
      when(() => shopping.recordConsent(any(), any())).thenThrow(
        const NotFoundException(apiCode: 'shopping-pickup-address-not-found'),
      );
      await open(tester);
      // Le carnet ne l'a plus : relue, l'option n'a plus d'adresse.
      when(() => shopping.tripOption('ann1')).thenAnswer(
        (_) async =>
            const TripShoppingOption(enabled: true, recipientName: 'M. Koné'),
      );
      await tapVisible(tester, accept);
      expect(consentSheetTitle, findsOneWidget);
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);
      await closeConsentSheet(tester);
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);
      expect(change, findsNothing);
      expect(commitment, findsNothing);
    });

    testWidgets('panne : le message, rien d\'accepté, un nouvel essai passe', (
      tester,
    ) async {
      var calls = 0;
      when(() => shopping.recordConsent(any(), any())).thenAnswer((_) async {
        if (calls++ == 0) throw const OfflineException();
      });
      await open(tester);
      await tapVisible(tester, accept);
      expect(consentSheetTitle, findsNothing);
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);
      await tester.pump(const Duration(seconds: 7));
      await settleSheet(tester);
      await tapVisible(tester, accept);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('« Changer » : la nouvelle adresse sert à cette réponse', (
      tester,
    ) async {
      await open(tester);
      await tapVisible(tester, change);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-address-addr-2')),
      );
      await tapVisible(tester, find.byKey(const Key('shopping-option-save')));
      expect(find.textContaining('8 avenue de France'), findsOneWidget);
      verify(() => shopping.saveTripOption('ann1', any())).called(1);

      await tapVisible(tester, accept);
      final input =
          verify(
                () => shopping.recordConsent('bid1', captureAny()),
              ).captured.single
              as ReceptionConsentInput;
      expect(input.pickupAddressId, 'addr-2');
    });

    Future<List<String?>> sentAddresses() async => [
      for (final input in verify(
        () => shopping.recordConsent('bid1', captureAny()),
      ).captured.cast<ReceptionConsentInput>())
        input.pickupAddressId,
    ];

    testWidgets('contre-offre fermée, « Changer », puis « Accepter » : '
        'l\'expéditeur verra l\'adresse montrée, pas la première', (
      tester,
    ) async {
      await open(tester);
      await tapVisible(tester, find.byKey(const Key('nego-counter-btn')));
      await tapVisible(tester, find.byTooltip('Fermer'));
      await tapVisible(tester, change);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-consent-address-addr-2')),
      );
      await tapVisible(tester, find.byKey(const Key('shopping-option-save')));
      await tapVisible(tester, accept);
      expect(await sentAddresses(), ['addr-1', 'addr-2']);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('accord déjà donné avec une autre adresse : celle de l\'écran '
        'part, une seule fois', (tester) async {
      await open(
        tester,
        thread: _thread(
          consentGiven: true,
          departureDate: DateTime(2026, 12, 20),
        ),
      );
      await tapVisible(tester, accept);
      await tapVisible(tester, accept);
      expect(await sentAddresses(), ['addr-1']);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(2));
    });

    testWidgets('option éteinte après une contre-offre : la feuille redemande '
        'l\'adresse', (tester) async {
      await open(tester);
      await tapVisible(tester, find.byKey(const Key('nego-counter-btn')));
      await tapVisible(tester, find.byTooltip('Fermer'));
      await tapVisible(tester, change);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-option-disable')),
      );
      expect(change, findsNothing);
      await tapVisible(tester, accept);
      expect(consentSheetTitle, findsOneWidget);
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);
    });

    testWidgets('pendant l\'envoi de l\'accord : « Accepter » tourne, les deux '
        'autres attendent', (tester) async {
      final answer = Completer<void>();
      when(
        () => shopping.recordConsent(any(), any()),
      ).thenAnswer((_) => answer.future);
      await open(tester);
      await tester.ensureVisible(accept);
      await settleSheet(tester);
      await tester.tap(accept);
      await tester.pump(const Duration(milliseconds: 100));
      DonyButton button(String key) =>
          tester.widget<DonyButton>(find.byKey(Key(key)));
      expect(button('nego-accept-btn').isLoading, isTrue);
      expect(button('nego-counter-btn').onPressed, isNull);
      expect(button('nego-reject-btn').onPressed, isNull);
      answer.complete();
      await settleSheet(tester);
      expect(button('nego-accept-btn').isLoading, isFalse);
      expect(button('nego-reject-btn').onPressed, isNotNull);
    });

    testWidgets('option éteinte, ou back sans la route : la feuille d\'accord '
        'comme avant', (tester) async {
      when(() => shopping.tripOption('ann1')).thenAnswer(
        (_) async => readyShoppingOption.withEnabled(enabled: false),
      );
      await open(tester);
      expect(change, findsNothing);
      expect(commitment, findsNothing);
      await tapVisible(tester, accept);
      expect(consentSheetTitle, findsOneWidget);
    });

    testWidgets('pas à lui de répondre, ou côté expéditeur : le réglage n\'est '
        'pas lu', (tester) async {
      await open(tester, thread: _thread(myTurn: false));
      await open(tester, thread: _thread(role: 'SENDER'));
      verifyNever(() => shopping.tripOption(any()));
      expect(find.byKey(const Key('shopping-decision-facts')), findsNothing);
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));
    });
  });

  group('expéditeur', () {
    testWidgets('son tour sur un achat en ligne : Accepter sans feuille', (
      tester,
    ) async {
      await pump(tester, BidNegotiationLoaded(_thread(role: 'SENDER')));

      await tapVisible(tester, find.byKey(const Key('nego-accept-btn')));

      expect(consentSheetTitle, findsNothing);
      expect(added<BidNegotiationAcceptRequested>(), hasLength(1));
    });

    testWidgets('discussion fermée : rien payé ni commandé, « Trouver un '
        'autre voyageur » rouvre les voyageurs avec les mêmes articles', (
      tester,
    ) async {
      // Expéditeur testeur : le Shopping lui est visible.
      setShoppingAccountFlag(true);
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            role: 'SENDER',
            status: 'NEGOTIATION_CLOSED',
            myTurn: false,
            items: [shoppingTestItem()],
            messages: const [
              BidNegotiationMessage(
                id: 'm1',
                kind: BidNegotiationMessageKind.reject,
                authorId: 'trav-1',
              ),
            ],
          ),
        ),
      );

      expect(
        find.text('Moussa ne peut pas prendre votre colis'),
        findsOneWidget,
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);

      await tester.tap(find.text('Trouver un autre voyageur'));
      await tester.pumpAndSettle();
      expect(find.text('voyageurs'), findsOneWidget);
      final draft = (searches.single! as ShoppingTripsArgs).draft;
      expect(draft.items.single.name, 'Robe en lin');
    });

    for (final status in ['CANCELLED', 'NO_SHOW', 'PARCEL_REFUSED']) {
      testWidgets('fil fermé après un accord ($status) : l’expéditeur a pu '
          'payer le marchand, aucun « Rien n’a été payé »', (tester) async {
        await pump(
          tester,
          BidNegotiationLoaded(
            _thread(role: 'SENDER', status: status, myTurn: false),
          ),
        );

        expect(
          find.text('Le détail est sur la fiche du colis.'),
          findsOneWidget,
        );
        expect(find.text("Rien n'a été payé ni commandé."), findsNothing);
        expect(find.text('Trouver un autre voyageur'), findsNothing);
      });
    }

    testWidgets('demande refusée (REJECTED, ancien serveur) : même avis', (
      tester,
    ) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(role: 'SENDER', status: 'REJECTED', myTurn: false),
        ),
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsOneWidget);
      // Sans article exploitable, la sélection est à refaire (bouton caché :
      // ce compte n'est pas dans la liste du drapeau).
      expect(find.text('Refaire ma liste'), findsNothing);

      setShoppingAccountFlag(true);
      await tester.pump();
      expect(find.text('Refaire ma liste'), findsOneWidget);
    });

    testWidgets('discussion fermée, colis ordinaire ou vue voyageur : pas '
        'de message d’achat en ligne', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            role: 'SENDER',
            status: 'NEGOTIATION_CLOSED',
            myTurn: false,
            shopping: false,
          ),
        ),
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsNothing);

      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(status: 'NEGOTIATION_CLOSED', myTurn: false),
        ),
      );
      expect(find.text("Rien n'a été payé ni commandé."), findsNothing);
      expect(find.text('Trouver un autre voyageur'), findsNothing);
      expect(find.text('Demande fermée'), findsOneWidget);
    });
  });

  group('commande en ligne : discuter et payer après l’accord (lot 3)', () {
    testWidgets('la conversation du colis s’ouvre avec la demande, une fois, '
        'avec le rôle du lecteur', (tester) async {
      for (final role in ['SENDER', 'TRAVELER']) {
        await pump(tester, BidNegotiationLoaded(_thread(role: role)));
      }
      final sent = verify(
        () => conversationOpen.add(captureAny()),
      ).captured.cast<ShoppingThreadChatOpenRequested>();
      expect(
        [for (final e in sent) (e.bidId, e.role)],
        [('bid1', 'sender'), ('bid1', 'traveler')],
      );
    });

    testWidgets('colis ordinaire : aucune conversation, la jauge des tours '
        'reste', (tester) async {
      await pump(tester, BidNegotiationLoaded(_thread(shopping: false)));
      verifyNever(() => conversationOpen.add(any()));
      expect(find.byKey(const Key('nego-hero-rounds')), findsOneWidget);
      expect(find.byKey(const Key('nego-shopping-expiry')), findsNothing);
    });

    testWidgets('échéance de 7 jours : seulement si les tours sont sans '
        'limite', (tester) async {
      final expiry = find.byKey(const Key('nego-shopping-expiry'));
      await pump(tester, BidNegotiationLoaded(_thread(roundsLimited: false)));
      // Le back ne compte que les propositions : jamais « sans message ».
      expect(
        tester.widget<Text>(expiry).data,
        'Fermée après 7 jours sans nouvelle proposition',
      );
      await pump(tester, BidNegotiationLoaded(_thread()));
      expect(expiry, findsNothing);
    });

    testWidgets('sender pays only after agreement', (tester) async {
      // En discussion, même à son tour : aucun bouton de paiement.
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(role: 'SENDER', paymentMethod: BidPaymentMethod.stripe),
        ),
      );
      expect(find.byKey(const Key('nego-pay-btn')), findsNothing);

      // Après l'accord : la feuille de paiement existante (checkout).
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            role: 'SENDER',
            status: 'AWAITING_PAYMENT',
            myTurn: false,
            paymentMethod: BidPaymentMethod.stripe,
          ),
        ),
      );
      final pay = find.byKey(const Key('nego-pay-btn'));
      expect(
        find.descendant(
          of: pay,
          matching: find.text('Payer ${formatPriceIn(32.1, 'EUR')}'),
        ),
        findsOneWidget,
      );
      await tapVisible(tester, pay);
      expect(added<BidNegotiationCheckoutRequested>(), hasLength(1));
    });

    testWidgets('mobile money after agreement: existing payment screen', (
      tester,
    ) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            role: 'SENDER',
            status: 'AWAITING_PAYMENT',
            myTurn: false,
            paymentMethod: BidPaymentMethod.mobileMoney,
          ),
        ),
      );
      final pay = find.byKey(const Key('nego-pay-btn'));
      await tester.ensureVisible(pay);
      await tester.pump();
      // Double appui rapide : un seul écran de paiement.
      await tester.tap(pay);
      await tester.tap(pay, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(pushed, ['/bids/bid1/mobile-money/awaiting']);
      expect(added<BidNegotiationCheckoutRequested>(), isEmpty);
    });

    testWidgets('voyageur, sa réponse donnée : il attend, et peut encore '
        'refuser', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(_thread(myTurn: false, roundsLimited: false)),
      );
      expect(find.byKey(const Key('nego-accept-btn')), findsNothing);
      expect(find.text('Regarde votre prix'), findsOneWidget);
      expect(find.text('Awa doit répondre à votre prix'), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pump();
      await tester.pump(_settle);
      await tester.tap(find.text('Refuser la demande'));
      await settleSheet(tester);
      await tapVisible(tester, find.byKey(const Key('nego-cancel-confirm')));
      expect(added<BidNegotiationCancelRequested>(), hasLength(1));
    });

    testWidgets('traveler after agreement: no payment button', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            status: 'AWAITING_PAYMENT',
            myTurn: false,
            paymentMethod: BidPaymentMethod.stripe,
          ),
        ),
      );
      expect(find.text('Awa doit payer le transport'), findsOneWidget);
      expect(find.byKey(const Key('nego-pay-btn')), findsNothing);
    });

    testWidgets('429 negotiation-rate-limited: dedicated message', (
      tester,
    ) async {
      final states = StreamController<BidNegotiationState>.broadcast();
      addTearDown(states.close);
      final thread = _thread(consentGiven: true, roundsLimited: false);
      await pump(tester, BidNegotiationLoaded(thread), states: states.stream);

      states.add(
        BidNegotiationError(
          const RateLimitException('limit', 'negotiation-rate-limited'),
          negotiation: thread,
        ),
      );
      await tester.pump(_settle);
      expect(
        find.text(
          'Trop de propositions en peu de temps. Réessayez dans un moment.',
        ),
        findsOneWidget,
      );
    });
  });

  group('espèces à la livraison (lot 4)', () {
    final notice = find.byKey(const Key('shopping-cash-notice'));

    testWidgets('traveler sees cash on delivery before any button : brut à '
        'encaisser et frais avancés', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(_thread(paymentMethod: BidPaymentMethod.cash)),
      );

      expect(notice, findsOneWidget);
      final text = tester.widget<DonyStatusBanner>(notice).message!;
      expect(
        text,
        'Paiement en espèces à la livraison. Le destinataire vous remet '
        '${formatPriceIn(32.1, 'EUR')} en main propre : gardez le colis tant '
        "que vous n'êtes pas payé. En acceptant, vous avancez "
        '${formatPriceIn(2.1, 'EUR')} de frais de service, compris dans ce '
        'montant.',
      );
      // Au-dessus de tout bouton, et masqué du replay.
      final accept = find.byKey(const Key('nego-accept-btn'));
      expect(
        tester.getBottomLeft(notice).dy,
        lessThan(tester.getTopLeft(accept).dy),
      );
      expect(
        find.ancestor(of: notice, matching: find.byType(DonyReplayMask)),
        findsWidgets,
      );
    });

    testWidgets('frais inconnus (net non servi) : la phrase sans frais', (
      tester,
    ) async {
      await pump(
        tester,
        const BidNegotiationLoaded(
          BidNegotiation(
            bidId: 'bid1',
            announcementId: 'ann1',
            status: 'NEGOTIATING',
            role: 'TRAVELER',
            myTurn: true,
            canCounter: true,
            proposedGrossEur: 32.1,
            parcelKind: 'SHOPPING',
            paymentMethod: BidPaymentMethod.cash,
          ),
        ),
      );
      expect(find.textContaining('vous avancez'), findsNothing);
      expect(
        find.textContaining('gardez le colis tant que vous n'),
        findsOneWidget,
      );
    });

    testWidgets('sender sees who pays', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(role: 'SENDER', paymentMethod: BidPaymentMethod.cash),
        ),
      );
      // Dit avant d'accepter, puis en entier dans le résumé.
      expect(find.textContaining('En espèces, à la livraison'), findsOneWidget);
      await tapVisible(
        tester,
        find.byKey(const Key('shopping-request-summary')),
      );
      expect(
        find.text(
          'Paiement en espèces à la livraison : la personne qui reçoit le '
          'colis remettra ${formatPriceIn(32.1, 'EUR')} au voyageur. '
          'Prévenez-la.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('consent sheet states cash on delivery', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(_thread(paymentMethod: BidPaymentMethod.cash)),
      );
      await tapVisible(tester, find.byKey(const Key('nego-accept-btn')));
      expect(consentSheetTitle, findsOneWidget);
      expect(
        find.text(
          'Payé en espèces à la livraison : ${formatPriceIn(32.1, 'EUR')}',
        ),
        findsOneWidget,
      );
      expect(added<BidNegotiationAcceptRequested>(), isEmpty);
    });

    testWidgets('card thread shows no cash notice, nor an ordinary cash '
        'thread', (tester) async {
      await pump(
        tester,
        BidNegotiationLoaded(_thread(paymentMethod: BidPaymentMethod.stripe)),
      );
      expect(notice, findsNothing);

      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(shopping: false, paymentMethod: BidPaymentMethod.cash),
        ),
      );
      expect(notice, findsNothing);
      expect(find.textContaining('à la livraison'), findsNothing);
    });

    testWidgets('accord conclu (colis accepté) : plus de bandeau', (
      tester,
    ) async {
      await pump(
        tester,
        BidNegotiationLoaded(
          _thread(
            role: 'SENDER',
            status: 'ACCEPTED',
            myTurn: false,
            paymentMethod: BidPaymentMethod.cash,
          ),
        ),
      );
      expect(notice, findsNothing);
    });

    for (final role in ['SENDER', 'TRAVELER']) {
      testWidgets('422 cash-not-accepted à l’accord ($role) : quoi faire, '
          'pas seulement le refus', (tester) async {
        final states = StreamController<BidNegotiationState>.broadcast();
        addTearDown(states.close);
        final thread = _thread(
          role: role,
          consentGiven: true,
          paymentMethod: BidPaymentMethod.cash,
        );
        await pump(tester, BidNegotiationLoaded(thread), states: states.stream);

        states.add(
          BidNegotiationError(
            const ValidationException('cash', code: 'cash-not-accepted'),
            negotiation: thread,
          ),
        );
        await tester.pump(_settle);
        expect(
          find.text(
            role == 'SENDER'
                ? "Le voyageur n'accepte plus les espèces : annulez votre "
                      'demande et refaites-la par carte ou Mobile Money.'
                : "Votre trajet n'accepte plus les espèces. Rouvrez les "
                      'espèces sur votre trajet, ou refusez la proposition.',
          ),
          findsOneWidget,
        );
      });
    }
  });
}
