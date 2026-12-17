import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/data/chat_message_validator.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_bid_decision_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/mock_analytics_backend.dart';

class _MockFirestore extends Mock implements FirestoreChatRepository {}

class _MockConversations extends Mock implements ConversationRepository {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {}

const _me = 'uid-traveler';
const _fsId = 'conv_bid-1';

ConversationModel _conversation({
  String? parcelStatus = 'PENDING',
  String role = 'Expéditeur',
  bool readOnly = false,
}) => ConversationModel(
  id: 'conv-1',
  bidId: 'bid-1',
  firestoreConversationId: _fsId,
  otherParticipant: ParticipantModel(id: 'uid-2', name: 'Awa Diop', role: role),
  parcelStatus: parcelStatus,
  readOnly: readOnly,
);

BidModel _bid() => BidModel(
  id: 'bid-1',
  announcementId: 'ann-1',
  senderId: 'sender-1',
  weightKg: 5,
  status: 'PENDING',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  late _MockFirestore fs;
  late _MockConversations conversations;
  late _MockBidBloc bidBloc;
  late _MockAcceptanceBloc accBloc;
  late StreamController<BidState> bidStates;

  final bar = find.byType(ChatBidDecisionBar);
  final composer = find.byType(DonyChatComposer);

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting('fr');
    registerFallbackValue(BidDetailRequested('x'));
    if (!getIt.isRegistered<AnalyticsService>()) {
      getIt.registerSingleton<AnalyticsService>(
        makeEnabledAnalytics(MockAnalyticsBackend()),
      );
    }
    if (!getIt.isRegistered<BlockEventsService>()) {
      getIt.registerSingleton<BlockEventsService>(BlockEventsService());
    }
  });

  tearDownAll(() => GetIt.instance.reset());

  setUp(() {
    final previous = Intl.defaultLocale;
    Intl.defaultLocale = 'fr';
    addTearDown(() => Intl.defaultLocale = previous);
    fs = _MockFirestore();
    conversations = _MockConversations();
    bidBloc = _MockBidBloc();
    accBloc = _MockAcceptanceBloc();
    bidStates = StreamController<BidState>.broadcast();
    addTearDown(bidStates.close);
    whenListen(
      bidBloc,
      bidStates.stream,
      initialState: BidDetailLoaded(_bid()),
    );
    whenListen(
      accBloc,
      const Stream<acs.BidAcceptanceState>.empty(),
      initialState: acs.BidAcceptanceInitial(),
    );
    for (final registered in [BidBloc, BidAcceptanceBloc]) {
      if (registered == BidBloc && getIt.isRegistered<BidBloc>()) {
        getIt.unregister<BidBloc>();
      }
      if (registered == BidAcceptanceBloc &&
          getIt.isRegistered<BidAcceptanceBloc>()) {
        getIt.unregister<BidAcceptanceBloc>();
      }
    }
    getIt.registerFactory<BidBloc>(() => bidBloc);
    getIt.registerFactory<BidAcceptanceBloc>(() => accBloc);
    when(() => fs.messagesStream(any())).thenAnswer((_) => Stream.value([]));
    when(
      () => fs.conversationDeletedStream(any()),
    ).thenAnswer((_) => const Stream.empty());
    when(() => fs.markConversationRead(any(), any())).thenAnswer((_) async {});
    when(
      () => fs.markMessagesRead(
        firestoreConversationId: any(named: 'firestoreConversationId'),
        currentUserUid: any(named: 'currentUserUid'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => fs.perConversationUnreadStream(any()),
    ).thenAnswer((_) => const Stream.empty());
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    ConversationModel conversation,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final analytics = makeDisabledAnalytics(MockAnalyticsBackend());
    unawaited(analytics.onConfigured());
    final bloc = ChatBloc(fs, conversations, analytics);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<ChatBloc>.value(
          value: bloc,
          child: ChatScreen(
            conversation: conversation,
            currentUidOverride: _me,
            onNavigate: (_, _) {},
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('ChatScreen : barre Accepter / Refuser du voyageur', () {
    testWidgets('voyageur, demande en attente : barre au-dessus du composeur, '
        'composeur toujours là', (tester) async {
      await pumpScreen(tester, _conversation());

      expect(bar, findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Accepter'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Refuser'), findsOneWidget);
      expect(composer, findsOneWidget);
      expect(
        tester.getBottomLeft(bar).dy,
        lessThanOrEqualTo(tester.getTopLeft(composer).dy),
      );
    });

    testWidgets(
      'décision prise dans la barre : le chat relit sa conversation',
      (tester) async {
        when(() => conversations.getConversation('conv-1')).thenAnswer(
          (_) async => _conversation(parcelStatus: 'REJECTED', readOnly: true),
        );
        await pumpScreen(tester, _conversation());

        bidStates.add(BidRejected(_bid()));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        verify(() => conversations.getConversation('conv-1')).called(1);
        expect(composer, findsNothing, reason: 'fil en lecture seule');
      },
    );

    testWidgets('carte autorisée en attente de réponse : barre visible', (
      tester,
    ) async {
      await pumpScreen(tester, _conversation(parcelStatus: 'PAYMENT_ESCROWED'));

      expect(bar, findsOneWidget);
    });

    testWidgets('côté expéditeur : aucune barre', (tester) async {
      await pumpScreen(tester, _conversation(role: 'Voyageur'));

      expect(bar, findsNothing);
      expect(composer, findsOneWidget);
    });

    testWidgets('demande déjà acceptée : aucune barre', (tester) async {
      await pumpScreen(tester, _conversation(parcelStatus: 'ACCEPTED'));

      expect(bar, findsNothing);
    });

    testWidgets('négociation de prix : aucune barre', (tester) async {
      await pumpScreen(tester, _conversation(parcelStatus: 'NEGOTIATING'));

      expect(bar, findsNothing);
    });

    testWidgets('fil en lecture seule : aucune barre', (tester) async {
      await pumpScreen(tester, _conversation(readOnly: true));

      expect(bar, findsNothing);
    });
  });

  group('Questions avant acceptation : mêmes garde-fous que tout chat', () {
    test('un numéro de téléphone écrit avant l\'acceptation est refusé', () {
      final result = ChatMessageValidator().validate(
        'Appelle moi au 06 12 34 56 78',
        now: DateTime(2026, 12, 17, 12),
      );

      expect(result, isA<ChatValidationBlocked>());
      expect((result as ChatValidationBlocked).reason, 'contact');
    });
  });
}
