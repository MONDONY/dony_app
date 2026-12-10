import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';

/// Ce qui déclenche une relecture de la liste.
enum PendingRefreshTrigger { launch, resume, push, action }

/// Réponse donnée dans la fenêtre (table des réponses du plan).
enum PendingAnswer {
  handedOver('handed_over'),
  notYet('not_yet'),
  received('received'),
  notReceived('not_received'),
  certifyAll('certify_all'),
  acknowledge('acknowledge'),
  withdraw('withdraw'),
  contest('contest'),
  delivered('delivered'),
  returned('returned');

  const PendingAnswer(this.analytics);

  /// Nom pour l'analytics.
  final String analytics;
}

/// Sorties toujours offertes par la fenêtre.
enum PendingExit { conversation, messages, support }

sealed class PendingConfirmationEvent {
  const PendingConfirmationEvent();
}

/// Session ouverte (`AuthAuthenticated`) : première lecture.
final class PendingConfirmationsSessionStarted
    extends PendingConfirmationEvent {
  const PendingConfirmationsSessionStarted();
}

/// Déconnexion ou changement de compte : tout est oublié.
final class PendingConfirmationsResetRequested
    extends PendingConfirmationEvent {
  const PendingConfirmationsResetRequested();
}

/// Relecture de la liste (reprise, push, après une réponse).
final class PendingConfirmationsRefreshRequested
    extends PendingConfirmationEvent {
  const PendingConfirmationsRefreshRequested(this.trigger);

  final PendingRefreshTrigger trigger;
}

/// Étape interne de la fenêtre (liste, « Reçu », « Pas reçu »…).
final class PendingStepRequested extends PendingConfirmationEvent {
  const PendingStepRequested(this.step);

  final PendingStep step;
}

/// Réponse de l'utilisateur. [declarationId] désigne la ligne quand l'écran
/// en montre plusieurs.
final class PendingAnswerSubmitted extends PendingConfirmationEvent {
  const PendingAnswerSubmitted(this.answer, {this.declarationId});

  final PendingAnswer answer;
  final String? declarationId;
}

/// Prise de vue : photo d'une remise confirmée ([declarationId]), ou photo
/// de la livraison de l'écran 6 (sans identifiant).
final class PendingPhotoRequested extends PendingConfirmationEvent {
  const PendingPhotoRequested({this.declarationId});

  final String? declarationId;
}

/// Photo de la livraison retirée (écran 6).
final class PendingDeliveryPhotoRemoved extends PendingConfirmationEvent {
  const PendingDeliveryPhotoRemoved();
}

/// « Terminer », « Passer » ou « Passer sans photo » de l'écran des photos.
final class PendingPhotosFinished extends PendingConfirmationEvent {
  const PendingPhotosFinished();
}

/// Le back a refusé la déclaration de livraison de [bidId] (409
/// `delivery-dispute-decided`) : l'équipe a déjà tranché un litige sur cette
/// livraison. Retenu pour la session, « J'ai livré » n'est plus proposé.
final class PendingDeliveryDecidedNoted extends PendingConfirmationEvent {
  const PendingDeliveryDecidedNoted(this.bidId);

  final String bidId;
}

/// Sortie touchée (conversation, messages, support) : mesure seulement.
final class PendingExitTapped extends PendingConfirmationEvent {
  const PendingExitTapped(this.exit);

  final PendingExit exit;
}

/// La file des avis a été ouverte (ou écartée) pour le colis retenu après
/// « Reçu » : la fenêtre l'oublie.
final class PendingRatingPromptConsumed extends PendingConfirmationEvent {
  const PendingRatingPromptConsumed();
}
