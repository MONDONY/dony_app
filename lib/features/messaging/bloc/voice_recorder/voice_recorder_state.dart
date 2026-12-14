import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// État de l'enregistrement d'un message vocal (YADO-2249).
sealed class VoiceRecorderState extends Equatable {
  const VoiceRecorderState();

  @override
  List<Object?> get props => const [];
}

/// Rien en cours : le micro est proposé.
class VoiceRecorderIdle extends VoiceRecorderState {
  const VoiceRecorderIdle();
}

/// Enregistrement en cours : la barre montre le chrono, la corbeille et
/// l'envoi.
class VoiceRecorderRecording extends VoiceRecorderState {
  const VoiceRecorderRecording(this.elapsed);

  final Duration elapsed;

  @override
  List<Object?> get props => [elapsed];
}

/// Arrêté de lui-même à la durée maximale : le vocal attend le choix de la
/// personne (envoyer ou supprimer), il ne part jamais seul.
class VoiceRecorderStopped extends VoiceRecorderState {
  const VoiceRecorderStopped(this.bytes, this.durationMs);

  final Uint8List bytes;
  final int durationMs;

  @override
  List<Object?> get props => [bytes, durationMs];
}

/// Signal ponctuel : la personne a validé, l'écran envoie ce vocal. Suivi
/// aussitôt de [VoiceRecorderIdle] (l'écran l'écoute sans le dessiner).
class VoiceRecorderFinished extends VoiceRecorderState {
  const VoiceRecorderFinished(this.bytes, this.durationMs);

  final Uint8List bytes;
  final int durationMs;

  @override
  List<Object?> get props => [bytes, durationMs];
}

/// Pourquoi un enregistrement n'a pas abouti.
enum VoiceRecorderProblem {
  /// Moins d'une seconde : un tap accidentel, rien n'est envoyé.
  tooShort,

  /// Micro refusé cette fois.
  permissionDenied,

  /// Micro refusé pour de bon : seul le réglage du téléphone le rend.
  permissionPermanentlyDenied,

  /// Le micro n'a pas pu démarrer (pris par un appel, indisponible).
  unavailable,
}

/// Signal ponctuel d'un enregistrement abandonné ou refusé, suivi aussitôt de
/// [VoiceRecorderIdle].
class VoiceRecorderFailed extends VoiceRecorderState {
  const VoiceRecorderFailed(this.problem);

  final VoiceRecorderProblem problem;

  @override
  List<Object?> get props => [problem];
}
