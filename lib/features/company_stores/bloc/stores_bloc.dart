import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'stores_event.dart';
part 'stores_state.dart';

/// Magasins actifs de la société : liste (écran « Mes magasins » et ligne du
/// profil) et archivage.
///
/// Un back sans la fonction ([StoresUnavailableException]) donne l'état
/// [StoresStatus.unavailable] : rien n'est affiché ni tracé, l'appelant se
/// masque.
class StoresBloc extends Bloc<StoresEvent, StoresState> {
  StoresBloc(this._repository, this._analytics) : super(const StoresState()) {
    on<StoresListRequested>(_onListRequested);
    on<StoreArchiveRequested>(_onArchiveRequested);
  }

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;

  Future<void> _onListRequested(
    StoresListRequested event,
    Emitter<StoresState> emit,
  ) async {
    // Relecture d'une liste déjà affichée : pas de retour au chargement.
    if (state.status != StoresStatus.loading &&
        state.status != StoresStatus.loaded) {
      emit(const StoresState());
    } else if (state.refreshError != null) {
      // Un nouvel échec doit pouvoir se signaler de nouveau.
      emit(state.copyWith());
    }
    try {
      final stores = await _repository.listStores();
      emit(StoresState(status: StoresStatus.loaded, stores: stores));
      if (event.trackView) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.companyStoresViewed,
            properties: {'count': stores.length},
          ),
        );
      }
    } on StoresUnavailableException {
      emit(const StoresState(status: StoresStatus.unavailable));
    } catch (e) {
      final error = unwrapDioError(e);
      // Relecture d'une liste déjà affichée : la dernière liste connue reste
      // (rien ne disparaît ni ne clignote pour un réseau qui hoquette).
      if (state.status != StoresStatus.loaded) {
        emit(StoresState(status: StoresStatus.failure, error: error));
      } else if (event.signalRefreshFailure) {
        emit(state.copyWith(refreshError: error));
      }
      if (event.trackView) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.companyStoresLoadFailed,
            properties: {'error_code': error.code ?? 'unknown'},
          ),
        );
      }
    }
  }

  Future<void> _onArchiveRequested(
    StoreArchiveRequested event,
    Emitter<StoresState> emit,
  ) async {
    // Un archivage à la fois : le bouton reste inerte pendant l'envoi.
    if (state.archivingId != null) return;
    emit(state.copyWith(archivingId: event.storeId));
    try {
      await _repository.archiveStore(event.storeId);
      emit(
        StoresState(
          status: StoresStatus.loaded,
          stores: state.stores.where((s) => s.id != event.storeId).toList(),
        ),
      );
      unawaited(_analytics.logEvent(AnalyticsEvents.companyStoreArchived));
    } on StoresUnavailableException {
      emit(StoresState(status: StoresStatus.unavailable, stores: state.stores));
    } catch (e) {
      final error = unwrapDioError(e);
      emit(state.copyWith(clearArchiving: true, actionError: error));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.companyStoreArchiveFailed,
          properties: {'error_code': error.code ?? 'unknown'},
        ),
      );
    }
  }
}
