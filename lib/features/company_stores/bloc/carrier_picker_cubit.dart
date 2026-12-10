import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Paramètres d'un [CarrierPickerCubit] créé par l'injection : rien à la
/// création d'un trajet ; le trajet et son voyageur actuel dans « Gérer mon
/// trajet ».
class CarrierPickerArgs {
  const CarrierPickerArgs({this.announcementId, this.carrier});

  final String? announcementId;
  final TripCarrierModel? carrier;
}

enum CarrierPickerStatus {
  /// Lecture de l'équipe en cours.
  loading,

  /// Rien à proposer : pas une société, aucun voyageur accepté, ou serveur
  /// sans la fonction (404, 403). Le champ ne s'affiche pas.
  hidden,

  /// Des voyageurs à proposer.
  ready,

  /// L'équipe n'a pas pu être lue (réseau, serveur) : la feuille le dit et
  /// propose « Réessayer » ; le champ de la création reste masqué.
  failed,
}

class CarrierPickerState extends Equatable {
  const CarrierPickerState({
    this.status = CarrierPickerStatus.loading,
    this.candidates = const [],
    this.selectedId,
    this.pendingId,
    this.saving = false,
    this.error,
  });

  final CarrierPickerStatus status;
  final List<CarrierCandidateModel> candidates;

  /// Voyageur retenu : envoyé à la création, ou enregistré sur le trajet.
  /// `null` = aucun voyageur (la société transporte elle-même).
  final String? selectedId;

  /// Choix en cours dans la feuille, retenu seulement par « Enregistrer ».
  final String? pendingId;
  final bool saving;

  /// Refus du serveur à l'enregistrement, dit dans la feuille.
  final AppException? error;

  bool get visible => status == CarrierPickerStatus.ready;

  CarrierCandidateModel? get selected =>
      candidates.where((c) => c.id == selectedId).firstOrNull;

  CarrierPickerState copyWith({
    CarrierPickerStatus? status,
    List<CarrierCandidateModel>? candidates,
    String? Function()? selectedId,
    String? Function()? pendingId,
    bool? saving,
    AppException? Function()? error,
  }) => CarrierPickerState(
    status: status ?? this.status,
    candidates: candidates ?? this.candidates,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    pendingId: pendingId != null ? pendingId() : this.pendingId,
    saving: saving ?? this.saving,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    status,
    candidates,
    selectedId,
    pendingId,
    saving,
    error,
  ];
}

/// « Voyageur du trajet » (maquettes 6 et 30) : la personne de l'équipe qui
/// transporte les colis d'un trajet de société.
///
/// - Création ([announcementId] nul) : le choix reste dans le formulaire et
///   part avec le trajet (`carrierId`).
/// - « Gérer mon trajet » : « Enregistrer » l'envoie au serveur
///   (`PUT /announcements/{id}/carrier`) ; un refus (trajet parti, colis déjà
///   remis, voyageur non vérifié) reste affiché dans la feuille.
///
/// Mesures : `trip_carrier_saved` / `trip_carrier_save_failed`, sans nom ni
/// identifiant.
class CarrierPickerCubit extends Cubit<CarrierPickerState> {
  CarrierPickerCubit(
    this._repository,
    this._analytics, {
    this.announcementId,
    TripCarrierModel? initialCarrier,
  }) : _initialCarrier = initialCarrier,
       super(CarrierPickerState(selectedId: initialCarrier?.id));

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;

  /// Trajet déjà publié (« Gérer mon trajet ») ; `null` à la création.
  final String? announcementId;
  final TripCarrierModel? _initialCarrier;
  bool _isCompany = false;

  Future<void> load({required bool isCompany}) async {
    _isCompany = isCompany;
    if (!isCompany) {
      emit(state.copyWith(status: CarrierPickerStatus.hidden));
      return;
    }
    emit(state.copyWith(status: CarrierPickerStatus.loading));
    var candidates = const <CarrierCandidateModel>[];
    try {
      candidates = await _repository.listCarrierCandidates();
    } on StoresUnavailableException {
      // Fonction absente (404) : rien n'est proposé, aucune erreur.
    } on ForbiddenException {
      // Pas (ou plus) une société (403) : rien n'est proposé.
    } catch (_) {
      // Réseau, serveur : à redire dans la feuille, avec « Réessayer ».
      if (!isClosed) emit(state.copyWith(status: CarrierPickerStatus.failed));
      return;
    }
    if (isClosed) return;
    final current = _initialCarrier;
    // Le voyageur actuel reste proposé même s'il n'est plus dans la liste :
    // l'écran ne doit pas le faire disparaître sans qu'on l'ait changé.
    if (current != null && candidates.every((c) => c.id != current.id)) {
      candidates = [
        CarrierCandidateModel(id: current.id, name: current.displayName),
        ...candidates,
      ];
    }
    emit(
      state.copyWith(
        status: candidates.isEmpty
            ? CarrierPickerStatus.hidden
            : CarrierPickerStatus.ready,
        candidates: candidates,
      ),
    );
  }

  /// « Réessayer » après une lecture ratée de l'équipe.
  Future<void> retry() => load(isCompany: _isCompany);

  /// La feuille s'ouvre sur le choix retenu, sans refus d'avant.
  void openSheet() => emit(
    state.copyWith(pendingId: () => state.selectedId, error: () => null),
  );

  /// Choix dans la feuille ; `null` = « Aucun voyageur ».
  void choose(String? id) =>
      emit(state.copyWith(pendingId: () => id, error: () => null));

  /// « Enregistrer » : `true` quand la feuille peut se fermer.
  Future<bool> confirm() async {
    if (state.saving ||
        state.status == CarrierPickerStatus.loading ||
        state.status == CarrierPickerStatus.failed) {
      return false;
    }
    final pending = state.pendingId;
    final id = announcementId;
    if (id == null) {
      emit(state.copyWith(selectedId: () => pending));
      return true;
    }
    if (pending == state.selectedId) return true;
    emit(state.copyWith(saving: true, error: () => null));
    try {
      await _repository.assignCarrier(id, pending);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripCarrierSaved,
          properties: {'has_carrier': pending != null},
        ),
      );
      if (!isClosed) {
        emit(state.copyWith(saving: false, selectedId: () => pending));
      }
      return true;
    } catch (e) {
      // Serveur sans la route : une erreur ordinaire, pas « hors ligne ».
      final error = e is StoresUnavailableException
          ? const ServerException()
          : unwrapDioError(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.tripCarrierSaveFailed,
          properties: {'error_code': error.code ?? 'unknown'},
        ),
      );
      if (!isClosed) {
        emit(state.copyWith(saving: false, error: () => error));
      }
      return false;
    }
  }
}
