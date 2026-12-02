import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CarrierTripDetailStatus {
  loading,
  loaded,
  failure,

  /// Trajet retiré, terminé, plus confié à ce voyageur, ou fonction absente.
  notFound,

  /// 404 sur un trajet que la liste vient de montrer : le back n'ouvre pas
  /// encore les détails (fonction des magasins éteinte). L'en-tête du
  /// trajet ([CarrierTripDetailCubit.trip]) reste, avec un texte neutre.
  detailsPending,
}

class CarrierTripDetailState extends Equatable {
  const CarrierTripDetailState({
    this.status = CarrierTripDetailStatus.loading,
    this.detail,
    this.error,
    this.queued = const {},
  });

  final CarrierTripDetailStatus status;
  final CarrierTripDetailModel? detail;
  final AppException? error;

  /// Lots de ce trajet qui attendent le réseau dans la file hors ligne.
  final Set<QueueEntryKind> queued;

  bool get queuedTake => queued.contains(QueueEntryKind.handoverBatch);
  bool get queuedArrive => queued.contains(QueueEntryKind.arrivedBatch);

  /// « J'ai pris les colis » à proposer.
  bool get showTake => (detail?.canTakeParcels ?? false) && !queuedTake;

  /// « Je suis arrivé » à proposer : jamais sans magasin d'arrivée
  /// ([CarrierTripDetailModel.canArrive]).
  bool get showArrive => (detail?.canArrive ?? false) && !queuedArrive;

  CarrierTripDetailState copyWith({
    CarrierTripDetailStatus? status,
    CarrierTripDetailModel? detail,
    AppException? Function()? error,
    Set<QueueEntryKind>? queued,
  }) => CarrierTripDetailState(
    status: status ?? this.status,
    detail: detail ?? this.detail,
    error: error != null ? error() : this.error,
    queued: queued ?? this.queued,
  );

  @override
  List<Object?> get props => [status, detail, error, queued];
}

/// « Mon trajet » (maquette 32) d'un voyageur d'équipe : le trajet, ses
/// colis (numéro, contenu, poids, quartier), où les prendre et où les
/// déposer. Deux gestes facultatifs, en lot du trajet : « J'ai pris les
/// colis » (`handover-to-carrier`) et « Je suis arrivé » (`arrived`),
/// programmés par [SuiviValidationCubit] (10 s pour « Annuler », file hors
/// ligne sans réseau, un seul lot en attente par geste).
class CarrierTripDetailCubit extends Cubit<CarrierTripDetailState> {
  CarrierTripDetailCubit(
    this._repository,
    this._queue,
    this._analytics,
    this.announcementId, {
    this.trip,
  }) : super(const CarrierTripDetailState());

  final StoreWorkRepository _repository;
  final OfflineSyncService _queue;
  final AnalyticsService _analytics;
  final String announcementId;

  /// Trajet tel que la liste l'a montré (`extra` de la route), s'il est
  /// connu.
  final CarrierTripModel? trip;
  bool _openTracked = false;

  @override
  void emit(CarrierTripDetailState state) {
    if (!isClosed) super.emit(state);
  }

  /// Lit le trajet. [silent] : relecture après un geste, sans écran de
  /// chargement ; un échec garde ce qui est affiché.
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      emit(
        state.copyWith(
          status: CarrierTripDetailStatus.loading,
          error: () => null,
        ),
      );
    }
    try {
      final detail = await _repository.carrierTrip(announcementId);
      emit(
        CarrierTripDetailState(
          status: CarrierTripDetailStatus.loaded,
          detail: detail,
          queued: _queuedKinds(),
        ),
      );
      if (!_openTracked) {
        _openTracked = true;
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.carrierTripOpened,
            properties: {
              'parcels': detail.parcelCount,
              'departure_store': detail.departureStore != null,
              'arrival_store': detail.arrivalStore != null,
            },
          ),
        );
      }
    } on StoresUnavailableException {
      emit(CarrierTripDetailState(status: _missingStatus));
    } catch (e) {
      final error = unwrapDioError(e);
      if (silent && state.detail != null) return;
      if (error is NotFoundException) {
        emit(CarrierTripDetailState(status: _missingStatus));
        return;
      }
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.carrierTripsLoadFailed,
          properties: {
            'screen': 'detail',
            'error_code': error.code ?? 'unknown',
          },
        ),
      );
      emit(
        CarrierTripDetailState(
          status: CarrierTripDetailStatus.failure,
          error: error,
        ),
      );
    }
  }

  /// Trajet introuvable : vu dans la liste juste avant, ce sont ses détails
  /// qui manquent encore (jamais « n'est plus à faire ») ; sinon il n'est
  /// plus à faire.
  CarrierTripDetailStatus get _missingStatus => trip != null
      ? CarrierTripDetailStatus.detailsPending
      : CarrierTripDetailStatus.notFound;

  Set<QueueEntryKind> _queuedKinds() => {
    for (final kind in const [
      QueueEntryKind.handoverBatch,
      QueueEntryKind.arrivedBatch,
    ])
      if (_queue.hasQueuedBatch(announcementId, kind)) kind,
  };

  /// Programme « J'ai pris les colis » ([QueueEntryKind.handoverBatch]) ou
  /// « Je suis arrivé » ([QueueEntryKind.arrivedBatch]) sur [validations].
  /// Rien si le geste n'est pas proposé (sans magasin d'arrivée : jamais
  /// d'arrivée, elle effacerait les instructions de retrait) ou s'il attend
  /// déjà. Rend l'identifiant de la validation.
  int? schedule(
    SuiviValidationCubit validations,
    QueueEntryKind kind, {
    required String label,
  }) {
    final allowed = switch (kind) {
      QueueEntryKind.handoverBatch => state.showTake,
      QueueEntryKind.arrivedBatch => state.showArrive,
      QueueEntryKind.scan => false,
    };
    if (!allowed) return null;
    final id = validations.scheduleBatch(
      announcementId: announcementId,
      kind: kind,
      label: label,
    );
    if (id != null) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.carrierTripActionTapped,
          properties: {'action': _action(kind)},
        ),
      );
    }
    return id;
  }

  /// Issue d'un lot de ce trajet, lue par l'écran.
  void onOutcome(SuiviValidationOutcome outcome) {
    final kind = QueueEntryKind.fromWire(outcome.step);
    if (kind == null || !kind.isBatch) return;
    switch (outcome) {
      case SuiviValidationSent():
        unawaited(load(silent: true));
      case SuiviValidationQueued() || SuiviValidationAlreadyQueued():
        emit(state.copyWith(queued: {...state.queued, kind}));
      case SuiviValidationFailed(:final error):
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.carrierTripActionFailed,
            properties: {
              'action': _action(kind),
              'error_code': error.code ?? 'unknown',
            },
          ),
        );
        unawaited(load(silent: true));
    }
  }

  static String _action(QueueEntryKind kind) =>
      kind == QueueEntryKind.arrivedBatch ? 'arrived' : 'took';
}
