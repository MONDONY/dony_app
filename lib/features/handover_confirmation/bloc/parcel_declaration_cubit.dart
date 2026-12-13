import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_log.dart';
import 'package:dony/core/services/media_service.dart';
import 'package:dony/features/handover_confirmation/bloc/parcel_declaration_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/bid_declaration.dart';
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

  /// Expéditeur, remise déclarée en attente du voyageur (sans bouton).
  waitingTraveler,

  /// Expéditeur, remise démentie : « Je ne l'ai pas encore remis ».
  withdrawHandover,

  /// Voyageur qui a démenti la remise : « Je l'ai reçu ». Jamais sur un
  /// litige déjà escaladé (`CONTESTED`) : le back n'accepte la correction que
  /// sur une déclaration `DENIED`.
  correctToReceived,

  /// Voyageur, livraison déclarée en attente de l'expéditeur (sans bouton).
  waitingSender,

  /// Voyageur, livraison dont un litige a déjà été tranché par l'équipe : à la
  /// place de « J'ai livré », un bandeau (code de retrait ou support). Le
  /// back refuse toute nouvelle déclaration (409 `delivery-dispute-decided`,
  /// yadony-back #811).
  deliveryDecided,
}

const _inTransitStatuses = {'HANDED_OVER', 'IN_TRANSIT', 'ARRIVED'};

/// Statuts d'une déclaration encore en cours sur la fiche.
const _currentStatuses = {'ASKED', 'PENDING', 'DENIED', 'CONTESTED'};

/// Déclaration en cours de [bid] pour l'étape [stage] (la plus récente : le
/// back les sert de la plus récente à la plus ancienne), `null` sans rien.
BidDeclaration? currentDeclaration(BidModel bid, String stage) {
  for (final d in bid.declarations) {
    if (d.stage == stage && _currentStatuses.contains(d.status)) return d;
  }
  return null;
}

/// Vrai quand la fiche de [bid] montre une livraison déjà tranchée par
/// l'équipe : une déclaration de livraison close (`SUPERSEDED`) alors que le
/// colis est encore en route. Seule la résolution d'un litige de livraison
/// par l'admin produit cet état : un code de retrait, une décision « livré »
/// ou un passage forcé livrent le colis, et une déclaration sans objet n'est
/// close qu'une fois le colis sorti de la route. Les déclarations closes
/// restent 7 jours sur la fiche ; au-delà, le refus 409 prend le relais.
bool deliveryDisputeDecidedOn(BidModel bid) =>
    _inTransitStatuses.contains(bid.status) &&
    currentDeclaration(bid, BidDeclaration.stageDelivery) == null &&
    bid.declarations.any(
      (d) =>
          d.stage == BidDeclaration.stageDelivery && d.status == 'SUPERSEDED',
    );

/// Bouton de déclaration à montrer sur la fiche de [bid], `null` sans rien.
/// [available] : le service des déclarations répond (interrupteur du back).
/// [deliveryDecided] : la déclaration de livraison de ce colis a déjà été
/// refusée en 409 `delivery-dispute-decided` pendant la session.
ParcelDeclarationOffer? parcelDeclarationOfferFor(
  BidModel bid, {
  required bool isSender,
  required bool available,
  bool deliveryDecided = false,
}) {
  if (!available) return null;
  final handover = currentDeclaration(bid, BidDeclaration.stageHandover);
  final delivery = currentDeclaration(bid, BidDeclaration.stageDelivery);
  // État d'une déclaration déjà faite (back #809 : `declarations`). Un back
  // ancien sert `[]` : on retombe sur les boutons de déclaration.
  if (handover?.status == 'DENIED') {
    return isSender
        ? ParcelDeclarationOffer.withdrawHandover
        : ParcelDeclarationOffer.correctToReceived;
  }
  if (isSender &&
      handover?.status == 'PENDING' &&
      handover?.declaredBy == BidDeclaration.bySender) {
    return ParcelDeclarationOffer.waitingTraveler;
  }
  if (!isSender &&
      delivery?.status == 'PENDING' &&
      delivery?.declaredBy == BidDeclaration.byTraveler) {
    return ParcelDeclarationOffer.waitingSender;
  }
  // Un signalement d'absence en cours décide de la suite : rien à déclarer.
  // Remise en litige (`CONTESTED`) : l'équipe tranche.
  // Achat en ligne : la remise passe par la réception du voyageur seule (409
  // `shopping-handover-by-reception-only`), jamais par « J'ai donné mon
  // colis ».
  if (isSender &&
      !bid.isShopping &&
      bid.status == 'ACCEPTED' &&
      bid.cancellationNoShowStatus == null &&
      handover?.status != 'CONTESTED') {
    return ParcelDeclarationOffer.handedOver;
  }
  // Livraison : colis récupéré, trajet parti, aucun signalement d'absence à
  // la livraison ni démenti ou litige de livraison en cours.
  if (_inTransitStatuses.contains(bid.status) &&
      bid.hasDeparted &&
      bid.deliveryNoShowStatus == null &&
      delivery?.status != 'DENIED' &&
      delivery?.status != 'CONTESTED') {
    if (isSender) return ParcelDeclarationOffer.received;
    // Litige de livraison déjà tranché : « J'ai livré » serait refusé. « Reçu »
    // de l'expéditeur, lui, reste possible.
    return deliveryDecided || deliveryDisputeDecidedOn(bid)
        ? ParcelDeclarationOffer.deliveryDecided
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

  /// Réponse à une déclaration depuis la fiche (correction « Je l'ai reçu »,
  /// retrait de la remise).
  Future<void> respond(
    String declarationId,
    RespondAction action, {
    required String surface,
  }) async {
    if (state.submitting) return;
    emit(
      state.copyWith(
        status: ParcelDeclarationStatus.submitting,
        lastResponse: () => action,
        error: () => null,
      ),
    );
    try {
      await _repository.respond(declarationId, action);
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
            'with_photo': false,
          },
        ),
      );
      if (!isClosed) {
        emit(state.copyWith(status: ParcelDeclarationStatus.success));
      }
    } on AppException catch (e) {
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
        lastResponse: () => null,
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
      // Livraison déjà tranchée par l'équipe : « J'ai livré » n'est plus
      // proposé sur ce colis (après l'affichage du message).
      if (action == DeclareAction.delivered &&
          e.code == kDeliveryDisputeDecidedCode) {
        _pending.add(PendingDeliveryDecidedNoted(bidId));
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
