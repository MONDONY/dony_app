import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';

class _MockFirestore extends Mock implements FirestoreChatRepository {}

class _MockConvRepo extends Mock implements ConversationRepository {}

/// Messages vocaux dans la messagerie (YADO-2249) : bulle locale, envoi par le
/// back, échecs (403 / 422 / 429 / réseau), nouvel essai et suppression.
void main() {
  late _MockFirestore firestore;
  late _MockConvRepo convRepo;
  late MockAnalyticsBackend backend;

  final bytes = Uint8List.fromList([0, 0, 0, 0x20, 0x66, 0x74, 0x79, 0x70]);

  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    firestore = _MockFirestore();
    convRepo = _MockConvRepo();
    backend = MockAnalyticsBackend();
    when(
      () => firestore.conversationDeletedStream(any()),
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => firestore.markConversationRead(any(), any()),
    ).thenAnswer((_) async {});
    when(
      () => firestore.markMessagesRead(
        firestoreConversationId: any(named: 'firestoreConversationId'),
        currentUserUid: any(named: 'currentUserUid'),
      ),
    ).thenAnswer((_) async {});
  });

  ChatBloc makeBloc({bool analytics = false}) {
    final a = analytics
        ? makeEnabledAnalytics(backend)
        : makeDisabledAnalytics(backend);
    a.onConfigured();
    return ChatBloc(firestore, convRepo, a);
  }

  MessageModel msg(String id, {MessageType type = MessageType.text}) =>
      MessageModel(
        id: id,
        senderId: 'uid-me',
        type: type,
        sentAt: DateTime.utc(2026, 12, 14),
      );

  void stubSend(Future<String> Function() answer) => when(
    () => convRepo.sendVoice(
      any(),
      any(),
      any(),
      replyToId: any(named: 'replyToId'),
    ),
  ).thenAnswer((_) => answer());

  ChatVoiceSendRequested send({String? replyToId}) => ChatVoiceSendRequested(
    conversationId: 'conv-1',
    bytes: bytes,
    durationMs: 12000,
    replyToId: replyToId,
  );

  ConversationModel conversation({required bool mediaAllowed, bool? voice}) =>
      ConversationModel(
        id: 'conv-1',
        bidId: 'bid-1',
        firestoreConversationId: 'conv_bid-1',
        otherParticipant: const ParticipantModel(id: 'u2', name: 'Awa'),
        mediaAllowed: mediaAllowed,
        voiceAllowed: voice,
      );

  group('abonnement', () {
    test('la bulle locale disparaît quand le message du back arrive', () async {
      final messages = StreamController<List<MessageModel>>();
      when(
        () => firestore.messagesStream(any()),
      ).thenAnswer((_) => messages.stream);
      stubSend(() async => 'srv1');
      final bloc = makeBloc();
      addTearDown(() async {
        await bloc.close();
        await messages.close();
      });

      bloc.add(
        const ChatSubscribeRequested(
          'conv_bid-1',
          conversationId: 'conv-1',
          mediaAllowed: true,
        ),
      );
      messages.add([msg('m1')]);
      await pumpEventQueue();

      bloc.add(send());
      await pumpEventQueue();
      final pending = (bloc.state as ChatLoaded).pendingVoices;
      expect(pending.single.messageId, 'srv1');
      expect(pending.single.durationMs, 12000);
      expect(pending.single.status, PendingChatImageStatus.sending);
      verify(() => convRepo.sendVoice('conv-1', bytes, 12000)).called(1);

      messages.add([msg('srv1', type: MessageType.voice), msg('m1')]);
      await pumpEventQueue();
      expect((bloc.state as ChatLoaded).pendingVoices, isEmpty);
    });
  });

  blocTest<ChatBloc, ChatState>(
    'succès : bulle « envoi » puis id du message retenu, analytics avec la durée',
    build: () {
      stubSend(() async => 'srv1');
      return makeBloc(analytics: true);
    },
    seed: () => ChatLoaded([msg('m1')], mediaAllowed: true),
    act: (b) => b.add(send()),
    expect: () => [
      isA<ChatLoaded>().having(
        (s) => s.pendingVoices.single.status,
        'status',
        PendingChatImageStatus.sending,
      ),
      isA<ChatLoaded>().having(
        (s) => s.pendingVoices.single.messageId,
        'id',
        'srv1',
      ),
    ],
    verify: (_) {
      verify(
        () =>
            backend.capture(AnalyticsEvents.chatVoiceSent, {'duration_s': 12}),
      ).called(1);
    },
  );

  blocTest<ChatBloc, ChatState>(
    'succès alors que le message est déjà dans le fil : bulle retirée',
    build: () {
      stubSend(() async => 'm1');
      return makeBloc();
    },
    seed: () => ChatLoaded([msg('m1')], mediaAllowed: true),
    act: (b) => b.add(send()),
    expect: () => [
      isA<ChatLoaded>().having((s) => s.pendingVoices, 'p', hasLength(1)),
      isA<ChatLoaded>().having((s) => s.pendingVoices, 'p', isEmpty),
    ],
  );

  blocTest<ChatBloc, ChatState>(
    'une réponse en cours est citée puis effacée après l’envoi',
    build: () {
      stubSend(() async => 'srv1');
      return makeBloc();
    },
    seed: () =>
        ChatLoaded([msg('m1')], mediaAllowed: true, replyingTo: msg('m1')),
    act: (b) => b.add(send(replyToId: 'm1')),
    verify: (b) {
      verify(
        () => convRepo.sendVoice('conv-1', bytes, 12000, replyToId: 'm1'),
      ).called(1);
      expect((b.state as ChatLoaded).replyingTo, isNull);
    },
  );

  blocTest<ChatBloc, ChatState>(
    'fil en lecture seule : rien n’est envoyé',
    build: makeBloc,
    seed: () => ChatReadOnly([msg('m1')]),
    act: (b) => b.add(send()),
    expect: () => <ChatState>[],
    verify: (_) => verifyNever(
      () => convRepo.sendVoice(
        any(),
        any(),
        any(),
        replyToId: any(named: 'replyToId'),
      ),
    ),
  );

  blocTest<ChatBloc, ChatState>(
    'échec réseau : signal « other », bulle « non envoyée », puis Réessayer '
    'la renvoie',
    build: () {
      var calls = 0;
      stubSend(() async {
        calls++;
        if (calls == 1) throw const OfflineException();
        return 'srv2';
      });
      return makeBloc(analytics: true);
    },
    seed: () => const ChatLoaded([], mediaAllowed: true),
    act: (b) async {
      b.add(send());
      await pumpEventQueue();
      final id = (b.state as ChatLoaded).pendingVoices.single.localId;
      b.add(ChatVoiceRetryRequested(id));
      // Second essai sur une bulle déjà en cours : sans effet.
      b.add(ChatVoiceRetryRequested(id));
    },
    expect: () => [
      isA<ChatLoaded>(),
      isA<ChatVoiceSendFailed>().having(
        (s) => s.failure,
        'failure',
        ChatImageFailure.other,
      ),
      isA<ChatLoaded>().having(
        (s) => s.pendingVoices.single.isFailed,
        'failed',
        isTrue,
      ),
      isA<ChatLoaded>().having(
        (s) => s.pendingVoices.single.status,
        'status',
        PendingChatImageStatus.sending,
      ),
      isA<ChatLoaded>().having(
        (s) => s.pendingVoices.single.messageId,
        'id',
        'srv2',
      ),
    ],
    verify: (_) {
      verify(
        () => backend.capture(AnalyticsEvents.chatVoiceFailed, {
          'reason': 'other',
        }),
      ).called(1);
    },
  );

  blocTest<ChatBloc, ChatState>(
    '429 : signal « rateLimited », bulle gardée, puis Supprimer la retire',
    build: () {
      stubSend(() async => throw const RateLimitException());
      return makeBloc();
    },
    seed: () => const ChatLoaded([], mediaAllowed: true),
    act: (b) async {
      b.add(send());
      await pumpEventQueue();
      final id = (b.state as ChatLoaded).pendingVoices.single.localId;
      b.add(ChatVoiceDiscardRequested(id));
    },
    expect: () => [
      isA<ChatLoaded>(),
      isA<ChatVoiceSendFailed>().having(
        (s) => s.failure,
        'failure',
        ChatImageFailure.rateLimited,
      ),
      isA<ChatLoaded>().having(
        (s) => s.pendingVoices.single.isFailed,
        'failed',
        isTrue,
      ),
      isA<ChatLoaded>().having((s) => s.pendingVoices, 'p', isEmpty),
    ],
  );

  blocTest<ChatBloc, ChatState>(
    '422 : signal « invalid », bulle retirée (inutile de réessayer)',
    build: () {
      stubSend(
        () async => throw const ValidationException('x', code: 'invalid-voice'),
      );
      return makeBloc();
    },
    seed: () => const ChatLoaded([], mediaAllowed: true),
    act: (b) => b.add(send()),
    expect: () => [
      isA<ChatLoaded>(),
      isA<ChatVoiceSendFailed>().having(
        (s) => s.failure,
        'failure',
        ChatImageFailure.invalid,
      ),
      isA<ChatLoaded>().having((s) => s.pendingVoices, 'p', isEmpty),
    ],
  );

  blocTest<ChatBloc, ChatState>(
    'achat en ligne pas encore payé, vocal refusé : le micro se grise, les '
    'photos restent',
    build: () {
      stubSend(
        () async => throw const ForbiddenException('no', 'media-not-allowed'),
      );
      when(
        () => convRepo.getConversation('conv-1'),
      ).thenAnswer((_) async => conversation(mediaAllowed: true, voice: false));
      return makeBloc();
    },
    seed: () => const ChatLoaded([], mediaAllowed: true, voiceAllowed: true),
    act: (b) => b.add(send()),
    expect: () => [
      isA<ChatLoaded>(),
      isA<ChatVoiceSendFailed>(),
      for (var i = 0; i < 2; i++)
        isA<ChatLoaded>()
            .having((s) => s.mediaAllowed, 'photos', isTrue)
            .having((s) => s.canSendVoice, 'vocaux', isFalse),
    ],
  );

  blocTest<ChatBloc, ChatState>(
    'transport payé : la conversation relue ouvre les vocaux',
    build: () {
      when(
        () => convRepo.getConversation('conv-1'),
      ).thenAnswer((_) async => conversation(mediaAllowed: true, voice: true));
      return makeBloc();
    },
    act: (b) async {
      when(
        () => firestore.messagesStream(any()),
      ).thenAnswer((_) => Stream.value([msg('m1')]));
      b.add(
        const ChatSubscribeRequested(
          'conv_bid-1',
          conversationId: 'conv-1',
          mediaAllowed: true,
          voiceAllowed: false,
        ),
      );
      await pumpEventQueue();
      expect((b.state as ChatLoaded).canSendVoice, isFalse);
      b.add(const ChatBidDecided());
      await pumpEventQueue();
    },
    verify: (b) => expect((b.state as ChatLoaded).canSendVoice, isTrue),
  );

  blocTest<ChatBloc, ChatState>(
    '403 media-not-allowed (fenêtre fermée pendant l’enregistrement) : bulle '
    'retirée, micro grisé, conversation relue auprès du back',
    build: () {
      stubSend(
        () async => throw const ForbiddenException('no', 'media-not-allowed'),
      );
      when(
        () => convRepo.getConversation('conv-1'),
      ).thenAnswer((_) async => conversation(mediaAllowed: false));
      return makeBloc();
    },
    seed: () => const ChatLoaded([], mediaAllowed: true),
    act: (b) => b.add(send()),
    expect: () => [
      isA<ChatLoaded>(),
      isA<ChatVoiceSendFailed>().having(
        (s) => s.failure,
        'failure',
        ChatImageFailure.notAllowed,
      ),
      isA<ChatLoaded>()
          .having((s) => s.pendingVoices, 'p', isEmpty)
          .having((s) => s.mediaAllowed, 'mediaAllowed', isFalse),
      isA<ChatLoaded>().having((s) => s.mediaAllowed, 'mediaAllowed', isFalse),
    ],
    verify: (_) => verify(() => convRepo.getConversation('conv-1')).called(1),
  );

  blocTest<ChatBloc, ChatState>(
    'Réessayer ou Supprimer sur une bulle inconnue : sans effet',
    build: makeBloc,
    seed: () => const ChatLoaded([], mediaAllowed: true),
    act: (b) {
      b.add(const ChatVoiceRetryRequested('absente'));
      b.add(const ChatVoiceDiscardRequested('absente'));
    },
    expect: () => [isA<ChatLoaded>()],
  );

  blocTest<ChatBloc, ChatState>(
    'conversation de questions avant réservation : un vocal n’est jamais envoyé',
    build: () {
      stubSend(() async => 'srv1');
      return makeBloc();
    },
    setUp: () {
      when(
        () => firestore.messagesStream(any()),
      ).thenAnswer((_) => const Stream.empty());
    },
    seed: () => const ChatLoaded([], mediaAllowed: true),
    act: (b) async {
      b.add(
        const ChatSubscribeRequested(
          'conv_inq',
          conversationId: 'conv-1',
          inquiryLimited: true,
        ),
      );
      await pumpEventQueue();
      b.add(send());
    },
    verify: (_) => verifyNever(
      () => convRepo.sendVoice(
        any(),
        any(),
        any(),
        replyToId: any(named: 'replyToId'),
      ),
    ),
  );
}
