import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum TripCapacityStatus {
  initial,
  checking,

  /// Les kilos restants suffisent (ou le serveur tranchera) : rien à faire.
  enough,

  /// La demande pèse plus que les kilos restants : le voyageur doit
  /// augmenter la capacité du trajet pour l'accepter.
  insufficient,
  saving,
  increased,
  failed,
}

class TripCapacityState extends Equatable {
  const TripCapacityState({
    this.status = TripCapacityStatus.initial,
    this.remainingKg = 0,
    this.totalKg = 0,
    this.requestedKg = 0,
    this.error,
  });

  final TripCapacityStatus status;
  final double remainingKg;
  final double totalKg;
  final double requestedKg;
  final AppException? error;

  /// Kilos qui manquent pour accepter la demande.
  double get shortfallKg =>
      (requestedKg - remainingKg).clamp(0, double.infinity);

  /// Plus petit nouveau total qui permet d'accepter la demande.
  double get minimumTotalKg => totalKg + shortfallKg;

  TripCapacityState copyWith({
    TripCapacityStatus? status,
    AppException? error,
    bool clearError = false,
  }) => TripCapacityState(
    status: status ?? this.status,
    remainingKg: remainingKg,
    totalKg: totalKg,
    requestedKg: requestedKg,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [status, remainingKg, totalKg, requestedKg, error];
}

/// Place d'un trajet face à une demande que son voyageur veut accepter : la
/// demande ne prend aucune place tant qu'elle n'est pas acceptée, donc elle
/// peut peser plus que les kilos restants. Le voyageur doit alors augmenter la
/// capacité du trajet (`POST /announcements/{id}/capacity`) avant d'accepter ;
/// sinon il ne peut que la refuser.
class TripCapacityCubit extends Cubit<TripCapacityState> {
  TripCapacityCubit(this._repository, this._analytics)
    : super(const TripCapacityState());

  final AnnouncementRepository _repository;
  final AnalyticsService _analytics;

  /// Relit le trajet et dit si [requestedKg] y tient. Toute lecture en échec
  /// rend `enough` : le serveur reste juge (409 `capacity-insufficient`).
  Future<void> check({
    required String announcementId,
    required double requestedKg,
  }) async {
    emit(const TripCapacityState(status: TripCapacityStatus.checking));
    try {
      final trip = await _repository.getAnnouncementDetail(announcementId);
      final sized = !trip.isKgFree && trip.totalKg > 0;
      if (!sized || trip.availableKg >= requestedKg) {
        emit(const TripCapacityState(status: TripCapacityStatus.enough));
        return;
      }
      unawaited(_analytics.logEvent(AnalyticsEvents.tripCapacityIncreaseShown));
      emit(
        TripCapacityState(
          status: TripCapacityStatus.insufficient,
          remainingKg: trip.availableKg,
          totalKg: trip.totalKg,
          requestedKg: requestedKg,
        ),
      );
    } catch (_) {
      emit(const TripCapacityState(status: TripCapacityStatus.enough));
    }
  }

  /// Passe la capacité totale du trajet à [newTotalKg].
  Future<void> increase({
    required String announcementId,
    required double newTotalKg,
  }) async {
    if (state.status == TripCapacityStatus.saving) return;
    emit(state.copyWith(status: TripCapacityStatus.saving, clearError: true));
    try {
      await _repository.increaseCapacity(announcementId, newTotalKg);
      unawaited(_analytics.logEvent(AnalyticsEvents.tripCapacityIncreased));
      emit(state.copyWith(status: TripCapacityStatus.increased));
    } catch (e) {
      final error = unwrapDioError(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripCapacityIncreaseFailed,
          properties: {'error_code': error.code ?? 'unknown'},
        ),
      );
      emit(state.copyWith(status: TripCapacityStatus.failed, error: error));
    }
  }
}
