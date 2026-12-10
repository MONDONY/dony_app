import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:equatable/equatable.dart';

/// Disponibilité du service des déclarations (interrupteur du back).
enum PendingAvailability { unknown, available, unavailable }

/// Étape interne de la fenêtre. Jamais une route : la fenêtre vit hors du
/// routeur.
sealed class PendingStep extends Equatable {
  const PendingStep();

  @override
  List<Object?> get props => const [];
}

/// Écran principal du `kind` affiché.
final class PendingOverview extends PendingStep {
  const PendingOverview();
}

/// Écran 3 : « Avez-vous bien reçu le colis de … ? ».
final class PendingConfirmOne extends PendingStep {
  const PendingConfirmOne(this.declarationId);

  final String declarationId;

  @override
  List<Object?> get props => [declarationId];
}

/// Écran 3b : « Êtes-vous sûr de ne pas avoir reçu ce colis ? ».
final class PendingDenyOne extends PendingStep {
  const PendingDenyOne(this.declarationId);

  final String declarationId;

  @override
  List<Object?> get props => [declarationId];
}

/// Écran 2a : « J'ai tout reçu ».
final class PendingCertifyAll extends PendingStep {
  const PendingCertifyAll();
}

/// Écrans 4 et 2b : photos facultatives après une remise confirmée. Survit à
/// une relecture qui vide la liste : la fenêtre reste ouverte jusqu'à
/// « Terminer » ou « Passer ».
final class PendingPhotos extends PendingStep {
  const PendingPhotos(this.targets);

  final List<PhotoTarget> targets;

  /// Une photo part encore.
  bool get busy => targets.any((t) => t.status == PhotoSlotStatus.uploading);

  @override
  List<Object?> get props => [targets];
}

enum PhotoSlotStatus { empty, uploading, done, failed }

/// Colis à photographier après sa remise.
class PhotoTarget extends Equatable {
  const PhotoTarget({
    required this.declarationId,
    required this.bidId,
    required this.counterpartName,
    required this.parcelSummary,
    this.status = PhotoSlotStatus.empty,
    this.localPath,
  });

  factory PhotoTarget.of(PendingConfirmation item) => PhotoTarget(
    declarationId: item.declarationId!,
    bidId: item.bidId!,
    counterpartName: item.counterpartName,
    parcelSummary: item.parcelSummary,
  );

  final String declarationId;
  final String bidId;
  final String counterpartName;
  final String parcelSummary;
  final PhotoSlotStatus status;
  final String? localPath;

  PhotoTarget copyWith({PhotoSlotStatus? status, String? localPath}) =>
      PhotoTarget(
        declarationId: declarationId,
        bidId: bidId,
        counterpartName: counterpartName,
        parcelSummary: parcelSummary,
        status: status ?? this.status,
        localPath: localPath ?? this.localPath,
      );

  @override
  List<Object?> get props => [
    declarationId,
    bidId,
    counterpartName,
    parcelSummary,
    status,
    localPath,
  ];
}

class PendingConfirmationState extends Equatable {
  const PendingConfirmationState({
    this.availability = PendingAvailability.unknown,
    this.items = const [],
    this.screen,
    this.step = const PendingOverview(),
    this.submitting = false,
    this.busyAnswer,
    this.error,
    this.listChanged = false,
    this.deliveryPhotoPath,
    this.deliveryDecidedBidIds = const {},
    this.receivedBidId,
  });

  final PendingAvailability availability;

  /// Liste complète du back, questions reportées comprises.
  final List<PendingConfirmation> items;

  /// Écran à montrer, `null` quand rien ne bloque.
  final PendingScreen? screen;
  final PendingStep step;

  /// Une réponse part : boutons désactivés, second appui ignoré.
  final bool submitting;

  /// Réponse en cours d'envoi : son bouton porte le chargeur.
  final PendingAnswer? busyAnswer;

  /// Dernier échec d'une réponse, affiché dans la fenêtre.
  final AppException? error;

  /// La liste a changé entre-temps (réponse périmée, colis disparu).
  final bool listChanged;

  /// Photo de la livraison prise sur l'écran 6, pas encore envoyée.
  final String? deliveryPhotoPath;

  /// Colis dont la déclaration de livraison a été refusée en 409
  /// `delivery-dispute-decided` pendant la session : « J'ai livré » n'y est
  /// plus proposé. Vidé à la déconnexion.
  final Set<String> deliveryDecidedBidIds;

  /// Colis dont l'expéditeur vient de confirmer la réception (écran 7,
  /// « Reçu ») : la fenêtre ouvre la file des avis placée sur lui une fois
  /// toutes les confirmations traitées, puis l'oublie
  /// (`PendingRatingPromptConsumed`). Vidé à la déconnexion.
  final String? receivedBidId;

  /// La fenêtre recouvre l'app.
  bool get blocking => screen != null || step is PendingPhotos;

  PendingConfirmationState copyWith({
    PendingAvailability? availability,
    List<PendingConfirmation>? items,
    PendingScreen? Function()? screen,
    PendingStep? step,
    bool? submitting,
    PendingAnswer? Function()? busyAnswer,
    AppException? Function()? error,
    bool? listChanged,
    String? Function()? deliveryPhotoPath,
    Set<String>? deliveryDecidedBidIds,
    String? Function()? receivedBidId,
  }) => PendingConfirmationState(
    availability: availability ?? this.availability,
    items: items ?? this.items,
    screen: screen != null ? screen() : this.screen,
    step: step ?? this.step,
    submitting: submitting ?? this.submitting,
    busyAnswer: busyAnswer != null ? busyAnswer() : this.busyAnswer,
    error: error != null ? error() : this.error,
    listChanged: listChanged ?? this.listChanged,
    deliveryPhotoPath: deliveryPhotoPath != null
        ? deliveryPhotoPath()
        : this.deliveryPhotoPath,
    deliveryDecidedBidIds: deliveryDecidedBidIds ?? this.deliveryDecidedBidIds,
    receivedBidId: receivedBidId != null ? receivedBidId() : this.receivedBidId,
  );

  @override
  List<Object?> get props => [
    availability,
    items,
    screen,
    step,
    submitting,
    busyAnswer,
    error,
    listChanged,
    deliveryPhotoPath,
    deliveryDecidedBidIds,
    receivedBidId,
  ];
}
