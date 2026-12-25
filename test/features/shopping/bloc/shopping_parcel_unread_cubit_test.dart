import 'dart:async';

import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_unread_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockConversations extends Mock implements ConversationRepository {}

class _MockFirestore extends Mock implements FirestoreChatRepository {}

const _conversation = ConversationModel(
  id: 'conv-1',
  bidId: 'bid-1',
  firestoreConversationId: 'inq_9',
  otherParticipant: ParticipantModel(id: 'u-2', name: 'Moussa'),
);

void main() {
  late _MockConversations conversations;
  late _MockFirestore firestore;
  late StreamController<Map<String, int>> unread;

  setUp(() {
    conversations = _MockConversations();
    firestore = _MockFirestore();
    unread = StreamController<Map<String, int>>();
    when(
      () => firestore.perConversationUnreadStream('uid-1'),
    ).thenAnswer((_) => unread.stream);
    when(
      () => conversations.getByBidId('bid-1'),
    ).thenAnswer((_) async => _conversation);
  });

  // Sans abonné, la fermeture ne se termine jamais : on ne l'attend pas.
  tearDown(() => unawaited(unread.close()));

  ShoppingParcelUnreadCubit cubit({String uid = 'uid-1'}) =>
      ShoppingParcelUnreadCubit(
        conversations,
        firestore,
        currentUid: () => uid,
      );

  Future<void> emit(Map<String, int> counts) async {
    unread.add(counts);
    await pumpEventQueue();
  }

  test(
    'compte les messages non lus de la seule conversation du colis',
    () async {
      final c = cubit()..watch('bid-1');
      expect(c.state, 0);

      await emit({'inq_9': 3, 'conv_autre': 5});
      expect(c.state, 3);
      await emit({'conv_autre': 5});
      expect(c.state, 0);
      await emit({'inq_9': 1});
      expect(c.state, 1);

      // L'identifiant ne se lit qu'une fois.
      verify(() => conversations.getByBidId('bid-1')).called(1);
      await c.close();
    },
  );

  test('rien de non lu : la conversation n est pas demandée', () async {
    final c = cubit()..watch('bid-1');
    await emit(const {});
    expect(c.state, 0);
    verifyNever(() => conversations.getByBidId(any()));
    await c.close();
  });

  test('conversation illisible : pas de pastille, un nouvel essai au compte '
      'suivant', () async {
    when(
      () => conversations.getByBidId('bid-1'),
    ).thenThrow(Exception('réseau'));
    final c = cubit()..watch('bid-1');
    await emit({'inq_9': 2});
    expect(c.state, 0);

    when(
      () => conversations.getByBidId('bid-1'),
    ).thenAnswer((_) async => _conversation);
    await emit({'inq_9': 4});
    expect(c.state, 4);
    await c.close();
  });

  test('flux en erreur (session coupée) : la pastille se tait', () async {
    final c = cubit()..watch('bid-1');
    unread.addError(Exception('permission-denied'));
    await pumpEventQueue();
    expect(c.state, 0);
    await c.close();
  });

  test('personne de connecté : rien n est lu', () async {
    final c = cubit(uid: '')..watch('bid-1');
    await pumpEventQueue();
    verifyNever(() => firestore.perConversationUnreadStream(any()));
    expect(c.state, 0);
    await c.close();
  });

  test('fermé pendant la lecture : aucun état de plus', () async {
    final answer = Completer<ConversationModel>();
    when(
      () => conversations.getByBidId('bid-1'),
    ).thenAnswer((_) => answer.future);
    final c = cubit()..watch('bid-1');
    await emit({'inq_9': 2});
    await c.close();
    answer.complete(_conversation);
    await pumpEventQueue();
    expect(c.state, 0);
    expect(unread.hasListener, isFalse);
  });
}
