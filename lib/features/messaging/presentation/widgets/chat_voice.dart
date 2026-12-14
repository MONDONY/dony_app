import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_state.dart';
import 'package:dony/features/messaging/data/models/message_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Durée d'un vocal affichée `m:ss` (`0:07`, `1:00`).
String formatVoiceDuration(Duration duration) {
  final seconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final m = seconds ~/ 60;
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

const _kTabular = [FontFeature.tabularFigures()];

// ── Bulle d'un vocal du fil ───────────────────────────────────────────────────

/// Contenu d'une bulle vocale (YADO-2249) : lecture / pause, progression,
/// durée. Le `body` du document (texte de repli des anciennes versions de l'app)
/// n'est jamais affiché.
///
/// Le vocal n'est téléchargé qu'au tap sur lecture. Purgé (`voiceExpired` du
/// message, ou 410 reçu pendant la session) : « Message vocal expiré » sans
/// requête.
class ChatVoiceContent extends StatelessWidget {
  const ChatVoiceContent({
    super.key,
    required this.message,
    required this.conversationId,
    required this.isMe,
  });

  final MessageModel message;
  final String conversationId;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final foreground = isMe ? cs.onPrimary : cs.onSurface;
    return BlocBuilder<VoicePlaybackCubit, VoicePlaybackState>(
      buildWhen: (a, b) =>
          a.isCurrent(message.id) != b.isCurrent(message.id) ||
          a.isLoading(message.id) != b.isLoading(message.id) ||
          a.isPlaying(message.id) != b.isPlaying(message.id) ||
          (b.isCurrent(message.id) && a.position != b.position) ||
          a.expiredIds.contains(message.id) !=
              b.expiredIds.contains(message.id) ||
          (a.failedId == message.id) != (b.failedId == message.id),
      builder: (context, playback) {
        final expired =
            message.voiceExpired || playback.expiredIds.contains(message.id);
        if (expired) {
          return Row(
            key: const Key('chat-voice-expired'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mic_off_rounded, size: 18, color: foreground),
              const SizedBox(width: DonySpacing.xs),
              Flexible(
                child: Text(
                  l.chatVoiceExpired,
                  style: tt.bodyMedium?.copyWith(color: foreground),
                ),
              ),
            ],
          );
        }
        final total = Duration(milliseconds: message.voiceDurationMs ?? 0);
        final current = playback.isCurrent(message.id);
        final playing = playback.isPlaying(message.id);
        final loading = playback.isLoading(message.id);
        final progress = current && total > Duration.zero
            ? (playback.position.inMilliseconds / total.inMilliseconds).clamp(
                0.0,
                1.0,
              )
            : 0.0;
        // En lecture, le compteur descend de la durée vers zéro ; au repos il
        // affiche la durée totale.
        final shown = current && total > playback.position
            ? total - playback.position
            : total;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PlayButton(
                  key: const Key('chat-voice-play'),
                  playing: playing,
                  loading: loading,
                  isMe: isMe,
                  semanticsLabel: playing ? l.chatVoicePause : l.chatVoicePlay,
                  onTap: () => context.read<VoicePlaybackCubit>().toggle(
                    conversationId: conversationId,
                    messageId: message.id,
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                SizedBox(
                  width: 96,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      key: const Key('chat-voice-progress'),
                      value: progress,
                      minHeight: 4,
                      color: foreground,
                      backgroundColor: foreground.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Text(
                  formatVoiceDuration(shown),
                  key: const Key('chat-voice-duration'),
                  style: tt.bodySmall?.copyWith(
                    color: foreground,
                    fontFeatures: _kTabular,
                  ),
                ),
              ],
            ),
            if (playback.failedId == message.id)
              Padding(
                padding: const EdgeInsets.only(top: DonySpacing.xs),
                child: Text(
                  l.chatVoiceLoadFailed,
                  key: const Key('chat-voice-load-failed'),
                  style: tt.bodySmall?.copyWith(color: foreground),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Bouton rond lecture / pause (44 pt de zone tactile).
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    super.key,
    required this.playing,
    required this.loading,
    required this.isMe,
    required this.semanticsLabel,
    required this.onTap,
  });

  final bool playing;
  final bool loading;
  final bool isMe;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Pastille inversée : sur ma bulle (primaire) elle est claire, sur une bulle
    // reçue elle prend la couleur primaire.
    final background = isMe ? cs.onPrimary : cs.primary;
    final icon = isMe ? cs.primary : cs.onPrimary;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: InkResponse(
        onTap: loading ? null : onTap,
        radius: 24,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: loading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: icon,
                      ),
                    )
                  : Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 22,
                      color: icon,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Vocal local en cours d'envoi ──────────────────────────────────────────────

/// Bulle d'un vocal pas encore arrivé dans le fil : durée, « Envoi… » ou « Non
/// envoyé » avec Réessayer / Supprimer.
class ChatPendingVoiceBubble extends StatelessWidget {
  const ChatPendingVoiceBubble({
    super.key,
    required this.voice,
    required this.onRetry,
    required this.onDiscard,
  });

  final PendingChatVoice voice;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final failed = voice.isFailed;
    return Padding(
      key: Key('chat-pending-${voice.localId}'),
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Flexible : la largeur est bornée, la ligne « Non envoyé · Réessayer
          // · Supprimer » passe sur deux lignes sur un petit écran au lieu de
          // déborder.
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: failed ? 0.6 : 0.85,
                  child: DonyChatBubbleShell(
                    isMe: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: failed
                              ? Icon(
                                  Icons.error_outline_rounded,
                                  size: 20,
                                  color: cs.onPrimary,
                                )
                              : CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: cs.onPrimary,
                                ),
                        ),
                        const SizedBox(width: DonySpacing.sm),
                        Text(
                          formatVoiceDuration(
                            Duration(milliseconds: voice.durationMs),
                          ),
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onPrimary,
                            fontFeatures: _kTabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                if (!failed)
                  Text(
                    l.chatVoiceSending,
                    style: tt.bodySmall?.copyWith(
                      fontSize: 10,
                      color: cs.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l.chatVoiceNotSent,
                        style: tt.bodySmall?.copyWith(color: cs.error),
                      ),
                      TextButton(
                        key: const Key('chat-pending-retry'),
                        onPressed: onRetry,
                        child: Text(l.commonRetry),
                      ),
                      TextButton(
                        key: const Key('chat-pending-discard'),
                        onPressed: onDiscard,
                        style: TextButton.styleFrom(foregroundColor: cs.error),
                        child: Text(l.commonDelete),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Barre d'enregistrement ────────────────────────────────────────────────────

/// Barre qui remplace la saisie pendant l'enregistrement d'un vocal : corbeille
/// à gauche, point rouge et chrono, flèche d'envoi à droite.
class VoiceRecordingBar extends StatelessWidget {
  const VoiceRecordingBar({
    super.key,
    required this.elapsed,
    required this.onCancel,
    required this.onSend,
    this.showTopBorder = true,
  });

  final Duration elapsed;
  final VoidCallback onCancel;
  final VoidCallback onSend;
  final bool showTopBorder;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: showTopBorder
            ? Border(top: BorderSide(color: cs.outlineVariant))
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        DonySpacing.sm + MediaQuery.paddingOf(context).bottom,
      ),
      child: Container(
        key: const Key('voice-recording-bar'),
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(DonyRadius.card),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(
          children: [
            IconButton(
              key: const Key('voice-cancel-button'),
              tooltip: l.chatVoiceCancelTooltip,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: onCancel,
              icon: DonyIcon('trash-2', size: 22, color: cs.error),
            ),
            const SizedBox(width: DonySpacing.xs),
            _RecordingDot(animate: !reduceMotion),
            const SizedBox(width: DonySpacing.sm),
            Text(
              formatVoiceDuration(elapsed),
              key: const Key('voice-elapsed'),
              style: tt.titleSmall?.copyWith(
                color: cs.onSurface,
                fontFeatures: _kTabular,
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Text(
                l.chatVoiceRecording,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(2),
              child: Semantics(
                button: true,
                label: l.chatVoiceSendTooltip,
                child: InkResponse(
                  key: const Key('voice-send-button'),
                  onTap: onSend,
                  radius: 24,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: DonyIcon('send', size: 20, color: cs.onPrimary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Point rouge de l'enregistrement : il pulse doucement, sauf si le téléphone
/// demande de réduire les animations.
class _RecordingDot extends StatefulWidget {
  const _RecordingDot({required this.animate});

  final bool animate;

  @override
  State<_RecordingDot> createState() => _RecordingDotState();
}

class _RecordingDotState extends State<_RecordingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _RecordingDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.35).animate(_controller),
      child: Container(
        key: const Key('voice-recording-dot'),
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
