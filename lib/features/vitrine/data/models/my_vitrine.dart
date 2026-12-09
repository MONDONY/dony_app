import 'package:equatable/equatable.dart';

/// Motif d'un refus d'affiche par l'équipe Yadony.
enum PosterRejectReason {
  phoneNumber('PHONE_NUMBER'),
  link('LINK'),
  inappropriate('INAPPROPRIATE'),
  blurry('BLURRY'),
  other('OTHER');

  const PosterRejectReason(this.wire);
  final String wire;

  /// Motif inconnu (serveur plus récent) : « autre ».
  static PosterRejectReason parse(String? value) => values.firstWhere(
    (r) => r.wire == value,
    orElse: () => PosterRejectReason.other,
  );
}

/// État de l'affiche vu par le pro, dans « Ma vitrine ».
enum PosterState { none, pending, rejected, online }

class VitrinePoster extends Equatable {
  const VitrinePoster({required this.url, required this.focalY, this.at});

  factory VitrinePoster.fromJson(Map<String, dynamic> json) => VitrinePoster(
    url: json['url'] as String? ?? '',
    focalY: ((json['focalY'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0),
    at: DateTime.tryParse(json['submittedAt'] as String? ?? ''),
  );

  final String url;

  /// Partie visible dans le bandeau : 0 = haut de la photo, 1 = bas.
  final double focalY;
  final DateTime? at;

  @override
  List<Object?> get props => [url, focalY, at];
}

class RejectedPoster extends Equatable {
  const RejectedPoster({required this.reason, this.reviewedAt});

  factory RejectedPoster.fromJson(Map<String, dynamic> json) => RejectedPoster(
    reason: PosterRejectReason.parse(json['reason'] as String?),
    reviewedAt: DateTime.tryParse(json['reviewedAt'] as String? ?? ''),
  );

  final PosterRejectReason reason;
  final DateTime? reviewedAt;

  @override
  List<Object?> get props => [reason, reviewedAt];
}

/// Vitrine du GP Pro connecté (`GET /me/vitrine`).
class MyVitrine extends Equatable {
  const MyVitrine({
    this.tagline,
    this.livePoster,
    this.pendingPoster,
    this.rejectedPoster,
  });

  factory MyVitrine.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? obj(String key) => json[key] is Map<String, dynamic>
        ? json[key] as Map<String, dynamic>
        : null;
    final live = obj('livePoster');
    final pending = obj('pendingPoster');
    final rejected = obj('rejectedPoster');
    final tagline = (json['tagline'] as String?)?.trim();
    return MyVitrine(
      tagline: tagline == null || tagline.isEmpty ? null : tagline,
      livePoster: live == null ? null : VitrinePoster.fromJson(live),
      pendingPoster: pending == null ? null : VitrinePoster.fromJson(pending),
      rejectedPoster: rejected == null
          ? null
          : RejectedPoster.fromJson(rejected),
    );
  }

  final String? tagline;
  final VitrinePoster? livePoster;
  final VitrinePoster? pendingPoster;
  final RejectedPoster? rejectedPoster;

  /// Ce que la ligne « Affiche » dit : en attente prime sur le refus, qui
  /// prime sur l'affiche en ligne (le serveur ne renvoie le refus que s'il est
  /// plus récent qu'elle).
  PosterState get posterState {
    if (pendingPoster != null) return PosterState.pending;
    if (rejectedPoster != null) return PosterState.rejected;
    if (livePoster != null) return PosterState.online;
    return PosterState.none;
  }

  @override
  List<Object?> get props => [
    tagline,
    livePoster,
    pendingPoster,
    rejectedPoster,
  ];
}
