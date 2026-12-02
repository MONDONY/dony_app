import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/cancellation/data/models/cancellation_model.dart';

abstract class CancellationState {}

class CancellationInitial extends CancellationState {}

class CancellationLoading extends CancellationState {}

class CancellationSuccess extends CancellationState {
  final CancellationModel cancellation;
  CancellationSuccess(this.cancellation);
}

class RematchSuggestionsLoaded extends CancellationState {
  final List<RematchSuggestionModel> suggestions;
  RematchSuggestionsLoaded(this.suggestions);
}

class NoShowReported extends CancellationState {}

/// L'expéditeur a signalé l'absence du voyageur : le back annule et
/// rembourse aussitôt, sans délai de contestation (FLUTTER-E3). Sous-type de
/// [NoShowReported] pour que les écouteurs existants (refetch) continuent de
/// réagir ; seul le message diffère.
class TravelerNoShowReported extends NoShowReported {}

class NoShowContested extends CancellationState {}

class DeliveryNoShowReported extends CancellationState {}

class DeliveryNoShowContested extends CancellationState {}

/// L'expéditeur a confirmé son absence → le bid est annulé (l'écran rafraîchit).
class NoShowConfirmed extends CancellationState {}

/// Annulation après remise réussie (l'écran rafraîchit le bid via BidBloc).
class CancelledAfterHandover extends CancellationState {}

/// Le voyageur a confirmé la restitution du colis (code de retour valide).
class ReturnConfirmed extends CancellationState {
  final ReturnCodeModel result;
  ReturnConfirmed(this.result);
}

/// Le code de retour de l'expéditeur (+ état de la restitution) a été chargé.
class ReturnCodeLoaded extends CancellationState {
  final ReturnCodeModel result;
  ReturnCodeLoaded(this.result);
}

class CancellationError extends CancellationState {
  final AppException error;
  CancellationError(this.error);

  /// Signalement ou contestation d'absence refusé parce que la fiche affichée
  /// est périmée : déclaration déjà levée (scan de départ) ou tranchée par
  /// l'équipe (409 `noshow-already-decided`), absence déjà signalée (409
  /// `noshow-already-reported`), heure limite de remise pas encore passée
  /// côté serveur (422 `noshow-too-early`) ou délai de contestation dépassé
  /// (422 `noshow-contestation-closed`, yadony-back #811). L'écran relit le
  /// colis.
  bool get noShowOutOfDate => _noShowOutOfDateCodes.contains(error.code);

  static const _noShowOutOfDateCodes = {
    'noshow-already-decided',
    'noshow-already-reported',
    'noshow-too-early',
    'noshow-contestation-closed',
  };
}

/// L'expéditeur a gardé son colis sur le trajet reporté.
class RescheduleKept extends CancellationState {}

/// L'expéditeur s'est retiré après le report : remboursement en cours.
class RescheduleWithdrawn extends CancellationState {}
