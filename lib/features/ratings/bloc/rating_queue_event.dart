import 'package:equatable/equatable.dart';

sealed class RatingQueueEvent extends Equatable {
  const RatingQueueEvent();

  @override
  List<Object?> get props => const [];
}

/// Lit la file des avis à donner. [focusBidId] place en tête l'avis qui
/// contient ce colis (ouverture depuis le détail d'un colis) ; [source] dit
/// d'où l'on vient (`rating_queue_shown`), jamais de donnée personnelle.
final class RatingQueueLoadRequested extends RatingQueueEvent {
  const RatingQueueLoadRequested({this.focusBidId, required this.source});

  final String? focusBidId;
  final String source;

  @override
  List<Object?> get props => [focusBidId, source];
}

final class RatingQueueStarsChanged extends RatingQueueEvent {
  const RatingQueueStarsChanged(this.stars);

  final int stars;

  @override
  List<Object?> get props => [stars];
}

final class RatingQueueTagToggled extends RatingQueueEvent {
  const RatingQueueTagToggled(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

final class RatingQueueSubmitRequested extends RatingQueueEvent {
  const RatingQueueSubmitRequested({this.comment});

  final String? comment;

  @override
  List<Object?> get props => [comment];
}

/// « Plus tard » : la file est fermée sans rien envoyer de plus.
final class RatingQueueSnoozed extends RatingQueueEvent {
  const RatingQueueSnoozed();
}
