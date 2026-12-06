import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'trip_external_parcels_state.dart';

/// Code du 409 rendu quand le geste n'est plus permis (colis déjà avancé).
const kExternalParcelInvalidTransition = 'external-parcel-invalid-transition';

/// Colis hors Yadony d'un trajet, vus par son voyageur : liste, gestes
/// (« J'ai livré »…). Créé et chargé seulement quand le détail du trajet dit
/// que la fonction est allumée (`tripExternalParcelsOn`).
class TripExternalParcelsCubit extends Cubit<TripExternalParcelsState> {
  TripExternalParcelsCubit(this._repository, this._analytics)
    : super(const TripExternalParcelsState());

  final ExternalParcelRepository _repository;
  final AnalyticsService _analytics;

  String? _announcementId;
  bool _loading = false;
  bool _again = false;

  /// Lit (ou relit) les colis du trajet [announcementId]. Une relecture garde
  /// la dernière liste affichée pendant le chargement et en cas d'échec. Une
  /// demande reçue pendant une lecture n'en lance pas une seconde en parallèle :
  /// la lecture en cours est refaite une fois à sa fin, pour ne jamais garder
  /// une liste plus ancienne que la dernière demande.
  Future<void> load(String announcementId) async {
    _announcementId = announcementId;
    if (isClosed) return;
    if (_loading) {
      _again = true;
      return;
    }
    _loading = true;
    try {
      do {
        _again = false;
        emit(
          state.copyWith(
            status: TripExternalParcelsStatus.loading,
            clearError: true,
          ),
        );
        await _read(announcementId);
      } while (_again && !isClosed);
    } finally {
      _loading = false;
    }
  }

  Future<void> _read(String announcementId) async {
    try {
      final parcels = await _repository.listForTrip(announcementId);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: TripExternalParcelsStatus.loaded,
          parcels: parcels,
        ),
      );
    } on NotFoundException {
      if (isClosed) return;
      emit(
        const TripExternalParcelsState(
          status: TripExternalParcelsStatus.unavailable,
        ),
      );
    } on AppException catch (e) {
      if (isClosed) return;
      // Échec de lecture : l'erreur est gardée mais jamais présentée (la liste
      // des colis Yadony s'affiche sans), donc sans nouvelle version d'erreur.
      emit(
        state.copyWith(
          status: TripExternalParcelsStatus.failure,
          error: e,
          notify: false,
        ),
      );
    }
  }

  /// Fait avancer le colis [parcelId] ([action]). Un seul geste à la fois.
  /// 409 : le colis a déjà changé, la liste est relue et l'erreur gardée pour
  /// un message ; toute autre erreur est gardée, la liste reste.
  Future<void> act(String parcelId, ExternalParcelAction action) async {
    if (state.busyId != null) return;
    emit(state.copyWith(busyId: parcelId, clearError: true));
    try {
      final updated = await _repository.transition(parcelId, action);
      if (isClosed) return;
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelAction,
          properties: {'action': action.path},
        ),
      );
      emit(
        state.copyWith(
          parcels: _replaced(state.parcels, updated),
          clearBusy: true,
        ),
      );
    } on AppException catch (e) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.externalParcelActionFailed,
          properties: {
            'action': action.path,
            'error_code': e.code ?? 'unknown',
          },
        ),
      );
      if (isClosed) return;
      emit(state.copyWith(clearBusy: true, error: e));
      final id = _announcementId;
      if (e.code == kExternalParcelInvalidTransition && id != null) {
        await _refreshKeepingError(id);
      }
    }
  }

  /// Relit la liste sans toucher à l'erreur du geste, qui doit rester à
  /// présenter.
  Future<void> _refreshKeepingError(String announcementId) async {
    try {
      final parcels = await _repository.listForTrip(announcementId);
      if (isClosed) return;
      emit(state.copyWith(parcels: parcels));
    } on AppException {
      // La liste d'avant reste affichée.
    }
  }

  /// Pose [parcel] dans la liste : remplace le colis du même identifiant, ou
  /// l'ajoute (colis tout juste enregistré, réponse d'un autre geste).
  void replace(ExternalParcel parcel) {
    emit(state.copyWith(parcels: _replaced(state.parcels, parcel)));
  }

  static List<ExternalParcel> _replaced(
    List<ExternalParcel> parcels,
    ExternalParcel parcel,
  ) {
    final index = parcels.indexWhere((p) => p.id == parcel.id);
    if (index < 0) return [...parcels, parcel];
    return [...parcels]..[index] = parcel;
  }
}
