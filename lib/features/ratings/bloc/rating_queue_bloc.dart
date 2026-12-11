import 'dart:async';
import 'dart:math';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/rating_events_service.dart';
import 'package:dony/core/services/store_review_service.dart';
import 'package:dony/features/ratings/bloc/rating_queue_event.dart';
import 'package:dony/features/ratings/bloc/rating_queue_state.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:dony/features/ratings/presentation/rating_tag_catalog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// File d'avis après livraison : un avis à la fois, étoiles puis cases, puis
/// le suivant. Une note de 1 ou 2 étoiles demande au moins une case négative.
class RatingQueueBloc extends Bloc<RatingQueueEvent, RatingQueueState> {
  RatingQueueBloc(
    this._repository,
    this._analytics, {
    StoreReviewService? storeReview,
    RatingEventsService? ratingEvents,
    DateTime Function()? clock,
  }) : _storeReview = storeReview,
       _ratingEvents = ratingEvents,
       _clock = clock ?? DateTime.now,
       super(const RatingQueueLoading()) {
    on<RatingQueueLoadRequested>(_onLoad);
    on<RatingQueueStarsChanged>(_onStars);
    on<RatingQueueTagToggled>(_onTag);
    on<RatingQueueSubmitRequested>(_onSubmit);
    on<RatingQueueSnoozed>(_onSnoozed);
  }

  /// À partir de ce nombre d'étoiles, la note est « négative » (cases de
  /// reproche) ; au-dessus, elle est positive.
  static const _maxNegativeStars = 2;

  final RatingQueueRepository _repository;
  final AnalyticsService _analytics;

  /// Avis sur la fiche du Store proposé après une note de 4 ou 5 étoiles,
  /// comme pour l'avis historique d'un colis. Absent : aucune fenêtre.
  final StoreReviewService? _storeReview;

  /// Prévient les écrans ouverts (fiche d'un colis) que ses colis sont notés :
  /// sans ce signal, la fiche garde « Noter » et un nouvel appui finit en 409.
  final RatingEventsService? _ratingEvents;
  final DateTime Function() _clock;

  static bool _isNegative(int stars) => stars <= _maxNegativeStars;

  Future<void> _onLoad(
    RatingQueueLoadRequested event,
    Emitter<RatingQueueState> emit,
  ) async {
    emit(const RatingQueueLoading());
    try {
      final result = await _repository.fetchQueue();
      switch (result) {
        case RatingQueueNotSupported():
          emit(const RatingQueueUnavailable());
        case RatingQueueLoaded(:final requests):
          if (requests.isEmpty) {
            emit(const RatingQueueEmpty());
            return;
          }
          final items = _focused(requests, event.focusBidId);
          emit(RatingQueueReady(items: items));
          unawaited(
            _analytics.logEvent(
              AnalyticsEvents.ratingQueueShown,
              properties: {'source': event.source, 'count': items.length},
            ),
          );
      }
    } catch (e) {
      emit(RatingQueueFailure(unwrapDioError(e)));
    }
  }

  /// L'avis qui contient [focusBidId] passe en tête, le reste garde son ordre.
  List<RatingRequest> _focused(List<RatingRequest> requests, String? focus) {
    if (focus == null) return requests;
    final at = requests.indexWhere((r) => r.bidIds.contains(focus));
    if (at <= 0) return requests;
    return [requests[at], ...requests.take(at), ...requests.skip(at + 1)];
  }

  void _onStars(RatingQueueStarsChanged event, Emitter<RatingQueueState> emit) {
    final current = state;
    if (current is! RatingQueueReady || current.submitting) return;
    final stars = event.stars.clamp(1, 5);
    // Les cases d'un sens n'ont pas de sens dans l'autre : on les vide.
    final flips =
        current.stars > 0 && _isNegative(current.stars) != _isNegative(stars);
    emit(
      current.copyWith(
        stars: stars,
        tags: flips ? <String>{} : current.tags,
        clearNotice: true,
      ),
    );
  }

  void _onTag(RatingQueueTagToggled event, Emitter<RatingQueueState> emit) {
    final current = state;
    if (current is! RatingQueueReady || current.submitting) return;
    if (current.stars == 0) return;
    final allowed = ratingTagOptions(
      current.current.raterRole,
      negative: _isNegative(current.stars),
    ).any((option) => option.code == event.code);
    if (!allowed) return;
    final tags = {...current.tags};
    if (!tags.remove(event.code)) tags.add(event.code);
    emit(current.copyWith(tags: tags, clearNotice: true));
  }

  Future<void> _onSubmit(
    RatingQueueSubmitRequested event,
    Emitter<RatingQueueState> emit,
  ) async {
    final current = state;
    if (current is! RatingQueueReady ||
        current.submitting ||
        !current.canSubmit) {
      return;
    }
    final request = current.current;
    emit(current.copyWith(submitting: true, clearNotice: true));
    final comment = event.comment?.trim();
    final bool published;
    try {
      published = await _repository.submit(
        request.id,
        stars: current.stars,
        tags: current.tags.toList(),
        comment: (comment == null || comment.isEmpty) ? null : comment,
      );
    } catch (e) {
      _onSubmitFailed(unwrapDioError(e), current, emit);
      return;
    }
    _notifyRated(request);
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.ratingSubmitted,
        properties: {
          'stars': current.stars,
          'tags_count': current.tags.length,
          'role': request.raterRole.name,
          'delay_hours': max(
            0,
            _clock().difference(request.lastDeliveredAt).inHours,
          ),
        },
      ),
    );
    final storeReview = _storeReview;
    if (storeReview != null && current.stars >= StoreReviewService.minStars) {
      unawaited(
        storeReview.requestAfterRating(
          stars: current.stars,
          roleRated: request.raterRole == RaterRole.sender
              ? 'traveler'
              : 'sender',
        ),
      );
    }
    _advance(
      current,
      emit,
      submitted: current.submitted + 1,
      rated: [
        ...current.rated,
        RatingQueueRated(
          name: request.otherPartyName,
          stars: current.stars,
          published: published,
        ),
      ],
    );
  }

  void _onSubmitFailed(
    Object error,
    RatingQueueReady current,
    Emitter<RatingQueueState> emit,
  ) {
    if (error is ConflictException && error.code == 'rating-request-closed') {
      // L'avis n'est plus à donner : on passe au suivant en le disant.
      _notifyRated(current.current);
      _advance(
        current,
        emit,
        submitted: current.submitted,
        rated: current.rated,
        notice: RatingQueueNotice.closed,
      );
      return;
    }
    emit(
      current.copyWith(
        submitting: false,
        clearNotice: true,
        notice:
            error is ValidationException && error.code == 'rating-tags-invalid'
            ? RatingQueueNotice.tagsInvalid
            : RatingQueueNotice.sendFailed,
      ),
    );
  }

  void _notifyRated(RatingRequest request) {
    final events = _ratingEvents;
    if (events == null) return;
    request.bidIds.forEach(events.notifyRated);
  }

  void _advance(
    RatingQueueReady current,
    Emitter<RatingQueueState> emit, {
    required int submitted,
    required List<RatingQueueRated> rated,
    RatingQueueNotice? notice,
  }) {
    final next = current.index + 1;
    if (next >= current.items.length) {
      emit(RatingQueueDone(submitted, rated: rated));
      return;
    }
    emit(
      RatingQueueReady(
        items: current.items,
        index: next,
        notice: notice,
        submitted: submitted,
        rated: rated,
      ),
    );
  }

  void _onSnoozed(RatingQueueSnoozed event, Emitter<RatingQueueState> emit) {
    final current = state;
    if (current is! RatingQueueReady) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.ratingSnoozed,
        properties: {'remaining': current.items.length - current.index},
      ),
    );
  }
}
