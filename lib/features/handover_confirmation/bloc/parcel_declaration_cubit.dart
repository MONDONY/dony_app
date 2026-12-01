import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/declaration_actions.dart';
import 'package:dony/features/handover_confirmation/data/repositories/handover_declaration_repository.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Déclaration proposée sur la fiche du colis.
enum ParcelDeclarationOffer {
  /// Expéditeur, colis accepté : « J'ai donné mon colis ».
  handedOver,
}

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
  // ignore: unused_field
  final DonyMediaService _media;
  final PendingConfirmationBloc _pending;
  final AnalyticsService _analytics;

  /// L'expéditeur déclare avoir remis son colis.
  Future<void> declareHandedOver(String bidId, {required String surface}) =>
      _declare(bidId, DeclareAction.handedOver, surface: surface);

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
