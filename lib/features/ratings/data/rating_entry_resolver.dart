import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';

/// Où mène un bouton « Noter » d'un colis.
enum RatingEntry {
  /// La file des avis (`/ratings/pending?focus=`).
  queue,

  /// L'ancienne feuille de note : colis sans demande d'avis (retour,
  /// absence), back antérieur à la file, ou file illisible.
  legacy,
}

/// Choisit entre la file des avis et l'ancienne feuille, d'après
/// `GET /ratings/requests`.
class RatingEntryResolver {
  const RatingEntryResolver(this._repository);

  final RatingQueueRepository _repository;

  /// La file si une demande d'avis contient [bidId], l'ancienne feuille sinon.
  Future<RatingEntry> forBid(String bidId) async {
    try {
      final result = await _repository.fetchQueue();
      return switch (result) {
        RatingQueueLoaded(:final requests)
            when requests.any((r) => r.bidIds.contains(bidId)) =>
          RatingEntry.queue,
        _ => RatingEntry.legacy,
      };
    } on AppException {
      return RatingEntry.legacy;
    }
  }

  /// Vrai quand le back sert la file (même vide). Faux sur un back ancien
  /// (404) ou une erreur.
  Future<bool> queueAvailable() async {
    try {
      return await _repository.fetchQueue() is RatingQueueLoaded;
    } on AppException {
      return false;
    }
  }
}
