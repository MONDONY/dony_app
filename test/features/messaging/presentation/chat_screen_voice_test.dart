import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/voice_flag/voice_messages_flag_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_cubit.dart';
import 'package:dony/features/messaging/data/chat_voice_cache.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/features/messaging/data/voice_recorder_service.dart';
import 'package:dony/features/messaging/presentation/chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';
import '../helpers/fake_voice.dart';

class _MockChatBloc extends MockBloc<ChatEvent, ChatState>
    implements ChatBloc {}

class _MockConvRepo extends Mock implements ConversationRepository {}

class _FlagBackend implements FeatureFlagBackend {
  _FlagBackend(this.value);
  final Object? value;

  @override
  Future<Object?> flag(String key) async =>
      key == kVoiceMessagesFlag ? value : null;
}

const _participant = ParticipantModel(id: 'uid-1', name: 'Awa Diallo');

ConversationModel _conv({
  bool readOnly = false,
  String? bidStatus,
  bool mediaAllowed = true,
  String? parcelStatus,
}) => ConversationModel(
  id: 'conv-1',
  bidId: 'bid-1',
  firestoreConversationId: 'conv_bid-1',
  otherParticipant: _participant,
  readOnly: readOnly,
  bidStatus: bidStatus,
  mediaAllowed: mediaAllowed,
  parcelStatus: parcelStatus,
);

MessageModel _voice(
  String id, {
  bool expired = false,
  int durationMs = 12000,
  String senderId = 'uid-1',
}) => MessageModel(
  id: id,
  senderId: senderId,
  type: MessageType.voice,
  body: '🎤 Message vocal',
  voiceKey: 'messaging/conv_bid-1/${id}_voice.m4a',
  voiceDurationMs: durationMs,
  voiceExpired: expired,
  sentAt: DateTime(2026, 12, 14, 10),
);

MessageModel _text(String id, String body, {String? replyToId}) => MessageModel(
  id: id,
  senderId: 'uid-1',
  body: body,
  type: MessageType.text,
  replyToId: replyToId,
  sentAt: DateTime(2026, 12, 14, 10, 5),
);

/// Messages vocaux dans l'écran de chat (YADO-2249) : micro, enregistrement,
/// envoi, refus du micro, lecture, vocaux en attente, cycle de vie.
void main() {
  late _MockChatBloc bloc;
  late _MockConvRepo repo;
  late FakeVoiceRecorder recorder;
  late FakeVoicePlayer player;
  late AnalyticsService analytics;
  Object? flagValue = true;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(const ChatVoiceRetryRequested('x'));
    if (!getIt.isRegistered<BlockEventsService>()) {
      getIt.registerSingleton<BlockEventsService>(BlockEventsService());
    }
  });

  tearDownAll(() => GetIt.instance.reset());

  setUp(() async {
    flagValue = true;
    final previousLocale = Intl.defaultLocale;
    Intl.defaultLocale = 'fr';
    addTearDown(() => Intl.defaultLocale = previousLocale);
    bloc = _MockChatBloc();
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
    repo = _MockConvRepo();
    when(
      () => repo.fetchVoice(any(), any()),
    ).thenAnswer((_) async => Uint8List.fromList([1, 2, 3]));
    recorder = FakeVoiceRecorder();
    player = FakeVoicePlayer();
    analytics = makeEnabledAnalytics(MockAnalyticsBackend());
    await analytics.onConfigured();
    for (final type in <Type>[AnalyticsService]) {
      if (type == AnalyticsService && getIt.isRegistered<AnalyticsService>()) {
        getIt.unregister<AnalyticsService>();
      }
    }
    getIt.registerSingleton<AnalyticsService>(analytics);
    void register<T extends Object>(T Function() factory) {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
      getIt.registerFactory<T>(factory);
    }

    register<VoiceRecorderCubit>(() => VoiceRecorderCubit(recorder, analytics));
    register<VoicePlaybackCubit>(
      () => VoicePlaybackCubit(player, ChatVoiceCache(repo), analytics),
    );
    register<VoiceMessagesFlagCubit>(
      () => VoiceMessagesFlagCubit(
        FeatureFlagsService(analytics, backend: _FlagBackend(flagValue)),
      ),
    );
  });

  tearDown(() async {
    await bloc.close();
    await recorder.close();
    await player.close();
    for (final type in <bool>[getIt.isRegistered<VoiceRecorderCubit>()]) {
      if (type) getIt.unregister<VoiceRecorderCubit>();
    }
    if (getIt.isRegistered<VoicePlaybackCubit>()) {
      getIt.unregister<VoicePlaybackCubit>();
    }
    if (getIt.isRegistered<VoiceMessagesFlagCubit>()) {
      getIt.unregister<VoiceMessagesFlagCubit>();
    }
  });

  Future<void> pump(
    WidgetTester tester, {
    required ConversationModel conversation,
    double width = 360,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider<ChatBloc>.value(
          value: bloc,
          child: ChatScreen(conversation: conversation, onNavigate: (_, _) {}),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 50));
  }

  final mic = find.byKey(const Key('chat-mic-button'));
  final send = find.byKey(const Key('chat-send-button'));
  final bar = find.byKey(const Key('voice-recording-bar'));

  void stateOf(ChatState state) => when(() => bloc.state).thenReturn(state);

  /// Les flux des faux (micro, lecteur) sont créés dans `setUp`, hors de la zone
  /// simulée du test : `runAsync` laisse tourner leur file de microtâches réelle
  /// avant de redessiner.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> startRecording(WidgetTester tester) async {
    await tester.tap(mic);
    await tester.pump();
    await tester.pump();
  }

  group('le micro de la saisie', () {
    testWidgets('drapeau éteint : pas de micro, l’envoi reste seul', (
      tester,
    ) async {
      flagValue = false;
      stateOf(const ChatLoaded([], mediaAllowed: true));
      await pump(tester, conversation: _conv());

      expect(mic, findsNothing);
      expect(send, findsOneWidget);
    });

    testWidgets('drapeau allumé et photos permises : le micro est là', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      await pump(tester, conversation: _conv());

      expect(mic, findsOneWidget);
      expect(send, findsNothing);
    });

    testWidgets(
      'fil en lecture seule ou sans médias possibles : pas de micro',
      (tester) async {
        stateOf(const ChatReadOnly([]));
        await pump(tester, conversation: _conv(), width: 800);
        expect(mic, findsNothing);
      },
    );

    testWidgets('commande en ligne en discussion : micro selon mediaAllowed', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      await pump(tester, conversation: _conv(parcelStatus: 'NEGOTIATING'));
      expect(mic, findsOneWidget);
      await tester.tap(mic);
      await tester.pump();
      await tester.pump();
      expect(bar, findsOneWidget);
    });

    testWidgets('demande pas encore payée : micro grisé, le tap explique', (
      tester,
    ) async {
      stateOf(const ChatLoaded([]));
      await pump(tester, conversation: _conv(mediaAllowed: false));
      expect(mic, findsOneWidget);

      await tester.tap(mic);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Les messages vocaux seront disponibles une fois la demande acceptée et payée.',
        ),
        findsOneWidget,
      );
      expect(recorder.started, 0);

      await tester.tap(find.byKey(const Key('chat-voice-locked-ok')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-voice-locked-message')), findsNothing);
    });
  });

  group('enregistrer et envoyer', () {
    testWidgets('tap micro : barre d’enregistrement, la saisie disparaît', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      await pump(tester, conversation: _conv());

      await startRecording(tester);

      expect(recorder.started, 1);
      expect(bar, findsOneWidget);
      expect(find.byKey(const Key('chat-composer-field')), findsNothing);
      expect(find.text('0:00'), findsOneWidget);
    });

    testWidgets('flèche d’envoi : le vocal part au ChatBloc avec sa durée', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      recorder.next = VoiceRecording(Uint8List.fromList([9, 9]), 5000);
      await pump(tester, conversation: _conv());
      await startRecording(tester);

      await tester.tap(find.byKey(const Key('voice-send-button')));
      await settle(tester);

      final event = verify(
        () => bloc.add(captureAny()),
      ).captured.whereType<ChatVoiceSendRequested>().single;
      expect(event.conversationId, 'conv-1');
      expect(event.durationMs, 5000);
      expect(event.bytes, Uint8List.fromList([9, 9]));
      expect(event.replyToId, isNull);
      expect(bar, findsNothing);
      expect(find.byKey(const Key('chat-composer-field')), findsOneWidget);
    });

    testWidgets('une réponse en cours est citée par le vocal', (tester) async {
      final quoted = _text('m1', 'Bonjour');
      stateOf(ChatLoaded([quoted], mediaAllowed: true, replyingTo: quoted));
      recorder.next = VoiceRecording(Uint8List.fromList([9]), 3000);
      await pump(tester, conversation: _conv());
      await startRecording(tester);

      await tester.tap(find.byKey(const Key('voice-send-button')));
      await settle(tester);

      final event = verify(
        () => bloc.add(captureAny()),
      ).captured.whereType<ChatVoiceSendRequested>().single;
      expect(event.replyToId, 'm1');
    });

    testWidgets('corbeille : rien n’est envoyé, la saisie revient', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      await pump(tester, conversation: _conv());
      await startRecording(tester);

      await tester.tap(find.byKey(const Key('voice-cancel-button')));
      await settle(tester);

      expect(recorder.cancelled, 1);
      expect(bar, findsNothing);
      verifyNever(() => bloc.add(any(that: isA<ChatVoiceSendRequested>())));
      expect(find.byKey(const Key('chat-composer-field')), findsOneWidget);
    });

    testWidgets('moins d’une seconde : message, rien n’est envoyé', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      recorder.next = VoiceRecording(Uint8List.fromList([9]), 400);
      await pump(tester, conversation: _conv());
      await startRecording(tester);

      await tester.tap(find.byKey(const Key('voice-send-button')));
      await settle(tester);

      expect(
        find.text('Message vocal trop court. Parlez au moins 1 seconde.'),
        findsOneWidget,
      );
      verifyNever(() => bloc.add(any(that: isA<ChatVoiceSendRequested>())));
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('micro indisponible (pris par un appel) : message d’erreur', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      recorder.startFails = true;
      await pump(tester, conversation: _conv());

      await startRecording(tester);

      expect(
        find.text("Impossible de démarrer l'enregistrement. Réessayez."),
        findsOneWidget,
      );
      expect(bar, findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });

  group('micro refusé', () {
    testWidgets('refus simple : message, un nouveau tap le redemande', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      recorder.permission = MicPermission.denied;
      await pump(tester, conversation: _conv());

      await startRecording(tester);

      expect(
        find.text('Micro refusé. Autorisez-le pour envoyer un message vocal.'),
        findsOneWidget,
      );
      expect(recorder.started, 0);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('refus définitif : feuille avec « Ouvrir les réglages »', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      recorder.permission = MicPermission.permanentlyDenied;
      await pump(tester, conversation: _conv());

      await startRecording(tester);
      await tester.pumpAndSettle();

      expect(find.text('Autorisez le micro'), findsOneWidget);
      expect(
        find.byKey(const Key('chat-voice-permission-message')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('chat-voice-open-settings')));
      await tester.pumpAndSettle();

      expect(recorder.settingsOpened, 1);
      expect(
        find.byKey(const Key('chat-voice-permission-message')),
        findsNothing,
      );
    });
  });

  group('cycle de vie', () {
    testWidgets('l’app quitte le premier plan : enregistrement abandonné', (
      tester,
    ) async {
      stateOf(const ChatLoaded([], mediaAllowed: true));
      await pump(tester, conversation: _conv());
      await startRecording(tester);
      expect(bar, findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await settle(tester);

      expect(recorder.cancelled, 1);
      expect(bar, findsNothing);
      verifyNever(() => bloc.add(any(that: isA<ChatVoiceSendRequested>())));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('l’app est masquée : la lecture s’arrête', (tester) async {
      stateOf(ChatLoaded([_voice('v1')], mediaAllowed: true));
      await pump(tester, conversation: _conv());
      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();
      expect(player.played, hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await settle(tester);

      expect(player.stopped, greaterThanOrEqualTo(1));
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });

  group('vocaux dans le fil', () {
    testWidgets('un vocal reçu montre sa durée, jamais son texte de repli', (
      tester,
    ) async {
      stateOf(
        ChatLoaded([_voice('v1', durationMs: 47000)], mediaAllowed: true),
      );
      await pump(tester, conversation: _conv());

      expect(find.text('0:47'), findsOneWidget);
      expect(find.text('🎤 Message vocal'), findsNothing);
      expect(find.byKey(const Key('chat-voice-play')), findsOneWidget);
    });

    testWidgets('drapeau éteint : un vocal reçu se lit quand même', (
      tester,
    ) async {
      flagValue = false;
      stateOf(ChatLoaded([_voice('v1')], mediaAllowed: true));
      await pump(tester, conversation: _conv());
      expect(mic, findsNothing);

      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();

      expect(player.played, hasLength(1));
    });

    testWidgets('un vocal purgé affiche « Message vocal expiré »', (
      tester,
    ) async {
      stateOf(ChatLoaded([_voice('v1', expired: true)], mediaAllowed: true));
      await pump(tester, conversation: _conv());

      expect(find.text('Message vocal expiré'), findsOneWidget);
      expect(find.byKey(const Key('chat-voice-play')), findsNothing);
    });

    testWidgets('la citation d’un vocal dit « Message vocal »', (tester) async {
      stateOf(
        ChatLoaded([
          _text('m2', 'Merci !', replyToId: 'v1'),
          _voice('v1'),
        ], mediaAllowed: true),
      );
      await pump(tester, conversation: _conv());

      expect(find.text('Message vocal'), findsWidgets);
    });

    testWidgets(
      'vocal en attente : bulle d’envoi, puis Réessayer et Supprimer',
      (tester) async {
        final pending = PendingChatVoice(
          localId: 'local-voice-1',
          bytes: Uint8List(0),
          durationMs: 8000,
          status: PendingChatImageStatus.failed,
        );
        stateOf(
          ChatLoaded(const [], mediaAllowed: true, pendingVoices: [pending]),
        );
        await pump(tester, conversation: _conv());

        expect(find.text('0:08'), findsOneWidget);
        expect(find.text('Non envoyé'), findsOneWidget);
        await tester.tap(find.byKey(const Key('chat-pending-retry')));
        await tester.tap(find.byKey(const Key('chat-pending-discard')));

        final events = verify(() => bloc.add(captureAny())).captured;
        expect(
          events.whereType<ChatVoiceRetryRequested>().single.localId,
          'local-voice-1',
        );
        expect(
          events.whereType<ChatVoiceDiscardRequested>().single.localId,
          'local-voice-1',
        );
      },
    );

    testWidgets(
      'un fil sans autre message affiche quand même le vocal en attente',
      (tester) async {
        final pending = PendingChatVoice(
          localId: 'local-voice-1',
          bytes: Uint8List(0),
          durationMs: 8000,
        );
        stateOf(
          ChatLoaded(const [], mediaAllowed: true, pendingVoices: [pending]),
        );
        await pump(tester, conversation: _conv());

        expect(find.text('Envoi…'), findsOneWidget);
        expect(
          find.byKey(const Key('chat-pending-local-voice-1')),
          findsOneWidget,
        );
      },
    );
  });

  group('échec d’envoi signalé par le bloc', () {
    for (final entry in {
      ChatImageFailure.notAllowed:
          "L'envoi de messages vocaux n'est plus possible dans cette conversation.",
      ChatImageFailure.rateLimited:
          'Vous avez envoyé beaucoup de messages vocaux. Réessayez dans quelques minutes.',
      ChatImageFailure.invalid:
          "Ce message vocal n'a pas pu être envoyé : format ou durée refusés.",
      ChatImageFailure.other: "Le message vocal n'a pas pu être envoyé.",
    }.entries) {
      testWidgets('${entry.key.name} : message adapté', (tester) async {
        whenListen(
          bloc,
          Stream<ChatState>.fromIterable([ChatVoiceSendFailed(entry.key)]),
          initialState: const ChatLoaded([], mediaAllowed: true),
        );
        await pump(tester, conversation: _conv());
        await tester.pump();

        expect(find.text(entry.value), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      });
    }
  });

  for (final lang in ['fr', 'en']) {
    testWidgets('360 dp en $lang : micro, barre et bulles sans débordement', (
      tester,
    ) async {
      Intl.defaultLocale = lang;
      stateOf(
        ChatLoaded([
          _voice('v1', durationMs: 60000),
          _voice('v2', expired: true),
        ], mediaAllowed: true),
      );
      await pump(tester, conversation: _conv());
      expect(tester.takeException(), isNull);

      await startRecording(tester);
      expect(bar, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
