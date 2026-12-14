import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/messaging/bloc/voice_recorder/voice_recorder_state.dart';
import 'package:dony/features/messaging/data/voice_limits.dart';
import 'package:dony/features/messaging/data/voice_recorder_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Enregistrement d'un message vocal (YADO-2249).
///
/// Un tap lance ([start]), la flèche envoie ([send]), la corbeille annule
/// ([cancel]). L'enregistrement s'arrête seul à [kVoiceMaxDuration] et attend
/// alors le choix de la personne ([VoiceRecorderStopped]) : un vocal ne part
/// jamais sans geste d'envoi.
///
/// Un enregistrement est **abandonné, jamais envoyé à moitié**, quand l'app
/// passe en arrière-plan ([onAppPaused]) ou quand le système reprend le micro
/// (appel entrant : `interrupted` du service). Moins d'une seconde
/// ([kVoiceMinDuration]) : tap accidentel, rien ne part.
///
/// Les issues ponctuelles ([VoiceRecorderFinished], [VoiceRecorderFailed])
/// sont suivies aussitôt de [VoiceRecorderIdle] : l'écran les écoute sans les
/// dessiner.
class VoiceRecorderCubit extends Cubit<VoiceRecorderState> {
  VoiceRecorderCubit(this._service, this._analytics)
    : super(const VoiceRecorderIdle());

  final VoiceRecorderService _service;
  final AnalyticsService _analytics;

  StreamSubscription<Duration>? _elapsedSub;
  StreamSubscription<void>? _interruptedSub;

  /// Un geste en cours (demande d'autorisation, arrêt) : un second tap est
  /// ignoré.
  bool _busy = false;

  /// Lance l'enregistrement, après l'autorisation du micro.
  Future<void> start() async {
    if (_busy || state is! VoiceRecorderIdle) return;
    _busy = true;
    try {
      final permission = await _service.ensurePermission();
      if (permission != MicPermission.granted) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.chatVoicePermissionDenied,
            properties: {
              'permanent': permission == MicPermission.permanentlyDenied,
            },
          ),
        );
        _signal(
          VoiceRecorderFailed(
            permission == MicPermission.permanentlyDenied
                ? VoiceRecorderProblem.permissionPermanentlyDenied
                : VoiceRecorderProblem.permissionDenied,
          ),
        );
        return;
      }
      try {
        await _service.start();
      } on Object {
        _signal(const VoiceRecorderFailed(VoiceRecorderProblem.unavailable));
        return;
      }
      if (isClosed) {
        await _service.cancel();
        return;
      }
      _elapsedSub = _service.elapsed.listen(_onElapsed);
      _interruptedSub = _service.interrupted.listen((_) {
        unawaited(_abandon('interrupted'));
      });
      emit(const VoiceRecorderRecording(Duration.zero));
      unawaited(_analytics.logEvent(AnalyticsEvents.chatVoiceRecordStarted));
    } finally {
      _busy = false;
    }
  }

  /// Valide le vocal : l'arrête s'il enregistre encore, puis le signale à
  /// l'écran ([VoiceRecorderFinished]) qui l'envoie. Sous la durée minimale :
  /// [VoiceRecorderProblem.tooShort], rien ne part.
  Future<void> send() async {
    final current = state;
    if (current is VoiceRecorderStopped) {
      _signal(VoiceRecorderFinished(current.bytes, current.durationMs));
      return;
    }
    if (_busy || current is! VoiceRecorderRecording) return;
    _busy = true;
    try {
      await _stopListening();
      final recording = await _service.stop();
      if (recording == null) {
        _signal(const VoiceRecorderFailed(VoiceRecorderProblem.unavailable));
        return;
      }
      if (recording.durationMs < kVoiceMinDuration.inMilliseconds) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.chatVoiceRecordCancelled,
            properties: {'reason': 'too_short'},
          ),
        );
        _signal(const VoiceRecorderFailed(VoiceRecorderProblem.tooShort));
        return;
      }
      _signal(
        VoiceRecorderFinished(recording.bytes, _clamp(recording.durationMs)),
      );
    } finally {
      _busy = false;
    }
  }

  /// Ouvre les réglages du téléphone (micro refusé pour de bon).
  Future<void> openSettings() => _service.openSettings();

  /// Corbeille : abandonne l'enregistrement ou le vocal arrêté.
  Future<void> cancel() => _abandon('user');

  /// L'app passe en arrière-plan : un enregistrement en cours est abandonné.
  Future<void> onAppPaused() async {
    if (state is VoiceRecorderRecording) await _abandon('background');
  }

  Future<void> _abandon(String reason) async {
    final current = state;
    if (current is! VoiceRecorderRecording &&
        current is! VoiceRecorderStopped) {
      return;
    }
    await _stopListening();
    if (current is VoiceRecorderRecording) await _service.cancel();
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.chatVoiceRecordCancelled,
        properties: {'reason': reason},
      ),
    );
    if (!isClosed) emit(const VoiceRecorderIdle());
  }

  void _onElapsed(Duration elapsed) {
    if (state is! VoiceRecorderRecording) return;
    if (elapsed < kVoiceMaxDuration) {
      emit(VoiceRecorderRecording(elapsed));
      return;
    }
    unawaited(_autoStop());
  }

  /// Durée maximale atteinte : le vocal est arrêté et attend le choix.
  Future<void> _autoStop() async {
    if (_busy) return;
    _busy = true;
    try {
      await _stopListening();
      final recording = await _service.stop();
      if (isClosed) return;
      if (recording == null) {
        _signal(const VoiceRecorderFailed(VoiceRecorderProblem.unavailable));
        return;
      }
      emit(VoiceRecorderStopped(recording.bytes, _clamp(recording.durationMs)));
    } finally {
      _busy = false;
    }
  }

  /// Le back refuse toute durée au-dessus de la limite : un chrono qui a
  /// dépassé de quelques dizaines de millisecondes est ramené à la borne.
  static int _clamp(int durationMs) {
    final max = kVoiceMaxDuration.inMilliseconds;
    return durationMs > max ? max : durationMs;
  }

  /// Émet l'issue ponctuelle puis revient à [VoiceRecorderIdle].
  void _signal(VoiceRecorderState signal) {
    if (isClosed) return;
    emit(signal);
    emit(const VoiceRecorderIdle());
  }

  Future<void> _stopListening() async {
    await _elapsedSub?.cancel();
    await _interruptedSub?.cancel();
    _elapsedSub = null;
    _interruptedSub = null;
  }

  @override
  Future<void> close() async {
    final recording = state is VoiceRecorderRecording;
    await _stopListening();
    if (recording) await _service.cancel();
    await _service.dispose();
    return super.close();
  }
}
