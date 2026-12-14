import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_cubit.dart';
import 'package:dony/features/messaging/data/chat_voice_cache.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_voice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_analytics_backend.dart';
import '../helpers/fake_voice.dart';

class _MockRepo extends Mock implements ConversationRepository {}

DioException _http(int status) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response<dynamic>(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
  ),
);

MessageModel _voice({
  String id = 'v1',
  int durationMs = 12000,
  bool expired = false,
}) => MessageModel(
  id: id,
  senderId: 'uid-1',
  type: MessageType.voice,
  body: '🎤 Message vocal',
  voiceKey: 'messaging/conv/${id}_voice.m4a',
  voiceDurationMs: durationMs,
  voiceExpired: expired,
  sentAt: DateTime.utc(2026, 12, 14, 10),
);

/// Bulles vocales, vocaux en attente et barre d'enregistrement (YADO-2249).
void main() {
  late _MockRepo repo;
  late FakeVoicePlayer player;
  late VoicePlaybackCubit playback;

  final audio = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    repo = _MockRepo();
    player = FakeVoicePlayer();
    final analytics = makeEnabledAnalytics(MockAnalyticsBackend())
      ..onConfigured();
    playback = VoicePlaybackCubit(player, ChatVoiceCache(repo), analytics);
    when(() => repo.fetchVoice(any(), any())).thenAnswer((_) async => audio);
  });

  tearDown(() async {
    await playback.close();
    await player.close();
  });

  Widget wrap(Widget child, {double textScale = 1.0}) => MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 800),
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topRight,
          child: SizedBox(
            width: 360,
            child: BlocProvider<VoicePlaybackCubit>.value(
              value: playback,
              child: Padding(
                padding: const EdgeInsets.all(DonySpacing.md),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget bubble(MessageModel m, {bool isMe = false}) =>
      ChatVoiceContent(message: m, conversationId: 'c1', isMe: isMe);

  test('formatVoiceDuration : m:ss', () {
    expect(formatVoiceDuration(Duration.zero), '0:00');
    expect(formatVoiceDuration(const Duration(seconds: 7)), '0:07');
    expect(formatVoiceDuration(const Duration(seconds: 60)), '1:00');
    expect(formatVoiceDuration(const Duration(milliseconds: -5)), '0:00');
  });

  group('ChatVoiceContent', () {
    testWidgets(
      'affiche la durée et un bouton lecture, rien n’est téléchargé',
      (tester) async {
        await tester.pumpWidget(wrap(bubble(_voice())));

        expect(find.text('0:12'), findsOneWidget);
        expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(find.text('🎤 Message vocal'), findsNothing);
        verifyNever(() => repo.fetchVoice(any(), any()));
      },
    );

    testWidgets('un tap lance la lecture : pause affichée, vocal joué', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(bubble(_voice())));

      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();

      expect(player.played, [audio]);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(
        find.bySemanticsLabel('Mettre le message vocal en pause'),
        findsOneWidget,
      );
    });

    testWidgets('pendant la lecture, le compteur descend et la barre avance', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(bubble(_voice())));
      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();

      // Le flux du lecteur est créé dans `setUp` : sa livraison passe par la
      // file de microtâches réelle, que `runAsync` laisse tourner.
      player.positionController.add(const Duration(seconds: 3));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(find.text('0:09'), findsOneWidget);
      final progress = tester.widget<LinearProgressIndicator>(
        find.byKey(const Key('chat-voice-progress')),
      );
      expect(progress.value, closeTo(0.25, 0.001));
    });

    testWidgets('vocal purgé d’après le message : expiré, aucune requête', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(bubble(_voice(expired: true))));

      expect(find.text('Message vocal expiré'), findsOneWidget);
      expect(find.byKey(const Key('chat-voice-play')), findsNothing);
      verifyNever(() => repo.fetchVoice(any(), any()));
    });

    testWidgets('410 reçu à la lecture : la bulle passe en expiré', (
      tester,
    ) async {
      when(
        () => repo.fetchVoice(any(), any()),
      ).thenAnswer((_) async => throw _http(410));
      await tester.pumpWidget(wrap(bubble(_voice())));

      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('chat-voice-expired')), findsOneWidget);
      expect(find.text('Message vocal expiré'), findsOneWidget);
    });

    testWidgets('échec réseau : message sous la bulle, un tap réessaie', (
      tester,
    ) async {
      var calls = 0;
      when(() => repo.fetchVoice(any(), any())).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw _http(500);
        return audio;
      });
      await tester.pumpWidget(wrap(bubble(_voice())));

      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('chat-voice-load-failed')), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-voice-play')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('chat-voice-load-failed')), findsNothing);
      expect(player.played, [audio]);
    });

    testWidgets('lire un second vocal remet le premier au repos', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              bubble(_voice(id: 'a')),
              bubble(_voice(id: 'b', durationMs: 30000)),
            ],
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('chat-voice-play')).first);
      await tester.pump();
      await tester.pump();
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-voice-play')).last);
      await tester.pump();
      await tester.pump();

      // Un seul vocal joue : le premier est revenu à « lecture ».
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(player.stopped, 1);
    });

    for (final lang in ['fr', 'en']) {
      for (final scale in [1.0, 1.5]) {
        testWidgets('360 dp en $lang, texte x$scale : aucun débordement', (
          tester,
        ) async {
          final previous = Intl.defaultLocale;
          Intl.defaultLocale = lang;
          addTearDown(() => Intl.defaultLocale = previous);

          await tester.pumpWidget(
            wrap(
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  bubble(_voice(durationMs: 60000), isMe: true),
                  bubble(_voice(id: 'e', expired: true)),
                ],
              ),
              textScale: scale,
            ),
          );

          expect(tester.takeException(), isNull);
          expect(
            tester
                .getSize(find.byKey(const Key('chat-voice-play')).first)
                .height,
            44,
          );
        });
      }
    }
  });

  group('ChatPendingVoiceBubble', () {
    final base = PendingChatVoice(
      localId: 'local-voice-1',
      bytes: Uint8List(0),
      durationMs: 7000,
    );

    testWidgets('en cours : durée et « Envoi… »', (tester) async {
      await tester.pumpWidget(
        wrap(
          ChatPendingVoiceBubble(
            voice: base.copyWith(),
            onRetry: () {},
            onDiscard: () {},
          ),
        ),
      );

      expect(find.text('0:07'), findsOneWidget);
      expect(find.text('Envoi…'), findsOneWidget);
      expect(find.byKey(const Key('chat-pending-retry')), findsNothing);
    });

    testWidgets('échec : « Non envoyé », Réessayer et Supprimer répondent', (
      tester,
    ) async {
      var retried = 0;
      var discarded = 0;
      await tester.pumpWidget(
        wrap(
          ChatPendingVoiceBubble(
            voice: base.copyWith(status: PendingChatImageStatus.failed),
            onRetry: () => retried++,
            onDiscard: () => discarded++,
          ),
        ),
      );

      expect(find.text('Non envoyé'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-pending-retry')));
      await tester.tap(find.byKey(const Key('chat-pending-discard')));

      expect(retried, 1);
      expect(discarded, 1);
    });
  });

  group('VoiceRecordingBar', () {
    testWidgets('chrono, corbeille et envoi répondent', (tester) async {
      var cancelled = 0;
      var sent = 0;
      await tester.pumpWidget(
        wrap(
          VoiceRecordingBar(
            elapsed: const Duration(seconds: 12),
            onCancel: () => cancelled++,
            onSend: () => sent++,
          ),
        ),
      );

      expect(find.text('0:12'), findsOneWidget);
      expect(find.text('Enregistrement'), findsOneWidget);
      await tester.tap(find.byKey(const Key('voice-cancel-button')));
      await tester.tap(find.byKey(const Key('voice-send-button')));

      expect(cancelled, 1);
      expect(sent, 1);
      expect(find.byTooltip('Supprimer l’enregistrement'), findsNothing);
      expect(find.bySemanticsLabel('Envoyer le message vocal'), findsOneWidget);
    });

    for (final lang in ['fr', 'en']) {
      testWidgets('360 dp en $lang, texte x1.5, 1:00 : aucun débordement', (
        tester,
      ) async {
        final previous = Intl.defaultLocale;
        Intl.defaultLocale = lang;
        addTearDown(() => Intl.defaultLocale = previous);

        await tester.pumpWidget(
          wrap(
            VoiceRecordingBar(
              elapsed: const Duration(seconds: 60),
              onCancel: () {},
              onSend: () {},
            ),
            textScale: 1.5,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('1:00'), findsOneWidget);
      });
    }

    testWidgets('animations réduites : le point reste fixe', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: VoiceRecordingBar(
                elapsed: Duration.zero,
                onCancel: () {},
                onSend: () {},
              ),
            ),
          ),
        ),
      );

      // Aucune animation en cours : pumpAndSettle rend la main aussitôt.
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(find.byKey(const Key('voice-recording-dot')), findsOneWidget);
    });
  });
}
