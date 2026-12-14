import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/messaging/bloc/voice_playback/voice_playback_state.dart';
import 'package:dony/features/messaging/data/chat_voice_cache.dart';
import 'package:dony/features/messaging/data/voice_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lecture des messages vocaux d'un fil (YADO-2249), un seul à la fois.
///
/// Un tap sur lecture télécharge le vocal par l'API ([ChatVoiceCache]), puis le
/// joue depuis la mémoire. Toucher un autre vocal arrête celui qui joue ;
/// toucher le vocal courant le met en pause, puis le reprend. 410/404 : le
/// vocal est noté expiré ([VoicePlaybackState.expiredIds]), sa bulle affiche
/// « Message vocal expiré ». Autre échec : [VoicePlaybackState.failedId], un
/// nouveau tap réessaie.
class VoicePlaybackCubit extends Cubit<VoicePlaybackState> {
  VoicePlaybackCubit(this._player, this._cache, this._analytics)
    : super(const VoicePlaybackState()) {
    _positionSub = _player.position.listen(_onPosition);
    _completedSub = _player.completed.listen((_) => _onCompleted());
  }

  final VoicePlayer _player;
  final ChatVoiceCache _cache;
  final AnalyticsService _analytics;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<void>? _completedSub;

  Future<void> toggle({
    required String conversationId,
    required String messageId,
  }) async {
    if (state.messageId == messageId) {
      switch (state.status) {
        case VoicePlaybackStatus.playing:
          await _player.pause();
          if (!isClosed) {
            emit(state.copyWith(status: VoicePlaybackStatus.paused));
          }
        case VoicePlaybackStatus.paused:
          await _player.resume();
          if (!isClosed) {
            emit(state.copyWith(status: VoicePlaybackStatus.playing));
          }
        case VoicePlaybackStatus.loading:
          break; // chargement en cours : un second tap n'y change rien
        case VoicePlaybackStatus.idle:
          await _start(conversationId, messageId);
      }
      return;
    }
    await _start(conversationId, messageId);
  }

  Future<void> _start(String conversationId, String messageId) async {
    // Un autre vocal joue : il s'arrête.
    if (state.messageId != null) await _player.stop();
    if (isClosed) return;
    emit(
      state.copyWith(
        messageId: messageId,
        status: VoicePlaybackStatus.loading,
        position: Duration.zero,
        clearFailedId: true,
      ),
    );
    final load = await _cache.load(
      conversationId: conversationId,
      messageId: messageId,
    );
    // Un autre vocal a été touché pendant le chargement : celui-ci est abandonné.
    if (isClosed || state.messageId != messageId) return;
    switch (load) {
      case ChatVoiceExpired():
        emit(
          state.copyWith(
            clearMessageId: true,
            status: VoicePlaybackStatus.idle,
            expiredIds: {...state.expiredIds, messageId},
          ),
        );
      case ChatVoiceFailed():
        _fail(messageId);
      case ChatVoiceReady(:final bytes):
        try {
          await _player.play(bytes);
        } on Object {
          if (!isClosed && state.messageId == messageId) _fail(messageId);
          return;
        }
        if (isClosed || state.messageId != messageId) return;
        emit(state.copyWith(status: VoicePlaybackStatus.playing));
        unawaited(_analytics.logEvent(AnalyticsEvents.chatVoicePlayed));
    }
  }

  void _fail(String messageId) => emit(
    state.copyWith(
      clearMessageId: true,
      status: VoicePlaybackStatus.idle,
      failedId: messageId,
    ),
  );

  void _onPosition(Duration position) {
    if (state.status != VoicePlaybackStatus.playing) return;
    emit(state.copyWith(position: position));
  }

  void _onCompleted() {
    if (state.messageId == null) return;
    emit(
      state.copyWith(
        clearMessageId: true,
        status: VoicePlaybackStatus.idle,
        position: Duration.zero,
      ),
    );
  }

  /// Arrête la lecture (fermeture de l'écran, app passée en arrière-plan).
  Future<void> stop() async {
    if (state.messageId == null) return;
    await _player.stop();
    if (isClosed) return;
    emit(
      state.copyWith(
        clearMessageId: true,
        status: VoicePlaybackStatus.idle,
        position: Duration.zero,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _positionSub?.cancel();
    await _completedSub?.cancel();
    await _player.dispose();
    return super.close();
  }
}
