import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/trip_external_parcels.dart';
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
    this.external,
  });

  final CarrierTripDetailStatus status;
  final CarrierTripDetailModel? detail;
  final AppException? error;

  /// Lots de ce trajet qui attendent le réseau dans la file hors ligne.
  final Set<QueueEntryKind> queued;

  /// Colis hors Yadony du trajet, `null` tant que leur liste n'a pas répondu
  /// ou quand la fonction est éteinte (rien n'est alors montré).
  final List<ExternalParcel>? external;

  /// Colis hors Yadony encore à transporter ou à livrer (ni livrés, ni
  /// rendus, ni annulés) : ceux que l'en-tête compte.
  Iterable<ExternalParcel> get openExternal =>
      (external ?? const <ExternalParcel>[]).where((p) => p.status.isOpen);

  /// Colis du trajet, Yadony et hors Yadony.
  int get parcelCount => (detail?.parcelCount ?? 0) + openExternal.length;

  /// Poids du trajet, colis hors Yadony compris.
  double get totalWeightKg => openExternal.fold(
    detail?.totalWeightKg ?? 0,
    (sum, p) => sum + p.weightKg,
  );

  bool _anyExternal(ExternalParcelStatus status) =>
      openExternal.any((p) => p.status == status);

  bool get queuedTake => queued.contains(QueueEntryKind.handoverBatch);
  bool get queuedArrive => queued.contains(QueueEntryKind.arrivedBatch);

  /// « J'ai pris les colis » à proposer : des colis, Yadony ou non, attendent
  /// au magasin de départ.
  bool get showTake {
    final d = detail;
    if (d == null || queuedTake) return false;
    return d.canTakeParcels ||
        (d.departureStore != null &&
            _anyExternal(ExternalParcelStatus.atDepartureStore));
  }

  /// « Je suis arrivé » à proposer : des colis Yadony en route avec un magasin
  /// d'arrivée ([CarrierTripDetailModel.canArrive]), ou un colis hors Yadony à
  /// bord d'un trajet parti ([CarrierTripModel.hasDeparted]), même sans magasin
  /// d'arrivée : c'est l'arrivée qui ouvre « J'ai livré », et un back qui sert
  /// ces colis garde les instructions de retrait déjà posées.
  bool get showArrive {
    final d = detail;
    if (d == null || queuedArrive) return false;
    return d.canArrive ||
        (_anyExternal(ExternalParcelStatus.withTraveler) &&
            d.trip.hasDeparted(DateTime.now()));
  }

  /// « Ajouter un colis » à proposer : fonction allumée et trajet ouvert aux
  /// colis hors Yadony. La place restante est vérifiée par le back.
  bool get showAddExternal {
    final d = detail;
    return d != null &&
        external != null &&
        externalParcelTripOpen(d.trip.status);
  }

  CarrierTripDetailState copyWith({
    CarrierTripDetailStatus? status,
    CarrierTripDetailModel? detail,
    AppException? Function()? error,
    Set<QueueEntryKind>? queued,
    List<ExternalParcel>? Function()? external,
  }) => CarrierTripDetailState(
    status: status ?? this.status,
    detail: detail ?? this.detail,
    error: error != null ? error() : this.error,
    queued: queued ?? this.queued,
    external: external != null ? external() : this.external,
  );

  @override
  List<Object?> get props => [status, detail, error, queued, external];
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
          external: state.external,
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

  /// Reprend les colis hors Yadony lus par [TripExternalParcelsCubit] : ils
  /// comptent dans l'en-tête et décident des gestes du bas. Une relecture en
  /// cours ou en échec garde les derniers connus.
  void externalChanged(TripExternalParcelsState external) {
    switch (external.status) {
      case TripExternalParcelsStatus.loaded:
        emit(state.copyWith(external: () => external.parcels));
      case TripExternalParcelsStatus.unavailable:
        emit(state.copyWith(external: () => null));
      case TripExternalParcelsStatus.idle ||
          TripExternalParcelsStatus.loading ||
          TripExternalParcelsStatus.failure:
        if (state.external != null) {
          emit(state.copyWith(external: () => external.parcels));
        }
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
  /// Rien si le geste n'est pas proposé ([CarrierTripDetailState.showTake],
  /// [CarrierTripDetailState.showArrive]) ou s'il attend déjà. Rend
  /// l'identifiant de la validation.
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
