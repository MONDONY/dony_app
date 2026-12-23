import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:dony/features/ratings/data/rating_sheet_throttle.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class RatingPromptState extends Equatable {
  const RatingPromptState();

  @override
  List<Object?> get props => const [];
}

/// Rien à montrer.
final class RatingPromptIdle extends RatingPromptState {
  const RatingPromptIdle();
}

/// La feuille « N avis à donner » est à ouvrir.
final class RatingPromptSheet extends RatingPromptState {
  const RatingPromptSheet(this.requests);

  final List<RatingRequest> requests;

  @override
  List<Object?> get props => [requests];
}

/// Back antérieur à la file : l'ancien chemin (`PendingRatingChecked`).
final class RatingPromptLegacy extends RatingPromptState {
  const RatingPromptLegacy();
}

/// Invite du shell à donner ses avis, à l'ouverture et au retour au premier
/// plan : lit la file au plus une fois toutes les 24 h ([RatingSheetThrottle]).
///
/// La feuille est demandée par [RatingPromptSheet] ; le shell dit ensuite
/// s'il l'a montrée ([shown], qui pose l'horodatage) ou non ([skipped] :
/// fenêtre des confirmations visible, appel, autre feuille ouverte).
class RatingPromptCubit extends Cubit<RatingPromptState> {
  RatingPromptCubit(
    this._repository,
    this._throttle, {
    DateTime Function() now = DateTime.now,
  }) : _now = now,
       super(const RatingPromptIdle());

  final RatingQueueRepository _repository;
  final RatingSheetThrottle _throttle;
  final DateTime Function() _now;

  /// File en cours de lecture, ou feuille sur le point de s'ouvrir.
  bool get isBusy => _checking || state is RatingPromptSheet;

  bool _checking = false;
  bool _legacyDone = false;

  /// Vérifie la file. Rien si la feuille a été montrée il y a moins de 24 h,
  /// si une lecture est déjà en cours, si une feuille attend d'être montrée ou
  /// si le back n'a pas la file (ancien chemin déjà suivi dans cette session).
  Future<void> check() async {
    if (_checking || _legacyDone || state is RatingPromptSheet) return;
    if (!_throttle.canShow(_now())) return;
    _checking = true;
    try {
      final result = await _repository.fetchQueue();
      if (isClosed) return;
      switch (result) {
        case RatingQueueLoaded(:final requests) when requests.isNotEmpty:
          emit(RatingPromptSheet(requests));
        case RatingQueueLoaded():
          break;
        case RatingQueueNotSupported():
          // L'ancien chemin, comme avant la file : une fois par session.
          _legacyDone = true;
          emit(const RatingPromptLegacy());
          emit(const RatingPromptIdle());
      }
    } on AppException {
      // Lecture en échec : on réessaiera au prochain retour.
    } catch (e) {
      // `check()` n'est pas attendu par le shell : aucune erreur ne doit
      // remonter en asynchrone non gérée.
      AppLog.warn('rating_prompt_check_failed', data: {'error': '$e'});
    } finally {
      _checking = false;
    }
  }

  /// La feuille vient de s'ouvrir : plus rien avant 24 h.
  void shown() {
    _throttle.markShown(_now());
    if (!isClosed) emit(const RatingPromptIdle());
  }

  /// La feuille n'a pas pu s'ouvrir : redemandée au prochain retour.
  void skipped() {
    if (!isClosed) emit(const RatingPromptIdle());
  }
}
