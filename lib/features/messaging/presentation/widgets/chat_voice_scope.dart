import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/messaging/bloc/chat/chat_bloc.dart';
import 'package:dony/features/messaging/bloc/chat/chat_event.dart';
import 'package:dony/features/messaging/bloc/chat/chat_state.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_cubit.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_state.dart';
import 'package:dony/features/messaging/data/voice_limits.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_photo.dart';
import 'package:dony/features/messaging/presentation/widgets/chat_voice.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Messages vocaux d'un fil (YADO-2249) : fournit le lecteur et l'enregistreur
/// aux écrans de chat (aucun drapeau : les vocaux sont ouverts à tous), et traite leurs signaux (vocal à envoyer,
/// micro refusé, enregistrement trop court).
///
/// Chaque cubit n'est fourni que s'il est enregistré dans GetIt : sans eux (tests
/// d'écran sans injection), le chat reste exactement celui d'avant, sans micro.
class ChatVoiceScope extends StatelessWidget {
  const ChatVoiceScope({
    super.key,
    required this.conversationId,
    required this.child,
  });

  /// Id API de la conversation (`conversations.id`), nécessaire à l'envoi.
  final String conversationId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget tree = _VoiceSignals(conversationId: conversationId, child: child);
    var provided = false;
    if (getIt.isRegistered<VoiceRecorderCubit>()) {
      provided = true;
      tree = _provide<VoiceRecorderCubit>(tree);
    }
    if (getIt.isRegistered<VoicePlaybackCubit>()) {
      provided = true;
      tree = _provide<VoicePlaybackCubit>(tree);
    }
    return provided ? tree : child;
  }

  static Widget _provide<T extends StateStreamableSource<Object?>>(
    Widget child,
  ) => BlocProvider<T>(create: (_) => getIt<T>(), child: child);
}

/// Cubit fourni plus haut, ou `null` : les tests d'écran sans injection n'ont
/// aucun cubit vocal.
T? maybeVoiceCubit<T extends StateStreamableSource<Object?>>(
  BuildContext context,
) {
  try {
    return BlocProvider.of<T>(context);
  } on Object {
    return null;
  }
}

/// Écoute l'enregistreur : un vocal validé part au ChatBloc ; un refus ou un
/// enregistrement trop court s'explique ; l'app en arrière-plan coupe
/// l'enregistrement et la lecture.
class _VoiceSignals extends StatefulWidget {
  const _VoiceSignals({required this.conversationId, required this.child});

  final String conversationId;
  final Widget child;

  @override
  State<_VoiceSignals> createState() => _VoiceSignalsState();
}

class _VoiceSignalsState extends State<_VoiceSignals> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Un enregistrement est abandonné dès que l'app quitte le premier plan, et
    // la lecture s'arrête : jamais de vocal envoyé à moitié.
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        final recorder = maybeVoiceCubit<VoiceRecorderCubit>(context);
        if (recorder != null && !recorder.isClosed) {
          unawaited(recorder.onAppPaused());
        }
      },
      onHide: () {
        final player = maybeVoiceCubit<VoicePlaybackCubit>(context);
        if (player != null && !player.isClosed) unawaited(player.stop());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onSignal(BuildContext context, VoiceRecorderState state) {
    final l = context.l10n;
    switch (state) {
      case VoiceRecorderFinished(:final bytes, :final durationMs):
        final bloc = context.read<ChatBloc>();
        final current = bloc.state;
        bloc.add(
          ChatVoiceSendRequested(
            conversationId: widget.conversationId,
            bytes: bytes,
            durationMs: durationMs,
            replyToId: current is ChatLoaded ? current.replyingTo?.id : null,
          ),
        );
      case VoiceRecorderFailed(:final problem):
        switch (problem) {
          case VoiceRecorderProblem.tooShort:
            DonySnackbar.show(
              context,
              message: l.chatVoiceTooShort,
              type: DonySnackbarType.warning,
            );
          case VoiceRecorderProblem.permissionDenied:
            DonySnackbar.show(
              context,
              message: l.chatVoicePermissionDenied,
              type: DonySnackbarType.warning,
            );
          case VoiceRecorderProblem.permissionPermanentlyDenied:
            showVoicePermissionSheet(
              context,
              onOpenSettings: () =>
                  unawaited(context.read<VoiceRecorderCubit>().openSettings()),
            );
          case VoiceRecorderProblem.unavailable:
            DonySnackbar.show(
              context,
              message: l.chatVoiceUnavailable,
              type: DonySnackbarType.error,
            );
        }
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (maybeVoiceCubit<VoiceRecorderCubit>(context) == null) {
      return widget.child;
    }
    return BlocListener<VoiceRecorderCubit, VoiceRecorderState>(
      listenWhen: (_, current) =>
          current is VoiceRecorderFinished || current is VoiceRecorderFailed,
      listener: _onSignal,
      child: widget.child,
    );
  }
}

/// Saisie du chat avec micro : la barre d'enregistrement remplace le composeur
/// tant qu'un vocal s'enregistre ou attend son envoi (durée maximale
/// atteinte) ; sinon le composeur reçoit le micro dès que le fil accepte les
/// médias, sans aucun drapeau.
class ChatVoiceInput extends StatelessWidget {
  const ChatVoiceInput({
    super.key,
    required this.micState,
    required this.showTopBorder,
    required this.composer,
    this.beforePayment = false,
  });

  /// Micro actif, grisé ou absent (`chatMicStateFor`).
  final ChatAttachState micState;

  /// Micro grisé alors que les photos sont permises : il manque le paiement du
  /// transport.
  final bool beforePayment;
  final bool showTopBorder;

  /// Le composeur habituel, avec le micro quand [DonyComposerMic] est donné.
  final Widget Function(DonyComposerMic? mic) composer;

  @override
  Widget build(BuildContext context) {
    final recorder = maybeVoiceCubit<VoiceRecorderCubit>(context);
    if (recorder == null) return composer(null);
    return BlocBuilder<VoiceRecorderCubit, VoiceRecorderState>(
      buildWhen: (_, current) =>
          current is VoiceRecorderIdle ||
          current is VoiceRecorderRecording ||
          current is VoiceRecorderStopped,
      builder: (context, state) {
        final cubit = context.read<VoiceRecorderCubit>();
        if (state is VoiceRecorderRecording) {
          return VoiceRecordingBar(
            showTopBorder: showTopBorder,
            elapsed: state.elapsed,
            onCancel: () => unawaited(cubit.cancel()),
            onSend: () => unawaited(cubit.send()),
          );
        }
        if (state is VoiceRecorderStopped) {
          return VoiceRecordingBar(
            showTopBorder: showTopBorder,
            elapsed: kVoiceMaxDuration,
            onCancel: () => unawaited(cubit.cancel()),
            onSend: () => unawaited(cubit.send()),
          );
        }
        final available = micState != ChatAttachState.hidden;
        return composer(
          available
              ? DonyComposerMic(
                  locked: micState == ChatAttachState.locked,
                  onTap: () => unawaited(cubit.start()),
                  onLocked: () => showVoiceLockedSheet(
                    context,
                    beforePayment: beforePayment,
                  ),
                )
              : null,
        );
      },
    );
  }
}

/// Micro grisé : la demande n'est pas encore acceptée et payée, ou, pour un
/// achat en ligne ([beforePayment]), pas encore confirmée : payée, ou acceptée
/// quand le transport se règle en espèces à la livraison.
void showVoiceLockedSheet(BuildContext context, {bool beforePayment = false}) {
  final l = context.l10n;
  unawaited(
    DonyBottomSheet.show<void>(
      context,
      title: beforePayment
          ? l.chatVoiceNotOpenYetTitle
          : l.chatVoiceLockedTitle,
      stickyBottom: Builder(
        builder: (sheetContext) => DonyButton(
          key: const Key('chat-voice-locked-ok'),
          label: l.commonOk,
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
      ),
      child: Text(
        beforePayment
            ? l.chatVoiceBeforePaymentMessage
            : l.chatVoiceLockedMessage,
        key: const Key('chat-voice-locked-message'),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}

/// Micro refusé pour de bon : seul le réglage du téléphone le rend.
void showVoicePermissionSheet(
  BuildContext context, {
  required VoidCallback onOpenSettings,
}) {
  final l = context.l10n;
  unawaited(
    DonyBottomSheet.show<void>(
      context,
      title: l.chatVoicePermissionTitle,
      stickyBottom: Builder(
        builder: (sheetContext) => DonyButton(
          key: const Key('chat-voice-open-settings'),
          label: l.chatVoiceOpenSettings,
          onPressed: () {
            Navigator.of(sheetContext).pop();
            onOpenSettings();
          },
        ),
      ),
      child: Text(
        l.chatVoicePermissionBody,
        key: const Key('chat-voice-permission-message'),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}
