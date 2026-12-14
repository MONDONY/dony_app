import 'package:equatable/equatable.dart';

enum VoicePlaybackStatus { idle, loading, playing, paused }

/// Lecture des messages vocaux d'un fil (YADO-2249) : un seul vocal à la fois.
class VoicePlaybackState extends Equatable {
  const VoicePlaybackState({
    this.messageId,
    this.status = VoicePlaybackStatus.idle,
    this.position = Duration.zero,
    this.expiredIds = const {},
    this.failedId,
  });

  /// Vocal en cours de chargement, de lecture ou en pause ; `null` au repos.
  final String? messageId;
  final VoicePlaybackStatus status;
  final Duration position;

  /// Vocaux dont le back a répondu 410/404 pendant cette session : leur bulle
  /// affiche « Message vocal expiré ».
  final Set<String> expiredIds;

  /// Dernier vocal dont le chargement a échoué (réseau) : un tap réessaie.
  final String? failedId;

  /// Ce vocal est-il celui qui joue ou qui est en pause ?
  bool isCurrent(String id) =>
      messageId == id &&
      (status == VoicePlaybackStatus.playing ||
          status == VoicePlaybackStatus.paused);

  bool isLoading(String id) =>
      messageId == id && status == VoicePlaybackStatus.loading;

  bool isPlaying(String id) =>
      messageId == id && status == VoicePlaybackStatus.playing;

  VoicePlaybackState copyWith({
    String? messageId,
    bool clearMessageId = false,
    VoicePlaybackStatus? status,
    Duration? position,
    Set<String>? expiredIds,
    String? failedId,
    bool clearFailedId = false,
  }) => VoicePlaybackState(
    messageId: clearMessageId ? null : (messageId ?? this.messageId),
    status: status ?? this.status,
    position: position ?? this.position,
    expiredIds: expiredIds ?? this.expiredIds,
    failedId: clearFailedId ? null : (failedId ?? this.failedId),
  );

  @override
  List<Object?> get props => [
    messageId,
    status,
    position,
    expiredIds,
    failedId,
  ];
}
