import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

/// Déclaration proposée sur la fiche du colis.
enum ParcelDeclarationOffer {
  /// Expéditeur, colis accepté : « J'ai donné mon colis ».
  handedOver,

  /// Expéditeur, colis en route et trajet parti : « Reçu ».
  received,

  /// Voyageur, colis en route et trajet parti : « J'ai livré ».
  delivered,
}

const _inTransitStatuses = {'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED'};

/// Bouton de déclaration à montrer sur la fiche de [bid], `null` sans rien.
/// [available] : le service des déclarations répond (interrupteur du back).
ParcelDeclarationOffer? parcelDeclarationOfferFor(
  BidModel bid, {
  required bool isSender,
  required bool available,
}) {
  if (!available) return null;
  // Un signalement d'absence en cours décide de la suite : rien à déclarer.
  if (isSender &&
      bid.status == 'ACCEPTED' &&
      bid.cancellationNoShowStatus == null) {
    return ParcelDeclarationOffer.handedOver;
  }
  // Livraison : colis récupéré, trajet parti, aucun signalement d'absence à
  // la livraison (il décide de la suite).
  if (_inTransitStatuses.contains(bid.status) &&
      bid.hasDeparted &&
      bid.deliveryNoShowStatus == null) {
    return isSender
        ? ParcelDeclarationOffer.received
        : ParcelDeclarationOffer.delivered;
  }
  return null;
}

/// Déclarations faites hors de la fenêtre : fiche du colis (`surface:
/// parcel`) et conversation (`surface: chat`). Chaque succès relit la liste
/// des confirmations en attente.
class ParcelDeclarationCubit extends Cubit<ParcelDeclarationState> {
  ParcelDeclarationCubit(
    this._repository,
    this._media,
    this._pending,
    this._analytics,
  ) : super(const ParcelDeclarationState());

  final HandoverDeclarationRepository _repository;
  final DonyMediaService _media;
  final PendingConfirmationBloc _pending;
  final AnalyticsService _analytics;

  /// L'expéditeur déclare avoir remis son colis.
  Future<void> declareHandedOver(String bidId, {required String surface}) =>
      _declare(bidId, DeclareAction.handedOver, surface: surface);

  /// L'expéditeur dit que le colis est arrivé (versement au voyageur).
  Future<void> declareReceived(String bidId) =>
      _declare(bidId, DeclareAction.received, surface: 'parcel');

  /// Le voyageur déclare la livraison, photo éventuelle envoyée d'abord. Une
  /// photo qui ne part pas ne déclare rien (`delivery-photo-failed`) : la
  /// feuille propose « Envoyer sans photo ».
  Future<void> declareDelivered(String bidId) async {
    if (state.submitting) return;
    final photo = state.photoPath;
    String? key;
    if (photo != null) {
      emit(
        state.copyWith(
          status: ParcelDeclarationStatus.submitting,
          lastAction: DeclareAction.delivered,
          error: () => null,
        ),
      );
      try {
        key = await _repository.uploadPhoto(bidId, photo);
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.declarationPhotoAdded,
            properties: {'stage': 'delivery', 'surface': 'parcel'},
          ),
        );
      } on AppException catch (e) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.declarationPhotoFailed,
            properties: {
              'stage': 'delivery',
              'error_code': e.code ?? 'unknown',
            },
          ),
        );
        const failure = StorageException(
          'Delivery photo not sent', // i18n-ignore : jamais affiché, code catalogué
          code: kDeliveryPhotoFailedCode,
        );
        _logFailed(DeclareAction.delivered, 'parcel', failure);
        if (!isClosed) {
          emit(
            state.copyWith(
              status: ParcelDeclarationStatus.failure,
              error: () => failure,
            ),
          );
        }
        return;
      }
      // Le statut « submitting » posé plus haut ne doit pas bloquer l'envoi.
      emit(state.copyWith(status: ParcelDeclarationStatus.idle));
    }
    await _declare(
      bidId,
      DeclareAction.delivered,
      surface: 'parcel',
      photoKey: key,
    );
    if (state.status == ParcelDeclarationStatus.success && !isClosed) {
      emit(state.copyWith(photoPath: () => null));
    }
  }

  /// Photo de la livraison par l'appareil photo du système.
  Future<void> takeDeliveryPhoto() async {
    if (state.submitting) return;
    try {
      final file = await _media.pick(source: ImageSource.camera);
      if (file != null && !isClosed) {
        emit(state.copyWith(photoPath: () => file.path, error: () => null));
      }
    } catch (e) {
      AppLog.warn(
        'parcel_declaration_photo_unavailable',
        data: {'error': '$e'},
      );
    }
  }

  void removeDeliveryPhoto() {
    if (state.submitting) return;
    emit(state.copyWith(photoPath: () => null, error: () => null));
  }

  Future<void> _declare(
    String bidId,
    DeclareAction action, {
    required String surface,
    String? photoKey,
  }) async {
    if (state.submitting) return;
    emit(
      state.copyWith(
        status: ParcelDeclarationStatus.submitting,
        lastAction: action,
        error: () => null,
      ),
    );
    try {
      await _repository.declare(bidId, action, photoKey: photoKey);
      _pending.add(
        const PendingConfirmationsRefreshRequested(
          PendingRefreshTrigger.action,
        ),
      );
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.parcelDeclarationSubmitted,
          properties: {
            'action': action.analytics,
            'surface': surface,
            'with_photo': photoKey != null,
          },
        ),
      );
      if (!isClosed) {
        emit(state.copyWith(status: ParcelDeclarationStatus.success));
      }
    } on AppException catch (e) {
      _logFailed(action, surface, e);
      if (!isClosed) {
        emit(
          state.copyWith(
            status: ParcelDeclarationStatus.failure,
            error: () => e,
          ),
        );
      }
    }
  }

  void _logFailed(DeclareAction action, String surface, AppException e) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.parcelDeclarationFailed,
        properties: {
          'action': action.analytics,
          'surface': surface,
          'error_code': e.code ?? 'unknown',
        },
      ),
    );
  }
}
