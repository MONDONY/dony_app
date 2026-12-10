import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CarrierTripsStatus {
  loading,
  loaded,
  failure,

  /// Back sans la fonction : l'écran se referme sans erreur.
  unavailable,
}

/// Trajets d'une société, pour un en-tête « Pour {société} ».
class CarrierTripGroup {
  const CarrierTripGroup(this.companyId, this.companyName, this.trips);

  final String companyId;
  final String companyName;
  final List<CarrierTripModel> trips;
}

class CarrierTripsState extends Equatable {
  const CarrierTripsState({
    this.status = CarrierTripsStatus.loading,
    this.trips = const [],
    this.error,
  });

  final CarrierTripsStatus status;

  /// Par date de départ (ordre du back).
  final List<CarrierTripModel> trips;
  final AppException? error;

  /// Trajets groupés par société, dans l'ordre de leur premier trajet.
  List<CarrierTripGroup> get byCompany {
    final groups = <String, List<CarrierTripModel>>{};
    final names = <String, String>{};
    for (final t in trips) {
      groups.putIfAbsent(t.companyId, () => []).add(t);
      names.putIfAbsent(t.companyId, () => t.companyName);
    }
    return [
      for (final e in groups.entries)
        CarrierTripGroup(e.key, names[e.key] ?? '', e.value),
    ];
  }

  @override
  List<Object?> get props => [status, trips, error];
}

/// « Mes trajets à faire » (maquette 12) : les trajets qu'une société confie
/// au voyageur de son équipe (`GET /me/carrier-assignments`). Aucun nom de
/// personne, téléphone ni montant.
class CarrierTripsCubit extends Cubit<CarrierTripsState> {
  CarrierTripsCubit(this._repository, this._analytics)
    : super(const CarrierTripsState());

  final StoreWorkRepository _repository;
  final AnalyticsService _analytics;
  bool _viewTracked = false;

  @override
  void emit(CarrierTripsState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load() async {
    if (state.status != CarrierTripsStatus.loading) {
      emit(const CarrierTripsState());
    }
    try {
      final trips = await _repository.carrierTrips();
      emit(CarrierTripsState(status: CarrierTripsStatus.loaded, trips: trips));
      if (!_viewTracked) {
        _viewTracked = true;
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.carrierTripsViewed,
            properties: {'count': trips.length},
          ),
        );
      }
    } on StoresUnavailableException {
      emit(const CarrierTripsState(status: CarrierTripsStatus.unavailable));
    } catch (e) {
      final error = unwrapDioError(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.carrierTripsLoadFailed,
          properties: {'screen': 'list', 'error_code': error.code ?? 'unknown'},
        ),
      );
      emit(CarrierTripsState(status: CarrierTripsStatus.failure, error: error));
    }
  }
}
