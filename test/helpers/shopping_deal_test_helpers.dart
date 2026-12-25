// La demande d'un achat en ligne dans la conversation de son colis : blocs
// simulés enregistrés dans `getIt`, et montage de l'écran par ses deux entrées
// (la demande, Messages).
import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_bloc.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_state.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_bloc.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_event.dart';
import 'package:dony/features/matching/bloc/contact_reveal/contact_reveal_state.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/presentation/screens/bid_negotiation_page.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/conversation_notifications/conversation_notifications_cubit.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_cubit.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/features/messaging/presentation/conversation_entry.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../features/messaging/helpers/fake_voice.dart';
import 'error_reporting_test_doubles.dart';

class MockNegotiationBloc
    extends MockBloc<BidNegotiationEvent, BidNegotiationState>
    implements BidNegotiationBloc {}

class MockChatBloc extends MockBloc<ChatEvent, ChatState> implements ChatBloc {}

class MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class MockShoppingAddressCubit extends MockCubit<ShoppingAddressState>
    implements ShoppingAddressCubit {}

class MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class MockBidAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

class _MockPaymentBloc extends MockBloc<PaymentEvent, PaymentState>
    implements PaymentBloc {}

class _MockContactReveal
    extends MockBloc<ContactRevealEvent, ContactRevealState>
    implements ContactRevealBloc {}

class _MockConversations extends Mock implements ConversationRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Conversation du colis `bid1` avec Moussa (ou Awa, [sender]).
ConversationModel dealConversation({
  bool fromTraveler = false,
  bool media = true,
  bool? voice = false,
  bool call = false,
  String? kind = 'SHOPPING',
  String? status = 'NEGOTIATING',
  bool readOnly = false,
  bool purged = false,
}) => ConversationModel(
  id: 'conv-1',
  bidId: 'bid1',
  firestoreConversationId: 'conv_bid1',
  otherParticipant: ParticipantModel(
    id: 'other',
    name: fromTraveler ? 'Awa Koné' : 'Moussa Diallo',
    role: fromTraveler ? 'Expéditeur' : 'Voyageur',
  ),
  tripOrigin: 'Paris',
  tripDestination: 'Abidjan',
  mediaAllowed: media,
  voiceAllowed: voice,
  callAvailable: call,
  parcelKind: kind,
  parcelStatus: status,
  readOnly: readOnly,
  messagesPurged: purged,
);

/// Message du fil. [mine] : écrit par le lecteur (uid vide dans les tests, où
/// Firebase n'est pas là).
MessageModel dealMessage(
  String id,
  String body,
  DateTime at, {
  bool mine = false,
  bool system = false,
}) => MessageModel(
  id: id,
  senderId: system
      ? 'system'
      : mine
      ? ''
      : 'other-uid',
  body: body,
  type: system ? MessageType.system : MessageType.text,
  sentAt: at,
);

/// Blocs simulés de l'écran, enregistrés dans `getIt` par [register].
class ShoppingDealFakes {
  final negotiation = MockNegotiationBloc();
  final chat = MockChatBloc();
  final opening = MockConversationOpenBloc();
  final address = MockShoppingAddressCubit();
  final bids = MockBidBloc();
  final acceptance = MockBidAcceptanceBloc();
  final recorder = FakeVoiceRecorder();

  /// Événements reçus, dans l'ordre.
  final asked = <BidNegotiationEvent>[];
  final chatted = <ChatEvent>[];
  final opened = <ConversationOpenEvent>[];
  final logged = <(String, Map<String, Object>?)>[];

  static void registerFallbacks() {
    registerFallbackValue(const BidNegotiationFetchRequested('x'));
    registerFallbackValue(const ConversationOpenRequested('x'));
    registerFallbackValue(const ChatReplyCancelled());
  }

  void register() {
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((call) async {
      logged.add((
        call.positionalArguments.first as String,
        call.namedArguments[#properties] as Map<String, Object>?,
      ));
    });
    final payment = _MockPaymentBloc();
    when(() => payment.state).thenReturn(const PaymentInitial());
    final reveal = _MockContactReveal();
    when(() => reveal.state).thenReturn(const ContactRevealInitial());
    when(() => acceptance.state).thenReturn(acs.BidAcceptanceInitial());
    when(() => bids.state).thenReturn(BidInitial());
    when(() => negotiation.add(any())).thenAnswer(
      (i) => asked.add(i.positionalArguments.first as BidNegotiationEvent),
    );
    when(
      () => chat.add(any()),
    ).thenAnswer((i) => chatted.add(i.positionalArguments.first as ChatEvent));
    when(() => opening.add(any())).thenAnswer(
      (i) => opened.add(i.positionalArguments.first as ConversationOpenEvent),
    );
    when(() => address.load(any())).thenAnswer((_) async {});
    show(address: const ShoppingAddressLoading());
    messages(const []);
    registerNoopErrorReporting();
    void put<T extends Object>(T Function() factory) {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
      getIt.registerFactory<T>(factory);
    }

    put<AnalyticsService>(() => analytics);
    put<PaymentBloc>(() => payment);
    put<ContactRevealBloc>(() => reveal);
    put<BidNegotiationBloc>(() => negotiation);
    put<BidAcceptanceBloc>(() => acceptance);
    put<BidBloc>(() => bids);
    put<ChatBloc>(() => chat);
    put<ConversationOpenBloc>(() => opening);
    put<ShoppingAddressCubit>(() => address);
    put<VoiceRecorderCubit>(() => VoiceRecorderCubit(recorder, analytics));
    if (getIt.isRegistered<ConversationNotificationsCubit>()) {
      getIt.unregister<ConversationNotificationsCubit>();
    }
    getIt.registerFactoryParam<
      ConversationNotificationsCubit,
      ConversationModel,
      void
    >(
      (conversation, _) => ConversationNotificationsCubit(
        _MockConversations(),
        analytics,
        conversation: conversation,
      ),
    );
  }

  /// État de l'adresse du voyageur.
  void show({
    required ShoppingAddressState address,
    Stream<ShoppingAddressState>? changes,
  }) => whenListen(
    this.address,
    changes ?? const Stream<ShoppingAddressState>.empty(),
    initialState: address,
  );

  /// Messages du fil, du plus ancien au plus récent.
  void messages(
    List<MessageModel> oldestFirst, {
    ConversationModel? conversation,
    bool media = true,
    bool? voice = false,
  }) => chatState(
    ChatLoaded(
      oldestFirst.reversed.toList(),
      mediaAllowed: media,
      voiceAllowed: voice,
      conversation: conversation,
    ),
  );

  void chatState(ChatState state, {Stream<ChatState>? changes}) => whenListen(
    chat,
    changes ?? const Stream<ChatState>.empty(),
    initialState: state,
  );

  /// Conversation du colis, lue depuis la demande.
  void conversation(ConversationOpenState state) => whenListen(
    opening,
    const Stream<ConversationOpenState>.empty(),
    initialState: state,
  );

  List<T> askedFor<T>() => asked.whereType<T>().toList();
  List<Map<String, Object>?> loggedAs(String event) => [
    for (final (name, properties) in logged)
      if (name == event) properties,
  ];
}

/// Monte la demande par la route `/bids/bid1/negotiation`, ou par Messages
/// quand [from] est donnée.
Future<GoRouter> pumpShoppingDeal(
  WidgetTester tester,
  ShoppingDealFakes fakes, {
  BidNegotiation? thread,
  BidNegotiationState? state,
  Stream<BidNegotiationState>? states,
  ConversationModel? from,
  Locale locale = AppL10n.fr,
  Size size = const Size(360, 740),
  double textScale = 1,
  double keyboard = 0,
  bool dark = false,
  List<RouteBase> routes = const [],
  Widget Function(Widget child)? wrap,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  addTearDown(tester.view.reset);
  whenListen(
    fakes.negotiation,
    states ?? const Stream<BidNegotiationState>.empty(),
    initialState:
        state ??
        (thread == null
            ? const BidNegotiationLoading()
            : BidNegotiationLoaded(thread)),
  );
  final router = GoRouter(
    initialLocation: from == null
        ? '/bids/bid1/negotiation'
        : '/conversations/${from.id}',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('liste')),
        routes: [
          GoRoute(
            path: 'bids/:bidId/negotiation',
            builder: (_, s) =>
                BidNegotiationPage(bidId: s.pathParameters['bidId']!),
          ),
          if (from != null)
            GoRoute(
              path: 'conversations/:id',
              builder: (_, _) => ConversationEntry(conversation: from),
            ),
        ],
      ),
      ...routes,
    ],
  );
  addTearDown(router.dispose);
  final app = MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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
  );
  await tester.pumpWidget(
    BlocProvider<BidBloc>.value(
      value: fakes.bids,
      child: wrap?.call(app) ?? app,
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
  return router;
}
