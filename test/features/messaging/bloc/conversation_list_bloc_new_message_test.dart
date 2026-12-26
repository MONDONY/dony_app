import 'dart:async';

import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_bloc.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_event.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_state.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockConversationRepository extends Mock
    implements ConversationRepository {}

class _MockFirestoreChatRepository extends Mock
    implements FirestoreChatRepository {}

ConversationModel _conv(String id, {String? lastMessage}) => ConversationModel(
  id: id,
  bidId: 'bid-$id',
  firestoreConversationId: 'conv_$id',
  otherParticipant: const ParticipantModel(id: 'u', name: 'Awa D'),
  lastMessagePreview: lastMessage,
);

/// La liste des conversations n'était relue qu'au toucher de l'onglet : un
/// message reçu ensuite n'y apparaissait pas (ancien aperçu), ni une nouvelle
/// conversation.
void main() {
  const delay = Duration(milliseconds: 20);

  late _MockConversationRepository repo;
  late _MockFirestoreChatRepository firestore;
  late StreamController<void> newMessages;
  late StreamController<Map<String, int>> unread;
  late List<ConversationModel> server;
  late int loads;
  late ConversationListBloc bloc;

  setUp(() {
    repo = _MockConversationRepository();
    firestore = _MockFirestoreChatRepository();
    newMessages = StreamController<void>.broadcast();
    unread = StreamController<Map<String, int>>.broadcast();
    server = [_conv('a', lastMessage: 'Ancien')];
    loads = 0;
    when(() => repo.getConversationPage()).thenAnswer((_) async {
      loads++;
      return ConversationPage(server);
    });
    when(() => repo.getArchivedConversations()).thenAnswer((_) async => []);
    when(
      () => firestore.perConversationUnreadStream(any()),
    ).thenAnswer((_) => unread.stream);
    when(
      () => firestore.cleanupOrphanUnreadCounters(
        currentUserUid: any(named: 'currentUserUid'),
        validFirestoreIds: any(named: 'validFirestoreIds'),
      ),
    ).thenAnswer((_) async {});
    bloc = ConversationListBloc(
      repo,
      firestore,
      currentUid: () => 'moi',
      newMessages: newMessages.stream,
      newMessageReloadDelay: delay,
    );
  });

  tearDown(() async {
    await bloc.close();
    await newMessages.close();
    await unread.close();
  });

  Future<void> settle() => Future<void>.delayed(delay * 4);

  Future<void> open() async {
    bloc.add(const ConversationsLoadRequested());
    await settle();
    expect(loads, 1);
  }

  List<ConversationModel> shown() =>
      (bloc.state as ConversationListLoaded).conversations;

  test('message reçu : l\'aperçu est relu', () async {
    await open();
    server = [_conv('a', lastMessage: 'Nouveau')];

    newMessages.add(null);
    await settle();

    expect(shown().single.lastMessagePreview, 'Nouveau');
  });

  test('plusieurs messages d\'affilée : une seule relecture', () async {
    await open();

    newMessages
      ..add(null)
      ..add(null)
      ..add(null);
    await settle();

    expect(loads, 2);
  });

  test('liste jamais ouverte : rien à relire', () async {
    newMessages.add(null);
    await settle();

    expect(loads, 0);
  });

  test('non-lu d\'une conversation inconnue (reçue en arrière-plan) : '
      'elle apparaît', () async {
    await open();
    unread.add(const {});
    await settle();
    server = [_conv('b', lastMessage: 'Bonjour'), _conv('a')];

    unread.add(const {'conv_b': 1});
    await settle();

    expect(shown().map((c) => c.id), contains('b'));
  });

  test('non-lus en hausse : une relecture, sans boucle', () async {
    await open();
    unread.add(const {'conv_a': 1});
    await settle();
    expect(loads, 1, reason: 'première valeur : la liste vient d\'être lue');

    unread.add(const {'conv_a': 2});
    await settle();
    expect(loads, 2);

    // Nouvel abonnement après la relecture : Firestore redonne la même valeur.
    unread.add(const {'conv_a': 2});
    await settle();
    expect(loads, 2);
    expect(shown().single.unreadCount, 2);
  });

  test('non-lus en baisse (messages lus) : pas de relecture', () async {
    await open();
    unread.add(const {'conv_a': 2});
    await settle();

    unread.add(const {});
    await settle();

    expect(loads, 1);
  });

  test('bloc fermé avant la relecture : rien', () async {
    await open();

    newMessages.add(null);
    await Future<void>.delayed(Duration.zero);
    await bloc.close();
    await settle();

    expect(loads, 1);
  });
}
