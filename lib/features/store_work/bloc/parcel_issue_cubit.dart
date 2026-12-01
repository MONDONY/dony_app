import 'dart:async' show unawaited;

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/incident_report/data/datasources/incident_report_remote_datasource.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Les quatre motifs du guichet (`ReportReason` du back).
enum ParcelIssueReason {
  damaged('PARCEL_DAMAGED'),
  opened('PARCEL_OPENED'),
  wrongParcel('WRONG_PARCEL'),
  missing('PARCEL_MISSING');

  const ParcelIssueReason(this.wire);

  final String wire;
}

/// Côté du magasin qui signale (`TrackingSide` du back) : passage 1 au
/// départ, passage 3 à l'arrivée.
enum ParcelIssueSide {
  departure('DEPARTURE'),
  arrival('ARRIVAL');

  const ParcelIssueSide(this.wire);

  final String wire;
}

class ParcelIssueArgs {
  const ParcelIssueArgs({required this.bidId, required this.side});

  final String bidId;
  final ParcelIssueSide side;
}

enum ParcelIssueStatus {
  editing,
  submitting,

  /// Signalement créé (201).
  sent,

  /// Le même signalement était déjà ouvert (200) : rien de créé.
  alreadyReported,
  failure,
}

class ParcelIssueState extends Equatable {
  const ParcelIssueState({
    this.reason,
    this.photoPath,
    this.photoKey,
    this.photoFailed = false,
    this.status = ParcelIssueStatus.editing,
    this.error,
  });

  final ParcelIssueReason? reason;
  final String? photoPath;

  /// Clé de la photo déjà envoyée : pas renvoyée après un échec.
  final String? photoKey;
  final bool photoFailed;
  final ParcelIssueStatus status;
  final AppException? error;

  bool get canSubmit =>
      reason != null &&
      status != ParcelIssueStatus.submitting &&
      status != ParcelIssueStatus.sent &&
      status != ParcelIssueStatus.alreadyReported;

  ParcelIssueState copyWith({
    ParcelIssueReason? reason,
    String? Function()? photoPath,
    String? Function()? photoKey,
    bool? photoFailed,
    ParcelIssueStatus? status,
    AppException? Function()? error,
  }) => ParcelIssueState(
    reason: reason ?? this.reason,
    photoPath: photoPath != null ? photoPath() : this.photoPath,
    photoKey: photoKey != null ? photoKey() : this.photoKey,
    photoFailed: photoFailed ?? this.photoFailed,
    status: status ?? this.status,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    reason,
    photoPath,
    photoKey,
    photoFailed,
    status,
    error,
  ];
}

/// « Signaler un problème » au guichet (maquette 13, spec §9) : un des quatre
/// motifs, photo facultative, aucun texte. Le back crée le signalement (poste
/// « Incidents » de l'admin), prévient la société et l'expéditeur ; le statut
/// du colis ne change pas. Rejouable : un signalement identique déjà ouvert
/// répond 200 sans rien créer ([ParcelIssueStatus.alreadyReported]).
class ParcelIssueCubit extends Cubit<ParcelIssueState> {
  ParcelIssueCubit(
    this._tracking,
    this._photos,
    this._media,
    this._analytics,
    this.args,
  ) : super(const ParcelIssueState());

  final TrackingRepository _tracking;

  /// Envoi de photo des signalements (`POST /reports/photos`), réutilisé.
  final IncidentReportRemoteDatasource _photos;
  final DonyMediaService _media;
  final AnalyticsService _analytics;
  final ParcelIssueArgs args;

  void selectReason(ParcelIssueReason reason) {
    if (state.status == ParcelIssueStatus.submitting) return;
    emit(state.copyWith(reason: reason, status: ParcelIssueStatus.editing));
  }

  Future<void> takePhoto() async {
    if (state.status == ParcelIssueStatus.submitting) return;
    try {
      final file = await _media.pick(source: ImageSource.camera);
      if (file == null || isClosed) return;
      emit(
        state.copyWith(
          photoPath: () => file.path,
          photoKey: () => null,
          photoFailed: false,
        ),
      );
    } catch (e) {
      AppLog.warn('Unreadable parcel issue photo: $e');
      if (isClosed) return;
      emit(state.copyWith(photoFailed: true));
    }
  }

  void removePhoto() =>
      emit(state.copyWith(photoPath: () => null, photoKey: () => null));

  Future<void> submit() async {
    if (!state.canSubmit) return;
    final reason = state.reason!;
    emit(
      state.copyWith(status: ParcelIssueStatus.submitting, error: () => null),
    );
    try {
      final path = state.photoPath;
      final key =
          state.photoKey ??
          (path == null ? null : await _photos.uploadPhoto(path));
      if (isClosed) return;
      if (key != null) emit(state.copyWith(photoKey: () => key));
      final created = await _tracking.parcelIssue(
        bidId: args.bidId,
        reason: reason.wire,
        photoKey: key,
        side: args.side.wire,
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.storeParcelIssueReported,
          properties: {
            'reason': reason.wire,
            'side': args.side.wire,
            'has_photo': key != null,
            'already_reported': !created,
          },
        ),
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: created
              ? ParcelIssueStatus.sent
              : ParcelIssueStatus.alreadyReported,
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.storeParcelIssueFailed,
          properties: {
            'reason': reason.wire,
            'error_code': error.code ?? 'unknown',
          },
        ),
      );
      if (isClosed) return;
      emit(
        state.copyWith(status: ParcelIssueStatus.failure, error: () => error),
      );
    }
  }
}
