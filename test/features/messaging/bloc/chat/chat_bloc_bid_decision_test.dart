import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_analytics_backend.dart';

class _MockFirestore extends Mock implements FirestoreChatRepository {}

class _MockConversations extends Mock implements ConversationRepository {}

const _fs = 'conv_bid-1';
const _me = 'uid-traveler';

ConversationModel _conversation({
  bool readOnly = false,
  bool mediaAllowed = false,
  String parcelStatus = 'PENDING',
}) => ConversationModel(
  id: 'api-1',
  bidId: 'bid-1',
  firestoreConversationId: _fs,
  otherParticipant: const ParticipantModel(
    id: 'o',
    name: 'Awa',
    role: 'Expéditeur',
  ),
  parcelStatus: parcelStatus,
  readOnly: readOnly,
  mediaAllowed: mediaAllowed,
);

void main() {
  late _MockFirestore fs;
  late _MockConversations conversations;

  setUp(() {
    fs = _MockFirestore();
    conversations = _MockConversations();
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

  Future<ChatBloc> open() async {
    final analytics = makeDisabledAnalytics(MockAnalyticsBackend());
    await analytics.onConfigured();
    final bloc = ChatBloc(fs, conversations, analytics);
    addTearDown(bloc.close);
    bloc.add(
      const ChatSubscribeRequested(
        _fs,
        currentUserUid: _me,
        conversationId: 'api-1',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<ChatLoaded>());
    return bloc;
  }

  group('ChatBidDecided', () {
    test('acceptée : le modèle relu remplace celui de l\'ouverture, photos '
        'permises', () async {
      when(() => conversations.getConversation('api-1')).thenAnswer(
        (_) async =>
            _conversation(mediaAllowed: true, parcelStatus: 'ACCEPTED'),
      );
      final bloc = await open();

      bloc.add(const ChatBidDecided());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state = bloc.state as ChatLoaded;
      expect(state.conversation?.parcelStatus, 'ACCEPTED');
      expect(state.mediaAllowed, isTrue);
    });

    test(
      'refusée : le back rend le fil en lecture seule, le chat aussi',
      () async {
        when(() => conversations.getConversation('api-1')).thenAnswer(
          (_) async => _conversation(readOnly: true, parcelStatus: 'REJECTED'),
        );
        final bloc = await open();

        bloc.add(const ChatBidDecided());
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(bloc.state, isA<ChatReadOnly>());
      },
    );

    test('lecture en échec : le chat reste tel quel', () async {
      when(
        () => conversations.getConversation('api-1'),
      ).thenThrow(Exception('réseau'));
      final bloc = await open();

      bloc.add(const ChatBidDecided());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state, isA<ChatLoaded>());
    });
  });
}
