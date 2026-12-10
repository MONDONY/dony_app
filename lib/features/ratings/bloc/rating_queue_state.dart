import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/rating_tag_catalog.dart';
import 'package:equatable/equatable.dart';

/// Message court affiché au-dessus de l'avis en cours. Une clé, pas un texte :
/// l'écran le traduit (`ratingQueueNoticeClosed`, `ratingQueueNoticeTagsInvalid`).
enum RatingQueueNotice {
  /// 409 `rating-request-closed` : l'avis n'est plus à donner.
  closed,

  /// 422 `rating-tags-invalid` : une case cochée n'est pas acceptée.
  tagsInvalid,

  /// Tout autre échec (réseau, 500, autre code) : on reste sur l'avis.
  sendFailed,
}

sealed class RatingQueueState extends Equatable {
  const RatingQueueState();

  @override
  List<Object?> get props => const [];
}

final class RatingQueueLoading extends RatingQueueState {
  const RatingQueueLoading();
}

/// Un avis de la file est ouvert : [items] [index] est celui à remplir.
final class RatingQueueReady extends RatingQueueState {
  const RatingQueueReady({
    required this.items,
    this.index = 0,
    this.stars = 0,
    this.tags = const {},
    this.submitting = false,
    this.notice,
    this.submitted = 0,
  });

  final List<RatingRequest> items;
  final int index;
  final int stars;
  final Set<String> tags;
  final bool submitting;
  final RatingQueueNotice? notice;

  /// Avis déjà envoyés dans cette session (pour l'écran de fin).
  final int submitted;

  RatingRequest get current => items[index];

  /// Une note de 1 ou 2 étoiles demande au moins une case négative.
  bool get canSubmit => stars > 0 && (stars > 2 || _hasNegativeTag);

  bool get _hasNegativeTag {
    final negativeCodes = {
      for (final option in ratingTagOptions(current.raterRole, negative: true))
        option.code,
    };
    return tags.any(negativeCodes.contains);
  }

  RatingQueueReady copyWith({
    int? index,
    int? stars,
    Set<String>? tags,
    bool? submitting,
    RatingQueueNotice? notice,
    bool clearNotice = false,
    int? submitted,
  }) {
    return RatingQueueReady(
      items: items,
      index: index ?? this.index,
      stars: stars ?? this.stars,
      tags: tags ?? this.tags,
      submitting: submitting ?? this.submitting,
      notice: notice ?? (clearNotice ? null : this.notice),
      submitted: submitted ?? this.submitted,
    );
  }

  @override
  List<Object?> get props => [
    items,
    index,
    stars,
    tags,
    submitting,
    notice,
    submitted,
  ];
}

/// Tous les avis sont traités ; [submitted] est le nombre réellement envoyé.
final class RatingQueueDone extends RatingQueueState {
  const RatingQueueDone(this.submitted);

  final int submitted;

  @override
  List<Object?> get props => [submitted];
}

final class RatingQueueEmpty extends RatingQueueState {
  const RatingQueueEmpty();
}

/// Route absente (back plus ancien) : rien à proposer.
final class RatingQueueUnavailable extends RatingQueueState {
  const RatingQueueUnavailable();
}

final class RatingQueueFailure extends RatingQueueState {
  const RatingQueueFailure(this.error);

  final Object error;

  @override
  List<Object?> get props => [error];
}
