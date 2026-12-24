import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_next_trips.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Colis resté à quai : [loading] lit les trajets du voyageur, [busy] envoie un
/// geste, [updated] est la fiche rendue par le back après lui.
class ShoppingNextTripState {
  const ShoppingNextTripState({
    this.loading = false,
    this.busy = false,
    this.trips,
    this.selectedId,
    this.error,
    this.updated,
  });

  final bool loading;
  final bool busy;

  /// Trajets possibles, nuls tant qu'ils ne sont pas lus.
  final ShoppingNextTrips? trips;
  final String? selectedId;
  final AppException? error;
  final BidModel? updated;

  ShoppingNextTripOption? get selected =>
      trips?.trips.where((t) => t.announcementId == selectedId).firstOrNull;
}

/// Achat arrivé après le départ du voyageur (lot 5) : le client choisit
/// d'attendre son prochain voyage, puis le voyageur l'ajoute à l'un de ses
/// trajets à venir, au même prix. Un second geste pendant un envoi est ignoré.
///
/// Mesures : `shopping_wait_chosen`, `shopping_next_trip_added`,
/// `shopping_next_trip_failed`. Jamais une ville, une date ni un nom.
class ShoppingNextTripCubit extends Cubit<ShoppingNextTripState> {
  ShoppingNextTripCubit(this._repository, this._analytics)
    : super(const ShoppingNextTripState());

  final ShoppingRepository _repository;
  final AnalyticsService _analytics;

  /// Client : « Attendre son prochain voyage ».
  Future<void> waitForNextTrip(BidModel bid) async {
    if (state.busy) return;
    emit(const ShoppingNextTripState(busy: true));
    try {
      final updated = await _repository.waitForNextTrip(bid.id);
      if (isClosed) return;
      emit(ShoppingNextTripState(updated: updated));
      _log(AnalyticsEvents.shoppingWaitChosen, bid, {
        'has_date': bid.shopping?.nextTrip?.departureDate != null,
      });
    } catch (e) {
      _fail('wait', bid, e, const ShoppingNextTripState());
    }
  }

  /// Voyageur : ses trajets où ce colis peut partir. Le plus proche où il tient
  /// est choisi d'office.
  Future<void> load(BidModel bid) async {
    if (state.loading || state.busy) return;
    emit(ShoppingNextTripState(loading: true, trips: state.trips));
    try {
      final trips = await _repository.nextTrips(bid.id);
      if (isClosed) return;
      emit(
        ShoppingNextTripState(
          trips: trips,
          selectedId: trips.trips
              .where((t) => t.fits)
              .firstOrNull
              ?.announcementId,
        ),
      );
    } catch (e) {
      _fail('read', bid, e, const ShoppingNextTripState());
    }
  }

  void select(String announcementId) {
    final trip = state.trips?.trips
        .where((t) => t.announcementId == announcementId)
        .firstOrNull;
    if (state.busy || trip == null || !trip.fits) return;
    emit(ShoppingNextTripState(trips: state.trips, selectedId: announcementId));
  }

  /// Voyageur : « L'ajouter à ce voyage ».
  Future<void> add(BidModel bid) async {
    final selected = state.selected;
    final trips = state.trips;
    if (state.busy || selected == null || trips == null) return;
    final idle = ShoppingNextTripState(
      trips: trips,
      selectedId: selected.announcementId,
    );
    emit(
      ShoppingNextTripState(
        busy: true,
        trips: trips,
        selectedId: selected.announcementId,
      ),
    );
    try {
      final updated = await _repository.moveToNextTrip(
        bid.id,
        selected.announcementId,
      );
      if (isClosed) return;
      emit(
        ShoppingNextTripState(
          trips: trips,
          selectedId: selected.announcementId,
          updated: updated,
        ),
      );
      _log(AnalyticsEvents.shoppingNextTripAdded, bid, {
        'trips': trips.trips.length,
      });
    } catch (e) {
      _fail('add', bid, e, idle);
    }
  }

  void _fail(
    String action,
    BidModel bid,
    Object e,
    ShoppingNextTripState idle,
  ) {
    if (isClosed) return;
    final error = unwrapDioError(e);
    emit(
      ShoppingNextTripState(
        trips: idle.trips,
        selectedId: idle.selectedId,
        error: error,
      ),
    );
    _log(AnalyticsEvents.shoppingNextTripFailed, bid, {
      'action': action,
      'error_code': error.code ?? 'unknown',
    });
  }

  void _log(String event, BidModel bid, Map<String, Object> properties) =>
      unawaited(
        _analytics.logEvent(
          event,
          properties: {
            ...shoppingEventProperties(
              merchant: shoppingVitrineAnalyticsCode(
                bid.shopping?.merchantCode,
              ),
            ),
            ...properties,
          },
        ),
      );
}
