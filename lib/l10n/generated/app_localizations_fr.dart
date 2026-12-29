// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Fermer';

  @override
  String get settingsLanguageTitle => 'Langue';

  @override
  String get settingsLanguagePhone => 'Langue du téléphone';

  @override
  String get errorMobileMoneyDisabledTitle => 'Mobile money indisponible';

  @override
  String get errorMobileMoneyDisabledMessage =>
      'Le paiement mobile money n\'est pas ouvert pour le moment. Choisissez un autre moyen de paiement.';

  @override
  String get errorMobileMoneyPhoneRequiredTitle => 'Numéro manquant';

  @override
  String get errorMobileMoneyPhoneRequiredMessage =>
      'Indiquez le numéro mobile money à utiliser pour continuer.';

  @override
  String get errorMobileMoneyAccountUnsupportedTitle =>
      'Numéro non pris en charge';

  @override
  String get errorMobileMoneyAccountUnsupportedMessage =>
      'Votre numéro n\'est pas rattaché à un opérateur mobile money compatible, ou sa devise ne correspond pas à votre zone.';

  @override
  String get errorMobileMoneyAccountRequiredTitle =>
      'Compte de versement requis';

  @override
  String get errorMobileMoneyAccountRequiredMessage =>
      'Activez votre versement mobile money avant d\'accepter cette offre.';

  @override
  String get errorMobileMoneyAccountWrongNetworkTitle =>
      'Numéro d\'un autre opérateur';

  @override
  String get errorMobileMoneyAccountWrongNetworkMessage =>
      'Ce numéro appartient à un autre opérateur. Choisissez l\'opérateur de ce numéro.';

  @override
  String get errorMobileMoneyAccountExistsTitle => 'Compte déjà enregistré';

  @override
  String get errorMobileMoneyAccountExistsMessage =>
      'Vous avez déjà un compte chez cet opérateur dans ce pays. Changez son numéro plutôt que d\'en ajouter un autre.';

  @override
  String get errorMobileMoneyAccountNotFoundTitle => 'Compte introuvable';

  @override
  String get errorMobileMoneyAccountNotFoundMessage =>
      'Ce compte de versement n\'existe plus. Revenez à la liste de vos comptes.';

  @override
  String get errorMobileMoneyCurrencyMismatchTitle => 'Devise différente';

  @override
  String get errorMobileMoneyCurrencyMismatchMessage =>
      'Votre compte de versement mobile money n\'est pas dans la devise de ce trajet.';

  @override
  String get errorMobileMoneyNotAvailableTitle => 'Mobile money non proposé';

  @override
  String get errorMobileMoneyNotAvailableMessage =>
      'Ce voyageur n\'accepte pas le paiement mobile money.';

  @override
  String get errorMobileMoneyPayerUnsupportedTitle =>
      'Numéro non pris en charge';

  @override
  String get errorMobileMoneyPayerUnsupportedMessage =>
      'Vérifiez le numéro qui doit payer, ou essayez avec un autre numéro.';

  @override
  String get errorMobileMoneyInvalidPhoneTitle => 'Numéro non reconnu';

  @override
  String get errorMobileMoneyInvalidPhoneMessage =>
      'Ce numéro n\'est reconnu par aucun opérateur mobile money. Vérifiez-le et réessayez.';

  @override
  String get errorMobileMoneyDepositRejectedTitle => 'Paiement refusé';

  @override
  String get errorMobileMoneyDepositRejectedMessage =>
      'L\'opérateur a refusé la demande de paiement. Réessayez, éventuellement avec un autre numéro.';

  @override
  String get errorMobileMoneyPaymentExpiredTitle => 'Délai dépassé';

  @override
  String get errorMobileMoneyPaymentExpiredMessage =>
      'Le délai de paiement est passé. Refaites une offre au voyageur.';

  @override
  String get errorMobileMoneyPaymentNotPendingTitle => 'Paiement déjà traité';

  @override
  String get errorMobileMoneyPaymentNotPendingMessage =>
      'Ce paiement n\'est plus en attente.';

  @override
  String get errorMobileMoneyOperationInProgressTitle => 'Opération en cours';

  @override
  String get errorMobileMoneyOperationInProgressMessage =>
      'Une opération mobile money est déjà en cours pour cet envoi. Patientez quelques instants.';

  @override
  String get errorMobileMoneyProviderUnavailableTitle => 'Service indisponible';

  @override
  String get errorMobileMoneyProviderUnavailableMessage =>
      'Le service mobile money ne répond pas. Réessayez dans quelques minutes.';

  @override
  String get errorInvalidPaymentMethodTitle => 'Moyen de paiement invalide';

  @override
  String get errorInvalidPaymentMethodMessage =>
      'Ce moyen de paiement n\'est pas reconnu. Mettez l\'application à jour.';

  @override
  String get errorRequestBudgetOutOfBoundsTitle => 'Prix trop élevé';

  @override
  String get errorRequestBudgetOutOfBoundsMessage =>
      'Ce prix dépasse le plafond autorisé pour cette devise. Réduisez le montant puis réessayez.';

  @override
  String get errorRequestAlreadyAcceptedTitle => 'Ce colis est parti';

  @override
  String get errorRequestAlreadyAcceptedMessage =>
      'Un autre voyageur a réglé les frais de service avant vous, ce colis ne peut plus vous revenir.';

  @override
  String get errorTripNoParcelDepartedTitle => 'Aucun colis récupéré';

  @override
  String get errorTripNoParcelDepartedMessage =>
      'Scannez le départ d\'au moins un colis avant de marquer votre trajet arrivé.';

  @override
  String get errorDepartRequiredTitle => 'Scannez d\'abord le départ';

  @override
  String get errorDepartRequiredMessage =>
      'Le départ doit être scanné quand vous récupérez le colis, avant le transit.';

  @override
  String get errorParcelRefusalLockedTitle => 'Le trajet est parti';

  @override
  String get errorParcelRefusalLockedMessage =>
      'Vous ne pouvez plus refuser ce colis une fois le trajet parti.';

  @override
  String get errorThreadNotAwaitingCommissionTitle => 'Ce colis est parti';

  @override
  String get errorThreadNotAwaitingCommissionMessage =>
      'Cette offre n\'attend plus de règlement, elle a été conclue autrement ou le délai est écoulé.';

  @override
  String get errorUnauthorizedTitle => 'Session expirée';

  @override
  String get errorUnauthorizedMessage => 'Reconnectez-vous pour continuer.';

  @override
  String get errorReauthRequiredTitle => 'Reconnexion requise';

  @override
  String get errorReauthRequiredMessage =>
      'Pour votre sécurité, identifiez-vous à nouveau pour cette action.';

  @override
  String get errorForbiddenTitle => 'Action non autorisée';

  @override
  String get errorForbiddenMessage =>
      'Vous n\'avez pas les droits nécessaires pour cette action.';

  @override
  String get errorAccessDeniedTitle => 'Accès refusé';

  @override
  String get errorAccessDeniedMessage =>
      'Vous ne pouvez pas accéder à cette ressource.';

  @override
  String get errorAccountBannedTitle => 'Compte suspendu';

  @override
  String get errorAccountBannedMessage =>
      'Votre compte a été suspendu. Contactez le support pour plus d\'informations.';

  @override
  String get errorAccountReactivationDeniedTitle => 'Compte fermé';

  @override
  String get errorAccountReactivationDeniedMessage =>
      'Ce compte a été supprimé ou suspendu et ne peut pas être réactivé. Contactez le support si vous pensez qu\'il s\'agit d\'une erreur.';

  @override
  String get errorAuthTokenUnavailableTitle => 'Authentification impossible';

  @override
  String get errorAuthTokenUnavailableMessage =>
      'Impossible de vérifier votre identité. Réessayez dans un instant.';

  @override
  String get errorAuthGenericErrorTitle => 'Connexion impossible';

  @override
  String get errorAuthGenericErrorMessage =>
      'Une erreur est survenue pendant la connexion. Réessayez.';

  @override
  String get errorPhoneOtpInvalidTitle => 'Code incorrect';

  @override
  String get errorPhoneOtpInvalidMessage =>
      'Le code de vérification saisi est incorrect.';

  @override
  String get errorPhoneOtpExpiredTitle => 'Code expiré';

  @override
  String get errorPhoneOtpExpiredMessage =>
      'Ce code a expiré. Demandez un nouveau code.';

  @override
  String get errorPhoneOtpAttemptsExceededTitle => 'Trop de tentatives';

  @override
  String get errorPhoneOtpAttemptsExceededMessage =>
      'Trop de tentatives. Réessayez dans quelques minutes.';

  @override
  String get errorPhoneOtpRateLimitTitle => 'Trop de demandes';

  @override
  String get errorPhoneOtpRateLimitMessage =>
      'Trop de codes envoyés. Réessayez dans quelques minutes.';

  @override
  String get errorPhoneAlreadySetTitle => 'Numéro déjà défini';

  @override
  String get errorPhoneAlreadySetMessage =>
      'Un numéro est déjà associé à ce compte.';

  @override
  String get errorPhoneAlreadyExistsTitle => 'Numéro déjà utilisé';

  @override
  String get errorPhoneAlreadyExistsMessage =>
      'Ce numéro a déjà son propre compte Yadony. Connectez-vous avec ce numéro, ou contactez le support pour regrouper vos comptes.';

  @override
  String get errorPhonePendingDeletionTitle => 'Compte en cours de suppression';

  @override
  String get errorPhonePendingDeletionMessage =>
      'Ce numéro appartient à un compte en cours de suppression. Connectez-vous avec ce numéro pour annuler la suppression.';

  @override
  String get contactPhoneConflictSupportSubject =>
      'Numéro déjà utilisé par un autre compte';

  @override
  String contactPhoneConflictSupportMessage(String phone) {
    return 'Bonjour, je veux ajouter le numéro $phone à mon compte, mais il est déjà associé à un autre compte Yadony. Pouvez-vous m\'aider à regrouper mes comptes ?';
  }

  @override
  String get contactEmailChangeSupportSubject =>
      'Changer l\'adresse e-mail de mon compte';

  @override
  String contactEmailChangeSupportMessage(String email) {
    return 'Bonjour, je souhaite remplacer l\'adresse e-mail de mon compte ($email) par une nouvelle adresse.';
  }

  @override
  String get errorSmsOtpDisabledTitle => 'SMS indisponible';

  @override
  String get errorSmsOtpDisabledMessage =>
      'La connexion par SMS n\'est pas disponible pour ce numéro. Connectez-vous avec votre adresse e-mail, Google ou Apple.';

  @override
  String get errorInvalidPhoneNumberTitle => 'Numéro injoignable';

  @override
  String get errorInvalidPhoneNumberMessage =>
      'Ce numéro ne peut pas recevoir de SMS. Vérifiez l\'indicatif et le nombre de chiffres, puis réessayez.';

  @override
  String get errorAnnouncementNotFoundTitle => 'Trajet introuvable';

  @override
  String get errorAnnouncementNotFoundMessage =>
      'Ce trajet n\'existe plus ou a été retiré.';

  @override
  String get errorCurrencyMismatchTitle => 'Devise différente';

  @override
  String get errorCurrencyMismatchMessage =>
      'Ce trajet n\'est plus disponible dans votre devise. Changez de pays dans Réglages pour le voir.';

  @override
  String get errorCountryRequiredTitle => 'Pays manquant';

  @override
  String get errorCountryRequiredMessage =>
      'Renseignez votre pays dans Réglages, rubrique Préférences, avant de créer votre compte de paiement. Il détermine votre devise et ne pourra plus être modifié ensuite.';

  @override
  String get errorCountryLockedTitle => 'Pays de résidence verrouillé';

  @override
  String get errorCountryLockedMessage =>
      'Impossible de modifier votre pays de résidence : vos paiements par carte sont déjà activés dans ce pays. Contactez le support pour le faire modifier.';

  @override
  String get errorCountryUnsupportedTitle => 'Pays non desservi';

  @override
  String get errorCountryUnsupportedMessage =>
      'Yadony ne dessert pas encore ce pays. Choisissez-en un autre.';

  @override
  String get errorDeletionImpossibleTitle => 'Suppression impossible';

  @override
  String get errorDeletionImpossibleMessage =>
      'Ce trajet a des colis. Annulez d\'abord les colis, puis le voyage.';

  @override
  String get errorTripHasParcelsTitle => 'Annulation impossible';

  @override
  String get errorTripHasParcelsMessage =>
      'Ce trajet a des colis. Annulez d\'abord les colis, puis le voyage.';

  @override
  String get errorDepositPaidNoRefundTitle => 'Annulation impossible';

  @override
  String get errorDepositPaidNoRefundMessage =>
      'Cette annulation n\'est pas possible pour ce colis.';

  @override
  String get errorProLimitReachedTitle => 'Limite mensuelle atteinte';

  @override
  String get errorProLimitReachedMessage =>
      'Vous avez atteint votre limite d\'annonces ce mois-ci. Passez en PRO pour publier sans limite.';

  @override
  String get errorDraftLimitReachedTitle => 'Limite de brouillons atteinte';

  @override
  String get errorDraftLimitReachedMessage =>
      'Passez en PRO pour créer davantage de brouillons.';

  @override
  String get errorBudgetBelowCommissionMinimumTitle => 'Prix trop faible';

  @override
  String get errorBudgetBelowCommissionMinimumMessage =>
      'Ce montant ne couvre pas les frais de service de Yadony.';

  @override
  String get errorNotADraftTitle => 'Déjà publié';

  @override
  String get errorNotADraftMessage => 'Ce trajet n\'est pas un brouillon.';

  @override
  String get errorPublishingSuspendedTitle => 'Publication suspendue';

  @override
  String get errorPublishingSuspendedMessage =>
      'La publication est suspendue sur votre compte. Contactez le support.';

  @override
  String get errorKycNotVerifiedTitle => 'Identité non vérifiée';

  @override
  String get errorKycNotVerifiedMessage =>
      'Vérifiez votre identité avant de publier un trajet.';

  @override
  String get errorDepartureDatePassedTitle => 'Date de départ passée';

  @override
  String get errorDepartureDatePassedMessage =>
      'Modifiez la date de départ avant de publier ce trajet.';

  @override
  String get errorBidNotFoundTitle => 'Demande introuvable';

  @override
  String get errorBidNotFoundMessage => 'Cette demande n\'existe plus.';

  @override
  String get errorContactKycRequiredTitle => 'Profil vérifié requis';

  @override
  String get errorContactKycRequiredMessage =>
      'Cette personne n\'accepte que les profils vérifiés. Vérifiez votre identité pour lui envoyer une offre.';

  @override
  String get errorBidBelowMinPriceTitle => 'Prix trop bas';

  @override
  String errorBidBelowMinPriceMessage(String price) {
    return 'Ce voyageur n\'accepte pas moins de $price/kg';
  }

  @override
  String get errorBidBelowMinPriceFallbackMessage =>
      'Ce voyageur n\'accepte pas un prix au kilo aussi bas. Proposez un prix plus élevé.';

  @override
  String get errorBidNotAcceptedTitle => 'Étape impossible pour ce colis';

  @override
  String get errorBidNotAcceptedMessage =>
      'Ce colis n\'est pas à une étape qui permet cette action. Son statut a peut-être changé entre-temps (trajet marqué arrivé, colis livré ou annulé).';

  @override
  String get errorBidNotDeliveredTitle => 'Colis non livré';

  @override
  String get errorBidNotDeliveredMessage =>
      'Cette action nécessite que le colis ait été livré.';

  @override
  String get errorCallInProgressTitle => 'Appel déjà en cours';

  @override
  String get errorCallInProgressMessage =>
      'Un appel est déjà en cours dans cette conversation.';

  @override
  String get errorCallOutOfWindowTitle => 'Appel plus disponible';

  @override
  String get errorCallOutOfWindowMessage =>
      'L\'appel est possible de l\'acceptation de la commande jusqu\'à 3 jours après la livraison.';

  @override
  String get errorCallKycRequiredTitle => 'Vérification requise';

  @override
  String get errorCallKycRequiredMessage =>
      'Seuls les comptes dont l\'identité est vérifiée peuvent appeler. Vérifiez votre identité pour appeler.';

  @override
  String get errorCallBlockedTitle => 'Appel impossible';

  @override
  String get errorCallBlockedMessage =>
      'Vous ne pouvez pas appeler cette personne.';

  @override
  String get errorCallCalleeUnavailableTitle => 'Personne injoignable';

  @override
  String get errorCallCalleeUnavailableMessage =>
      'Cette personne ne peut pas être appelée pour le moment. Écrivez-lui dans la conversation.';

  @override
  String get errorCallConversationClosedTitle => 'Conversation fermée';

  @override
  String get errorCallConversationClosedMessage =>
      'Cette conversation est fermée, l\'appel n\'est plus possible.';

  @override
  String get errorConversationCounterpartDeletedTitle =>
      'Conversation indisponible';

  @override
  String get errorConversationCounterpartDeletedMessage =>
      'Ce membre a supprimé son compte : vous ne pouvez plus lui écrire.';

  @override
  String get errorCallNotParticipantMessage =>
      'Vous ne participez pas à cette conversation.';

  @override
  String get errorCallProviderUnavailableTitle =>
      'Appel momentanément indisponible';

  @override
  String get errorCallProviderUnavailableMessage =>
      'L\'appel n\'a pas pu être lancé. Réessayez dans un instant.';

  @override
  String get errorCallsDisabledTitle => 'Appels indisponibles';

  @override
  String get errorCallsDisabledMessage =>
      'Les appels ne sont pas disponibles pour le moment.';

  @override
  String get errorInvalidBidStatusTitle => 'État du colis invalide';

  @override
  String get errorInvalidBidStatusMessage =>
      'Le statut actuel du colis ne permet pas cette action.';

  @override
  String get errorUseConfirmDeliveryTitle => 'Confirmez la livraison';

  @override
  String get errorUseConfirmDeliveryMessage =>
      'Pour finaliser, utilisez l\'écran de confirmation de livraison du destinataire.';

  @override
  String get errorQrNotReadyTitle => 'QR pas encore disponible';

  @override
  String get errorQrNotReadyMessage =>
      'Le QR sera disponible une fois que l\'expéditeur aura finalisé le paiement.';

  @override
  String get errorDepartAlreadyScannedTitle => 'Départ déjà scanné';

  @override
  String get errorDepartAlreadyScannedMessage =>
      'Le départ de ce colis est déjà enregistré. Vous pouvez passer à l\'étape suivante.';

  @override
  String get errorCodeNotGeneratedTitle => 'Code non généré';

  @override
  String get errorCodeNotGeneratedMessage =>
      'Aucun code de confirmation n\'a encore été généré pour cette livraison.';

  @override
  String get errorCodeExpiredTitle => 'Code expiré';

  @override
  String get errorCodeExpiredMessage =>
      'Ce code a expiré. Demandez à l\'expéditeur d\'en générer un nouveau.';

  @override
  String get errorTopupCodeNotFoundTitle => 'Code inconnu';

  @override
  String get errorTopupCodeNotFoundMessage =>
      'Ce code de recharge n\'existe pas. Vérifiez l\'orthographe.';

  @override
  String get errorTopupCodeExpiredTitle => 'Code expiré';

  @override
  String get errorTopupCodeExpiredMessage =>
      'Ce code de recharge n\'est plus valable.';

  @override
  String get errorTopupCodeExhaustedTitle => 'Code épuisé';

  @override
  String get errorTopupCodeExhaustedMessage =>
      'Toutes les utilisations de ce code ont déjà été prises.';

  @override
  String get errorTopupCodeAlreadyRedeemedTitle => 'Code déjà utilisé';

  @override
  String get errorTopupCodeAlreadyRedeemedMessage =>
      'Vous avez déjà utilisé ce code sur votre compte.';

  @override
  String get errorTopupCodeRevokedTitle => 'Code désactivé';

  @override
  String get errorTopupCodeRevokedMessage =>
      'Ce code de recharge a été désactivé par l\'équipe Yadony.';

  @override
  String get errorTopupCodeTooManyAttemptsTitle => 'Trop d\'essais';

  @override
  String get errorTopupCodeTooManyAttemptsMessage =>
      'Trop de codes incorrects. Réessayez dans une heure.';

  @override
  String get errorWalletRefundPendingTitle => 'Solde en cours de remboursement';

  @override
  String get errorWalletRefundPendingMessage =>
      'Une demande de remboursement est en cours sur cette devise. Réessayez quand elle sera traitée.';

  @override
  String get errorCodeIncorrectTitle => 'Code incorrect';

  @override
  String get errorCodeIncorrectMessage =>
      'Le code saisi est incorrect. Vérifiez auprès de l\'expéditeur.';

  @override
  String get errorTripNotDepartedTitle => 'Trajet pas encore parti';

  @override
  String get errorTripNotDepartedMessage =>
      'La livraison ne peut être confirmée qu\'après le départ du trajet. Réessayez après le trajet.';

  @override
  String get errorTooManyAttemptsTitle => 'Trop de tentatives';

  @override
  String get errorTooManyAttemptsMessage =>
      'Vous avez fait trop d\'essais. Patientez quelques minutes avant de réessayer.';

  @override
  String get errorTooManyRefreshesTitle => 'Limite atteinte';

  @override
  String get errorTooManyRefreshesMessage =>
      'Vous avez déjà rafraîchi le code plusieurs fois. Attendez avant de regénérer.';

  @override
  String get errorInvalidTimestampTitle => 'Horodatage invalide';

  @override
  String get errorInvalidTimestampMessage =>
      'L\'horodatage de la lecture est incohérent. Réessayez une fois en ligne.';

  @override
  String get errorInvalidWindowTitle => 'Hors créneau';

  @override
  String get errorInvalidWindowMessage =>
      'Cette action n\'est pas autorisée en dehors du créneau prévu.';

  @override
  String get errorAlreadyCancelledTitle => 'Déjà annulé';

  @override
  String get errorAlreadyCancelledMessage => 'Cet élément a déjà été annulé.';

  @override
  String get errorActiveTransactionsTitle => 'Action impossible';

  @override
  String get errorActiveTransactionsMessage =>
      'Des transactions sont en cours. Terminez-les ou annulez-les avant de continuer.';

  @override
  String get errorInvalidStatusTitle => 'État invalide';

  @override
  String get errorInvalidStatusMessage =>
      'L\'état actuel ne permet pas cette action.';

  @override
  String get errorNotPendingDeletionTitle => 'Suppression non demandée';

  @override
  String get errorNotPendingDeletionMessage =>
      'Aucune demande de suppression de compte en attente.';

  @override
  String get errorAlreadyRatedTitle => 'Déjà noté';

  @override
  String get errorAlreadyRatedMessage =>
      'Vous avez déjà laissé une note pour cette livraison.';

  @override
  String get errorRatingWindowExpiredTitle => 'Délai dépassé';

  @override
  String get errorRatingWindowExpiredMessage =>
      'La période pour noter cette livraison est expirée.';

  @override
  String get errorNegotiationCommissionChargeFailedTitle => 'Accord non validé';

  @override
  String get errorNegotiationCommissionChargeFailedMessage =>
      'Les frais de service n\'ont pas pu être prélevés au voyageur. L\'accord n\'est pas validé. Il vient d\'être invité à recharger son portefeuille, réessayez ensuite.';

  @override
  String get errorNegotiationNotAwaitingDepositTitle => 'Aucun dépôt en cours';

  @override
  String get errorNegotiationNotAwaitingDepositMessage =>
      'Ce fil n\'attend pas de paiement mobile money.';

  @override
  String get errorNegotiationDepositInFlightTitle =>
      'Paiement en cours de validation';

  @override
  String get errorNegotiationDepositInFlightMessage =>
      'Votre opérateur traite encore le paiement, patientez quelques instants.';

  @override
  String get errorNegotiationTravelerCannotReceiveMobileMoneyTitle =>
      'Mobile money indisponible';

  @override
  String get errorNegotiationTravelerCannotReceiveMobileMoneyMessage =>
      'Le voyageur ne peut pas recevoir de versement mobile money dans cette devise. Choisissez un autre moyen de paiement.';

  @override
  String get errorBidNotNegotiatedTitle => 'Rien à payer ici';

  @override
  String get errorBidNotNegotiatedMessage =>
      'Ce colis n\'est pas issu d\'une discussion de prix, il n\'y a pas de paiement à lancer depuis cet écran.';

  @override
  String get errorBidNotAwaitingPaymentTitle => 'Accord non payable';

  @override
  String get errorBidNotAwaitingPaymentMessage =>
      'Cette discussion n\'attend pas de paiement par carte. Rouvrez-la pour voir où elle en est.';

  @override
  String get errorBidNotPendingTitle => 'Demande plus disponible';

  @override
  String get errorBidNotPendingMessage =>
      'Cette demande n\'attend plus de réponse : elle a été annulée, refusée ou a expiré. Aucune commission n\'a été prélevée. Actualisez pour voir son état à jour.';

  @override
  String get errorBidAlreadyPaidTitle => 'Déjà payé';

  @override
  String get errorBidAlreadyPaidMessage =>
      'Ce colis est déjà payé. Actualisez pour voir son état à jour.';

  @override
  String get errorPaymentAlreadyCompletedTitle => 'Déjà payé';

  @override
  String get errorPaymentAlreadyCompletedMessage =>
      'Ce colis est déjà payé. Retrouvez-le dans vos envois pour suivre la suite.';

  @override
  String get errorTravelerStripeInvalidTitle => 'Voyageur non configuré';

  @override
  String get errorTravelerStripeInvalidMessage =>
      'Le voyageur n\'a pas terminé la configuration de ses paiements. Le paiement par carte est impossible pour l\'instant, contactez-le depuis la discussion.';

  @override
  String get errorPaymentMethodTravelerInsufficientFundsCashTitle =>
      'Solde insuffisant';

  @override
  String get errorPaymentMethodTravelerInsufficientFundsCashMessage =>
      'Votre portefeuille n\'a pas assez de fonds pour payer les frais de service Yadony en espèces. Rechargez-le ou ajoutez une carte.';

  @override
  String get errorPaymentMethodNoCommissionCardTitle => 'Carte requise';

  @override
  String get errorPaymentMethodNoCommissionCardMessage =>
      'Ajoutez d\'abord une carte pour les frais de service afin de payer en espèces sans solde suffisant.';

  @override
  String get errorPaymentMethodNotInAvailableSetTitle =>
      'Moyen de paiement non proposé';

  @override
  String get errorPaymentMethodNotInAvailableSetMessage =>
      'Ce moyen de paiement n\'est pas proposé pour cette offre. Choisissez-en un autre.';

  @override
  String get errorPaymentMethodMobileMoneyCapabilityRequiredTitle =>
      'Mobile money indisponible';

  @override
  String get errorPaymentMethodMobileMoneyCapabilityRequiredMessage =>
      'Le voyageur n\'a pas de compte de versement mobile money dans cette devise.';

  @override
  String get errorWalletTopupStripeErrorTitle => 'Rechargement indisponible';

  @override
  String get errorWalletTopupStripeErrorMessage =>
      'Le rechargement n\'a pas pu être préparé. Réessayez dans un instant.';

  @override
  String get errorTopupAmountOutOfRangeTitle => 'Montant hors limites';

  @override
  String get errorTopupAmountOutOfRangeMessage =>
      'Ce montant ne respecte pas les limites de recharge autorisées. Ajustez le montant puis réessayez.';

  @override
  String get errorTopupAlreadyPendingTitle => 'Recharge déjà en cours';

  @override
  String get errorTopupAlreadyPendingMessage =>
      'Une recharge est déjà en cours. Validez-la sur votre téléphone, ou attendez qu\'elle expire avant d\'en lancer une nouvelle.';

  @override
  String get errorTopupPhoneRequiredTitle => 'Numéro manquant';

  @override
  String get errorTopupPhoneRequiredMessage =>
      'Indiquez le numéro qui va payer la recharge.';

  @override
  String get errorTopupPhoneUnsupportedTitle => 'Numéro non pris en charge';

  @override
  String get errorTopupPhoneUnsupportedMessage =>
      'Ce numéro n\'est pas exploitable pour une recharge mobile money. Vérifiez-le ou essayez avec un autre numéro.';

  @override
  String get errorTopupNotFoundTitle => 'Recharge introuvable';

  @override
  String get errorTopupNotFoundMessage =>
      'Cette recharge n\'existe plus ou son lien a expiré.';

  @override
  String get errorPaymentMethodUnavailableForCurrencyTitle =>
      'Moyen de paiement indisponible';

  @override
  String get errorPaymentMethodUnavailableForCurrencyMessage =>
      'Ce moyen de paiement n\'est pas proposé dans la devise de ce trajet.';

  @override
  String get errorUnsupportedCurrencyTitle => 'Devise non prise en charge';

  @override
  String get errorUnsupportedCurrencyMessage =>
      'Cette devise n\'est pas encore disponible. Vérifiez la devise de votre compte dans les réglages.';

  @override
  String get errorContactEmailRequiredTitle => 'Adresse e-mail requise';

  @override
  String get errorContactEmailRequiredMessage =>
      'Pour créer votre compte de paiement, Stripe a besoin d\'une adresse e-mail. Ajoutez-la à votre compte, puis revenez ici.';

  @override
  String get errorAccountTokenRequiredTitle => 'Mise à jour requise';

  @override
  String get errorAccountTokenRequiredMessage =>
      'Pour activer les paiements par carte depuis votre pays, mettez Yadony à jour vers la dernière version, puis réessayez.';

  @override
  String get errorStripeAccountCreationRejectedTitle =>
      'Compte de paiement refusé';

  @override
  String get errorStripeAccountCreationRejectedMessage =>
      'Stripe n\'a pas pu créer votre compte de paiement avec les informations transmises. Vérifiez votre adresse e-mail et votre identité, puis réessayez. Si cela continue, contactez le support.';

  @override
  String get errorStripeAccountTokenFailedTitle =>
      'Connexion à Stripe impossible';

  @override
  String get errorStripeAccountTokenFailedMessage =>
      'Nous n\'avons pas pu transmettre vos informations à Stripe. Vérifiez votre connexion, puis réessayez.';

  @override
  String get errorStripeAccountRequiredTitle => 'Compte Stripe à créer';

  @override
  String get errorStripeAccountRequiredMessage =>
      'Votre compte de paiement n\'a pas encore été créé. Appuyez de nouveau sur le bouton pour lancer l\'activation.';

  @override
  String get errorStripeAccountInvalidTitle => 'Compte de paiement invalide';

  @override
  String get errorStripeAccountInvalidMessage =>
      'Votre compte de paiement n\'est plus valide. Appuyez de nouveau sur le bouton pour en créer un nouveau.';

  @override
  String get errorStripeErrorTitle => 'Paiement refusé';

  @override
  String get errorStripeErrorMessage =>
      'Le paiement n\'a pas pu être traité. Vérifiez votre carte ou réessayez dans un instant.';

  @override
  String get errorGoogleTimeoutTitle => 'Service indisponible';

  @override
  String get errorGoogleTimeoutMessage =>
      'Le service de localisation est lent à répondre. Réessayez dans quelques secondes.';

  @override
  String get errorOtpInvalidTitle => 'Code invalide';

  @override
  String get errorOtpInvalidMessage =>
      'Le code saisi est incorrect ou a déjà été utilisé. Vérifiez le code reçu par email.';

  @override
  String get errorOtpExpiredTitle => 'Code expiré';

  @override
  String get errorOtpExpiredMessage =>
      'Ce code a expiré. Revenez en arrière et demandez un nouveau code.';

  @override
  String get errorOtpAttemptsExceededTitle => 'Trop de tentatives';

  @override
  String get errorOtpAttemptsExceededMessage =>
      'Trop d\'essais incorrects. Patientez quelques minutes, un nouveau code ne débloquera pas la saisie.';

  @override
  String get errorEmailAlreadyExistsTitle => 'Email déjà utilisé';

  @override
  String get errorEmailAlreadyExistsMessage =>
      'Cette adresse email est déjà associée à un autre compte.';

  @override
  String get errorEmailAlreadySetTitle => 'Adresse déjà définie';

  @override
  String get errorEmailAlreadySetMessage =>
      'Une adresse est déjà associée à ce compte et ne peut pas être remplacée.';

  @override
  String get errorRateLimitTitle => 'Trop de codes demandés';

  @override
  String get errorRateLimitMessage =>
      'Vous avez demandé plusieurs codes coup sur coup. Attendez quelques minutes avant d\'en redemander un.';

  @override
  String get errorEmailServiceErrorTitle => 'Envoi impossible';

  @override
  String get errorEmailServiceErrorMessage =>
      'L\'email n\'a pas pu être envoyé. Vérifiez l\'adresse saisie et réessayez.';

  @override
  String get errorFirebaseErrorTitle => 'Connexion impossible';

  @override
  String get errorFirebaseErrorMessage =>
      'La connexion n\'a pas pu aboutir. Réessayez dans un instant.';

  @override
  String get errorPromoNotFoundTitle => 'Code promo introuvable';

  @override
  String get errorPromoNotFoundMessage =>
      'Ce code promo n\'existe pas. Vérifiez la saisie et réessayez. Un code parrain se saisit à l\'inscription ou dans Moi › « J\'ai un code parrain ».';

  @override
  String get errorPromoExpiredTitle => 'Code promo expiré';

  @override
  String get errorPromoExpiredMessage =>
      'Ce code promo n\'est plus valide (expiré ou pas encore actif).';

  @override
  String get errorPromoLimitReachedTitle => 'Code promo épuisé';

  @override
  String get errorPromoLimitReachedMessage =>
      'Ce code promo a atteint sa limite d\'utilisation (globale ou par utilisateur).';

  @override
  String get errorPromoNotEligibleTitle => 'Code promo non applicable';

  @override
  String get errorPromoNotEligibleMessage =>
      'Ce code promo n\'est pas disponible pour votre profil.';

  @override
  String get errorReferralCodeNotFoundTitle => 'Code introuvable';

  @override
  String get errorReferralCodeNotFoundMessage =>
      'Ce code de parrainage n\'existe pas. Vérifiez la saisie et réessayez.';

  @override
  String get errorSelfReferralTitle => 'Auto-parrainage interdit';

  @override
  String get errorSelfReferralMessage =>
      'Vous ne pouvez pas utiliser votre propre code de parrainage.';

  @override
  String get errorAlreadyReferredTitle => 'Code déjà utilisé';

  @override
  String get errorAlreadyReferredMessage =>
      'Vous avez déjà utilisé un code de parrainage.';

  @override
  String get errorReferralInvitationNotFoundTitle => 'Invitation introuvable';

  @override
  String get errorReferralInvitationNotFoundMessage =>
      'Cette invitation n\'existe plus. Actualisez la page Parrainage.';

  @override
  String get errorReferralRewardAlreadyChosenTitle => 'Récompense déjà choisie';

  @override
  String get errorReferralRewardAlreadyChosenMessage =>
      'Vous avez déjà choisi la récompense de cette invitation.';

  @override
  String get errorReferralRewardNotAvailableTitle =>
      'Récompense pas encore disponible';

  @override
  String get errorReferralRewardNotAvailableMessage =>
      'Elle se débloque quand le premier colis de votre filleul est livré.';

  @override
  String get errorReferralRewardChoiceInvalidTitle => 'Choix impossible';

  @override
  String get errorReferralRewardChoiceInvalidMessage =>
      'Cette récompense n\'est pas proposée. Choisissez une autre option.';

  @override
  String get errorPromoNotOwnerTitle => 'Code personnel';

  @override
  String get errorPromoNotOwnerMessage =>
      'Ce code est réservé au compte qui l\'a reçu en récompense de parrainage.';

  @override
  String get errorUserNotFoundTitle => 'Utilisateur introuvable';

  @override
  String get errorUserNotFoundMessage =>
      'Ce compte utilisateur n\'existe plus.';

  @override
  String get errorOfflineTitle => 'Pas de connexion';

  @override
  String get errorOfflineMessage =>
      'Vérifiez votre connexion Internet puis réessayez. Vos lectures hors-ligne seront synchronisées à la reconnexion.';

  @override
  String get errorTimeoutTitle => 'Le serveur met du temps';

  @override
  String get errorTimeoutMessage =>
      'La requête a pris trop de temps. Réessayez dans quelques secondes.';

  @override
  String get errorPhotoQuotaTitle => 'Limite de photos atteinte';

  @override
  String get errorPhotoQuotaMessage =>
      'Vous avez atteint la limite de photos pour aujourd\'hui. Réessayez demain.';

  @override
  String get errorTrackingPhotoLimitMessage =>
      'Ce colis a déjà le nombre maximum de photos de suivi.';

  @override
  String get errorFileTooLargeMessage =>
      'Image trop volumineuse (5 Mo maximum).';

  @override
  String get errorImageTooLargeTitle => 'Image refusée';

  @override
  String get errorImageTooLargeMessage => 'Image trop grande.';

  @override
  String get trackingPhotoDropped =>
      'Étape enregistrée sans photo : la photo a été refusée par le serveur.';

  @override
  String get errorRateLimitedTitle => 'Trop de requêtes';

  @override
  String get errorRateLimitedMessage =>
      'Vous avez fait trop d\'appels en peu de temps. Patientez un instant avant de réessayer.';

  @override
  String get errorServerErrorTitle => 'Erreur serveur';

  @override
  String get errorServerErrorMessage =>
      'Quelque chose s\'est mal passé de notre côté. On regarde ça, réessayez dans un instant.';

  @override
  String get errorServiceUnavailableTitle => 'Service indisponible';

  @override
  String get errorServiceUnavailableMessage =>
      'Service momentanément indisponible, réessayez dans un instant.';

  @override
  String get errorCancelledTitle => 'Action annulée';

  @override
  String get errorCancelledMessage => 'L\'action a été annulée.';

  @override
  String get errorNotFoundTitle => 'Introuvable';

  @override
  String get errorNotFoundMessage =>
      'Cette ressource est introuvable ou a été supprimée.';

  @override
  String get errorValidationTitle => 'Données invalides';

  @override
  String get errorValidationMessage =>
      'Vérifiez les informations saisies puis réessayez.';

  @override
  String get errorInvalidPriceMessage =>
      'Indiquez un prix par kg supérieur à 0, ou choisissez le tarif à la grille.';

  @override
  String get errorConflictTitle => 'Action impossible';

  @override
  String get errorConflictMessage =>
      'L\'état actuel ne permet pas cette action.';

  @override
  String get errorStorageTitle => 'Stockage indisponible';

  @override
  String get errorStorageMessage =>
      'Impossible d\'accéder au stockage local. Redémarrez l\'application.';

  @override
  String get errorNetworkTitle => 'Erreur réseau';

  @override
  String get errorNetworkMessage =>
      'Une erreur est survenue. Vérifiez votre connexion et réessayez.';

  @override
  String get errorGenericTitle => 'Une erreur est survenue';

  @override
  String get errorGenericMessage =>
      'Réessayez dans un instant. Si le problème persiste, contactez le support.';

  @override
  String get networkFallbackSessionExpired => 'Session expirée';

  @override
  String get networkFallbackAccessDenied => 'Accès refusé';

  @override
  String get networkFallbackNotFound => 'Ressource introuvable';

  @override
  String get networkFallbackConflict => 'Conflit';

  @override
  String get networkFallbackInvalidData => 'Données invalides';

  @override
  String get networkFallbackInvalidRequest => 'Requête invalide';

  @override
  String get networkFallbackTooManyAttempts => 'Trop de tentatives';

  @override
  String get networkFallbackServerError => 'Erreur serveur';

  @override
  String get networkFallbackNetworkError => 'Erreur réseau';

  @override
  String get countryNameDe => 'Allemagne';

  @override
  String get countryNameAt => 'Autriche';

  @override
  String get countryNameBe => 'Belgique';

  @override
  String get countryNameCy => 'Chypre';

  @override
  String get countryNameHr => 'Croatie';

  @override
  String get countryNameEs => 'Espagne';

  @override
  String get countryNameEe => 'Estonie';

  @override
  String get countryNameFi => 'Finlande';

  @override
  String get countryNameFr => 'France';

  @override
  String get countryNameGr => 'Grèce';

  @override
  String get countryNameIe => 'Irlande';

  @override
  String get countryNameIt => 'Italie';

  @override
  String get countryNameLv => 'Lettonie';

  @override
  String get countryNameLt => 'Lituanie';

  @override
  String get countryNameLu => 'Luxembourg';

  @override
  String get countryNameMt => 'Malte';

  @override
  String get countryNameNl => 'Pays-Bas';

  @override
  String get countryNamePt => 'Portugal';

  @override
  String get countryNameGb => 'Royaume-Uni';

  @override
  String get countryNameSk => 'Slovaquie';

  @override
  String get countryNameSi => 'Slovénie';

  @override
  String get countryNameCh => 'Suisse';

  @override
  String get countryNameCa => 'Canada';

  @override
  String get countryNameUs => 'États-Unis';

  @override
  String get countryNameBj => 'Bénin';

  @override
  String get countryNameBf => 'Burkina Faso';

  @override
  String get countryNameCi => 'Côte d\'Ivoire';

  @override
  String get countryNameGw => 'Guinée-Bissau';

  @override
  String get countryNameMl => 'Mali';

  @override
  String get countryNameNe => 'Niger';

  @override
  String get countryNameSn => 'Sénégal';

  @override
  String get countryNameTg => 'Togo';

  @override
  String get countryNameCm => 'Cameroun';

  @override
  String get countryNameCf => 'Centrafrique';

  @override
  String get countryNameCg => 'Congo';

  @override
  String get countryNameGa => 'Gabon';

  @override
  String get countryNameGq => 'Guinée équatoriale';

  @override
  String get countryNameTd => 'Tchad';

  @override
  String get countryZoneEurope => 'Europe';

  @override
  String get countryZoneNorthAmerica => 'Amérique du Nord';

  @override
  String get countryZoneWestAfrica => 'Afrique de l\'Ouest';

  @override
  String get countryZoneCentralAfrica => 'Afrique centrale';

  @override
  String get errorGuestSessionFailedTitle => 'Navigation indisponible';

  @override
  String get errorGuestSessionFailedMessage =>
      'Impossible de démarrer la navigation sans compte. Vérifiez votre connexion.';

  @override
  String get authCountrySaveError =>
      'Impossible d’enregistrer le pays. Réessayez.';

  @override
  String get authCountryChoiceSaveError =>
      'Impossible d’enregistrer ce choix. Réessayez.';

  @override
  String get authUserFallbackName => 'Utilisateur';

  @override
  String get authBiometricUnlockReason =>
      'Déverrouillez Yadony pour accéder à votre compte';

  @override
  String get authMethodIllustrationLabel =>
      'Voyageur Yadony tenant un colis sécurisé';

  @override
  String get authMethodSecureBadge => 'Sécurisé';

  @override
  String get authMethodTitle => 'Connectez-vous en toute confiance';

  @override
  String get authMethodSubtitle =>
      'Vos échanges, votre paiement et votre suivi colis sont protégés à chaque étape.';

  @override
  String get authMethodContinueWithApple => 'Continuer avec Apple';

  @override
  String get authMethodContinueWithEmail => 'Continuer avec mon email';

  @override
  String get authMethodContinueWithPhone => 'Continuer avec mon téléphone';

  @override
  String get authMethodContinueWithGoogle => 'Continuer avec Google';

  @override
  String get authMethodOr => 'OU';

  @override
  String get authMethodGuestSemantics =>
      'Parcourir sans compte. Accès limité à la recherche. Connexion requise pour publier, contacter, réserver ou payer.';

  @override
  String get authMethodBrowseWithoutAccount => 'Parcourir sans compte';

  @override
  String get authMethodGuestNotice =>
      'Accès limité : recherche uniquement. Connexion requise pour publier, contacter, réserver ou payer.';

  @override
  String get authLegalPrefix => 'J\'accepte les ';

  @override
  String get authLegalTermsLink => 'CGU';

  @override
  String get authLegalMiddle => ' et la ';

  @override
  String get authLegalPrivacyLink => 'politique de confidentialité';

  @override
  String get authLegalZeroTolerance =>
      '. Aucun contenu choquant ni comportement abusif n\'est toléré. Le contenu est supprimé et son auteur exclu.';

  @override
  String get authTermsRequired =>
      'Cochez la case pour accepter les conditions avant de continuer.';

  @override
  String get authTermsCheckboxSemantics =>
      'Accepter les CGU et la politique de confidentialité';

  @override
  String get authEmailStepLabel => 'Email';

  @override
  String get authEmailTitle => 'Votre adresse email';

  @override
  String get authEmailBody =>
      'Saisissez votre adresse email pour recevoir un code de connexion.';

  @override
  String get authEmailFootnote =>
      'On protège votre accès sans partager votre email avec les voyageurs.';

  @override
  String get authEmailHint => 'exemple@email.com';

  @override
  String get authEmailSpamHint =>
      'Vérifiez vos spams si vous ne recevez pas le code.';

  @override
  String get authEmailSendCode => 'Envoyer le code';

  @override
  String get authEmailPreferSms => 'Vous préférez le SMS ?';

  @override
  String get authPhoneDialCodeTitle => 'Indicatif pays';

  @override
  String get authPhoneStepLabel => 'Téléphone';

  @override
  String get authPhoneTitle => 'Votre numéro';

  @override
  String get authPhoneBody =>
      'On vous envoie un code à 6 chiffres par SMS pour vérifier que c’est bien vous.';

  @override
  String get authPhoneFootnote =>
      'Votre numéro sert uniquement à sécuriser votre compte et vos échanges Yadony.';

  @override
  String get authPhoneNumberLabel => 'Numéro de téléphone';

  @override
  String get authPhoneEnterNumber => 'Entrez votre numéro';

  @override
  String get authPhoneNumberTooShort => 'Numéro trop court';

  @override
  String get authPhoneGetSmsCode => 'Recevoir le code SMS';

  @override
  String get authPhoneContinueWithEmail => 'Continuer avec une adresse email';

  @override
  String get authPhoneSmsBlockedOtherMethod => 'Voir les options';

  @override
  String get authOtpEnterSixDigits => 'Entrez le code à 6 chiffres';

  @override
  String get authOtpSessionExpired => 'Session expirée, veuillez recommencer';

  @override
  String get authOtpEmailVerified => 'Email vérifié avec succès !';

  @override
  String get authOtpPhoneAdded => 'Numéro ajouté avec succès !';

  @override
  String get authOtpStepEmail => 'Code email';

  @override
  String get authOtpStepSms => 'Code SMS';

  @override
  String get authOtpEmailTitle => 'Code reçu ?';

  @override
  String get authOtpPhoneTitle => 'Entrez le code';

  @override
  String authOtpCodeSentTo(String contact) {
    return 'Code envoyé à $contact';
  }

  @override
  String authOtpCodeSentToPhone(String contact) {
    return 'Code envoyé au $contact';
  }

  @override
  String get authOtpFootnote =>
      'Le code expire rapidement pour garder votre compte Yadony protégé.';

  @override
  String authOtpResendIn(int seconds) {
    return 'Renvoyer le code ($seconds s)';
  }

  @override
  String get authOtpResend => 'Renvoyer le code';

  @override
  String get authOtpVerify => 'Vérifier';

  @override
  String get authDialCodeSearchHint => 'Rechercher un pays ou un indicatif';

  @override
  String get authDialCodeNoMatch => 'Aucun pays ne correspond';

  @override
  String get authFlowIllustrationLabel => 'Connexion sécurisée Yadony';

  @override
  String get authFlowProtectedBadge => 'Connexion protégée';

  @override
  String get authFlowSkipForNow => 'Passer pour l\'instant';

  @override
  String get profileBasicsEyebrow => 'Facultatif';

  @override
  String get profileBasicsTitle => 'Faisons connaissance';

  @override
  String get profileBasicsBody =>
      'Votre prénom est visible des autres membres. Votre pays adapte les paiements. Vous pouvez tout compléter plus tard.';

  @override
  String get profileBasicsFirstNameLabel => 'Prénom';

  @override
  String get profileBasicsLastNameLabel => 'Nom';

  @override
  String get profileBasicsCountryLabel => 'Pays de résidence';

  @override
  String get profileBasicsCountryPrefilledHint =>
      'Pays proposé d\'après votre numéro. Modifiable.';

  @override
  String get profileBasicsSaveError =>
      'Impossible d\'enregistrer pour le moment. Réessayez ou passez cette étape.';

  @override
  String get referralAutoAppliedMessage => 'Code de parrainage appliqué.';

  @override
  String get referralSignupEyebrow => 'Facultatif';

  @override
  String get referralSignupTitle => 'Un code de parrainage ?';

  @override
  String get referralSignupBody =>
      'Entrez le code de la personne qui vous a invité pour recevoir un code de bienvenue.';

  @override
  String get referralSignupFootnote =>
      'Vous pouvez passer cette étape et saisir un code plus tard depuis votre profil.';

  @override
  String get referralSignupCodeLabel => 'Code de parrainage';

  @override
  String get referralSignupCodeHint => 'Ex : JEAN0234';

  @override
  String get referralSignupApply => 'Valider le code';

  @override
  String get referralSignupSkip => 'Passer';

  @override
  String get authRequiredTitle => 'Connexion requise';

  @override
  String get authRequiredSignIn => 'Se connecter';

  @override
  String get authRequiredKeepExploring => 'Continuer à explorer';

  @override
  String get authRequiredFreeSearchTitle => 'Recherche libre';

  @override
  String get authRequiredFreeSearchBody =>
      'Vous pouvez consulter les demandes et comparer les trajets.';

  @override
  String get authRequiredProtectedTitle => 'Actions protégées';

  @override
  String get authRequiredOfferSubtitle =>
      'Connectez-vous pour proposer votre trajet en toute sécurité.';

  @override
  String get authRequiredOfferBody =>
      'La connexion protège les échanges, les propositions et le suivi du colis.';

  @override
  String get authRequiredReportSubtitle =>
      'Connectez-vous pour signaler une annonce.';

  @override
  String get authRequiredReportBody =>
      'Les signalements sont reliés à un compte pour éviter les abus et mieux protéger la communauté.';

  @override
  String get authRequiredExploreSubtitle =>
      'Connectez-vous pour utiliser cette action.';

  @override
  String get authRequiredExploreBody =>
      'Publier, contacter, réserver ou payer nécessite un compte Yadony.';

  @override
  String get authOnboardingHandoffEyebrow => 'Étape 1';

  @override
  String get authOnboardingHandoffTitle => 'Préparez votre envoi.';

  @override
  String get authOnboardingHandoffSubtitle =>
      'Indiquez la destination, le format du colis et trouvez un voyageur disponible.';

  @override
  String get authOnboardingHandoffStep1Title => 'Créer l’annonce';

  @override
  String get authOnboardingHandoffStep1Subtitle =>
      'Départ, arrivée, taille du colis.';

  @override
  String get authOnboardingHandoffStep2Title => 'Choisir un voyageur';

  @override
  String get authOnboardingHandoffStep2Subtitle =>
      'Profil, trajet et disponibilité.';

  @override
  String get authOnboardingHandoffStep3Title => 'Remettre le colis';

  @override
  String get authOnboardingHandoffStep3Subtitle =>
      'Le parcours commence au scan.';

  @override
  String get authOnboardingSecurityEyebrow => 'Sécurité';

  @override
  String get authOnboardingSecurityTitle => 'Chaque remise est encadrée.';

  @override
  String get authOnboardingSecuritySubtitle =>
      'Yadony protège les profils, le paiement et les étapes importantes du colis.';

  @override
  String get authOnboardingChipVerifiedIdentity => 'Identité vérifiée';

  @override
  String get authOnboardingChipPaymentOnHold => 'Paiement bloqué';

  @override
  String get authOnboardingChipTrackingQr => 'QR de suivi';

  @override
  String get authOnboardingChipProofOfDropOff => 'Preuve de remise';

  @override
  String get authOnboardingTrackingEyebrow => 'Temps réel';

  @override
  String get authOnboardingTrackingTitle => 'Gardez le fil du colis.';

  @override
  String get authOnboardingTrackingSubtitle =>
      'Le suivi avance à chaque étape, de la remise au voyageur jusqu’à la livraison.';

  @override
  String get authOnboardingTrackingStep1Title => 'Remis';

  @override
  String get authOnboardingTrackingStep1Subtitle =>
      'Le colis est confié au voyageur.';

  @override
  String get authOnboardingTrackingStep2Title => 'En route';

  @override
  String get authOnboardingTrackingStep2Subtitle =>
      'Le voyageur peut signaler son passage en chemin.';

  @override
  String get authOnboardingTrackingStep3Title => 'Livraison';

  @override
  String get authOnboardingTrackingStep3Subtitle =>
      'La réception confirme la fin du trajet.';

  @override
  String get authOnboardingDestinationsEyebrow => 'Destinations';

  @override
  String get authOnboardingDestinationsTitle => 'Vos colis voyagent plus loin.';

  @override
  String get authOnboardingDestinationsSubtitle =>
      'Yadony relie les pays disponibles avec des voyageurs qui font déjà le trajet.';

  @override
  String get authOnboardingDestinationsStep6Title => 'Remettre à l’arrivée';

  @override
  String get authOnboardingDestinationsStep6Subtitle =>
      'Le destinataire confirme la réception.';

  @override
  String get authOnboardingDestinationsStep7Title => 'Libérer le paiement';

  @override
  String get authOnboardingDestinationsStep7Subtitle =>
      'Le voyageur est payé après succès.';

  @override
  String get authOnboardingChipAfrica => 'Afrique';

  @override
  String get authOnboardingChipAvailableCountries => 'Pays disponibles';

  @override
  String get authOnboardingImageLabel => 'Scène d’onboarding Yadony';

  @override
  String get authOnboardingSkip => 'Passer';

  @override
  String get authOnboardingRouteDropOff => 'Remis';

  @override
  String get authOnboardingRouteDeparture => 'Départ';

  @override
  String get authOnboardingRouteTransit => 'Transit';

  @override
  String get authOnboardingRouteArrival => 'Arrivée';

  @override
  String get authOnboardingRouteDelivery => 'Livraison';

  @override
  String get authOnboardingGetStarted => 'Commencer';

  @override
  String get authOnboardingNext => 'Suivant';

  @override
  String get authOnboardingLegalPrefix => 'En continuant, vous acceptez nos ';

  @override
  String get authOnboardingLegalTermsLink => 'CGU';

  @override
  String get authOnboardingLegalMiddle => ' et notre ';

  @override
  String get authOnboardingLegalPrivacyLink => 'politique de confidentialité';

  @override
  String get authCountryTitle => 'Dans quel pays êtes-vous ?';

  @override
  String get authCountrySubtitle =>
      'Devise, trajets et disponibilité seront adaptés à votre pays.';

  @override
  String get authCountryFieldLabel => 'Pays';

  @override
  String get authCountryFieldHint => 'Ex : Sénégal, France, Canada';

  @override
  String get authCountryFieldHelper =>
      'Tapez votre pays puis choisissez une suggestion.';

  @override
  String get authCountrySaving => 'Enregistrement du pays...';

  @override
  String get authCountryDeleteDialogTitle =>
      'Supprimer définitivement le compte ?';

  @override
  String get authCountryDeleteDialogMessage =>
      'Votre compte Yadony et vos données associées seront supprimés. Cette action est irréversible.';

  @override
  String get authCountryDeleteDialogConfirm => 'Confirmer la suppression';

  @override
  String get authCountryUnavailableTitle =>
      'Yadony n’est pas encore disponible dans ce pays';

  @override
  String get authCountryUnavailableBody =>
      'Vous pouvez continuer pour envoyer des colis. Les trajets et la prise de colis resteront indisponibles depuis ce compte.';

  @override
  String get authCountryContinueAsSender =>
      'Je souhaite continuer et envoyer des colis';

  @override
  String get authCountryDeleteAccount => 'Supprimer mon compte';

  @override
  String authCountryOptionSavingLabel(String country, String currency) {
    return 'Pays sélectionné : $country, devise $currency. Enregistrement en cours.';
  }

  @override
  String authCountryOptionSelectLabel(String country, String currency) {
    return 'Sélectionner $country, devise $currency';
  }

  @override
  String get authConsentAccept => 'Accepter';

  @override
  String get authConsentTitle => 'Une dernière chose';

  @override
  String get authConsentBody =>
      'Pour améliorer Yadony, on aimerait mesurer comment l\'app est utilisée et enregistrer l\'écran de façon anonymisée. Les photos, les champs que vous remplissez et les écrans de paiement, d\'identité, de messagerie et de connexion ne sont jamais enregistrés. C\'est facultatif.';

  @override
  String get authConsentFootnote =>
      'Jamais vos paiements, votre identité ni votre numéro. Vous pouvez changer d\'avis dans Réglages.';

  @override
  String get authConsentPointScreens =>
      'Écrans visités et fonctionnalités utilisées';

  @override
  String get authConsentPointGestures =>
      'Enregistrement de l\'écran, sans photos ni champs remplis, pour repérer ce qui bloque';

  @override
  String get authConsentPointNeverPersonal =>
      'Jamais vos paiements, cartes bancaires, identité ni messages';

  @override
  String get authConsentPointChangeAnytime =>
      'Modifiable à tout moment dans Réglages';

  @override
  String get authConsentDecline => 'Non merci';

  @override
  String get consentSheetTitle => 'Aidez-nous à améliorer Yadony';

  @override
  String get consentSheetBody =>
      'Nous mesurons comment l\'app est utilisée pour corriger ce qui bloque. Aucune donnée n\'est vendue. Tant que vous n\'avez pas répondu, rien n\'est mesuré.';

  @override
  String get consentSheetDecline => 'Refuser';

  @override
  String get authLocalSwitchAccountTitle => 'Changer de compte ?';

  @override
  String get authLocalSwitchAccountMessage =>
      'Vous allez être déconnecté de ce compte. Vous devrez vous reconnecter et reconfigurer votre code PIN.';

  @override
  String get authLocalOtherAccount => 'Autre compte';

  @override
  String get authLocalEnterPin => 'Saisissez votre code PIN';

  @override
  String get authLocalLastAttempt => 'Dernière tentative avant blocage';

  @override
  String authLocalAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tentatives restantes',
      one: '$count tentative restante',
    );
    return '$_temp0';
  }

  @override
  String authLocalRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Réessayez dans $seconds secondes',
      one: 'Réessayez dans $seconds seconde',
    );
    return '$_temp0';
  }

  @override
  String get countryNameCd => 'RD Congo';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonContinue => 'Continuer';

  @override
  String get commonApply => 'Appliquer';

  @override
  String get commonClear => 'Effacer';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonConfirm => 'Confirmer';

  @override
  String get commonClearFilters => 'Effacer les filtres';

  @override
  String get parcelSizeSmall => 'Petit';

  @override
  String get parcelSizeMedium => 'Moyen';

  @override
  String get parcelSizeLarge => 'Grand';

  @override
  String get cityClearCity => 'Effacer la ville';

  @override
  String get cityChooseCity => 'Choisir une ville';

  @override
  String get cityChooseFromList => 'Choisissez une ville dans la liste';

  @override
  String get cityRecentSection => 'Récents';

  @override
  String get cityDepartureLabel => 'Départ';

  @override
  String get cityArrivalLabel => 'Arrivée';

  @override
  String get citySwapLabel => 'Interchanger départ et arrivée';

  @override
  String get shellTabActivity => 'Activités';

  @override
  String get shellTabSearch => 'Rechercher';

  @override
  String get shellTabMessages => 'Messages';

  @override
  String get shellTabProfile => 'Moi';

  @override
  String get shellOrbTracking => 'Suivi';

  @override
  String get shellPlaceholderConfirmPayment => 'Confirmer paiement';

  @override
  String get shellPlaceholderAdmin => 'Admin';

  @override
  String get shellRequestsTitle => 'Demandes';

  @override
  String get shellPrivacyPolicyTitle => 'Politique de confidentialité';

  @override
  String homeCorridorFrom(String dep) {
    return 'Départ de $dep';
  }

  @override
  String homeCorridorTo(String arr) {
    return 'Vers $arr';
  }

  @override
  String get homeCorridorAll => 'Tous les trajets';

  @override
  String get homePullToList => 'Tirer pour voir la liste';

  @override
  String homePullToTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tirer pour voir les $count voyageurs',
      one: 'Tirer pour voir le voyageur',
    );
    return '$_temp0';
  }

  @override
  String homePullToParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tirer pour voir les $count colis',
      one: 'Tirer pour voir le colis',
    );
    return '$_temp0';
  }

  @override
  String get homePullToMap => 'Tirer vers le bas pour voir la carte';

  @override
  String homeCrossParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis cherchent un voyageur',
      one: '$count colis cherche un voyageur',
    );
    return '$_temp0';
  }

  @override
  String homeCrossParcelsRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis cherchent un voyageur sur $dep → $arr',
      one: '$count colis cherche un voyageur sur $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeCrossParcelsFrom(int count, String dep) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis cherchent un voyageur au départ de $dep',
      one: '$count colis cherche un voyageur au départ de $dep',
    );
    return '$_temp0';
  }

  @override
  String homeCrossParcelsTo(int count, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis cherchent un voyageur vers $arr',
      one: '$count colis cherche un voyageur vers $arr',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs passent',
      one: '$count voyageur passe',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelersRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs passent sur $dep → $arr',
      one: '$count voyageur passe sur $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelersFrom(int count, String dep) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs passent au départ de $dep',
      one: '$count voyageur passe au départ de $dep',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelersTo(int count, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs passent vers $arr',
      one: '$count voyageur passe vers $arr',
    );
    return '$_temp0';
  }

  @override
  String homeAlertTrip(String dep, String arr) {
    return 'M\'alerter dès qu\'un trajet apparaît sur $dep → $arr';
  }

  @override
  String homeAlertParcel(String dep, String arr) {
    return 'M\'alerter dès qu\'un colis apparaît sur $dep → $arr';
  }

  @override
  String get homeLocateError => 'Impossible de vous localiser. Réessayez.';

  @override
  String get homeMaxWeightTitle => 'Poids max du colis';

  @override
  String get homeParcelSizeTitle => 'Taille du colis';

  @override
  String homeListTravelersNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs à proximité',
      one: '$count voyageur à proximité',
    );
    return '$_temp0';
  }

  @override
  String homeListTravelersRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs pour $dep → $arr',
      one: '$count voyageur pour $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeListTravelersCorridor(int count, String corridor) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs · $corridor',
      one: '$count voyageur · $corridor',
    );
    return '$_temp0';
  }

  @override
  String homeListParcelsMatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis compatibles',
      one: '$count colis compatible',
    );
    return '$_temp0';
  }

  @override
  String homeListParcelsRoute(int count, String dep, String arr) {
    return '$count colis à transporter pour $dep → $arr';
  }

  @override
  String homeListParcelsCorridor(int count, String corridor) {
    return '$count colis à transporter · $corridor';
  }

  @override
  String get homeListSubtitleNoTraveler =>
      'Personne ne propose ce trajet pour l\'instant';

  @override
  String get homeListSubtitleTravelersCanCarry =>
      'Ils peuvent emporter votre colis';

  @override
  String get homeListSubtitleActiveTripsUnknown => 'Avec vos trajets actifs';

  @override
  String homeListSubtitleActiveTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avec vos $count trajets actifs',
      one: 'Avec votre trajet actif',
    );
    return '$_temp0';
  }

  @override
  String get homeListSubtitleNoRequest =>
      'Aucune demande d\'envoi pour l\'instant';

  @override
  String get homeListSubtitleYouCanCarry =>
      'Vous pouvez les emporter sur votre trajet';

  @override
  String get homeSort => 'Trier';

  @override
  String get homeConnectionErrorTitle => 'Connexion impossible';

  @override
  String get homeRequestsLoadError =>
      'Impossible de charger les demandes. Vérifiez votre connexion puis réessayez.';

  @override
  String get homeEmptyParcelsFiltered => 'Aucun colis avec ces filtres';

  @override
  String get homeEmptyParcelsSoon => 'Aucune demande d\'envoi pour le moment';

  @override
  String get homeEmptyParcelsFilteredHint =>
      'Modifiez ou supprimez vos filtres pour voir plus de demandes.';

  @override
  String get homeEmptyParcelsSoonHint =>
      'Les demandes publiées par les expéditeurs apparaîtront ici. Revenez un peu plus tard.';

  @override
  String get homeTripsLoadError =>
      'Impossible de charger les trajets. Vérifiez votre connexion puis réessayez.';

  @override
  String get homeEmptyTravelersNearby => 'Aucun voyageur à proximité';

  @override
  String get homeEmptyTravelersFiltered => 'Aucun voyageur avec ces filtres';

  @override
  String get homeEmptyTravelersRoute => 'Aucun voyageur sur ce trajet';

  @override
  String get homeEmptyNearbyHint =>
      'Élargissez votre zone ou désactivez \"Près de moi\"';

  @override
  String get homeEmptyTravelersFilteredHint =>
      'Modifiez vos filtres pour voir plus de voyageurs.';

  @override
  String get homeEmptyTravelersRouteHint =>
      'De nouveaux trajets sont publiés chaque jour. Revenez bientôt.';

  @override
  String get homeMapButton => 'Carte';

  @override
  String get homeListButton => 'Liste';

  @override
  String get homeMapNoTripsInZoneTitle => 'Aucun trajet dans cette zone';

  @override
  String get homeMapNoTripsInZoneHint =>
      'Déplacez la carte ou affichez tous les trajets.';

  @override
  String get homeMapSeeAllTrips => 'Voir tous les trajets';

  @override
  String homeNearMeWiden(int km) {
    return 'Élargir à $km km';
  }

  @override
  String get homeNearMeDisable => 'Désactiver « Près de moi »';

  @override
  String homeNearMeChip(int km) {
    return 'Près de moi · $km km';
  }

  @override
  String get homeMapSummaryClose => 'Fermer l\'aperçu du trajet';

  @override
  String homeRadiusKm(int km) {
    return 'Rayon · $km km';
  }

  @override
  String get homeDepartureDateTitle => 'Date de départ';

  @override
  String get commonDateToday => 'Aujourd\'hui';

  @override
  String get commonDateThisWeek => 'Cette semaine';

  @override
  String get commonDateThisMonthLong => 'Ce mois-ci';

  @override
  String get homeChoosePeriod => 'Choisir une période';

  @override
  String get homeMinRatingTitle => 'Note minimum';

  @override
  String get homeRatingOnlyFive => '★ 5.0 uniquement';

  @override
  String homeRatingAndUp(String rating) {
    return '★ $rating et plus';
  }

  @override
  String get homeWeightCapacityTitle => 'Capacité kilo';

  @override
  String homeWeightSliderMaxOpen(int kg) {
    return '$kg kg et +';
  }

  @override
  String homeFilterChipsCapacityRange(int min, int max) {
    return '$min à $max kg';
  }

  @override
  String get homeMaxPriceTitle => 'Prix maximum';

  @override
  String get homeAnyPrice => 'Tous les prix';

  @override
  String get homeComposerTitleTrips => 'Filtrer les trajets';

  @override
  String get homeComposerTitleParcels => 'Filtrer les colis';

  @override
  String get homeComposerClearAll => 'Tout effacer';

  @override
  String get homeComposerMoreFilters => 'Plus de filtres';

  @override
  String get homeComposerMoreFiltersHint =>
      'Type de contenu, transport, note, escales, paiement';

  @override
  String get homeComposerSectionWhen => 'Quand';

  @override
  String get homeComposerSectionAroundMe => 'Autour de moi';

  @override
  String get homeComposerSearch => 'Rechercher';

  @override
  String homeComposerSearchWithCount(int count) {
    return 'Rechercher ($count)';
  }

  @override
  String get homeComposerSectionWeightPrice => 'Poids et prix';

  @override
  String get homeComposerSectionContents => 'Mon colis contient';

  @override
  String get homeComposerContentHint => 'Rechercher un type de contenu…';

  @override
  String get homeComposerSectionQuickFilters => 'Filtres rapides';

  @override
  String get homeComposerMinRating => 'Note ≥ 4.5';

  @override
  String get homeComposerWeekend => 'Week-end';

  @override
  String get homeComposerVerifiedIdentity => 'Identité vérifiée';

  @override
  String get homeComposerSectionUrgency => 'Urgence du départ';

  @override
  String get homeComposerUrgencyHint =>
      'Filtrer les trajets selon leur proximité de départ';

  @override
  String get homeComposerSectionMaxWeight => 'Poids maximal';

  @override
  String get homeComposerSectionParcelSize => 'Taille du colis';

  @override
  String get homeComposerForMyTrips => 'Pour mes trajets';

  @override
  String get homeComposerAlertTip =>
      'Astuce, vous pouvez être prévenu des nouveaux colis compatibles depuis Réglages, Notifications.';

  @override
  String get homeComposerAroundMe => 'Autour de moi';

  @override
  String get homeComposerLocating => 'Localisation en cours…';

  @override
  String get commonDateThisMonth => 'Ce mois';

  @override
  String get homeModeSelectorSending => 'J\'envoie';

  @override
  String get homeModeSelectorTraveling => 'Je voyage';

  @override
  String homeModeSelectorTravelersAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs disponibles',
      one: '$count voyageur disponible',
    );
    return '$_temp0';
  }

  @override
  String get homeModeSelectorTravelersSubtitle => 'Voyageurs disponibles';

  @override
  String homeModeSelectorParcelsToCarry(int count) {
    return '$count colis à transporter';
  }

  @override
  String get homeModeSelectorParcelsSubtitle => 'Colis à transporter';

  @override
  String get homeFilterChipsDate => 'Date';

  @override
  String get homeFilterChipsAnyDate => 'Toutes dates';

  @override
  String get homeFilterChipsRating => 'Note';

  @override
  String get homeFilterChipsWeight => 'Kilos';

  @override
  String get homeFilterChipsPrice => 'Prix';

  @override
  String get homeFilterChipsSize => 'Taille';

  @override
  String get homeFilterChipsUrgent => '🔥 Urgent';

  @override
  String get homeFilterChipsSuitcase23 => '🧳 Valise 23 kg';

  @override
  String get homeFilterFieldsPeriod => 'Période';

  @override
  String get homeFilterFieldsMaxPrice => 'Prix max';

  @override
  String get homeFilterFieldsAll => 'Tous';

  @override
  String get homeFilterFieldsChoose => 'Choisir';

  @override
  String get homeFilterFieldsMinWeight => 'Poids min';

  @override
  String get homeFilterFieldsMinWeightTitle => 'Poids minimum du trajet';

  @override
  String get homeFilterFieldsTransportMode => 'Mode de transport';

  @override
  String get homeMapOpenPrice => 'Libre';

  @override
  String get homeMapRequests => 'Demandes';

  @override
  String get homeMapNoRequestsNearby => 'Aucune demande dans ce rayon';

  @override
  String get homeMapNoRequestsYet => 'Aucune demande pour le moment';

  @override
  String get homeMapEmptyNearbyHint =>
      'Élargissez votre zone ou désactivez “Près de moi”';

  @override
  String get homeMapEmptyHint =>
      'Revenez dans un instant, de nouvelles demandes sont publiées chaque jour';

  @override
  String get homeNoActiveTripTitle => 'Aucun trajet actif';

  @override
  String get homeNoActiveTripBody =>
      'Ce filtre ne montre que les colis compatibles avec vos trajets à venir. Publiez un trajet pour vous en servir.';

  @override
  String get homeNoActiveTripPublish => 'Publier un trajet';

  @override
  String get homeFilterFieldsTransport => 'Transport';

  @override
  String get homeFilterFieldsDate => 'Date';

  @override
  String get homeNearMeTitle => 'Près de moi';

  @override
  String get homeNearMeConfirm => 'Activer le filtre';

  @override
  String get homeNearMeExplanation =>
      'On garde uniquement les annonces dont le point de remise est dans ce rayon autour de vous.';

  @override
  String get homeLocationPermissionOpenSettings => 'Ouvrir les réglages';

  @override
  String get homeLocationPermissionServiceOffTitle => 'Localisation désactivée';

  @override
  String get homeLocationPermissionDeniedTitle => 'Accès à la position refusé';

  @override
  String get homeLocationPermissionServiceOffBody =>
      'Activez la localisation de votre téléphone pour voir ce qui est près de vous.';

  @override
  String get homeLocationPermissionDeniedBody =>
      'Autorisez l\'accès à votre position dans les réglages pour utiliser « Près de moi » et vous situer sur la carte.';

  @override
  String get shellTermsTitle => 'CGU';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonBack => 'Retour';

  @override
  String get commonSend => 'Envoyer';

  @override
  String get commonShare => 'Partager';

  @override
  String get commonCopy => 'Copier';

  @override
  String get commonSeeAll => 'Voir tout';

  @override
  String commonDateAtTime(String date, String time) {
    return '$date à $time';
  }

  @override
  String commonListPair(String first, String second) {
    return '$first et $second';
  }

  @override
  String commonListLast(String head, String last) {
    return '$head et $last';
  }

  @override
  String get tripKgFree => 'Kg libre';

  @override
  String get tripFixedPrice => 'Prix ferme';

  @override
  String get tripTravelerFallbackName => 'Voyageur';

  @override
  String get tripTransportPlane => 'Avion';

  @override
  String get tripTransportCar => 'Voiture';

  @override
  String get tripTransportTrain => 'Train';

  @override
  String get tripTransportBus => 'Bus';

  @override
  String get tripTransportBoat => 'Bateau';

  @override
  String get tripTransportOther => 'Autre';

  @override
  String get tripUrgencyVeryUrgent => '< 3j';

  @override
  String get tripUrgencyUrgent => '3–7j';

  @override
  String get tripUrgencySoon => '7–14j';

  @override
  String get tripUrgencyLater => '14j+';

  @override
  String get tripCapacitySuitcase23 => '1 valise 23 kg';

  @override
  String get tripCapacitySuitcase32 => '1 valise 32 kg';

  @override
  String get tripCapacityCustom => 'Personnalisé';

  @override
  String get tripPublishTitle => 'Publier un trajet';

  @override
  String get tripPublishEditTitle => 'Modifier le trajet';

  @override
  String get tripPublishDedicatedTitle => 'Créer le trajet pour cette demande';

  @override
  String get tripPublishSubmitDedicated => 'Confirmer le trajet';

  @override
  String get tripPublishPreviewButton => 'Aperçu';

  @override
  String get tripPublishFieldDepartureCityRequired =>
      'Ville de départ obligatoire';

  @override
  String get tripPublishFieldArrivalCityRequired =>
      'Ville d\'arrivée obligatoire';

  @override
  String get tripPublishFieldDepartureDateRequired =>
      'Date de départ obligatoire';

  @override
  String get tripPublishFieldDepartureTimeRequired =>
      'Heure de départ obligatoire';

  @override
  String get tripPublishFieldTransportModeRequired =>
      'Mode de transport obligatoire';

  @override
  String get tripPublishFieldHandoverDeadlineRequired =>
      'Date limite de dépôt obligatoire';

  @override
  String get tripPublishFieldPickupAddressRequired =>
      'Lieu de remise du colis obligatoire';

  @override
  String get tripPublishFieldDeliveryAddressRequired =>
      'Lieu de récupération obligatoire';

  @override
  String get tripPublishHandoverDeadlineInvalid =>
      'La date limite doit précéder le départ.';

  @override
  String get tripPublishHandoverDeadlineBeforeDeparture =>
      'La date limite de dépôt doit précéder le départ';

  @override
  String get tripPublishOfferSentWithTrip =>
      'Offre envoyée avec le trajet associé.';

  @override
  String get tripPublishTripLinked =>
      'Trajet lié. L\'expéditeur peut désormais payer.';

  @override
  String get tripPublishSuccessTitleEdit => 'Trajet modifié !';

  @override
  String get tripPublishSuccessTitleCreate => 'Trajet publié !';

  @override
  String tripPublishSuccessSubtitle(String departureCity, String arrivalCity) {
    return 'Votre trajet $departureCity → $arrivalCity est en ligne.';
  }

  @override
  String get tripPublishSuccessCta => 'Voir mon trajet';

  @override
  String get tripPublishSuccessParcelsCta => 'Voir les colis pour ce trajet';

  @override
  String get tripPublishSuccessShareCta => 'Partager mon affiche';

  @override
  String get tripPublishMonthlyLimitTitle => 'Limite mensuelle atteinte';

  @override
  String get tripPublishDraftLimitTitle => 'Limite de brouillons atteinte';

  @override
  String tripPublishTemplateAppliedMessage(String label) {
    return 'Modèle « $label » appliqué';
  }

  @override
  String get tripPublishDropoffSectionLabel => 'Dépôt des colis';

  @override
  String get tripPublishHandoverDeadlineLabel => 'Date limite de dépôt';

  @override
  String get tripPublishHandoverDeadlineSubtitle =>
      'Jusqu\'à quand les expéditeurs peuvent vous remettre leurs colis';

  @override
  String get tripPublishHandoverDeadlineChoose => 'Choisir';

  @override
  String get tripPublishLockedBannerTitle => 'Trajet dédié à la demande';

  @override
  String get tripPublishLockedBannerSubtitle =>
      'Trajet, capacité et prix sont verrouillés. La date doit rester dans la fenêtre de tolérance de l\'expéditeur.';

  @override
  String get tripPublishFieldLockedCorridorMessage =>
      'Les villes de ce trajet ne peuvent plus être modifiées.';

  @override
  String get tripPublishFieldLockedDateMessage =>
      'La date de départ de ce trajet ne peut plus être modifiée.';

  @override
  String get requestPublishIntroTitle => 'Publier un colis';

  @override
  String get firstStepsDoneLabel => 'Inscription terminée';

  @override
  String get firstStepsTitle => 'Par quoi voulez-vous commencer ?';

  @override
  String get firstStepsSubtitle =>
      'Votre choix personnalise l\'accueil. Vous pourrez en changer à tout moment.';

  @override
  String get firstStepsLater => 'Plus tard, aller à l\'accueil';

  @override
  String get firstStepsSendTitle => 'Envoyer un colis';

  @override
  String get firstStepsSendSubtitle => 'Trouvez un voyageur sur votre trajet.';

  @override
  String get firstStepsTravelTitle => 'Voyager avec des colis';

  @override
  String get firstStepsTravelSubtitle =>
      'Publiez votre trajet et vendez vos kilos libres.';

  @override
  String get firstStepsBrowseTitle => 'Je regarde d\'abord';

  @override
  String get firstStepsLaterShort => 'Plus tard';

  @override
  String get firstStepsIdentityNote =>
      'Votre identité n\'est vérifiée qu\'au moment d\'envoyer un colis ou de publier un trajet.';

  @override
  String get tripPublishIntroVerifiedTextTrip =>
      'Identité vérifiée. Vous pouvez publier votre trajet en toute sécurité.';

  @override
  String get requestPublishIntroVerifiedText =>
      'Identité vérifiée. Vous pouvez publier votre demande d\'envoi en toute sécurité.';

  @override
  String get tripPublishIntroEngagementsTitleTrip =>
      'Vos engagements de voyageur';

  @override
  String get requestPublishIntroEngagementsTitle =>
      'Vos engagements d\'expéditeur';

  @override
  String get tripPublishPricePerKgSectionLabel => 'Prix par kg';

  @override
  String get tripPublishNegotiableToggleTitle =>
      'J\'accepte les propositions de prix';

  @override
  String get tripPublishNegotiableToggleSubtitle =>
      'Les expéditeurs pourront vous proposer un montant, vous restez libre de refuser';

  @override
  String get tripPublishPaymentMethodsSectionLabel =>
      'Modes de paiement acceptés';

  @override
  String get tripPublishCardPaymentTitle => 'Carte bancaire (Stripe)';

  @override
  String get tripPublishCardPaymentSubtitle => 'Paiement sécurisé par défaut';

  @override
  String get tripPublishCashLabel => 'Espèces';

  @override
  String get tripPublishCashLockedSubtitle =>
      'Toujours accepté sur ce trajet. Frais de service avancés sur votre solde Yadony quand vous acceptez le colis, remboursés par l\'expéditeur dans le paiement en espèces';

  @override
  String get tripPublishCashLockedExplanation =>
      'Sans paiement par carte sur ce trajet, les espèces restent toujours acceptées : c\'est le mode qui permet aux expéditeurs de réserver.';

  @override
  String get tripPublishCardActiveExplanation =>
      'Le paiement par carte est activé sur ce trajet : les expéditeurs pourront payer par carte, l\'argent est séquestré jusqu\'à la livraison.';

  @override
  String get tripPublishCardCheckingSubtitle =>
      'Vérification de votre compte de paiement…';

  @override
  String get tripPublishCashSubtitle =>
      'Frais de service avancés sur votre solde Yadony quand vous acceptez le colis, remboursés par l\'expéditeur dans le paiement en espèces';

  @override
  String get tripPublishAcceptedContentSectionLabel => 'Ce que j\'accepte';

  @override
  String get tripPublishRefusedContentSectionLabel => 'Ce que je refuse';

  @override
  String get tripPublishRefusedContentHint =>
      'Ex: Liquides, Denrées périssables…';

  @override
  String get tripPublishNoteToSendersSectionLabel => 'Note aux expéditeurs';

  @override
  String get tripPublishNoteToSendersHint =>
      'Ex: Je préfère les colis bien emballés. Contactez-moi avant le départ.';

  @override
  String get tripPublishCashOnlyBannerNoConnect =>
      'Le paiement par carte dépend du pays de résidence indiqué dans votre profil, et non du pays où vous vous trouvez. Stripe ne le couvre pas encore : vos trajets sont publiés en espèces, et en mobile money pour les trajets en XOF ou XAF.';

  @override
  String tripPublishCashOnlyBannerNoConnectCountry(String country) {
    return 'Le paiement par carte dépend du pays de résidence indiqué dans votre profil ($country), et non du pays où vous vous trouvez. Stripe ne le couvre pas encore : vos trajets sont publiés en espèces, et en mobile money pour les trajets en XOF ou XAF.';
  }

  @override
  String get tripPublishActivateCardPaymentsCta =>
      'Activer les paiements par carte';

  @override
  String get tripPublishCardNotConfiguredSubtitle =>
      'Non configuré, activez pour proposer le paiement sécurisé';

  @override
  String get tripPublishMobileMoneyIneligibleSubtitle =>
      'Disponible pour les trajets en XOF ou XAF';

  @override
  String get tripPublishMobileMoneyInactiveSubtitle =>
      'Non configuré, activez-le pour l\'accepter';

  @override
  String get tripPublishCardUnavailableSubtitle => 'Indisponible sur ce trajet';

  @override
  String get tripPublishCardConnectInactiveNotice =>
      'Stripe Connect n\'est pas activé : le paiement par carte n\'est donc pas disponible sur vos trajets.';

  @override
  String tripPublishCardCurrencyUnavailableNotice(String currency) {
    return 'Le paiement par carte n\'est pas proposé pour les trajets en $currency.';
  }

  @override
  String get tripPublishMobileMoneyInactiveNotice =>
      'Le mobile money n\'est pas activé : vous ne pouvez pas encore l\'accepter sur ce trajet.';

  @override
  String tripPublishMobileMoneyCurrencyNotice(
    String accountCurrency,
    String tripCurrency,
  ) {
    return 'Votre mobile money reçoit des $accountCurrency. Ce trajet est en $tripCurrency : publiez-le en $accountCurrency pour accepter le mobile money.';
  }

  @override
  String tripPublishMobileMoneyCurrencyNoticeGeneric(String tripCurrency) {
    return 'Votre mobile money reçoit des francs CFA. Ce trajet est en $tripCurrency : publiez-le en XOF ou XAF pour accepter le mobile money.';
  }

  @override
  String tripPublishSwitchCurrencyCta(String currency) {
    return 'Publier en $currency';
  }

  @override
  String get tripPublishActivateMobileMoneyCta => 'Activer le mobile money';

  @override
  String get tripPublishLockedPriceNoteTitle => 'Prix fixé par la négociation';

  @override
  String get tripPublishLockedPriceNoteSubtitle =>
      'Le montant de ce colis a été convenu avec l\'expéditeur, non modifiable ici.';

  @override
  String get tripPublishAgreedPriceLabel => 'Prix total convenu';

  @override
  String get tripPublishGridPreviewLabel => 'Vos prix par article';

  @override
  String tripPublishGridPreviewConvertedNote(String currency) {
    return 'Converti depuis $currency au taux du jour';
  }

  @override
  String get tripPublishCorridorConfirmedBadge => 'Confirmé';

  @override
  String get tripPublishRouteSectionLabel => 'Trajet';

  @override
  String get tripPublishDepartureCityLabel => 'Ville de départ';

  @override
  String get tripPublishArrivalCityLabel => 'Ville d\'arrivée';

  @override
  String get tripPublishDepartureTimeLabel => 'Heure de départ';

  @override
  String get tripPublishArrivalTimeOptionalLabel =>
      'Heure d\'arrivée (optionnel)';

  @override
  String get tripPublishClearArrivalTimeTooltip =>
      'Effacer l\'heure d\'arrivée';

  @override
  String get tripPublishDepartureDateLabel => 'Date de départ';

  @override
  String get tripPublishUrgentDepartureWarning =>
      '🔥 Départ proche · ce trajet sera signalé urgent';

  @override
  String get tripPublishCapacityAvailableLabel => 'Capacité disponible';

  @override
  String tripPublishSuitcaseCount(int count, int kg) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count valises de $kg kg',
      one: '$count valise de $kg kg',
    );
    return '$_temp0';
  }

  @override
  String tripPublishYouOfferKg(int kg) {
    return 'Vous offrez $kg kg';
  }

  @override
  String get tripPublishDecreaseQuantityTooltip => 'Diminuer la quantité';

  @override
  String get tripPublishIncreaseQuantityTooltip => 'Augmenter la quantité';

  @override
  String get tripPublishUnlimitedCapacityTitle => 'Capacité illimitée';

  @override
  String get tripPublishUnlimitedCapacitySubtitle =>
      'Vendu au kilo · l\'expéditeur choisit son poids';

  @override
  String get tripPublishCapacityKgFieldLabel => 'Capacité (kg)';

  @override
  String get tripPublishCapacityKgFieldHint =>
      'Indiquez la capacité totale que vous offrez';

  @override
  String tripPublishCurrencySemanticsLabel(
    String currencyName,
    String currencyCode,
  ) {
    return 'Devise de publication : $currencyName, $currencyCode. Les utilisateurs dans une autre devise voient un prix converti. Le paiement reste dans cette devise. Bouton, modifier la devise.';
  }

  @override
  String tripPublishCurrencyBannerTitle(
    String currencyName,
    String currencyCode,
  ) {
    return 'Publié en $currencyName ($currencyCode)';
  }

  @override
  String get tripPublishCurrencyBannerSubtitle =>
      'Les utilisateurs dans une autre devise voient un prix converti. Le paiement reste dans cette devise.';

  @override
  String get tripPublishCurrencyChangeCta => 'Changer';

  @override
  String get tripPublishPlacesCapacityStepLabel => 'Lieux & capacité';

  @override
  String get tripPublishPriceConditionsStepLabel => 'Prix & conditions';

  @override
  String get tripPublishHandoverLocationsLabel => 'Lieux de remise';

  @override
  String get tripPublishHandoverLocationsSubtitle =>
      'Précisez l\'endroit exact de remise et récupération';

  @override
  String get tripPublishLockedCapacityNote => 'Capacité fixée par la demande';

  @override
  String addressGpsPosition(String lat, String lng) {
    return 'Position GPS ($lat, $lng)';
  }

  @override
  String get addressGpsDisabledTitle => 'GPS désactivé';

  @override
  String get addressLocationDeniedTitle => 'Localisation refusée';

  @override
  String get addressLocationDeniedForeverTitle =>
      'Localisation définitivement refusée';

  @override
  String get addressGpsDisabledMessage =>
      'Activez la géolocalisation dans vos paramètres système.';

  @override
  String get addressLocationDeniedMessage =>
      'Activez la localisation dans vos paramètres pour utiliser cette fonctionnalité.';

  @override
  String get addressOpenSettingsButton => 'Ouvrir les paramètres';

  @override
  String get addressPositionUnavailableTitle => 'Position indisponible';

  @override
  String get addressPositionUnavailableMessage =>
      'Impossible de récupérer votre position pour le moment. Réessayez.';

  @override
  String get addressReverseGeocodeFailedTitle => 'Adresse introuvable';

  @override
  String get addressReverseGeocodeFailedMessage =>
      'Impossible de convertir votre position en adresse. Réessayez.';

  @override
  String get addressSelectFailedMessage =>
      'Impossible de sélectionner cette adresse. Réessayez.';

  @override
  String get addressSearchHint => 'Rechercher une adresse…';

  @override
  String get addressConfirmButton => 'Confirmer cette adresse';

  @override
  String get addressOfflineTitle => 'Connexion requise';

  @override
  String get addressOfflineSubtitle =>
      'Vérifiez votre connexion pour rechercher une adresse.';

  @override
  String get addressSearchErrorTitle => 'Erreur';

  @override
  String get addressSearchErrorSubtitle =>
      'Impossible de rechercher une adresse. Réessayez.';

  @override
  String get addressNoResultsTitle => 'Aucun résultat';

  @override
  String get addressNoResultsSubtitle =>
      'Essayez « Utiliser ma position actuelle ».';

  @override
  String get addressUseCurrentLocation => 'Utiliser ma position actuelle';

  @override
  String get addressRecentSearchesHeader => 'Recherches récentes';

  @override
  String get addressSavedAddressesHeader => 'Mes adresses enregistrées';

  @override
  String get addressAddNewTitle => 'Ajouter une adresse';

  @override
  String get addressAddNewSubtitle => 'Enregistrer pour la prochaine fois';

  @override
  String get addressDefaultBadge => 'Par défaut';

  @override
  String get addressPickupSheetTitle => '📦  Adresse de remise';

  @override
  String get addressDeliverySheetTitle => '🗺️  Adresse de livraison';

  @override
  String get addressFieldRequiredError => 'Adresse obligatoire';

  @override
  String get addressFieldSearchHint => 'Tapez pour rechercher une adresse…';

  @override
  String get addressFieldNoResultsHint =>
      'Aucun résultat, essayez \"Ma position actuelle\"';

  @override
  String get addressOfflineInlineMessage =>
      'Connexion requise pour la recherche d\'adresse';

  @override
  String get addressSelectorDropoffLabel => 'Choisir une adresse de remise';

  @override
  String get addressSelectorDropoffSubtitle =>
      'Où vous récupérez les colis des expéditeurs';

  @override
  String get addressSelectorDeliveryLabel => 'Choisir une adresse de livraison';

  @override
  String get addressSelectorDeliverySubtitle =>
      'Où vous déposez les colis à destination';

  @override
  String get tripPosterTimePattern => 'HH\'h\'mm';

  @override
  String get tripPosterHandoverLabel => 'Remise';

  @override
  String get tripPosterPickupLabel => 'Récupération';

  @override
  String tripPosterFromPrice(String price) {
    return 'dès $price';
  }

  @override
  String get tripPosterUnitPerItem => 'l\'article';

  @override
  String get tripPosterPriceUnavailable => 'Prix indisponible';

  @override
  String tripPosterPricePerKg(String price) {
    return '$price le kilo';
  }

  @override
  String tripPosterPriceFromItem(String price) {
    return 'dès $price l\'article';
  }

  @override
  String get tripPosterTitle => 'Mon affiche';

  @override
  String get posterTitleShared => 'Affiche';

  @override
  String get tripPosterNotFoundTitle => 'Trajet introuvable';

  @override
  String get tripPosterNotFoundDescription =>
      'Impossible de charger ce trajet pour le moment.';

  @override
  String tripPosterCaptionCorridor(String departure, String arrival) {
    return '$departure vers $arrival';
  }

  @override
  String tripPosterCaptionDeparture(String day) {
    return 'Départ le $day';
  }

  @override
  String tripPosterCaptionDeadline(String deadline) {
    return 'Dernier dépôt le $deadline';
  }

  @override
  String tripPosterCaptionHandover(String address) {
    return 'Remise : $address';
  }

  @override
  String tripPosterCaptionPickup(String address) {
    return 'Récupération : $address';
  }

  @override
  String get tripPosterCaptionCta => 'Réservez vos kilos ici :';

  @override
  String get tripPosterCaptionFooter =>
      'Paiement sécurisé, suivi du colis, voyageur vérifié.';

  @override
  String tripPosterShareSubject(String departure, String arrival) {
    return 'Trajet $departure vers $arrival';
  }

  @override
  String get tripPosterShareError => 'Impossible de partager l\'affiche';

  @override
  String get tripPosterSaveError => 'Impossible d\'enregistrer l\'affiche';

  @override
  String get tripPosterSaveSuccess => 'Affiche enregistrée dans votre galerie';

  @override
  String get gallerySaveAccessDenied =>
      'Autorisez Yadony à ajouter des photos dans Réglages, puis réessayez.';

  @override
  String get gallerySaveOpenSettings => 'Ouvrir les Réglages';

  @override
  String get gallerySaveNotEnoughSpace =>
      'Espace insuffisant sur le téléphone pour enregistrer l\'image.';

  @override
  String get tripPosterCaptionCopied => 'Légende copiée';

  @override
  String get tripPosterLinkCopiedMessage => 'Lien copié';

  @override
  String get tripPosterInstructions =>
      'Postez cette affiche comme d\'habitude, puis collez la légende dans le texte de votre publication. Le lien y devient cliquable, ce qui n\'est pas le cas d\'une adresse écrite sur l\'image.';

  @override
  String get tripPosterShareButton => 'Partager l\'affiche';

  @override
  String get tripFooterAddExternalParcel => 'Ajouter un colis';

  @override
  String get tripMenuAddExternalParcelSubtitle => 'Colis confié en main propre';

  @override
  String get tripPosterCopyCaptionButton => 'Copier la légende';

  @override
  String get tripPosterCopyLinkButton => 'Copier le lien';

  @override
  String get tripPosterSaveButton => 'Enregistrer dans la galerie';

  @override
  String get tripPosterGroupButton => 'Publier dans le groupe Yadony';

  @override
  String get tripPosterGroupSheetTitle => 'Votre publication est prête';

  @override
  String get tripPosterGroupStepCaption => 'Légende et lien copiés';

  @override
  String get tripPosterGroupStepImage =>
      'Affiche enregistrée dans votre galerie';

  @override
  String get tripPosterGroupStepPaste =>
      'Dans le groupe, créez une publication : collez la légende, puis ajoutez l\'affiche depuis votre galerie.';

  @override
  String get tripPosterGroupOpenButton => 'Ouvrir le groupe';

  @override
  String get tripPosterGroupError =>
      'Impossible de préparer la publication. Réessayez.';

  @override
  String get errorAnnouncementUpdateBlockedTitle => 'Modification impossible';

  @override
  String get errorAnnouncementUpdateBlockedMessage =>
      'Des colis sont déjà acceptés pour ce trajet';

  @override
  String get tripTemplateListTitle => 'Mes modèles de trajet';

  @override
  String get tripTemplateNewLabel => 'Nouveau modèle';

  @override
  String get tripTemplateLoadErrorTitle => 'Erreur de chargement';

  @override
  String get tripTemplateLoadErrorFallback => 'Une erreur est survenue.';

  @override
  String get tripTemplateEmptyTitle => 'Aucun modèle';

  @override
  String get tripTemplateEmptyDescription =>
      'Créez des modèles de trajet réutilisables pour publier vos annonces en quelques secondes.';

  @override
  String get tripTemplateCreateAction => 'Créer un modèle';

  @override
  String get tripTemplateGridPriceLabel => 'prix par article';

  @override
  String get tripTemplateDeleteDialogTitle => 'Supprimer le modèle';

  @override
  String tripTemplateDeleteDialogMessage(String label) {
    return 'Êtes-vous sûr de vouloir supprimer \"$label\" ? Cette action est irréversible.';
  }

  @override
  String get tripTemplateScheduleRecurrenceAction => 'Programmer la récurrence';

  @override
  String get tripTemplateNameSectionLabel => 'Nom du modèle';

  @override
  String get tripTemplateNameFieldLabel => 'Nom';

  @override
  String get tripTemplateNameFieldHint => 'Ex : Mon Paris → Dakar';

  @override
  String get tripTemplateTripSectionLabel => 'Trajet';

  @override
  String get tripTemplateScheduleSectionLabel => 'Horaires';

  @override
  String get tripTemplateDepartureTimeFieldLabel => 'Heure de départ';

  @override
  String get tripTemplateDepartureShortLabel => 'Départ';

  @override
  String get tripTemplateArrivalTimeFieldLabel => 'Heure d\'arrivée';

  @override
  String get tripTemplateArrivalShortLabel => 'Arrivée';

  @override
  String get tripTemplateHandoverDeadlineSectionLabel => 'Délai de remise';

  @override
  String get tripTemplateHandoverDeadlineHint =>
      'Au plus tard combien de jours avant le départ le colis doit être remis ?';

  @override
  String get tripTemplateHandoverNone => 'Aucun';

  @override
  String get tripTemplateHandoverSameDay => 'Le jour même';

  @override
  String tripTemplateHandoverDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours avant',
      one: '$count jour avant',
    );
    return '$_temp0';
  }

  @override
  String tripTemplateOptionalSuffix(String label) {
    return '$label (optionnel)';
  }

  @override
  String tripTemplateClearFieldSemantic(String label) {
    return 'Effacer $label';
  }

  @override
  String get tripTemplateEditTitle => 'Modifier le modèle';

  @override
  String get tripTemplateSaveButton => 'Enregistrer le modèle';

  @override
  String get tripTemplateUpdatedMessage => 'Modèle mis à jour';

  @override
  String get tripTemplateSavedMessage => 'Modèle enregistré';

  @override
  String get tripTemplateRecurrenceActivatedMessage =>
      'Récurrence activée. Vos trajets seront publiés automatiquement.';

  @override
  String get tripTemplateRecurrenceTitle => 'Trajet récurrent';

  @override
  String get tripTemplateActivateRecurrenceButton => 'Activer la récurrence';

  @override
  String get tripTemplateNoPricePerKgWarning =>
      'Ce modèle n\'a pas de prix au kilo';

  @override
  String get tripTemplateRepeatDaysSectionLabel => 'Jours de répétition';

  @override
  String get tripTemplateRecurrenceDepartureTimeSectionLabel =>
      'Heure de départ';

  @override
  String get tripTemplateOptionalTimeHint => 'Optionnel : choisir une heure';

  @override
  String get tripTemplateClearTimeSemantic => 'Effacer l\'heure de départ';

  @override
  String get tripTemplateLocationsSectionLabel => 'Lieux';

  @override
  String get tripTemplatePickupFieldLabel => 'Lieu de remise du colis *';

  @override
  String get tripTemplateDeliveryFieldLabel => 'Lieu de récupération *';

  @override
  String get tripTemplateActiveLabel => 'Récurrence active';

  @override
  String get tripTemplateActiveDescription =>
      'Publie automatiquement les trajets à venir';

  @override
  String get contentCategoryDocuments => 'Documents & administratif';

  @override
  String get contentCategoryDryFood => 'Alimentation sèche';

  @override
  String get contentCategoryFreshFood => 'Produits frais / périssables';

  @override
  String get contentCategoryCosmetics => 'Cosmétiques & parfums';

  @override
  String get contentCategoryClothing => 'Vêtements & tissus';

  @override
  String get contentCategoryShoes => 'Chaussures';

  @override
  String get contentCategoryTraditionalMedicine => 'Médicaments traditionnels';

  @override
  String get contentCategoryElectronics => 'Téléphone & électronique';

  @override
  String get contentCategoryBooks => 'Livres';

  @override
  String get contentCategoryGifts => 'Cadeaux & jouets';

  @override
  String get contentCategoryOther => 'Autre';

  @override
  String contentCategoryAdd(String label) {
    return 'Ajouter « $label »';
  }

  @override
  String get contentCategoryRemove => 'Retirer cette catégorie';

  @override
  String get paymentMethodCard => 'Carte';

  @override
  String get paymentMethodCash => 'Espèces';

  @override
  String get paymentMethodMobileMoney => 'Mobile money';

  @override
  String requestThreadYouReceive(String amount) {
    return 'Vous recevez $amount';
  }

  @override
  String requestThreadYouPay(String amount) {
    return 'Vous payez $amount';
  }

  @override
  String requestWeightRange(String min, String max) {
    return 'Entre $min et $max kg';
  }

  @override
  String get requestSenderFallbackName => 'Utilisateur Yadony';

  @override
  String get requestBudgetRequired => 'Indiquez un budget pour continuer';

  @override
  String requestTimeJustNow(String verb) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'créée à l\'instant',
      'other': 'publiée à l\'instant',
    });
    return '$_temp0';
  }

  @override
  String requestTimeMinutesAgo(String verb, int minutes) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'créée il y a $minutes min',
      'other': 'publiée il y a $minutes min',
    });
    return '$_temp0';
  }

  @override
  String requestTimeHoursAgo(String verb, int hours) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'créée il y a $hours h',
      'other': 'publiée il y a $hours h',
    });
    return '$_temp0';
  }

  @override
  String requestTimeYesterday(String verb, String time) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'créée hier, $time',
      'other': 'publiée hier, $time',
    });
    return '$_temp0';
  }

  @override
  String requestTimeOn(String verb, String date) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'créée le $date',
      'other': 'publiée le $date',
    });
    return '$_temp0';
  }

  @override
  String get contentCategoryHintDefault => 'Ajouter un type de contenu…';

  @override
  String get requestCreateEditWarningTitle => 'Modifier votre demande ?';

  @override
  String get requestCreateEditWarningMessage =>
      'Des voyageurs négocient actuellement cette demande. La modifier annulera toutes les offres en cours. Ils devront vous reproposer un trajet.';

  @override
  String get requestCreateEditWarningConfirm => 'Modifier quand même';

  @override
  String get requestCreateStepTitleEdit => 'Modifier la demande';

  @override
  String get requestCreateStepTitleTrip => 'Le trajet';

  @override
  String get requestCreateStepTitlePackage => 'Le colis';

  @override
  String get requestCreateStepTitleBudget => 'Le prix';

  @override
  String get requestCreateDraftSavedTitle => 'Brouillon enregistré !';

  @override
  String get requestCreateEditedTitle => 'Demande modifiée !';

  @override
  String get requestCreatePublishedTitle => 'Demande publiée !';

  @override
  String get requestCreateDraftSavedSubtitle =>
      'Vous pourrez la publier quand vous le souhaitez.';

  @override
  String get requestCreateEditedSubtitle => 'Vos modifications sont en ligne.';

  @override
  String get requestCreatePublishedSubtitle =>
      'Les voyageurs sont notifiés. Vous recevrez des offres très vite.';

  @override
  String get requestCreateViewDraftCta => 'Voir mon brouillon';

  @override
  String get requestCreateViewRequestCta => 'Voir ma demande';

  @override
  String get requestCreateGenericError => 'Erreur lors de la création';

  @override
  String get requestCreateDraftLimitTitle => 'Limite de brouillons atteinte';

  @override
  String get requestCreateCguPrefix => 'En publiant, vous acceptez les ';

  @override
  String get requestCreateCguLink => 'CGU';

  @override
  String get requestCreatePublishingLabel => 'Publication…';

  @override
  String get requestCreatePreviewButton => 'Aperçu';

  @override
  String get requestCreateDepartureRequired => 'Ville de départ obligatoire';

  @override
  String get requestCreateArrivalRequired => 'Ville d\'arrivée obligatoire';

  @override
  String get requestCreateArrivalSameAsDeparture =>
      'Choisissez une ville différente du départ';

  @override
  String get requestCreateDateOptionalLabel => 'Date (facultatif)';

  @override
  String get requestCreateNoDateHint =>
      'Sans date, tous les voyageurs du trajet peuvent proposer. La demande reste visible 60 jours.';

  @override
  String get requestCreateClearDate => 'Effacer la date';

  @override
  String get requestDateFlexible => 'Date flexible';

  @override
  String get requestCreateToleranceExactHint =>
      'Seuls les voyageurs partant exactement ce jour-là pourront répondre.';

  @override
  String requestCreateToleranceRangeHint(String from, String to) {
    return 'Les voyageurs partant du $from au $to pourront répondre.';
  }

  @override
  String get requestCreateAirplaneOnlyMode => 'seul mode disponible';

  @override
  String get requestCreateTrajetSectionLabel => 'Trajet';

  @override
  String get requestCreateTrajetQuestion => 'D\'où vers où ?';

  @override
  String get requestCreateDateFieldLabel => 'Date';

  @override
  String get requestCreateToleranceFieldLabel => 'Souplesse';

  @override
  String get requestCreateUrgentDateHint =>
      '🔥 Date proche, cette demande sera signalée urgente';

  @override
  String requestCreateToleranceShort(int count) {
    return '± $count j';
  }

  @override
  String get requestCreateDateExact => 'Date exacte';

  @override
  String requestCreateDateFlex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '± $count jours',
      one: '± $count jour',
    );
    return '$_temp0';
  }

  @override
  String requestCreateMaxCategories(int max) {
    return 'Maximum $max catégories';
  }

  @override
  String get requestCreateCategoryRequired =>
      'Choisissez au moins une catégorie';

  @override
  String get requestCreateAutrePrecisionTitle =>
      'Précisez le contenu (optionnel)';

  @override
  String get requestCreateAutrePrecisionSubtitle =>
      'Ça aide le voyageur à savoir ce qu\'il transporte.';

  @override
  String get requestCreateAutrePrecisionValidate => 'Valider';

  @override
  String get requestCreateAutrePrecisionHint => 'Ex. Instruments de musique';

  @override
  String get requestCreateStep2Title => 'Décrivez votre colis';

  @override
  String get requestCreateStep2Subtitle =>
      'Ces infos aident les voyageurs à savoir s\'ils peuvent transporter votre envoi.';

  @override
  String get requestCreateWeightLabel => 'Poids approximatif';

  @override
  String get requestCreateContentLabel => 'Contenu';

  @override
  String get requestCreateContentHint =>
      'Tapez pour chercher, ou écrivez votre propre catégorie.';

  @override
  String get requestCreateDescriptionLabel => 'Description (optionnel)';

  @override
  String get requestCreateDescriptionHint =>
      'Précisions utiles : fragile, contenu exact, instructions de remise…';

  @override
  String get requestCreateWeightInvalid => 'Valeur invalide';

  @override
  String get requestCreateBudgetSubtitle =>
      'Vérifiez votre demande, puis indiquez le prix à montrer aux voyageurs.';

  @override
  String get requestCreatePriceModeLabel => 'Comment fixer le prix ?';

  @override
  String get requestCreatePriceModeOpenTitle => 'J\'ouvre aux offres';

  @override
  String get requestCreatePriceModeOpenSubtitle =>
      'Les voyageurs proposent leur prix';

  @override
  String get requestCreatePriceModeFixedTitle => 'Je fixe mon prix';

  @override
  String get requestCreatePriceModeFixedSubtitle => 'Un montant ferme';

  @override
  String get requestCreateCurrencyLabel => 'Devise';

  @override
  String get requestCreateBudgetLabelNegotiable => 'Prix total de votre envoi';

  @override
  String get requestCreateBudgetLabelFixed => 'Prix de votre colis';

  @override
  String get requestCreateBudgetHintNegotiable =>
      'Pour tout votre colis, pas par kilo ni par article.';

  @override
  String get requestCreateBudgetHintFixed =>
      'Les voyageurs verront ce montant et pourront l\'accepter tel quel.';

  @override
  String get requestCreatePromoLabel => 'Code promo (optionnel)';

  @override
  String get requestCreatePromoHint => 'Ex: WELCOME10';

  @override
  String get requestCreatePromoAppliedFallback => 'Code appliqué';

  @override
  String get requestCreatePaymentAcceptedLabel => 'Paiement accepté';

  @override
  String get requestCreatePaymentHint =>
      'Choisissez comment vous paierez le voyageur.';

  @override
  String get requestCreateMobileMoneyAccountRequired =>
      'Pour accepter le mobile money, configurez d\'abord votre compte mobile money. Sinon, décochez Mobile money pour publier.';

  @override
  String get requestCreateMobileMoneyAccountCta =>
      'Configurer mon compte mobile money';

  @override
  String get requestCreateKeepOnePaymentMethod =>
      'Gardez au moins un mode de paiement.';

  @override
  String get requestCreatePublishInfoBanner =>
      'Une fois publiée, les voyageurs sur ce trajet sont prévenus. Vous recevrez une notification à la première offre.';

  @override
  String get requestCreatePriceSectionLabel => 'Prix';

  @override
  String get requestCreatePriceBasisTotal => 'Prix total';

  @override
  String get requestCreatePriceBasisPerKilo => 'Prix au kilo';

  @override
  String get requestCreatePriceBasisPerKiloNeedsWeight =>
      'Indiquez d\'abord le poids du colis pour fixer un prix au kilo.';

  @override
  String requestCreatePriceUnitTotal(String symbol) {
    return '$symbol au total';
  }

  @override
  String requestCreatePriceUnitPerKilo(String symbol) {
    return '$symbol / kg';
  }

  @override
  String get requestCreatePerKiloInputHint => 'Ex. 5,00';

  @override
  String requestCreatePerKiloComputed(
    String weight,
    String perKilo,
    String total,
  ) {
    return '$weight × $perKilo = $total au total';
  }

  @override
  String get requestCreateShipmentPriceLabel => 'Prix de l\'envoi';

  @override
  String get requestCreateCurrencyLockedTag => 'non modifiable';

  @override
  String requestCreateShipmentPriceWithCalc(String weight, String perKilo) {
    return 'Prix de l\'envoi ($weight × $perKilo)';
  }

  @override
  String get currencySelectorTitleRequest => 'Devise de la demande';

  @override
  String get currencySelectorValidate => 'Valider';

  @override
  String get currencySelectorRowCard => 'Carte · Espèces';

  @override
  String get currencySelectorRowMobileMoney => 'Mobile money · Espèces';

  @override
  String get currencySelectorRowCash => 'Espèces uniquement';

  @override
  String get requestCreateBudgetInputHint => 'Ex. 40,00';

  @override
  String get requestCreateBudgetEmpty => 'Indiquez un prix';

  @override
  String requestCreateBudgetRange(String min, String max) {
    return 'Entre $min et $max.';
  }

  @override
  String get requestCreateCommissionLabel => 'Frais de service';

  @override
  String get requestCreatePromoBoostLabel =>
      'Grâce au code promo, le voyageur touche';

  @override
  String get requestCreateTravelerReceivesLabel => 'Le voyageur touchera';

  @override
  String get requestCreatePromoDiscountLabel => 'Réduction du code promo';

  @override
  String get requestCreateYouPayLabel => 'Vous paierez';

  @override
  String get requestBudgetBelowServiceFee =>
      'Ce prix est trop bas pour couvrir les frais de service.';

  @override
  String requestCreateCurrencySemanticLabel(String name, String code) {
    return 'Devise de la demande : $name, $code. Bouton, modifier la devise.';
  }

  @override
  String requestCreateCurrencyLockedSemanticLabel(String name, String code) {
    return 'Devise de la demande : $name, $code. Non modifiable.';
  }

  @override
  String get requestCreateChangeCurrency => 'Changer';

  @override
  String get requestCreatePhotoUnsupported =>
      'Image non supportée ou trop volumineuse';

  @override
  String get requestCreateTakePhoto => 'Prendre une photo';

  @override
  String get requestCreatePickFromGallery => 'Choisir dans la galerie';

  @override
  String get requestCreatePhotosLabel => 'Photos du colis';

  @override
  String get requestCreatePhotosHint =>
      'Visibles par les voyageurs. Ajoutées à l\'offre quand un trajet est lié.';

  @override
  String get promoCodeNotReferralHint =>
      'Code promo Yadony (pas un code de parrainage).';

  @override
  String get requestCreatePhotosCategoryReminder =>
      'Vérifiez que le contenu photographié correspond à la catégorie déclarée.';

  @override
  String get requestCreateAddPhotoSemantic => 'Ajouter une photo du colis';

  @override
  String get requestCreatePhotoUploadFailed => 'Échec de l\'upload de la photo';

  @override
  String get requestCreateRetryPhotoUpload => 'Réessayer l\'envoi de la photo';

  @override
  String get requestCreateAddPhotoTitle => 'Ajouter une photo';

  @override
  String get requestCreateAddPhotoSubtitle =>
      'Fortement recommandé, rassure le voyageur';

  @override
  String get requestCreateRemovePhoto => 'Supprimer cette photo';

  @override
  String get requestCreateCompleteDetailsTitle => 'Vérifiez & complétez';

  @override
  String get requestCreateDetailsSaved => 'Détails enregistrés';

  @override
  String get requestCreateRecipientSection => 'Destinataire';

  @override
  String get requestCreateRecipientNameLabel => 'Nom complet';

  @override
  String get requestCreateRequiredField => 'Requis';

  @override
  String get requestCreateRecipientPhoneLabel => 'Téléphone';

  @override
  String get requestCreateRecipientPhoneFormat => 'Format E.164 (+221…)';

  @override
  String get requestCreateRecipientCityLabel => 'Ville / commune';

  @override
  String get requestCreateRecipientCityHint => 'Ex. Dakar (optionnel)';

  @override
  String get requestCreatePaymentMethodSection => 'Mode de paiement';

  @override
  String get requestCreateSendingLabel => 'Envoi…';

  @override
  String get requestCreateContinueToPayment => 'Continuer vers le paiement';

  @override
  String get requestCreateRecapTitle => 'Récapitulatif';

  @override
  String get requestCreateRecapTrip => 'Trajet';

  @override
  String get requestCreateRecapTravelDate => 'Date du voyage';

  @override
  String get requestCreateRecapWeight => 'Poids';

  @override
  String get requestCreateRecapSize => 'Taille';

  @override
  String get requestCreateRecapPrice => 'Prix à payer';

  @override
  String get requestDetailTitle => 'Ma demande';

  @override
  String get requestDetailNoticeActionFailed =>
      'Une erreur est survenue. Réessayez dans un instant.';

  @override
  String get requestDetailNoticeInvitationSent =>
      'Invitation envoyée. Le voyageur est prévenu.';

  @override
  String get requestDetailNoticeInvitationRefused =>
      'Ce voyageur ne peut pas être invité.';

  @override
  String get requestDetailNoticeInvitationNotInvitable =>
      'Cette demande n\'accepte plus d\'invitations.';

  @override
  String get requestDetailNoticeInvitationLimitReached =>
      'Limite d\'invitations atteinte pour cette demande.';

  @override
  String get requestDetailMoreActionsTooltip => 'Plus d\'actions';

  @override
  String get requestDetailCancelDialogTitle => 'Annuler cette demande ?';

  @override
  String get requestDetailCancelDialogMessage =>
      'Cette action est irréversible. Les voyageurs ne pourront plus y répondre.';

  @override
  String get requestDetailErrorNotFoundTitle => 'Cette demande n\'existe plus';

  @override
  String get requestDetailErrorNotFoundMessage =>
      'Elle a peut-être été annulée ou supprimée.';

  @override
  String get requestDetailErrorLoadTitle =>
      'Impossible de charger votre demande';

  @override
  String get requestDetailErrorLoadMessage =>
      'Vérifiez votre connexion, puis réessayez. Votre demande n\'a pas été modifiée.';

  @override
  String get requestTravelerFallbackNameLower => 'le voyageur';

  @override
  String get requestListTitle => 'Mes demandes';

  @override
  String get requestListErrorFallback => 'Erreur';

  @override
  String get requestListEmptyTitle => 'Vous n\'avez encore rien envoyé';

  @override
  String get requestListEmptyDescription =>
      'Publiez votre première demande et recevez des offres de voyageurs en quelques heures.';

  @override
  String get requestListEmptyCta => '+ Publier ma première demande';

  @override
  String get requestListSearchHint => 'Ville, catégorie…';

  @override
  String get requestListFilterAllLabel => 'Toutes';

  @override
  String get requestListFilterOpenLabel => 'Ouvertes';

  @override
  String get requestListFilterClosedLabel => 'Non abouties';

  @override
  String get requestListFilterDraftLabel => 'Brouillons';

  @override
  String get requestListEmptySearchResult =>
      'Aucun résultat pour cette recherche';

  @override
  String get requestListEmptyOpen => 'Aucune demande ouverte';

  @override
  String get requestListEmptyClosed => 'Aucune demande non aboutie';

  @override
  String get requestListEmptyDraft => 'Aucun brouillon';

  @override
  String get requestListEmptyAll => 'Aucune demande';

  @override
  String get requestListNewFab => 'Nouvelle demande';

  @override
  String get requestListEditCta => 'Modifier →';

  @override
  String get requestListStatusDraft => 'Brouillon';

  @override
  String get requestListStatusOpen => 'Ouverte';

  @override
  String get requestListStatusNegotiating => 'Négociation';

  @override
  String get requestListStatusAccepted => 'Acceptée';

  @override
  String get requestListStatusCompleted => 'Livrée';

  @override
  String get requestListStatusExpired => 'Expirée';

  @override
  String get requestListStatusCancelled => 'Annulée';

  @override
  String get requestListTimeJustNow => 'à l\'instant';

  @override
  String requestListTimeMinutesAgo(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String requestListTimeHoursAgo(int hours) {
    return 'il y a ${hours}h';
  }

  @override
  String requestListTimeDaysAgo(int days) {
    return 'il y a ${days}j';
  }

  @override
  String get requestEnvoyerHubTitle => 'Envoyer';

  @override
  String get requestEnvoyerHubNewButton => '+ Nouveau';

  @override
  String requestDetailViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vues',
      one: '$count vue',
    );
    return '$_temp0';
  }

  @override
  String requestDetailViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vue par $count personnes',
      one: 'vue par $count personne',
      zero: 'pas encore vue',
    );
    return '$_temp0';
  }

  @override
  String requestDetailTravelersWillSee(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs la verront',
      one: '$count voyageur la verra',
    );
    return '$_temp0';
  }

  @override
  String requestDetailTravelersOnRouteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs sur votre axe',
      one: '$count voyageur sur votre axe',
    );
    return '$_temp0';
  }

  @override
  String get requestDetailNotVisibleTitle => 'Pas encore visible';

  @override
  String get requestDetailNotVisibleMessage =>
      'Publiez votre demande pour que les voyageurs puissent vous proposer un prix.';

  @override
  String requestDetailCashCommissionTitle(String name) {
    return '$name règle ses frais de service Yadony';
  }

  @override
  String get requestDetailCashCommissionMessage =>
      'Accord en espèces trouvé. Tant que ce n\'est pas fait, vous pouvez encore choisir quelqu\'un d\'autre.';

  @override
  String get requestDetailFinalizeTitle => 'Finalisez pour réserver sa place';

  @override
  String get requestDetailFinalizeMessage =>
      'Votre argent reste bloqué chez Yadony jusqu\'à la remise du colis.';

  @override
  String get requestDetailExpiredTitle => 'Date dépassée sans accord';

  @override
  String get requestDetailExpiredMessage =>
      'Aucun voyageur n\'a été retenu à temps. Vos infos sont gardées, il suffit de choisir de nouvelles dates.';

  @override
  String get requestDetailCancelledTitle => 'Vous avez annulé cette demande';

  @override
  String get requestDetailCancelledMessage =>
      'Les voyageurs ne peuvent plus y répondre.';

  @override
  String get requestDetailNoSearchTitle =>
      'Impossible de charger les voyageurs pour le moment';

  @override
  String get requestDetailNoSearchMessage =>
      'Réessayez plus tard, ou partagez directement votre demande en attendant.';

  @override
  String get requestDetailOffersReceivedTitle => 'Offres reçues';

  @override
  String get requestDetailSingleChoiceTitle => 'Un seul choix';

  @override
  String get requestDetailSingleChoiceMessage =>
      'Les autres candidats seront déclinés automatiquement.';

  @override
  String get requestDetailInterestedTravelersTitle => 'Voyageurs intéressés';

  @override
  String get requestDetailOffersTitle => 'Offres';

  @override
  String get requestDetailSelectedOfferTitle => 'Offre retenue';

  @override
  String get requestDetailTripNotCompletedTitle => 'Ce trajet n\'a pas abouti';

  @override
  String get requestDetailTripNotCompletedMessage =>
      'Le voyageur n\'a pas pu assurer la livraison. Publiez une demande similaire pour retrouver quelqu\'un.';

  @override
  String get requestDetailYourTravelerFallback => 'votre voyageur';

  @override
  String get requestDetailStubCashPaid => 'réglé en main propre';

  @override
  String get requestDetailStubCashPending =>
      'à régler en main propre à la remise';

  @override
  String get requestDetailStubPaidToTraveler => 'versé au voyageur';

  @override
  String get requestDetailStubHeldByYadony => 'payé, bloqué chez Yadony';

  @override
  String get requestTravelerFallbackName => 'Le voyageur';

  @override
  String requestTravelerAddingTrip(String name) {
    return '$name ajoute son trajet';
  }

  @override
  String get requestOfferDealFound => 'Accord trouvé';

  @override
  String get requestOfferCashDealCommissionPending =>
      'Accord en espèces, frais de service en attente';

  @override
  String get requestOfferAvailableForParcel => 'Disponible pour votre colis';

  @override
  String get requestOfferChooseCta => 'Choisir';

  @override
  String get requestOfferYourTurn => 'À vous de répondre';

  @override
  String get requestOfferRespondCta => 'Répondre';

  @override
  String requestOfferWaitingFor(String name) {
    return 'En attente de $name';
  }

  @override
  String get requestOfferYouPayCaption => 'vous payez';

  @override
  String requestAvailableKg(String weight) {
    return '$weight kg libres';
  }

  @override
  String get requestDetailMenuUnpublishLabel => 'Dépublier';

  @override
  String get requestDetailMenuUnpublishConsequence =>
      'Redevient un brouillon, invisible des voyageurs';

  @override
  String get requestDetailMenuDuplicateLabel => 'Dupliquer la demande';

  @override
  String get requestDetailMenuDuplicateConsequence =>
      'Même colis, nouvelles dates ou nouveau trajet';

  @override
  String get requestDetailMenuCancelLabel => 'Annuler la demande';

  @override
  String get requestDetailMenuCancelConsequence => 'Irréversible';

  @override
  String get requestTravelersOnRouteTitle => 'Voyageurs sur votre axe';

  @override
  String requestNoTravelersTitle(String corridor) {
    return 'Aucun voyageur sur $corridor pour l\'instant';
  }

  @override
  String get requestNoTravelersMessage =>
      'Les trajets arrivent souvent la semaine du départ. On vous prévient dès qu\'un voyageur publie.';

  @override
  String get requestNoTravelersAlertCta => 'Être alerté des nouveaux trajets';

  @override
  String get requestNoTravelersWidenDatesCta => 'Élargir mes dates';

  @override
  String requestStatusOffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offres',
      one: '$count offre',
    );
    return '$_temp0';
  }

  @override
  String requestStatusCandidates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count candidats',
      one: '$count candidat',
    );
    return '$_temp0';
  }

  @override
  String get requestStatusDraft => 'Brouillon';

  @override
  String get requestStatusLive => 'En ligne';

  @override
  String get requestStatusPendingCommission => 'En attente';

  @override
  String get requestStatusToFinalize => 'À finaliser';

  @override
  String get requestStatusConfirmed => 'Confirmée';

  @override
  String get requestStatusDelivered => 'Livrée';

  @override
  String get requestStatusExpired => 'Expirée';

  @override
  String get requestStatusCancelled => 'Annulée';

  @override
  String get requestDetailPublishCta => 'Publier';

  @override
  String get requestDetailOpenThreadCta => 'Ouvrir la discussion';

  @override
  String get requestDetailPayCta => 'Payer';

  @override
  String requestDetailPayCtaWithAmount(String amount) {
    return 'Payer $amount';
  }

  @override
  String get requestDetailTrackParcelCta => 'Suivre mon colis';

  @override
  String requestDetailRateCta(String name) {
    return 'Noter $name';
  }

  @override
  String get requestDetailRepublishCta => 'Republier avec de nouvelles dates';

  @override
  String get requestDetailPublishSimilarCta => 'Publier une demande similaire';

  @override
  String get requestDetailMessageCta => 'Message';

  @override
  String requestTicketRouteSemantic(
    String departure,
    String arrival,
    String date,
  ) {
    return '$departure vers $arrival, $date';
  }

  @override
  String get requestTicketPriceUndefined => 'Prix à définir';

  @override
  String get requestTicketNegotiable => 'négociable';

  @override
  String get requestTicketFixedPrice => 'prix ferme';

  @override
  String get requestTicketViewPhotosSemantic => 'Voir les photos du colis';

  @override
  String get requestProgressDealAndPayment => 'Accord et paiement';

  @override
  String requestProgressHandoverTo(String name) {
    return 'Remise du colis à $name';
  }

  @override
  String get requestProgressInTransit => 'En voyage';

  @override
  String requestProgressDeliveryTo(String city) {
    return 'Livraison à $city';
  }

  @override
  String requestYourParcelWeight(String weight) {
    return 'votre colis : $weight kg';
  }

  @override
  String get requestTravelerInvited => 'Invité';

  @override
  String get requestTravelerInviteCta => 'Inviter';

  @override
  String get requestDetailLoadingSemantic => 'Chargement de votre demande';

  @override
  String requestToleranceDays(int days) {
    return '±${days}j';
  }

  @override
  String requestReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis',
      one: '$count avis',
    );
    return '$_temp0';
  }

  @override
  String get requestPublicTitle => 'Demande d\'envoi';

  @override
  String get requestDescriptionLabel => 'Description';

  @override
  String get requestPublicFromLabel => 'Départ';

  @override
  String get requestPublicToLabel => 'Arrivée';

  @override
  String get requestPublicNoPhoto => 'Pas de photo pour ce colis';

  @override
  String get requestPublicPhotoOpenLabel => 'Voir la photo en plein écran';

  @override
  String get requestPublicReportTooltip => 'Signaler';

  @override
  String get requestPublicReportSheetTitle => 'Signaler la demande';

  @override
  String get requestPublicReportReasonProhibited => 'Contenu interdit';

  @override
  String get requestPublicReportReasonScam => 'Arnaque / fraude';

  @override
  String get requestPublicReportReasonInappropriate => 'Contenu inapproprié';

  @override
  String get requestPublicReportReasonOther => 'Autre raison';

  @override
  String get requestPublicReportSuccess => 'Demande signalée. Merci.';

  @override
  String get requestPublicReportError =>
      'Impossible de signaler pour le moment';

  @override
  String get requestPublicFirmPriceBadge => 'Prix ferme';

  @override
  String requestPublicDesiredDate(String date, String tolerance) {
    return 'le $date ($tolerance)';
  }

  @override
  String get requestPublicParcelHintBag => 'Sac';

  @override
  String get requestPublicParcelHintBox => 'Carton';

  @override
  String get requestPublicParcelHintSuitcase => 'Valise';

  @override
  String get requestPublicCategoriesLabel => 'Catégories';

  @override
  String get requestPublicBudget => 'Budget';

  @override
  String get requestCardTravelerReceives => 'Vous recevez';

  @override
  String get requestPublicZonesLabel => 'Zones';

  @override
  String get requestPublicPickupLabel => 'Pickup';

  @override
  String get requestPublicDeliveryLabel => 'Livraison';

  @override
  String get requestPublicPaymentTitle => 'Modes de paiement acceptés';

  @override
  String get requestPublicPaymentSubtitle =>
      'L\'expéditeur choisira parmi ceux-ci au moment de payer : rien à choisir de votre côté';

  @override
  String get requestPublicProposeTripCta => 'Proposer mon trajet';

  @override
  String get requestPublicReassureSecured =>
      'Paiement sécurisé : versé après la livraison';

  @override
  String get requestPublicReassureNegotiable =>
      'Vous proposez votre prix, l\'expéditeur répond';

  @override
  String get requestPublicViewNegotiationCta => 'Voir ma négociation';

  @override
  String get requestPublicViewProposalCta => 'Voir ma proposition';

  @override
  String get requestPublicTakePackageCta => 'Prendre ce colis';

  @override
  String requestPublicTakeAt(String price) {
    return 'Prendre à $price · Prix ferme';
  }

  @override
  String get requestPublicOfferConfirmed => 'Offre confirmée';

  @override
  String get requestSearchTitle => 'Demandes ouvertes';

  @override
  String get requestSearchEmptyMessage =>
      'Aucune demande ne correspond à votre filtre';

  @override
  String requestSearchBudgetLine(String amount) {
    return 'Budget: $amount';
  }

  @override
  String requestListYourTripOn(String date) {
    return 'Votre trajet du $date';
  }

  @override
  String get requestBudgetFreeLabel => 'Budget libre';

  @override
  String get requestFavoriteToggleError => 'Action impossible, réessayez';

  @override
  String requestSenderShipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois',
      one: '$count envoi',
    );
    return '$_temp0';
  }

  @override
  String requestMatchingBudgetPerKg(String amount) {
    return 'Budget $amount/kg';
  }

  @override
  String get requestPreviewTitle => 'Aperçu de votre demande';

  @override
  String get requestPreviewPublishCta => 'Publier ma demande';

  @override
  String get requestPreviewSaveDraftCta => 'Enregistrer en brouillon';

  @override
  String requestPreviewPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String get requestPreviewDropoffLabel => 'Remise';

  @override
  String get requestPreviewPaymentLabel => 'Paiement';

  @override
  String get requestPreviewOpenToOffers => 'Ouvert aux offres';

  @override
  String requestPreviewBudgetIndicative(String amount) {
    return 'Budget indicatif : $amount';
  }

  @override
  String requestPreviewFixedPrice(String amount) {
    return 'Prix ferme : $amount';
  }

  @override
  String requestCarouselSeeAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les $count demandes',
      one: 'Voir la demande',
    );
    return '$_temp0';
  }

  @override
  String get requestCarouselEmptyTitle => 'Aucune demande à proximité';

  @override
  String get requestCarouselWidenZoneCta => 'Élargir la zone';

  @override
  String get requestStatusChipOpen => 'Ouverte';

  @override
  String get requestStatusChipNegotiating => 'En négociation';

  @override
  String get requestStatusChipAccepted => 'Acceptée';

  @override
  String get requestSenderProfileTitle => 'Profil expéditeur';

  @override
  String get requestSenderMoreOptionsTooltip => 'Plus d\'options';

  @override
  String get requestSenderVerifiedIdentity => 'Identité vérifiée';

  @override
  String get requestSenderNewMember => 'Nouveau membre';

  @override
  String get requestPickerModifyTripCta => 'Modifier le trajet';

  @override
  String get requestPickerPriceUnavailable => 'Indisponible';

  @override
  String get requestPickerCashEnabled => 'Liquide activé';

  @override
  String get requestPickerCashDisabled => 'Liquide désactivé';

  @override
  String requestPickerKgAvailable(String kg) {
    return '$kg kg dispo';
  }

  @override
  String get requestPickerLoadErrorMessage =>
      'Impossible de charger vos trajets';

  @override
  String get requestPickerNoMatchTitle => 'Aucun de vos trajets ne correspond';

  @override
  String get requestPickerMatchingTitle => 'Vos trajets compatibles';

  @override
  String get requestPickerEmptyCreateHint =>
      'Créez un trajet correspondant à cette demande';

  @override
  String get requestPickerCreateTripCta => 'Créer un nouveau trajet';

  @override
  String get requestCarouselCardPriceFree => 'Libre';

  @override
  String get requestPreviewPhotosLabel => 'Photos';

  @override
  String get requestCreateRecapTransport => 'Transport';

  @override
  String get requestCreateRecapPackage => 'Colis';

  @override
  String get listingDeleteTripConfirmTitle => 'Supprimer ce trajet ?';

  @override
  String get listingDeleteTripCancelledMessage =>
      'Cette action est irréversible. Le trajet annulé et toutes les demandes associées seront définitivement retirés de la plateforme.';

  @override
  String get listingDeleteTripActiveMessage =>
      'Cette action est irréversible. Le trajet ne sera plus visible pour les expéditeurs.';

  @override
  String get listingTripDetailTitle => 'Détail du trajet';

  @override
  String get listingAnnouncementGoneMessage => 'Cette annonce n\'existe plus';

  @override
  String get listingHeroTripLabel => 'Trajet';

  @override
  String get listingPickupLocationsTitle => 'Lieux de remise';

  @override
  String get listingHandoverDeadlineTitle => 'Dépôt des colis';

  @override
  String get listingCapacityAvailableLabel => 'Capacité dispo.';

  @override
  String get listingPricingModeLabel => 'Tarification';

  @override
  String get listingPricePerKgLabel => 'Prix par kg';

  @override
  String get listingPriceGridShort => 'Par article';

  @override
  String get listingPriceUnavailableShort => 'Indisponible';

  @override
  String listingSeeRequestsButton(int count) {
    return 'Voir les demandes ($count)';
  }

  @override
  String get listingEditTripButton => 'Modifier ce trajet';

  @override
  String get listingCancelTripButton => 'Annuler ce trajet';

  @override
  String get listingDeleteTripButton => 'Supprimer ce trajet';

  @override
  String get listingTripLockedMessage => 'Ce trajet ne peut plus être modifié.';

  @override
  String get listingStatusActive => 'Actif';

  @override
  String get listingStatusFull => 'Complet';

  @override
  String get listingStatusCompleted => 'Terminé';

  @override
  String get listingStatusCancelled => 'Annulé';

  @override
  String listingHandoverUntil(String date) {
    return 'Jusqu\'au $date';
  }

  @override
  String get listingSearchDestinationHint => 'Rechercher une destination…';

  @override
  String get tripPinTooltip => 'Épingler en tête de liste';

  @override
  String get tripUnpinTooltip => 'Retirer l\'épingle';

  @override
  String get tripPinnedSnackbar => 'Trajet épinglé en tête de liste';

  @override
  String get tripUnpinnedSnackbar => 'Épingle retirée';

  @override
  String get listingFilterAllChip => 'Tous';

  @override
  String get listingFilterDraftsChip => 'Brouillons';

  @override
  String get listingFilterActiveChip => 'Actifs';

  @override
  String get listingFilterCompletedChip => 'Terminés';

  @override
  String get listingFilterCancelledChip => 'Annulés';

  @override
  String get listingHeaderTitle => 'Mes trajets';

  @override
  String get listingNewTripPill => '+ Trajet';

  @override
  String get listingLoadErrorTitle => 'Impossible de charger vos trajets';

  @override
  String get listingEmptyNoTripsTitle => 'Aucun trajet à venir';

  @override
  String get listingEmptyDraftTitle => 'Aucun brouillon';

  @override
  String get listingEmptyActiveTitle => 'Aucun trajet actif';

  @override
  String get listingEmptyCompletedTitle => 'Aucun historique';

  @override
  String get listingEmptyCancelledTitle => 'Aucune annulation';

  @override
  String get listingEmptyAllTitle => 'Aucun trajet trouvé';

  @override
  String get listingEmptyNoTripsDesc =>
      'Publiez votre premier trajet et commencez à transporter des colis.';

  @override
  String get listingEmptyDraftDesc =>
      'Vos trajets enregistrés sans publication apparaîtront ici.';

  @override
  String get listingEmptyActiveDesc =>
      'Vos trajets en cours et à venir apparaîtront ici.';

  @override
  String get listingEmptyCompletedDesc =>
      'Vos trajets passés et terminés apparaîtront ici.';

  @override
  String get listingEmptyCancelledDesc =>
      'Vos trajets annulés apparaîtront ici.';

  @override
  String get listingEmptyAllDesc =>
      'Aucun trajet ne correspond à votre recherche.';

  @override
  String get listingHeroTripLabelCaps => 'Trajet';

  @override
  String get listingCapacityAvailableSuffix => 'disponibles';

  @override
  String get listingPricingSuffixTarifaire => 'prix';

  @override
  String get listingPricingSuffixPrix => 'prix';

  @override
  String get listingPaymentsAcceptedTitle => 'Paiements acceptés';

  @override
  String get listingCashOnlyNudgeMessage =>
      'Trajet en espèces uniquement. Beaucoup d\'expéditeurs préfèrent payer par carte, activez cette option pour augmenter vos chances de recevoir des colis.';

  @override
  String get listingActivateCardPaymentsButton =>
      'Activer les paiements par carte';

  @override
  String get listingCashOnlyCardReadyMessage =>
      'Le paiement par carte est activé sur votre compte, mais ce trajet n\'accepte encore que les espèces.';

  @override
  String get listingEnableCardOnTripButton => 'Ajouter la carte à ce trajet';

  @override
  String get listingAcceptedContentTitle => 'Ce que j\'accepte';

  @override
  String get listingRefusedContentTitle => 'Ce que je refuse';

  @override
  String get listingSenderNoteTitle => 'Note aux expéditeurs';

  @override
  String get listingBadgeActive => '● Actif';

  @override
  String get listingBadgeDraft => '✎ Brouillon';

  @override
  String get listingBadgeFull => '● Complet';

  @override
  String get listingBadgeInProgress => '● En cours';

  @override
  String get listingBadgeCompleted => '✓ Terminé';

  @override
  String get listingBadgeCancelled => '✕ Annulé';

  @override
  String listingReservedKgLabel(String kg) {
    return '$kg kg réservés';
  }

  @override
  String listingOpenKgLabel(String kg) {
    return '$kg kg ouverts';
  }

  @override
  String get listingPickupParcelTitleShort => 'Remise colis';

  @override
  String get listingDeliveryPickupTitle => 'Récupération';

  @override
  String get listingAlreadyHasParcelMessage =>
      'Vous avez déjà un colis sur ce trajet';

  @override
  String get listingTripClosedMessage =>
      'Ce trajet est parti : il n\'accepte plus de demande.';

  @override
  String get listingSeeMyParcelButton => 'Voir mon colis';

  @override
  String get listingAlreadyNegotiatingMessage =>
      'Vous avez déjà une discussion de prix sur ce trajet';

  @override
  String get errorAlreadyBidTitle => 'Demande déjà envoyée';

  @override
  String get errorAlreadyBidMessage =>
      'Vous avez déjà une demande en cours sur ce trajet. Retrouvez-la dans Mes colis.';

  @override
  String get listingMakeRequestButton => 'Faire une demande';

  @override
  String get listingNegotiableTripPrefix => 'Trajet négociable · ';

  @override
  String get listingProposePriceLink => 'Proposer un prix';

  @override
  String get listingPricePerKiloLabel => 'par kilo';

  @override
  String listingApproxPricePerKg(String price) {
    return 'environ $price/kg';
  }

  @override
  String listingApproxPrice(String price) {
    return 'environ $price';
  }

  @override
  String get listingDepositDeadlineLabel => 'date limite de dépôt';

  @override
  String get listingPriceGridLabel => 'Prix par article';

  @override
  String listingItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '$count article',
    );
    return '$_temp0';
  }

  @override
  String get listingPricePerItemTitle => 'Tarif par article';

  @override
  String listingSeeAllPricesButton(int count) {
    return 'Voir tous les tarifs ($count)';
  }

  @override
  String get listingPickupParcelTitle => 'Remise du colis';

  @override
  String get listingReportTripLink => 'Signaler ce trajet';

  @override
  String get listingBlockTravelerLink => 'Bloquer ce voyageur';

  @override
  String get listingFavoriteAddedMessage => 'Trajet ajouté aux favoris';

  @override
  String get listingFavoriteRemovedMessage => 'Trajet retiré des favoris';

  @override
  String get listingFavoriteToggleErrorMessage =>
      'Impossible de modifier les favoris';

  @override
  String listingKgAvailableLabel(String kg) {
    return '$kg kg dispo';
  }

  @override
  String listingSuitcaseCapacityLabel(int count, int kg) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count valises $kg kg',
      one: '$count valise $kg kg',
    );
    return '$_temp0';
  }

  @override
  String listingSuitcaseShort(int n) {
    return 'V$n';
  }

  @override
  String listingSuitcaseRemaining(String free, int size) {
    return '$free / $size kg';
  }

  @override
  String get listingSuitcaseFull => 'pleine';

  @override
  String get listingSuitcaseGaugeRemaining => 'Restant';

  @override
  String get listingSuitcaseGaugeReserved => 'Réservé';

  @override
  String get listingSuitcaseGaugeExternal => 'Hors Yadony';

  @override
  String listingSuitcaseExternalSemantics(String weight) {
    return '$weight hors Yadony';
  }

  @override
  String get listingIdentityBadge => 'Identité';

  @override
  String get listingCategoriesAcceptedTitle => 'Types de colis acceptés';

  @override
  String get listingTravelerMessageTitle => 'Message du voyageur';

  @override
  String get listingRouteLabel => 'Itinéraire';

  @override
  String get listingCashOnlyWarningBold => 'Trajet en espèces uniquement. ';

  @override
  String get listingCashOnlyWarningBody =>
      'Le paiement se fait en main propre au voyageur, Yadony ne séquestre pas votre argent et ne peut pas le rembourser automatiquement en cas de litige.';

  @override
  String listingHabitualOperatorNotAcceptedCard(String operator) {
    return 'Vous payez d\'habitude avec $operator, que ce voyageur n\'accepte pas. Vous pourrez payer par carte.';
  }

  @override
  String listingHabitualOperatorNotAcceptedCash(String operator) {
    return 'Vous payez d\'habitude avec $operator, que ce voyageur n\'accepte pas. Vous pourrez payer en espèces.';
  }

  @override
  String get listingNewRatingLabel => 'Nouveau';

  @override
  String listingTravelerTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '· $count trajets',
      one: '· $count trajet',
    );
    return '$_temp0';
  }

  @override
  String searchCardViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vues',
      one: '$count vue',
      zero: '0 vue',
    );
    return '$_temp0';
  }

  @override
  String get listingPreviewTitle => 'Aperçu de votre annonce';

  @override
  String get listingPublishButton => 'Publier l\'annonce';

  @override
  String get listingSaveDraftButton => 'Enregistrer comme brouillon';

  @override
  String get listingPreviewDepartureLabel => 'Départ';

  @override
  String get listingRowLabelPickup => 'Remise';

  @override
  String get listingRowLabelCapacity => 'Capacité';

  @override
  String get listingRowLabelPayment => 'Paiement';

  @override
  String get listingPaymentCardCash => 'Carte + Espèces';

  @override
  String get listingPaymentCardOnly => 'Carte uniquement';

  @override
  String get listingRowLabelAccept => 'Accepte';

  @override
  String get listingRowLabelRefuse => 'Refuse';

  @override
  String get listingRowLabelNote => 'Note';

  @override
  String get listingPriceTooLowWarning =>
      'Prix bas. Vous pourrez le modifier après publication.';

  @override
  String get listingPriceTooHighWarning =>
      'Prix élevé. Vous pourrez le modifier après publication.';

  @override
  String get listingStatusInProgress => 'En cours';

  @override
  String listingDateTodayLabel(String date) {
    return 'Aujourd\'hui · $date';
  }

  @override
  String listingDateTomorrowLabel(String date) {
    return 'Demain · $date';
  }

  @override
  String listingDateInDaysLabel(int days, String date) {
    return 'Départ dans $days jours · $date';
  }

  @override
  String get listingRetryActionMessage => 'Action impossible, réessayez';

  @override
  String listingAcceptedBidsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count acceptées',
      one: '$count acceptée',
    );
    return '$_temp0';
  }

  @override
  String listingPendingBidsCount(int count) {
    return '$count en attente';
  }

  @override
  String listingSoldOfTotalLabel(String sold, String total) {
    return '$sold vendus sur $total';
  }

  @override
  String listingAvailableKgLabel(String kg) {
    return '$kg disponibles';
  }

  @override
  String listingSoldLabel(String kg) {
    return '$kg vendus';
  }

  @override
  String listingEarnedLabel(String price) {
    return '$price gagnés';
  }

  @override
  String get listingBidStatusAccepted => 'Demande acceptée';

  @override
  String get listingBidStatusOnTrip => 'Colis sur ce trajet';

  @override
  String get listingBidStatusArrived => 'Arrivé';

  @override
  String get listingBidStatusPending => 'Demande en attente';

  @override
  String get listingBidStatusOfferSent => 'Offre envoyée';

  @override
  String get listingOwnTripMessage =>
      'C\'est votre trajet : vous ne pouvez pas vous envoyer de demande.';

  @override
  String get listingOwnTripManageButton => 'Gérer mon trajet';

  @override
  String get listingYourTripPill => 'Votre trajet';

  @override
  String get listingProBadge => 'PRO';

  @override
  String get listingNoTravelersNearbyTitle => 'Aucun voyageur à proximité';

  @override
  String get listingNoTravelersNearbyDesc =>
      'Essayez d\'augmenter le rayon ou de changer de date.';

  @override
  String get listingSeeAnnouncementButton => 'Voir l\'annonce';

  @override
  String listingSeeAnnouncementsCountButton(int count) {
    return 'Voir les $count annonces';
  }

  @override
  String listingRouteDeparturesFrom(String city) {
    return 'Départs depuis $city';
  }

  @override
  String listingRouteArrivalsTo(String city) {
    return 'Arrivées à $city';
  }

  @override
  String listingRouteTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '$count trajet',
    );
    return '$_temp0';
  }

  @override
  String get listingNoTripsOnRoute => 'Aucun trajet disponible sur cette route';

  @override
  String listingSameAddressTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs disponibles à cette adresse',
      one: '$count voyageur disponible à cette adresse',
    );
    return '$_temp0';
  }

  @override
  String get listingAddressFallback => 'Adresse';

  @override
  String get listingNearMeDeactivateTooltip => 'Désactiver « Près de moi »';

  @override
  String get listingNearMeActivateTooltip => 'Voir les voyageurs près de moi';

  @override
  String get listingMapUnavailable =>
      'La carte ne se charge pas pour le moment. Les annonces restent disponibles dans la liste.';

  @override
  String get listingMapLocationOff =>
      'Position non partagée : la carte montre toutes les annonces.';

  @override
  String get listingFilterTripsTitle => 'Filtrer les trajets';

  @override
  String get listingResetFiltersButton => 'Réinitialiser';

  @override
  String listingSearchButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rechercher · $count filtres',
      one: 'Rechercher · $count filtre',
      zero: 'Rechercher',
    );
    return '$_temp0';
  }

  @override
  String get listingQuickFiltersTitle => 'Filtres rapides';

  @override
  String get listingRatingChip => 'Note ≥ 4.5';

  @override
  String get listingWeekendChip => 'Week-end';

  @override
  String get listingContentContainsTitle => 'Mon colis contient';

  @override
  String get listingDepartureUrgencyTitle => 'Urgence du départ';

  @override
  String get listingDepartureUrgencyDesc =>
      'Filtrer les trajets selon leur proximité de départ';

  @override
  String get listingDeleteTripAssociatedRequestsMessage =>
      'Le trajet annulé et toutes les demandes associées seront définitivement retirés de la plateforme.';

  @override
  String get listingDeadlineLabel => 'Date limite';

  @override
  String get listingInstructionsCardTitle => 'Instructions du voyageur';

  @override
  String get listingRowLabelDate => 'Date';

  @override
  String get listingRowLabelPrice => 'Prix';

  @override
  String listingPriceEstimateSuffix(String amount) {
    return ' · estimation $amount net';
  }

  @override
  String get bidCreateSendProposalButton => 'Envoyer ma proposition';

  @override
  String get bidCreateProposalSentMessage =>
      'Proposition envoyée, le voyageur va vous répondre.';

  @override
  String get bidCreateOfferSentTitle => 'Offre envoyée !';

  @override
  String get bidCreateCashSuccessSubtitle =>
      'Paiement en espèces : si le voyageur accepte, vous remettez le montant en main propre à la remise du colis. En cas d\'annulation après la remise, Yadony ne peut pas vous rembourser immédiatement mais s\'assurera que le voyageur vous restitue votre argent.';

  @override
  String get bidCreateMobileMoneySuccessSubtitle =>
      'Paiement mobile money : si le voyageur accepte, vous recevrez une notification et paierez depuis votre téléphone quand vous voulez, avant la date limite de dépôt du trajet. Le montant est gardé en sécurité par Yadony jusqu\'à la livraison.';

  @override
  String get bidCreateReviewPendingSubtitle =>
      'Le voyageur va examiner votre demande.';

  @override
  String get bidCreateSeeMyShipmentButton => 'Voir mon envoi';

  @override
  String get bidCreateRecipientNameLabel => 'Prénom et nom du destinataire';

  @override
  String get bidCreateRecipientNameHint => 'ex: Amadou Diallo';

  @override
  String get bidCreateRecipientPhoneLabel => 'Téléphone du destinataire';

  @override
  String get bidCreateRecipientPhoneHint => 'ex: +221 77 000 00 00';

  @override
  String get bidCreatePromoSectionLabel => 'Code promo (optionnel)';

  @override
  String get bidCreatePromoCodeHint => 'Ex: WELCOME10';

  @override
  String get bidCreatePromoAppliedDefaultLabel => 'Code appliqué';

  @override
  String get bidCreatePaymentMethodSectionLabel => 'Mode de paiement';

  @override
  String get bidCreateRefusedByTravelerSectionLabel => 'Refusé par le voyageur';

  @override
  String get bidCreatePaymentNotConfirmedError =>
      'Paiement non confirmé, réessayez';

  @override
  String bidCreateShipmentToLabel(String city) {
    return 'Envoi vers $city';
  }

  @override
  String get bidCreateOfferPaidTitle => 'Offre payée !';

  @override
  String get bidCreateOfferPaidSubtitle =>
      'Votre paiement est bloqué et sécurisé jusqu\'à la livraison confirmée. Le voyageur est notifié de votre demande.';

  @override
  String get bidCreateWeightLabel => 'Poids du colis';

  @override
  String get bidCreateFreeKgHint => 'Kilo libre : choisissez votre poids';

  @override
  String get bidWizardNoKgLeft =>
      'Plus de kilos libres pour l\'instant : le voyageur pourra augmenter sa capacité.';

  @override
  String get bidCreateDisclaimerTitle => 'Attention : contrôle douanier';

  @override
  String get bidCreateDisclaimerBody =>
      'Sont interdits : armes, drogues, liquides inflammables et espèces.';

  @override
  String get customsHighValueLead => 'Colis de grande valeur.';

  @override
  String customsHighValueBody(String threshold) {
    return 'Au-delà de $threshold, votre colis peut faire l\'objet d\'un contrôle douanier et, dans certains cas, d\'une saisie. Dans cette situation, les démarches auprès de la douane restent à votre charge. Yadony n\'a pas la possibilité d\'intervenir pour récupérer un colis saisi. Pour envoyer sereinement, déclarez la valeur réelle de votre colis et privilégiez les articles autorisés.';
  }

  @override
  String get customsSeizureBody =>
      'Votre colis peut faire l\'objet d\'un contrôle douanier et, dans certains cas, d\'une saisie, quelle que soit sa valeur. Dans cette situation, les démarches auprès de la douane restent à votre charge. Yadony n\'a pas la possibilité d\'intervenir pour récupérer un colis saisi. Déclarez la valeur réelle de votre colis et privilégiez les articles autorisés.';

  @override
  String get customsHighValueAcceptLabel =>
      'J\'ai pris connaissance du risque de saisie douanière, je signe & j\'accepte';

  @override
  String get customsAcceptRequiredError => 'Cochez la case pour continuer.';

  @override
  String customsThresholdApprox(String eur) {
    return '(environ $eur)';
  }

  @override
  String get parcelValueLabel => 'Valeur estimée du colis';

  @override
  String get parcelValueHint => 'Prix d\'achat ou valeur de remplacement.';

  @override
  String get parcelValueRequired => 'Indiquez la valeur estimée du colis.';

  @override
  String get parcelValueHighHint => 'Colis de grande valeur, voir ci-dessous.';

  @override
  String get parcelValueBadge => 'Colis > 500 €';

  @override
  String get parcelValueRowLabel => 'Valeur estimée';

  @override
  String get bidCreateMobileMoneySubtitle => 'Orange Money, MTN, Moov';

  @override
  String get bidCreateCardModeNegotiationBody =>
      'Payé par carte une fois votre prix accepté, puis bloqué par Yadony jusqu\'à la confirmation de la livraison.';

  @override
  String get bidCreateCashEscrowWarning =>
      'Paiement en espèces : pas de séquestre, vous payez le voyageur directement, sans garantie de remboursement par Yadony.';

  @override
  String get bidCreateArticlesLineLabel => 'Articles';

  @override
  String get bidCreatePromoDiscountLabel => 'Réduction code promo';

  @override
  String get bidCreateTotalLabel => 'Total';

  @override
  String get bidCreatePromoBadge => 'Promo';

  @override
  String get bidCreateServiceFeeIncludedLabel =>
      'Frais de service Yadony inclus';

  @override
  String get bidCreatePhotosVisibleHint =>
      'Visibles par le voyageur, elles rassurent sur le contenu.';

  @override
  String get bidCreateCustomItemsSectionTitle => 'Autres articles';

  @override
  String get bidCreateCustomItemsSectionHint =>
      'Ajoutez ce que le voyageur n\'a pas tarifé, et proposez votre prix pour chaque article.';

  @override
  String get bidCreateCustomItemsEmpty => 'Aucun article pour le moment.';

  @override
  String get bidCreateCustomItemsTotalLabel => 'Total des autres articles';

  @override
  String get bidCreateAddItemButton => 'Ajouter un article';

  @override
  String get bidCreateRemoveItemTooltip => 'Retirer cet article';

  @override
  String get bidCreateAddItemSheetSubtitle =>
      'Décrivez l\'article et indiquez le prix que vous proposez pour son transport.';

  @override
  String get bidCreateAddItemConfirmButton => 'Ajouter';

  @override
  String get bidCreateCustomItemLabelField => 'Article';

  @override
  String get bidCreateCustomItemLabelHint => 'Sac de riz, boubou, médicaments';

  @override
  String get bidCreateCustomItemQuantityField => 'Quantité';

  @override
  String bidCreateCustomItemPriceField(String symbol) {
    return 'Prix ($symbol)';
  }

  @override
  String bidCreateGridItemSemanticSelected(
    String label,
    String price,
    int quantity,
  ) {
    return '$label, $price l\'unité, $quantity sélectionné';
  }

  @override
  String bidCreateGridItemSemanticUnit(String label, String price) {
    return '$label, $price l\'unité';
  }

  @override
  String bidCreateGridItemRemoveSemantic(String label) {
    return 'Retirer un $label';
  }

  @override
  String bidCreateGridItemAddSemantic(String label) {
    return 'Ajouter un $label';
  }

  @override
  String bidCreateDisclaimerSigned(String dateTime) {
    return 'Disclaimer signé le $dateTime';
  }

  @override
  String get tripPublishCashCommissionIntro =>
      'Vous ne pourrez accepter un colis en espèces que si les frais de service Yadony peuvent être prélevés ';

  @override
  String get tripPublishCashCommissionHighlight =>
      'sur votre portefeuille en priorité';

  @override
  String get tripPublishCashCommissionOutro =>
      '. À défaut, il faudra le recharger ou enregistrer une carte valide au moment d’accepter.';

  @override
  String get negotiationStageToPay => 'à payer';

  @override
  String get negotiationStageAwaitingPayment => 'attente paiement';

  @override
  String get negotiationStageDealAgreed => 'accord conclu';

  @override
  String get negotiationStageClosed => 'terminé';

  @override
  String get negotiationStageProposal => 'proposition';

  @override
  String get bidSenderFallbackName => 'Expéditeur';

  @override
  String bidTravelerTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '$count trajet',
    );
    return '$_temp0';
  }

  @override
  String bidSenderShipments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois',
      one: '$count envoi',
    );
    return '$_temp0';
  }

  @override
  String bidSubmittedOn(String date) {
    return 'Soumis le $date';
  }

  @override
  String get negotiationThreadTitle => 'Discussion de prix';

  @override
  String get negotiationThreadErrorTitle => 'Discussion indisponible';

  @override
  String get negotiationThreadYouWouldReceive => 'Vous recevriez';

  @override
  String get negotiationThreadYouWouldPay => 'Vous paieriez';

  @override
  String negotiationThreadRoundLabel(int round, int maxRounds) {
    return 'Tour $round sur $maxRounds';
  }

  @override
  String get negotiationThreadParcelSectionTitle => 'Le colis';

  @override
  String get negotiationThreadViewParcel => 'Voir le colis';

  @override
  String get negotiationParcelSheetCategory => 'Catégorie';

  @override
  String get negotiationParcelSheetWeight => 'Poids';

  @override
  String get negotiationParcelSheetItems => 'Articles';

  @override
  String get negotiationParcelSheetPhotos => 'Photos';

  @override
  String get negotiationParcelSheetDescription => 'Description';

  @override
  String negotiationParcelPhotoSemantics(int index) {
    return 'Agrandir la photo $index du colis';
  }

  @override
  String get negotiationThreadExchangesTitle => 'Échanges';

  @override
  String get negotiationThreadKindCounter => 'Contre-offre';

  @override
  String get negotiationThreadPayHint =>
      'Prix accepté. Réglez maintenant pour réserver votre place, le montant reste bloqué jusqu\'à la livraison.';

  @override
  String get negotiationThreadPayButton => 'Payer';

  @override
  String get negotiationThreadAwaitingSenderPaymentHint =>
      'Prix accepté. En attente du paiement de l\'expéditeur.';

  @override
  String get negotiationThreadCashTravelerHint =>
      'Prix accepté. Paiement en espèces : avancez les frais de service sur votre solde Yadony, l\'expéditeur vous les rembourse dans le paiement en espèces.';

  @override
  String get negotiationThreadCashSenderHint =>
      'Prix accepté. Paiement en espèces, en attente du voyageur, vous n\'avez rien à régler ici.';

  @override
  String negotiationThreadCashCommissionAmount(String amount) {
    return 'Frais de service Yadony : $amount';
  }

  @override
  String get negotiationThreadDeclineParcelButton => 'Refuser le colis';

  @override
  String get negotiationThreadClosedAccepted =>
      'Prix accepté. Rendez-vous sur votre colis pour la suite.';

  @override
  String get negotiationThreadClosedRejected => 'Proposition refusée.';

  @override
  String get negotiationThreadClosedExpired => 'Proposition expirée.';

  @override
  String get negotiationThreadClosedDefault => 'Négociation terminée.';

  @override
  String negotiationThreadWaitingForReply(String name) {
    return 'En attente de la réponse de $name.';
  }

  @override
  String get negotiationThreadYourTurn => 'À vous de jouer';

  @override
  String negotiationThreadTheirTurn(String name) {
    return 'Au tour de $name';
  }

  @override
  String get negotiationThreadCancelButton => 'Annuler la négociation';

  @override
  String get negotiationThreadCancelSheetTitle => 'Annuler la négociation ?';

  @override
  String get negotiationThreadCancelSheetBody =>
      'La discussion de prix sera close pour vous deux. Votre proposition en cours ne pourra plus être acceptée.';

  @override
  String get negotiationThreadCancelSheetReofferNote =>
      'Vous pourrez refaire une offre sur ce trajet tant qu\'il est ouvert.';

  @override
  String get negotiationThreadCancelSheetConfirm => 'Annuler la négociation';

  @override
  String get negotiationThreadCancelSheetKeep => 'Continuer à négocier';

  @override
  String get negotiationThreadCounterpartyFallback => 'votre interlocuteur';

  @override
  String get negotiationThreadAcceptButton => 'Accepter';

  @override
  String get negotiationThreadCounterButton => 'Contre-proposer';

  @override
  String get negotiationThreadRejectButton => 'Refuser';

  @override
  String get negotiationThreadCounterSubtitle =>
      'Indiquez le montant total que vous proposez. Votre interlocuteur pourra l\'accepter ou répondre à son tour.';

  @override
  String get negotiationThreadCounterSubmitButton => 'Envoyer ma contre-offre';

  @override
  String negotiationThreadCounterAmountLabel(String symbol) {
    return 'Montant proposé ($symbol)';
  }

  @override
  String get negotiationThreadCounterMessageLabel => 'Message (facultatif)';

  @override
  String get negotiationThreadCounterMessageHint =>
      'Expliquez votre proposition';

  @override
  String get negotiationThreadPaymentNotConfirmed =>
      'Paiement non confirmé, réessayez';

  @override
  String get negotiationThreadPaymentContextLabel =>
      'Prix négocié de votre colis';

  @override
  String get travelerProfileLoadErrorTitle => 'Erreur de chargement';

  @override
  String get travelerProfileLoadErrorDescription =>
      'Impossible de charger le détail';

  @override
  String get profileSheetMoreOptionsTooltip => 'Plus d\'options';

  @override
  String get profileSheetReviewsTitle => 'Évaluations';

  @override
  String get profileSheetNoReviewsYet => 'Aucune évaluation pour l\'instant.';

  @override
  String get profileSheetSeeMoreReviews => 'Voir plus';

  @override
  String get profileSheetProBadge => 'Compte PRO';

  @override
  String get profileSheetVerifiedBadge => 'Identité vérifiée';

  @override
  String get travelerProfileTripsLabel => 'Trajets';

  @override
  String get travelerProfileDeliveryLabel => 'Livraison';

  @override
  String get travelerProfilePhoneHiddenLabel =>
      'Numéro révélé après acceptation';

  @override
  String get travelerProfileSubscribeLabel => 'S\'abonner à ce voyageur';

  @override
  String get senderProfilePhoneHiddenLabel =>
      '📞 Numéro révélé après acceptation';

  @override
  String get senderProfilePhoneLoadingLabel =>
      'Numéro en cours de récupération…';

  @override
  String get senderProfileShipmentsLabel => 'Envois';

  @override
  String blockMenuEntryLabel(String name) {
    return 'Bloquer $name';
  }

  @override
  String blockSuccessMessage(String name) {
    return '$name a été bloqué(e)';
  }

  @override
  String blockConfirmTitle(String name) {
    return 'Bloquer $name ?';
  }

  @override
  String get blockConfirmBody =>
      'Il·elle ne pourra plus voir vos annonces ni vous envoyer d\'offre. Vous ne verrez plus les siennes non plus. Vous pourrez le·la débloquer à tout moment dans Confidentialité.';

  @override
  String get blockConfirmButton => 'Bloquer';

  @override
  String get bidTravelerRoleTag => 'Voyageur';

  @override
  String get voyageurCardCallSemanticLabel => 'Appeler';

  @override
  String get voyageurCardOpenChatSemanticLabel => 'Ouvrir la discussion';

  @override
  String get negotiationStatusBadgeOpen => 'En cours';

  @override
  String get negotiationStatusBadgeAwaitingTrip => 'Att. trajet';

  @override
  String get negotiationStatusBadgeAwaitingPayment => 'Paiement';

  @override
  String get negotiationStatusBadgeAwaitingCommission => 'Frais';

  @override
  String get negotiationStatusBadgeAwaitingDeposit => 'Dépôt';

  @override
  String get negotiationStatusBadgeAccepted => 'Acceptée';

  @override
  String get negotiationStatusBadgeTerminal => 'Terminé';

  @override
  String get negotiationStatusPriceLabelOpen => 'Prix actuel';

  @override
  String get negotiationStatusPriceLabelAwaitingTrip => 'Accord trouvé';

  @override
  String get negotiationStatusPriceLabelAwaitingPayment => 'À régler';

  @override
  String get negotiationStatusPriceLabelAwaitingCommission =>
      'Frais de service dus';

  @override
  String get negotiationStatusPriceLabelAwaitingDeposit => 'Dépôt en cours';

  @override
  String get negotiationStatusPriceLabelAccepted => 'Demande acceptée';

  @override
  String get negotiationStatusPriceLabelTerminal => 'Prix final';

  @override
  String get negotiationLastRoundWarning =>
      '⚠ Dernier round : Accepter ou Refuser uniquement';

  @override
  String negotiationRoundCounter(int round, int max) {
    return 'Round $round/$max';
  }

  @override
  String get negotiationMessageNewBadge => 'Nouveau';

  @override
  String get negotiationMessageKindProposalBadge => 'Proposition';

  @override
  String get negotiationMessageKindCounterBadge => 'Contre-offre';

  @override
  String get negotiationMessageKindRejectedBadge => 'Rejetée';

  @override
  String get negotiationNudgeSentMessage => 'Relance envoyée';

  @override
  String get negotiationNudgeRateLimitedMessage => 'Déjà relancé récemment';

  @override
  String get negotiationNudgeGenericErrorMessage =>
      'Impossible de relancer pour le moment, réessayez plus tard';

  @override
  String get negotiationOpenAwaitingReplyTitle => 'En attente de la réponse';

  @override
  String get negotiationOpenAwaitingReplySubtitle =>
      'Vous serez notifié dès que la partie adverse répondra.';

  @override
  String get negotiationAwaitingTripSenderTitle =>
      'Le voyageur prépare son trajet';

  @override
  String get negotiationAwaitingTripSenderSubtitle =>
      'Vous serez notifié dès qu\'il l\'aura confirmé.';

  @override
  String get negotiationLinkTripButton => 'Lier un trajet à cette offre';

  @override
  String get negotiationCreateDedicatedTripButton => 'Créer un trajet dédié';

  @override
  String negotiationCompleteAndPayButton(String amount) {
    return 'Compléter & payer $amount';
  }

  @override
  String get negotiationAwaitingPaymentTravelerTitle =>
      'En attente du paiement de l\'expéditeur';

  @override
  String get negotiationAwaitingPaymentTravelerSubtitle =>
      'Vous serez notifié dès qu\'il aura réglé.';

  @override
  String get negotiationAwaitingDepositTravelerTitle =>
      'L\'expéditeur règle par mobile money';

  @override
  String get negotiationAwaitingDepositTravelerSubtitle =>
      'Vous serez notifié dès que le paiement sera confirmé.';

  @override
  String get negotiationDepositInProgressTitle => 'Dépôt mobile money en cours';

  @override
  String get negotiationDepositSubtitleDefault =>
      'Validez le paiement sur votre téléphone.';

  @override
  String get negotiationDepositSubtitleExpired =>
      'Le délai est écoulé, le fil va revenir à « à payer ».';

  @override
  String negotiationDepositSubtitleExpiring(int minutes) {
    return 'Validez le paiement sur votre téléphone. Expire dans $minutes min.';
  }

  @override
  String get negotiationResumePaymentButton => 'Reprendre le paiement';

  @override
  String get negotiationChangePaymentMethodButton =>
      'Changer de moyen de paiement';

  @override
  String get negotiationAwaitingCommissionSenderTitle =>
      'En attente de la confirmation du voyageur';

  @override
  String get negotiationAwaitingCommissionSenderSubtitle =>
      'Votre demande reste ouverte : vous pouvez continuer à recevoir et accepter d\'autres offres tant qu\'il n\'a pas réglé.';

  @override
  String get negotiationCommissionTravelerBannerTitle =>
      'Confirmez votre prise en charge';

  @override
  String negotiationCommissionTravelerBannerSubtitle(String amount) {
    return 'L\'expéditeur a retenu votre offre. Avancez les frais de service Yadony, $amount, sur votre solde avant l\'échéance pour emporter ce colis : l\'expéditeur vous les rembourse dans le paiement en espèces. Sinon, un autre voyageur peut vous doubler.';
  }

  @override
  String get negotiationPayCommissionButton => 'Régler les frais de service';

  @override
  String get negotiationDeclineParcelDialogTitle => 'Renoncer à ce colis ?';

  @override
  String get negotiationDeclineParcelDialogMessage =>
      'La demande sera aussitôt disponible pour un autre voyageur. Cette action est définitive.';

  @override
  String get negotiationDeclineParcelConfirmButton => 'Renoncer';

  @override
  String get negotiationDeclineParcelButton => 'Renoncer à ce colis';

  @override
  String get negotiationAcceptedPaidTitle => 'Demande acceptée et payée';

  @override
  String get negotiationAcceptedTitle => 'Demande acceptée';

  @override
  String get negotiationAcceptedPaidSubtitle =>
      'Vous pouvez passer aux étapes suivantes du suivi.';

  @override
  String get negotiationAcceptedCashSubtitle =>
      'Le paiement se fait en espèces à la remise du colis.';

  @override
  String get negotiationAcceptedOtherSubtitle =>
      'Le paiement se fait à la remise du colis.';

  @override
  String get negotiationViewShipmentButton => 'Voir mon envoi';

  @override
  String get negotiationEndedMessage => 'Cette négociation est terminée';

  @override
  String get negotiationNudgeButton => 'Relancer';

  @override
  String negotiationAutoReminderSentTitle(String name) {
    return 'Rappel envoyé à $name';
  }

  @override
  String get negotiationAutoReminderSentAnonymousTitle => 'Rappel envoyé';

  @override
  String negotiationAutoReminderSentSubtitle(String date, String time) {
    return 'Envoyé automatiquement le $date à $time, faute de réponse.';
  }

  @override
  String negotiationSenderAcceptButton(String amount) {
    return 'Accepter : Vous payez $amount';
  }

  @override
  String get negotiationDeclineButton => 'Rejeter';

  @override
  String negotiationTravelerAcceptButton(String amount) {
    return 'Accepter : Vous recevez $amount';
  }

  @override
  String get negotiationCommissionCountdownExpired => 'Délai écoulé';

  @override
  String negotiationCommissionCountdownHours(int hours, String minutes) {
    return 'Il vous reste ${hours}h ${minutes}min';
  }

  @override
  String negotiationCommissionCountdownMinutes(String minutes, String seconds) {
    return 'Il vous reste $minutes:$seconds';
  }

  @override
  String get negotiationRefuseTripAction => 'Refuser ce trajet';

  @override
  String get negotiationConfirmRefusalButton => 'Confirmer le refus';

  @override
  String get negotiationRefuseTripWarning =>
      'Le voyageur devra proposer un autre trajet. Cette action est irréversible.';

  @override
  String get negotiationRefusalReasonLabel => 'Raison du refus (optionnel)';

  @override
  String get negotiationRefusalReasonHint =>
      'Ex : date incorrecte, trajet annulé…';

  @override
  String get negotiationLinkedTripSheetTitle => 'Trajet lié';

  @override
  String get negotiationTripRouteLabel => 'Itinéraire';

  @override
  String get negotiationTripDepartureDateLabel => 'Date de départ';

  @override
  String get negotiationTripDepartureTimeLabel => 'Heure de départ';

  @override
  String get negotiationTripAvailableWeightLabel => 'Poids disponible';

  @override
  String get negotiationTripPickupAddressLabel => 'Adresse de remise';

  @override
  String get negotiationTripDeliveryAddressLabel => 'Adresse de livraison';

  @override
  String get negotiationTripTravelerNoteLabel => 'Note du voyageur';

  @override
  String get negotiationEndedSnackbar => 'Négociation terminée';

  @override
  String get negotiationRejectedSnackbar => 'Négociation rejetée';

  @override
  String get negotiationGaveUpParcelSnackbar =>
      'Vous avez renoncé à ce colis, il reste disponible pour un autre voyageur.';

  @override
  String get negotiationFallbackTitle => 'Négociation';

  @override
  String get negotiationEndMenuItem => 'Mettre fin à la négociation';

  @override
  String get negotiationEndDialogTitle => 'Mettre fin à cette négociation ?';

  @override
  String get negotiationEndDialogMessage => 'Cette action est définitive.';

  @override
  String get negotiationEndDialogConfirmButton => 'Mettre fin';

  @override
  String get negotiationListTitle => 'Discussions de prix';

  @override
  String get negotiationEmptyTitle => 'Aucune négociation';

  @override
  String get negotiationEmptyDescription =>
      'Vos négociations actives apparaîtront ici dès qu\'un voyageur fait une offre.';

  @override
  String get negotiationEmptySearchTripAction => 'Rechercher un trajet';

  @override
  String get negotiationSearchHint => 'Voyageur, ville…';

  @override
  String negotiationFilterAllCountLabel(int count) {
    return 'Toutes ($count)';
  }

  @override
  String negotiationFilterActiveCountLabel(int count) {
    return 'En cours ($count)';
  }

  @override
  String negotiationFilterTerminalCountLabel(int count) {
    return 'Terminées ($count)';
  }

  @override
  String get negotiationEmptyActiveFilter => 'Aucune négociation en cours';

  @override
  String get negotiationEmptyTerminalFilter => 'Aucune négociation terminée';

  @override
  String get negotiationSourcePillRequest => 'Demande';

  @override
  String negotiationTravelerFallbackWithId(String id) {
    return 'Voyageur $id';
  }

  @override
  String get negotiationStageDealPending => 'accord';

  @override
  String get negotiationStageDepositInProgress => 'dépôt en cours';

  @override
  String get negotiationStageCommissionDue => 'frais de service dus';

  @override
  String get negotiationStagePaid => 'payé';

  @override
  String get negotiationTripCardCounterpartyFallback => 'Interlocuteur';

  @override
  String negotiationTripCardRoundLabel(int round, String timeAgo) {
    return 'Tour $round · $timeAgo';
  }

  @override
  String get negotiationLinkTripScreenTitle => 'Lier un trajet';

  @override
  String get negotiationSelectTripLabel => 'Sélectionner un trajet';

  @override
  String get negotiationConfirmTripLabel => 'Confirmer ce trajet';

  @override
  String get negotiationSelectedTripCount => '1 trajet';

  @override
  String negotiationLinkTripDate(String date) {
    return 'Date de voyage : $date';
  }

  @override
  String negotiationLinkTripKgAvailable(String kg) {
    return '$kg kg dispo';
  }

  @override
  String negotiationAcceptedAtPriceBanner(String amount) {
    return 'Demande acceptée à $amount';
  }

  @override
  String get negotiationSenderChoosesAmong => 'L\'expéditeur choisira parmi';

  @override
  String get errorCommissionConfirmFailedTitle => 'Règlement non confirmé';

  @override
  String get errorCommissionConfirmFailedMessage =>
      'Confirmation du règlement échouée';

  @override
  String get errorCommission3dsInterruptedTitle =>
      'Authentification interrompue';

  @override
  String get errorCommission3dsInterruptedMessage =>
      'Authentification bancaire interrompue';

  @override
  String get errorCommissionFailedTitle => 'Règlement refusé';

  @override
  String get errorCommissionFailedMessage =>
      'Règlement des frais de service refusé';

  @override
  String get errorCommissionFailedNoCardMessage =>
      'Aucune carte enregistrée pour régler les frais de service.';

  @override
  String get errorCommissionFailedCardDeclinedMessage =>
      'Votre carte a été refusée.';

  @override
  String get errorCommissionFailedStripeErrorMessage =>
      'Erreur du service de paiement, réessayez.';

  @override
  String get errorCommissionFailedCardStatusMessage =>
      'Le règlement par carte n\'a pas abouti.';

  @override
  String get bidAcceptConfirmFailed => 'Confirmation échouée';

  @override
  String get bidAcceptBankAuthInterrupted =>
      'Authentification bancaire interrompue';

  @override
  String get bidAcceptRefused => 'Acceptation refusée';

  @override
  String get negotiationMakeOfferTitle => 'Faire une offre';

  @override
  String negotiationMakeOfferTakeAtLabel(String amount) {
    return 'Prendre à $amount';
  }

  @override
  String get negotiationMakeOfferSendButtonLabel => 'Envoyer l\'offre';

  @override
  String get negotiationMakeOfferSelectTravelDate =>
      'Sélectionnez votre date de voyage';

  @override
  String get negotiationMakeOfferSelectTrip =>
      'Sélectionnez ou créez un trajet';

  @override
  String get negotiationMakeOfferYourPriceLabel => 'Votre prix';

  @override
  String get negotiationMakeOfferCapacityLabel => 'Capacité';

  @override
  String get negotiationMakeOfferTravelDateLabel => 'Date de voyage';

  @override
  String negotiationMakeOfferTravelDateHint(
    String start,
    String end,
    String desired,
    int days,
  ) {
    return 'Entre le $start et le $end (demande du $desired ± $days j)';
  }

  @override
  String get negotiationMakeOfferTravelDateHintFlexible =>
      'Date flexible : choisissez le jour de votre départ.';

  @override
  String negotiationMakeOfferTravelDateHintExact(String desired) {
    return 'Le $desired uniquement (date de la demande, sans tolérance)';
  }

  @override
  String get negotiationMakeOfferSelectDatePlaceholder => 'Sélectionner…';

  @override
  String get negotiationMakeOfferMessageLabel => 'Message';

  @override
  String get negotiationMakeOfferMessageOptional => 'optionnel';

  @override
  String get negotiationMakeOfferMessageHint =>
      'Je voyage exactement ce jour-là…';

  @override
  String get negotiationMakeOfferInvalidPrice => 'Invalide';

  @override
  String get negotiationMakeOfferOfferSentSnackbar => 'Offre envoyée';

  @override
  String get negotiationMakeOfferMarketPriceLabel => 'Prix du marché';

  @override
  String get negotiationPaySecurelyTitle => 'Payer en toute sécurité';

  @override
  String get negotiationAcceptOfferTitle => 'Accepter l\'offre';

  @override
  String get negotiationProcessingLabel => 'Traitement…';

  @override
  String negotiationAcceptOfferPayButtonLabel(String amount) {
    return 'Payer ($amount)';
  }

  @override
  String negotiationAcceptOfferConfirmButtonLabel(String amount) {
    return 'Confirmer ($amount)';
  }

  @override
  String get negotiationAcceptOfferPaymentContextTraveler =>
      'Paiement de l\'offre acceptée';

  @override
  String get negotiationAcceptOfferPaymentContextSender =>
      'Paiement de votre offre';

  @override
  String get negotiationOfferAcceptedPaidTitle => 'Offre acceptée et payée !';

  @override
  String get negotiationOfferAcceptedPaidSubtitle =>
      'Votre argent est bloqué et sécurisé, le voyageur ne le reçoit qu\'après confirmation de la livraison. Suivez votre colis depuis le fil.';

  @override
  String get negotiationTrackShipmentCta => 'Voir le suivi';

  @override
  String get negotiationAcceptOfferAgreedSubtitleSender =>
      'Vous êtes d\'accord sur le prix. Le voyageur va confirmer son trajet, puis vous finaliserez les détails de l\'envoi et le règlement depuis le fil.';

  @override
  String get negotiationAcceptOfferAgreedSubtitleTravelerLinked =>
      'Vous êtes d\'accord sur le prix. L\'expéditeur va finaliser les détails de l\'envoi et le règlement, vous serez notifié à chaque étape.';

  @override
  String get negotiationAcceptOfferAgreedSubtitleTravelerUnlinked =>
      'Vous êtes d\'accord sur le prix. Prochaine étape : liez ou créez un trajet pour cette offre afin que l\'expéditeur puisse finaliser le règlement.';

  @override
  String get negotiationAgreementConfirmedTitle => 'Accord confirmé !';

  @override
  String get negotiationGenericErrorSnackbar =>
      'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get negotiationPriceBreakdownPaidBySender =>
      'Prix payé par l\'expéditeur';

  @override
  String get negotiationPriceBreakdownNetTraveler => 'Prix du voyageur';

  @override
  String get negotiationPriceBreakdownYouReceive => 'Vous recevez';

  @override
  String get negotiationPriceBreakdownCashInHand => 'L\'expéditeur vous remet';

  @override
  String get negotiationPriceBreakdownCashFeeFromBalance =>
      'dont frais de service, avancés sur votre solde Yadony';

  @override
  String get negotiationPriceBreakdownYouKeep => 'Pour vous';

  @override
  String get negotiationPriceBreakdownTotalToSettle => 'Total à régler';

  @override
  String get negotiationPriceBreakdownPromoBadge => 'Promo';

  @override
  String negotiationAcceptOfferInfoTraveler(String price) {
    return 'En acceptant, l\'expéditeur effectuera le paiement. Vous recevrez $price à la livraison validée, quel que soit un éventuel code promo utilisé par l\'expéditeur.';
  }

  @override
  String get negotiationAcceptOfferInfoSender =>
      'En confirmant, le paiement est bloqué et sécurisé. Le voyageur reçoit le montant à la livraison validée.';

  @override
  String get negotiationCounterOfferTitle => 'Faire une contre-offre';

  @override
  String negotiationCounterOfferSubtitle(String priceLabel, int round) {
    return '$priceLabel · Round $round/5';
  }

  @override
  String get negotiationCounterOfferYourPriceLabel => 'Votre prix proposé';

  @override
  String get negotiationCounterOfferMessageLabel => 'Message (optionnel)';

  @override
  String get negotiationCounterOfferMessageHint =>
      'Expliquez votre proposition…';

  @override
  String get negotiationRejectTitle => 'Rejeter la négociation';

  @override
  String get negotiationRejectConfirmLabel => 'Confirmer le rejet';

  @override
  String get negotiationRejectReasonLabel => 'Raison (optionnel)';

  @override
  String get negotiationPaymentRecapConfirmAgreementTitle =>
      'Confirmer l\'accord';

  @override
  String get negotiationPaymentRecapMobileMoneyTitle =>
      'Payer par mobile money';

  @override
  String negotiationPaymentRecapPayButtonLabel(String amount) {
    return 'Payer $amount';
  }

  @override
  String negotiationPaymentRecapPayMobileMoneyButton(String amount) {
    return 'Payer $amount par mobile money';
  }

  @override
  String get negotiationPaymentRecapContextConfirm =>
      'Confirmation de l\'accord';

  @override
  String get negotiationPaymentRecapContextSecure => 'Paiement sécurisé';

  @override
  String get negotiationPaymentRecapCashSuccessSubtitle =>
      'Paiement en espèces : vous remettez le montant au voyageur en main propre, à la remise du colis. En cas d\'annulation après la remise, Yadony ne peut pas vous rembourser immédiatement mais s\'assurera que le voyageur vous restitue votre argent.';

  @override
  String get negotiationPaymentRecapCashHandoverLabel =>
      'À remettre au voyageur (en espèces)';

  @override
  String get negotiationPaymentRecapServiceFeeLabel => 'Frais de service';

  @override
  String get negotiationPaymentRecapTravelerPriceLabel => 'Prix du voyageur';

  @override
  String get negotiationPaymentRecapTotalToPayLabel => 'Total à payer';

  @override
  String get negotiationPaymentRecapCashNote =>
      'Remettez le montant total en espèces au voyageur lors de la remise du colis : il comprend les frais de service que le voyageur a avancés sur son solde Yadony.';

  @override
  String get negotiationPaymentRecapMobileMoneyNote =>
      'Une demande de paiement arrive sur le numéro indiqué ci-dessous. Le voyageur reçoit le montant uniquement après confirmation de la livraison.';

  @override
  String get negotiationPaymentRecapSecureNote =>
      'Le montant est bloqué et sécurisé. Le voyageur le reçoit uniquement après confirmation de la livraison.';

  @override
  String get negotiationPaymentRecapCashBannerMessage =>
      'Paiement en main propre à la remise';

  @override
  String get negotiationPaymentRecapMobileMoneyBannerMessage =>
      'Vous validez le paiement sur votre téléphone. Yadony garde l\'argent et ne le verse au voyageur qu\'après confirmation de la livraison.';

  @override
  String get negotiationPaymentRecapSecureBannerMessage =>
      'Sécurisé · bloqué jusqu\'à la livraison';

  @override
  String get negotiationCommissionSettlementTitle => 'Solde insuffisant';

  @override
  String get negotiationCommissionSettlementHint =>
      'Rechargez votre portefeuille ou payez les frais de service directement par carte.';

  @override
  String get negotiationCommissionSettlementTopupButton =>
      'Recharger mon portefeuille';

  @override
  String get negotiationCommissionSettlementPayCardButton => 'Payer par carte';

  @override
  String get negotiationCommissionSettlementAddCardButton =>
      'Ajouter une carte';

  @override
  String get negotiationCardCapabilityRequiredTitle => 'Paiement carte requis';

  @override
  String get negotiationCardCapabilityUnavailableTitle => 'Colis indisponible';

  @override
  String get negotiationCardCapabilityRequiredBody =>
      'L\'expéditeur n\'accepte que le paiement par carte pour ce colis. Activez les paiements par carte pour pouvoir lier ce trajet.';

  @override
  String get negotiationCardCapabilityUnavailableBody =>
      'L\'expéditeur n\'accepte que le paiement par carte pour ce colis. L\'encaissement par carte dépend du pays de résidence indiqué dans votre profil, et non du pays où vous vous trouvez : Stripe ne permet pas encore d\'ouvrir un compte de paiement depuis ce pays. Vous pouvez lier les colis payés en espèces.';

  @override
  String get negotiationCardCapabilityActivateButton =>
      'Activer le paiement carte';

  @override
  String get negotiationCardCapabilityUnderstoodButton => 'J\'ai compris';

  @override
  String get negotiationCardCapabilityCountryMissingBody =>
      'L\'expéditeur n\'accepte que le paiement par carte pour ce colis. Renseignez votre pays de résidence pour activer le paiement carte.';

  @override
  String get negotiationCardCapabilitySetCountryButton => 'Renseigner mon pays';

  @override
  String negotiationCardCapabilityProfileCountry(String country) {
    return 'Votre pays de résidence (profil) : $country';
  }

  @override
  String get negotiationCardCapabilityChangeCountryButton =>
      'Modifier mon pays de résidence';

  @override
  String get requestPublicCardOnlyWarning =>
      'Ce colis n\'accepte que la carte : activez le paiement carte pour le proposer.';

  @override
  String get requestPublicCardOnlyWarningCountryMissing =>
      'Ce colis n\'accepte que la carte : renseignez votre pays de résidence pour activer le paiement carte.';

  @override
  String get requestPublicCardOnlyWarningCountryUnsupported =>
      'Ce colis n\'accepte que la carte. L\'encaissement par carte dépend du pays de résidence indiqué dans votre profil, et non du pays où vous vous trouvez. Stripe ne le permet pas encore depuis ce pays.';

  @override
  String requestPublicCardOnlyWarningResidenceCountry(String country) {
    return 'Ce colis n\'accepte que la carte. L\'encaissement par carte dépend du pays de résidence indiqué dans votre profil ($country), et non du pays où vous vous trouvez. Stripe ne le permet pas encore depuis ce pays.';
  }

  @override
  String negotiationCardRoundShortLabel(int round, String timeAgo) {
    return 'R.$round/5 · $timeAgo';
  }

  @override
  String get negotiationMakeOfferConfidenceHigh => 'élevée';

  @override
  String get negotiationMakeOfferConfidenceMedium => 'moyenne';

  @override
  String get negotiationMakeOfferConfidenceLow => 'faible';

  @override
  String get profileSheetRatingLabel => 'Note';

  @override
  String bidDetailUntil(String date) {
    return 'jusqu\'au $date';
  }

  @override
  String get bidDetailFallbackDestination => 'destination';

  @override
  String get bidDetailReportNoShowConfirmButton => 'Signaler l\'absence';

  @override
  String get bidDetailContestButton => 'Je conteste';

  @override
  String get bidDetailNoShowReportedTitle => '⏳ Absence signalée';

  @override
  String get bidDetailNoShowContestedTitle => '⚖ Absence contestée';

  @override
  String get bidDetailDeliveryNoShowReporterContestedSubtitle =>
      'L\'autre partie conteste votre signalement. Notre équipe examine la demande et vous tiendra informé.';

  @override
  String get bidDetailDeliveryNoShowReporterPendingSubtitle =>
      'Signalement envoyé. L\'autre partie a 24 h pour contester. Notre équipe tranche ensuite.';

  @override
  String get bidDetailDeliveryNoShowContestSentTitle =>
      '⚖ Contestation envoyée';

  @override
  String get bidDetailDeliveryNoShowAlertTitle => '⚠ Une absence est signalée';

  @override
  String get bidDetailDeliveryNoShowContestSentSubtitle =>
      'Votre contestation a été transmise. Notre équipe examine la demande et vous tiendra informé.';

  @override
  String get bidDetailDeliveryNoShowAlertSubtitle =>
      'Une absence à la livraison a été signalée sur cet envoi. Vous pouvez contester si ce signalement est erroné.';

  @override
  String bidDetailDeliveryNoShowAlertSubtitleUntil(String date, String time) {
    return 'Une absence à la livraison a été signalée sur cet envoi. Vous pouvez contester jusqu\'au $date à $time si ce signalement est erroné.';
  }

  @override
  String get bidDetailDeliveryNoShowContestButton => 'Contester ce signalement';

  @override
  String get bidDetailSenderPendingSubtitle =>
      'Vous serez notifié dès sa réponse.';

  @override
  String bidDetailSenderAwaitingPaymentSubtitle(String amount) {
    return 'Votre paiement de $amount sera séquestré jusqu\'à la livraison.';
  }

  @override
  String bidDetailSenderEscrowedSubtitle(String amount) {
    return '$amount séquestrés. En attente de la réponse du voyageur.';
  }

  @override
  String get bidDetailSenderAcceptedInstructions =>
      'Présentez le QR, ou collez-le sur le colis.';

  @override
  String get bidDetailSenderTravelerFallback => 'le voyageur';

  @override
  String bidDetailSenderHandedOverSubtitleWithDate(String date) {
    return 'Embarquement prévu le $date.';
  }

  @override
  String get bidDetailSenderHandedOverSubtitleDefault => 'Colis remis.';

  @override
  String bidDetailSenderInTransitEta(String time, String city) {
    return 'Arrivée prévue $time à $city.';
  }

  @override
  String bidDetailSenderInTransitEnRoute(String city) {
    return 'En route vers $city.';
  }

  @override
  String get bidDetailSenderInTransitTicketNote =>
      'Le code de retrait figure sur votre billet.';

  @override
  String get bidDetailSenderArrivedSubtitleDefault =>
      'Le voyageur est arrivé, les instructions de retrait arrivent bientôt.';

  @override
  String get bidDetailSenderArrivedSubtitleSeeInstructions =>
      'Le voyageur est arrivé. Ses instructions de retrait sont juste en dessous.';

  @override
  String get bidDetailSenderDeliveredSubtitle => 'Paiement libéré au voyageur.';

  @override
  String get bidDetailSenderWindowExpiredTitle =>
      '⚠ Fenêtre de remise dépassée';

  @override
  String bidDetailSenderWindowExpiredSubtitle(String window) {
    return 'Le dépôt était possible $window. Vous pouvez annuler votre demande sans frais. Si le voyageur ne s\'est pas présenté, signalez son absence.';
  }

  @override
  String bidDetailSenderWindowExpiredSubtitleWithFee(String window) {
    return 'Le dépôt était possible $window. Vous pouvez annuler votre demande : des frais d\'annulation peuvent s\'appliquer selon la date de départ. Si le voyageur ne s\'est pas présenté, signalez son absence.';
  }

  @override
  String get bidDetailSenderReportNoShowButton =>
      'Signaler l\'absence du voyageur';

  @override
  String get bidDetailSenderNoShowSheetTitle =>
      'Le voyageur ne s\'est pas présenté ?';

  @override
  String get bidDetailSenderNoShowSheetBody =>
      'Le voyageur ne s\'est pas présenté au point de remise.';

  @override
  String get bidDetailSenderNoShowSheetHint =>
      'Votre envoi sera annulé immédiatement. Si vous avez payé en ligne, vous serez remboursé intégralement.';

  @override
  String get bidDetailSenderContestationExpired => 'Délai expiré';

  @override
  String bidDetailSenderContestCountdown(String timeLeft) {
    return '⏱ Temps pour contester : $timeLeft';
  }

  @override
  String get bidDetailSenderNoShowByTravelerTitle =>
      '⚠ Absence signalée par le voyageur';

  @override
  String get bidDetailSenderNoShowByTravelerSubtitle =>
      'Il indique que vous n\'étiez pas présent au point de remise.';

  @override
  String get bidDetailSenderConfirmNoShowButton => 'Je confirme';

  @override
  String get bidDetailSenderContestSheetTitle => 'Contester l\'absence';

  @override
  String get bidDetailSenderContestConfirmButton => 'Confirmer la contestation';

  @override
  String get bidDetailSenderContestSheetBody =>
      'Vous contestez l\'absence signalée par le voyageur.';

  @override
  String get bidDetailSenderContestSheetHint =>
      'Notre équipe examinera votre demande et vous contactera sous 24 h.';

  @override
  String get bidDetailSenderConfirmSheetTitle => 'Confirmer votre absence';

  @override
  String get bidDetailSenderConfirmSheetButton => 'Confirmer mon absence';

  @override
  String get bidDetailSenderConfirmSheetBody =>
      'En confirmant votre absence, l\'envoi sera annulé et vous ne serez pas débité.';

  @override
  String get bidDetailSenderConfirmSheetBodyWithFee =>
      'En confirmant votre absence, l\'envoi sera annulé. Des frais d\'annulation peuvent être retenus sur votre remboursement selon la date de départ.';

  @override
  String get bidDetailTravelerPendingTitle => '📨 Nouvelle demande d\'envoi';

  @override
  String bidDetailTravelerPendingSubtitle(String amount) {
    return 'Vous gagnez $amount si vous acceptez. Vérifiez le colis ci-dessous, puis acceptez ou refusez.';
  }

  @override
  String get bidDetailTravelerWindowExpiredTitle =>
      '⚠ Date limite de dépôt dépassée';

  @override
  String bidDetailTravelerWindowExpiredSubtitleWithWindow(String window) {
    return 'Le dépôt était possible $window. L\'expéditeur ne s\'est pas présenté ?';
  }

  @override
  String get bidDetailTravelerWindowExpiredSubtitleDefault =>
      'L\'expéditeur ne s\'est pas présenté au point de dépôt ?';

  @override
  String get bidDetailTravelerReportNoShowButton =>
      'Signaler l\'absence de l\'expéditeur';

  @override
  String get bidDetailTravelerNoShowSheetTitle =>
      'L\'expéditeur ne s\'est pas présenté ?';

  @override
  String get bidDetailTravelerNoShowSheetBody =>
      'L\'expéditeur ne s\'est pas présenté au point de remise.';

  @override
  String get bidDetailTravelerNoShowSheetHint =>
      'L\'expéditeur aura 24 h pour contester. Sans réponse de sa part, l\'envoi sera annulé.';

  @override
  String get bidDetailTravelerNoShowContestedSubtitle =>
      'L\'expéditeur conteste votre signalement. Notre équipe examine la demande et vous tiendra informé.';

  @override
  String get bidDetailTravelerNoShowPendingSubtitle =>
      'Signalement envoyé. L\'expéditeur a 24 h pour confirmer ou contester. Sans réponse, l\'envoi sera annulé automatiquement.';

  @override
  String bidDetailTravelerNoShowPendingSubtitleUntil(String date, String time) {
    return 'Signalement envoyé. L\'expéditeur a jusqu\'au $date à $time pour confirmer ou contester. Sans réponse, l\'envoi sera annulé automatiquement.';
  }

  @override
  String get bidDetailGainCashTopLabel => 'Vous encaissez';

  @override
  String bidDetailGainCashAmount(String amount) {
    return '$amount en espèces';
  }

  @override
  String get bidDetailGainCashNote =>
      'Frais de service avancés sur votre solde Yadony, remboursés par l\'expéditeur dans ce montant.';

  @override
  String bidDetailGainCashGrossDetail(String commission, String net) {
    return '$net pour vous + $commission de frais de service, avancés sur votre solde Yadony et remboursés par l\'expéditeur dans ce montant.';
  }

  @override
  String get bidDetailGainCashPill => 'Espèces';

  @override
  String get bidDetailGainReceivedTopLabel => 'Vous avez reçu';

  @override
  String get bidDetailGainMobileMoneyPaidNote =>
      'Versé sur votre compte mobile money.';

  @override
  String get bidDetailGainPaidPill => '● Versé';

  @override
  String get bidDetailGainReceivingTopLabel => 'Vous recevez';

  @override
  String get bidDetailGainMobileMoneyPendingNote =>
      'Versé sur votre compte mobile money à la livraison.';

  @override
  String get bidDetailGainMobileMoneyPill => '📱 mobile money';

  @override
  String get bidDetailGainReceivedPill => '● Reçu';

  @override
  String get bidDetailGainCancelledTopLabel => 'Paiement';

  @override
  String get bidDetailGainCancelledNote => 'Paiement annulé.';

  @override
  String get bidDetailGainEscrowedNote => 'Libéré à la livraison.';

  @override
  String get bidDetailGainEscrowedPill => '🔒 séquestré';

  @override
  String get bidDetailCardDeclinedTitle => 'Paiement refusé';

  @override
  String get bidDetailCardDeclinedHint =>
      'Changez votre carte des frais de service pour accepter cette demande.';

  @override
  String get bidDetailChangeCommissionCard =>
      'Changer ma carte des frais de service';

  @override
  String get bidDetailInsufficientBalanceTitle => 'Solde insuffisant';

  @override
  String get bidDetailInsufficientBalanceHint =>
      'Rechargez votre portefeuille ou payez les frais de service directement par carte.';

  @override
  String get bidDetailTopupWallet => 'Recharger mon portefeuille';

  @override
  String get bidDetailPayByCard => 'Payer par carte';

  @override
  String get bidDetailAddCard => 'Ajouter une carte';

  @override
  String get bidDetailAcceptedSetHandoverWindow =>
      'Demande acceptée ! Définissez maintenant la fenêtre de remise.';

  @override
  String get bidDetailTravelerNoShowReportedSnackbar =>
      'Absence du voyageur signalée : votre envoi est annulé.';

  @override
  String get bidDetailNoShowReportedSnackbar =>
      'Absence signalée. L\'expéditeur a 24 h pour contester.';

  @override
  String get bidDetailDeliveryNoShowReportedSnackbar =>
      'Absence signalée. L\'autre partie a 24 h pour contester.';

  @override
  String get bidDetailContestSentSnackbar =>
      'Contestation envoyée. Notre équipe va examiner votre demande.';

  @override
  String get bidDetailNoShowConfirmedSnackbar =>
      'Absence confirmée. L\'envoi a été annulé, vous ne serez pas débité.';

  @override
  String get bidDetailNoShowConfirmedSnackbarWithFee =>
      'Absence confirmée. L\'envoi a été annulé.';

  @override
  String get bidDetailCancelledAfterHandoverSnackbar =>
      'Trajet annulé. Restituez le colis sous 3 jours avec le code de retour.';

  @override
  String get bidDetailReturnConfirmedSnackbar =>
      'Retour confirmé. Le colis a bien été restitué.';

  @override
  String get bidDetailAcceptedSnackbar => 'Demande acceptée !';

  @override
  String get bidDetailRejectedSnackbar => 'Demande refusée.';

  @override
  String get bidDetailPresenceConfirmedSnackbar => 'Présence confirmée !';

  @override
  String get bidDetailCancelledSnackbar =>
      'Demande annulée. L\'expéditeur sera remboursé.';

  @override
  String get bidDetailDeletedSnackbar => 'Demande supprimée.';

  @override
  String get bidDetailGoneTitle => 'Cette demande n\'existe plus';

  @override
  String get bidDetailGoneBody =>
      'Elle a été annulée puis retirée. Vos colis en cours sont dans Mes envois.';

  @override
  String get bidDetailGoneAction => 'Voir mes envois';

  @override
  String get bidDetailShareTracking => 'Partager le suivi';

  @override
  String get bidDetailOptionsTitle => 'Options';

  @override
  String get bidDetailDeclineRequestTitle => 'Refuser la demande';

  @override
  String get bidDetailDeclineRequestSubtitle =>
      'Choisissez le motif : l\'expéditeur le verra.';

  @override
  String get bidDetailConfirmDecline => 'Confirmer le refus';

  @override
  String get bidRejectionReasonNoCapacity => 'Plus assez de place';

  @override
  String get bidRejectionReasonContentNotAccepted =>
      'Contenu du colis non accepté';

  @override
  String get bidRejectionReasonHandoverNotPossible =>
      'Remise impossible (lieu ou horaire)';

  @override
  String get bidRejectionReasonTripChanged => 'Changement de voyage';

  @override
  String get bidRejectionReasonOther => 'Autre raison';

  @override
  String bidRejectionReasonShown(String reason) {
    return 'Motif du voyageur : $reason';
  }

  @override
  String get bidDetailConfirmPresence => 'Confirmer ma présence';

  @override
  String get bidDetailPayMyShipment => 'Payer mon envoi';

  @override
  String get bidDetailDeleteRequest => 'Supprimer cette demande';

  @override
  String get bidDetailDeleteRejectedBody =>
      'Cette demande refusée sera retirée définitivement de votre liste.';

  @override
  String get bidDetailReportTripLabel => 'Signaler ce trajet';

  @override
  String get bidDetailReportSubtitle =>
      'Signaler un problème au support Yadony';

  @override
  String get bidDetailContactTravelerLabel => 'Contacter le voyageur';

  @override
  String get bidDetailContactTravelerSubtitle =>
      'Envoyer un message au voyageur';

  @override
  String get bidDetailShareTrackingSubtitle =>
      'Envoyer le lien de suivi au destinataire';

  @override
  String get bidDetailCancelRefundAutoSubtitle =>
      'Votre paiement sera remboursé automatiquement';

  @override
  String get bidDetailCancelRefundAutoSubtitleWithFee =>
      'Remboursement automatique, moins d\'éventuels frais d\'annulation';

  @override
  String get bidDetailCancelAfterHandoverOptionSubtitle =>
      'Remboursement intégral · vous récupérez votre colis';

  @override
  String get bidDetailCancelAfterHandoverOptionSubtitleWithFee =>
      'Vous récupérez votre colis · frais d\'annulation possibles';

  @override
  String get bidDetailRemoveFromHistorySubtitle =>
      'Retirer définitivement de votre historique';

  @override
  String get bidDetailCancelConfirmBody =>
      'Voulez-vous vraiment annuler votre demande d\'envoi ? Cette action est définitive.';

  @override
  String get bidDetailNo => 'Non';

  @override
  String get bidDetailConfirmCancelButton => 'Oui, annuler';

  @override
  String get bidDetailCancelAfterHandoverTitle => 'Annuler après remise ?';

  @override
  String get bidDetailCancelAfterHandoverBody =>
      'Le colis est déjà chez le voyageur. Vous serez intégralement remboursé et récupérerez votre colis : le voyageur confirmera la restitution en saisissant votre code de retour.';

  @override
  String get bidDetailCancelAfterHandoverBodyWithFee =>
      'Le colis est déjà chez le voyageur. Vous récupérerez votre colis : le voyageur confirmera la restitution en saisissant votre code de retour.';

  @override
  String get bidDetailCancelAfterHandoverBodyUnknownFee =>
      'Le colis est déjà chez le voyageur. Vous serez remboursé, moins d\'éventuels frais d\'annulation, et récupérerez votre colis : le voyageur confirmera la restitution en saisissant votre code de retour.';

  @override
  String cancelFeeRetained(String fee) {
    return 'Des frais d\'annulation de $fee seront retenus.';
  }

  @override
  String cancelFeeRefunded(String refund) {
    return 'Vous serez remboursé de $refund.';
  }

  @override
  String cancelFeeReasonDays(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'Le trajet part dans $days jours : les frais sont de $percent % du montant payé.',
      one:
          'Le trajet part dans 1 jour : les frais sont de $percent % du montant payé.',
    );
    return '$_temp0';
  }

  @override
  String cancelFeeReasonHours(int hours, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Le trajet part dans $hours heures : les frais sont de $percent % du montant payé.',
      one:
          'Le trajet part dans 1 heure : les frais sont de $percent % du montant payé.',
    );
    return '$_temp0';
  }

  @override
  String cancelFeeReasonSoon(int percent) {
    return 'Le trajet part dans moins d\'une heure : les frais sont de $percent % du montant payé.';
  }

  @override
  String cancelFeeReasonRate(int percent) {
    return 'Les frais sont de $percent % du montant payé.';
  }

  @override
  String get cancelFeeLaterCostsMore => 'Annuler plus tard coûte plus cher.';

  @override
  String cancelFeeLeavesInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Le trajet part dans $days jours.',
      one: 'Le trajet part dans 1 jour.',
    );
    return '$_temp0';
  }

  @override
  String cancelFeeLeavesInHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Le trajet part dans $hours heures.',
      one: 'Le trajet part dans 1 heure.',
    );
    return '$_temp0';
  }

  @override
  String get cancelFeeLeavesSoon => 'Le trajet part dans moins d\'une heure.';

  @override
  String cancelFeeCapped(String fee) {
    return 'Frais plafonnés à $fee par colis.';
  }

  @override
  String get cancelFeeRecheckFailed =>
      'Le montant n\'a pas pu être relu et a pu augmenter. Confirmez de nouveau pour annuler.';

  @override
  String get cancelFeeIncreased =>
      'Les frais viennent d\'augmenter. Vérifiez le montant avant de confirmer.';

  @override
  String get bidDetailMoreDetails => 'Plus de détails';

  @override
  String get bidDetailSectionTodo => 'À traiter';

  @override
  String get bidDetailSectionShipment => 'Votre envoi';

  @override
  String get senderTileSuivi => 'Suivi';

  @override
  String get senderTileLieux => 'Lieux';

  @override
  String get senderTileColis => 'Colis et destinataire';

  @override
  String senderTileColisSubtitle(String weight, String recipient) {
    return '$weight · pour $recipient';
  }

  @override
  String get senderTileDetailsSubtitle => 'Référence, dépôt, lien de suivi';

  @override
  String get senderTilePrevenirCode => 'Envoyer le code de retrait';

  @override
  String get senderTilePrevenirLink => 'Envoyer le lien de suivi';

  @override
  String get senderTileBadgeCodeReady => 'Code prêt';

  @override
  String get senderTileBadgeCurrentStep => 'Étape en cours';

  @override
  String get todoTileBadgeReplyNeeded => 'Réponse attendue';

  @override
  String get senderTodoAmendmentBadgePending => 'En attente';

  @override
  String get senderTodoAmendmentBadgePaymentDue => 'Paiement attendu';

  @override
  String travelerTodoSupplementSummary(String amount) {
    return '$amount de frais à valider';
  }

  @override
  String get senderTodoRecipientSummary => 'A refusé le colis';

  @override
  String get senderTodoRecipientRequested => 'Le voyageur en demande un autre';

  @override
  String senderTodoRescheduleSummary(String deadline) {
    return 'Répondre avant le $deadline';
  }

  @override
  String get senderTodoRescheduleChoice => 'Garder ou annuler sans frais';

  @override
  String senderTodoAmendmentSummary(String weight, String amount) {
    return '$weight en plus · $amount';
  }

  @override
  String senderTodoAmendmentAmount(String amount) {
    return '$amount en plus';
  }

  @override
  String get bidDetailSectionTransport => 'Votre transport';

  @override
  String get travelerTileBadgeTodo => 'À traiter';

  @override
  String get travelerTileLieux => 'Lieux';

  @override
  String travelerTileLieuxDropoff(String place) {
    return 'Remise à $place';
  }

  @override
  String travelerTileLieuxDeadline(String date, String time) {
    return 'Dépôt avant le $date à $time';
  }

  @override
  String travelerTileLieuxPickup(String place) {
    return 'Récupération à $place';
  }

  @override
  String get travelerTileColis => 'Colis et destinataire';

  @override
  String travelerTileColisSubtitle(String weight, String recipient) {
    return '$weight · pour $recipient';
  }

  @override
  String get travelerTileDetailsSubtitle => 'Référence, dépôt, trajet';

  @override
  String get bidDetailSectionDropoff => 'Dépôt du colis';

  @override
  String get bidDetailLocationLabel => 'Lieu';

  @override
  String get bidDetailHandoverStatusLabel => 'Remise';

  @override
  String get bidDetailPresenceConfirmedLabel => 'Présence confirmée';

  @override
  String get bidDetailParcelHandedOverValue => 'Colis remis ✓';

  @override
  String get bidDetailYesValue => 'Oui ✓';

  @override
  String get bidDetailNotYetValue => 'Non encore';

  @override
  String get bidDetailPricePerKgLabel => 'Tarif par kg';

  @override
  String get bidDetailSectionTrackingLink => 'Lien de suivi';

  @override
  String get bidDetailSectionLegal => 'Responsabilité légale';

  @override
  String get bidDetailDisclaimerSignedNoDate => 'Disclaimer signé';

  @override
  String bidDetailDisclaimerSignedCompact(String date, String time) {
    return 'Disclaimer signé le $date $time';
  }

  @override
  String get bidDetailContactSenderLabel => 'Contacter l\'expéditeur';

  @override
  String get bidDetailContactSenderSubtitle =>
      'Envoyer un message à l\'expéditeur';

  @override
  String get bidDetailParcelDetailsLabel => 'Détails du colis';

  @override
  String get bidDetailParcelDetailsSubtitle =>
      'Voir les informations du colis et du destinataire';

  @override
  String get bidDetailReportSenderLabel => 'Signaler l\'expéditeur';

  @override
  String get bidDetailCancelTransportLabel => 'Annuler ce transport';

  @override
  String get bidDetailCancelTransportHandedOverSubtitle =>
      'Vous devrez restituer le colis sous 3 jours';

  @override
  String get bidDetailCancelTransportAcceptedSubtitle =>
      'L\'expéditeur sera remboursé automatiquement';

  @override
  String get bidDetailRefuseParcelLabel => 'Le colis ne correspond pas';

  @override
  String get bidDetailRefuseParcelSubtitle =>
      'Refusez-le sans pénalité, l\'expéditeur est remboursé';

  @override
  String get parcelRefusalTitle => 'Refuser le colis';

  @override
  String get parcelRefusalIntro =>
      'Le colis ne correspond pas à ce que l\'expéditeur a déclaré ? Refusez-le : vous ne le transportez pas et vous n\'êtes pas pénalisé.';

  @override
  String get parcelRefusalDeclaredTitle => 'Déclaré par l\'expéditeur';

  @override
  String parcelRefusalDeclaredWeight(String weight) {
    return 'Poids : $weight kg';
  }

  @override
  String get parcelRefusalReasonLabel => 'Ce qui ne va pas';

  @override
  String get parcelRefusalReasonContentMismatch =>
      'Contenu différent de la déclaration';

  @override
  String get parcelRefusalReasonContentMismatchHint =>
      'Ex. un téléphone déclaré comme 1 kg de vêtements';

  @override
  String get parcelRefusalReasonOverweight =>
      'Poids supérieur à la déclaration';

  @override
  String get parcelRefusalReasonProhibited => 'Objet interdit';

  @override
  String get parcelRefusalReasonProhibitedHint =>
      'Ou un contenu que vous refusez sur ce trajet';

  @override
  String get parcelRefusalReasonOther => 'Autre raison';

  @override
  String get parcelRefusalDetailsLabel => 'Précisions';

  @override
  String get parcelRefusalDetailsHint =>
      'Ce que vous avez constaté (facultatif)';

  @override
  String get parcelRefusalDetailsRequiredHint =>
      'Expliquez ce que vous avez constaté';

  @override
  String get parcelRefusalPhotoLabel => 'Photo du colis';

  @override
  String get parcelRefusalPhotoHelp =>
      'Obligatoire : elle sert de preuve en cas de désaccord.';

  @override
  String get parcelRefusalTakePhoto => 'Prendre une photo';

  @override
  String get parcelRefusalRetakePhoto => 'Reprendre la photo';

  @override
  String get parcelRefusalRemovePhoto => 'Retirer la photo';

  @override
  String get parcelRefusalPhotoFailed =>
      'Cette photo n\'a pas pu être lue. Réessayez.';

  @override
  String get parcelRefusalConsequences =>
      'L\'expéditeur est prévenu et remboursé intégralement. Des refus répétés suspendent son compte.';

  @override
  String get parcelRefusalCashNotice =>
      'Paiement en espèces : rendez à l\'expéditeur l\'argent qu\'il vous a déjà remis. Les frais de service Yadony déjà réglés vous sont rendus.';

  @override
  String get parcelRefusalHandedOverNotice =>
      'Vous avez déjà scanné ce colis : rendez-le à l\'expéditeur sur place.';

  @override
  String get parcelRefusalSubmit => 'Refuser le colis';

  @override
  String get parcelRefusalSuccess =>
      'Colis refusé. L\'expéditeur est prévenu et remboursé.';

  @override
  String get parcelRefusalSuccessCash =>
      'Colis refusé. L\'expéditeur est prévenu.';

  @override
  String get bidDetailPayByMobileMoney => 'Payer par mobile money';

  @override
  String get bidDetailShowPickupQr => 'Afficher le QR de remise';

  @override
  String get bidDetailTrackParcel => 'Suivi du colis';

  @override
  String get bidDetailRateTraveler => 'Noter le voyageur';

  @override
  String get bidDetailDeleteRequestQuestionTitle => 'Supprimer cette demande ?';

  @override
  String get bidDetailDeleteRequestDefaultBody =>
      'Elle sera retirée définitivement de votre historique.';

  @override
  String get bidDetailAwaitingSenderMobileMoneyPayment =>
      'En attente du paiement de l\'expéditeur (mobile money).';

  @override
  String get bidDetailScanParcelQr => 'Lire le QR du colis';

  @override
  String get bidDetailScanTransitLabel => 'Scanner le transit';

  @override
  String get bidDetailScanTransitSubtitle =>
      'Étape facultative : enregistrer le passage du colis.';

  @override
  String get bidDetailScanPending => 'Scan en attente';

  @override
  String get bidDetailHandoverLockedLabel => 'Disponible au départ';

  @override
  String get bidDetailConfirmHandover => 'Valider la remise';

  @override
  String get bidDetailQrSheetTitle => 'QR du colis';

  @override
  String get bidDetailQrSaveErrorSnackbar =>
      'Impossible d\'enregistrer l\'image';

  @override
  String get bidDetailQrSavedSnackbar =>
      'QR code enregistré dans votre galerie';

  @override
  String get bidDetailQrShareSubject => 'QR du colis Yadony';

  @override
  String get bidDetailQrShareText => 'QR à présenter ou à coller sur le colis.';

  @override
  String get bidDetailQrShareErrorSnackbar =>
      'Impossible de partager le QR code';

  @override
  String get bidDetailQrInstructions =>
      'Lu par le voyageur à la remise, puis à chaque étape jusqu\'au retrait. Vous pouvez aussi l\'imprimer et le coller sur le colis.';

  @override
  String get bidDetailReturnCodeTitle => 'Code de retour';

  @override
  String get bidDetailReturnCodeSubtitle =>
      'À communiquer au voyageur en récupérant votre colis';

  @override
  String get bidDetailReturnCodeCopiedSnackbar => 'Code copié';

  @override
  String get bidDetailReturnCopyCode => 'Copier le code';

  @override
  String bidDetailReturnDeadlineHint(String date) {
    return 'Le voyageur doit vous restituer le colis avant le $date. Donnez-lui ce code uniquement en récupérant votre colis.';
  }

  @override
  String get bidDetailReturnNoDeadlineHint =>
      'Donnez ce code au voyageur uniquement en récupérant votre colis.';

  @override
  String get bidDetailReturnedTitle => 'Colis restitué';

  @override
  String get bidDetailReturnedSubtitle =>
      'Le voyageur a confirmé vous avoir restitué le colis.';

  @override
  String get bidDetailReturnEntryTitle => 'Confirmer le retour';

  @override
  String get bidDetailReturnEntrySubtitle =>
      'Saisissez le code de retour fourni par l\'expéditeur';

  @override
  String get bidDetailReturnConfirmButton => 'Confirmer la restitution';

  @override
  String get bidDetailReturnConfirmHint =>
      'En confirmant, vous déclarez avoir restitué le colis à l\'expéditeur.';

  @override
  String get ticketPickupCode => 'Code de retrait';

  @override
  String get bidDetailPaymentCardTitle => 'Paiement';

  @override
  String bidDetailMobileMoneySecuredLabel(String amount) {
    return 'Paiement mobile money, gardé en sécurité par Yadony jusqu\'à la livraison : $amount';
  }

  @override
  String get bidDetailMobileMoneyBadge => 'Mobile money';

  @override
  String bidDetailCashAtDropoffAmountLabel(String amount) {
    return 'À régler en espèces à la remise : $amount';
  }

  @override
  String get bidDetailCashBadge => 'Espèces';

  @override
  String get bidDetailPaymentReleasedLabel => 'Paiement libéré ✓';

  @override
  String bidDetailAmountRefundedLabel(String amount) {
    return '$amount remboursé';
  }

  @override
  String bidDetailEscrowedUntilDeliveryLabel(String amount) {
    return '$amount séquestré : libéré à la livraison';
  }

  @override
  String get bidDetailPaymentFailedLabel => 'Paiement échoué';

  @override
  String bidDetailPaymentToPayLabel(String amount) {
    return '$amount à régler';
  }

  @override
  String bidDetailShareTrackingMessage(String url) {
    return 'Suivez votre colis Yadony en temps réel :\n$url';
  }

  @override
  String recipientNotifyTitle(String name) {
    return 'Prévenir $name';
  }

  @override
  String get recipientNotifyFallbackName => 'le destinataire';

  @override
  String recipientNotifyBodyLink(String name) {
    return 'Envoyez le lien de suivi sur WhatsApp : $name suivra le colis en temps réel, sans créer de compte.';
  }

  @override
  String recipientNotifyBodyCode(String name) {
    return 'Le code de retrait est prêt. Envoyez-le à $name : le voyageur le demandera à la remise du colis.';
  }

  @override
  String recipientNotifyBodyCodeDelivery(String name) {
    return 'Le code de retrait est prêt. Envoyez-le à $name : le voyageur le demandera à la livraison.';
  }

  @override
  String get recipientNotifyButtonLink => 'Prévenir sur WhatsApp';

  @override
  String get recipientNotifyButtonCode => 'Envoyer le code sur WhatsApp';

  @override
  String recipientNotifyGreeting(String name) {
    return 'Bonjour $name,';
  }

  @override
  String get recipientNotifyGreetingAnonymous => 'Bonjour,';

  @override
  String recipientNotifyRoute(String from, String to) {
    return ' ($from → $to)';
  }

  @override
  String recipientNotifyMessageLink(String route, String url) {
    return 'je vous envoie un colis avec Yadony$route. Suivez son trajet en temps réel : $url';
  }

  @override
  String recipientNotifyMessageCode(String route, String code, String url) {
    return 'pour votre colis Yadony$route, le voyageur vous demandera ce code à la remise : $code\nSuivi en temps réel : $url';
  }

  @override
  String recipientNotifyMessageCodeDelivery(
    String route,
    String code,
    String url,
  ) {
    return 'pour votre colis Yadony$route, le voyageur vous demandera ce code à la livraison : $code\nSuivi en temps réel : $url';
  }

  @override
  String recipientNotifyCashLine(String amount) {
    return 'Prévoyez $amount en espèces pour le voyageur, à la livraison.';
  }

  @override
  String get recipientNotifyMessageInvite =>
      'Téléchargez Yadony pour suivre vos colis et en envoyer à votre tour : https://yadony.com';

  @override
  String bidDetailTrackingShareSubject(String number) {
    return 'Suivi de colis Yadony · $number';
  }

  @override
  String get bidSenderRoleTag => 'Expéditeur';

  @override
  String get bidDetailRatingSentBadge => 'Évaluation envoyée';

  @override
  String get bidDetailParcelRecipientTitle => 'Colis & destinataire';

  @override
  String get bidDetailCancelRequestLabel => 'Annuler la demande';

  @override
  String get bidDetailParcelLabel => 'Colis';

  @override
  String bidDetailParcelWeightWithAdded(String total, String added) {
    return '$total (dont $added en plus)';
  }

  @override
  String get bidDetailRecipientLabel => 'Destinataire';

  @override
  String get bidDetailPhoneLabel => 'Téléphone';

  @override
  String get bidDetailDescriptionLabel => 'Description';

  @override
  String get bidDetailCopyTrackingLinkButton => 'Copier le lien';

  @override
  String get bidDetailTrackingLinkCopiedMessage => 'Lien copié';

  @override
  String get bidDetailAcceptRequestButton => 'Accepter';

  @override
  String get bidDetailDeclineRequestButton => 'Refuser';

  @override
  String get bidDetailAskQuestionButton => 'Poser une question';

  @override
  String get ticketReturnCodeButton => 'Code de retour';

  @override
  String get ticketConfirmReturnButton => 'Confirmer le retour';

  @override
  String get ticketParcelReturnedLabel => 'Colis restitué';

  @override
  String get ticketViewAlternativeTripsButton => 'Voir les trajets alternatifs';

  @override
  String get ticketQrButtonCompact => 'QR du colis';

  @override
  String get ticketQrButtonSubtitle => 'À présenter ou coller sur le colis';

  @override
  String get ticketAwaitingTravelerConfirmation =>
      'En attente de confirmation du voyageur';

  @override
  String get ticketAwaitingSenderCardPayment => 'En attente de votre paiement';

  @override
  String get ticketSenderAwaitingMobileMoneyHint =>
      'Le voyageur a accepté : payez par mobile money depuis le bouton en bas pour sécuriser votre envoi.';

  @override
  String get ticketTravelerAwaitingPayment =>
      'En attente du paiement de l\'expéditeur';

  @override
  String get ticketParcelDeliveredLabel => 'Colis livré';

  @override
  String get ticketRequestClosedMessage => 'Cette demande est terminée.';

  @override
  String get ticketClosedNoShowReason => 'Absence constatée';

  @override
  String get ticketClosedParcelRefusedReason => 'Colis refusé à la remise';

  @override
  String get ticketClosedParcelRefusedReasonSender =>
      'Le voyageur a refusé le colis à la remise';

  @override
  String get ticketClosedExpiredReason => 'Demande expirée';

  @override
  String get ticketHandoverDeadlineExpiredTitle =>
      'Date limite de dépôt passée';

  @override
  String get ticketHandoverDeadlineExpiredSender =>
      'La date limite de dépôt est passée : demande annulée. Tout paiement vous est remboursé intégralement.';

  @override
  String get ticketHandoverDeadlineExpiredTraveler =>
      'La date limite de dépôt est passée : demande annulée.';

  @override
  String get ticketMiniStatWeightLabel => 'Poids';

  @override
  String get ticketMiniStatCategoryLabel => 'Type';

  @override
  String get ticketCopyCodeButton => 'Copier le code';

  @override
  String get ticketCodeCopiedSnackbar => 'Code copié';

  @override
  String get ticketUpdatingLabel => 'Mise à jour…';

  @override
  String get ticketHideCodeFromTrackingPageButton =>
      'Retirer le code de la page de suivi';

  @override
  String get ticketShowCodeOnTrackingPageButton =>
      'Mettre le code sur la page de suivi';

  @override
  String get ticketCodeVisibleOnTrackingPageLabel =>
      'Code visible sur la page de suivi';

  @override
  String get ticketRegeneratingLabel => 'Régénération…';

  @override
  String ticketRegenerateAvailableInLabel(String remaining) {
    return 'Disponible dans $remaining';
  }

  @override
  String get ticketRegenerateCodeButton => 'Régénérer le code';

  @override
  String ticketRegenerateLimitReachedMessage(String remaining) {
    return 'Limite de 5 régénérations atteinte. Le bouton se réactivera automatiquement dans $remaining.';
  }

  @override
  String get ticketShareCodeManuallyHint =>
      'Transmettez ce code à votre destinataire par vos propres moyens (SMS, WhatsApp…). Ne le donnez pas au voyageur : il le demandera au destinataire au moment de la remise.';

  @override
  String get ticketStatusAwaitingPaymentSenderLabel => 'À payer';

  @override
  String get ticketStatusAwaitingPaymentTravelerLabel => 'Paiement en attente';

  @override
  String get ticketStatusPendingLabel => 'En attente';

  @override
  String get ticketStatusAcceptedLabel => 'Confirmé';

  @override
  String get ticketStatusHandedOverLabel => 'En route';

  @override
  String get ticketStatusInTransitLabel => 'En transit';

  @override
  String get ticketStatusArrivedLabel => 'Arrivé';

  @override
  String get ticketStatusDeliveredLabel => 'Livré';

  @override
  String get ticketStatusRejectedLabel => 'Refusé';

  @override
  String get ticketStatusCancelledLabel => 'Annulé';

  @override
  String get ticketStatusNoShowLabel => 'Absent';

  @override
  String get ticketStatusParcelRefusedLabel => 'Colis refusé';

  @override
  String get ticketStatusExpiredLabel => 'Expiré';

  @override
  String ticketShareTrackingMessage(String trackingNumber) {
    return 'Suivez mon colis Yadony #$trackingNumber';
  }

  @override
  String ticketShareTrackingMessageWithLink(
    String trackingNumber,
    String link,
  ) {
    return 'Suivez mon colis Yadony #$trackingNumber en temps réel :\n$link';
  }

  @override
  String get ticketTrackingNumberSectionLabel => 'Numéro de suivi';

  @override
  String get ticketTrackingNumberCopiedSnackbar => 'Numéro copié';

  @override
  String get ticketHeaderTagline => 'YADONY · TRANSPORT DE COLIS';

  @override
  String get ticketDepartureLabel => 'Départ';

  @override
  String get ticketArrivalLabel => 'Arrivée';

  @override
  String get shipmentBadgeInTransit => 'En transit';

  @override
  String get shipmentBadgeArrived => 'Arrivé';

  @override
  String get shipmentBadgeHandedOver => 'Remis';

  @override
  String get shipmentBadgeToHandOver => 'À remettre';

  @override
  String get shipmentBadgeWaiting => 'En attente';

  @override
  String get shipmentBadgeDelivered => 'Livré';

  @override
  String get shipmentBadgeCancelled => 'Annulé';

  @override
  String get shipmentBadgeRejected => 'Refusé';

  @override
  String get shipmentBadgeNoShow => 'Absent';

  @override
  String get shipmentBadgeExpired => 'Expiré';

  @override
  String get shipmentBadgeParcelRefused => 'Colis refusé';

  @override
  String get shipmentBadgeReturnPending => 'Retour en cours';

  @override
  String get shipmentStepAcceptedLabel => 'Remise au voyageur à venir';

  @override
  String get shipmentStepHandedOverLabel => 'Colis remis au voyageur';

  @override
  String shipmentStepInTransitLabel(String city) {
    return 'En route vers $city';
  }

  @override
  String get shipmentDestinationFallback => 'destination';

  @override
  String get shipmentStepArrivedLabel => 'Arrivé, prêt à être récupéré';

  @override
  String get shipmentStepDeliveredLabel => 'Livré à destination';

  @override
  String get shipmentCtaTrackParcel => 'Suivre le colis →';

  @override
  String get shipmentCtaViewQr => 'Voir le QR →';

  @override
  String get shipmentCtaDetails => 'Détails →';

  @override
  String shipmentParcelWeightLabel(String weight) {
    return 'Colis $weight';
  }

  @override
  String shipmentParcelWeightForRecipientLabel(
    String weight,
    String recipient,
  ) {
    return 'Colis $weight · pour $recipient';
  }

  @override
  String get shipmentStepperHandedOverLabel => 'Remis';

  @override
  String get shipmentStepperOnTheWayLabel => 'En route';

  @override
  String get shipmentStepperArrivedLabel => 'Arrivé';

  @override
  String get shipmentStepperDeliveryLabel => 'Livraison';

  @override
  String get shipmentStatusFilterTitle => 'Filtrer par statut';

  @override
  String shipmentStatusFilterApplyWithCount(int count) {
    return 'Appliquer ($count)';
  }

  @override
  String get shipmentGroupInProgress => 'En cours';

  @override
  String get shipmentGroupWaiting => 'En attente';

  @override
  String get shipmentGroupDelivered => 'Livrés';

  @override
  String get shipmentGroupNotCompleted => 'Non aboutis';

  @override
  String get shipmentStatusToHandOverOption => 'À remettre';

  @override
  String get shipmentStatusHandedOverOption => 'Remis';

  @override
  String get shipmentStatusInTransitOption => 'En transit';

  @override
  String get shipmentStatusArrivedOption => 'Arrivé';

  @override
  String get shipmentStatusAwaitingPaymentOption => 'À payer';

  @override
  String get shipmentStatusPaidOption => 'Payé';

  @override
  String get shipmentStatusDeliveredOption => 'Livré';

  @override
  String get shipmentStatusCancelledOption => 'Annulé';

  @override
  String get shipmentStatusRejectedOption => 'Refusé';

  @override
  String get shipmentStatusParcelRefusedOption => 'Colis refusé';

  @override
  String get shipmentStatusNoShowOption => 'Absent';

  @override
  String get shipmentStatusExpiredOption => 'Expiré';

  @override
  String get shipmentPeriodFilterTitle => 'Filtrer par période';

  @override
  String get shipmentPeriodBasisDepartureLabel => 'Date de départ';

  @override
  String get shipmentPeriodBasisCreationLabel => 'Date de création';

  @override
  String get shipmentPeriodLast3MonthsLabel => '3 derniers mois';

  @override
  String get shipmentPeriodThisYearLabel => 'Cette année';

  @override
  String get shipmentPeriodAllLabel => 'Tout';

  @override
  String get shipmentPeriodCustomLabel => 'Personnalisé';

  @override
  String get shipmentPeriodCustomSelectedLabel => 'Personnalisé ✓';

  @override
  String shipmentReimbursementInfoMessage(String cap) {
    return 'En cas de perte confirmée après recherche, Yadony rembourse jusqu\'à $cap € sous conditions.';
  }

  @override
  String get shipmentReimbursementSeeConditionsButton => 'Voir conditions';

  @override
  String get shipmentSearchFieldHint => 'Ville, destinataire, voyageur…';

  @override
  String shipmentResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '$count résultat',
    );
    return '$_temp0';
  }

  @override
  String get shipmentClearAllFiltersLabel => 'Tout effacer';

  @override
  String get shipmentDeletedSnackbar => 'Envoi supprimé';

  @override
  String get shipmentDeleteConfirmTitle => 'Supprimer cet envoi ?';

  @override
  String get shipmentDeleteConfirmMessage =>
      'Il sera retiré de votre historique. Cette action est irréversible.';

  @override
  String get shipmentEmptyTitle => 'Aucun envoi pour l\'instant';

  @override
  String get shipmentEmptyDescription =>
      'Trouvez un voyageur et envoyez votre colis vers l\'Afrique.';

  @override
  String get shipmentEmptySearchTripAction => 'Rechercher un trajet';

  @override
  String get shipmentFilteredEmptyMessage =>
      'Aucun envoi ne correspond à vos filtres';

  @override
  String get shipmentLoadErrorTitle => 'Erreur de chargement';

  @override
  String get shipmentMesColisHeaderTitle => 'Mes colis';

  @override
  String get shipmentTabEnRouteLabel => 'En route';

  @override
  String get shipmentTabPubliesLabel => 'Publiés';

  @override
  String get bidListFilterToReview => 'À traiter';

  @override
  String get bidListFilterAccepted => 'Acceptées';

  @override
  String get bidListFilterCompleted => 'Terminées';

  @override
  String bidListRequestsToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes à traiter',
      one: '$count demande à traiter',
    );
    return '$_temp0';
  }

  @override
  String get bidListEmptyAcceptedTitle => 'Aucune demande acceptée';

  @override
  String get bidListEmptyAcceptedDescription =>
      'Vous n\'avez accepté aucune demande pour l\'instant.';

  @override
  String get bidListSearchHint => 'Nom ou n° de suivi…';

  @override
  String bidListChipAll(int count) {
    return 'Tous ($count)';
  }

  @override
  String bidListChipActive(int count) {
    return 'Actifs ($count)';
  }

  @override
  String bidListChipClosed(int count) {
    return 'Clôturés ($count)';
  }

  @override
  String get bidListNoResultTitle => 'Aucun résultat';

  @override
  String get bidListEmptyShipmentsTitle => 'Aucun envoi';

  @override
  String bidListNoResultDescription(String query) {
    return 'Aucun envoi ne correspond à « $query ».';
  }

  @override
  String get bidListEmptyShipmentsDescription =>
      'Aucun envoi dans cette catégorie.';

  @override
  String get bidListScanChipLabel => 'Lire le QR';

  @override
  String bidListHiddenOffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offres masquées (prix minimum actif)',
      one: '$count offre masquée (prix minimum actif)',
    );
    return '$_temp0';
  }

  @override
  String get bidListAcceptedSnackbar => 'Demande acceptée !';

  @override
  String get bidListRejectedSnackbar => 'Demande refusée.';

  @override
  String get bidListDeletedSnackbar => 'Demande supprimée.';

  @override
  String get bidListCardDeclinedSheetTitle => 'Paiement refusé';

  @override
  String get bidListCardDeclinedHint =>
      'Changez votre carte des frais de service pour accepter cette demande.';

  @override
  String get bidListChangeCommissionCardButton =>
      'Changer ma carte des frais de service';

  @override
  String get bidListWalletInsufficientTitle => 'Solde insuffisant';

  @override
  String get bidListWalletInsufficientHint =>
      'Rechargez votre portefeuille ou payez les frais de service directement par carte.';

  @override
  String get bidListWalletTopupButton => 'Recharger mon portefeuille';

  @override
  String get bidListPayByCardButton => 'Payer par carte';

  @override
  String get bidListAddCardButton => 'Ajouter une carte';

  @override
  String get bidListDeclineButton => 'Refuser';

  @override
  String get bidListDeleteDialogTitle => 'Supprimer cette demande ?';

  @override
  String get bidListDeleteDialogMessage =>
      'Cette demande refusée sera retirée définitivement de votre liste.';

  @override
  String bidListPendingTitleWithCount(int count) {
    return 'À traiter ($count)';
  }

  @override
  String get bidListEmptyPendingTitle => 'Aucune demande à traiter';

  @override
  String get bidListEmptyPendingDescription =>
      'Partagez votre annonce pour recevoir des demandes.';

  @override
  String get bidListDemandesTitle => 'Demandes';

  @override
  String get bidListDemandesSearchHint => 'Expéditeur, n° de suivi…';

  @override
  String get bidListNoSearchResultDescription =>
      'Aucune demande ne correspond à votre recherche.';

  @override
  String get bidListEmptyNoRequestsDescription =>
      'Publiez un trajet pour recevoir des demandes d\'expéditeurs.';

  @override
  String get bidListEmptyAcceptedArchiveDescription =>
      'Les demandes que vous acceptez apparaîtront ici.';

  @override
  String get bidListEmptyCompletedTitle => 'Aucune demande terminée';

  @override
  String get bidListEmptyCompletedDescription =>
      'Vos demandes clôturées seront archivées ici.';

  @override
  String get tripOwnerDeletedSnackbar => 'Trajet supprimé';

  @override
  String get tripOwnerPublishedTitle => 'Trajet publié !';

  @override
  String tripOwnerPublishedSubtitle(String dep, String arr) {
    return 'Votre trajet $dep → $arr est en ligne.';
  }

  @override
  String get tripOwnerShareMyTrip => 'Partager mon trajet';

  @override
  String tripOwnerShareMessage(
    String dep,
    String arr,
    String date,
    String url,
  ) {
    return '✈️ Je voyage $dep → $arr le $date avec de la place dans mes bagages !\nRéservez vos kilos sur Yadony 📦\n$url';
  }

  @override
  String get tripOwnerDraftBannerTitle => 'Ce trajet est un brouillon';

  @override
  String tripAudienceViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes ont vu votre trajet',
      one: '$count personne a vu votre trajet',
      zero: 'Personne n\'a encore vu votre trajet',
    );
    return '$_temp0';
  }

  @override
  String tripAudiencePosterViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vues de votre affiche partagée',
      one: '$count vue de votre affiche partagée',
    );
    return '$_temp0';
  }

  @override
  String tripAudienceLikes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count j\'aime',
      one: '$count j\'aime',
    );
    return '$_temp0';
  }

  @override
  String get tripOwnerDraftBannerMessage =>
      'Il est invisible pour les expéditeurs tant qu\'il n\'est pas publié.';

  @override
  String get tripOwnerMarkArrivedButton => 'Arrivé à destination';

  @override
  String get tripOwnerDeleteBlockedTitle => 'Suppression impossible';

  @override
  String get tripOwnerDeleteBlockedMessage =>
      'Un colis est engagé sur ce trajet. Annulez d\'abord les colis, un par un, puis le voyage.';

  @override
  String get tripOwnerDeleteBlockedAction => 'Voir les colis';

  @override
  String get tripMenuCancelBlockedSubtitle => 'Annulez d\'abord les colis';

  @override
  String get tripOwnerCancelTripButton => 'Annuler le voyage';

  @override
  String get tripOwnerProLimitTitle => 'Limite mensuelle atteinte';

  @override
  String get bidListCardAmountLabel => 'Montant';

  @override
  String get bidListCardFlatRateLabel => 'Forfait';

  @override
  String bidListCardTrackingNumberLabel(String number) {
    return 'N° $number';
  }

  @override
  String get bidListAcceptButton => 'Accepter';

  @override
  String get bidListCashPaymentHint =>
      '💵 Paiement en espèces : en attente de votre réponse';

  @override
  String get bidListEscrowPaymentHint =>
      '💳 Paiement reçu : en attente de votre réponse';

  @override
  String get bidListStatusAccepted => 'Accepté';

  @override
  String get bidListStatusAwaitingPayment => 'Paiement en attente';

  @override
  String get bidListStatusHandedOver => 'En route';

  @override
  String get bidListStatusInTransit => 'En transit';

  @override
  String get bidListStatusArrived => 'Arrivé';

  @override
  String get bidListStatusDelivered => 'Livré';

  @override
  String get bidListStatusNoShow => 'Absent';

  @override
  String get bidListStatusParcelRefused => 'Colis refusé';

  @override
  String get bidListStatusCancelled => 'Annulé';

  @override
  String get tripOwnerPublishTile => 'Publier';

  @override
  String get tripOwnerUnpublishTile => 'Mettre en brouillon';

  @override
  String get tripOwnerUnpublishDialogTitle => 'Mettre ce trajet en brouillon ?';

  @override
  String get tripOwnerUnpublishDialogMessage =>
      'Le trajet repassera en brouillon : il ne sera plus visible. Vous pourrez le republier.';

  @override
  String get tripOwnerHideTile => 'Cacher le trajet';

  @override
  String get tripOwnerHideDialogTitle => 'Cacher ce trajet ?';

  @override
  String get tripOwnerHideDialogMessage =>
      'Le trajet n’apparaîtra plus dans les recherches. Vos colis en cours ne changent pas.';

  @override
  String get tripOwnerShowTile => 'Afficher le trajet';

  @override
  String get tripOwnerShowDialogTitle => 'Afficher ce trajet ?';

  @override
  String get tripOwnerShowDialogMessage =>
      'Le trajet réapparaîtra dans les recherches.';

  @override
  String get tripHiddenBadge => 'Caché';

  @override
  String get tripOwnerParcelsTile => 'Colis';

  @override
  String get tripOwnerNoParcelsMessage => 'Aucun colis embarqué';

  @override
  String get tripOwnerDeleteDialogTitle => 'Supprimer ce trajet ?';

  @override
  String get tripOwnerDeleteCancelledMessage =>
      'Cette action est irréversible. Le trajet annulé et toutes les demandes associées seront définitivement retirés de la plateforme.';

  @override
  String get tripOwnerDeleteActiveMessage =>
      'Cette action est irréversible. Le trajet ne sera plus visible pour les expéditeurs.';

  @override
  String get tripOwnerParcelsSectionTitle => 'Colis dans le trajet';

  @override
  String get tripOwnerParcelsEmptyDescription =>
      'Les colis acceptés apparaîtront ici.';

  @override
  String get tripOwnerParcelsStatusAccepted => 'Accepté';

  @override
  String get tripOwnerParcelsStatusAwaitingPayment => 'Paiement en attente';

  @override
  String get tripOwnerParcelsStatusHandedOver => 'Remis';

  @override
  String get tripOwnerParcelsStatusInTransit => 'En transit';

  @override
  String get tripOwnerParcelsStatusArrived => 'Arrivé';

  @override
  String get tripOwnerParcelsStatusDelivered => 'Livré';

  @override
  String get tripOwnerParcelsStatusNoShow => 'Absent';

  @override
  String get tripOwnerParcelsStatusParcelRefused => 'Refusé';

  @override
  String get tripOwnerParcelsStatusCancelled => 'Annulé';

  @override
  String get tripOwnerParcelsDefaultContent => 'Colis';

  @override
  String get tripOwnerArrivalEditingTitle => 'Instructions de retrait';

  @override
  String get tripOwnerArrivalSubtitle =>
      'Indiquez où et comment récupérer le colis';

  @override
  String get tripOwnerArrivalConfirmButton => 'Confirmer l\'arrivée';

  @override
  String get tripOwnerArrivedSnackbar => 'Trajet marqué comme arrivé';

  @override
  String get tripOwnerArrivalUpdatedSnackbar => 'Instructions mises à jour';

  @override
  String get tripOwnerArrivalFieldLabel => 'Instructions';

  @override
  String get tripOwnerArrivalFieldLabelOptional => 'Instructions (optionnel)';

  @override
  String get tripOwnerArrivalFieldHint => 'Ex : Métro Châtelet, sortie 3';

  @override
  String get bidCancelDialogTitle => 'Annuler cette demande ?';

  @override
  String get bidCancelAcceptedSubtitle =>
      'L\'expéditeur sera remboursé automatiquement.';

  @override
  String get bidCancelWarningMessage =>
      'Le colis a déjà été remis. Vous devrez le restituer à l\'expéditeur sous 3 jours en saisissant le code de retour qu\'il vous communiquera.';

  @override
  String get bidCancelWarningRefundNote =>
      'L\'expéditeur sera intégralement remboursé. Si le paiement était en espèces, l\'expéditeur n\'a rien à payer et les frais de service Yadony sont recrédités au voyageur.';

  @override
  String get bidCancelReasonRequiredHint => 'Motif de l\'annulation *';

  @override
  String get bidCancelReasonOptionalHint => 'Motif (optionnel)';

  @override
  String get bidCancelReasonRequiredError => 'Motif requis';

  @override
  String get bidCancelKeepButton => 'Garder';

  @override
  String get bidCancelConfirmButton => 'Annuler la demande';

  @override
  String get activityPeriod7Days => '7 jours';

  @override
  String get activityPeriod30Days => '30 jours';

  @override
  String get activityPeriod12Months => '12 mois';

  @override
  String get activityPeriodLast7Days => '7 derniers jours';

  @override
  String get activityPeriodLast30Days => '30 derniers jours';

  @override
  String get activityPeriodLast12Months => '12 derniers mois';

  @override
  String get activityRevenueCard => 'Carte';

  @override
  String get activityRevenueMobileMoney => 'Mobile money';

  @override
  String get activityRevenueCash => 'Espèces';

  @override
  String get activityRevenueOther => 'Paiement';

  @override
  String get activityToolMissingAddress => 'une adresse';

  @override
  String get activityToolMissingRecipient => 'un destinataire';

  @override
  String get activityToolMissingAlert => 'une alerte';

  @override
  String get activityToolMissingTemplate => 'un modèle de trajet';

  @override
  String get activityToolMissingPriceGrid => 'des prix par article';

  @override
  String get activityToolCtaAddresses => 'Ajouter une adresse';

  @override
  String get activityToolCtaRecipients => 'Ajouter un destinataire';

  @override
  String get activityToolCtaAlerts => 'Créer une alerte';

  @override
  String get activityToolCtaTemplates => 'Créer un modèle de trajet';

  @override
  String get activityToolCtaPriceGrid => 'Ajouter mes prix par article';

  @override
  String activityToolBadgeAddresses(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adresses',
      one: '$count adresse',
    );
    return '$_temp0';
  }

  @override
  String activityToolBadgeRecipients(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinataires',
      one: '$count destinataire',
    );
    return '$_temp0';
  }

  @override
  String activityToolBadgeAlerts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alertes',
      one: '$count alerte',
    );
    return '$_temp0';
  }

  @override
  String activityToolBadgeTemplates(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modèles',
      one: '$count modèle',
    );
    return '$_temp0';
  }

  @override
  String get activityToolBadgePriceGridReady => 'Configurée';

  @override
  String activityToolsMissing(Object items) {
    return 'Il vous manque $items.';
  }

  @override
  String get activityToolTitleAlerts => 'Mes alertes';

  @override
  String get activityToolTitleTemplates => 'Modèles de trajet';

  @override
  String get activityToolTitlePriceGrid => 'Mes prix par article';

  @override
  String get activityToolTitleAddresses => 'Mes adresses';

  @override
  String get activityToolTitleRecipients => 'Mes destinataires';

  @override
  String get activityToolSubtitleTemplates => 'Republiez vos trajets habituels';

  @override
  String get activityToolSubtitlePriceGrid =>
      'Tarifs par article pour vos trajets';

  @override
  String get activityToolSubtitleAddresses => 'Vos lieux d\'envoi enregistrés';

  @override
  String get activityToolSubtitleRecipients =>
      'Les personnes à qui vous envoyez';

  @override
  String get activityToolBadgeUnconfigured => 'À configurer';

  @override
  String activityToolHubSemanticsReady(Object label, Object title) {
    return '$title, prêt, $label';
  }

  @override
  String activityToolHubSemanticsUnconfigured(Object title) {
    return '$title, à configurer';
  }

  @override
  String activityToolMenuSemanticsReady(Object badge, Object label) {
    return '$label : $badge';
  }

  @override
  String activityToolMenuSemanticsUnconfigured(Object label) {
    return '$label : à configurer';
  }

  @override
  String get activityHistoryTitle => 'Historique';

  @override
  String get activityHistorySubtitle => 'Tout ce qui est terminé';

  @override
  String get activityHelpTitleHub => 'Aide & support';

  @override
  String get activityHelpSubtitle => 'Une question, un souci ?';

  @override
  String get activityAlertsSubtitleUnconfigured =>
      'Soyez prévenu avant les autres';

  @override
  String get activityAlertsSubtitleCaughtUp => 'Rien de neuf pour l\'instant';

  @override
  String get activityAlertsSubtitleDefault => 'Nouveaux trajets et colis';

  @override
  String get activityHubTitle => 'Activités';

  @override
  String get activityMenuButtonTooltip => 'Menu';

  @override
  String get activitySectionCurrent => 'En ce moment';

  @override
  String get activityStatsTitle => 'Mes statistiques';

  @override
  String get activityFlightsSectionTitle => 'Billets d\'avion';

  @override
  String get activityFlightsSeeAll => 'Tout voir';

  @override
  String get activitySectionTools => 'Outils';

  @override
  String get activityTileTripsLabel => 'Trajets actifs';

  @override
  String get activityTileTripsSubtitle => 'Vos voyages à venir';

  @override
  String get activityTileShipmentsLabel => 'Mes colis';

  @override
  String get activityTileShipmentsSubtitle => 'Publiés, négociés, en route';

  @override
  String get activityHeroTravelTitle => 'Je voyage';

  @override
  String get activityHeroTravelPitch => 'Rentabilisez vos kilos libres';

  @override
  String get activityHeroSendTitle => 'J\'envoie';

  @override
  String get activityHeroSendPitch => 'Confiez votre colis à un voyageur';

  @override
  String get activityHeroSendCta => 'Envoyer un colis';

  @override
  String get activityTileRequestsLabel => 'Demandes reçues';

  @override
  String get activityTileRequestsSubtitle =>
      'Des colis à transporter pour vous';

  @override
  String get activityTileRequestsEmptyHint => 'Aucune pour l\'instant';

  @override
  String get activityTileNegotiationsLabel => 'Discussions de prix';

  @override
  String get activityTileNegotiationsSubtitle =>
      'Proposez ou acceptez un tarif';

  @override
  String get activityTileNegotiationsEmptyHint => 'Aucune en cours';

  @override
  String get activityRevenueTitle => 'Revenus';

  @override
  String get activityKgSoldTitle => 'Kg vendus';

  @override
  String get activityStatTripsLabel => 'Trajets';

  @override
  String activityStatTripsPublished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count publiés',
      one: '$count publié',
    );
    return '$_temp0';
  }

  @override
  String get activityStatParcelsLabel => 'Envois';

  @override
  String activityStatParcelsSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envoyés',
      one: '$count envoyé',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuTrackParcel => 'Suivre un colis';

  @override
  String get activityMenuScanParcel => 'Scanner un colis';

  @override
  String get activityMenuSettings => 'Paramètres';

  @override
  String get activityMenuToolsSection => 'Mes outils';

  @override
  String activityMenuToolsReady(Object ready, Object total) {
    return '$ready/$total prêts';
  }

  @override
  String get activityMenuAccountSection => 'Mon compte';

  @override
  String get activityWalletTitle => 'Portefeuille';

  @override
  String get activityHelpTitleMenu => 'Aide et support';

  @override
  String get activityDetailUnavailable => 'Détail indisponible';

  @override
  String get activityKgSoldErrorBody =>
      'Impossible de charger vos kg vendus. Vérifiez votre connexion, puis réessayez.';

  @override
  String get activityRevenueErrorBody =>
      'Impossible de charger vos revenus. Vérifiez votre connexion, puis réessayez.';

  @override
  String get activityEmptyPeriodTitle => 'Aucune livraison sur la période';

  @override
  String get activityKgSoldEmptyBody =>
      'Les kg vendus apparaissent ici une fois vos colis livrés.';

  @override
  String get activityRevenueEmptyBody =>
      'Vos revenus apparaissent ici une fois vos colis livrés et payés.';

  @override
  String activityKgSoldParcels(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '$count colis',
    );
    return '$_temp0';
  }

  @override
  String activityKgSoldTrips(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '$count trajet',
    );
    return '$_temp0';
  }

  @override
  String activityKgSoldParcelsDelivered(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis livrés',
      one: '$count colis livrés',
    );
    return '$_temp0';
  }

  @override
  String activityKgSoldTripDeparture(Object date) {
    return 'Départ le $date';
  }

  @override
  String activityDeliveries(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count livraisons',
      one: '$count livraison',
    );
    return '$_temp0';
  }

  @override
  String activityRevenueConversionNote(Object total) {
    return 'Sur la tuile, « $total » est un total converti au taux du jour, indicatif. Ici, chaque montant garde sa devise.';
  }

  @override
  String get activityToolsCompleteTitle => 'Vos outils sont prêts';

  @override
  String get activityToolsCompleteBody =>
      'Publiez un colis ou un trajet en 3 taps';

  @override
  String get activityToolsStartTitle => 'Préparez vos outils une fois';

  @override
  String get activityToolsProgressTitle => 'Publiez en 3 taps';

  @override
  String get activityToolsStartBody =>
      'Adresses, destinataires, modèles, prix par article, alertes : remplis une fois, réutilisés à chaque publication.';

  @override
  String activityToolsProgressBody(Object missing) {
    return '$missing Une fois vos outils prêts, plus rien à ressaisir.';
  }

  @override
  String get activityToolsStartCta => 'Commencer par mes adresses';

  @override
  String get activityToolsGaugeLabel => 'prêts';

  @override
  String get activityToolsGaugeSemantics => 'Préparation de vos outils';

  @override
  String activityNewCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux',
      one: '$count nouveau',
    );
    return '$_temp0';
  }

  @override
  String activityNewSinceLastVisit(Object label, Object title) {
    return '$title, $label depuis votre dernière visite';
  }

  @override
  String bidCreateMaxWeightLabel(String maxKg) {
    return 'max $maxKg kg';
  }

  @override
  String get commonDone => 'Terminé';

  @override
  String get commonLater => 'Plus tard';

  @override
  String get commonLoadError => 'Erreur de chargement';

  @override
  String get commonSomethingWentWrong => 'Une erreur est survenue';

  @override
  String get commonSomethingWentWrongDot => 'Une erreur est survenue.';

  @override
  String get commonTakePhoto => 'Prendre une photo';

  @override
  String get commonPickFromGallery => 'Choisir dans la galerie';

  @override
  String get commonImageUnsupported =>
      'Image non supportée ou trop volumineuse';

  @override
  String get commonDefault => 'Par défaut';

  @override
  String get commonDateYesterday => 'Hier';

  @override
  String get currencyNameEur => 'Euro';

  @override
  String get currencyNameUsd => 'Dollar américain';

  @override
  String get currencyNameCad => 'Dollar canadien';

  @override
  String get currencyNameGbp => 'Livre sterling';

  @override
  String get currencyNameChf => 'Franc suisse';

  @override
  String get currencyNameXof => 'Franc CFA Ouest';

  @override
  String get currencyNameXaf => 'Franc CFA Centre';

  @override
  String get paymentCardUnavailable =>
      'Le paiement par carte est indisponible pour le moment. Réessayez dans un instant.';

  @override
  String get paymentFailedGeneric =>
      'Le paiement a échoué. Réessayez dans un instant.';

  @override
  String get paymentCardDeclined =>
      'Votre carte a été refusée. Essayez une autre carte ou contactez votre banque.';

  @override
  String get paymentAuthenticationFailed =>
      'La vérification de votre banque n\'a pas abouti. Réessayez.';

  @override
  String get paymentSheetOpenFailed =>
      'Le paiement n\'a pas pu s\'ouvrir. Réessayez.';

  @override
  String get paymentMethodUnavailable =>
      'Ce moyen de paiement est momentanément indisponible. Payez par carte.';

  @override
  String paymentContextRecipient(String name) {
    return 'Envoi de $name';
  }

  @override
  String get paymentContextDefault => 'Envoi de votre colis';

  @override
  String get commissionCardDebitNotice =>
      'Cette carte sera débitée des frais de service à chaque colis en espèces accepté.';

  @override
  String get commissionCardScreenTitle => 'Carte des frais de service';

  @override
  String get commissionCardLoadError =>
      'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get paymentNotConfirmedSnackbar => 'Paiement non confirmé, réessayez';

  @override
  String get commissionCardReplaceButton => 'Remplacer la carte';

  @override
  String get commissionCardDeleteButton => 'Supprimer la carte';

  @override
  String get commissionCardAddErrorMessage =>
      'Erreur lors de l\'ajout de la carte.';

  @override
  String get commissionCardDeleteConfirmMessage =>
      'Supprimer cette carte ? Vous ne pourrez plus accepter de colis en espèces tant que vous n\'aurez pas enregistré une nouvelle carte.';

  @override
  String get commissionCardEmptyTitle => 'Aucune carte enregistrée';

  @override
  String get commissionCardEmptyBody =>
      'Pour accepter des paiements en espèces, enregistrez une carte sur laquelle nous prélèverons nos frais de service à chaque colis accepté.';

  @override
  String get commissionCardAddButton => 'Ajouter une carte';

  @override
  String get commissionCardExpiredMessage =>
      'Votre carte a expiré. Remplacez-la pour réactiver le paiement en espèces.';

  @override
  String commissionCardExpiringMessage(String date) {
    return 'Votre carte expire le $date. Pensez à la remplacer.';
  }

  @override
  String commissionCardExpiryLabel(String date) {
    return 'Expire le $date';
  }

  @override
  String get paymentAuthConfirmTitle => 'Confirmer le paiement';

  @override
  String get paymentAuthConfirmMessage =>
      'Le montant sera bloqué jusqu\'à la livraison, puis versé au voyageur.';

  @override
  String get paymentScreenTitle => 'Payer mon envoi';

  @override
  String get paymentSecureNotice =>
      'Votre paiement est sécurisé, libéré uniquement après confirmation de livraison par le destinataire.';

  @override
  String paymentPayButtonLabel(String price) {
    return 'Payer $price';
  }

  @override
  String get paymentSummaryTitle => 'Récapitulatif';

  @override
  String get paymentSummaryWeightLabel => 'Poids';

  @override
  String get paymentSummaryPricePerKgLabel => 'Prix/kg';

  @override
  String get paymentSummaryTypeLabel => 'Type';

  @override
  String get paymentSummaryFlatRateValue => 'Forfait articles';

  @override
  String get paymentSummaryTotalLabel => 'Vous payez';

  @override
  String get paymentEscrowTitle => 'Envoi réservé !';

  @override
  String paymentEscrowSubtitle(String amount) {
    return '$amount sont bloqués et sécurisés, puis libérés après confirmation de livraison par le destinataire.';
  }

  @override
  String get paymentEscrowCta => 'Voir mes envois';

  @override
  String get paymentSheetTitle => 'Paiement';

  @override
  String get paymentSheetConfirmedTitle => 'Paiement confirmé';

  @override
  String get paymentSheetEscrowNote =>
      'Les fonds sont conservés en séquestre, le voyageur sera payé après la remise du colis.';

  @override
  String get paymentSheetSecureFooter => 'Paiement sécurisé par Stripe';

  @override
  String get mobileMoneyAccountTitle => 'Versement mobile money';

  @override
  String get mobileMoneyAccountLoadError => 'Impossible de charger vos comptes';

  @override
  String get mobileMoneyCountryLabel => 'Pays';

  @override
  String get mobileMoneyAllNetworks => 'Tous les réseaux';

  @override
  String get mobileMoneyDetectedForNumber => 'Détecté pour ce numéro';

  @override
  String get mobileMoneyPaymentConfirmedSecured =>
      'Paiement confirmé, votre envoi est sécurisé';

  @override
  String mobileMoneyTimeLeft(String time) {
    return 'Temps restant $time';
  }

  @override
  String get mobileMoneyTravelerFallback => 'Le voyageur';

  @override
  String get mobileMoneyPayingNumberLabel => 'Numéro qui paie';

  @override
  String mobileMoneyAcceptsAndReceives(String name, String networks) {
    return '$name accepte $networks, et reçoit sur le réseau que vous choisissez.';
  }

  @override
  String mobileMoneyPay(String amount) {
    return 'Payer $amount';
  }

  @override
  String get mobileMoneyPhoneRequiredExplanation =>
      'Votre compte Yadony n\'a pas de numéro de téléphone : indiquez le numéro mobile money qui paiera.';

  @override
  String get mobileMoneyPayerUnsupportedExplanation =>
      'Ce numéro ne peut pas payer en mobile money pour ce colis. Indiquez le numéro mobile money qui paiera (Côte d\'Ivoire, Sénégal, Mali…).';

  @override
  String get mobileMoneyPhoneThatWillPayLabel => 'Numéro qui paiera';

  @override
  String get mobileMoneyExpiredBid =>
      'Délai dépassé. La demande a été annulée, refaites une offre au voyageur.';

  @override
  String get mobileMoneyExpiredNegotiation =>
      'Délai dépassé. Le fil est revenu à « à payer » : vous pouvez relancer le paiement ou changer de moyen de paiement depuis le fil.';

  @override
  String get mobileMoneyPaymentConfirmedTitle => 'Paiement confirmé';

  @override
  String get walletTopupMmAwaitingTitle => 'Recharge mobile money';

  @override
  String get walletTopupMmPayWithAnotherNumber => 'Payer avec un autre numéro';

  @override
  String get walletTopupMmAmountLabel => 'Montant';

  @override
  String get walletTopupMmCreditedToLabel => 'Crédité sur';

  @override
  String walletTopupMmCreditedTo(String currency) {
    return 'Portefeuille $currency';
  }

  @override
  String walletTopupMmOpenProvider(String provider) {
    return 'Ouvrir $provider';
  }

  @override
  String walletShortfallRequired(String amount) {
    return 'Frais de service requis : $amount';
  }

  @override
  String walletShortfallBalance(String currency, String amount) {
    return 'Solde du portefeuille $currency : $amount';
  }

  @override
  String walletShortfallCommission(String amount) {
    return 'Frais de service : $amount';
  }

  @override
  String walletShortfallCovered(String currency, String amount) {
    return 'Votre portefeuille $currency en couvre $amount';
  }

  @override
  String walletShortfallMissing(
    String missing,
    String converted,
    String currency,
    String balance,
  ) {
    return 'Il manque $missing, soit $converted, et votre portefeuille $currency n\'a que $balance';
  }

  @override
  String walletShortfallCommissionConverted(String amount, String converted) {
    return 'Frais de service : $amount, soit $converted';
  }

  @override
  String walletShortfallTopUpHint(
    String currency,
    String balance,
    String symbol,
  ) {
    return 'Votre portefeuille $currency n\'a que $balance. Rechargez en $symbol ou en $currency, ou payez par carte.';
  }

  @override
  String get walletTitle => 'Mon portefeuille';

  @override
  String get walletInfoTooltip => 'Comment ça marche';

  @override
  String get walletInfoTitle => 'Comment fonctionne le portefeuille';

  @override
  String walletTopupConfirmed(String amount, String currency, String provider) {
    return '+$amount sur votre portefeuille $currency, confirmé par $provider.';
  }

  @override
  String get walletRefundAbsorbedByFees =>
      'Ce solde ne peut pas être remboursé : les frais du prestataire de paiement l\'absorbent entièrement. Il reste utilisable pour régler les frais de service Yadony de vos demandes payées en espèces.';

  @override
  String get walletEmptyTransactions => 'Aucune transaction pour l\'instant';

  @override
  String get walletHistorySectionTitle => 'Historique';

  @override
  String get walletEstimatedTotalLabel => 'Total estimé';

  @override
  String get walletAvailableBalanceLabel => 'Solde disponible';

  @override
  String get walletEstimateCompleteNote =>
      'Estimé au taux du jour, devises séparées.';

  @override
  String get walletEstimatePartialNote =>
      'Estimation partielle : une devise sans taux.';

  @override
  String get walletRefundRequestSentSnackbar =>
      'Demande de remboursement envoyée.';

  @override
  String get walletActionTopUp => 'Recharger';

  @override
  String get walletActionRefund => 'Rembourser';

  @override
  String get walletActionRequests => 'Demandes';

  @override
  String get walletTxTypeMobileMoneyTopUp => 'Recharge mobile money';

  @override
  String get walletTxTypeTopUp => 'Recharge';

  @override
  String get walletTxTypeBidPayment => 'Paiement colis';

  @override
  String get walletTxTypeCommission => 'Frais de service';

  @override
  String get walletTxTypeRefund => 'Remboursement';

  @override
  String get walletTxTypeReferral => 'Parrainage';

  @override
  String get walletTxTypeWheel => 'Gain à la roue';

  @override
  String get walletTxTypeTopUpCode => 'Code de recharge';

  @override
  String get walletTxTypeAdminCredit => 'Crédit Yadony';

  @override
  String get walletTxTypeAdminDebit => 'Ajustement Yadony';

  @override
  String get walletTxTypeForfeited => 'Crédit perdu (compte supprimé)';

  @override
  String get walletTxOpenParcelHint => 'Voir le colis';

  @override
  String get walletTxDateTimePattern => 'dd MMM · HH:mm';

  @override
  String get walletRefundProcessingNote =>
      'Remboursement en cours · sous 5 à 10 jours ouvrés';

  @override
  String get walletRateUnavailable => 'taux indisponible';

  @override
  String walletLockedCurrencySemantics(String currency) {
    return 'Devise verrouillée $currency, ce solde reste disponible dans sa propre devise';
  }

  @override
  String get walletLockedBadge => 'verrouillé';

  @override
  String walletLockedCurrencyNote(String currency) {
    return 'Reste dans sa devise d\'origine ($currency).';
  }

  @override
  String get walletPurposeNote =>
      'Votre solde sert à régler les frais de service Yadony des demandes payées en espèces. Il ne paie pas l\'envoi d\'un colis, qui se règle par carte, PayPal ou mobile money.';

  @override
  String get walletInfoBalanceDesc =>
      'Le montant qui règle les frais de service de vos trajets payés en espèces. Vous pouvez aussi en demander le remboursement.';

  @override
  String get walletInfoTopUpDesc =>
      'Ajoutez des fonds par carte bancaire ou par mobile money, selon votre devise. Le crédit apparaît dès la validation du paiement.';

  @override
  String get walletInfoRefundDesc =>
      'Demandez le remboursement de votre solde vers votre moyen de paiement d\'origine.';

  @override
  String get walletInfoRequestsDesc =>
      'Retrouvez le suivi de vos demandes de remboursement envoyées.';

  @override
  String get walletInfoMultiCurrencyTitle => 'Plusieurs devises';

  @override
  String get walletInfoMultiCurrencyDesc =>
      'Votre argent reste dans la devise où il a été reçu. Le total en haut est une estimation au taux du jour, il ne convertit rien.';

  @override
  String get walletInfoChangeCurrencyTitle => 'Changer de devise';

  @override
  String get walletInfoChangeCurrencyDesc =>
      'Passez d\'un portefeuille à l\'autre depuis la carte « Portefeuille actif » de cet écran. Rien n\'est converti : chaque solde reste dans sa devise.';

  @override
  String get walletTopupMethodCard => 'Carte bancaire';

  @override
  String get walletTopupPaymentContextLabel => 'Recharge de votre solde Yadony';

  @override
  String get walletTopupSuccessTitle => 'Recharge réussie !';

  @override
  String get walletTopupSuccessSubtitle =>
      'Votre solde sera crédité dans un instant.';

  @override
  String get walletTopupSuccessCta => 'Voir mon solde';

  @override
  String get walletTopupAmountTitle => 'Recharger · Étape 2/2';

  @override
  String walletTopupCreditNotice(String code) {
    return 'Le solde Yadony sera crédité en $code après confirmation.';
  }

  @override
  String get walletTopupProcessing => 'Traitement en cours…';

  @override
  String get walletTopupEnterAmount => 'Entrez un montant';

  @override
  String walletTopupPayAmount(String amount, String symbol) {
    return 'Payer $amount $symbol';
  }

  @override
  String get walletTopupAmountLabel => 'Montant à recharger';

  @override
  String walletTopupBelowMinimum(String amount) {
    return 'Minimum $amount';
  }

  @override
  String walletTopupViaMethod(String amount, String symbol, String method) {
    return 'Recharger $amount $symbol via $method';
  }

  @override
  String get walletTopupMethodCardSubtitle => 'Via Stripe · Visa, Mastercard';

  @override
  String get walletTopupMethodMobileMoneySubtitle =>
      'Orange Money, MTN MoMo, Moov';

  @override
  String get walletTopupCodeTileTitle => 'J\'ai un code de recharge';

  @override
  String get walletTopupCodeTileSubtitle => 'Code fourni par l\'équipe Yadony';

  @override
  String get walletTopupCodeSheetTitle => 'Code de recharge';

  @override
  String get walletTopupCodeFieldLabel => 'Code';

  @override
  String get walletTopupCodeFieldHint => 'Ex. DAKAR2000';

  @override
  String get walletTopupCodeNotice =>
      'Ce crédit sert uniquement à payer les frais de service Yadony. Il n\'est ni remboursable ni retirable.';

  @override
  String get walletTopupCodeSubmit => 'Valider le code';

  @override
  String walletTopupCodeSuccess(String amount) {
    return '+$amount ajoutés à votre solde';
  }

  @override
  String get walletTopupMethodTitle => 'Recharger · Étape 1/2';

  @override
  String get walletTopupMethodSectionLabel => 'Méthode de recharge';

  @override
  String get walletTopupMethodNextCta => 'Suivant → Montant';

  @override
  String walletTopupMethodCurrencyNotice(String code) {
    return 'Le solde est crédité en $code, la devise de l\'opérateur.';
  }

  @override
  String bidCreateContentRefusedByTraveler(String category) {
    return 'Ce voyageur n\'accepte pas « $category ».';
  }

  @override
  String get profilePhotoViewAction => 'Voir la photo de profil';

  @override
  String get walletTopupMethodPhoneHint =>
      'Saisissez votre numéro mobile money : vos opérateurs s\'affichent ici.';

  @override
  String get walletTopupMethodNoNetworks =>
      'Aucun réseau mobile money disponible pour ce numéro.';

  @override
  String get walletRefundConfirmTitle => 'Rembourser mon solde';

  @override
  String walletRefundConfirmCta(String amount) {
    return 'Rembourser $amount';
  }

  @override
  String walletRefundableOnMobileMoney(String amount) {
    return 'Remboursable sur mobile money : $amount';
  }

  @override
  String walletRefundableOnCard(String amount) {
    return 'Remboursable sur votre carte : $amount';
  }

  @override
  String walletRefundable(String amount) {
    return 'Remboursable : $amount';
  }

  @override
  String walletRefundExplainUnknown(String currency) {
    return 'Le montant revient sur le moyen de paiement utilisé pour la recharge. Votre solde $currency est gelé le temps du traitement.';
  }

  @override
  String walletRefundExplainMobileMoney(String currency) {
    return 'Le montant revient sur le numéro qui a payé la recharge, en général en quelques minutes. Votre solde $currency est gelé le temps du traitement.';
  }

  @override
  String get walletRefundExplainCard =>
      'Le montant revient sur la carte utilisée pour la recharge, sous 5 à 10 jours selon votre banque. Votre solde est gelé le temps du traitement.';

  @override
  String get walletRefundFeeLabel => 'Frais de remboursement';

  @override
  String get walletRefundFeeFreeValue => 'Offerts';

  @override
  String get walletRefundWillReceiveLabel => 'Vous recevrez';

  @override
  String walletRefundBonusNotice(String amount) {
    return '$amount de bonus ne sont pas remboursables et restent sur votre portefeuille.';
  }

  @override
  String get walletRefundFeeRetainedNotice =>
      'Cette recharge n\'a jamais servi : les frais du prestataire de paiement sont retenus. Ils sont annulés dès qu\'une recharge a servi à régler des frais de service.';

  @override
  String get walletRefundCurrencyTitle => 'Quelle devise rembourser ?';

  @override
  String get walletRefundCurrencyHint =>
      'Une demande par devise. Vous pourrez en faire une autre ensuite.';

  @override
  String get walletRefundFeeFree => 'Frais de remboursement : Offerts';

  @override
  String walletRefundFee(String amount) {
    return 'Frais de remboursement : $amount';
  }

  @override
  String walletRefundCurrencyChoiceTitle(String amount) {
    return '$amount remboursables';
  }

  @override
  String walletRefundCurrencyChoiceSubtitle(String amount) {
    return 'vous recevez $amount';
  }

  @override
  String get walletRefundSelectionTitle => 'Choisir une recharge';

  @override
  String get walletRefundSelectionSubtitle =>
      'Sélectionnez la ou les recharges à rembourser';

  @override
  String get walletRefundSelectionEmpty =>
      'Aucune recharge disponible pour le remboursement pour le moment.';

  @override
  String get walletTopupDateTimePattern => 'dd MMM yyyy · HH:mm';

  @override
  String get walletRefundSelectionCta => 'Sélectionnez une recharge';

  @override
  String walletRefundSelectionCount(int count) {
    return 'Rembourser ($count)';
  }

  @override
  String get walletRefundRequestsTitle => 'Mes remboursements';

  @override
  String get walletRefundRequestsLoadError =>
      'Impossible de charger vos demandes de remboursement.';

  @override
  String get walletRefundRequestsEmpty =>
      'Aucune demande de remboursement pour l\'instant.';

  @override
  String get walletRefundStatusInProgress => 'En cours';

  @override
  String get walletRefundStatusRefunded => 'Remboursé';

  @override
  String get walletRefundStatusFailed => 'Échoué';

  @override
  String get walletRefundRailManual => 'Manuel';

  @override
  String get walletDatePattern => 'dd MMM yyyy';

  @override
  String walletRefundFallbackNotice(String destination) {
    return 'Le remboursement part vers $destination. En cas de refus de l\'opérateur, l\'argent est renvoyé par un versement sur le même numéro.';
  }

  @override
  String walletRefundFeeDetail(String gross, String fee, String net) {
    return '$gross remboursables, $fee de frais retenus, vous recevez $net';
  }

  @override
  String get payoutTitle => 'Recevoir mes paiements';

  @override
  String get payoutBrowserLaunchFailed =>
      'Impossible d\'ouvrir la page de configuration. Vérifiez qu\'un navigateur est installé.';

  @override
  String get payoutPendingBanner =>
      'Inscription commencée mais pas terminée. Reprenez-la pour pouvoir être payé, vous retrouverez vos informations déjà saisies.';

  @override
  String get payoutRefreshStatus => 'Rafraîchir le statut';

  @override
  String get payoutResumeSignup => 'Reprendre mon inscription';

  @override
  String get payoutAddEmailButton => 'Ajouter mon adresse e-mail';

  @override
  String get payoutConnectBankAccount => 'Connecter mon compte bancaire';

  @override
  String get payoutHeroTitle => 'Connectez votre\ncompte bancaire';

  @override
  String get payoutHeroSubtitle =>
      'Recevez automatiquement votre paiement dans les 24h après chaque livraison confirmée.';

  @override
  String get payoutBenefitSecureTitle => 'Paiement sécurisé';

  @override
  String get payoutBenefitSecureSubtitle =>
      'L\'argent est bloqué et sécurisé jusqu\'à confirmation de livraison.';

  @override
  String get payoutBenefitFastTransferTitle => 'Virement rapide';

  @override
  String get payoutBenefitFastTransferSubtitle =>
      'Reçu sur votre compte dans les 24h après confirmation.';

  @override
  String get payoutBenefitStripeManagedTitle => 'Géré par Stripe';

  @override
  String get payoutBenefitStripeManagedSubtitle =>
      'La vérification d\'identité et la conformité sont gérées par Stripe.';

  @override
  String get payoutActiveTitle => 'Compte bancaire connecté';

  @override
  String get payoutActiveSubtitle =>
      'Votre compte Stripe est actif. Après chaque livraison confirmée, le paiement est automatiquement viré sur votre compte bancaire sous 1 à 2 jours ouvrés.';

  @override
  String get payoutActiveInfoSecureSubtitle =>
      'L\'argent est retenu jusqu\'à confirmation de livraison.';

  @override
  String get payoutActiveInfoAutoTransferTitle => 'Virement automatique';

  @override
  String get payoutActiveInfoAutoTransferSubtitle =>
      'Aucune action requise, Stripe vire directement sur votre RIB.';

  @override
  String get payoutActiveInfoBankAccountTitle => 'Sur votre compte bancaire';

  @override
  String get payoutActiveInfoBankAccountSubtitle =>
      'Vous recevez l\'argent sur le compte lié à votre RIB/IBAN, pas dans un portefeuille Stripe.';

  @override
  String get payoutSuccessTitle => 'Paiements activés ✓';

  @override
  String get payoutSuccessSubtitle =>
      'Votre compte bancaire est connecté. Vous recevrez vos paiements automatiquement après chaque livraison.';

  @override
  String get stripeAccountDisabledTitle => 'Paiements à activer';

  @override
  String get stripeAccountDisabledHeading =>
      'Terminez la configuration de vos paiements';

  @override
  String get stripeAccountDisabledBody =>
      'Il manque des informations à votre compte de paiement, il ne peut donc pas encore recevoir d\'argent. La publication d\'un trajet reste bloquée le temps de les compléter.';

  @override
  String get stripeAccountDisabledRequirementsHeading =>
      'Ce qui vous sera demandé';

  @override
  String get stripeAccountDisabledRequirementIdentity =>
      'Votre identité, nom, date de naissance et adresse';

  @override
  String get stripeAccountDisabledRequirementPayout =>
      'Un moyen de recevoir vos gains, IBAN ou compte bancaire';

  @override
  String get stripeAccountDisabledRequirementTerms =>
      'L\'acceptation des conditions de notre prestataire de paiement';

  @override
  String get stripeAccountDisabledEta =>
      'Comptez deux à trois minutes. Vous pourrez reprendre là où vous vous êtes arrêté.';

  @override
  String get stripeAccountDisabledCta => 'Compléter mes informations';

  @override
  String get stripeAccountContactSupport => 'Contacter le support Yadony';

  @override
  String get stripeAccountRejectedTitle => 'Compte rejeté';

  @override
  String get stripeAccountRejectedBody =>
      'Votre compte Stripe a été rejeté. Vous devez reconfigurer un nouveau compte pour continuer.';

  @override
  String stripeAccountRejectedReason(String reason) {
    return 'Raison : $reason';
  }

  @override
  String get stripeAccountRejectedCta => 'Reconfigurer mon compte';

  @override
  String get stripeAccountRejectedBannerMessage =>
      'Votre compte Stripe a été rejeté';

  @override
  String get stripeAccountRejectedBannerCta => 'Reconfigurer';

  @override
  String get stripeAccountUnavailableHeading =>
      'Pas encore disponible\ndans votre pays';

  @override
  String get stripeAccountUnavailableBody =>
      'Stripe ne permet pas encore d\'ouvrir un compte de paiement depuis votre pays. Vous pouvez continuer à transporter des colis et à être payé en espèces, à la remise.';

  @override
  String get stripeAccountUnavailableResidenceLabel =>
      'Pays de résidence déclaré';

  @override
  String get stripeAccountUnavailableCountryBody =>
      'Stripe n\'ouvre pas encore de compte de paiement pour ce pays de résidence. Si vous vivez dans un autre pays, par exemple en France ou aux États-Unis, corrigez votre pays de résidence : vous pourrez alors activer les paiements par carte.';

  @override
  String get stripeAccountUnavailableNoCountryBody =>
      'Renseignez votre pays de résidence : c\'est lui, et non le pays où vous vous trouvez, qui décide si Stripe peut ouvrir votre compte de paiement par carte.';

  @override
  String get stripeAccountUnavailableCashNote =>
      'Vous vivez bien dans ce pays ? Vous pouvez continuer à transporter des colis et à être payé en espèces à la remise, ou par mobile money.';

  @override
  String get stripeAccountUnavailableLockedNote =>
      'Votre compte de paiement est déjà créé dans ce pays : pour changer de pays de résidence, contactez le support.';

  @override
  String get stripeAccountUnavailableChangeCountryCta =>
      'Modifier mon pays de résidence';

  @override
  String get stripeAccountIdentityRequiredHeading =>
      'Vérifiez votre identité\nd\'abord';

  @override
  String get stripeAccountIdentityRequiredBody =>
      'Pour recevoir de l\'argent, Stripe doit pouvoir rattacher votre compte de paiement à une identité vérifiée. C\'est une pièce d\'identité à photographier, rien de plus.';

  @override
  String get stripeAccountIdentityRequiredCta => 'Vérifier mon identité';

  @override
  String get connectOnboardingTitle => 'Compte Stripe Connect';

  @override
  String get connectOnboardingHeroTitle => 'Complétez votre\ncompte Stripe';

  @override
  String get connectOnboardingHeroSubtitle =>
      'Pour publier votre trajet et recevoir des paiements, complétez votre compte Stripe. Cela prend environ 5 minutes.';

  @override
  String get connectOnboardingSecurityNotice =>
      'Vos données sont chiffrées et gérées directement par Stripe : Yadony n\'a jamais accès à vos informations bancaires.';

  @override
  String get connectOnboardingCta => 'Compléter mon compte';

  @override
  String get connectOnboardingBenefitTimeTitle => '5 minutes';

  @override
  String get connectOnboardingBenefitTimeSubtitle =>
      'Rapide et guidé pas à pas';

  @override
  String get connectOnboardingBenefitTransferTitle => 'Virement automatique';

  @override
  String get connectOnboardingBenefitTransferSubtitle =>
      'Reçu sur votre compte après chaque livraison confirmée';

  @override
  String get connectOnboardingBenefitSecureTitle => 'Sécurisé par Stripe';

  @override
  String get connectOnboardingBenefitSecureSubtitle =>
      'Leader mondial des paiements en ligne';

  @override
  String get connectPendingCompleteCta => 'J\'ai complété le formulaire';

  @override
  String get connectPendingLaterCta => 'Revenir plus tard';

  @override
  String get connectPendingConfigured => 'Compte bancaire configuré !';

  @override
  String get connectPendingNotReceived =>
      'Stripe n\'a pas encore reçu toutes vos informations. Reprenez le formulaire pour le terminer.';

  @override
  String get connectPendingTitle => 'En attente de Stripe';

  @override
  String get connectPendingSubtitle =>
      'Revenez ici après avoir complété le formulaire Stripe dans votre navigateur.';

  @override
  String get chatPreviewPhoto => '📷 Photo';

  @override
  String get chatPreviewLocation => '📍 Localisation partagée';

  @override
  String chatBlockedLength(int max) {
    return 'Message trop long ($max caractères max).';
  }

  @override
  String get chatBlockedDuplicate => 'Vous venez d\'envoyer ce message.';

  @override
  String get chatBlockedRate =>
      'Vous envoyez trop de messages, patientez un instant.';

  @override
  String get chatBlockedContact =>
      'Pour votre sécurité, gardez les échanges et le paiement sur Yadony. Le partage de coordonnées est interdit.';

  @override
  String get chatBlockedBanking =>
      'Le partage de coordonnées bancaires est interdit.';

  @override
  String get chatBlockedUrl =>
      'Les liens externes ne sont pas autorisés dans la messagerie.';

  @override
  String get chatBlockedProfanity =>
      'Restez courtois : ce message contient des termes interdits.';

  @override
  String get chatDeleteConversationTitle => 'Supprimer la conversation';

  @override
  String get chatDeleteConversationMessage =>
      'Cette conversation sera définitivement supprimée pour vous et votre interlocuteur. Impossible de la recréer.';

  @override
  String get chatUnknownConversationLabel => 'Conversation';

  @override
  String get chatCallTooltip => 'Appeler';

  @override
  String chatReportUser(String name) {
    return 'Signaler $name';
  }

  @override
  String chatBlockUser(String name) {
    return 'Bloquer $name';
  }

  @override
  String get chatConversationDeletedSnackbar => 'Conversation supprimée';

  @override
  String get chatConnectionLostTitle => 'Connexion interrompue';

  @override
  String get chatEmptyStateTitle => 'Démarrez la conversation !';

  @override
  String get chatMessagingMutedTitle => 'Messagerie suspendue';

  @override
  String chatMessagingMutedUntil(String date) {
    return 'Un administrateur a suspendu votre messagerie jusqu\'au $date. Vous pouvez lire vos conversations, mais pas envoyer de message.';
  }

  @override
  String get chatMessagingMutedIndefinite =>
      'Un administrateur a suspendu votre messagerie jusqu\'à nouvel ordre. Vous pouvez lire vos conversations, mais pas envoyer de message.';

  @override
  String get chatMessagingMutedContactSupport => 'Contacter le support';

  @override
  String get chatSendRejected =>
      'Votre message n\'a pas pu être envoyé : vous ne pouvez pas écrire dans cette conversation pour le moment.';

  @override
  String get chatSendFailed =>
      'Votre message n\'a pas pu être envoyé. Vérifiez votre connexion puis réessayez.';

  @override
  String get chatReadOnlyBannerMessage =>
      'Votre interlocuteur a quitté cette conversation. Vous êtes en lecture seule.';

  @override
  String get chatRetentionBannerRule =>
      'Les messages et les photos de cette conversation seront supprimés 3 jours après la livraison du colis.';

  @override
  String chatRetentionBannerScheduled(String date) {
    return 'Colis livré : les messages et les photos de cette conversation seront supprimés le $date.';
  }

  @override
  String get chatRetentionBannerPurged =>
      'Les messages et les photos de cette conversation ont été supprimés 3 jours après la livraison du colis.';

  @override
  String get chatMessagesPurgedEmptyTitle => 'Messages supprimés';

  @override
  String get chatLinkedTripLabel => 'Trajet lié';

  @override
  String get chatBidStatusAccepted => 'Offre acceptée';

  @override
  String get chatBidStatusDeliveryConfirmed => 'Livraison confirmée';

  @override
  String get chatBidStatusTripCancelled => 'Trajet annulé';

  @override
  String get chatSystemViewTracking => 'Voir le suivi';

  @override
  String get chatMessageDeleted => 'Message supprimé';

  @override
  String get chatMessageCopied => 'Message copié';

  @override
  String chatOpenGpProParticipantProfileSemantics(String name) {
    return 'Voir le profil de $name, GP Pro';
  }

  @override
  String chatOpenParticipantProfileSemantics(String name) {
    return 'Voir le profil de $name';
  }

  @override
  String get presenceOnline => 'En ligne';

  @override
  String presenceMinutesAgo(int minutes) {
    return 'Actif il y a $minutes min';
  }

  @override
  String presenceHoursAgo(int hours) {
    return 'Actif il y a $hours h';
  }

  @override
  String get chatLocationMessageLabel => 'Localisation partagée';

  @override
  String get chatSendingDisabled => 'Envoi de messages désactivé';

  @override
  String get chatMessageHint => 'Votre message…';

  @override
  String get chatSendMessageSemantics => 'Envoyer le message';

  @override
  String get conversationListTitle => 'Messages';

  @override
  String get conversationListArchivedTooltip =>
      'Voir les conversations archivées';

  @override
  String get archivedRowLabel => 'Archivées';

  @override
  String archivedRowSemantics(int count) {
    return 'Archivées ($count)';
  }

  @override
  String get archivedNegotiationsTitle => 'Discussions archivées';

  @override
  String get conversationListSearchHint => 'Rechercher une conversation…';

  @override
  String get conversationListEmptyResultsTitle => 'Aucun résultat';

  @override
  String get conversationListEmptyTitle => 'Aucun message';

  @override
  String conversationListEmptySearchDescription(String query) {
    return 'Aucune conversation ne correspond à « $query ».';
  }

  @override
  String get conversationListEmptyDescription =>
      'Vos conversations apparaîtront ici\naprès l\'acceptation d\'une offre.';

  @override
  String get conversationListEmptyActiveTitle => 'Aucune conversation en cours';

  @override
  String get conversationListEmptyActiveDescription =>
      'Les conversations des colis livrés ou annulés, une fois lues, sont rangées dans « Terminés ».';

  @override
  String get conversationListEmptyDoneTitle => 'Aucune conversation terminée';

  @override
  String get conversationListEmptyDoneDescription =>
      'Quand un colis est livré ou annulé, sa conversation arrive ici une fois lue.';

  @override
  String get conversationFilterActive => 'En cours';

  @override
  String get conversationFilterDone => 'Terminés';

  @override
  String get conversationSectionToday => 'Aujourd\'hui';

  @override
  String get conversationSectionThisWeek => 'Cette semaine';

  @override
  String get conversationSectionOlder => 'Plus ancien';

  @override
  String get conversationArchiveAction => 'Archiver';

  @override
  String get conversationArchivedSnackbar => 'Conversation archivée';

  @override
  String get conversationDeleteConfirmTitle => 'Supprimer la conversation ?';

  @override
  String get conversationDeleteConfirmMessage =>
      'Cette action est irréversible.';

  @override
  String get archivedConversationsTitle => 'Archives';

  @override
  String get archivedConversationsEmptyTitle => 'Aucune archive';

  @override
  String get archivedConversationsEmptyDescription =>
      'Les conversations que vous archivez apparaîtront ici.';

  @override
  String get conversationUnarchivedSnackbar => 'Conversation désarchivée';

  @override
  String conversationSelectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnées',
      one: '1 sélectionnée',
    );
    return '$_temp0';
  }

  @override
  String get conversationSelectionClose => 'Fermer la sélection';

  @override
  String get conversationSelectFinished => 'Sélectionner les terminées';

  @override
  String get conversationSelectFinishedNone =>
      'Aucune conversation terminée à sélectionner';

  @override
  String get conversationSelectLongPressHint => 'Sélectionner';

  @override
  String conversationBatchArchivedSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversations archivées',
      one: '1 conversation archivée',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchUnarchivedSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversations désarchivées',
      one: '1 conversation désarchivée',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchDeletedSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversations supprimées',
      one: '1 conversation supprimée',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchPartialFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count conversations n\'ont pas pu être traitées, elles restent à leur place.',
      one: '1 conversation n\'a pas pu être traitée, elle reste à sa place.',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchDeleteConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count conversations ?',
      one: 'Supprimer 1 conversation ?',
    );
    return '$_temp0';
  }

  @override
  String get conversationUnarchiveAction => 'Désarchiver';

  @override
  String get conversationLoaderNotFoundTitle => 'Conversation introuvable';

  @override
  String get conversationLoaderNotFoundDescription =>
      'Impossible de charger cette conversation.';

  @override
  String get conversationUserFallback => 'Utilisateur';

  @override
  String get conversationStartedFallback => 'Conversation démarrée';

  @override
  String get conversationTimeJustNow => 'maintenant';

  @override
  String get trackingStepDeparture => 'Récupération';

  @override
  String get trackingStepTransit => 'Transit';

  @override
  String get trackingStepArrival => 'Arrivée';

  @override
  String get trackingStepStoreArrival => 'Arrivé au magasin';

  @override
  String scanStepToConfirm(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Récupération à valider',
      'TRANSIT': 'Transit à valider',
      'other': 'Arrivée à valider',
    });
    return '$_temp0';
  }

  @override
  String scanStepLabel(String step) {
    return 'Étape : $step';
  }

  @override
  String scanQueueSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lectures en attente. On les enverra dès que vous récupérez du réseau.',
      one:
          '$count lecture en attente. On l\'enverra dès que vous récupérez du réseau.',
    );
    return '$_temp0';
  }

  @override
  String get scanAgoUnderMinute => 'il y a < 1 min';

  @override
  String scanAgoMinutes(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String scanAgoHours(int hours) {
    return 'il y a ${hours}h';
  }

  @override
  String scanPhotoTooLarge(int mb) {
    return 'Photo trop lourde (max $mb Mo). Réessayez.';
  }

  @override
  String get scanNumberNotFound => 'Numéro introuvable. Vérifiez et réessayez.';

  @override
  String get scanQueuedTitle => 'Lecture en attente';

  @override
  String get scanUnderstoodButton => 'Compris';

  @override
  String get scanParcelDeliveredTitle => 'Colis livré !';

  @override
  String get scanRecordedTitle => 'Lecture enregistrée !';

  @override
  String get scanPhotoOfParcelLabel => 'Photo du colis';

  @override
  String get scanGpsLocationSaved => 'Lieu GPS enregistré';

  @override
  String get scanConfirmDeliveryButton => 'Confirmer la livraison';

  @override
  String get scanConfirmReadingLabel => 'Confirmer la lecture';

  @override
  String get scanConfirmParcelLabel => 'Colis';

  @override
  String get scanConfirmStepLabel => 'Étape';

  @override
  String get scanConfirmConfirmationCodeHint =>
      'Demandez au destinataire son code de retrait à 6 chiffres. Ce n\'est pas le numéro de suivi DON-…';

  @override
  String get scanValidateReadingButton => 'Valider la lecture';

  @override
  String get scanRetakePhotoButton => 'Reprendre la photo';

  @override
  String get scanConfirmQueuedNoConnectionBody =>
      'Connexion trop faible pour l\'instant. Votre lecture est gardée et partira toute seule dès que le réseau passe.';

  @override
  String get scanTerminateButton => 'Terminer';

  @override
  String get scanChooseTripTitle => 'Choisir un trajet';

  @override
  String get scanViewMyTripsAction => 'Voir mes trajets';

  @override
  String get scanLoadTripsErrorTitle => 'Impossible de charger les trajets';

  @override
  String get scanNoColisConfirmed =>
      'Aucun colis confirmé sur ce trajet pour l\'instant.';

  @override
  String get scanNoHistoryYet => 'Aucune lecture pour l\'instant';

  @override
  String get scanIdentifyTitle => 'Identifier le colis';

  @override
  String get scanOpenQrReaderTitle => 'Ouvrir le lecteur QR';

  @override
  String get scanPointQrHint => 'Pointez vers le QR du colis';

  @override
  String get scanOrDivider => 'OU';

  @override
  String get scanIdentifySubmit => 'Identifier →';

  @override
  String get scanWhichStepTitle => 'Quelle étape ?';

  @override
  String get scanPhotoMandatoryBadge => 'Photo obligatoire';

  @override
  String get scanPhotoOptionalBadge => 'Photo optionnelle';

  @override
  String get scanPhotoOpeningLoading => 'Ouverture...';

  @override
  String get scanPhotoLocating => 'Localisation…';

  @override
  String get scanCameraAccessDenied =>
      'L\'accès à l\'appareil photo est refusé. Autorisez-le dans les réglages pour prendre la photo.';

  @override
  String get scanCameraUnavailable =>
      'L\'appareil photo n\'a pas pu s\'ouvrir. Réessayez.';

  @override
  String get scanOpenSettings => 'Réglages';

  @override
  String get scanTakePhotoButton => 'Prendre la photo';

  @override
  String get scanSkipPhotoButton => 'Passer : continuer sans photo';

  @override
  String get scanAutoGeolocation => 'Géolocalisation automatique';

  @override
  String get scanQrPickerTitle => 'Lire le QR code';

  @override
  String get scanTorchTurnOnTooltip => 'Allumer la lampe';

  @override
  String get scanTorchTurnOffTooltip => 'Éteindre la lampe';

  @override
  String get scanTorchUnavailableTooltip => 'Lampe indisponible';

  @override
  String get scanQrPickerHint => 'Pointez vers le QR code du colis';

  @override
  String get scanOfflineEventDefaultLabel => 'file';

  @override
  String get scanOfflineDescPickup => 'Récupération enregistrée';

  @override
  String get scanOfflineDescTransit => 'En transit sauvegardé';

  @override
  String get scanOfflineDescDefault => 'Lecture sauvegardée';

  @override
  String get scanOfflineQueueTitle => 'Lectures hors-ligne';

  @override
  String get scanOfflineBadge => 'Hors-ligne';

  @override
  String scanOfflineQueueSectionTitle(int count) {
    return 'File d\'attente ($count)';
  }

  @override
  String get scanOfflineQueueEmpty => 'Aucune lecture en attente.';

  @override
  String get scanOfflineFooterHint =>
      'Continuez les lectures même sans réseau.';

  @override
  String get scanQueueSafeTitle => 'Vos lectures sont en sécurité';

  @override
  String scanOfflineParcelCode(String code) {
    return 'colis $code';
  }

  @override
  String get scanOfflineDescStoreArrival => 'Colis reçu au magasin';

  @override
  String get scanOfflineBatchHandoverLabel => 'Remise';

  @override
  String get scanOfflineDescHandoverBatch => 'Colis remis au voyageur';

  @override
  String get scanOfflineBatchArrivedLabel => 'Arrivée';

  @override
  String get scanOfflineDescArrivedBatch => 'Colis arrivés';

  @override
  String scanOfflineTripCode(String code) {
    return 'trajet $code';
  }

  @override
  String get scanOfflineBlockedTitle => 'Non envoyés';

  @override
  String get scanOfflineBlockedWrongStore => 'Ce colis n\'est plus pour vous';

  @override
  String get scanOfflineBlockedKyc =>
      'Vérifiez votre identité dans Moi, puis réessayez.';

  @override
  String get scanOfflineBlockedGone => 'Cette étape n\'est plus possible';

  @override
  String get scanOfflineBlockedDismiss => 'Compris';

  @override
  String get trackingSearchNumberLabel => 'Numéro de suivi';

  @override
  String get receptionConfirmTitle => 'Confirmation';

  @override
  String get receptionConfirmHeading => 'Confirmer la réception';

  @override
  String receptionChooseInFrontOf(String name) {
    return 'Devant $name, choisissez :';
  }

  @override
  String get receptionTabQr => 'Lire le QR';

  @override
  String get receptionTabCode => 'Taper le code';

  @override
  String get receptionQrTitle => 'Lire le QR code';

  @override
  String get receptionQrDescription =>
      'Demandez au voyageur d\'afficher le QR code sur son téléphone.';

  @override
  String get receptionCodeOptionLabel => 'Option 2 · code';

  @override
  String get receptionCodeTitle => 'Tapez le code reçu';

  @override
  String receptionCodeExpiresIn(String time) {
    return 'Reçu par SMS · expire dans $time';
  }

  @override
  String receptionReleaseWarning(String name) {
    return 'En confirmant, vous libérez le paiement vers $name. Si quelque chose ne va pas, contestez d\'abord.';
  }

  @override
  String get receptionContestFirst => 'contestez d\'abord';

  @override
  String get trackingTimelineShare => 'Partager le suivi';

  @override
  String get trackingEventDepartureConfirmed => 'Colis récupéré';

  @override
  String get trackingEventInTransit => 'En transit';

  @override
  String get trackingEventArrivalConfirmed => 'Arrivée confirmée';

  @override
  String get trackingGpsRecorded => 'Lieu GPS enregistré';

  @override
  String get trackingValidatedByQr => 'Validé par scan du QR';

  @override
  String get trackingValidatedByNumberWithPhoto =>
      'Validé avec le numéro, photo à l\'appui';

  @override
  String get trackingValidatedByNumber => 'Validé avec le numéro';

  @override
  String get cancellationConfirmTitle => 'Annuler ce trajet ?';

  @override
  String get cancellationIrreversibleSubtitle =>
      'Cette action est irréversible';

  @override
  String get cancellationConfirmAction => 'Confirmer l\'annulation';

  @override
  String get cancellationAutoRefundNotice =>
      'Tous les expéditeurs liés seront remboursés automatiquement.';

  @override
  String get cancellationReasonFieldLabel => 'Raison';

  @override
  String get cancellationSpecifyLabel => 'Précisez...';

  @override
  String get cancellationSpecifyHint => 'Décrivez votre raison';

  @override
  String get cancellationSelectReasonError =>
      'Veuillez sélectionner une raison';

  @override
  String get cancellationSpecifyReasonError => 'Veuillez préciser votre raison';

  @override
  String get cancellationConfirmDialogMessage =>
      'Cette action annulera votre trajet et remboursera automatiquement tous les expéditeurs concernés.';

  @override
  String get cancellationTripCanceledSnackbar => 'Trajet annulé';

  @override
  String cancellationTripCanceledWithReturnsSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Trajet annulé. Rendez les $count colis remis : leurs expéditeurs ont reçu le code de retour.',
      one:
          'Trajet annulé. Rendez le colis remis : son expéditeur a reçu le code de retour.',
    );
    return '$_temp0';
  }

  @override
  String get bidDetailReturnContactSenderHint =>
      'Retour en cours : contactez le voyageur pour récupérer votre colis.';

  @override
  String get bidDetailReturnContactTravelerHint =>
      'Retour en cours : contactez l\'expéditeur pour lui rendre son colis.';

  @override
  String get deliveryNoShowTravelerNotDeliveringTitle =>
      'Le voyageur ne livre pas';

  @override
  String get deliveryNoShowReportAbsentRecipientTitle =>
      'Signaler l\'absence du destinataire';

  @override
  String get deliveryNoShowTravelerNotDeliveringSubtitle =>
      'Injoignable ou refus de remettre le colis';

  @override
  String get deliveryNoShowReportAbsentRecipientSubtitle =>
      'Si vous êtes sur place et qu\'il ne répond pas';

  @override
  String get deliveryNoShowTravelerAbsentSheetTitle =>
      'Le voyageur ne s\'est pas présenté à la remise ?';

  @override
  String get deliveryNoShowRecipientAbsentSheetTitle =>
      'Le destinataire ne s\'est pas présenté à la remise ?';

  @override
  String get deliveryNoShowConfirmReportAction => 'Confirmer le signalement';

  @override
  String get deliveryNoShowTravelerNotDeliveringBody =>
      'Le voyageur ne livre pas le colis à votre destinataire.';

  @override
  String get deliveryNoShowRecipientAbsentBody =>
      'Le destinataire ne s\'est pas présenté au point de remise.';

  @override
  String get deliveryNoShowContestNotice =>
      'L\'autre partie aura 24 h pour contester. Le paiement reste gelé le temps de l\'instruction. Aucun versement automatique.';

  @override
  String get rematchAlternativesTitle => 'Alternatives disponibles';

  @override
  String get rematchAnnouncementUnavailable =>
      'Cette annonce n\'est plus disponible';

  @override
  String get rematchNoTravelersTitle => 'Aucun voyageur disponible';

  @override
  String get rematchNoTravelersDescription =>
      'Aucun voyageur disponible dans les 72h : votre remboursement est traité';

  @override
  String rematchTravelersAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs disponibles',
      one: '$count voyageur disponible',
    );
    return '$_temp0';
  }

  @override
  String get rematchTripCancelledTitle => 'Trajet annulé';

  @override
  String rematchSendersRefunded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expéditeurs remboursés automatiquement.',
      one: '$count expéditeur remboursé automatiquement.',
    );
    return '$_temp0';
  }

  @override
  String get rematchRefundInProgress => 'Votre remboursement est en cours.';

  @override
  String get rematchParcelReturnTitle => 'Colis à récupérer';

  @override
  String get rematchParcelReturnDescription =>
      'Une fois votre colis récupéré, ces trajets correspondent à votre envoi.';

  @override
  String get rematchBackHomeAction => 'Retour à l\'accueil';

  @override
  String get ratingRateSender => 'Évaluer l\'expéditeur';

  @override
  String ratingRateTraveler(String name) {
    return 'Évaluer $name';
  }

  @override
  String get ratingSubtitle => 'Votre avis aide la communauté Yadony';

  @override
  String get ratingSubmitAction => 'Envoyer l\'évaluation';

  @override
  String get ratingCommentLabel => 'Commentaire (facultatif)';

  @override
  String get ratingCommentHint => 'Partagez votre expérience…';

  @override
  String get ratingThanksSnackbar => 'Merci pour votre évaluation !';

  @override
  String ratingStarsSemantics(int index) {
    return 'Noter $index sur 5';
  }

  @override
  String ratingReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis',
      one: '$count avis',
    );
    return '$_temp0';
  }

  @override
  String get ratingMyReviewsTitle => 'Mes avis reçus';

  @override
  String get ratingAuthorFallbackName => 'Utilisateur Yadony';

  @override
  String get ratingEmptyTitle => 'Vous n\'avez pas encore reçu d\'avis';

  @override
  String get ratingEmptyDescription =>
      'Les notes et commentaires laissés par les voyageurs apparaîtront ici.';

  @override
  String get ratingLoadErrorTitle => 'Impossible de charger les avis';

  @override
  String get ratingReceivedHeader => 'Avis reçus';

  @override
  String ratingFilteredHeader(int stars, int count) {
    return 'Avis $stars★ · $count';
  }

  @override
  String get ratingShowAll => 'Tout afficher';

  @override
  String ratingTotalReceived(int count) {
    return 'Sur $count avis reçus';
  }

  @override
  String ratingDistributionSemantics(int stars, int count) {
    return '$stars étoiles, $count avis';
  }

  @override
  String ratingQuotedComment(String comment) {
    return '« $comment »';
  }

  @override
  String get ratingReportTooltip => 'Signaler cet avis';

  @override
  String get ratingExcludedNotice => 'Avis exclu du calcul';

  @override
  String get cancellationReasonFlightCanceled => 'Vol annulé';

  @override
  String get cancellationReasonPersonalEmergency => 'Urgence personnelle';

  @override
  String get cancellationReasonHealthIssue => 'Problème de santé';

  @override
  String get cancellationReasonItineraryChange => 'Changement d\'itinéraire';

  @override
  String get cancellationReasonOther => 'Autre';

  @override
  String get ratingStarVeryDisappointing => 'Très décevant';

  @override
  String get ratingStarDisappointing => 'Décevant';

  @override
  String get ratingStarFair => 'Correct';

  @override
  String get ratingStarGood => 'Bien';

  @override
  String get ratingStarExcellent => 'Excellent !';

  @override
  String get kycRejectionDocumentExpired =>
      'Votre pièce d\'identité est expirée. Utilisez un document valide et réessayez.';

  @override
  String get kycRejectionDocumentTypeNotSupported =>
      'Ce type de document n\'est pas accepté. Utilisez une carte d\'identité, un passeport ou un permis de conduire.';

  @override
  String get kycRejectionDocumentUnverifiedOther =>
      'Le document fourni n\'a pas pu être lu ou vérifié. Assurez-vous qu\'il est net, complet et bien éclairé, puis réessayez.';

  @override
  String get kycRejectionCountryNotSupported =>
      'Le pays de votre document n\'est pas pris en charge pour la vérification.';

  @override
  String get kycRejectionIdNumberMismatch =>
      'Les informations de votre document n\'ont pas pu être confirmées. Vérifiez qu\'elles sont bien lisibles et réessayez.';

  @override
  String get kycRejectionSelfieDocumentMissingPhoto =>
      'La photo sur votre document n\'a pas pu être comparée à votre selfie. Réessayez avec une pièce d\'identité comportant une photo nette.';

  @override
  String get kycRejectionSelfieFaceMismatch =>
      'Votre selfie ne correspond pas à la photo du document. Reprenez la vérification dans de bonnes conditions de lumière.';

  @override
  String get kycRejectionSelfieUnverified =>
      'Votre selfie n\'a pas pu être vérifié. Réessayez dans un endroit bien éclairé, sans lunettes ni couvre-chef.';

  @override
  String get kycRejectionUnderSupportedAge =>
      'La vérification d\'identité est réservée aux personnes majeures.';

  @override
  String get kycRejectionConsentDeclined =>
      'Vous avez refusé de donner votre consentement, indispensable pour vérifier votre identité.';

  @override
  String get kycRejectionSessionCanceled =>
      'La vérification a été fermée avant d\'être terminée.';

  @override
  String get kycRejectionGeneric =>
      'Nous n\'avons pas pu vérifier votre identité. Assurez-vous que votre document est lisible et réessayez.';

  @override
  String get kycAbandonSheetTitle => 'Qu\'est-ce qui vous arrête ?';

  @override
  String get kycAbandonSheetSubtitle =>
      'Une seule touche, cela nous aide à améliorer la vérification.';

  @override
  String get kycAbandonReasonNoDocument =>
      'Je n\'ai pas ma pièce d\'identité sous la main';

  @override
  String get kycAbandonReasonPrivacy =>
      'Je préfère ne pas partager mes documents';

  @override
  String get kycAbandonReasonTooLong => 'C\'est trop long';

  @override
  String get kycAbandonReasonTechnical => 'Ça ne marche pas';

  @override
  String get kycAbandonReasonLater => 'Je le ferai plus tard';

  @override
  String get kycAbandonSkip => 'Passer';

  @override
  String get kycCameraBlockedTitle => 'Caméra bloquée';

  @override
  String get kycCameraBlockedBody =>
      'La vérification d\'identité a besoin de la caméra pour photographier votre pièce et votre visage. Autorisez la caméra pour Yadony dans les réglages de votre téléphone, puis revenez ici : la vérification reprendra.';

  @override
  String get kycVerificationTitle => 'Vérification d\'identité';

  @override
  String get kycStatusNotStartedTitle => 'Vérification non démarrée';

  @override
  String get kycStatusNotStartedBody =>
      'Vous devez vérifier votre identité pour utiliser toutes les fonctionnalités de Yadony.';

  @override
  String get kycStatusVerifiedTitle => 'Identité vérifiée ✓';

  @override
  String get kycStatusVerifiedBodyRedirecting =>
      'Votre identité a été vérifiée avec succès. Redirection en cours…';

  @override
  String get kycStatusVerifiedBodyClosing =>
      'Votre identité a été vérifiée avec succès. Fermeture en cours…';

  @override
  String get kycStatusPendingTitle => 'Vérification en cours';

  @override
  String get kycStatusPendingBody =>
      'Le résultat arrive en général tout de suite. Si une photo est illisible, vous serez invité à recommencer. Vous pouvez fermer cet écran, vous serez notifié du résultat.';

  @override
  String get kycStatusTimedOutTitle =>
      'La vérification prend plus de temps que prévu';

  @override
  String get kycStatusTimedOutBody =>
      'Vous pouvez fermer cet écran et revenir plus tard. Votre badge ✓ apparaîtra automatiquement dès que la vérification sera terminée.';

  @override
  String get kycStatusRejectedTitle => 'Vérification échouée';

  @override
  String get kycStatusPollingIndicator => 'Vérification automatique en cours';

  @override
  String get kycStatusStartAction => 'Commencer la vérification';

  @override
  String get kycStatusRetryAction => 'Réessayer la vérification';

  @override
  String get kycStatusResumeAction => 'Reprendre la vérification';

  @override
  String get kycStatusBackToApp => 'Retour à l\'app';

  @override
  String get kycStatusContinueLater => 'Continuer plus tard';

  @override
  String get kycWebviewLoadError =>
      'Impossible de charger la page de vérification';

  @override
  String get kycRequiredTitle => 'Vérification requise';

  @override
  String get kycRequiredMessageNotStarted =>
      'Pour envoyer un colis, votre identité doit être vérifiée.';

  @override
  String get kycRequiredMessageRejected =>
      'Votre vérification a échoué. Réessayez pour pouvoir envoyer un colis.';

  @override
  String get kycRequiredMessagePending =>
      'Votre vérification est en cours. Vous pourrez envoyer une fois votre identité validée.';

  @override
  String get kycRequiredCallMessageNotStarted =>
      'Pour protéger tout le monde, seuls les comptes vérifiés peuvent appeler. Votre numéro reste caché.';

  @override
  String get kycRequiredCallMessageRejected =>
      'Votre vérification a échoué. Réessayez pour pouvoir appeler. Votre numéro reste caché.';

  @override
  String get kycRequiredCallMessagePending =>
      'Votre vérification est en cours. Vous pourrez appeler une fois votre identité validée.';

  @override
  String get kycRequiredVerifyAction => 'Vérifier mon identité';

  @override
  String get kycInfoDuration =>
      'Environ 2 à 5 minutes pour scanner votre pièce et faire un selfie';

  @override
  String get kycInfoSecureProcess => 'Processus de vérification sécurisé';

  @override
  String get kycOnboardingTitle => 'Vérifiez votre identité';

  @override
  String get kycOnboardingSubtitle =>
      'Requis pour publier des annonces sur Yadony';

  @override
  String get kycOnboardingStartAction => 'Démarrer la vérification';

  @override
  String get kycOnboardingIdSelfieRequired =>
      'Pièce d\'identité + selfie requis';

  @override
  String get profileSectionAccount => 'Mon compte';

  @override
  String get profileSectionMoney => 'Argent';

  @override
  String get profileMoneyReceivePayments => 'Recevoir mes paiements';

  @override
  String get profileMoneyVerifyIdentityToActivate =>
      'Vérifiez votre identité pour activer';

  @override
  String get profileMoneyMobileMoneyPayout => 'Versement mobile money';

  @override
  String get profileMoneyMobileMoneyPayoutSubtitle =>
      'Zone CFA : Orange Money, MTN, Moov';

  @override
  String get profileMoneyCashCommissionCard =>
      'Carte des frais de service en espèces';

  @override
  String get profileMoneyPreferences => 'Préférences';

  @override
  String get profileMoneyPreferencesSubtitle => 'Devise, pays, unités';

  @override
  String get profileSectionReputation => 'Ma réputation';

  @override
  String get profileReputationPublicProfile => 'Mon profil public';

  @override
  String get profileReputationPublicProfileSubtitle =>
      'Ce que voient les autres';

  @override
  String get profileReputationMyReviews => 'Mes avis reçus';

  @override
  String get profileSectionAdvantages => 'Mes avantages';

  @override
  String get profileAdvantagesProProfile => 'Mon profil PRO';

  @override
  String get profileAdvantagesUpgradeToPro => 'Passer en compte PRO';

  @override
  String get profileAdvantagesReferral => 'Parrainages';

  @override
  String get profileReferralZeroInvited => '0 invité';

  @override
  String get profileAdvantagesHaveReferralCode => 'J\'ai un code parrain';

  @override
  String get profileSectionTracking => 'Suivi';

  @override
  String get profileTrackingDisputes => 'Mes litiges';

  @override
  String get profileTrackingDisputesSubtitle => 'Suivi de vos litiges';

  @override
  String get profileTrackingSubscriptions => 'Mes abonnements';

  @override
  String get profileTrackingSubscriptionsSubtitle =>
      'Les voyageurs dont vous suivez les trajets';

  @override
  String get profileSectionHelp => 'Aide';

  @override
  String get profileHelpFaq => 'FAQ & aide';

  @override
  String get profileHelpFaqSubtitle => 'Réponses aux questions fréquentes';

  @override
  String get profileHelpCommunity => 'Réseaux sociaux et tutoriels';

  @override
  String get profileHelpCommunitySubtitle => 'Vidéos et communauté Yadony';

  @override
  String get profileHelpContactSupport => 'Contacter le support';

  @override
  String get profileHelpContactSupportSubtitle =>
      'Réponse généralement sous 24 h';

  @override
  String get profileHelpRateApp => 'Noter Yadony';

  @override
  String get profileHelpRateAppSubtitle =>
      'Votre avis aide d\'autres personnes à nous trouver';

  @override
  String get profileContactTypePhone => 'Téléphone';

  @override
  String get profileContactTypeEmail => 'E-mail';

  @override
  String get profileNotAdded => 'Non ajouté';

  @override
  String get profileAddBadge => '+ Ajouter';

  @override
  String get profileAccountIdentityDocuments => 'Documents d\'identité';

  @override
  String get profileKycVerifiedLabel => 'Vérifié';

  @override
  String get profileKycInProgressLabel => 'En cours';

  @override
  String get profileKycToVerifyLabel => 'Vérifier';

  @override
  String get profileCompletionVerifyIdentity => 'Vérifier mon identité';

  @override
  String get profileCompletionActivatePayments => 'Activer les paiements';

  @override
  String get profileFieldPhotoShort => 'Photo';

  @override
  String get profileFieldFirstName => 'Prénom';

  @override
  String get profileFieldLastNameShort => 'Nom';

  @override
  String get profileFieldEmailShort => 'Email';

  @override
  String get profileFieldPhone => 'Téléphone';

  @override
  String get profileFieldCity => 'Ville';

  @override
  String get profileFieldAbout => 'À propos';

  @override
  String profileCompletionSemantics(int percent) {
    return 'Compte complété à $percent pour cent. Compléter maintenant.';
  }

  @override
  String get profileCompletionCta => 'Complétez votre compte';

  @override
  String profileCompletionShort(int percent) {
    return '$percent% complété · Compléter maintenant';
  }

  @override
  String profileItemToComplete(String label) {
    return '$label, à compléter';
  }

  @override
  String get profileProBadge => 'PRO';

  @override
  String get profileChipPhoneVerified => 'Tél. ✓';

  @override
  String get profileChipPhoneMissing => 'Tél. manquant';

  @override
  String get profileChipEmailVerified => 'Email ✓';

  @override
  String get profileChipEmailMissing => 'Email manquant';

  @override
  String get profileChipIdentityVerified => 'Identité ✓';

  @override
  String get profileMenuEditProfile => 'Modifier le profil';

  @override
  String get profileMenuSettings => 'Paramètres';

  @override
  String get profileMenuAccountSection => 'Mon compte';

  @override
  String get profileMenuExportData => 'Télécharger mes données';

  @override
  String get profileMenuExportDataSubtitle => 'Export RGPD au format JSON';

  @override
  String get profileMenuGpPro => 'Devenir GP Pro';

  @override
  String get profileLogoutAction => 'Se déconnecter';

  @override
  String get profileMenuDeleteAccount => 'Supprimer mon compte';

  @override
  String get profileMenuDeleteAccountSubtitle =>
      'Délai de rétractation de 30 jours';

  @override
  String get profileSkeletonLoadingSemantics => 'Chargement du profil';

  @override
  String get profileSkeletonUnavailableTitle => 'Profil indisponible';

  @override
  String get profileSkeletonUnavailableBody =>
      'Impossible de charger votre compte. Vérifiez votre connexion, puis réessayez.';

  @override
  String profileDeletionScheduled(String date) {
    return 'Suppression planifiée le $date';
  }

  @override
  String get profileDeletionCancelAction => 'Annuler la suppression';

  @override
  String get profileDeletionRefundsNotice =>
      'Les remboursements déjà lancés ne sont pas annulés.';

  @override
  String get profileWalletBalanceLabel => 'Solde';

  @override
  String get profileWalletTopUpSemantics => 'Recharger le portefeuille';

  @override
  String get profileWalletUnavailable => 'Solde indisponible';

  @override
  String get contactEditPhoneTitle => 'Modifier le numéro';

  @override
  String get contactSendCodeAction => 'Envoyer le code';

  @override
  String get contactVerifyAction => 'Vérifier';

  @override
  String get contactEditEmailTitle => 'Modifier l\'email';

  @override
  String get contactAddPhoneTitle => 'Ajouter un numéro';

  @override
  String get contactPhoneAddedSuccess => 'Numéro ajouté avec succès !';

  @override
  String get contactPhoneNumberLabel => 'Numéro de téléphone';

  @override
  String get contactPhoneOtpNotice =>
      'Un code de vérification sera envoyé par SMS.';

  @override
  String get contactDialCodeTitle => 'Indicatif';

  @override
  String get contactAddEmailTitle => 'Ajouter un email';

  @override
  String get contactEmailVerifiedSuccess => 'Email vérifié avec succès !';

  @override
  String get contactEmailAddressLabel => 'Adresse email';

  @override
  String get contactEmailOtpNotice =>
      'Un code de vérification sera envoyé à cet email.';

  @override
  String contactCodeSentTo(String destination) {
    return 'Code envoyé à $destination';
  }

  @override
  String get profileCommunityJoinTitle => 'Rejoindre la communauté';

  @override
  String get profileCommunityJoinSubtitle =>
      'Retrouvez les espaces officiels Yadony.';

  @override
  String get profileCommunityActionJoin => 'Rejoindre';

  @override
  String get profileCommunityActionFollow => 'Suivre';

  @override
  String get profileCommunityActionSubscribe => 'S’abonner';

  @override
  String get profileLogoutConfirmTitle => 'Se déconnecter ?';

  @override
  String get profileLogoutConfirmMessage =>
      'Vous devrez vous reconnecter pour continuer.';

  @override
  String get profileMenuButtonTooltip => 'Menu';

  @override
  String get profileHeaderOpenSemantics => 'Ouvrir mon profil';

  @override
  String get profileFooterVersion => 'Yadony v1.0.0 · Made with ❤️ in Paris';

  @override
  String get editProfileImageOnlyError =>
      'Seules les images sont acceptées (pas de vidéo).';

  @override
  String editProfilePhotoTooLarge(int maxMb) {
    return 'Photo trop lourde (max $maxMb Mo).';
  }

  @override
  String get profileEditChangePhotoSemantics => 'Changer la photo de profil';

  @override
  String get profileEditChangePhotoLabel => 'Modifier la photo';

  @override
  String get profileEditSectionIdentity => 'Identité';

  @override
  String get profileEditLastNameFieldLabel => 'Nom de famille';

  @override
  String get profileEditNoBioPlaceholder => 'Aucune présentation';

  @override
  String get profileEditBioFieldLabel => 'Présentation';

  @override
  String get profileEditSectionContact => 'Coordonnées';

  @override
  String get profileFieldEmailAllCaps => 'Email';

  @override
  String get profileEditSectionPersonalInfo => 'Informations personnelles';

  @override
  String get profileFieldCityAllCaps => 'Ville';

  @override
  String get profileEditCityPlaceholder => 'Non renseignée';

  @override
  String get profileEditSectionPreferences => 'Préférences';

  @override
  String get profileFieldLanguagesAllCaps => 'Langues parlées';

  @override
  String get profileEditLanguagesPlaceholder => 'Non renseignées';

  @override
  String get profileEditLanguagesFieldLabel => 'Langues parlées';

  @override
  String get profileEditCompletionGaugeTitle => 'Profil complet';

  @override
  String get profileEditCompletionGaugeSubtitle =>
      'Photo, identité, coordonnées et informations complètent votre profil';

  @override
  String get profileEditNoNamePlaceholder => 'Ajoutez votre prénom et nom';

  @override
  String get profileAddBadgeAction => 'Ajouter';

  @override
  String get communityEmptyTitle => 'Aucun contenu pour le moment';

  @override
  String get communityEmptyDescription =>
      'Aucun tutoriel ni espace communautaire à afficher pour le moment.';

  @override
  String get communityDemosTitle => 'Démos des fonctionnalités';

  @override
  String get communityDemosSubtitle =>
      'Chaque fonctionnalité de Yadony expliquée en vidéo.';

  @override
  String get communityTutorialsTitle => 'Tutoriels vidéo';

  @override
  String get communityTutorialsSubtitle =>
      'Apprenez les parcours essentiels de Yadony.';

  @override
  String get profileLanguageFrench => 'Français';

  @override
  String get profileLanguageWolof => 'Wolof';

  @override
  String get profileLanguageBambara => 'Bambara';

  @override
  String get profileLanguageEnglish => 'Anglais';

  @override
  String get profileLanguageSpanish => 'Espagnol';

  @override
  String get profileLanguageArabic => 'Arabe';

  @override
  String get profileLanguagePortuguese => 'Portugais';

  @override
  String get profileLanguageGerman => 'Allemand';

  @override
  String get profileLanguageItalian => 'Italien';

  @override
  String get profileLanguageChinese => 'Chinois';

  @override
  String get profileLanguageHindi => 'Hindi';

  @override
  String get profileLanguageRussian => 'Russe';

  @override
  String get profileLanguageTurkish => 'Turc';

  @override
  String get profileLanguageDioula => 'Dioula';

  @override
  String get profileLanguageFula => 'Peul';

  @override
  String get profileLanguageSoninke => 'Soninké';

  @override
  String get profileLanguageMalinke => 'Malinké';

  @override
  String get profileLanguageHausa => 'Haoussa';

  @override
  String get profileLanguageYoruba => 'Yoruba';

  @override
  String get profileLanguageIgbo => 'Igbo';

  @override
  String get profileLanguageLingala => 'Lingala';

  @override
  String get profileLanguageSwahili => 'Swahili';

  @override
  String get profileLanguageAmharic => 'Amharique';

  @override
  String get profileLanguageMoore => 'Moré';

  @override
  String get profileEditLanguagesAdd => 'Ajouter une langue';

  @override
  String get profileLanguagesSheetSearchHint => 'Rechercher une langue';

  @override
  String get profileLanguagesSheetOther => 'Autre langue';

  @override
  String get profileLanguagesSheetOtherHint => 'Nom de la langue';

  @override
  String get profileLanguagesSheetOtherAdd => 'Ajouter';

  @override
  String get profileLanguagesSheetValidate => 'Valider';

  @override
  String get profileLanguagesSheetNoMatch =>
      'Aucune langue trouvée. Ajoutez-la avec « Autre langue ».';

  @override
  String profileEditLanguageRemove(String language) {
    return 'Retirer $language';
  }

  @override
  String get profileEditViewPhotoSemantics =>
      'Voir la photo de profil en grand';

  @override
  String get profilePublicOwnProfileTitle => 'Ce que les autres voient';

  @override
  String get profilePublicTitleFallback => 'Profil';

  @override
  String get profilePublicMoreOptionsTooltip => 'Plus d\'options';

  @override
  String get profilePublicReportAction => 'Signaler';

  @override
  String profilePublicReportUserAction(String name) {
    return 'Signaler $name';
  }

  @override
  String profilePublicBlockUserAction(String name) {
    return 'Bloquer $name';
  }

  @override
  String get profilePublicLoadErrorTitle => 'Impossible de charger le profil';

  @override
  String profilePublicRatingLine(String rating, int count, String memberSince) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis',
      one: '$count avis',
    );
    return '⭐ $rating · $_temp0 · $memberSince';
  }

  @override
  String get profilePublicVerified => '✓ Vérifié';

  @override
  String get profilePublicProBadge => 'PRO';

  @override
  String get profilePublicStatRatingLabel => 'Note';

  @override
  String get profilePublicStatDeliveriesLabel => 'Livraisons';

  @override
  String get profilePublicAboutSectionLabel => 'À propos';

  @override
  String get profilePublicLanguagesSectionLabel => 'Langues';

  @override
  String get profilePublicBadgesSectionLabel => 'Badges';

  @override
  String get profilePublicContactCallLabel => 'Joignable par appel';

  @override
  String get profilePublicContactMessageLabel => 'Joignable par message';

  @override
  String get profilePublicContactBothLabel => 'Appel & message';

  @override
  String get profilePublicAvailabilitySectionLabel => 'Disponibilité';

  @override
  String profilePublicRespondsWithin(int hours) {
    return 'Répond en < ${hours}h';
  }

  @override
  String get profilePublicRecentReviewsSectionLabel => 'Avis récents';

  @override
  String get profilePublicNoReviewsYet => 'Aucun avis pour le moment.';

  @override
  String profilePublicSeeAllReviews(int count) {
    return 'Voir tous les avis ($count) ›';
  }

  @override
  String get gpShowcasePosterOpen => 'Voir l\'affiche en grand';

  @override
  String get vitrineTitle => 'Ma vitrine';

  @override
  String get vitrineRowSubtitle =>
      'Affiche, phrase, prix : ce que voient les clients';

  @override
  String get vitrinePosterRow => 'Affiche';

  @override
  String get vitrinePosterNone => 'Aucune pour le moment';

  @override
  String get vitrinePosterPending => 'Nouvelle affiche en vérification';

  @override
  String vitrinePosterRejected(String reason) {
    return 'Refusée : $reason';
  }

  @override
  String get vitrinePosterOnline => 'En ligne sur votre profil';

  @override
  String get vitrinePillPending => 'En vérification';

  @override
  String get vitrinePillRejected => 'À corriger';

  @override
  String get vitrinePillOnline => 'En ligne';

  @override
  String get vitrineReasonPhone => 'contient un numéro de téléphone';

  @override
  String get vitrineReasonLink => 'contient un lien ou une adresse de site';

  @override
  String get vitrineReasonInappropriate => 'image choquante ou trompeuse';

  @override
  String get vitrineReasonBlurry => 'photo floue ou illisible';

  @override
  String get vitrineReasonOther => 'ne respecte pas les règles';

  @override
  String get vitrineTaglineRow => 'Phrase d\'accroche';

  @override
  String get vitrineTaglineEmpty => 'Une ligne sous votre nom';

  @override
  String get vitrinePricesRow => 'Prix par article';

  @override
  String get vitrinePricesSubtitle => 'Ceux qui s\'affichent sur votre profil';

  @override
  String get vitrineSeeProfile => 'Voir mon profil';

  @override
  String get vitrineSeeProfileSubtitle => 'Comme un client le voit';

  @override
  String get vitrineUnavailable => 'Ma vitrine arrive bientôt.';

  @override
  String get vitrinePickTitle => 'Votre affiche';

  @override
  String get vitrinePickBody =>
      'Une photo de vous, de votre valise ou de votre magasin, sans adresse de site. L\'équipe Yadony vérifie chaque affiche.';

  @override
  String get vitrinePickGallery => 'Choisir une photo';

  @override
  String get vitrinePickCamera => 'Prendre une photo';

  @override
  String get vitrinePickFailed => 'Cette photo ne peut pas être utilisée.';

  @override
  String get vitrinePlaceTitle => 'Placer l\'affiche';

  @override
  String get vitrinePlaceHeading => 'Choisissez la partie visible';

  @override
  String get vitrinePlaceBody =>
      'Faites glisser le cadre. Il montre le bandeau de votre profil ; l\'affiche entière s\'ouvre quand un client la touche.';

  @override
  String get vitrinePlacePreview => 'Aperçu du haut de votre profil';

  @override
  String get vitrinePlaceSend => 'Envoyer pour vérification';

  @override
  String get vitrinePlaceFailed => 'L\'affiche n\'a pas pu partir. Réessayez.';

  @override
  String get vitrineSentTitle => 'Affiche envoyée';

  @override
  String get vitrineSentBody =>
      'L\'équipe Yadony la vérifie. Vous recevrez une notification. En attendant, votre profil garde son affiche actuelle.';

  @override
  String get vitrineSentBack => 'Retour à ma vitrine';

  @override
  String get vitrineTaglineTitle => 'Phrase d\'accroche';

  @override
  String get vitrineTaglineHelp =>
      'Elle s\'affiche sous votre nom. 40 caractères, sans numéro ni lien.';

  @override
  String get vitrineTaglineLabel => 'Votre phrase';

  @override
  String get vitrineTaglineSave => 'Enregistrer';

  @override
  String get vitrineTaglineContact =>
      'Un numéro de téléphone ou un lien n\'est pas permis.';

  @override
  String get vitrineTaglineTooLong => '40 caractères au plus.';

  @override
  String get vitrineTaglineFailed =>
      'La phrase n\'a pas pu être enregistrée. Réessayez.';

  @override
  String get vitrineNotGpPro => 'Ma vitrine est réservée aux GP Pro.';

  @override
  String get vitrinePlaceHiddenNote =>
      'La partie voilée est cachée par la carte du profil.';

  @override
  String get inquiryGpProBannerLabel => 'Question à un GP Pro';

  @override
  String get inquiryGpProBannerAction => 'Voir son profil et ses départs';

  @override
  String get inquiryGpProCardTitle => 'Prêt à envoyer un colis ?';

  @override
  String get inquiryGpProSeeTrips => 'Voir ses départs';

  @override
  String inquiryGpProIntroNote(int limit, String name) {
    return 'Vous pouvez envoyer $limit messages. $name peut répondre sans limite. Texte seul, sans photo.';
  }

  @override
  String inquiryGpProLockedMessage(int limit) {
    return 'Vous avez envoyé vos $limit messages. Envoyez un colis pour continuer.';
  }

  @override
  String get parcelStatusLeadSender => 'Votre colis est';

  @override
  String get parcelStatusLeadTraveler => 'Ce colis est';

  @override
  String get profileGpProActiveLabel => 'Mon badge';

  @override
  String get tripPublishItemPricesToggle => 'Ajouter ces prix à ce trajet';

  @override
  String get tripPublishItemPricesExcluded =>
      'Ce trajet sera au kilo seulement. Vos prix par article restent enregistrés.';

  @override
  String get profileUserFallback => 'Utilisateur';

  @override
  String get followFollowButton => 'S\'abonner';

  @override
  String get followFollowingButton => 'Abonné';

  @override
  String get followUnfollowDialogTitle => 'Se désabonner ?';

  @override
  String get followUnfollowButton => 'Se désabonner';

  @override
  String get profilePublicUnfollowDialogMessage =>
      'Vous ne recevrez plus les notifications de ce voyageur.';

  @override
  String get profilePublicEnablePushTooltip => 'Activer les notifications';

  @override
  String get profilePublicDisablePushTooltip => 'Désactiver les notifications';

  @override
  String get shipmentsHistoryTitle => 'Historique des livraisons';

  @override
  String get shipmentsHistoryEmptyTitle => 'Aucune livraison terminée';

  @override
  String get shipmentsHistoryEmptyDescription =>
      'Vos livraisons terminées s\'afficheront ici.';

  @override
  String shipmentsHistoryDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il y a $count jours',
      one: 'Il y a $count jour',
    );
    return '$_temp0';
  }

  @override
  String get shipmentsHistoryDetailsButton => 'Voir détails';

  @override
  String get allReviewsSheetTitle => 'Avis';

  @override
  String get faqFindAnswerTitle => 'Trouver une réponse';

  @override
  String get faqFindAnswerSubtitle =>
      'Recherchez une réponse ou parcourez les catégories.';

  @override
  String get faqSearchHint => 'Rechercher dans l’aide';

  @override
  String get faqEmptyResultsTitle => 'Aucun résultat';

  @override
  String get faqEmptyResultsDescription =>
      'Essayez avec d\'autres mots-clés ou contactez notre équipe.';

  @override
  String get faqContactCardTitle => 'Vous n’avez pas trouvé votre réponse ?';

  @override
  String get faqContactCardSubtitle => 'Notre équipe est là pour vous aider.';

  @override
  String get faqAccountTitle => 'Compte & identité';

  @override
  String get faqAnnouncementsTitle => 'Annonces & demandes';

  @override
  String get faqPaymentsTitle => 'Paiements & remboursements';

  @override
  String get faqDeliveryTitle => 'Suivi & livraison';

  @override
  String get faqSafetyTitle => 'Sécurité & données';

  @override
  String get faqAccountIdentityRequiredQ =>
      'Pourquoi la vérification d\'identité est-elle obligatoire ?';

  @override
  String get faqAccountIdentityRequiredA =>
      'Elle peut être demandée par nos partenaires de paiement et par les obligations applicables à certaines transactions. Elle nous permet aussi de lutter contre la fraude et de protéger les utilisateurs de Yadony.';

  @override
  String get faqAccountIdentityDelayQ =>
      'Combien de temps prend la validation ?';

  @override
  String get faqAccountIdentityDelayA =>
      'La validation est souvent réalisée en quelques minutes. Si une vérification manuelle est nécessaire, le délai peut être plus long.';

  @override
  String get faqAccountIdentityDocumentsQ => 'Quels documents sont acceptés ?';

  @override
  String get faqAccountIdentityDocumentsA =>
      'Carte nationale d\'identité, passeport ou titre de séjour en cours de validité. Le document doit être lisible et non expiré.';

  @override
  String get faqAccountWithoutIdentityQ =>
      'Puis-je utiliser Yadony sans vérifier mon identité ?';

  @override
  String get faqAccountWithoutIdentityA =>
      'Vous pouvez explorer les annonces sans vérifier votre identité. Certaines actions, notamment envoyer, transporter ou recevoir des paiements, peuvent nécessiter une vérification.';

  @override
  String get faqAnnouncementsPublishTripQ =>
      'Comment publier un trajet en tant que voyageur ?';

  @override
  String get faqAnnouncementsPublishTripA =>
      'Depuis Accueil ou Activités, choisissez \"Publier un trajet\". Renseignez la ville de départ, la destination, la date et la capacité disponible.';

  @override
  String get faqAnnouncementsPublishRequestQ =>
      'Comment publier une demande d\'envoi ?';

  @override
  String get faqAnnouncementsPublishRequestA =>
      'Depuis Accueil ou Activités, touchez \"Envoyer un colis\". Décrivez le colis, son poids estimé et le destinataire. Les voyageurs compatibles pourront proposer une offre.';

  @override
  String get faqAnnouncementsEditRequestQ =>
      'Puis-je modifier ma demande après publication ?';

  @override
  String get faqAnnouncementsEditRequestA =>
      'Vous pouvez modifier une demande tant qu\'aucune offre n\'a été acceptée. Après acceptation, contactez le support si une information importante doit être corrigée.';

  @override
  String get faqPaymentsPaymentTimingQ => 'Quand suis-je débité ?';

  @override
  String get faqPaymentsPaymentTimingA =>
      'Pour un paiement par carte, les fonds sont sécurisés lors de l\'acceptation puis libérés selon l\'avancement de la livraison. Pour les espèces et le Mobile Money, suivez les indications affichées au moment de choisir le moyen de paiement.';

  @override
  String get faqPaymentsRefundQ =>
      'Comment se passe le remboursement en cas d\'annulation ?';

  @override
  String get faqPaymentsRefundA =>
      'Le remboursement dépend du moyen de paiement et du moment de l\'annulation. Un paiement par carte est recrédité sur le moyen utilisé après traitement. Pour le Mobile Money, le délai dépend de l\'opérateur. En espèces, Yadony ne détient pas les fonds et ne peut pas effectuer automatiquement le remboursement.';

  @override
  String get faqPaymentsRefundAWithFee =>
      'Le remboursement dépend du moyen de paiement et du moment de l\'annulation. Un paiement par carte est recrédité sur le moyen utilisé après traitement. Pour le Mobile Money, le délai dépend de l\'opérateur. En espèces, Yadony ne détient pas les fonds et ne peut pas effectuer automatiquement le remboursement. Si vous annulez un colis déjà accepté, des frais d\'annulation peuvent être retenus selon le délai avant le départ.';

  @override
  String get faqPaymentsCommissionQ => 'Pourquoi des frais de service ?';

  @override
  String get faqPaymentsCommissionA =>
      'Les frais de service couvrent les frais de paiement, le support, la prévention de la fraude et le développement de la plateforme.';

  @override
  String get faqPaymentsPaymentSecurityQ =>
      'Les paiements sont-ils sécurisés ?';

  @override
  String get faqPaymentsPaymentSecurityA =>
      'Les paiements en ligne sont traités par les prestataires indiqués dans l\'application. Yadony ne stocke pas les données complètes de votre carte. Un paiement en espèces n\'est pas placé sous séquestre : ne payez jamais en dehors du parcours convenu dans l\'application.';

  @override
  String get faqDeliveryHandoverQrQ => 'Comment fonctionne le QR de remise ?';

  @override
  String get faqDeliveryHandoverQrA =>
      'À la remise du colis, le QR code confirme la prise en charge et déclenche le suivi. Sans connexion, la lecture est mémorisée sur l\'appareil puis synchronisée à la reconnexion.';

  @override
  String get faqDeliveryParcelMissingQ =>
      'Que faire si le colis n\'arrive pas ?';

  @override
  String get faqDeliveryParcelMissingA =>
      'Ouvrez un litige depuis \"Mes litiges\" dès que vous constatez le problème. Ajoutez les photos, messages et informations de suivi disponibles. Les délais applicables sont rappelés dans le parcours de signalement.';

  @override
  String get faqDeliveryDeliveryDelayQ =>
      'Quel est le délai de livraison moyen ?';

  @override
  String get faqDeliveryDeliveryDelayA =>
      'Le délai dépend du trajet choisi et de la date annoncée par le voyageur. Vérifiez toujours les informations du trajet avant d\'accepter une offre.';

  @override
  String get faqSafetyLostParcelQ =>
      'Que se passe-t-il si mon colis est perdu ?';

  @override
  String faqSafetyLostParcelA(String cap) {
    return 'Yadony ne couvre pas automatiquement la perte d\'un colis. Après investigation, un remboursement jusqu\'à $cap € peut être accordé si toutes les conditions sont respectées :\n\n• paiement par carte effectué dans Yadony ;\n• aucun paiement ou accord conclu hors plateforme ;\n• QR codes de dépôt et de remise utilisés ;\n• litige ouvert dans les 15 jours suivant la date prévue ;\n• contenu conforme aux objets autorisés.\n\nToute décision reste soumise à la validation de l\'équipe Yadony.';
  }

  @override
  String get faqSafetyDisputeQ =>
      'Que faire en cas de litige avec un voyageur ?';

  @override
  String get faqSafetyDisputeA =>
      'Ouvrez \"Mes litiges\" depuis votre profil et fournissez les éléments utiles : photos, messages et suivi. Notre équipe examine ensuite le dossier et vous tient informé dans l\'application.';

  @override
  String get faqSafetyPersonalDataQ =>
      'Mes données personnelles sont-elles protégées ?';

  @override
  String get faqSafetyPersonalDataA =>
      'Yadony applique des mesures de sécurité pour protéger les données et ne vend pas vos informations personnelles. Vous pouvez consulter la politique de confidentialité et gérer vos préférences dans Paramètres.';

  @override
  String get faqSafetyDeleteAccountQ => 'Comment supprimer mon compte ?';

  @override
  String get faqSafetyDeleteAccountA =>
      'Dans l\'onglet Moi, ouvrez le menu ☰ puis « Supprimer mon compte ». Vous pouvez choisir une pause réversible de 30 jours ou une suppression immédiate définitive. Une transaction en cours peut temporairement bloquer la suppression.';

  @override
  String get helpTutorialScreenTitle => 'Tutoriel vidéo';

  @override
  String get helpTutorialNotFoundTitle => 'Tutoriel introuvable';

  @override
  String get helpTutorialNotFoundDescription =>
      'Ce tutoriel n’est plus disponible.';

  @override
  String get helpTutorialSubscribeChannelButton => 'S’abonner à la chaîne';

  @override
  String helpTutorialPlayerSemanticsLabel(String title) {
    return 'Lecteur vidéo : $title';
  }

  @override
  String get helpTutorialPlaybackErrorTitle => 'Lecture impossible';

  @override
  String get helpTutorialPlaybackErrorDescription =>
      'Vérifiez votre connexion ou ouvrez la vidéo directement dans YouTube.';

  @override
  String get helpTutorialOpenInYoutubeButton => 'Ouvrir dans YouTube';

  @override
  String helpTutorialCardSemanticsLabel(String title) {
    return 'Lire le tutoriel $title';
  }

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsSectionAppearance => 'Apparence';

  @override
  String get settingsThemeLabel => 'Thème';

  @override
  String get settingsThemeSubtitle => 'Prioritaire sur le réglage système';

  @override
  String get settingsFlightsVisibleLabel => 'Afficher les billets d\'avion';

  @override
  String get settingsFlightsVisibleSubtitle =>
      'Bons plans et alertes prix dans Activités';

  @override
  String get settingsFlightsPauseTitle =>
      'Mettre aussi vos alertes prix en pause ?';

  @override
  String settingsFlightsPauseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Vous avez $count alertes actives. Masquer les billets ne coupe pas leurs notifications. Vous pourrez les relancer depuis Mes alertes prix.',
      one:
          'Vous avez 1 alerte active. Masquer les billets ne coupe pas ses notifications. Vous pourrez la relancer depuis Mes alertes prix.',
    );
    return '$_temp0';
  }

  @override
  String get settingsFlightsPauseConfirm => 'Mettre en pause';

  @override
  String get settingsFlightsPauseKeep => 'Garder les alertes';

  @override
  String settingsFlightsPauseDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alertes mises en pause',
      one: '1 alerte mise en pause',
    );
    return '$_temp0';
  }

  @override
  String get settingsFlightsPausePartialError =>
      'Certaines alertes n\'ont pas pu être mises en pause. Réessayez depuis Mes alertes prix.';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsThemeAuto => 'Auto';

  @override
  String get settingsSectionLanguage => 'Langue & communication';

  @override
  String get settingsSectionSecurityData => 'Sécurité & données';

  @override
  String get securityTitle => 'Sécurité';

  @override
  String get settingsSecuritySubtitle => 'Biométrie, PIN, sessions';

  @override
  String get settingsPrivacyLabel => 'Confidentialité';

  @override
  String get settingsPrivacySubtitle => 'Visibilité profil, numéro';

  @override
  String get settingsMyData => 'Mes données';

  @override
  String get settingsMyDataSubtitle => 'Export RGPD';

  @override
  String get settingsSectionPersonalization => 'Personnalisation';

  @override
  String get settingsNotificationsLabel => 'Notifications';

  @override
  String get settingsNotificationsSubtitle => 'Par type d\'alerte';

  @override
  String get settingsPreferencesLabel => 'Préférences';

  @override
  String get settingsPreferencesSubtitle => 'kg/lbs, devise, rayon de collecte';

  @override
  String get settingsAccessibilityLabel => 'Accessibilité';

  @override
  String get settingsAccessibilitySubtitle => 'Contraste, taille de police';

  @override
  String get settingsSectionInformation => 'Informations';

  @override
  String get settingsSectionAssistant => 'Assistant';

  @override
  String get settingsAssistantBubbleLabel => 'Bulle de l\'assistant';

  @override
  String get settingsAssistantBubbleSubtitle =>
      'Visible sur tous les écrans. Éteinte, l\'assistant reste accessible depuis l\'en-tête de Messages.';

  @override
  String get settingsAssistantBubbleReset => 'Remettre la bulle à sa place';

  @override
  String get settingsTermsLabel => 'CGU';

  @override
  String get settingsPrivacyPolicyLabel => 'Politique de confidentialité';

  @override
  String get settingsReportProblemLabel => 'Signaler un problème';

  @override
  String get settingsReportProblemSubtitle =>
      'Incident, bug, litige (avec captures)';

  @override
  String get diagnosticsTitle => 'Diagnostics';

  @override
  String get settingsDiagnosticsSubtitle => 'Version, signaler un bug';

  @override
  String get devicesTitle => 'Appareils connectés';

  @override
  String get devicesSubtitle => 'Voir et révoquer les sessions actives';

  @override
  String get pinRemovedMessage =>
      'Code PIN retiré, l\'app s\'ouvrira sans code';

  @override
  String get securitySectionPayments => 'Paiements';

  @override
  String get securityBiometricBeforePayment => 'Biométrie avant paiement';

  @override
  String get securityFingerprintOrFaceId => 'Empreinte digitale ou Face ID';

  @override
  String get securityUnavailableOnDevice => 'Non disponible sur cet appareil';

  @override
  String get securitySectionApplication => 'Application';

  @override
  String get securityAppLockTitle => 'Verrouillage de l\'app';

  @override
  String get securityAppLockBiometricSubtitle =>
      'Biométrie ou Face ID à l\'ouverture';

  @override
  String get securityAppLockNeedsPinSubtitle =>
      'Nécessite d\'activer le code PIN ci-dessous';

  @override
  String get securitySectionAuthentication => 'Authentification';

  @override
  String get securityPinOnLaunchTitle => 'Code PIN à l\'ouverture';

  @override
  String get securityPinRequestedSubtitle =>
      'Demandé à chaque ouverture de Yadony';

  @override
  String get securityPinDisabledSubtitle =>
      'Désactivé, l\'app s\'ouvre sans code';

  @override
  String get pinChangeTitle => 'Modifier le code PIN';

  @override
  String get securityPinCodeLength => 'Code à 6 chiffres';

  @override
  String get securitySectionSession => 'Session';

  @override
  String get pinCreateTitle => 'Créer un code PIN';

  @override
  String get pinIncorrectCode => 'Code incorrect';

  @override
  String get pinCreatedMessage =>
      'Code PIN activé, il sera demandé à l\'ouverture';

  @override
  String get pinChangedMessage => 'Code PIN modifié';

  @override
  String get pinCodesMismatch => 'Les codes ne correspondent pas';

  @override
  String get pinEnterCurrentSubtitle => 'Saisissez votre code actuel';

  @override
  String get pinCreateNewSubtitle =>
      'Choisissez un code à 6 chiffres, il sera demandé à l\'ouverture';

  @override
  String get pinEnterNewSubtitle => 'Créez votre nouveau code';

  @override
  String get pinConfirmCreateSubtitle =>
      'Saisissez le même code pour confirmer';

  @override
  String get pinConfirmChangeSubtitle => 'Confirmez le nouveau code';

  @override
  String get devicesRevokeAllOthers => 'Déconnecter tous les autres appareils';

  @override
  String get devicesActiveNow => 'Actif maintenant';

  @override
  String devicesAgoMinutes(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String devicesAgoHours(int hours) {
    return 'il y a $hours h';
  }

  @override
  String devicesAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a $count jour',
    );
    return '$_temp0';
  }

  @override
  String get devicesAgoYesterday => 'hier';

  @override
  String get devicesThisDevice => 'Cet appareil';

  @override
  String get devicesRevoke => 'Révoquer';

  @override
  String devicesSignedInCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vous êtes connecté sur $count appareils',
      one: 'Vous êtes connecté sur $count appareil',
    );
    return '$_temp0';
  }

  @override
  String get devicesLoadError => 'Impossible de charger les appareils';

  @override
  String get devicesRevokeError => 'Erreur lors de la révocation';

  @override
  String get devicesRevokeAllError => 'Erreur lors de la déconnexion';

  @override
  String get devicesUnknown => 'Appareil inconnu';

  @override
  String get legalOpenInBrowser => 'Ouvrir dans le navigateur';

  @override
  String get legalPageLoadError => 'Impossible de charger la page';

  @override
  String get legalPageLoadErrorHint => 'Vérifiez votre connexion et réessayez.';

  @override
  String get diagnosticsSectionApplication => 'Application';

  @override
  String get diagnosticsVersionLabel => 'Version';

  @override
  String get diagnosticsSectionConnectivity => 'Connectivité';

  @override
  String get diagnosticsApiStatusLabel => 'Statut API';

  @override
  String get diagnosticsSectionSupport => 'Support';

  @override
  String get diagnosticsReportBugLabel => 'Signaler un bug';

  @override
  String get diagnosticsCopyUserIdLabel => 'Copier mon ID utilisateur';

  @override
  String get diagnosticsCopyUserIdSubtitle => 'Utile pour le support';

  @override
  String get diagnosticsOnline => 'En ligne';

  @override
  String get diagnosticsOffline => 'Hors ligne';

  @override
  String get diagnosticsTest => 'Tester';

  @override
  String get diagnosticsIdCopiedMessage => 'ID copie dans le presse-papier';

  @override
  String get dataSettingsSectionYourData => 'Vos données';

  @override
  String get dataSettingsDownloadLabel => 'Télécharger mes données';

  @override
  String get dataSettingsDownloadSubtitle => 'Export RGPD au format JSON';

  @override
  String get dataSettingsExportStartedMessage =>
      'Export lancé. Vous recevrez un e-mail avec le lien de téléchargement sous 72h.';

  @override
  String get pinConfirmSheetTitle => 'Confirmez votre code PIN';

  @override
  String get pinConfirmSheetSubtitle => 'Saisissez votre code pour confirmer';

  @override
  String pinAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tentatives restantes',
      one: '$count tentative restante',
    );
    return '$_temp0';
  }

  @override
  String get privacyTitle => 'Confidentialité';

  @override
  String get privacySaveFailedMessage =>
      'Réglage non enregistré, vérifiez votre connexion.';

  @override
  String get privacySectionWhoCanContact => 'Qui peut me contacter';

  @override
  String get privacyKycOnlyLabel => 'Profils vérifiés uniquement';

  @override
  String get privacyKycOnlySubtitle =>
      'Seuls les utilisateurs ayant validé leur identité peuvent vous envoyer une offre';

  @override
  String get privacyHidePhoneLabel => 'Masquer mon numéro';

  @override
  String get privacyHidePhoneSubtitle =>
      'Votre numéro n\'est jamais communiqué, même après une offre acceptée. Vos échanges passent par la messagerie Yadony.';

  @override
  String get privacySectionBlocking => 'Blocage';

  @override
  String get privacySectionAppImprovement => 'Amélioration de l\'app';

  @override
  String get privacyDataFooterNote =>
      'Pour télécharger vos données ou supprimer votre compte, allez dans Paramètres › Données.';

  @override
  String get privacyBannerPhoneHiddenTitle => 'Votre numéro reste masqué';

  @override
  String get privacyBannerPhoneProtectedTitle => 'Votre numéro est protégé';

  @override
  String get privacyBannerPhoneHiddenBody =>
      'Votre numéro n\'est communiqué à personne, même une fois l\'accord conclu. Vos partenaires vous joignent par la messagerie Yadony, et vous pouvez toujours appeler le leur.';

  @override
  String get privacyBannerPhoneProtectedBody =>
      'Personne ne voit votre numéro tant qu\'une offre n\'est pas acceptée. Une fois l\'accord conclu, vous et votre partenaire échangez vos numéros pour organiser la remise.';

  @override
  String get privacyUnverifiedExposureNotice =>
      'Les profils non vérifiés peuvent vous faire des demandes. Yadony n\'est pas responsable des difficultés rencontrées avec eux.';

  @override
  String get privacyAnalyticsConsentLabel => 'Statistiques d\'utilisation';

  @override
  String get privacyAnalyticsConsentSubtitle =>
      'Statistiques d\'usage liées à votre compte pour améliorer l\'app. Jamais vos paiements, votre nom ni votre numéro.';

  @override
  String get blockedUsersTitle => 'Utilisateurs bloqués';

  @override
  String get blockedUsersCardSubtitle =>
      'Gérer les personnes que vous avez bloquées';

  @override
  String get blockedUsersListIntro =>
      'Une personne bloquée ne voit plus vos annonces et ne peut plus vous envoyer d\'offre. Vous ne voyez plus les siennes non plus.';

  @override
  String get blockedUsersToday => 'Bloqué aujourd\'hui';

  @override
  String get blockedUsersYesterday => 'Bloqué hier';

  @override
  String blockedUsersDaysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloqué il y a $count jours',
      one: 'Bloqué il y a $count jour',
    );
    return '$_temp0';
  }

  @override
  String blockedUsersWeeksAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bloqué il y a $count semaines',
      one: 'Bloqué il y a $count semaine',
    );
    return '$_temp0';
  }

  @override
  String blockedUsersOnDate(String date) {
    return 'Bloqué le $date';
  }

  @override
  String get blockedUsersUnblock => 'Débloquer';

  @override
  String get blockedUsersEmptyTitle => 'Vous n\'avez bloqué personne';

  @override
  String get blockedUsersEmptySubtitle =>
      'Les personnes que vous bloquez apparaîtront ici.';

  @override
  String get blockedUsersLoadError =>
      'Impossible de charger les utilisateurs bloqués';

  @override
  String get blockConfirmError =>
      'Une erreur est survenue. Réessayez plus tard.';

  @override
  String get settingsSyncFailed => 'Impossible de synchroniser. Réessayez.';

  @override
  String get a11yTitle => 'Accessibilité';

  @override
  String get a11ySectionText => 'Texte';

  @override
  String get a11yFollowSystemLabel => 'Suivre les réglages du téléphone';

  @override
  String get a11yFollowSystemSubtitle =>
      'La taille du texte suit celle définie dans votre téléphone';

  @override
  String get a11yBoldTextLabel => 'Texte en gras';

  @override
  String get a11yBoldTextSubtitle =>
      'Épaissit tous les textes de l\'application';

  @override
  String get a11ySectionDisplay => 'Affichage';

  @override
  String get a11yHighContrastLabel => 'Contraste élevé';

  @override
  String get a11yHighContrastSubtitle =>
      'Renforce le texte, les bordures et les séparateurs';

  @override
  String get a11yUnderlineLinksLabel => 'Souligner les liens';

  @override
  String get a11yUnderlineLinksSubtitle =>
      'Les liens ne sont plus signalés par la couleur seule';

  @override
  String get a11yReinforceLabelsLabel => 'Renforcer les étiquettes';

  @override
  String get a11yReinforceLabelsSubtitle =>
      'Ajoute une icône et un mot aux statuts signalés par une couleur';

  @override
  String get a11ySectionMotion => 'Mouvement';

  @override
  String get a11yReduceMotionLabel => 'Réduire les animations';

  @override
  String get a11yReduceMotionSubtitle =>
      'Supprime les transitions, les apparitions et les effets de chargement';

  @override
  String get a11ySectionMessagesActions => 'Messages et actions';

  @override
  String get a11yPersistentMessagesLabel => 'Garder les messages affichés';

  @override
  String get a11yPersistentMessagesSubtitle =>
      'Les messages restent visibles jusqu\'à ce que vous les fermiez';

  @override
  String get a11yConfirmActionsLabel => 'Confirmer les actions importantes';

  @override
  String get a11yConfirmActionsSubtitle =>
      'Demande une confirmation avant un paiement, une annulation ou une suppression';

  @override
  String get a11yOpenSystemSettingsLabel => 'Ouvrir les réglages du téléphone';

  @override
  String get a11yOpenSystemSettingsSubtitle =>
      'Taille de texte, contraste et animations du système';

  @override
  String get a11yResetAll => 'Tout réinitialiser';

  @override
  String get a11yResetAllMessage =>
      'Tous les réglages d\'accessibilité reviendront à leur valeur d\'origine.';

  @override
  String get a11yPreviewLabel => 'Aperçu';

  @override
  String get a11yPreviewUrgentLabel => 'Urgent';

  @override
  String get a11yTextSizeLabel => 'Taille du texte';

  @override
  String a11yPercent(int percent) {
    return '$percent %';
  }

  @override
  String a11yTextSizeDisabledSemantics(String percent) {
    return 'Taille du texte, $percent, désactivé';
  }

  @override
  String get a11yModeSystem => 'Suivre le téléphone';

  @override
  String get a11yModeOn => 'Toujours activé';

  @override
  String get a11yModeOff => 'Toujours désactivé';

  @override
  String get a11yModeSystemShort => 'Automatique';

  @override
  String get a11yModeOnShort => 'Activé';

  @override
  String get a11yModeOffShort => 'Désactivé';

  @override
  String get a11yModeSystemSubtitle =>
      'Utilise le réglage défini dans votre téléphone';

  @override
  String get a11yModeFixedSubtitle => 'Quel que soit le réglage du téléphone';

  @override
  String get privacyUnverifiedWarningTitle =>
      'Accepter les profils non vérifiés ?';

  @override
  String get privacyUnverifiedWarningSubtitle =>
      'Cette option n\'est pas recommandée par Yadony.';

  @override
  String get privacyUnverifiedWarningAccept => 'Accepter quand même';

  @override
  String get privacyUnverifiedWarningConsequence1 =>
      'Tous les utilisateurs pourront vous envoyer une demande, qu\'ils aient vérifié leur identité ou non.';

  @override
  String get privacyUnverifiedWarningConsequence2 =>
      'Yadony ne peut pas confirmer l\'identité d\'un profil non vérifié, ni son nom, ni ses papiers.';

  @override
  String get privacyUnverifiedWarningConsequence3 =>
      'Yadony n\'est pas responsable des difficultés que vous pourriez rencontrer avec un profil non vérifié.';

  @override
  String get privacyUnverifiedWarningReversible =>
      'Vous pouvez réactiver ce réglage à tout moment. Les demandes déjà reçues ne sont pas affectées.';

  @override
  String get privacyUnverifiedWarningCheckbox =>
      'J\'ai compris et j\'accepte d\'assumer ce risque.';

  @override
  String get notificationSettingsTitle => 'Notifications';

  @override
  String get notificationSettingsSectionCritical => 'Protections critiques';

  @override
  String get notificationSettingsDeliveryConfirmedLabel =>
      'Livraison confirmée';

  @override
  String get notificationSettingsDeliveryConfirmedSubtitle =>
      'Pour savoir que votre colis est bien arrivé, avec SMS si le push n\'arrive pas';

  @override
  String get notificationSettingsPaymentReceivedSubtitle =>
      'Pour suivre l\'argent de vos colis, avec SMS si le push n\'arrive pas';

  @override
  String get notificationSettingsDisputeOpenedSubtitle =>
      'Pour répondre à temps à un litige, avec SMS si le push n\'arrive pas';

  @override
  String get notificationSettingsTripRescheduledSubtitle =>
      'Pour savoir quand remettre votre colis, avec SMS si le push n\'arrive pas';

  @override
  String get notificationSettingsPaymentReceivedLabel => 'Paiement reçu';

  @override
  String get notificationSettingsDisputeOpenedLabel => 'Litige ouvert';

  @override
  String get notificationSettingsSectionActivity => 'Activité';

  @override
  String get notificationSettingsBidsLabel => 'Mes envois';

  @override
  String get notificationSettingsBidsSubtitle =>
      'Réponses des voyageurs, remise, suivi de vos colis';

  @override
  String get notificationSettingsCorridorLabel => 'Nouveaux trajets';

  @override
  String get notificationSettingsCorridorSubtitle =>
      'Alertes de trajet et voyageurs suivis';

  @override
  String get notificationSettingsSearchSuggestionsLabel =>
      'Selon mes recherches';

  @override
  String get notificationSettingsSearchSuggestionsSubtitle =>
      'Trajets publiés après une recherche sans résultat';

  @override
  String get notificationSettingsNegotiationsLabel => 'Discussions de prix';

  @override
  String get notificationSettingsNegotiationsSubtitle =>
      'Propositions, contre-offres, paiements…';

  @override
  String get notificationSettingsMessagesLabel => 'Messages';

  @override
  String get notificationSettingsMessagesSubtitle => 'Nouveaux messages reçus';

  @override
  String get notificationSettingsAlwaysOnBadge => 'Toujours actif';

  @override
  String get notificationSettingsCriticalBannerText =>
      'Ces notifications protègent vos transactions. Elles ne peuvent pas être désactivées.';

  @override
  String get notificationSettingsPackageMatchLabel =>
      'Nouveaux colis compatibles';

  @override
  String get notificationSettingsPackageMatchSubtitle =>
      'Quand un colis correspond à un de vos trajets';

  @override
  String get notificationSettingsHandoverReminderLabel => 'Rappel de remise';

  @override
  String get notificationSettingsHandoverReminderSubtitle =>
      'Deux heures avant la remise du colis, avec SMS si le push n\'arrive pas';

  @override
  String get notificationSettingsTripRescheduledLabel => 'Trajet reporté';

  @override
  String get notificationSettingsAccountSafetyLabel =>
      'Argent, identité, litiges et compte';

  @override
  String get notificationSettingsAccountSafetySubtitle =>
      'Sécurité de votre compte et de votre argent';

  @override
  String get notificationSettingsAutomationsLabel => 'Automatisations voyageur';

  @override
  String get notificationSettingsAutomationsSubtitle =>
      'Place libérée, expéditeurs fidèles, dernière minute';

  @override
  String get notificationSettingsRemindersTipsLabel => 'Rappels et conseils';

  @override
  String get notificationSettingsRemindersTipsSubtitle =>
      'Premiers pas, départ de votre trajet';

  @override
  String get notificationSettingsMyTripsLabel => 'Mes trajets';

  @override
  String get notificationSettingsMyTripsSubtitle =>
      'Demandes reçues, suppléments, reports';

  @override
  String get notificationSettingsRecipientParcelsLabel => 'Colis pour moi';

  @override
  String get notificationSettingsRecipientParcelsSubtitle =>
      'Suivi des colis qu\'on vous envoie';

  @override
  String get notificationSettingsSectionEmails => 'E-mails';

  @override
  String get notificationSettingsEmailRecapsLabel => 'Récapitulatifs';

  @override
  String get notificationSettingsEmailRecapsSubtitle =>
      'Réservation, livraison, annulation, retour';

  @override
  String get notificationSettingsEmailAlertsTipsLabel => 'Alertes et conseils';

  @override
  String get notificationSettingsEmailAlertsTipsSubtitle =>
      'Récapitulatif de vos alertes, prix des vols, premiers pas';

  @override
  String get notificationSettingsEmailsAlwaysNote =>
      'Les reçus et les décisions de l\'équipe vous sont toujours envoyés par e-mail, si votre compte a une adresse.';

  @override
  String get notificationSettingsMissedCallsLabel => 'Appels manqués';

  @override
  String get notificationSettingsMissedCallsSubtitle =>
      'Quand vous manquez un appel Yadony';

  @override
  String get prefsTitle => 'Préférences';

  @override
  String get prefsSectionUnits => 'Unités';

  @override
  String get prefsWeightUnitLabel => 'Unité de poids';

  @override
  String get prefsSectionCurrency => 'Devise';

  @override
  String get prefsCountryLabel => 'Pays de résidence';

  @override
  String get prefsCountryLockedSubtitle =>
      'Verrouillé : vos paiements par carte sont déjà activés dans ce pays';

  @override
  String get prefsCountryLockedSupportCta => 'Contacter le support';

  @override
  String get prefsCountryChangeConfirmTitle => 'Changer de pays de résidence ?';

  @override
  String prefsCountryChangeConfirmBody(String oldCountry, String newCountry) {
    return 'Vous avez commencé à activer les paiements par carte avec $oldCountry comme pays de résidence. Cette activation sera annulée : il faudra la relancer avec $newCountry.';
  }

  @override
  String prefsCountryChangeConfirmBodyNoOrigin(String newCountry) {
    return 'L\'activation des paiements par carte que vous avez commencée sera annulée : il faudra la relancer avec $newCountry.';
  }

  @override
  String get prefsCountryChangeConfirmCta => 'Changer de pays';

  @override
  String get prefsCountryPlaceholder => 'Choisir mon pays';

  @override
  String get prefsCurrencyLabel => 'Devise de mon portefeuille';

  @override
  String prefsCurrencyLockedSheetTitle(String currency) {
    return 'Votre devise reste $currency pour l\'instant';
  }

  @override
  String prefsCurrencyLockedSheetBody(String currency) {
    return 'Votre portefeuille contient encore de l\'argent en $currency : tant qu\'il n\'est pas à zéro, la devise ne peut pas changer, pour que votre solde ne soit jamais converti sans vous. Pour la libérer, utilisez ce solde pour régler des frais de service, ou demandez son remboursement depuis le portefeuille. Le choix de la devise se rouvre dès que le solde est à zéro.';
  }

  @override
  String get prefsCurrencyLockedSheetWalletCta => 'Ouvrir mon portefeuille';

  @override
  String get prefsCurrencySubtitle =>
      'Celle de vos paiements, recharges et retraits';

  @override
  String get prefsCurrencyLockedSubtitle =>
      'Verrouillée : videz votre portefeuille pour en changer';

  @override
  String get prefsDisplayCurrencyLabel => 'Afficher les prix en';

  @override
  String get prefsDisplayCurrencySubtitle =>
      'Conversion indicative, vous payez toujours dans la devise du trajet';

  @override
  String get prefsAutoLabel => 'Automatique';

  @override
  String get prefsCountrySearchHint => 'Rechercher un pays';

  @override
  String get prefsCountryNotFound => 'Aucun pays trouvé';

  @override
  String get prefsAutoCurrencySubtitle => 'Suivre la devise de mon compte';

  @override
  String get prefsSectionMyTrips => 'Mes trajets';

  @override
  String get prefsTravelerBadge => 'Voyageur';

  @override
  String get prefsDefaultWeightLabel => 'Poids par défaut';

  @override
  String get prefsDefaultWeightSubtitle => 'Pré-remplit vos annonces';

  @override
  String get prefsMinPriceLabel => 'Prix minimum par kg';

  @override
  String get prefsMinPriceSubtitle =>
      'Les offres en dessous ne vous sont pas envoyées';

  @override
  String get prefsMinPriceValueNone => 'Aucun';

  @override
  String get prefsContactModeLabel => 'Mode de contact';

  @override
  String get prefsContactModeCall => 'Appel';

  @override
  String get prefsContactModeMessage => 'Message';

  @override
  String get prefsContactModeBoth => 'Les deux';

  @override
  String get prefsResponseDelayLabel => 'Délai de réponse';

  @override
  String get prefsResponseDelayHint => 'ex. 3';

  @override
  String get deletionSheetTitle => 'Supprimer mon compte';

  @override
  String get deletionSoftConfirmLabel => 'Confirmer la pause';

  @override
  String get deletionSoftConfirmDialogMessage =>
      'Votre compte sera suspendu pendant 30 jours. Vous pourrez le réactiver depuis votre profil.';

  @override
  String get deletionRequestedSnackbar =>
      'Votre compte sera supprimé dans 30 jours. Vous pouvez annuler depuis votre profil. Les remboursements déjà lancés ne sont pas annulés.';

  @override
  String get deletionModeSoftTitle => 'Pause 30 jours';

  @override
  String get deletionModeSoftBadge => 'Réversible';

  @override
  String get deletionModeSoftDescription =>
      'Votre compte est suspendu. Vous pouvez revenir à tout moment dans les 30 jours. Après ce délai, vos données personnelles sont pseudonymisées (RGPD).';

  @override
  String get deletionModeHardTitle => 'Supprimer définitivement';

  @override
  String get deletionModeHardBadge => 'Irréversible';

  @override
  String get deletionModeHardDescription =>
      'Toutes vos données personnelles sont effacées immédiatement. Cette action est définitive et ne peut pas être annulée.';

  @override
  String get deletionReasonSectionTitle => 'Raison (optionnel)';

  @override
  String get deletionReasonNotUsing => 'Je n\'utilise plus le service';

  @override
  String get deletionReasonPrivacy => 'Problème de confidentialité';

  @override
  String get deletionReasonTooManyNotifications => 'Trop de notifications';

  @override
  String get deletionReasonOther => 'Autre raison';

  @override
  String get deletionContinueArrow => 'Continuer →';

  @override
  String deletionWalletRefundRequestedMessage(String amounts) {
    return 'Demande envoyée pour $amounts. Un membre de l\'équipe vous recontacte pour le remboursement.';
  }

  @override
  String get deletionWalletBalanceInfo =>
      'Vous avez un solde disponible. Il sera automatiquement remboursé après la suppression de votre compte. Vous pouvez aussi le demander dès maintenant.';

  @override
  String get deletionRequestRefundNowButton =>
      'Demander le remboursement maintenant';

  @override
  String deletionManualRailMessage(String amount) {
    return 'Solde de $amount : un membre de l\'équipe vous recontacte pour le remboursement.';
  }

  @override
  String deletionRefundableOnCardMessage(String amount) {
    return '$amount seront remboursés sur votre carte dès la demande de suppression.';
  }

  @override
  String deletionInFlightMessage(String amount) {
    return '$amount sont déjà en cours de remboursement.';
  }

  @override
  String deletionBonusLostLabel(String amount) {
    return 'Bonus parrainage perdu : $amount';
  }

  @override
  String deletionBonusForfeitedMessage(String amount) {
    return '$amount de bonus seront perdus définitivement à la suppression du compte.';
  }

  @override
  String deletionBalanceAbsorbedByFeesMessage(String amount) {
    return 'Solde de $amount non remboursable : les frais du prestataire de paiement l\'absorbent entièrement.';
  }

  @override
  String deletionRefundableWithFeeMessage(String refundable, String fee) {
    return '$refundable remboursables, $fee de frais';
  }

  @override
  String deletionFeelessDestinationMessage(String destination) {
    return 'Vers $destination, sans frais';
  }

  @override
  String deletionSettlementRefundedOnRequest(String amounts) {
    return '$amounts seront remboursés dès la demande.';
  }

  @override
  String deletionSettlementBonusLost(String amounts) {
    return '$amounts de bonus seront perdus définitivement à la suppression.';
  }

  @override
  String get deletionBlockedActiveTransactions =>
      'Vous avez un envoi en cours de livraison, avec des fonds bloqués en séquestre. Vous pourrez supprimer votre compte dès que la livraison sera confirmée.';

  @override
  String get deletionBlockedGeneric =>
      'La suppression n\'est pas possible pour l\'instant.';

  @override
  String get deletionFinalStepTitle => 'Dernière étape';

  @override
  String get deletionFinalStepWarning =>
      'Toutes vos données personnelles seront effacées immédiatement et définitivement. Cette action est irréversible.';

  @override
  String get deletionFinalStepAcknowledgement =>
      'Je comprends que cette suppression est définitive et irréversible.';

  @override
  String get deletionEscrowBlockedTitle =>
      'Suppression impossible pour l\'instant';

  @override
  String get deletionEscrowBlockedMessage =>
      'Un de vos envois est en cours de livraison et ses fonds sont bloqués en séquestre. Vous pourrez supprimer votre compte dès que la livraison aura été confirmée.';

  @override
  String get deletionEscrowBlockedCta => 'Voir mes envois';

  @override
  String get errorEscrowBlockedTitle =>
      'Suppression impossible pour l\'instant';

  @override
  String get errorEscrowBlockedMessage =>
      'Vous avez un paiement en cours. La suppression sera possible une fois la livraison confirmée.';

  @override
  String get notificationChannelTransactionalName => 'Notifications Yadony';

  @override
  String get notificationChannelTransactionalDescription =>
      'Paiements, livraisons et mises à jour de vos envois';

  @override
  String get notificationChannelGeneralName => 'Actualités Yadony';

  @override
  String get notificationChannelGeneralDescription =>
      'Correspondances, invitations et informations générales';

  @override
  String get notificationAgeNow => 'maintenant';

  @override
  String notificationAgeMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String notificationAgeHours(int hours) {
    return '$hours h';
  }

  @override
  String notificationAgeDays(int days) {
    return '$days j';
  }

  @override
  String get notificationSectionNew => 'Nouveau';

  @override
  String get notificationSectionEarlier => 'Plus tôt';

  @override
  String get notificationSheetTitle => 'Notifications';

  @override
  String get notificationMarkAllRead => 'Tout lire';

  @override
  String get notificationSheetSettingsTooltip => 'Réglages des notifications';

  @override
  String get notificationLoadErrorTitle => 'Erreur de chargement';

  @override
  String get notificationLoadErrorDescription =>
      'Impossible de charger vos notifications.';

  @override
  String get notificationEmptyTitle => 'Aucune notification';

  @override
  String get notificationEmptyDescription =>
      'Vos notifications apparaîtront ici.';

  @override
  String get notificationRouteMissing =>
      'Cette notification ne mène plus nulle part.';

  @override
  String get notificationAnnouncementsCardTitle => 'Annonces Yadony';

  @override
  String get notificationAnnouncementsLoadErrorDescription =>
      'Impossible de charger les annonces.';

  @override
  String get notificationAnnouncementsEmptyTitle => 'Aucune annonce';

  @override
  String get notificationAnnouncementsEmptyDescription =>
      'Les nouveautés et informations de Yadony apparaîtront ici.';

  @override
  String get notificationDetailFallbackTitle => 'Notification';

  @override
  String get notificationDetailAnnouncementTitle => 'Annonce Yadony';

  @override
  String get notificationDetailNotFoundTitle => 'Notification introuvable';

  @override
  String get notificationDetailNotFoundDescription =>
      'Elle a peut-être été supprimée, ou le réseau est indisponible.';

  @override
  String get disputeDetailTitle => 'Litige';

  @override
  String disputeOtherParty(String role, String name) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'SENDER': 'Voyageur : $name',
      'other': 'Expéditeur : $name',
    });
    return '$_temp0';
  }

  @override
  String get disputeShipmentDeleted => 'Envoi supprimé';

  @override
  String disputeParcelWeight(String kg) {
    return 'Envoi $kg kg';
  }

  @override
  String get disputeDetailFrozenNotice =>
      'Remboursement gelé le temps de l\'instruction. L\'équipe Yadony tranche sous 72 h ouvrées.';

  @override
  String get disputeDetailTimelineSectionTitle => 'Suivi';

  @override
  String get disputeDetailDecisionSectionTitle => 'Décision';

  @override
  String get disputeDetailResolvedInFavor => 'Résolu en votre faveur';

  @override
  String get disputeDetailResolved => 'Litige résolu';

  @override
  String get disputeDetailCompensationPaid => 'Indemnisation versée';

  @override
  String get disputeDetailContactSupport => 'Contacter le support';

  @override
  String get disputeListTitle => 'Mes litiges';

  @override
  String get disputeListLoadErrorTitle => 'Impossible de charger vos litiges';

  @override
  String get disputeListEmptyTitle => 'Aucun litige';

  @override
  String get disputeListEmptyDescription =>
      'Tant mieux ! Un litige s\'ouvre automatiquement si vous contestez l\'absence d\'un voyageur lors d\'une remise.';

  @override
  String get disputeListEmptyAction => 'Un problème avec un envoi ?';

  @override
  String get disputeTypeContestedNoShow => 'Contestation d\'absence';

  @override
  String get disputeTypeRecipientNoShow => 'Absence du destinataire';

  @override
  String get disputeTypeDeliveryFailure => 'Défaut de livraison';

  @override
  String get disputeStatusOpen => 'En instruction';

  @override
  String get disputeStatusResolved => 'Résolu';

  @override
  String disputeOpenedOn(String date) {
    return 'Ouvert le $date';
  }

  @override
  String disputeOpenedAndResolved(String opened, String resolved) {
    return 'Ouvert le $opened · Résolu le $resolved';
  }

  @override
  String get disputeCardFrozenNotice =>
      'Remboursement gelé le temps de l\'instruction. Réponse sous 72 h.';

  @override
  String get disputeTimelineOpenedTitle => 'Litige ouvert';

  @override
  String disputeTimelineContestedTraveler(String date) {
    return '$date · vous avez contesté l\'absence du voyageur';
  }

  @override
  String disputeTimelineContestedSender(String date) {
    return '$date · l\'expéditeur a contesté une absence à la remise';
  }

  @override
  String get disputeTimelineReviewedSubtitle => 'examiné par l\'équipe Yadony';

  @override
  String get disputeTimelineUnderReviewSubtitle =>
      'en cours d\'examen par l\'équipe Yadony';

  @override
  String get disputeTimelineDecisionTitleDone => 'Décision rendue';

  @override
  String get disputeTimelineDecisionTitlePending => 'Décision';

  @override
  String get disputeTimelineDecisionEta => 'sous 72 h';

  @override
  String get supportCategoryAccount => 'Compte';

  @override
  String get supportCategoryKyc => 'Vérification d\'identité';

  @override
  String get supportCategoryPayment => 'Paiement';

  @override
  String get supportCategoryTrip => 'Trajet';

  @override
  String get supportCategoryPackage => 'Colis';

  @override
  String get supportCategoryDelivery => 'Livraison';

  @override
  String get supportCategoryOther => 'Autre';

  @override
  String get supportStatusNew => 'Nouveau';

  @override
  String get supportStatusAssigned => 'Pris en charge';

  @override
  String get supportStatusWaitingUser => 'Réponse reçue';

  @override
  String get supportStatusWaitingSupport => 'En attente du support';

  @override
  String get supportStatusResolved => 'Résolu';

  @override
  String get supportTicketResolvedError =>
      'Ce ticket est résolu. Ouvrez-en un nouveau pour un autre problème.';

  @override
  String get supportGenericError => 'Une erreur est survenue. Réessayez.';

  @override
  String get supportTicketHideTooltip => 'Supprimer';

  @override
  String get supportTicketHideConfirmTitle => 'Supprimer ce ticket ?';

  @override
  String get supportTicketHideConfirmMessage =>
      'Ce ticket disparaîtra de votre liste. L’équipe Yadony garde l’historique de l’échange.';

  @override
  String get supportTicketHideConfirmAction => 'Supprimer';

  @override
  String get supportTicketHideError =>
      'Impossible de supprimer ce ticket pour le moment. Réessayez plus tard.';

  @override
  String get supportTicketHideNotResolvedError =>
      'Fermez d’abord la demande, puis vous pourrez la supprimer.';

  @override
  String get supportTicketCloseAction => 'Fermer la demande';

  @override
  String get supportTicketCloseConfirmTitle => 'Fermer cette demande ?';

  @override
  String get supportTicketCloseConfirmMessage =>
      'Vous ne pourrez plus envoyer de message sur cette demande. Pour un nouveau problème, ouvrez une nouvelle demande.';

  @override
  String get supportTicketCloseConfirmAction => 'Fermer';

  @override
  String get supportTicketCloseSuccess => 'Demande fermée.';

  @override
  String get supportTicketCloseError =>
      'Impossible de fermer la demande pour le moment. Réessayez plus tard.';

  @override
  String get supportScreenTitle => 'Support';

  @override
  String get supportHomeLoadErrorTitle => 'Impossible de charger le support';

  @override
  String get supportHomeFaqTitle => 'Questions fréquentes';

  @override
  String get supportHomeFaqSubtitle =>
      'La réponse est peut-être déjà là. Sinon, ouvrez un ticket.';

  @override
  String get supportHomeMyTicketsTitle => 'Mes tickets';

  @override
  String get supportHomeNoTicketsMessage =>
      'Aucun ticket pour le moment. Un problème non résolu par l\'assistant ? Ouvrez un ticket, l\'équipe Yadony vous répond.';

  @override
  String get supportContactCta => 'Contacter le support';

  @override
  String get supportWhatsappTitle => 'Une question ? Écrivez-nous';

  @override
  String get supportWhatsappFaqTitle => 'Besoin d\'un humain ?';

  @override
  String get supportWhatsappSubtitle =>
      'Réponse rapide de l\'équipe Yadony sur WhatsApp';

  @override
  String get supportWhatsappCta => 'Écrire sur WhatsApp';

  @override
  String get supportWhatsappMessage => 'Bonjour Yadony, j\'ai besoin d\'aide.';

  @override
  String get chatSupportCta => 'Écrire au support Yadony';

  @override
  String chatSupportMessageWithTrip(String trip) {
    return 'Bonjour Yadony, j\'ai une question sur ma discussion ($trip).';
  }

  @override
  String get supportContactSheetTitle => 'Contacter Yadony';

  @override
  String get supportContactSheetBody =>
      'WhatsApp n\'est pas disponible sur ce téléphone. Appelez ou écrivez directement au numéro.';

  @override
  String get supportContactCall => 'Appeler';

  @override
  String get supportContactSms => 'Envoyer un SMS';

  @override
  String get supportContactCopied => 'Numéro copié';

  @override
  String get supportContactOpenError =>
      'Impossible d\'ouvrir l\'application. Copiez le numéro pour le saisir vous-même.';

  @override
  String get supportNewRequestCta => 'Nouvelle demande';

  @override
  String get supportCreateTicketCategoryLabel => 'Catégorie';

  @override
  String get supportCreateTicketSubjectLabel => 'Sujet';

  @override
  String get supportCreateTicketSubjectHint => 'Résumez votre problème';

  @override
  String get supportCreateTicketMessageLabel => 'Message';

  @override
  String get supportCreateTicketMessageHint => 'Décrivez ce qui vous arrive';

  @override
  String get supportTicketFallbackTitle => 'Ticket support';

  @override
  String get supportTicketNotFoundTitle => 'Ticket introuvable';

  @override
  String get supportBrandName => 'Support Yadony';

  @override
  String get supportViewImageLabel => 'Voir l\'image en plein écran';

  @override
  String supportPhotoIndex(int index, int count) {
    return 'Photo $index / $count';
  }

  @override
  String get supportResolvedBannerMessage =>
      'Cette demande est résolue. Un autre problème ? Démarrez une nouvelle demande.';

  @override
  String get supportMessageHint => 'Votre message';

  @override
  String get supportRemoveAttachmentLabel => 'Retirer cette image';

  @override
  String get supportConversationDefaultPreview =>
      'Une question ? Notre équipe vous répond ici.';

  @override
  String supportPreviewFromTeam(String preview) {
    return 'Yadony : $preview';
  }

  @override
  String supportPreviewFromUser(String preview) {
    return 'Vous : $preview';
  }

  @override
  String supportUnreadSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages non lus',
      one: '1 message non lu',
      zero: 'aucun message non lu',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertNotifyInstant => 'Instantanée';

  @override
  String get corridorAlertNotifyDaily => 'Quotidienne';

  @override
  String get corridorAlertNotifySilent => 'Silencieuse';

  @override
  String get corridorAlertNotifyInstantDescription =>
      'Push instantané, digest à 9 h';

  @override
  String get corridorAlertNotifyDailyDescription => 'Digest quotidien à 9 h';

  @override
  String get corridorAlertNotifySilentDescription =>
      'Sans notification, compteur seulement';

  @override
  String get corridorAlertSameMonthFromPattern => 'd';

  @override
  String corridorAlertDateRange(String from, String to) {
    return '$from au $to';
  }

  @override
  String corridorAlertDateFrom(String date) {
    return 'À partir du $date';
  }

  @override
  String corridorAlertDateUntil(String date) {
    return 'Jusqu\'au $date';
  }

  @override
  String get corridorAlertAnyDate => 'Toute date';

  @override
  String get corridorAlertAnyWeight => 'Tout poids';

  @override
  String get corridorAlertCardMenuTooltip => 'Options';

  @override
  String get corridorAlertPausedStatus => 'En pause · aucune notification';

  @override
  String get corridorAlertResume => 'Reprendre';

  @override
  String corridorAlertExpiredOn(String date) {
    return 'Expirée le $date';
  }

  @override
  String get corridorAlertExtend => 'Prolonger';

  @override
  String corridorAlertNewTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux trajets',
      one: '$count nouveau trajet',
    );
    return '$_temp0';
  }

  @override
  String corridorAlertNewParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux colis',
      one: '$count nouveau colis',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertSeeMatches => 'Voir';

  @override
  String get corridorAlertNoTripsYet => 'Aucun trajet pour l\'instant';

  @override
  String get corridorAlertNoParcelsYet => 'Aucun colis pour l\'instant';

  @override
  String corridorAlertNothingNewTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rien de neuf · $count trajets au total',
      one: 'Rien de neuf · $count trajet au total',
    );
    return '$_temp0';
  }

  @override
  String corridorAlertNothingNewParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rien de neuf · $count colis au total',
      one: 'Rien de neuf · $count colis au total',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertEditTitle => 'Modifier l\'alerte';

  @override
  String get corridorAlertListTitleAll => 'Mes alertes';

  @override
  String get corridorAlertMatchesEmptyTripsDescription =>
      'Aucun trajet ne correspond à cette alerte pour l\'instant.';

  @override
  String get corridorAlertMatchesEmptyParcelsDescription =>
      'Aucun colis ne correspond à cette alerte pour l\'instant.';

  @override
  String get corridorAlertBannerPausedTitle => 'Alerte en pause';

  @override
  String get corridorAlertBannerPausedSubtitle => 'Aucune notification';

  @override
  String get corridorAlertBannerExpiredTitle => 'Alerte expirée';

  @override
  String get corridorAlertBannerExpiredSubtitle =>
      'La fenêtre de dates est passée';

  @override
  String get corridorAlertMatchesNotifyNoteTrips =>
      'Les trajets déjà publiés sont listés ici. Vous serez notifié des prochains.';

  @override
  String get corridorAlertMatchesNotifyNoteParcels =>
      'Les colis déjà publiés sont listés ici. Vous serez notifié des prochains.';

  @override
  String get corridorAlertBannerActiveTitle => 'Alerte active';

  @override
  String corridorAlertNewSection(String count) {
    return 'Nouveaux · $count';
  }

  @override
  String corridorAlertSeenSection(String count) {
    return 'Déjà vus · $count';
  }

  @override
  String corridorAlertTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '$count trajet',
    );
    return '$_temp0';
  }

  @override
  String corridorAlertParcelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '$count colis',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertListTitlePackages => 'Mes alertes colis';

  @override
  String get corridorAlertListTitleTrips => 'Mes alertes trajets';

  @override
  String get corridorAlertCreateFab => 'Créer';

  @override
  String get corridorAlertEmptyDescriptionPackages =>
      'Créez une alerte pour être prévenu dès qu\'un colis apparaît sur votre trajet.';

  @override
  String get corridorAlertEmptyDescriptionTrips =>
      'Créez une alerte pour être prévenu dès qu\'un voyageur propose votre trajet.';

  @override
  String get corridorAlertEmptyDescriptionAll =>
      'Créez une alerte pour être prévenu dès qu\'un voyageur ou un colis apparaît sur votre trajet.';

  @override
  String get corridorAlertEmptyTitle => 'Aucune alerte de trajet';

  @override
  String get corridorAlertCreateAction => 'Créer une alerte';

  @override
  String get corridorAlertGroupTrips => 'Trajets surveillés';

  @override
  String get corridorAlertGroupPackages => 'Colis surveillés';

  @override
  String get corridorAlertActionEditSubtitle => 'Trajet, dates et filtres';

  @override
  String get corridorAlertDuplicate => 'Dupliquer';

  @override
  String get corridorAlertDuplicateSubtitle =>
      'Repartir de cette alerte pour en créer une autre';

  @override
  String get corridorAlertPause => 'Mettre en pause';

  @override
  String get corridorAlertPauseSubtitle =>
      'Plus de notification, l\'alerte reste là';

  @override
  String get corridorAlertResumeSubtitle => 'Les notifications repartent';

  @override
  String get corridorAlertSubmitCreate => 'Créer l\'alerte';

  @override
  String get corridorAlertNotifyTitle => 'Notifications';

  @override
  String get corridorAlertZoneToggleTitle => 'Zone de remise sur la carte';

  @override
  String get corridorAlertZoneToggleSubtitle =>
      'Filtre par point de récupération (optionnel)';

  @override
  String get corridorAlertSegmentPackages => 'Colis';

  @override
  String get corridorAlertSegmentTrips => 'Trajets';

  @override
  String get corridorAlertDateWindowLabel => 'Fenêtre de dates (optionnel)';

  @override
  String get corridorAlertClearDateRange => 'Effacer la période';

  @override
  String get corridorAlertMinWeightLabel => 'Poids minimum (optionnel)';

  @override
  String get corridorAlertContentTypesLabel => 'Types de contenu (optionnel)';

  @override
  String get corridorAlertZoneCityLabel => 'Centrer la zone sur une ville';

  @override
  String get corridorAlertUseMyLocation => 'Utiliser ma position';

  @override
  String get corridorAlertZonePlaceholder => 'Point de remise sélectionné';

  @override
  String get corridorAlertRadiusLabel => 'Rayon';

  @override
  String get corridorAlertTripAvailable => 'Trajet disponible';

  @override
  String corridorAlertAvailableKg(String kg) {
    return '$kg kg dispo';
  }

  @override
  String get corridorAlertTripFullSemantics => 'Trajet complet';

  @override
  String corridorAlertMatchPrice(String price) {
    return 'Prix $price';
  }

  @override
  String get corridorAlertOpenPrice => 'Prix libre';

  @override
  String get favoritesTitle => 'Mes favoris';

  @override
  String get favoritesTripsTab => 'Trajets';

  @override
  String get favoritesRequestsTab => 'Demandes';

  @override
  String get favoritesEmptyTripsMessage =>
      'Aucun trajet favori pour l\'instant';

  @override
  String get favoritesEmptyRequestsMessage =>
      'Aucune demande favorite pour l\'instant';

  @override
  String get favoritesEmptyTitle => 'Aucun favori pour l\'instant';

  @override
  String get favoritesLoadErrorMessage => 'Impossible de charger vos favoris.';

  @override
  String get favoritesRemoveTooltip => 'Retirer des favoris';

  @override
  String get favoritesAddTooltip => 'Ajouter aux favoris';

  @override
  String get reportReasonHarassment => 'Harcèlement ou comportement abusif';

  @override
  String get reportReasonFakeProfile => 'Faux profil';

  @override
  String get reportReasonScamAttempt => 'Tentative d\'arnaque';

  @override
  String get reportReasonProhibitedItem => 'Objet interdit au transport';

  @override
  String get reportReasonFalseInformation =>
      'Informations inexactes ou trompeuses';

  @override
  String get reportReasonInappropriateContent => 'Contenu inapproprié';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonPaymentIssue => 'Problème de paiement';

  @override
  String get reportReasonAppBug => 'Bug de l\'application';

  @override
  String get reportReasonOther => 'Autre';

  @override
  String get reportScreenTitle => 'Signaler un problème';

  @override
  String get reportSentMessage =>
      'Signalement envoyé. Notre équipe va l\'examiner.';

  @override
  String get reportReasonLabel => 'Motif';

  @override
  String get reportDescriptionLabel => 'Explication (facultatif)';

  @override
  String get reportDescriptionHint =>
      'Expliquez en quelques mots pourquoi vous signalez…';

  @override
  String get reportScreenshotsLabel => 'Captures d\'écran (optionnel)';

  @override
  String get reportScreenshotsHint =>
      'Jusqu\'à 4 images pour aider notre équipe à comprendre.';

  @override
  String get reportSendButton => 'Envoyer le signalement';

  @override
  String get reportAddPhotoLabel => 'Ajouter une photo';

  @override
  String get reportRemovePhotoLabel => 'Supprimer cette photo';

  @override
  String get reportSendFailed =>
      'Impossible d\'envoyer le signalement. Réessayez.';

  @override
  String get followRecencyJustNow => 'à l\'instant';

  @override
  String followRecencyMinutes(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String followRecencyHours(int hours) {
    return 'il y a $hours h';
  }

  @override
  String get followRecencyYesterday => 'hier';

  @override
  String followRecencyDays(int days) {
    return 'il y a $days j';
  }

  @override
  String followOngoingTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets en cours',
      one: '$count trajet en cours',
      zero: 'Aucun trajet en cours',
    );
    return '$_temp0';
  }

  @override
  String followNewTripSemantics(String name) {
    return 'Nouveau trajet publié par $name';
  }

  @override
  String get followNoRecentTrip => 'Aucun trajet publié pour le moment';

  @override
  String followDepartureLabel(String date) {
    return 'Départ $date';
  }

  @override
  String get followProBadge => 'PRO';

  @override
  String followViewTripSemantics(String trip, String name) {
    return 'Voir le trajet $trip de $name';
  }

  @override
  String followPushSemanticsFor(String name) {
    return 'Alertes push de $name';
  }

  @override
  String get followPushOffTooltip => 'Couper les alertes push';

  @override
  String get followPushOnTooltip => 'Activer les alertes push';

  @override
  String get followSubscribeCaption =>
      'Vous serez prévenu de chacun de ses nouveaux trajets.';

  @override
  String get followPushOnCaption =>
      'Alertes push activées : chaque nouveau trajet vous notifie.';

  @override
  String get followPushOffCaption =>
      'Sans alerte push : ses trajets arriveront seulement dans vos notifications.';

  @override
  String get followUnsubscribeConfirmMessage =>
      'Vous ne serez plus prévenu de ses nouveaux trajets.';

  @override
  String get followPushToggleSemantics => 'Alertes push';

  @override
  String get followPushBadge => 'Push';

  @override
  String get followScreenTitle => 'Mes abonnements';

  @override
  String get followMarkAllSeenTooltip => 'Tout marquer comme vu';

  @override
  String get followEmptyTitle => 'Aucun abonnement';

  @override
  String get followEmptyDescription =>
      'Abonnez-vous à un voyageur depuis son profil : vous serez prévenu dès qu\'il publie un trajet.';

  @override
  String get followSearchHint => 'Rechercher un voyageur…';

  @override
  String followTravelersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs suivis',
      one: '$count voyageur suivi',
    );
    return '$_temp0';
  }

  @override
  String followNewSinceLastVisit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ont publié depuis votre dernière visite',
      one: '$count a publié depuis votre dernière visite',
    );
    return '$_temp0';
  }

  @override
  String get followUnsubscribeSwipeLabel => 'Désabonner';

  @override
  String followUnsubscribeConfirmTitle(String name) {
    return 'Ne plus suivre $name ?';
  }

  @override
  String get followUnsubscribeFullMessage =>
      'Vous ne serez plus prévenu de ses nouveaux trajets. Vous pourrez vous réabonner depuis son profil.';

  @override
  String followPushEnabledMessage(String name) {
    return 'Alertes push activées pour $name.';
  }

  @override
  String get followPushDisabledMessage =>
      'Alertes push coupées. Ses nouveaux trajets resteront visibles dans vos notifications.';

  @override
  String get followNoMatchMessage =>
      'Aucun voyageur ne correspond à cette recherche.';

  @override
  String get proPastDueMessage =>
      'Votre dernier paiement n\'a pas abouti. Sans régularisation, votre accès PRO sera suspendu.';

  @override
  String get proPayAction => 'Régler';

  @override
  String get proSubscribeAction => 'S\'abonner';

  @override
  String get proFreeAccessEndingSoon =>
      'Votre accès PRO gratuit prendra bientôt fin.';

  @override
  String get proFreeAccessEnded => 'Votre accès PRO gratuit a pris fin.';

  @override
  String proFreeAccessEndsInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Votre accès PRO gratuit prend fin dans $count jours.',
      one: 'Votre accès PRO gratuit prend fin dans $count jour.',
    );
    return '$_temp0';
  }

  @override
  String get proManageAction => 'Gérer';

  @override
  String proSubscriptionEndsOn(String date) {
    return 'Votre abonnement PRO prend fin le $date.';
  }

  @override
  String get proStatusCancelScheduled => 'Résiliation programmée';

  @override
  String get proStatusActive => 'Actif';

  @override
  String get proStatusPastDue => 'Paiement en attente';

  @override
  String get proStatusLegacyGrace => 'Accès gratuit temporaire';

  @override
  String get proStatusCanceled => 'Résilié';

  @override
  String get proStatusExpired => 'Expiré';

  @override
  String get proStatusNone => 'Aucun abonnement';

  @override
  String get proStatusUnknown => 'Statut inconnu';

  @override
  String get proBillingMonthly => 'Facturation mensuelle';

  @override
  String get proBillingYearly => 'Facturation annuelle';

  @override
  String get proFreeTemporaryAccess =>
      'Votre accès PRO est gratuit et temporaire.';

  @override
  String proCancellationScheduledOn(String date) {
    return 'Résiliation programmée pour le $date.';
  }

  @override
  String proNextRenewalOn(String date) {
    return 'Prochain renouvellement le $date.';
  }

  @override
  String get proManageSubscriptionButton => 'Gérer mon abonnement';

  @override
  String get proPortalOpenFailedMessage =>
      'Impossible d\'ouvrir la page. Réessayez, ou rendez-vous sur le site Yadony PRO depuis votre navigateur.';

  @override
  String get proLimitUnderstoodButton => 'Compris';

  @override
  String get proLimitUpgradeButton => 'Passer en PRO';

  @override
  String get proAccountScreenTitle => 'Compte PRO';

  @override
  String get proAccountLoadingMessage => 'Chargement de votre compte.';

  @override
  String get proPitchHeadline => 'Passez en compte PRO';

  @override
  String get proPitchDescription =>
      'Le compte PRO met en avant votre activité de transporteur et vous donne accès aux avantages réservés aux professionnels.';

  @override
  String get proPitchIncludesLabel => 'Ce que comprend le compte PRO';

  @override
  String get proAdvantageBadge => 'Badge Pro';

  @override
  String get proAdvantageUnlimitedVolume => 'Volume illimité';

  @override
  String get proAdvantageMatchingPriority => 'Priorité de mise en relation';

  @override
  String get proAdvantageDedicatedSupport => 'Support dédié';

  @override
  String get proPitchPricingLabel => 'Tarifs';

  @override
  String proPricePerMonth(String price) {
    return '$price par mois';
  }

  @override
  String proPricePerYear(String price) {
    return '$price par an';
  }

  @override
  String proYearlySaving(String amount) {
    return 'Soit $amount d\'économie sur l\'année.';
  }

  @override
  String get proPortalHint =>
      'L\'abonnement se souscrit sur le site Yadony PRO, dans votre navigateur.';

  @override
  String get proPortalButtonLabel => 'S\'abonner sur le site Yadony PRO';

  @override
  String get proManageGuidance =>
      'La gestion et la résiliation de votre abonnement se font sur le site Yadony PRO, dans votre navigateur. Une connexion vous y sera demandée.';

  @override
  String proDowngradeBlockedMessage(String guidance) {
    return 'Votre abonnement PRO est toujours actif. $guidance';
  }

  @override
  String get proAccessEndedMessage =>
      'Votre accès PRO n\'est plus actif. Vous pouvez reprendre un abonnement sur le site Yadony PRO.';

  @override
  String get proNoSubscriptionMessage =>
      'Vous n\'avez pas d\'abonnement PRO. Vous pouvez en souscrire un sur le site Yadony PRO.';

  @override
  String get proSubscriberScreenTitle => 'Mon compte PRO';

  @override
  String get proLoadSubscriptionError =>
      'Impossible de charger l\'état de votre abonnement pour le moment.';

  @override
  String get proSubscriptionNotLoadedYet =>
      'L\'état de votre abonnement n\'a pas encore été chargé.';

  @override
  String get proDowngradeDialogTitle => 'Désactiver le compte PRO';

  @override
  String get proDowngradeDialogMessage =>
      'Votre badge PRO et vos avantages professionnels seront retirés de votre profil.';

  @override
  String get proDowngradeConfirmButton => 'Désactiver';

  @override
  String get proDowngradeSuccessMessage => 'Compte PRO désactivé.';

  @override
  String get proDowngradeButton => 'Revenir en compte standard';

  @override
  String get addressesTitle => 'Mes adresses';

  @override
  String get addressesAddPickupTooltip => 'Ajouter une adresse de remise';

  @override
  String get addressesAddDeliveryTooltip => 'Ajouter une adresse de livraison';

  @override
  String get addressesTabPickup => '📦  Remise';

  @override
  String get addressesTabDelivery => '🗺️  Livraison';

  @override
  String get addressesEmptyPickupTitle => 'Aucune adresse de remise';

  @override
  String get addressesEmptyPickupDescription =>
      'Ajoutez l\'adresse où vous souhaitez recevoir les colis des expéditeurs.';

  @override
  String get addressesEmptyDeliveryTitle => 'Aucune adresse de livraison';

  @override
  String get addressesEmptyDeliveryDescription =>
      'Ajoutez les adresses où vous déposez habituellement les colis.';

  @override
  String get addressesAddButtonLabel => 'Ajouter une adresse';

  @override
  String get addressesSetDefaultLabel => 'Définir par défaut';

  @override
  String get addressesDeleteTitle => 'Supprimer l\'adresse';

  @override
  String addressesDeleteConfirmMessage(String label) {
    return 'Êtes-vous sûr de vouloir supprimer \"$label\" ? Cette action est irréversible.';
  }

  @override
  String get pickupAddressChipHome => 'Maison';

  @override
  String get pickupAddressChipOffice => 'Bureau';

  @override
  String get pickupAddressChipWorkshop => 'Atelier';

  @override
  String get pickupAddressEditTitle => 'Modifier l\'adresse';

  @override
  String get pickupAddressCreateTitle => 'Nouvelle adresse de remise';

  @override
  String get pickupAddressSaveButton => 'Enregistrer l\'adresse';

  @override
  String get pickupAddressUpdatedMessage => 'Adresse mise à jour';

  @override
  String get pickupAddressAddedMessage => 'Adresse ajoutée';

  @override
  String get pickupAddressLabelSectionTitle => 'Étiquette';

  @override
  String get pickupAddressNameFieldLabel => 'Nom de l\'adresse';

  @override
  String get pickupAddressNameFieldHint => 'Ex : Maison, Bureau…';

  @override
  String get pickupAddressAddressSectionTitle => 'Adresse';

  @override
  String get pickupAddressStreetFieldLabel => 'Rechercher une adresse';

  @override
  String get pickupAddressStreetFieldHint => 'Ex : 12 rue de la Paix, Paris';

  @override
  String get pickupAddressCountryFieldLabel => 'Pays';

  @override
  String get pickupAddressCountryPickerTitle => 'Pays de l\'adresse';

  @override
  String get pickupAddressPostalFieldLabel => 'Code postal';

  @override
  String get pickupAddressCityFieldLabel => 'Ville';

  @override
  String get pickupAddressFloorSectionTitle => 'Étage / Appartement';

  @override
  String get pickupAddressFloorFieldHint =>
      'Optionnel (Ex : Bât. B, 3ème étage)';

  @override
  String get pickupAddressInstructionsSectionTitle => 'Instructions';

  @override
  String get pickupAddressInstructionsHint => 'Optionnel : digicode, horaires…';

  @override
  String get pickupAddressDefaultSubtitle =>
      'Pré-remplie lors de vos prochaines demandes';

  @override
  String get deliveryAddressChipFamily => 'Famille';

  @override
  String get deliveryAddressChipHome => 'Maison';

  @override
  String get deliveryAddressChipShop => 'Boutique';

  @override
  String get deliveryAddressEditTitle => 'Modifier l\'adresse';

  @override
  String get deliveryAddressCreateTitle => 'Nouvelle adresse de livraison';

  @override
  String get deliveryAddressSaveButton => 'Enregistrer l\'adresse';

  @override
  String get deliveryAddressUpdatedMessage => 'Adresse mise à jour';

  @override
  String get deliveryAddressAddedMessage => 'Adresse ajoutée';

  @override
  String get deliveryAddressLabelSectionTitle => 'Étiquette';

  @override
  String get deliveryAddressNameFieldLabel => 'Nom de l\'adresse';

  @override
  String get deliveryAddressNameFieldHint => 'Ex : Famille Dakar, Dépôt…';

  @override
  String get deliveryAddressCountrySectionTitle => 'Pays';

  @override
  String get deliveryAddressCountryPickerTitle => 'Pays de destination';

  @override
  String get deliveryAddressAddressSectionTitle => 'Adresse';

  @override
  String get deliveryAddressCityFieldLabel => 'Ville';

  @override
  String get deliveryAddressCityFieldHint => 'Ex : Dakar, Abidjan, Bamako…';

  @override
  String get deliveryAddressStreetFieldLabel => 'Rechercher une adresse';

  @override
  String get deliveryAddressStreetFieldHint =>
      'Rue, quartier ou lieu (ex : Almadies, Dakar)';

  @override
  String get deliveryAddressInstructionsSectionTitle => 'Instructions';

  @override
  String get deliveryAddressInstructionsHint =>
      'Optionnel : appeler à l\'arrivée, portail rouge…';

  @override
  String get deliveryAddressDefaultSubtitle =>
      'Pré-remplie lors de vos prochaines annonces';

  @override
  String get countryNameGn => 'Guinée';

  @override
  String get countryNameMa => 'Maroc';

  @override
  String get countryNameBg => 'Bulgarie';

  @override
  String get countryNameCz => 'Tchéquie';

  @override
  String get countryNameDk => 'Danemark';

  @override
  String get countryNameHu => 'Hongrie';

  @override
  String get countryNamePl => 'Pologne';

  @override
  String get countryNameRo => 'Roumanie';

  @override
  String get countryNameSe => 'Suède';

  @override
  String get recipientListTitle => 'Mes destinataires';

  @override
  String get recipientEmptyTitle => 'Aucun destinataire enregistré';

  @override
  String get recipientEmptyDescription =>
      'Ajoutez vos proches en Afrique pour envoyer en 1 tap.';

  @override
  String get recipientNoResultsLabel => 'Aucun résultat';

  @override
  String get recipientSearchNoResultsDescription =>
      'Aucun destinataire ne correspond à votre recherche.';

  @override
  String get recipientSearchHint => 'Rechercher un destinataire…';

  @override
  String get recipientClearSearchTooltip => 'Effacer la recherche';

  @override
  String get recipientSetDefaultLabel => 'Définir par défaut';

  @override
  String get recipientDeleteTitle => 'Supprimer le destinataire';

  @override
  String recipientDeleteConfirmMessage(String name) {
    return 'Êtes-vous sûr de vouloir supprimer \"$name\" ? Cette action est irréversible.';
  }

  @override
  String get recipientEditTitle => 'Modifier le destinataire';

  @override
  String get recipientCreateTitle => 'Nouveau destinataire';

  @override
  String get recipientFullNameFieldLabel => 'Prénom et nom';

  @override
  String get recipientFullNameFieldHelper => 'Le voyageur verra ce nom.';

  @override
  String get recipientPhoneFieldLabel => 'Téléphone (E.164)';

  @override
  String recipientPhoneInvalidFormat(String example) {
    return 'Format invalide ($example)';
  }

  @override
  String get recipientUpdatedMessage => 'Destinataire mis à jour';

  @override
  String get recipientAddedMessage => 'Destinataire ajouté';

  @override
  String get recipientDefaultToggleTitle => 'Destinataire par défaut';

  @override
  String get recipientDefaultToggleSubtitle =>
      'Présélectionné lors de vos prochains envois';

  @override
  String get recipientImportContactsAction => 'Choisir dans mes contacts';

  @override
  String get recipientPickerTitle => '👤  Destinataire';

  @override
  String get recipientPickerSectionHeader => 'Mes destinataires';

  @override
  String get recipientPickerConfirmButton => 'Confirmer ce destinataire';

  @override
  String get recipientSectionPickerButton => 'Choisir un destinataire';

  @override
  String get recipientSectionChangeButton => 'Changer';

  @override
  String get recipientSectionSaveToggleTitle => 'Enregistrer ce destinataire';

  @override
  String get recipientSectionSaveToggleSubtitle =>
      'Sera ajouté à « Mes destinataires » pour vos prochains envois';

  @override
  String get priceGridScreenTitle => 'Mes prix par article';

  @override
  String get priceGridCommissionNotice =>
      'Yadony ajoute ses frais de service au prix que vous saisissez. Vous encaissez exactement votre montant.';

  @override
  String priceGridYouReceive(String net) {
    return 'vous recevez $net';
  }

  @override
  String get priceGridEnterAmountMessage =>
      'Saisissez le montant que vous voulez toucher.';

  @override
  String priceGridSenderWillPayMessage(String paid, String fee) {
    return 'L\'expéditeur paiera $paid, dont $fee de frais de service Yadony.';
  }

  @override
  String get referralScreenTitle => 'Parrainage';

  @override
  String get referralStatSignedUp => 'Inscrits';

  @override
  String referralVouchers(int count, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '🎁 Vous avez $count bons de -$percent% sur vos prochains frais de service',
      one:
          '🎁 Vous avez un bon de -$percent% sur vos prochains frais de service',
    );
    return '$_temp0';
  }

  @override
  String referralVouchersUnknownPercent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '🎁 Vous avez $count bons de réduction sur vos prochains frais de service',
      one:
          '🎁 Vous avez un bon de réduction sur vos prochains frais de service',
    );
    return '$_temp0';
  }

  @override
  String referralVoucherExpiresLabel(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String get referralHeroTitleDefault => 'Invitez vos proches';

  @override
  String get referralCodeCopiedMessage => 'Code copié !';

  @override
  String referralShareMessage(String code, String url) {
    return 'Rejoignez-moi sur Yadony pour envoyer vos colis vers l\'Afrique avec des voyageurs vérifiés. Mon code parrain : $code $url';
  }

  @override
  String get referralRedeemTitle => 'Entrer un code parrain';

  @override
  String get referralRedeemSubtitle =>
      'Vous avez été invité par un ami ? Entrez son code pour qu\'il soit récompensé à votre première livraison.';

  @override
  String get referralRedeemCodeFieldLabel => 'Code parrain';

  @override
  String referralRedeemCodeHint(String example) {
    return 'Ex : $example';
  }

  @override
  String referralHeroRewardTitle(String amount, int percent) {
    return '$amount offerts ou -$percent % sur votre prochain envoi';
  }

  @override
  String get referralHeroRewardBody =>
      'Pour chaque proche qui fait son premier envoi avec Yadony. Vous choisissez votre récompense.';

  @override
  String get referralLinkLabel => 'Votre lien d\'invitation';

  @override
  String get referralCopyLinkSemantics => 'Copier le lien d\'invitation';

  @override
  String get referralLinkCopiedMessage => 'Lien copié';

  @override
  String get referralCodeInlineLabel => 'Code :';

  @override
  String get referralRewardAvailableTitle => 'Récompense disponible';

  @override
  String referralRewardAvailableBody(String name) {
    return '$name a fait son premier envoi';
  }

  @override
  String get referralRewardAvailableBodyAnonymous =>
      'Un de vos filleuls a fait son premier envoi';

  @override
  String get referralChooseRewardButton => 'Choisir ma récompense';

  @override
  String get referralStatFirstDelivery => '1er envoi fait';

  @override
  String get referralStatEarned => 'Gagnés';

  @override
  String get referralRefereesSectionTitle => 'Vos filleuls';

  @override
  String referralRefereeSignedUp(String date) {
    return 'Inscription le $date';
  }

  @override
  String get referralRefereeAnonymous => 'Filleul';

  @override
  String referralWalletCredited(String amount) {
    return '$amount ajoutés à votre solde';
  }

  @override
  String get referralRefereeCodeUsed => 'Code utilisé';

  @override
  String get referralRefereeCodeExpired => 'Code expiré';

  @override
  String get referralRefereeVoucherObtained =>
      'Bon sur les frais de service obtenu';

  @override
  String get referralCopyCodeAction => 'Copier le code';

  @override
  String get referralBadgeToChoose => 'À choisir';

  @override
  String get referralBadgeObtained => 'Obtenue';

  @override
  String get referralBadgeNoShipmentYet => 'Pas encore d\'envoi';

  @override
  String get referralRefereesEmpty =>
      'Personne n\'a encore utilisé votre lien. Partagez-le pour inviter vos proches.';

  @override
  String get referralRefereesError => 'Impossible de charger vos filleuls.';

  @override
  String get referralRefereesLoadMore => 'Voir plus de filleuls';

  @override
  String get referralHowItWorksTitle => 'Comment ça marche';

  @override
  String get referralStepShareTitle => 'Partagez votre lien';

  @override
  String get referralStepShareBody =>
      'Par WhatsApp ou ailleurs. Votre code se remplit tout seul à l\'inscription.';

  @override
  String get referralStepShipTitle => 'Votre proche envoie un colis';

  @override
  String get referralStepShipBody =>
      'La récompense se débloque quand son premier colis est livré.';

  @override
  String get referralStepChooseTitle => 'Vous choisissez';

  @override
  String referralStepChooseBody(String amount, int percent, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '1 mois',
    );
    return '$amount sur votre solde Yadony, ou un code de -$percent % sur votre prochain envoi (valable $_temp0).';
  }

  @override
  String get referralHaveCodeLink => 'Vous avez un code parrain ? Saisissez-le';

  @override
  String get referralChoiceTitle => 'Choisissez votre récompense';

  @override
  String referralChoiceSubtitle(String name) {
    return 'Merci d\'avoir invité $name. Ce choix est définitif.';
  }

  @override
  String get referralChoiceSubtitleAnonymous =>
      'Merci pour votre invitation. Ce choix est définitif.';

  @override
  String referralChoiceWalletTitle(String amount) {
    return '$amount sur mon solde';
  }

  @override
  String get referralChoiceWalletBody =>
      'Ajoutés tout de suite. Utilisables pour régler les frais de service Yadony de vos demandes payées en espèces.';

  @override
  String referralChoiceCodeTitle(int percent) {
    return '-$percent % sur mon prochain envoi';
  }

  @override
  String referralChoiceCodeBody(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '1 mois',
    );
    return 'Un code personnel à saisir au paiement. Valable $_temp0, une fois.';
  }

  @override
  String referralPercentBadge(int percent) {
    return '-$percent %';
  }

  @override
  String get referralChoiceWalletNote =>
      'Le solde Yadony sert à régler les frais de service Yadony des demandes payées en espèces. Il n\'est pas retirable en espèces.';

  @override
  String referralChoiceWalletCta(String amount) {
    return 'Recevoir $amount';
  }

  @override
  String referralChoiceCodeCta(int percent) {
    return 'Recevoir mon code -$percent %';
  }

  @override
  String referralCodeReadyTitle(int percent) {
    return 'Votre code -$percent % est prêt';
  }

  @override
  String get referralCodeReadyBody =>
      'Saisissez-le au paiement de votre prochain envoi. Il est réservé à votre compte.';

  @override
  String get referralCodeSingleUse => '1 utilisation';

  @override
  String get referralWalletCreditedBody =>
      'Le montant apparaît dans votre Portefeuille. Il sert à régler les frais de service Yadony de vos demandes payées en espèces.';

  @override
  String referralHeroFeeTitle(int percent, String amount) {
    return 'Jusqu\'à -$percent % sur vos frais ou $amount de solde';
  }

  @override
  String referralStepChooseFeeBody(String amount, int percent, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '1 mois',
    );
    return '$amount sur votre solde Yadony, ou un code jusqu\'à -$percent % sur vos frais (valable $_temp0).';
  }

  @override
  String referralChoiceFeeCodeTitle(int percent) {
    return 'Jusqu\'à -$percent % sur mes frais';
  }

  @override
  String referralChoiceFeeCodeBody(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months mois',
      one: '1 mois',
    );
    return 'Pour envoyer un colis. Un code personnel, valable $_temp0, une fois. Des frais minimum s\'appliquent.';
  }

  @override
  String get referralChoiceFeeWalletBody =>
      'Pour les voyageurs : sert à régler les frais des colis payés en espèces. Non retirable.';

  @override
  String get referralChoiceFeeCodeCta => 'Recevoir mon code';

  @override
  String referralCodeReadyFeeTitle(int percent) {
    return 'Votre code est prêt : jusqu\'à -$percent % sur vos frais';
  }

  @override
  String get referralCodeReadyFeeBody =>
      'Saisissez-le au paiement d\'un colis. Il est réservé à votre compte. Des frais minimum s\'appliquent.';

  @override
  String get referralWelcomeTitle => 'Votre proche gagne aussi';

  @override
  String referralWelcomeFeeOffer(int percent) {
    return 'Jusqu\'à -$percent % sur les frais de son premier envoi';
  }

  @override
  String referralWelcomePriceOffer(int percent) {
    return '-$percent % sur son premier envoi';
  }

  @override
  String get referralWelcomeOfferBody =>
      'Un code personnel, dès que votre code parrain est saisi.';

  @override
  String get referralBadgeCapped => 'Maximum atteint';

  @override
  String referralRefereeCappedNote(int max) {
    return 'Maximum de $max filleuls récompensés atteint';
  }

  @override
  String get referralRefereeCappedNoteNoMax =>
      'Nombre maximum de récompenses atteint';

  @override
  String get errorReportReasonNotApplicableTitle => 'Motif invalide';

  @override
  String get errorReportReasonNotApplicableMessage =>
      'Ce motif ne s\'applique pas à ce type de signalement.';

  @override
  String get errorReportCannotReportSelfTitle => 'Signalement impossible';

  @override
  String get errorReportCannotReportSelfMessage =>
      'Vous ne pouvez pas vous signaler vous-même.';

  @override
  String get errorReportTooManyPhotosTitle => 'Trop de captures';

  @override
  String get errorReportTooManyPhotosMessage =>
      'Maximum 5 captures d\'écran par signalement.';

  @override
  String get errorReportPhotoNotOwnedTitle => 'Signalement impossible';

  @override
  String get errorReportPhotoNotOwnedMessage =>
      'Une des captures ne vous appartient pas.';

  @override
  String get dsDiscardTitle => 'Quitter sans enregistrer ?';

  @override
  String get dsDiscardMessage =>
      'Les informations que vous avez saisies ne seront pas conservées. Vous devrez tout ressaisir.';

  @override
  String get dsDiscardConfirm => 'Quitter';

  @override
  String get dsDiscardCancel => 'Continuer la saisie';

  @override
  String get dsSearchHint => 'Rechercher...';

  @override
  String get dsSelect => 'Sélectionner';

  @override
  String get dsConfirmSelection => 'Confirmer la sélection';

  @override
  String get dsSignupProgress => 'Progression de l\'inscription';

  @override
  String dsGaugeReachedSteps(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étapes sur $total',
      one: '$count étape sur $total',
    );
    return '$_temp0';
  }

  @override
  String get dsBannerInfo => 'Information';

  @override
  String get dsBannerSuccess => 'Succès';

  @override
  String get dsBannerWarning => 'Attention';

  @override
  String get dsBannerError => 'Erreur';

  @override
  String get dsBannerDismiss => 'Fermer le message';

  @override
  String get dsLoading => 'Chargement en cours...';

  @override
  String get dsHideKeyboard => 'Masquer le clavier';

  @override
  String get dsMascotteJoyeux => 'Mascotte qui salue';

  @override
  String get dsMascotteBienvenue => 'Mascotte qui souhaite la bienvenue';

  @override
  String get dsMascotteConfiant => 'Mascotte prête à partir en voyage';

  @override
  String get dsMascotteSecurise =>
      'Mascotte souriante qui fait sauter une pièce validée';

  @override
  String get dsMascotteSucces => 'Mascotte qui saute de joie';

  @override
  String get dsMascotteEnCourse => 'Colis en transit';

  @override
  String get dsMascotteAssis => 'Mascotte curieuse, une loupe à la main';

  @override
  String get dsMascotteAucunResultat =>
      'Mascotte qui hausse les épaules, aucun résultat';

  @override
  String get dsMascotteAttente => 'Mascotte assise qui patiente';

  @override
  String get dsMascotteErreur => 'Mascotte inquiète, une erreur est survenue';

  @override
  String get dsMascotteErreurLegere => 'Mascotte signalant un souci mineur';

  @override
  String get dsMascotteColisScanne => 'Mascotte qui scanne un colis';

  @override
  String get dsMascotteColisLivre => 'Mascotte qui remet un colis';

  @override
  String get dsMascotteIdentite => 'Mascotte qui montre son passeport';

  @override
  String get dsUrgentImminent => '🔥 Départ imminent';

  @override
  String get dsUrgent => '🔥 Urgent';

  @override
  String get feedbackSheetTitle => 'Un problème sur cet écran ?';

  @override
  String get feedbackSheetSubtitle =>
      'Décrivez le bug. Une capture de l\'écran est jointe automatiquement, vous pouvez en ajouter d\'autres.';

  @override
  String get feedbackButtonTooltip => 'Signaler un problème';

  @override
  String get feedbackHint => 'Ex : le code retrait ne s\'affiche pas…';

  @override
  String get feedbackAttachmentsLabel => 'Vos captures (facultatif)';

  @override
  String get feedbackAddAttachment => 'Ajouter une capture';

  @override
  String get feedbackRemoveAttachment => 'Retirer la capture';

  @override
  String get feedbackSuccessMessage =>
      'Merci ! Votre rapport a bien été envoyé.';

  @override
  String get feedbackErrorMessage => 'Envoi impossible. Réessayez.';

  @override
  String get feedbackSubmitButton => 'Envoyer le rapport';

  @override
  String get feedbackKindLabel => 'Type de retour';

  @override
  String get feedbackKindBug => 'Bug';

  @override
  String get feedbackKindFeedback => 'Avis';

  @override
  String get feedbackKindSuggestion => 'Suggestion';

  @override
  String get currencySelectorTitle => 'Choisir une devise';

  @override
  String currencySelectorConfirm(String code) {
    return 'Confirmer $code';
  }

  @override
  String get currencySelectorSubtitleCard => 'Carte et espèces';

  @override
  String get currencySelectorSubtitleMobileMoney => 'Mobile money et espèces';

  @override
  String get currencySelectorSubtitleCashOnly => 'Espèces uniquement';

  @override
  String currencyCardAndCashAvailable(String currency) {
    return 'Carte et espèces disponibles en $currency';
  }

  @override
  String get currencyCardAndCashDescription =>
      'Le voyageur peut accepter un paiement par carte ou en espèces pour cette devise.';

  @override
  String currencyMobileMoneyAndCashAvailable(String currency) {
    return 'Mobile money et espèces disponibles en $currency';
  }

  @override
  String get currencyMobileMoneyAndCashDescription =>
      'Le voyageur peut accepter le mobile money ou les espèces pour cette devise. Le mobile money demande que le voyageur ait activé un compte de versement dans cette devise. La carte n\'est pas proposée en francs CFA.';

  @override
  String currencyCashOnlyAvailable(String currency) {
    return 'Espèces uniquement en $currency';
  }

  @override
  String get currencyCashOnlyDescription =>
      'Le paiement par carte n\'est pas encore proposé : le voyageur n\'a pas activé les paiements Yadony. Seul le paiement en espèces sera possible.';

  @override
  String currencyCashOnlyUnsupportedDescription(String currency) {
    return 'Le paiement par carte n\'est pas proposé en $currency. Seul le paiement en espèces sera possible.';
  }

  @override
  String currencyCashOnlyWithDescription(String currency, String description) {
    return 'Espèces uniquement en $currency. $description';
  }

  @override
  String currencyApprox(String amount) {
    return 'environ $amount';
  }

  @override
  String get dialNoNumber => 'Aucun numéro disponible pour ce contact';

  @override
  String dialNoPhoneApp(String phone) {
    return 'Aucune application téléphone. Numéro : $phone';
  }

  @override
  String get addressDefaultLabel => 'Adresse par défaut';

  @override
  String get addressLocatedStatus => 'Adresse localisée';

  @override
  String get addressNotLocatedStatus =>
      'Adresse non localisée, vous pouvez la saisir à la main';

  @override
  String get dsEmojiTakeoff => 'Décollage';

  @override
  String get dsEmojiLanding => 'Atterrissage';

  @override
  String get dsEmojiParcel => 'Colis';

  @override
  String get appUpdatePromptTitle => 'Une mise à jour est disponible';

  @override
  String get appUpdatePromptMessage =>
      'Cette version de Yadony apporte plus de stabilité et de nouvelles fonctions. Mettez à jour pour en profiter.';

  @override
  String get appUpdatePromptUpdate => 'Mettre à jour';

  @override
  String get appUpdatePromptLater => 'Plus tard';

  @override
  String get appUpdateTitle => 'Une mise à jour est nécessaire';

  @override
  String get appUpdateMessage =>
      'Cette version de l\'application n\'est plus prise en charge. Mettez-la à jour pour continuer à utiliser Yadony.';

  @override
  String get appUpdateButton => 'Mettre à jour maintenant';

  @override
  String get connectivityRestored => 'Connexion rétablie';

  @override
  String get connectivityOffline => 'Pas de connexion internet';

  @override
  String get connectivityWeak => 'Connexion instable';

  @override
  String get suiviTitle => 'Suivi';

  @override
  String get suiviModeTabsLabel => 'Que voulez-vous faire ?';

  @override
  String get suiviModeValidate => 'Valider une étape';

  @override
  String get suiviModeTrack => 'Suivre un colis';

  @override
  String get suiviValidateCameraHint =>
      'Scannez le QR d\'un colis de votre trajet.\nL\'étape suivante est validée toute seule.';

  @override
  String get suiviTrackCameraHint =>
      'Scannez un QR pour voir où en est le colis.\nRien n\'est validé dans ce mode.';

  @override
  String get suiviCameraPaused => 'Caméra en pause';

  @override
  String get suiviResumeScan => 'Scanner';

  @override
  String suiviTripSummary(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
      zero: 'aucun colis',
    );
    return '$date · $_temp0';
  }

  @override
  String get suiviChangeTrip => 'Changer';

  @override
  String suiviRouteSemantics(String from, String to) {
    return 'De $from à $to';
  }

  @override
  String get suiviChangeTripSemantics => 'Changer de trajet';

  @override
  String get suiviOnlyTrip => 'C\'est votre seul trajet en cours ou à venir.';

  @override
  String get suiviTripsInProgress => 'En cours';

  @override
  String get suiviTripsUpcoming => 'À venir';

  @override
  String suiviToValidateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count à valider',
      one: '1 à valider',
    );
    return '$_temp0';
  }

  @override
  String get suiviParcelsTitle => 'Colis du trajet';

  @override
  String suiviValidateStep(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Valider la récupération',
      'TRANSIT': 'Valider le transit',
      'other': 'Valider l\'arrivée',
    });
    return '$_temp0';
  }

  @override
  String get suiviAllValidated => 'Tout est validé';

  @override
  String suiviLastStepAt(String step, String date, String time) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Colis récupéré le $date à $time',
      'TRANSIT': 'Transit le $date à $time',
      'other': 'Arrivée le $date à $time',
    });
    return '$_temp0';
  }

  @override
  String get suiviNotHandedOver => 'Pas encore remis';

  @override
  String get suiviEnterNumber => 'QR illisible ? Saisir le numéro';

  @override
  String get suiviRecentScans => 'Derniers scans';

  @override
  String suiviRecentScanStepByQr(String step) {
    return '$step · QR';
  }

  @override
  String suiviRecentScanStepByNumber(String step) {
    return '$step · numéro';
  }

  @override
  String get suiviHelpTooltip => 'Comment ça marche ?';

  @override
  String suiviPendingScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count scans en attente. Ils partent tout seuls dès le retour du réseau.',
      one: '1 scan en attente. Il part tout seul dès le retour du réseau.',
    );
    return '$_temp0';
  }

  @override
  String suiviPendingScansAwaitingDecision(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count remises attendent la décision de l\'équipe Yadony.',
      one: '1 remise attend la décision de l\'équipe Yadony.',
    );
    return '$_temp0';
  }

  @override
  String suiviBlockedScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étapes non envoyées · Voir',
      one: '1 étape non envoyée · Voir',
    );
    return '$_temp0';
  }

  @override
  String get suiviBatchAlreadyQueued =>
      'Déjà en attente d\'envoi. Rien à refaire.';

  @override
  String get suiviOtherTripTitle => 'Ce colis n\'est pas sur ce trajet';

  @override
  String suiviOtherTripBody(String parcel, String date) {
    return 'Le colis de $parcel voyage sur votre trajet du $date :';
  }

  @override
  String get suiviSwitchToTrip => 'Passer sur ce trajet';

  @override
  String get suiviScanAnother => 'Scanner un autre colis';

  @override
  String get suiviUnknownParcelTitle => 'Ce colis n\'est pas sur vos trajets';

  @override
  String get suiviUnknownParcelBody =>
      'Colis d\'un autre voyageur : impossible de valider ses étapes, vous pouvez seulement suivre son parcours.';

  @override
  String get suiviFollowParcel => 'Suivre ce colis';

  @override
  String suiviAllStepsDone(String parcel) {
    return 'Toutes les étapes de $parcel sont déjà validées.';
  }

  @override
  String suiviShoppingReceptionOnly(String parcel) {
    return 'Achat en ligne : la remise de $parcel se valide à sa réception, depuis la fiche du colis.';
  }

  @override
  String get suiviShoppingNotReceived => 'Achat en ligne pas encore reçu';

  @override
  String get suiviShoppingOnReceipt => 'Se valide à la réception';

  @override
  String get suiviNothingToValidateTitle => 'Rien à valider pour l\'instant';

  @override
  String get suiviNothingToValidateBody =>
      'Vos colis apparaîtront ici dès qu\'un expéditeur vous remettra son colis.';

  @override
  String get suiviTrackSubmit => 'Suivre';

  @override
  String get suiviScanQr => 'Scanner un QR code';

  @override
  String get suiviMyShipments => 'Mes envois';

  @override
  String get suiviNoShipments => 'Aucun envoi en cours.';

  @override
  String get suiviShipmentsError => 'Impossible de charger vos envois.';

  @override
  String suiviShipmentStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'HANDED_OVER': 'Remis au voyageur',
      'IN_TRANSIT': 'En route',
      'ARRIVED': 'Arrivé',
      'other': 'À remettre',
    });
    return '$_temp0';
  }

  @override
  String get qrCameraUnavailable =>
      'Caméra indisponible. Autorisez l\'accès à la caméra dans les réglages du téléphone.';

  @override
  String suiviPositionSaved(String label) {
    return 'Position enregistrée · $label';
  }

  @override
  String suiviPhotoTitle(String parcel) {
    return 'Photo du colis de $parcel';
  }

  @override
  String suiviPhotoRequiredFor(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Obligatoire pour valider la récupération',
      'TRANSIT': 'Obligatoire pour valider le transit',
      'other': 'Obligatoire pour valider l\'arrivée',
    });
    return '$_temp0';
  }

  @override
  String get suiviNumberRecapTitle => 'Valider avec le numéro';

  @override
  String suiviPhotoAndValidate(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Photo et valider la récupération',
      'TRANSIT': 'Photo et valider le transit',
      'other': 'Photo et valider l\'arrivée',
    });
    return '$_temp0';
  }

  @override
  String negotiationLinkedTripParcelWeight(String weight) {
    return 'Colis de $weight';
  }

  @override
  String suiviParcelOf(String parcel) {
    return 'Colis de $parcel';
  }

  @override
  String get suiviRecapTrip => 'Trajet';

  @override
  String get suiviRecapDone => 'Déjà validé';

  @override
  String get suiviRecapNothingDone => 'Aucune étape';

  @override
  String get suiviRecapToValidate => 'À valider';

  @override
  String get suiviNumberPhotoNotice =>
      'Sans QR code, une photo du colis est obligatoire. Votre position est enregistrée avec l\'étape.';

  @override
  String get suiviForceStep => 'Forcer une étape';

  @override
  String get suiviStepModeHelp =>
      'Chaque scan valide l\'étape suivante du colis. Forcez une étape seulement pour rattraper un oubli.';

  @override
  String get suiviStepModeLabel => 'Étape : ';

  @override
  String get suiviStepModeAuto => 'automatique';

  @override
  String get suiviNumberHint => 'Numéro du colis, DON-…';

  @override
  String get suiviNumberSubmit => 'Valider';

  @override
  String get suiviNumberNotFound =>
      'Numéro introuvable. Vérifiez-le et réessayez.';

  @override
  String get trackingNotLinkedTitle => 'Ce colis n\'est pas lié à votre compte';

  @override
  String get trackingNotLinkedBody =>
      'Seuls l\'expéditeur et le voyageur peuvent le suivre ici. Demandez le lien de suivi à l\'expéditeur.';

  @override
  String suiviStepValidatedToast(String step, String parcel) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': '$parcel récupéré',
      'other': 'Transit de $parcel validé',
    });
    return '$_temp0';
  }

  @override
  String suiviToastSendingIn(String photo, int seconds) {
    String _temp0 = intl.Intl.selectLogic(photo, {
      'yes': 'Photo prise · envoi dans $seconds s',
      'other': 'Envoi dans $seconds s',
    });
    return '$_temp0';
  }

  @override
  String get suiviUndo => 'Annuler';

  @override
  String suiviStepAlreadyPending(String parcel) {
    return 'La validation de $parcel part dans quelques secondes.';
  }

  @override
  String suiviValidationQueued(String step, String parcel) {
    return '$step de $parcel en attente d\'envoi. Il part dès le retour du réseau.';
  }

  @override
  String suiviValidationFailed(String step, String parcel) {
    return '$step de $parcel non validé';
  }

  @override
  String get trackingStepOptional => 'Facultatif';

  @override
  String get suiviStepModeBackToAuto => 'Automatique';

  @override
  String suiviStepModeForced(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'récupération',
      'TRANSIT': 'transit, facultatif',
      'other': 'arrivée',
    });
    return '$_temp0';
  }

  @override
  String suiviStepModeForcedHelp(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'sa récupération, avec une photo',
      'TRANSIT': 'son transit',
      'other': 'son arrivée, avec la photo puis le code du destinataire',
    });
    return 'Le prochain colis scanné ou saisi valide $_temp0, puis l\'étape repasse en automatique.';
  }

  @override
  String suiviForcedCameraHint(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Départ forcé : scannez le colis à valider.',
      'TRANSIT': 'Transit facultatif : scannez le colis à valider.',
      'other': 'Arrivée forcée : scannez le colis à remettre.',
    });
    return '$_temp0\nL\'étape repasse ensuite en automatique.';
  }

  @override
  String suiviStepNeedsDepart(String parcel) {
    return 'Validez d\'abord la récupération de $parcel.';
  }

  @override
  String suiviStepAlreadyDone(String step, String parcel) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'La récupération de $parcel est déjà validée.',
      'other': 'Le transit de $parcel est déjà validé.',
    });
    return '$_temp0';
  }

  @override
  String suiviTransitTripArrived(String parcel) {
    return 'Trajet déjà marqué arrivé : le transit de $parcel n\'est plus possible. Il ne reste que la remise au destinataire.';
  }

  @override
  String get suiviForceTransitTripArrived => 'Trajet déjà marqué arrivé';

  @override
  String get trackingReadOnlyLabel => 'Suivi en lecture seule';

  @override
  String get trackingHeadlineAwaitingHandover =>
      'En attente de la remise au voyageur';

  @override
  String trackingHeadlineOnTheWayTo(String city) {
    return 'En route vers $city';
  }

  @override
  String get trackingStepArrivedAtDestination => 'Arrivé à destination';

  @override
  String trackingHeadlineArrivedIn(String city) {
    return 'Arrivé à $city';
  }

  @override
  String travelerArrivalPromptTitle(String city) {
    return 'Vous êtes arrivé à $city ?';
  }

  @override
  String get travelerArrivalPromptTitleGeneric =>
      'Vous êtes arrivé à destination ?';

  @override
  String get travelerArrivalPromptMessage =>
      'L\'expéditeur sera prévenu de votre arrivée et pourra préparer le code de retrait avec le destinataire.';

  @override
  String get travelerArrivalPromptConfirm => 'Oui, je suis arrivé';

  @override
  String get travelerArrivalPromptSkip => 'Pas encore, remettre le colis';

  @override
  String get trackingHeadlineOnTheWay => 'En route';

  @override
  String get trackingHeadlineDelivered => 'Colis remis au destinataire';

  @override
  String get trackingStepHandedToTraveler => 'Remis au voyageur';

  @override
  String get trackingStepHandedToRecipient => 'Remis au destinataire';

  @override
  String get trackingStepHandoverToTraveler => 'Remise au voyageur';

  @override
  String get trackingStepHandoverToRecipient => 'Remise au destinataire';

  @override
  String get trackingPhotoPurged => 'Photo supprimée après livraison';

  @override
  String get trackingStepPhotoLabel => 'Photo de l\'étape';

  @override
  String get negotiationCommissionTravelDatePassed =>
      'La date du voyage est passée : les frais de service ne peuvent plus être réglés.';

  @override
  String get errorHandoverDeadlinePassedTitle => 'Remise des colis terminée';

  @override
  String get errorHandoverDeadlinePassedMessage =>
      'La date limite de remise des colis de ce trajet est passée. La demande ne peut plus être acceptée, payée ni renégociée.';

  @override
  String get bidDetailSectionRequest => 'Demande';

  @override
  String get bidDetailReferenceLabel => 'Référence';

  @override
  String get bidDetailSentAtLabel => 'Envoyée le';

  @override
  String get bidDetailUpdatedAtLabel => 'Mise à jour';

  @override
  String get bidDetailPaymentMethodLabel => 'Paiement';

  @override
  String bidDetailPaymentMethodValue(String method) {
    String _temp0 = intl.Intl.selectLogic(method, {
      'stripe': 'Carte bancaire',
      'cash': 'Espèces à la remise',
      'wave': 'Wave',
      'orangeMoney': 'Orange Money',
      'mobileMoney': 'Mobile money',
      'other': '-',
    });
    return '$_temp0';
  }

  @override
  String get bidDetailPromoCodeLabel => 'Code promo';

  @override
  String get bidDetailRouteLabel => 'Itinéraire';

  @override
  String get bidDetailArrivalTimeLabel => 'Heure d\'arrivée';

  @override
  String get bidDetailPickupInstructionsLabel => 'Retrait à l\'arrivée';

  @override
  String negotiationMakeOfferStepProgress(int step, String name) {
    return 'Étape $step sur 3 · $name';
  }

  @override
  String get negotiationMakeOfferStepTrip => 'Trajet';

  @override
  String get negotiationMakeOfferStepPrice => 'Prix';

  @override
  String get negotiationMakeOfferStepRecap => 'Récap et message';

  @override
  String get negotiationMakeOfferEnterValidPrice => 'Saisissez un prix valide';

  @override
  String get negotiationMakeOfferEnterValidCapacity =>
      'Saisissez une capacité valide';

  @override
  String get negotiationMakeOfferPickDateToContinue =>
      'Choisissez votre date de voyage pour continuer';

  @override
  String get negotiationMakeOfferRecapDeparture => 'Départ';

  @override
  String get negotiationMakeOfferRecapCapacity => 'Capacité';

  @override
  String get negotiationMakeOfferRecapPrice => 'Prix';

  @override
  String get negotiationMakeOfferRecapFirm => 'ferme';

  @override
  String get negotiationMakeOfferGaugeBelow => 'Sous le prix du marché';

  @override
  String get negotiationMakeOfferGaugeWithin => 'Dans le prix du marché';

  @override
  String get negotiationMakeOfferGaugeAbove => 'Au-dessus du marché';

  @override
  String get negotiationMakeOfferPriceDecrease => 'Baisser le prix';

  @override
  String get negotiationMakeOfferPriceIncrease => 'Augmenter le prix';

  @override
  String get negotiationMakeOfferCapacityDecrease => 'Moins de kilos';

  @override
  String get negotiationMakeOfferCapacityIncrease => 'Plus de kilos';

  @override
  String get negotiationMakeOfferSelectTripHint =>
      'Choisissez un trajet pour continuer';

  @override
  String get errorPaymentMethodNoneAvailableTitle =>
      'Aucun mode de paiement commun';

  @override
  String get errorPaymentMethodNoneAvailableMessage =>
      'L\'expéditeur accepte plusieurs modes de paiement, mais aucun n\'est prêt sur votre compte : configurez votre compte de paiement par carte, ou rechargez votre portefeuille pour couvrir les frais de service en espèces.';

  @override
  String get errorCashFundsRequiredTitle =>
      'Portefeuille trop bas pour les espèces';

  @override
  String get errorCashFundsRequiredMessage =>
      'Pour accepter un paiement en espèces, votre portefeuille doit couvrir les frais de service. Rechargez-le, puis réessayez.';

  @override
  String suiviQrRecognized(String parcel) {
    return 'QR reconnu : $parcel';
  }

  @override
  String get qrForeignCodeNotice => 'Ce QR n\'est pas celui d\'un colis Yadony';

  @override
  String bidDetailTravelerRequestTitle(String name) {
    return '$name vous demande de transporter son colis';
  }

  @override
  String get bidDetailTravelerAwaitingPaymentAcceptedTitle =>
      'Vous avez accepté, paiement en cours';

  @override
  String get bidDetailTravelerAwaitingPaymentTitle =>
      'Paiement de l\'expéditeur en attente';

  @override
  String get bidDetailTravelerAwaitingPaymentMobileMoneySubtitle =>
      'L\'expéditeur doit encore payer par mobile money. Rien à faire de votre côté : la demande passera en « Acceptée » dès le paiement reçu. Sans paiement à la date limite de dépôt, elle sera annulée.';

  @override
  String get bidDetailTravelerAwaitingPaymentSubtitle =>
      'L\'expéditeur n\'a pas encore finalisé son paiement. Rien à faire pour l\'instant, vous serez notifié dès qu\'il faudra agir.';

  @override
  String get ticketStatusPendingTravelerLabel => 'À décider';

  @override
  String get bidDetailContactSenderAfterAcceptanceHint =>
      'Vous pourrez contacter l\'expéditeur une fois la demande acceptée.';

  @override
  String get bidDetailContactSenderAfterPaymentHint =>
      'Vous pourrez contacter l\'expéditeur dès que son paiement sera confirmé.';

  @override
  String get bidDetailContactTravelerAfterAcceptanceHint =>
      'Vous pourrez contacter le voyageur une fois la demande acceptée.';

  @override
  String get bidDetailContactTravelerAfterPaymentHint =>
      'Vous pourrez contacter le voyageur dès que votre paiement sera confirmé.';

  @override
  String get tripPublishOtherContentPrecisionLabel =>
      'Précisez ce que vous acceptez en « Autre »';

  @override
  String get tripPublishOtherContentPrecisionHint =>
      'Ex. pièces auto, petit électroménager';

  @override
  String get tripPublishOtherContentPrecisionRequired =>
      'Vous avez coché « Autre » : précisez ce que vous acceptez avant de publier.';

  @override
  String get profilePublicVerificationsSectionLabel => 'Vérifications';

  @override
  String get profilePublicVerificationPhone => 'Numéro de téléphone';

  @override
  String get profilePublicVerificationEmail => 'Adresse e-mail';

  @override
  String get profilePublicVerificationIdentity => 'Pièce d\'identité';

  @override
  String get profilePublicVerifiedValue => 'Vérifié';

  @override
  String get profilePublicNotVerifiedValue => 'Non vérifié';

  @override
  String profilePublicResidesIn(String country) {
    return 'Réside en $country';
  }

  @override
  String get privacyShowResidenceCountryLabel =>
      'Afficher mon pays de résidence';

  @override
  String get privacyShowResidenceCountrySubtitle =>
      'Visible sur votre profil public. Votre pays se modifie dans Préférences.';

  @override
  String get tripPublishArrivalDayLabel => 'Jour d\'arrivée';

  @override
  String tripPublishArrivalDayOption(int offset) {
    String _temp0 = intl.Intl.pluralLogic(
      offset,
      locale: localeName,
      other: 'Dans $offset jours',
      one: 'Le lendemain',
      zero: 'Le jour même',
    );
    return '$_temp0';
  }

  @override
  String tripArrivalOnDateAtTime(String date, String time) {
    return 'Arrivée le $date à $time';
  }

  @override
  String tripArrivalDayOffsetSuffix(String time, int days) {
    return '$time (+$days j)';
  }

  @override
  String get tripRescheduleTile => 'Reporter';

  @override
  String get tripRescheduleTitle => 'Reporter le trajet';

  @override
  String get tripRescheduleSubtitle =>
      'Vol annulé ou voyage repoussé : choisissez la nouvelle date.';

  @override
  String get tripRescheduleReasonLabel => 'Motif';

  @override
  String get tripRescheduleReasonFlightCancelled => 'Vol annulé';

  @override
  String get tripRescheduleReasonPostponed => 'Voyage repoussé';

  @override
  String get tripRescheduleReasonOther => 'Autre raison';

  @override
  String get tripRescheduleNoteHint =>
      'Ex. : vol annulé, nouveau vol confirmé le lendemain';

  @override
  String get tripRescheduleSameDateHint =>
      'Choisissez une date ou une heure différente de l\'actuelle.';

  @override
  String get tripRescheduleConsequences =>
      'Les expéditeurs dont le colis est accepté pourront le garder ou annuler sans frais, et chaque annulation compte dans votre fiabilité. Un trajet se reporte 2 fois au plus.';

  @override
  String get tripRescheduleSubmit => 'Reporter le trajet';

  @override
  String tripRescheduledSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trajet reporté. $count expéditeurs vont confirmer leur colis.',
      one: 'Trajet reporté. 1 expéditeur va confirmer son colis.',
      zero: 'Trajet reporté. Les expéditeurs sont prévenus.',
    );
    return '$_temp0';
  }

  @override
  String get bidRescheduleTitle => 'Trajet reporté';

  @override
  String bidRescheduleBody(String previous, String next, String reason) {
    return 'Le voyageur a reporté son trajet du $previous au $next ($reason).';
  }

  @override
  String bidRescheduleNote(String note) {
    return 'Message du voyageur : $note';
  }

  @override
  String bidRescheduleDecisionHint(String deadline) {
    return 'Répondez avant le $deadline. Sans réponse, votre colis reste sur le trajet.';
  }

  @override
  String bidRescheduleTravelerHint(String deadline) {
    return 'L\'expéditeur a jusqu\'au $deadline pour garder ou retirer son colis.';
  }

  @override
  String get bidRescheduleKeep => 'Garder mon colis';

  @override
  String get bidRescheduleWithdraw => 'Annuler sans frais';

  @override
  String get bidRescheduleWithdrawConfirmTitle => 'Annuler votre envoi ?';

  @override
  String get bidRescheduleWithdrawConfirmMessage =>
      'Vous êtes remboursé intégralement et nous vous proposons d\'autres trajets.';

  @override
  String get bidRescheduleWithdrawConfirmReturnMessage =>
      'Vous êtes remboursé intégralement. Le voyageur vous rend le colis contre votre code de retour.';

  @override
  String get bidRescheduleKeptSnackbar =>
      'C\'est noté : votre colis part à la nouvelle date.';

  @override
  String get bidRescheduleWithdrawnSnackbar =>
      'Envoi annulé. Votre remboursement est en cours.';

  @override
  String get errorRescheduleLimitReachedTitle => 'Report impossible';

  @override
  String get errorRescheduleLimitReachedMessage =>
      'Ce trajet a déjà été reporté 2 fois. Annulez-le et publiez un nouveau trajet.';

  @override
  String get errorRescheduleInTransitTitle => 'Colis déjà en route';

  @override
  String get errorRescheduleInTransitMessage =>
      'Un colis est déjà en route : le trajet ne peut plus être reporté.';

  @override
  String get errorRescheduleInvalidStatusTitle => 'Report impossible';

  @override
  String get errorRescheduleInvalidStatusMessage =>
      'Seul un trajet publié et pas encore terminé peut être reporté.';

  @override
  String get errorRescheduleSameDateTitle => 'Même horaire';

  @override
  String get errorRescheduleSameDateMessage =>
      'Choisissez une date ou une heure de départ différente de l\'actuelle.';

  @override
  String get errorHandoverDeadlinePastTitle => 'Date de remise passée';

  @override
  String get errorHandoverDeadlinePastMessage =>
      'La date limite de remise doit être dans le futur.';

  @override
  String get errorNoReschedulePendingTitle => 'Rien à confirmer';

  @override
  String get errorNoReschedulePendingMessage =>
      'Aucun report de trajet n\'attend votre réponse.';

  @override
  String get errorRescheduleDecisionClosedTitle => 'Délai dépassé';

  @override
  String get errorRescheduleDecisionClosedMessage =>
      'Le délai pour répondre au report est dépassé : votre colis reste sur le trajet.';

  @override
  String get tripRescheduleCurrentLabel => 'Actuellement';

  @override
  String get tripRescheduleSectionDeparture => 'Nouveau départ';

  @override
  String get tripRescheduleSectionArrival => 'Arrivée';

  @override
  String get tripRescheduleSectionHandover => 'Remise des colis';

  @override
  String get tripRescheduleSectionMessage => 'Message aux expéditeurs';

  @override
  String get tripRescheduleDateShort => 'Jour';

  @override
  String get tripRescheduleTimeShort => 'Heure';

  @override
  String get tripRescheduleHandoverShort => 'Au plus tard le';

  @override
  String get tripRescheduleChoose => 'Choisir';

  @override
  String get tripRescheduleOptional => 'Facultatif';

  @override
  String get tripRescheduleHandoverHint =>
      'Les expéditeurs vous remettent leur colis au plus tard ce jour-là. Elle suit la nouvelle date de départ.';

  @override
  String tripRescheduleRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encore $count reports possibles pour ce trajet.',
      one: 'Dernier report possible pour ce trajet.',
    );
    return '$_temp0';
  }

  @override
  String get tripRescheduleParcelOnTheWayMessage =>
      'Un colis est déjà en route, arrivé ou livré : le trajet ne peut plus être reporté.';

  @override
  String get tripRescheduleLimitReachedMessage =>
      'Déjà reporté 2 fois : annulez et publiez un nouveau trajet';

  @override
  String get profilePublicLastSeenToday => 'Actif aujourd\'hui';

  @override
  String get profilePublicLastSeenYesterday => 'Actif hier';

  @override
  String profilePublicLastSeenDaysAgo(int days) {
    return 'Actif il y a $days jours';
  }

  @override
  String get profilePublicLastSeenLongAgo => 'Actif il y a plus d\'un mois';

  @override
  String get profilePublicStatResponseLabel => 'Réponse';

  @override
  String get profilePublicResponseUnderHour => '< 1 h';

  @override
  String profilePublicResponseHours(int hours) {
    return '$hours h';
  }

  @override
  String profilePublicResponseDays(int days) {
    return '$days j';
  }

  @override
  String get privacyShowLastSeenLabel => 'Afficher ma dernière connexion';

  @override
  String get privacyShowLastSeenSubtitle =>
      'Les personnes avec qui vous discutez voient si vous êtes en ligne et depuis quand vous êtes parti. Votre profil public reste au jour près.';

  @override
  String receptionsPromptTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis vous attendent',
      one: 'Un colis vous attend',
    );
    return '$_temp0';
  }

  @override
  String receptionsPromptFromSender(String name) {
    return '$name vous envoie un colis';
  }

  @override
  String get receptionsPromptSubtitle => 'Confirmez qu\'il est bien pour vous.';

  @override
  String get receptionsSectionTitle => 'Colis à recevoir';

  @override
  String receptionsRowFrom(String name) {
    return 'De $name';
  }

  @override
  String get receptionsPendingChip => 'À confirmer';

  @override
  String receptionsRowStep(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'ACCEPTED': 'Bientôt récupéré',
      'HANDED_OVER': 'En route',
      'IN_TRANSIT': 'En route',
      'ARRIVED': 'Arrivé',
      'COMPLETED': 'Remis',
      'other': 'En cours',
    });
    return '$_temp0';
  }

  @override
  String get receptionDetailTitle => 'Colis à recevoir';

  @override
  String receptionPendingHeadline(String name) {
    return '$name vous envoie un colis';
  }

  @override
  String get receptionPendingHeadlineAnonymous => 'Un colis vous est envoyé';

  @override
  String receptionDepartureOn(String date) {
    return 'Départ le $date';
  }

  @override
  String receptionRecipientName(String name) {
    return 'Destinataire indiqué : $name';
  }

  @override
  String get receptionPendingQuestion => 'Ce colis est-il pour vous ?';

  @override
  String get receptionPendingExplanation =>
      'Confirmez pour suivre le colis dans Yadony et recevoir votre code de retrait. L\'expéditeur sera prévenu.';

  @override
  String get receptionConfirmButton => 'Oui, c\'est pour moi';

  @override
  String get receptionDeclineButton => 'Ce n\'est pas pour moi';

  @override
  String get receptionDeclineDialogTitle => 'Ce colis n\'est pas pour vous ?';

  @override
  String get receptionDeclinedSnackbar =>
      'C\'est noté, ce colis a été retiré de votre liste.';

  @override
  String get receptionWithdrawButton => 'Me retirer de ce colis';

  @override
  String get receptionWithdrawDialogTitle => 'Vous retirer de ce colis ?';

  @override
  String get receptionWithdrawConfirm => 'Me retirer';

  @override
  String get receptionWithdrawnSnackbar =>
      'C’est noté, l’expéditeur et le voyageur sont prévenus.';

  @override
  String get receptionConfirmedSnackbar => 'C\'est noté, vous suivez ce colis.';

  @override
  String receptionStepHeadline(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'ACCEPTED': 'Le voyageur va récupérer le colis',
      'HANDED_OVER': 'En route',
      'IN_TRANSIT': 'En route',
      'ARRIVED': 'Arrivé à destination',
      'COMPLETED': 'Remis',
      'other': 'En cours',
    });
    return '$_temp0';
  }

  @override
  String receptionStepArrivedIn(String city) {
    return 'Arrivé à $city';
  }

  @override
  String get receptionDetailsTitle => 'Détails';

  @override
  String get receptionTimelineHandedOver => 'Colis confié au voyageur';

  @override
  String get receptionTimelineInTransit => 'Voyage en cours';

  @override
  String get receptionTimelineArrived => 'Arrivé à destination';

  @override
  String get receptionTimelineDelivered => 'Remis au destinataire';

  @override
  String get receptionStepDoneSemantics => 'fait';

  @override
  String get receptionStepCurrentSemantics => 'en cours';

  @override
  String get receptionStepTodoSemantics => 'à venir';

  @override
  String get receptionSeeTravelerProfile => 'Voir son profil';

  @override
  String receptionViewTravelerProfile(String name) {
    return 'Voir le profil de $name';
  }

  @override
  String get receptionTravelerLabel => 'Voyageur';

  @override
  String get receptionDepartureLabel => 'Départ';

  @override
  String get receptionArrivalLabel => 'Arrivée';

  @override
  String get receptionTrackingNumberLabel => 'Numéro de suivi';

  @override
  String get receptionWeightLabel => 'Poids';

  @override
  String get receptionInstructionsTitle => 'Instructions de retrait';

  @override
  String get receptionDetailCodeTitle => 'Votre code de retrait';

  @override
  String receptionCodeSemantics(String code) {
    return 'Code de retrait : $code';
  }

  @override
  String get receptionCodeExplanation =>
      'Code secret : donnez-le au voyageur seulement au moment de la remise du colis, pas avant.';

  @override
  String get receptionCodePending =>
      'Votre code de retrait apparaîtra ici dès que le voyageur aura pris en charge le colis.';

  @override
  String receptionCashDueTitle(String amount) {
    return '$amount à remettre en espèces';
  }

  @override
  String get receptionCashDueBody =>
      'Vérifiez le colis, remettez l\'argent au voyageur, puis donnez votre code.';

  @override
  String get receptionViewTracking => 'Voir le suivi';

  @override
  String get receptionNotFoundTitle => 'Ce colis n\'est plus disponible';

  @override
  String get receptionNotFoundDescription =>
      'Il a peut-être été annulé ou retiré de votre liste.';

  @override
  String get receptionNotFoundAction => 'Retour au suivi';

  @override
  String get receptionErrorTitle => 'Impossible de charger ce colis';

  @override
  String get receptionErrorDescription =>
      'Vérifiez votre connexion puis réessayez.';

  @override
  String recipientAppConfirmed(String name) {
    return '$name suit le colis dans Yadony';
  }

  @override
  String get recipientAppDeclined => 'Ce destinataire a refusé le colis.';

  @override
  String get recipientAppConfirmedAnonymous =>
      'Le destinataire suit le colis dans Yadony';

  @override
  String get recipientChangeTitle => 'Modifier le destinataire';

  @override
  String get recipientChangeOptionSubtitle =>
      'Nom ou numéro, jusqu\'à la remise';

  @override
  String get recipientChangePickFromBook => 'Choisir dans mon carnet';

  @override
  String get recipientChangePhoneWarning =>
      'Le code de retrait et le lien de suivi seront renouvelés. L\'ancien destinataire n\'y aura plus accès.';

  @override
  String get recipientChangeSuccess =>
      'Destinataire modifié. Envoyez-lui le nouveau lien de suivi.';

  @override
  String get recipientChangeNameUpdated => 'Nom du destinataire modifié.';

  @override
  String get recipientChangeConflict =>
      'Le colis a déjà été remis, le destinataire ne peut plus changer.';

  @override
  String get recipientChangeEditTooltip => 'Modifier le destinataire';

  @override
  String get travelerContactWhatsApp => 'WhatsApp';

  @override
  String get travelerContactSms => 'SMS';

  @override
  String get travelerContactCall => 'Appeler';

  @override
  String get travelerContactCardTitle => 'Contacter le destinataire';

  @override
  String get travelerContactAvailableAfterPickup =>
      'Le contact du destinataire sera disponible après la récupération du colis.';

  @override
  String get travelerContactMessageCopied =>
      'Message copié. Collez-le dans votre messagerie.';

  @override
  String travelerContactIntro(String traveler) {
    return 'je suis $traveler, voyageur Yadony.';
  }

  @override
  String get travelerContactIntroAnonymous => 'je suis votre voyageur Yadony.';

  @override
  String travelerContactParcelFrom(String sender) {
    return 'Votre colis envoyé par $sender';
  }

  @override
  String get travelerContactParcel => 'Votre colis';

  @override
  String travelerContactArrived(String parcel, String city) {
    return '$parcel est arrivé à $city.';
  }

  @override
  String travelerContactOnTheWay(String parcel, String city) {
    return '$parcel est en route vers $city. Je vous recontacte à mon arrivée.';
  }

  @override
  String travelerContactPickup(String instructions) {
    return 'Retrait : $instructions.';
  }

  @override
  String get travelerContactCodeReminder =>
      'Pensez à votre code de retrait à 6 chiffres.';

  @override
  String get travelerContactCityFallback => 'sa destination';

  @override
  String get notifyRecipientsTitle => 'Prévenir les destinataires';

  @override
  String get notifyRecipientsSubtitle =>
      'Le message est déjà rédigé, vous pouvez le modifier avant de l\'envoyer.';

  @override
  String notifyRecipientsButton(int count) {
    return 'Prévenir les destinataires ($count)';
  }

  @override
  String get notifyRecipientsInAppChip => 'Dans Yadony';

  @override
  String get notifyRecipientsNotifiedInApp => 'Notifié dans l\'app';

  @override
  String get notifyRecipientsNoPhone => 'Numéro indisponible';

  @override
  String get notifyRecipientsFallbackName => 'Destinataire';

  @override
  String get travelerContactInAppMessage => 'Message';

  @override
  String get receptionMessageTraveler => 'Écrire au voyageur';

  @override
  String get recipientPhoneHiddenLabel => 'Masqué par le destinataire';

  @override
  String get travelerContactInAppOnlyNotice =>
      'Le destinataire préfère être contacté via Yadony : écrivez-lui dans la messagerie de l\'app.';

  @override
  String get recipientConversationOpenError =>
      'Impossible d\'ouvrir la conversation pour le moment. Réessayez plus tard.';

  @override
  String get chatLinkedParcelLabel => 'Colis à recevoir';

  @override
  String get conversationKindRecipientFallback => 'Destinataire';

  @override
  String get conversationKindTravelerFallback => 'Voyageur';

  @override
  String get recipientInviteAction => 'Ajouter un destinataire Yadony';

  @override
  String get recipientInviteActionSubtitle =>
      'Retrouvez-le par son numéro, son e-mail ou son identifiant : ses colis lui seront rattachés.';

  @override
  String get recipientInviteSheetIntro =>
      'Il recevra une demande dans Yadony. S\'il accepte, vos colis lui seront rattachés directement, sans confirmation.';

  @override
  String get recipientInviteChannelPhone => 'Numéro';

  @override
  String get recipientInviteChannelEmail => 'E-mail';

  @override
  String get recipientInvitePhoneLabel => 'Numéro de téléphone';

  @override
  String get recipientInvitePhoneHint => 'ex. +221 77 123 45 67';

  @override
  String get recipientInviteEmailLabel => 'Adresse e-mail';

  @override
  String get recipientInviteEmailHint => 'ex. awa@exemple.com';

  @override
  String get recipientInvitePhoneInvalid =>
      'Saisissez le numéro avec l\'indicatif du pays (ex. +221).';

  @override
  String get recipientInviteEmailInvalid => 'Adresse e-mail invalide.';

  @override
  String get recipientInviteSubmit => 'Envoyer l\'invitation';

  @override
  String get recipientInviteSent =>
      'Invitation envoyée. Si cette personne a Yadony, elle pourra accepter.';

  @override
  String get recipientInviteQuota =>
      'Vous avez envoyé beaucoup d\'invitations aujourd\'hui. Réessayez demain.';

  @override
  String get recipientLinkedOnYadonyChip => 'Dans Yadony';

  @override
  String get recipientSentInvitationsTitle => 'Invitations envoyées';

  @override
  String get recipientSentInvitationPending => 'Invitation envoyée';

  @override
  String get recipientSentInvitationCancelTitle => 'Annuler l\'invitation ?';

  @override
  String get recipientSentInvitationCancelMessage =>
      'Ses colis ne lui seront plus rattachés directement.';

  @override
  String get recipientSentInvitationCancelAction => 'Annuler l\'invitation';

  @override
  String get recipientInvitationsTitle => 'Demandes d\'expéditeurs';

  @override
  String get recipientInvitationsPendingSection => 'Demandes reçues';

  @override
  String get recipientInvitationsAuthorizedSection => 'Expéditeurs autorisés';

  @override
  String recipientInvitationRequestTitle(String name) {
    return '$name veut vous ajouter à ses destinataires';
  }

  @override
  String recipientInvitationConsent(String name) {
    return '$name verra votre nom et votre numéro, et ses colis vous seront rattachés directement.';
  }

  @override
  String get recipientInvitationAccept => 'Accepter';

  @override
  String get recipientInvitationDecline => 'Refuser';

  @override
  String get recipientInvitationAuthorizedSubtitle =>
      'Ses colis vous sont rattachés directement.';

  @override
  String get recipientInvitationRemove => 'Retirer';

  @override
  String recipientInvitationRemoveTitle(String name) {
    return 'Retirer $name ?';
  }

  @override
  String get recipientInvitationRemoveMessage =>
      'Ses prochains colis vous demanderont à nouveau de confirmer qu\'ils sont pour vous.';

  @override
  String get recipientInvitationsEmptyTitle => 'Aucune demande';

  @override
  String get recipientInvitationsEmptyDescription =>
      'Quand un expéditeur voudra vous ajouter à ses destinataires, sa demande apparaîtra ici.';

  @override
  String get recipientInvitationPhoneRequiredTitle => 'Ajoutez votre numéro';

  @override
  String get recipientInvitationPhoneRequiredMessage =>
      'Pour accepter, votre compte doit avoir un numéro de téléphone : c\'est lui qui relie les colis à vous.';

  @override
  String get recipientInvitationPhoneRequiredAction => 'Ajouter un numéro';

  @override
  String recipientInvitationAcceptedMessage(String name) {
    return '$name peut maintenant vous rattacher ses colis.';
  }

  @override
  String recipientInvitationsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes d\'expéditeurs',
      one: '1 demande d\'expéditeur',
    );
    return '$_temp0';
  }

  @override
  String get recipientInvitationsBannerSubtitle =>
      'Acceptez pour suivre leurs colis sans rien confirmer.';

  @override
  String get privacyRecipientInvitationsSubtitle =>
      'Qui peut vous rattacher ses colis';

  @override
  String get bidCreateRecipientPhoneInvalidError =>
      'Numéro invalide : ajoutez l\'indicatif du pays (ex. +221 77 123 45 67).';

  @override
  String get recipientSectionLinkedOnYadony =>
      'Dans Yadony : il suivra le colis dans l\'app.';

  @override
  String get recipientSectionBook => 'Mon carnet';

  @override
  String get recipientSectionYadonyAccount => 'Compte Yadony';

  @override
  String get recipientInviteNameLabel => 'Nom (facultatif)';

  @override
  String get recipientInviteNameHint => 'Ex. Awa Diallo';

  @override
  String get recipientInviteNameTooLong => '100 caractères au maximum.';

  @override
  String get recipientInviteChannelUsername => 'Identifiant';

  @override
  String get recipientInviteUsernameLabel => 'Identifiant Yadony';

  @override
  String get recipientInviteUsernameHelper =>
      'Il le trouve dans son profil, sous son nom.';

  @override
  String recipientInviteUsernameFound(String initial) {
    return 'Compte trouvé, prénom commençant par $initial';
  }

  @override
  String get recipientInviteUsernameFoundNoInitial => 'Compte trouvé';

  @override
  String get recipientInviteUsernameUnsupported =>
      'La recherche par identifiant n\'est pas encore disponible.';

  @override
  String get recipientInviteUsernameNotFound =>
      'Cet utilisateur n\'existe pas. Vérifiez l\'identifiant.';

  @override
  String get recipientInviteUsernameAddByPhone => 'L\'ajouter avec son numéro';

  @override
  String get recipientInviteUsernameSelf => 'C\'est votre identifiant.';

  @override
  String get recipientInviteUsernameQuota =>
      'Trop de recherches. Réessayez dans une heure.';

  @override
  String get negotiationViewNegotiationCta => 'Voir la négociation';

  @override
  String negotiationOpenPartnerProfileSemantics(String name) {
    return 'Voir le profil de $name';
  }

  @override
  String get negotiationCommissionSettledTitle => 'Ce colis est à vous !';

  @override
  String get negotiationCommissionSettledSubtitle =>
      'Les frais de service Yadony sont réglés et l\'accord est scellé. Retrouvez l\'envoi et les prochaines étapes dans la négociation.';

  @override
  String get bidAcceptedSuccessTitle => 'Demande acceptée !';

  @override
  String get bidAcceptedSuccessSubtitle =>
      'Le colis est réservé sur votre trajet. Ouvrez la demande pour voir son détail et les prochaines étapes avec l\'expéditeur.';

  @override
  String get bidAcceptedSuccessCta => 'Voir la demande';

  @override
  String get receptionSenderLabel => 'Expéditeur';

  @override
  String receptionViewSenderProfile(String name) {
    return 'Voir le profil de $name';
  }

  @override
  String get chatCopyMessageAction => 'Copier le message';

  @override
  String get requestSenderViewProfileButton => 'Voir le profil';

  @override
  String get callNotificationTitle => 'Appel Yadony en cours';

  @override
  String get callStatusConnecting => 'Connexion…';

  @override
  String bidCreateGridSuggestionTitle(String item, String price) {
    return 'Ce voyageur facture « $item » à l\'article ($price)';
  }

  @override
  String get bidCreateGridSuggestionBody =>
      'Si votre colis en contient, ajoutez-le et retirez son poids des kilos déclarés. Sinon, à la remise, le voyageur pourra refuser le colis.';

  @override
  String bidCreateGridSuggestionAdd(String item) {
    return 'Ajouter « $item »';
  }

  @override
  String get bidCreateGridSuggestionDismiss => 'Mon colis n\'en contient pas';

  @override
  String bidCreateGridSuggestionPendingHint(String item) {
    return 'Indiquez si votre colis contient « $item ».';
  }

  @override
  String get bidCreateHandoverCheckNotice =>
      'À la remise, le voyageur vérifie le colis. S\'il ne correspond pas à votre déclaration, il peut le refuser : vous êtes alors remboursé.';

  @override
  String get callStatusRinging => 'Ça sonne…';

  @override
  String get callMinimize => 'Réduire l\'appel';

  @override
  String get callBannerTitle => 'Appel en cours';

  @override
  String get callBannerReturn => 'Revenir';

  @override
  String get callBannerReturnHint =>
      'Appel en cours, toucher pour revenir à l\'appel';

  @override
  String get callStatusEnded => 'Appel terminé';

  @override
  String get callStatusRejected => 'Appel refusé';

  @override
  String get callStatusMissed => 'Pas de réponse';

  @override
  String get callStatusFailed => 'L\'appel n\'a pas pu aboutir';

  @override
  String get callMute => 'Couper le micro';

  @override
  String get callUnmute => 'Réactiver le micro';

  @override
  String get callSpeaker => 'Haut-parleur';

  @override
  String get callHangUp => 'Raccrocher';

  @override
  String get callMicrophoneDenied =>
      'Autorisez le micro dans les réglages pour appeler.';

  @override
  String get callOpenSettings => 'Ouvrir les réglages';

  @override
  String get chatCallInApp => 'Appel Yadony';

  @override
  String get chatCallInAppSubtitle => 'Gratuit, sans montrer votre numéro';

  @override
  String get chatCallByPhone => 'Appel téléphone';

  @override
  String get chatCallByPhoneSubtitle => 'Avec votre forfait';

  @override
  String chatCallChooserTitle(String name) {
    return 'Appeler $name';
  }

  @override
  String get trackingTimelineOpenParcel => 'Voir le colis';

  @override
  String get receptionShowQrTitle => 'Montrer le QR du colis';

  @override
  String get receptionShowQrExplanation =>
      'Le voyageur scanne ce QR puis saisit votre code de retrait.';

  @override
  String receptionStepCounter(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String chatBlockedContactTerm(String term) {
    return 'Votre message semble contenir des coordonnées (« $term »). Pour votre sécurité, gardez les échanges et le paiement sur Yadony.';
  }

  @override
  String get recipientSentInvitationsHelp =>
      'La personne recevra l\'invitation dans Yadony si elle a un compte. Sinon, invitez-la à installer l\'app.';

  @override
  String get recipientSentInvitationShareAction => 'Partager le lien de l\'app';

  @override
  String get recipientSentInvitationShareMessage =>
      'Je vous ai invité(e) sur Yadony pour suivre les colis que je vous envoie. Installez l\'app ici : https://yadony.com';

  @override
  String get trackingStepPhotoOpen => 'Agrandir la photo';

  @override
  String get intentSender => 'Envoyer des colis';

  @override
  String get intentSenderHint => 'Je cherche un voyageur pour mon colis';

  @override
  String get intentTraveler => 'Je voyage et j\'ai de la place';

  @override
  String get intentTravelerHint => 'Je rentabilise mes kilos disponibles';

  @override
  String get intentBoth => 'Les deux';

  @override
  String get intentBothHint => 'J\'envoie et je voyage';

  @override
  String get intentDestinationTitle =>
      'Votre destination principale (facultatif)';

  @override
  String get intentDestinationHint =>
      'Pour personnaliser votre accueil. Vous pouvez envoyer et voyager vers tous les pays desservis.';

  @override
  String get intentDestinationOther => 'Autre';

  @override
  String get intentOtherCountrySheetTitle => 'Choisissez votre pays';

  @override
  String get intentOtherCountryNotListed => 'Mon pays n\'est pas dans la liste';

  @override
  String get intentContinue => 'Continuer';

  @override
  String get intentSaveError =>
      'Impossible d\'enregistrer votre choix pour l\'instant.';

  @override
  String get intentSheetTitle => 'Que faites-vous sur Yadony ?';

  @override
  String get intentSaved => 'C\'est noté';

  @override
  String get settingsIntentLabel => 'Ce que je fais sur Yadony';

  @override
  String get settingsIntentSubtitle => 'Choisit aussi l\'écran d\'accueil.';

  @override
  String get firstStepsVerified => 'Identité vérifiée';

  @override
  String firstStepsSenderTripsTitle(int count, String country) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs partent vers $country dans les 15 jours',
      one: '1 voyageur part vers $country dans les 15 jours',
    );
    return '$_temp0';
  }

  @override
  String get firstStepsSenderTripsCta => 'Voir les trajets';

  @override
  String get firstStepsSenderPublishLink => 'Publier ma demande de colis';

  @override
  String firstStepsSenderNoTripsTitle(String country) {
    return 'Aucun voyageur vers $country pour l\'instant';
  }

  @override
  String get firstStepsSenderNoTripsSubtitle =>
      'Créez une alerte, on vous prévient dès qu\'un voyageur part.';

  @override
  String get firstStepsSenderAlertCta => 'Me prévenir dès qu\'un voyageur part';

  @override
  String firstStepsTravelerPackagesTitle(int count, String country) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis attendent un voyageur vers $country',
      one: '1 colis attend un voyageur vers $country',
    );
    return '$_temp0';
  }

  @override
  String get firstStepsTravelerNoPackagesTitle =>
      'Publiez votre trajet, les expéditeurs de votre ligne seront prévenus';

  @override
  String get firstStepsTravelerCta => 'Publier mon trajet';

  @override
  String get firstStepsBothTravelLink =>
      'Vous voyagez aussi ? Publiez votre trajet';

  @override
  String get firstStepsYourDestination => 'votre destination';

  @override
  String firstStepsTripLine(String from, String to) {
    return '$from vers $to';
  }

  @override
  String firstStepsKgAvailable(String kg) {
    return '$kg kg disponibles';
  }

  @override
  String firstStepsPackageWeight(String kg) {
    return '$kg kg';
  }

  @override
  String firstActionCardSenderTrips(String country) {
    return 'Des voyageurs partent vers $country';
  }

  @override
  String get firstActionCardSenderNone =>
      'Soyez prévenu dès qu\'un voyageur part';

  @override
  String firstActionCardTravelerPackages(String country) {
    return 'Des colis attendent un voyageur vers $country';
  }

  @override
  String get firstActionCardTravelerNone => 'Publiez votre premier trajet';

  @override
  String get firstActionCardUnknown =>
      'Votre identité est vérifiée : passez à l\'action';

  @override
  String get firstActionCardCta => 'Voir';

  @override
  String get tripPublishSuccessPayoutsCta => 'Configurer mes paiements';

  @override
  String get tripPublishSuccessShareHint => 'Faire connaître le trajet';

  @override
  String get tripPublishSuccessPayoutsHint => 'Recevoir l\'argent par carte';

  @override
  String get successScreenNextTitle => 'Et maintenant ?';

  @override
  String messagesNegotiationsShortcutOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count discussions en cours',
      one: '1 discussion en cours',
    );
    return '$_temp0';
  }

  @override
  String messagesNegotiationsShortcutAwaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offres attendent votre réponse',
      one: 'Une offre attend votre réponse',
    );
    return '$_temp0';
  }

  @override
  String get callLockScreenTitle => 'Ne manquez aucun appel';

  @override
  String get callLockScreenBodyFullScreen =>
      'Pour voir un appel Yadony quand votre téléphone est verrouillé, autorisez Yadony à afficher les appels en plein écran.';

  @override
  String get callLockScreenBodyManufacturer =>
      'Sur votre téléphone, les appels Yadony peuvent rester invisibles écran verrouillé. Dans les réglages de Yadony, ouvrez Autorisations › Autres autorisations et activez « Afficher sur l\'écran de verrouillage » et « Afficher des fenêtres pop-up en arrière-plan ».';

  @override
  String get callLockScreenOpenSettings => 'Ouvrir les réglages';

  @override
  String get callLockScreenLater => 'Plus tard';

  @override
  String get callLockScreenSettingsLabel => 'Appels sur l\'écran verrouillé';

  @override
  String get callLockScreenSettingsAllowed =>
      'Les appels Yadony s’affichent même téléphone verrouillé.';

  @override
  String get notificationSettingsSectionCalls => 'Appels';

  @override
  String get scanConfirmCodeIncomplete =>
      'Le code de retrait contient 6 chiffres.';

  @override
  String get suiviTrackingNumberTitle => 'Numéro de suivi du colis';

  @override
  String suiviTrackingNumberBody(String parcel) {
    return 'Demandez à l\'expéditeur le numéro de suivi du colis $parcel : lui seul le connaît. Il prouve que vous récupérez le bon colis, avant la photo.';
  }

  @override
  String get suiviTrackingNumberLabel => 'Numéro de suivi';

  @override
  String get suiviTrackingNumberContinue => 'Continuer vers la photo';

  @override
  String get suiviTrackingNumberRequired => 'Saisissez le numéro de suivi.';

  @override
  String get suiviTrackingNumberWrong =>
      'Ce numéro ne correspond pas à ce colis. Vérifiez-le avec l\'expéditeur.';

  @override
  String get errorTrackingNumberMismatchTitle => 'Numéro de suivi incorrect';

  @override
  String get errorTrackingNumberMismatchMessage =>
      'Ce numéro ne correspond pas à ce colis. Demandez-le à l\'expéditeur.';

  @override
  String get errorTrackingNumberRequiredTitle => 'Numéro de suivi requis';

  @override
  String get errorTrackingNumberRequiredMessage =>
      'Saisissez le numéro de suivi donné par l\'expéditeur pour valider la remise.';

  @override
  String get listingTripFullMessage =>
      'Ce trajet est complet pour l\'instant : vous pouvez quand même faire une demande, le voyageur peut augmenter sa capacité.';

  @override
  String get tripSpaceAlertNotifyButton =>
      'Me prévenir si de la place se libère';

  @override
  String get tripSpaceAlertSubscribedMessage =>
      'On vous préviendra dès qu\'une place se libère.';

  @override
  String get tripSpaceAlertCancelButton => 'Ne plus me prévenir';

  @override
  String get tripSpaceAlertSubscribedSnack =>
      'C\'est noté : vous recevrez une notification si de la place se libère.';

  @override
  String get tripSpaceAlertSpaceAvailable =>
      'De la place vient de se libérer : rouvrez le trajet pour faire votre demande.';

  @override
  String get tripSpaceAlertError =>
      'Impossible d\'enregistrer l\'alerte pour le moment. Réessayez.';

  @override
  String get reportSentTitle => 'Signalement envoyé';

  @override
  String get addressCopiedMessage => 'Adresse copiée';

  @override
  String get parcelLocationsCurrentStep => 'Étape en cours';

  @override
  String get parcelLocationsHandedOver => 'Remis';

  @override
  String get parcelLocationsDelivered => 'Livré';

  @override
  String get parcelLocationsOnArrival => 'À l\'arrivée';

  @override
  String get bidDetailSectionPickup => 'Récupération à l\'arrivée';

  @override
  String payoutContactEmailLabel(String email) {
    return 'E-mail de contact : $email';
  }

  @override
  String walletShortfallTopupInCurrency(String currency) {
    return 'Recharger en $currency';
  }

  @override
  String walletShortfallPayWithCurrency(String currency) {
    return 'Payer avec mon solde $currency';
  }

  @override
  String walletShortfallAlternativeApprox(String amount) {
    return '≈ $amount au taux du jour';
  }

  @override
  String get walletShortfallRateDisclaimer =>
      'Conversion au taux du jour appliqué par Yadony, à titre indicatif. Yadony n\'est pas responsable d\'un écart avec le taux réel au moment du paiement.';

  @override
  String get walletTopupCustomAmountChip => 'Autre montant';

  @override
  String get negotiationsActionRequired => 'Action requise';

  @override
  String get receptionRateTitle => 'Noter le voyageur';

  @override
  String receptionRateIntro(String name) {
    return 'Le colis est livré. Comment s\'est passé le transport avec $name ?';
  }

  @override
  String get receptionRateIntroNoName =>
      'Le colis est livré. Comment s\'est passé le transport ?';

  @override
  String get receptionRatedTitle => 'Vous avez noté le voyageur';

  @override
  String receptionRatedStarsSemantics(int stars) {
    return '$stars étoiles sur 5';
  }

  @override
  String get receptionAlreadyRatedSnackbar =>
      'Vous aviez déjà noté le voyageur pour ce colis.';

  @override
  String get errorReceptionRatingNotAllowedTitle => 'Pas encore possible';

  @override
  String get errorReceptionRatingNotAllowedMessage =>
      'Vous pourrez noter le voyageur une fois le colis livré.';

  @override
  String get errorReceptionNotRecipientTitle => 'Action impossible';

  @override
  String get errorReceptionNotRecipientMessage =>
      'Seul le destinataire confirmé de ce colis peut noter le voyageur.';

  @override
  String get recipientDeclinedTravelerTitle => 'Destinataire à redésigner';

  @override
  String get recipientDeclinedTravelerBody =>
      'Le destinataire a refusé le colis. L\'expéditeur est prévenu.';

  @override
  String get recipientReplacementRequestButton =>
      'Demander un autre destinataire';

  @override
  String get recipientReplacementSentButton => 'Demande envoyée';

  @override
  String recipientReplacementNextAt(String time) {
    return 'Nouvelle demande possible à $time';
  }

  @override
  String recipientReplacementNextOn(String date, String time) {
    return 'Nouvelle demande possible le $date à $time';
  }

  @override
  String get recipientReplacementNextLater =>
      'Nouvelle demande possible dans 12 h';

  @override
  String get recipientReplacementConfirmTitle =>
      'Demander un autre destinataire ?';

  @override
  String get recipientReplacementConfirmBody =>
      'L\'expéditeur recevra une notification lui demandant de désigner un autre destinataire. Vous pourrez renouveler la demande 12 h plus tard.';

  @override
  String get recipientReplacementConfirmSend => 'Envoyer la demande';

  @override
  String get recipientReplacementSentSnackbar =>
      'Demande envoyée à l\'expéditeur.';

  @override
  String get recipientReplacementTooSoonSnackbar =>
      'Vous avez déjà prévenu l\'expéditeur. Nouvelle demande possible 12 h après la précédente.';

  @override
  String get recipientReplacementConflictSnackbar =>
      'Le destinataire a déjà changé ou le colis n\'est plus en cours. Le détail est mis à jour.';

  @override
  String get recipientDeclinedSenderTitle => 'Destinataire à remplacer';

  @override
  String get recipientDeclinedSenderBody =>
      'Désignez un autre destinataire : il pourra suivre le colis et recevoir le code de retrait.';

  @override
  String get recipientDeclinedSenderButton => 'Désigner un autre destinataire';

  @override
  String get recipientReplacementRequestedSender =>
      'Le voyageur vous demande d\'en désigner un autre.';

  @override
  String get receptionLeaveWarning =>
      'Vous ne pourrez plus voir ce colis ni son code de retrait. Confirmer ?';

  @override
  String get receptionDeclineSheetNote =>
      'L\'expéditeur sera invité à vérifier le numéro du destinataire.';

  @override
  String get receptionWithdrawSheetNote =>
      'L\'expéditeur et le voyageur seront prévenus.';

  @override
  String deliveryLockedUntilDeparture(String date, String time) {
    return 'Disponible après le départ du trajet (le $date à $time)';
  }

  @override
  String deliveryLockedUntilDepartureDay(String date) {
    return 'Disponible après le départ du trajet (le $date)';
  }

  @override
  String get chatReplyAction => 'Répondre';

  @override
  String chatReplyingTo(String name) {
    return 'Réponse à $name';
  }

  @override
  String get chatReplyingToSelf => 'Réponse à votre message';

  @override
  String get chatReplyCancelSemantics => 'Annuler la réponse';

  @override
  String get chatQuoteYou => 'Vous';

  @override
  String get chatQuotePhoto => 'Photo';

  @override
  String get chatQuoteLocation => 'Position';

  @override
  String get chatQuoteUnavailable => 'Message indisponible';

  @override
  String get chatQuoteLoading => 'Chargement…';

  @override
  String get chatQuoteShowSemantics => 'Afficher le message cité';

  @override
  String get chatMuteNotifications => 'Mettre en sourdine';

  @override
  String get chatUnmuteNotifications => 'Réactiver les notifications';

  @override
  String get chatNotificationsMutedSnackbar =>
      'Notifications coupées pour cette conversation';

  @override
  String get chatNotificationsUnmutedSnackbar => 'Notifications réactivées';

  @override
  String get conversationMuteAction => 'Sourdine';

  @override
  String get conversationUnmuteAction => 'Réactiver';

  @override
  String get conversationNotificationsMutedSemantics => 'Notifications coupées';

  @override
  String get negotiationFilterArchivedLabel => 'Archivées';

  @override
  String get negotiationArchiveAction => 'Archiver';

  @override
  String get negotiationUnarchiveAction => 'Désarchiver';

  @override
  String get negotiationArchivedSnackbar => 'Discussion archivée';

  @override
  String get negotiationUnarchivedSnackbar => 'Discussion désarchivée';

  @override
  String get negotiationDeletedSnackbar => 'Discussion supprimée';

  @override
  String get negotiationDeleteConfirmTitle => 'Supprimer la discussion ?';

  @override
  String get negotiationDeleteConfirmMessage =>
      'Cette discussion disparaîtra de votre liste. L\'autre participant la conserve.';

  @override
  String get negotiationStillOpenSnackbar => 'Discussion encore en cours';

  @override
  String get negotiationArchiveUnavailableSnackbar =>
      'Cette action n\'est pas encore disponible. Réessayez plus tard.';

  @override
  String get negotiationEmptyArchivedFilter =>
      'Les discussions que vous archivez apparaîtront ici.';

  @override
  String get homePublishButtonSemantics =>
      'Publier : envoyer un colis ou publier un trajet';

  @override
  String get homePublishButtonTooltip => 'Publier';

  @override
  String get homePublishSheetTitle => 'Que voulez-vous publier ?';

  @override
  String get homePublishSendParcel => 'Envoyer un colis';

  @override
  String get homePublishSendParcelSubtitle =>
      'Trouvez un voyageur pour votre colis';

  @override
  String get homePublishTrip => 'Publier un trajet';

  @override
  String get homeEmptyPublishRequest => 'Publier ma demande';

  @override
  String get homeEmptyPublishRequestHint =>
      'Les voyageurs la voient et vous proposent leur trajet.';

  @override
  String get homeEmptyPublishTrip => 'Publier mon trajet';

  @override
  String get homeEmptyPublishTripHint =>
      'Les expéditeurs le voient et vous envoient leurs colis.';

  @override
  String get listingPreviewNextTitle => 'Ensuite';

  @override
  String get listingPreviewNextVisible =>
      'Votre trajet n\'est visible qu\'après avoir touché Publier.';

  @override
  String get listingPreviewNextNotified =>
      'Vous êtes prévenu quand un expéditeur vous fait une demande.';

  @override
  String get listingPreviewNextChoose =>
      'Vous choisissez les colis que vous acceptez.';

  @override
  String get listingPreviewNextEdit =>
      'Vous pouvez modifier ou annuler votre trajet ensuite.';

  @override
  String get homePublishTripSubtitle => 'Proposez vos kilos disponibles';

  @override
  String get chatAttachPhotoTooltip => 'Envoyer une photo';

  @override
  String get chatPhotoLockedTitle => 'Photos disponibles après le paiement';

  @override
  String get chatPhotoLockedMessage =>
      'Les photos seront disponibles une fois la demande acceptée et payée.';

  @override
  String get chatPhotoLockedSemantics =>
      'Envoi de photos indisponible pour le moment';

  @override
  String get chatPhotoPreviewTitle => 'Aperçu de la photo';

  @override
  String get chatPhotoSending => 'Envoi…';

  @override
  String get chatPhotoNotSent => 'Non envoyée';

  @override
  String get chatPhotoExpired => 'Photo expirée';

  @override
  String get chatPhotoTapToRetry => 'Touchez pour réessayer';

  @override
  String get chatPhotoOpenSemantics => 'Ouvrir la photo';

  @override
  String get chatPhotoNotAllowed =>
      'L\'envoi de photos n\'est plus possible dans cette conversation.';

  @override
  String get chatPhotoRateLimited =>
      'Vous avez envoyé beaucoup de photos. Réessayez dans quelques minutes.';

  @override
  String get chatPhotoSendFailed => 'La photo n\'a pas pu être envoyée.';

  @override
  String get chatQuoteVoice => 'Message vocal';

  @override
  String get chatVoiceRecordTooltip => 'Message vocal';

  @override
  String get chatVoiceLockedSemantics =>
      'Messages vocaux indisponibles pour le moment';

  @override
  String get chatVoiceLockedTitle =>
      'Messages vocaux disponibles après le paiement';

  @override
  String get chatVoiceLockedMessage =>
      'Les messages vocaux seront disponibles une fois la demande acceptée et payée.';

  @override
  String get chatVoiceRecording => 'Enregistrement';

  @override
  String get chatVoiceCancelTooltip => 'Supprimer l\'enregistrement';

  @override
  String get chatVoiceSendTooltip => 'Envoyer le message vocal';

  @override
  String get chatVoiceTooShort =>
      'Message vocal trop court. Parlez au moins 1 seconde.';

  @override
  String get chatVoiceUnavailable =>
      'Impossible de démarrer l\'enregistrement. Réessayez.';

  @override
  String get chatVoicePermissionDenied =>
      'Micro refusé. Autorisez-le pour envoyer un message vocal.';

  @override
  String get chatVoicePermissionTitle => 'Autorisez le micro';

  @override
  String get chatVoicePermissionBody =>
      'Pour envoyer un message vocal, Yadony a besoin d\'accéder à votre micro. Vous pouvez l\'activer dans les réglages de votre téléphone.';

  @override
  String get chatVoiceOpenSettings => 'Ouvrir les réglages';

  @override
  String get chatVoiceExpired => 'Message vocal expiré';

  @override
  String get chatVoicePlay => 'Lire le message vocal';

  @override
  String get chatVoicePause => 'Mettre le message vocal en pause';

  @override
  String get chatVoiceLoadFailed =>
      'Lecture impossible. Touchez pour réessayer.';

  @override
  String get chatVoiceSending => 'Envoi…';

  @override
  String get chatVoiceNotSent => 'Non envoyé';

  @override
  String get chatVoiceNotAllowed =>
      'L\'envoi de messages vocaux n\'est plus possible dans cette conversation.';

  @override
  String get chatVoiceRateLimited =>
      'Vous avez envoyé beaucoup de messages vocaux. Réessayez dans quelques minutes.';

  @override
  String get chatVoiceSendFailed => 'Le message vocal n\'a pas pu être envoyé.';

  @override
  String get chatVoiceInvalid =>
      'Ce message vocal n\'a pas pu être envoyé : format ou durée refusés.';

  @override
  String get chatReportMessageAction => 'Signaler';

  @override
  String get walletActiveCurrencyChange => 'Changer';

  @override
  String get walletActiveCurrencyHeldSection => 'Mes portefeuilles';

  @override
  String get walletActiveCurrencyAddSection => 'Ajouter un portefeuille';

  @override
  String walletActiveCurrencyAddTitle(String currency) {
    return 'Nouveau portefeuille $currency';
  }

  @override
  String get walletActiveCurrencyAddDetail =>
      'Un portefeuille vide est créé dans cette devise. Vos autres soldes ne bougent pas.';

  @override
  String walletActiveCurrencySwitchedSnackbar(String currency) {
    return 'Portefeuille actif : $currency';
  }

  @override
  String get errorCurrencyLockedTitle => 'Changement de devise indisponible';

  @override
  String get errorCurrencyLockedMessage =>
      'Le changement de portefeuille actif n\'est pas encore disponible tant que votre portefeuille n\'est pas vide. Réessayez un peu plus tard.';

  @override
  String get dnpTravelerTitle => 'Destinataire absent ?';

  @override
  String get dnpStepArrivalDone => 'Arrivée déclarée';

  @override
  String get dnpStepArrivalTodo =>
      'Déclarez d\'abord votre arrivée à destination';

  @override
  String get dnpStepWaitDone => 'Délai d\'attente écoulé';

  @override
  String dnpStepWaitPending(String minutes, String time) {
    return 'Attendez encore $minutes min, jusqu\'à $time';
  }

  @override
  String get dnpStepContactDone => 'Tentative de contact enregistrée';

  @override
  String get dnpStepContactTodo =>
      'Appelez ou écrivez au destinataire ou à l\'expéditeur depuis l\'app';

  @override
  String get dnpReportAction => 'Signaler le destinataire absent';

  @override
  String dnpSheetBody(String days) {
    return 'Vous gardez le colis $days jours. L\'expéditeur peut fixer un nouveau rendez-vous ou changer de destinataire, et il peut contester sous 24 h. Sans livraison ni contestation à la fin de la garde, le colis passe non réclamé et votre paiement est libéré.';
  }

  @override
  String get dnpConfirmCheckbox =>
      'J\'ai attendu sur place et tenté de joindre le destinataire';

  @override
  String get dnpHoldTravelerTitle => 'Colis en garde';

  @override
  String dnpHoldTraveler(String date) {
    return 'Gardez le colis jusqu\'au $date. Sans livraison d\'ici là, votre paiement sera libéré.';
  }

  @override
  String dnpRetryAppointment(String date) {
    return 'Nouveau rendez-vous : $date';
  }

  @override
  String get dnpUnclaimedTitle => 'Colis non réclamé';

  @override
  String get dnpUnclaimedTraveler =>
      'La garde est terminée et votre paiement est libéré. Gardez le colis : une personne mandatée par l\'expéditeur peut encore le retirer.';

  @override
  String get dnpUnclaimedSender =>
      'La garde est terminée et le voyageur a été payé. Une personne que vous mandatez peut encore retirer le colis : désignez-la comme destinataire.';

  @override
  String get dnpSenderTitle => 'Votre destinataire était absent';

  @override
  String dnpSenderHold(String date) {
    return 'Le voyageur garde le colis jusqu\'au $date. Fixez un nouveau rendez-vous ou changez de destinataire.';
  }

  @override
  String get dnpSetAppointmentAction => 'Fixer un nouveau rendez-vous';

  @override
  String get dnpChangeRecipientAction => 'Changer de destinataire';

  @override
  String get dnpAppointmentSheetTitle => 'Nouveau rendez-vous';

  @override
  String dnpAppointmentSheetSubtitle(String date) {
    return 'À fixer avant la fin de la garde, le $date';
  }

  @override
  String get dnpAppointmentDateLabel => 'Jour';

  @override
  String get dnpAppointmentTimeLabel => 'Heure';

  @override
  String get dnpAppointmentPick => 'Choisir';

  @override
  String get dnpAppointmentNoteLabel =>
      'Précisions pour le voyageur (facultatif)';

  @override
  String get dnpAppointmentSubmit => 'Envoyer le rendez-vous';

  @override
  String get dnpAppointmentSaved => 'Rendez-vous envoyé au voyageur';

  @override
  String get dnpAppointmentOutOfHold =>
      'Choisissez un moment à venir, avant la fin de la garde';

  @override
  String get dnpLoadError => 'Impossible de charger le suivi de l\'absence';

  @override
  String get tripLegsSectionTitle => 'Voyage à plusieurs étapes';

  @override
  String get tripLegsSectionSubtitle =>
      'Vous continuez vers une autre ville ? Ajoutez une étape : chacune est publiée comme un trajet, avec ses kilos, son prix et ses colis.';

  @override
  String get tripLegsAddButton => 'Ajouter une étape';

  @override
  String get tripLegsNeedFirstLeg =>
      'Indiquez d\'abord la ville d\'arrivée et la date du premier trajet.';

  @override
  String tripLegsMaxReached(int max) {
    return '$max étapes au maximum par voyage.';
  }

  @override
  String tripLegsLegLabel(int index) {
    return 'Étape $index';
  }

  @override
  String tripLegsLegSummary(String date, String kg) {
    return '$date · $kg kg';
  }

  @override
  String get tripLegsDateInvalid =>
      'Cette étape part avant l\'arrivée de la précédente : modifiez sa date.';

  @override
  String get tripLegsEditTooltip => 'Modifier l\'étape';

  @override
  String get tripLegsRemoveTooltip => 'Retirer l\'étape';

  @override
  String tripLegSheetSubtitle(String city) {
    return 'Départ de $city';
  }

  @override
  String get tripLegSheetArrivalCity => 'Ville d\'arrivée';

  @override
  String get tripLegSheetDate => 'Date de départ';

  @override
  String get tripLegSheetTime => 'Heure de départ';

  @override
  String get tripLegSheetKg => 'Kilos disponibles';

  @override
  String get tripLegSheetPrice => 'Prix par kilo';

  @override
  String get tripLegSheetSubmit => 'Ajouter l\'étape';

  @override
  String get tripLegSheetSave => 'Enregistrer l\'étape';

  @override
  String get tripLegSheetSameCity =>
      'Choisissez une autre ville que celle du départ.';

  @override
  String tripLegSheetDateTooEarly(String date) {
    return 'Le départ ne peut pas précéder le $date, jour d\'arrivée de l\'étape précédente.';
  }

  @override
  String tripLegsSuccessSubtitle(int count, String route) {
    return 'Votre voyage en $count étapes est en ligne : $route.';
  }

  @override
  String get tripLegsUnsupported =>
      'Les voyages à plusieurs étapes ne sont pas encore disponibles. Publiez la première étape, puis les suivantes une par une.';

  @override
  String tripLegBadge(int index, int count) {
    return 'Étape $index/$count';
  }

  @override
  String tripGroupHeader(String route) {
    return 'Voyage · $route';
  }

  @override
  String tripLegsDetailTitle(int index, int count) {
    return 'Étape $index/$count du voyage';
  }

  @override
  String get tripLegsDetailCurrent => 'Cette étape';

  @override
  String tripLegsDetailOpenSemantics(String from, String to) {
    return 'Voir l\'étape $from → $to';
  }

  @override
  String get tripLegsCancelFollowingTitle =>
      'Annuler aussi les étapes suivantes ?';

  @override
  String tripLegsCancelFollowingMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les $count étapes suivantes restent publiées si vous ne les annulez pas.',
      one: 'L\'étape suivante reste publiée si vous ne l\'annulez pas.',
    );
    return 'Ce trajet fait partie d\'un voyage. $_temp0';
  }

  @override
  String get tripLegsCancelFollowingConfirm => 'Annuler les suivantes';

  @override
  String get tripLegsCancelFollowingKeep => 'Les garder';

  @override
  String tripLegsFollowingFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count étapes suivantes n\'ont pas pu être annulées : ouvrez-les depuis Mes trajets.',
      one:
          'Une étape suivante n\'a pas pu être annulée : ouvrez-la depuis Mes trajets.',
    );
    return '$_temp0';
  }

  @override
  String get errorTripLegCityMismatchTitle => 'Étapes non reliées';

  @override
  String get errorTripLegCityMismatchMessage =>
      'Chaque étape doit partir de la ville d\'arrivée de la précédente.';

  @override
  String get errorTripLegDateTitle => 'Date d\'étape trop tôt';

  @override
  String get errorTripLegDateMessage =>
      'Une étape ne peut pas partir avant l\'arrivée de la précédente.';

  @override
  String get errorTripLegsCountTitle => 'Nombre d\'étapes invalide';

  @override
  String get errorTripLegsCountMessage => 'Un voyage compte de 2 à 5 étapes.';

  @override
  String get errorTripLegsDraftMismatchTitle => 'Étapes incohérentes';

  @override
  String get errorTripLegsDraftMismatchMessage =>
      'Les étapes d\'un voyage sont publiées ensemble, ou toutes enregistrées en brouillon.';

  @override
  String get errorOfferAcceptedAwaitingPaymentTitle => 'Paiement en cours';

  @override
  String get errorOfferAcceptedAwaitingPaymentMessage =>
      'Un expéditeur a accepté votre offre et procède au paiement. Pendant le délai de paiement, vous ne pouvez ni la retirer, ni annuler ou supprimer ce trajet.';

  @override
  String get errorOfferNoLongerPayableTitle => 'Offre retirée';

  @override
  String get errorOfferNoLongerPayableMessage =>
      'Le voyageur a retiré son offre ou le délai de paiement est écoulé. La discussion a été mise à jour.';

  @override
  String get negotiationWithdrawOfferLockedButton => 'Retirer mon offre';

  @override
  String get negotiationWithdrawOfferLockedExplanation =>
      'L\'expéditeur a accepté votre offre : vous ne pouvez plus la retirer pendant son délai de paiement.';

  @override
  String get ticketBlockedCodeTitle => 'Code de retrait bloqué';

  @override
  String get ticketBlockedCodeMessage =>
      'Le code précédent a été bloqué après trop d\'essais incorrects du voyageur. Générez-en un nouveau, puis transmettez-le à votre destinataire.';

  @override
  String get ticketGenerateNewCodeButton => 'Générer un nouveau code';

  @override
  String get bidDetailSenderCodeBlockedNote =>
      'Le code de retrait a été bloqué : générez-en un nouveau sur votre billet.';

  @override
  String get recipientNotifyCodeBlockedHint =>
      'Générez d\'abord un nouveau code de retrait pour l\'ajouter au message.';

  @override
  String get errorCodeBlockedTitle => 'Code bloqué';

  @override
  String get errorCodeBlockedMessage =>
      'Ce code n\'est plus valide après trop d\'essais. Demandez à l\'expéditeur d\'en générer un nouveau dans l\'app.';

  @override
  String get tripDraftSavedTitle => 'Brouillon enregistré';

  @override
  String get tripDraftSavedSubtitle =>
      'Votre trajet n\'est pas encore en ligne. Publiez-le depuis vos brouillons quand vous êtes prêt.';

  @override
  String get tripDraftSavedViewDraftsCta => 'Voir mes brouillons';

  @override
  String get tripDraftSavedViewDraftCta => 'Voir ce brouillon';

  @override
  String get tripStopsLabel => 'Escales (facultatif)';

  @override
  String get tripStopsHint =>
      'Indiquez-le si vous le savez : les expéditeurs le verront sur votre trajet.';

  @override
  String get tripStopsDirect => 'Direct';

  @override
  String get tripStopsOne => '1 escale';

  @override
  String get tripStopsTwoOrMore => '2 escales ou plus';

  @override
  String get tripStopsBadgeDirect => 'Vol direct';

  @override
  String get tripStopsBadgeOne => '1 escale';

  @override
  String get tripStopsBadgeTwoOrMore => '2 escales et +';

  @override
  String get tripStopsDetailLabel => 'Escales';

  @override
  String get homeComposerSectionStops => 'Escales';

  @override
  String get homeComposerStopsDirectOnly => 'Direct uniquement';

  @override
  String get homeComposerStopsMaxOne => 'Max 1 escale';

  @override
  String get homeComposerStopsAny => 'Peu importe';

  @override
  String get homeComposerStopsHint =>
      '« Direct uniquement » écarte les trajets dont les escales ne sont pas renseignées.';

  @override
  String get homeComposerSectionPaymentMethods => 'Moyens de paiement';

  @override
  String get homeComposerPaymentMethodsHint =>
      'Trajets qui acceptent au moins un des moyens choisis.';

  @override
  String get homeComposerPaymentCard => 'Carte bancaire';

  @override
  String get homeComposerPaymentCash => 'Espèces';

  @override
  String get homeComposerPaymentMobileMoney => 'Mobile money';

  @override
  String get tripPublishCardOffHelp =>
      'Sans carte, ce trajet n\'aura pas de paiement protégé en ligne : l\'argent n\'est plus séquestré jusqu\'à la livraison.';

  @override
  String get tripPublishPaymentMethodRequired =>
      'Les espèces sont activées : au moins un moyen de paiement doit rester actif.';

  @override
  String get pickupCodeRequestButton => 'Demander un nouveau code';

  @override
  String get pickupCodeRequestSent => 'Demande envoyée à l\'expéditeur';

  @override
  String get pickupCodeRequestSentHint =>
      'Il est prévenu par une notification. Vous recevrez le nouveau code par l\'expéditeur ou le destinataire.';

  @override
  String pickupCodeRequestTooSoon(int minutes) {
    return 'Demande déjà envoyée, réessayez dans $minutes min';
  }

  @override
  String get pickupCodeRequestTooSoonNoDelay =>
      'Demande déjà envoyée, réessayez dans quelques minutes';

  @override
  String get travelerPickupCodeRenewalTitle => 'Code de retrait à renouveler';

  @override
  String get travelerPickupCodeRenewalMessage =>
      'Le code de retrait a été bloqué ou a expiré. Seul l\'expéditeur peut en générer un nouveau : demandez-le-lui ici.';

  @override
  String get pickupCodeRenewalSheetTitle =>
      'Le voyageur demande un nouveau code';

  @override
  String get pickupCodeRenewalSheetMessage =>
      'Le code de retrait n\'est plus valide. Générez-en un nouveau, puis transmettez-le à votre destinataire.';

  @override
  String get errorCodeStillValidTitle => 'Code encore valide';

  @override
  String get errorCodeStillValidMessage =>
      'Le code de retrait actuel est encore valide. Demandez-le à l\'expéditeur ou au destinataire.';

  @override
  String get errorCodeRequestNotAllowedTitle => 'Demande impossible';

  @override
  String get errorCodeRequestNotAllowedMessage =>
      'Ce colis n\'attend pas de code de retrait pour le moment.';

  @override
  String get errorCodeRequestTooSoonTitle => 'Demande déjà envoyée';

  @override
  String get errorCodeRequestTooSoonMessage =>
      'L\'expéditeur a déjà été prévenu. Réessayez dans quelques minutes.';

  @override
  String get ticketExpiredCodeTitle => 'Code de retrait expiré';

  @override
  String get ticketExpiredCodeMessage =>
      'Le code de retrait a expiré. Générez-en un nouveau.';

  @override
  String get bidDetailSenderCodeExpiredNote =>
      'Le code de retrait a expiré : générez-en un nouveau sur votre billet.';

  @override
  String get recipientNotifyCodeExpiredHint =>
      'Le code de retrait a expiré : générez-en un nouveau pour l\'ajouter au message.';

  @override
  String tripLegSheetPriceTooHigh(String max) {
    return 'Maximum $max par kilo.';
  }

  @override
  String tripLegsLegPrice(String price) {
    return '$price par kg';
  }

  @override
  String tripLegsPriceAboveMax(String currency) {
    return 'Prix au-dessus du plafond en $currency : modifiez cette étape.';
  }

  @override
  String get tripLegsCurrencyNote =>
      'Chaque étape a sa devise : celle de son pays de départ par défaut, modifiable dans l\'étape.';

  @override
  String get listingRowLabelCurrency => 'Devise';

  @override
  String tripSwitchCurrencyConfirmTitle(String currency) {
    return 'Publier en $currency ?';
  }

  @override
  String tripSwitchCurrencyConfirmMessageNoCard(String currency) {
    return 'Tous les prix du voyage passent en $currency et le paiement par carte ne sera plus proposé.';
  }

  @override
  String tripSwitchCurrencyConfirmMessage(String currency) {
    return 'Tous les prix du voyage passent en $currency.';
  }

  @override
  String requestPublicSenderRowSemantics(String name) {
    return 'Expéditeur : $name. Voir son profil';
  }

  @override
  String tripParcelsSummaryInTransit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'colis en route',
      one: 'colis en route',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSummaryToCollect(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'à récupérer',
      one: 'à récupérer',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSummaryArrived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arrivés',
      one: 'arrivé',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSummaryDelivered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'livrés',
      one: 'livré',
    );
    return '$_temp0';
  }

  @override
  String get suiviSegmentShipments => 'Envois';

  @override
  String get suiviSegmentReceptions => 'Réceptions';

  @override
  String get suiviNoReceptions => 'Aucun colis à recevoir pour le moment.';

  @override
  String pricePerKgTooLow(String min) {
    return 'Prix trop bas : minimum $min/kg';
  }

  @override
  String pricePerKgTooHigh(String max) {
    return 'Prix trop élevé : maximum $max/kg';
  }

  @override
  String tripLegsPriceBelowMin(String currency) {
    return 'Prix sous le minimum en $currency : modifiez cette étape.';
  }

  @override
  String get errorPriceOutOfBoundsTitle => 'Prix hors limites';

  @override
  String get errorPriceOutOfBoundsMessage =>
      'Ce prix au kilo est en dehors des limites autorisées dans la devise du trajet. Vérifiez le montant et la devise choisie.';

  @override
  String get tripLegSheetCurrency => 'Devise de l\'étape';

  @override
  String get tripLegSheetCurrencyHint =>
      'Par défaut, celle du pays de départ. Le prix n\'est pas converti si vous en changez.';

  @override
  String tripLegSheetCurrencyOption(String name, String symbol) {
    return '$name ($symbol)';
  }

  @override
  String tripLegSheetCurrencyMenuSemantics(String currency) {
    return 'Changer la devise de l\'étape, actuellement $currency';
  }

  @override
  String get tripLegSheetKgSuffix => 'kg';

  @override
  String tripLegSheetPriceSuffix(String currency) {
    return '$currency/kg';
  }

  @override
  String get tripStopsTwoOrMoreShort => '2 ou +';

  @override
  String tripLegsLegCurrency(String currency) {
    return 'en $currency';
  }

  @override
  String get tripLegsPriceMissing =>
      'Indiquez le prix au kilo de chaque étape.';

  @override
  String tripSwitchCurrencyConfirmMessageLegs(
    String currency,
    String legCurrencies,
  ) {
    return 'Le premier trajet passe en $currency. Les étapes suivantes gardent leur devise ($legCurrencies).';
  }

  @override
  String tripSwitchCurrencyConfirmMessageLegsNoCard(
    String currency,
    String legCurrencies,
  ) {
    return 'Le premier trajet passe en $currency et le paiement par carte n\'y sera plus proposé. Les étapes suivantes gardent leur devise ($legCurrencies).';
  }

  @override
  String get tripCurrenciesConfirmTitle => 'Publier en plusieurs devises ?';

  @override
  String get tripCurrenciesConfirmMessage =>
      'Chaque étape est publiée dans sa devise, sans conversion des prix.';

  @override
  String tripCurrenciesConfirmLeg(int index, String route) {
    return 'Étape $index · $route';
  }

  @override
  String get tripCurrenciesConfirmCta => 'Publier le voyage';

  @override
  String get tripCurrenciesConfirmEdit => 'Revoir les étapes';

  @override
  String get tripLegSheetAddressCaption => 'Adresse de livraison';

  @override
  String get tripLegPaymentTitle => 'Moyens de paiement acceptés';

  @override
  String get tripLegPaymentHint =>
      'Cochés selon la devise de l\'étape, modifiables.';

  @override
  String tripLegPaymentCardCurrencyUnavailable(String currency) {
    return 'Carte indisponible en $currency';
  }

  @override
  String get tripLegPaymentCardNotConfigured =>
      'Configurez d\'abord vos paiements par carte depuis votre profil';

  @override
  String tripLegPaymentMobileMoneyIneligible(String currency) {
    return 'Mobile money indisponible en $currency';
  }

  @override
  String get tripLegPaymentMobileMoneyInactive =>
      'Configurez votre compte de versement mobile money pour l\'accepter';

  @override
  String tripLegPaymentMobileMoneyOtherCurrency(String currency) {
    return 'Votre compte de versement reçoit des $currency';
  }

  @override
  String get tripLegPaymentRequired => 'Cochez au moins un moyen de paiement.';

  @override
  String get tripLegsPaymentCard => 'Carte';

  @override
  String get tripLegsPaymentCash => 'Espèces';

  @override
  String tripLegsPaymentSummary(String methods) {
    return 'Paiement : $methods';
  }

  @override
  String get moneyTitle => 'Mon argent';

  @override
  String get moneyHeaderSemantics => 'Mon argent';

  @override
  String moneyHeaderSemanticsUpcoming(String amount) {
    return 'Mon argent : $amount à venir';
  }

  @override
  String get moneySenderSection => 'Mes envois';

  @override
  String get moneyEmptyTitle => 'Rien en attente';

  @override
  String get moneyEmptyBody =>
      'Quand un colis vous sera payé, vous verrez ici quand l\'argent arrive.';

  @override
  String get moneyUnavailableTitle => 'Suivi indisponible';

  @override
  String get moneyUnavailableBody =>
      'Le suivi de l\'argent de vos colis n\'est pas disponible pour le moment. Réessayez plus tard.';

  @override
  String get moneyOpenParcelHint => 'Ouvrir le colis';

  @override
  String get moneyCashCommissionSettled => 'frais de service réglés';

  @override
  String get moneyCashCommissionPending => 'frais de service en attente';

  @override
  String get moneyCashCommissionRefunded => 'frais de service remboursés';

  @override
  String get ticketTrackingNumberHelp =>
      'Identifiant public du colis, ce n\'est pas un code de remise.';

  @override
  String get ticketPickupCodeSecretHint =>
      'Secret, à donner au voyageur seulement au moment de la remise.';

  @override
  String get bidDetailTrackingNumberLabel => 'Numéro de suivi';

  @override
  String get deliveryLockedHelp =>
      'À la remise, demandez au destinataire son code de retrait à 6 chiffres.';

  @override
  String moneyUpcomingLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
    );
    return 'À venir · $_temp0';
  }

  @override
  String moneySenderHeroLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
    );
    return 'Payé, en séquestre · $_temp0';
  }

  @override
  String get moneyBucketThisWeek => 'Cette semaine';

  @override
  String get moneyBucketNextWeek => 'Semaine prochaine';

  @override
  String get moneyBucketLater => 'Plus tard';

  @override
  String get moneyBucketDispute => 'Litige';

  @override
  String moneyAmountsSemantics(String label, String amounts) {
    return '$label : $amounts';
  }

  @override
  String get moneyNextPayoutsSection => 'Prochains versements';

  @override
  String get moneyGroupInProgress => 'Livré · versement en cours';

  @override
  String moneyGroupTrip(String date, String route) {
    return 'Arrivée $date · $route';
  }

  @override
  String get moneyGroupDispute => 'Bloqué · en litige';

  @override
  String get moneyGroupReview => 'En vérification';

  @override
  String moneyTripGroupBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis versés à la confirmation de livraison',
      one: '1 colis versé à la confirmation de livraison',
    );
    return '$_temp0';
  }

  @override
  String moneyTripGroupDetails(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Détail des $count colis',
      one: 'Détail du colis',
    );
    return '$_temp0';
  }

  @override
  String get moneyLineAuto => 'versement auto';

  @override
  String get moneyLineInProgress => 'versement en cours';

  @override
  String get moneyLineDispute => 'l\'équipe Yadony décide';

  @override
  String get moneyLineReview => 'vérification par l\'équipe Yadony';

  @override
  String get moneyAllTripsLink => 'Tous mes trajets';

  @override
  String get moneyRecentlyPaidSection => 'Payés récemment';

  @override
  String get moneyTruncatedNote =>
      'Liste partielle : seuls vos colis les plus récents sont comptés.';

  @override
  String get moneyWalletLink => 'Mon solde Yadony';

  @override
  String moneyShortReleased(String date) {
    return 'versé le $date';
  }

  @override
  String get moneyShortReleasedNoDate => 'versé';

  @override
  String get moneyShortInProgress => 'livré · versement en cours';

  @override
  String moneyShortAuto(String date) {
    return 'versement auto le $date';
  }

  @override
  String get moneyShortOnDelivery => 'à la livraison';

  @override
  String get moneyShortDispute => 'en litige';

  @override
  String get moneyShortReview => 'en vérification';

  @override
  String get moneyShortRefundPending => 'remboursement en cours';

  @override
  String moneyShortRefunded(String date) {
    return 'remboursé le $date';
  }

  @override
  String get moneyShortRefundedNoDate => 'remboursé';

  @override
  String get moneyShortCash => 'en espèces';

  @override
  String get moneyShortUnknown => 'mise à jour en cours';

  @override
  String moneyShortBankPending(String date) {
    return 'payé, dispo le $date';
  }

  @override
  String get moneyShortBankPendingNoDate => 'payé, bientôt dispo';

  @override
  String get moneyShortBankAvailable => 'virement bancaire à venir';

  @override
  String moneyShortBankInTransit(String date) {
    return 'virement en cours, arrivée le $date';
  }

  @override
  String get moneyShortBankInTransitNoDate => 'virement bancaire en cours';

  @override
  String moneyShortBankPaid(String date) {
    return 'arrivé sur votre banque le $date';
  }

  @override
  String get moneyShortBankPaidNoDate => 'arrivé sur votre banque';

  @override
  String get moneyShortBankFailed => 'virement échoué, vérifiez votre banque';

  @override
  String get moneyBankSheetTitle => 'Suivi du virement';

  @override
  String moneyBankStepPaidToStripe(String date) {
    return 'Payé sur votre compte Stripe le $date';
  }

  @override
  String get moneyBankStepPaidToStripeNoDate => 'Payé sur votre compte Stripe';

  @override
  String moneyBankStepAvailable(String date) {
    return 'Disponible le $date';
  }

  @override
  String get moneyBankStepAvailableNoDate =>
      'Disponible sur votre compte Stripe';

  @override
  String moneyBankStepInTransit(String date) {
    return 'Virement en cours, arrivée prévue le $date';
  }

  @override
  String get moneyBankStepInTransitNoDate => 'Virement vers votre banque';

  @override
  String get moneyBankStepTransferSent => 'Virement envoyé par Stripe';

  @override
  String get moneyBankStepFailed => 'Virement échoué';

  @override
  String moneyBankStepArrived(String date) {
    return 'Arrivé sur votre banque le $date';
  }

  @override
  String get moneyBankStepArrivedNoDate => 'Arrivé sur votre banque';

  @override
  String get moneyBankHelp =>
      'Yadony vous paie d\'abord sur votre compte Stripe. Stripe rend l\'argent disponible quelques jours plus tard, puis le vire automatiquement sur votre compte bancaire. Comptez ensuite 1 à 3 jours ouvrés selon votre banque.';

  @override
  String get moneyBankHelpFailed =>
      'Votre banque a refusé le virement. L\'argent reste sur votre compte Stripe : vérifiez ou changez votre compte bancaire, le virement repartira ensuite.';

  @override
  String get moneyBankOpenParcel => 'Voir le colis';

  @override
  String moneyBankStepDoneSemantics(String label) {
    return '$label, terminé';
  }

  @override
  String moneyBankStepCurrentSemantics(String label) {
    return '$label, en cours';
  }

  @override
  String moneyBankStepFailedSemantics(String label) {
    return '$label, échec';
  }

  @override
  String moneyBankStepTodoSemantics(String label) {
    return '$label, à venir';
  }

  @override
  String get bankAccountChangeButton => 'Changer de compte bancaire';

  @override
  String get bankAccountChangeHint =>
      'Vous serez redirigé vers votre espace Stripe pour modifier votre IBAN.';

  @override
  String get bankAccountChangeMissing =>
      'Aucun compte de paiement n\'est relié. Configurez d\'abord la réception de vos paiements.';

  @override
  String get bankAccountChangeOnboardingIncomplete =>
      'Terminez d\'abord votre inscription Stripe pour changer de compte bancaire.';

  @override
  String get bankAccountChangeUnavailable =>
      'Le changement de compte bancaire sera disponible bientôt.';

  @override
  String get moneyTripsTitle => 'Mes trajets';

  @override
  String get moneyTripsSubtitle => 'Du plus proche au plus lointain';

  @override
  String moneyParcelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
    );
    return '$_temp0';
  }

  @override
  String moneyTripPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versés',
      one: '1 versé',
    );
    return '$_temp0';
  }

  @override
  String moneyTripDelivered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count livrés',
      one: '1 livré',
    );
    return '$_temp0';
  }

  @override
  String moneyTripEscrow(int count) {
    return '$count en séquestre';
  }

  @override
  String moneyTripDispute(int count) {
    return '$count en litige';
  }

  @override
  String moneyTripReview(int count) {
    return '$count en vérification';
  }

  @override
  String moneyTripCash(int count) {
    return '$count en espèces';
  }

  @override
  String moneyTripRefund(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count remboursements',
      one: '1 remboursement',
    );
    return '$_temp0';
  }

  @override
  String moneyTripSemantics(String route, String parcels, String counters) {
    return '$route, $parcels : $counters';
  }

  @override
  String get moneyTripExpandHint => 'Afficher les colis';

  @override
  String get moneyTripCollapseHint => 'Masquer les colis';

  @override
  String get moneyTripsShowMore => 'Afficher plus de trajets';

  @override
  String get moneyTripsShowAll => 'Voir tous mes trajets';

  @override
  String get moneyTripsEmptyTitle => 'Aucun trajet payé';

  @override
  String get moneyTripsEmptyBody =>
      'Les colis payés sur vos trajets apparaîtront ici.';

  @override
  String get moneyTripNotFoundTitle => 'Plus rien à suivre sur ce trajet';

  @override
  String get bidCancelBeforePaymentSheetTitle => 'Annuler la demande ?';

  @override
  String get bidCancelBeforePaymentSheetBodyCard =>
      'La carte ne sera pas débitée. Si le voyageur avait vu votre demande, il sera prévenu.';

  @override
  String get bidCancelBeforePaymentSheetBodyMobileMoney =>
      'Aucun paiement ne sera prélevé, le voyageur sera prévenu et ses kilos libérés.';

  @override
  String get bidCancelBeforePaymentSheetConversationNote =>
      'Votre conversation avec le voyageur reste disponible.';

  @override
  String get bidCancelBeforePaymentConfirm => 'Oui, annuler la demande';

  @override
  String get bidCancelBeforePaymentKeep => 'Garder la demande';

  @override
  String get bidCancelBeforePaymentSuccessSnackbar =>
      'Demande annulée. Rien n\'a été débité.';

  @override
  String get billetCancelledBeforePaymentSender =>
      'Vous avez annulé cette demande avant le paiement.';

  @override
  String get billetCancelledBeforePaymentTraveler =>
      'L\'expéditeur a annulé cette demande avant le paiement.';

  @override
  String get billetTeamCancelledTitle => 'Annulé par l\'équipe Yadony';

  @override
  String get billetTeamCancelledTravelerUnavailableSender =>
      'Le voyageur est injoignable.';

  @override
  String get billetTeamCancelledTravelerUnavailableTraveler =>
      'L\'équipe n\'a pas réussi à vous joindre.';

  @override
  String get billetTeamCancelledRefundSender =>
      'Si vous avez payé dans l\'app, votre paiement vous est remboursé.';

  @override
  String get billetTeamCancelledContactHint =>
      'Pour en savoir plus, contactez le support.';

  @override
  String billetTeamCancelledSupportSubject(String number) {
    return 'Colis $number annulé par l\'équipe';
  }

  @override
  String get billetTeamCancelledSupportMessage =>
      'Bonjour, mon colis a été annulé par l\'équipe Yadony. J\'aimerais en savoir plus.';

  @override
  String get errorPaymentAlreadyAuthorizedTitle => 'Paiement déjà validé';

  @override
  String get errorPaymentAlreadyAuthorizedMessage =>
      'Votre paiement vient d\'être validé. Le colis est à jour : annulez-le depuis sa fiche, vous serez remboursé.';

  @override
  String get errorPaymentAlreadyAuthorizedMessageWithFee =>
      'Votre paiement vient d\'être validé. Le colis est à jour : annulez-le depuis sa fiche, vous serez remboursé, moins d\'éventuels frais d\'annulation.';

  @override
  String get errorPaymentInProgressTitle => 'Paiement en cours';

  @override
  String get errorPaymentInProgressMessage =>
      'Un paiement est en cours de validation. Réessayez dans quelques minutes.';

  @override
  String get errorCapacityInsufficientTitle => 'Plus assez de place';

  @override
  String get errorCapacityInsufficientMessage =>
      'Les kilos encore libres sur ce trajet ne suffisent pas pour ce colis. Augmentez la capacité de votre trajet pour l\'accepter, ou refusez cette demande pour que l\'expéditeur trouve un autre voyageur.';

  @override
  String get errorAnnouncementNotAcceptingTitle => 'Trajet fermé';

  @override
  String get errorAnnouncementNotAcceptingMessage =>
      'Ce trajet n\'accepte plus de colis : il est terminé, annulé ou retiré. Cette demande ne peut plus être acceptée.';

  @override
  String get errorAnnouncementNotActiveTitle => 'Trajet plus disponible';

  @override
  String get errorAnnouncementNotActiveMessage =>
      'Le trajet de ce voyageur est terminé ou annulé : ce paiement ne peut plus aboutir et rien ne vous a été débité. Choisissez une autre offre ou attendez celle d\'un autre voyageur.';

  @override
  String get errorTravelerNotEligibleTitle => 'Paiement pas encore possible';

  @override
  String get errorTravelerNotEligibleMessage =>
      'Ce voyageur n\'a pas encore terminé la configuration de ses versements : le paiement par carte est impossible pour l\'instant et rien ne vous a été débité. Réessayez plus tard ou choisissez une autre offre.';

  @override
  String get tripPosterBadge => 'Kilos disponibles';

  @override
  String get tripPosterEyebrow => 'Trajet';

  @override
  String tripPosterTravelerTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '1 trajet',
    );
    return '$_temp0';
  }

  @override
  String get tripPosterVerified => 'Vérifié';

  @override
  String get tripPosterTileCapacity => 'Place libre';

  @override
  String get tripPosterTilePrice => 'Prix';

  @override
  String get tripPosterTileDeadline => 'Dépôt avant';

  @override
  String tripPosterTileDeadlineTime(String time) {
    return 'à $time';
  }

  @override
  String get tripPosterAccepts => 'J\'accepte';

  @override
  String get tripPosterFooterTitle => 'Réservez vos kilos en 1 minute';

  @override
  String get tripPosterFooterSubtitle =>
      'Scannez · Paiement sécurisé · Suivi du colis';

  @override
  String get tripPosterCaptionVerified => 'Identité du voyageur vérifiée';

  @override
  String get tripPosterCaptionGpPro =>
      'Voyageur GP Pro, régulier reconnu par Yadony';

  @override
  String get requestPosterBadge => 'Cherche un voyageur';

  @override
  String get requestPosterEyebrow => 'Colis à transporter';

  @override
  String requestPosterDateLabel(String weekday) {
    return 'Autour du · $weekday';
  }

  @override
  String requestPosterToleranceShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'à $count jours près',
      one: 'à 1 jour près',
    );
    return '$_temp0';
  }

  @override
  String get requestPosterDateFlexibleValue => 'Flexible';

  @override
  String requestPosterDate(String day) {
    return 'Autour du $day';
  }

  @override
  String requestPosterDateTolerance(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Autour du $day, à $count jours près',
      one: 'Autour du $day, à 1 jour près',
    );
    return '$_temp0';
  }

  @override
  String get requestPosterTileWeight => 'Poids';

  @override
  String requestPosterSize(String size) {
    return 'Format $size';
  }

  @override
  String get requestPosterTileBudget => 'Budget';

  @override
  String get requestPosterBudgetNone => 'À proposer';

  @override
  String get requestPosterNegotiable => 'négociable';

  @override
  String get requestPosterFirmPrice => 'prix ferme';

  @override
  String get requestPosterTilePayment => 'Paiement';

  @override
  String get requestPosterFrom => 'Départ';

  @override
  String get requestPosterTo => 'Arrivée';

  @override
  String get requestPosterContents => 'Contenu';

  @override
  String requestPosterFooterTitle(String departure, String arrival) {
    return 'Vous faites $departure → $arrival ? Proposez votre trajet';
  }

  @override
  String get requestPosterFooterSubtitle =>
      'Scannez · Paiement sécurisé · Suivi du colis';

  @override
  String get requestPosterNotFoundTitle => 'Demande introuvable';

  @override
  String get requestPosterNotFoundDescription =>
      'Impossible de charger cette demande pour le moment.';

  @override
  String requestPosterCaptionCorridor(String departure, String arrival) {
    return 'Colis $departure → $arrival';
  }

  @override
  String requestPosterCaptionWeight(String weight, String size) {
    return '$weight kg, format $size';
  }

  @override
  String requestPosterCaptionContents(String items) {
    return 'Contenu : $items';
  }

  @override
  String requestPosterCaptionBudget(String price, String terms) {
    return 'Budget $price, $terms';
  }

  @override
  String requestPosterCaptionFrom(String place) {
    return 'Départ : $place';
  }

  @override
  String requestPosterCaptionTo(String place) {
    return 'Arrivée : $place';
  }

  @override
  String get requestPosterCaptionCta =>
      'Vous voyagez sur cet axe ? Proposez votre trajet ici :';

  @override
  String get requestPosterCaptionFooter =>
      'Paiement sécurisé, suivi du colis par QR code.';

  @override
  String requestPosterShareSubject(String departure, String arrival) {
    return 'Colis $departure vers $arrival';
  }

  @override
  String get tripPosterPayment => 'Paiement';

  @override
  String tripPosterCaptionPayment(String methods) {
    return 'Paiement : $methods';
  }

  @override
  String tripPosterDateLabel(String weekday) {
    return '$weekday · départ';
  }

  @override
  String tripPosterTimeRange(String departure, String arrival) {
    return '$departure → $arrival';
  }

  @override
  String get tripPosterItemsTitle => 'Prix par article';

  @override
  String tripPosterItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String get tripPosterItemsMore => 'dans l\'app';

  @override
  String tripPosterPricePerKgShort(String price) {
    return '$price/kg';
  }

  @override
  String suiviPhotoLost(String step) {
    return 'La photo de l\'étape « $step » n\'est plus disponible sur ce téléphone : l\'étape a été enregistrée sans photo.';
  }

  @override
  String get suiviPhotoLostDismiss => 'Fermer le message sur la photo perdue';

  @override
  String get suiviScanClosedBeforeSync =>
      'Ce colis a été clos avant la synchronisation de votre scan. Si vous avez le colis, contactez le support.';

  @override
  String get suiviScanClosedBeforeSyncDismiss =>
      'Fermer le message sur le scan non synchronisé';

  @override
  String get authRequiredFlightAlertSubtitle =>
      'Recevez une alerte quand le prix baisse';

  @override
  String get authRequiredFlightAlertBody =>
      'Les alertes prix sont liées à votre compte : créez-le en une minute pour être prévenu dès qu\'un billet passe sous votre prix.';

  @override
  String get flightsTitle => 'Billets';

  @override
  String get flightsAlertsTooltip => 'Mes alertes prix';

  @override
  String get flightsAffiliationNotice =>
      'Yadony ne vend pas de billets : vous réservez chez notre partenaire, qui peut nous verser une commission, sans frais pour vous. Les prix sont indicatifs.';

  @override
  String get flightsFieldDeparture => 'Départ';

  @override
  String get flightsFieldArrival => 'Arrivée';

  @override
  String get flightsFieldChooseCity => 'Choisir une ville';

  @override
  String get flightsFieldChooseDates => 'Choisir les dates';

  @override
  String get flightsSwapTooltip => 'Inverser départ et arrivée';

  @override
  String get flightsOutboundLabel => 'Aller';

  @override
  String get flightsReturnLabel => 'Retour';

  @override
  String get flightsOneWay => 'Aller simple';

  @override
  String get flightsRoundTrip => 'Aller-retour';

  @override
  String get flightsDirectOnly => 'Vols directs seulement';

  @override
  String get flightsSearchButton => 'Rechercher un vol';

  @override
  String get flightsDatesAny => 'Toutes les dates';

  @override
  String get flightsDatesTitle => 'Quand partez-vous ?';

  @override
  String get flightsDatesPreciseDay => 'Jour précis';

  @override
  String get flightsDatesWholeMonth => 'Tout le mois';

  @override
  String get flightsDatesValidate => 'Valider les dates';

  @override
  String get flightsDatesReturnBeforeDeparture =>
      'Le retour ne peut pas précéder l\'aller.';

  @override
  String get flightsCityDepartureTitle => 'Ville de départ';

  @override
  String get flightsCityArrivalTitle => 'Ville d\'arrivée';

  @override
  String get flightsCitySearchHint => 'Tapez une ville';

  @override
  String get flightsCitySuggestions => 'Suggestions';

  @override
  String get flightsCityResults => 'Résultats';

  @override
  String get flightsCityNoResult => 'Aucune ville trouvée';

  @override
  String get flightsDealsTitle => 'Bons plans pour vous';

  @override
  String get flightsDealVsUsual => 'vs prix habituel';

  @override
  String flightsDealDiscount(int percent) {
    return '−$percent %';
  }

  @override
  String flightsDealFrom(String date) {
    return 'Dès le $date';
  }

  @override
  String flightsDealSemantics(
    String origin,
    String destination,
    String price,
    int percent,
  ) {
    return 'Bon plan $origin vers $destination, $price, $percent % sous le prix habituel';
  }

  @override
  String flightsRouteTitle(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String flightsResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count billets',
      one: '1 billet',
      zero: 'Aucun billet',
    );
    return '$_temp0';
  }

  @override
  String get flightsEmptyTitle => 'Aucun billet trouvé';

  @override
  String get flightsEmptyDescription =>
      'Essayez d\'autres dates, ou créez une alerte : on vous prévient dès qu\'un billet apparaît à votre prix.';

  @override
  String get flightsStampCheapest => 'Le moins cher';

  @override
  String get flightsStampFastest => 'Le plus rapide';

  @override
  String get flightsPriceDisclaimer =>
      'Prix indicatif · réservation chez notre partenaire';

  @override
  String get flightsOpenOffer => 'Voir l\'offre';

  @override
  String get flightsStopsDirect => 'Direct';

  @override
  String flightsStopsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count escales',
      one: '1 escale',
    );
    return '$_temp0';
  }

  @override
  String get flightsStopsAny => 'Toutes';

  @override
  String get flightsStopsOneMax => '1 escale max';

  @override
  String flightsDurationHours(int hours) {
    return '$hours h';
  }

  @override
  String flightsDurationHoursMinutes(int hours, String minutes) {
    return '$hours h $minutes';
  }

  @override
  String get flightsFiltersTitle => 'Filtres';

  @override
  String get flightsFiltersActive => 'Filtres actifs';

  @override
  String get flightsFiltersReset => 'Réinitialiser';

  @override
  String flightsFiltersShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir $count billets',
      one: 'Voir 1 billet',
      zero: 'Aucun billet',
    );
    return '$_temp0';
  }

  @override
  String get flightsFiltersSort => 'Trier par';

  @override
  String get flightsSortCheapest => 'Prix croissant';

  @override
  String get flightsSortFastest => 'Plus rapide';

  @override
  String get flightsSortFewestStops => 'Moins d\'escales';

  @override
  String get flightsFiltersPrice => 'Prix';

  @override
  String get flightsFiltersStops => 'Escales';

  @override
  String get flightsFiltersAirlines => 'Compagnies';

  @override
  String get flightsFiltersGates => 'Sites de réservation';

  @override
  String get flightsFiltersGatesHint =>
      'Un même vol peut coûter différemment selon le site qui le vend.';

  @override
  String flightsFromPrice(String price) {
    return 'dès $price';
  }

  @override
  String get flightsAlertsTitle => 'Mes alertes prix';

  @override
  String flightsAlertsCount(int count, int max) {
    return '$count sur $max';
  }

  @override
  String get flightsAlertsEmptyTitle => 'Aucune alerte prix';

  @override
  String get flightsAlertsEmptyDescription =>
      'Choisissez un trajet, une période et votre prix : on vérifie toutes les 6 heures et on vous prévient quand un billet passe dessous.';

  @override
  String get flightsAlertsFootnote =>
      'Glissez une alerte pour la supprimer. On vous prévient seulement si le prix baisse encore. Une alerte s\'arrête d\'elle-même quand sa période de départ est passée.';

  @override
  String get flightsAlertsLimitReached =>
      'Vous avez atteint la limite de 10 alertes : supprimez-en une pour en créer une autre.';

  @override
  String get flightsAlertNewTitle => 'Nouvelle alerte';

  @override
  String get flightsAlertCreated => 'Alerte prix créée';

  @override
  String get flightsAlertCreate => 'Créer l\'alerte';

  @override
  String get flightsAlertDeparturePeriod => 'Période de départ';

  @override
  String get flightsAlertReturnPeriod => 'Période de retour';

  @override
  String get flightsAlertAnyDate => 'Toutes les dates à venir';

  @override
  String flightsAlertPeriod(String from, String to) {
    return 'du $from au $to';
  }

  @override
  String get flightsAlertPeriodTooLong => '31 jours au plus';

  @override
  String flightsAlertDepartureLine(String period) {
    return 'Départ $period';
  }

  @override
  String flightsAlertReturnLine(String period) {
    return 'Retour $period';
  }

  @override
  String flightsAlertDepartureOn(String date) {
    return 'Départ le $date';
  }

  @override
  String flightsAlertReturnOn(String date) {
    return 'Retour le $date';
  }

  @override
  String get flightsAlertDepartureAnyDate => 'Départ à toutes dates';

  @override
  String get flightsAlertReturnAnyDate => 'Retour à toutes dates';

  @override
  String get flightsAlertThreshold => 'Prévenez-moi sous';

  @override
  String flightsAlertAtMost(String price) {
    return '≤ $price';
  }

  @override
  String get flightsAlertNotChecked => 'Pas encore vérifiée';

  @override
  String flightsAlertCurrentLowest(String price) {
    return 'Prix le plus bas actuellement : $price';
  }

  @override
  String get flightsAlertHint =>
      'Vérification toutes les 6 heures. Période de 31 jours au plus, pour le départ comme pour le retour.';

  @override
  String get flightsFieldDestination => 'Destination';

  @override
  String flightsRouteRoundTrip(String origin, String destination) {
    return '$origin ↔ $destination';
  }

  @override
  String flightsDateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String flightsPassengers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pers.',
    );
    return '$_temp0';
  }

  @override
  String get flightsRecentTitle => 'Vos recherches';

  @override
  String get flightsRecentClear => 'Effacer';

  @override
  String get flightsAgoNow => 'à l\'instant';

  @override
  String flightsAgoMinutes(int count) {
    return 'il y a $count min';
  }

  @override
  String flightsAgoHours(int count) {
    return 'il y a $count h';
  }

  @override
  String flightsAgoDays(int count) {
    return 'il y a $count j';
  }

  @override
  String flightsAgoWeeks(int count) {
    return 'il y a $count sem.';
  }

  @override
  String get flightsRecentNoPrice => 'aucun prix';

  @override
  String get flightsPickerTitle => 'Où allez-vous ?';

  @override
  String get flightsPickerOriginHint => 'Choisissez un départ';

  @override
  String get flightsPickerDestinationHint => 'Choisissez une destination';

  @override
  String get flightsPickerUseLocation => 'Utiliser ma position';

  @override
  String get flightsPickerLocationFailed =>
      'Aucun aéroport trouvé près de vous.';

  @override
  String get flightsPickerRecentDestinations => 'Destinations récentes';

  @override
  String get flightsPickerRecentOrigins => 'Départs récents';

  @override
  String get flightsPickerDiaspora => 'Destinations de la diaspora';

  @override
  String flightsLoadingKicker(String city) {
    return 'Recherche de vols vers $city';
  }

  @override
  String get flightsLoadingTitle =>
      'On compare les prix des compagnies pour vous';

  @override
  String get flightsLoadingStepStops => 'Vols avec escale';

  @override
  String get flightsLoadingStepDirect => 'Vols directs';

  @override
  String get flightsLoadingStepSort => 'Tri par prix';

  @override
  String get flightsLoadingTipTitle => 'Bon à savoir';

  @override
  String get flightsLoadingTipBody =>
      'Les prix viennent de recherches récentes sur Aviasales. Ils peuvent bouger au moment de réserver.';

  @override
  String get flightsSummaryEdit => 'Modifier la recherche';

  @override
  String get flightsResultsTitle => 'Résultats';

  @override
  String flightsPassengersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers',
      one: '1 passager',
    );
    return '$_temp0';
  }

  @override
  String get flightsTabCheapest => 'Le moins cher';

  @override
  String get flightsTabFastest => 'Le plus rapide';

  @override
  String get flightsTabDirect => 'Direct';

  @override
  String get flightsTabNone => 'Aucun';

  @override
  String flightsChipFiltersCount(int count) {
    return 'Filtres · $count';
  }

  @override
  String get flightsChipTimes => 'Horaires';

  @override
  String flightsResultsSummaryRoundTrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vols',
      one: '1 vol',
      zero: 'Aucun vol',
    );
    return '$_temp0 · prix par personne, aller-retour';
  }

  @override
  String flightsResultsSummaryOneWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vols',
      one: '1 vol',
      zero: 'Aucun vol',
    );
    return '$_temp0 · prix par personne, aller simple';
  }

  @override
  String flightsVia(String gate) {
    return 'via $gate';
  }

  @override
  String get flightsPriceIndicative => 'prix indicatif';

  @override
  String get flightsOfferOpening => 'Ouverture de l\'offre';

  @override
  String get flightsMoreTitle => 'Une compagnie manque ?';

  @override
  String get flightsMoreBody =>
      'Voir toutes les compagnies sur Aviasales, avec les mêmes dates.';

  @override
  String get flightsFewResultsTitle => 'Plus de vols sur Aviasales';

  @override
  String get flightsFewResultsBody =>
      'Nous n\'avons que les prix récents. Aviasales cherche en direct sur toutes les compagnies, avec les mêmes dates.';

  @override
  String get flightsLiveSearchCta => 'Rechercher en direct sur Aviasales';

  @override
  String get flightsLiveSearchHint =>
      'Toutes les compagnies, prix du moment, mêmes dates.';

  @override
  String get flightsAlertFab => 'Alerte prix';

  @override
  String get flightsNoFlightsTitle => 'Aucun vol à ces dates';

  @override
  String get flightsNoFlightsBody =>
      'Aucun prix récent pour ce trajet. Essayez une autre ville de départ ou tout le mois.';

  @override
  String flightsNearbyDatesNotice(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours près',
      one: '1 jour près',
    );
    return 'Pas de prix exact pour ces dates. Voici des vols à $_temp0.';
  }

  @override
  String flightsSimilarTitle(int min, int max) {
    return 'Séjours de $min à $max jours';
  }

  @override
  String flightsSimilarTitleSingle(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return 'Séjours de $_temp0';
  }

  @override
  String get flightsSimilarTitleFallback => 'Séjours de durée proche';

  @override
  String get flightsSimilarSubtitle =>
      'Dates différentes de votre recherche, durée de séjour proche';

  @override
  String flightsStayDays(int days) {
    return '$days j';
  }

  @override
  String flightsStayDaysSemantics(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return 'Séjour de $_temp0';
  }

  @override
  String get flightsTryInstead => 'Essayez plutôt';

  @override
  String get flightsSuggestSameDates => 'mêmes dates';

  @override
  String flightsSuggestWholeMonth(String month) {
    return 'Tout $month';
  }

  @override
  String flightsSuggestFlexible(String route) {
    return '$route, dates souples';
  }

  @override
  String get flightsSuggestAviasales => 'Chercher sur Aviasales';

  @override
  String get flightsSuggestAviasalesBody => 'toutes les compagnies';

  @override
  String get flightsSuggestAlert => 'Me prévenir';

  @override
  String get flightsSuggestAlertBody => 'dès qu\'un prix apparaît';

  @override
  String get flightsSearchErrorTitle => 'Recherche impossible';

  @override
  String get flightsFiltersTimes => 'Horaires de départ';

  @override
  String get flightsSlotNight => 'Nuit · 0 h – 5 h';

  @override
  String get flightsSlotMorning => 'Matin · 5 h – 12 h';

  @override
  String get flightsSlotAfternoon => 'Après-midi · 12 h – 18 h';

  @override
  String get flightsSlotEvening => 'Soir · 18 h – 24 h';

  @override
  String get flightsFiltersMaxPrice => 'Prix maximum';

  @override
  String get flightsPriceAny => 'Tous les prix';

  @override
  String get flightsAlertActiveLabel => 'Alerte active';

  @override
  String get errorFlightsTitle => 'Billets indisponibles';

  @override
  String get errorFlightsUnavailableMessage =>
      'La recherche de billets est momentanément indisponible. Réessayez plus tard.';

  @override
  String get errorFlightsProviderMessage =>
      'Le service de prix ne répond pas. Réessayez dans un instant.';

  @override
  String get errorFlightsInvalidQueryMessage =>
      'Vérifiez le trajet et les dates : le départ et l\'arrivée doivent être différents et les dates à venir.';

  @override
  String get errorFlightAlertDuplicateMessage =>
      'Une alerte identique existe déjà pour ce trajet.';

  @override
  String get errorFlightAlertLimitMessage =>
      'Vous avez atteint la limite de 10 alertes prix.';

  @override
  String get errorFlightsPeriodMessage =>
      'La période choisie ne convient pas : 31 jours au plus, bornes complètes et à venir.';

  @override
  String get errorFlightsAccountRequiredMessage =>
      'Créez un compte pour utiliser les alertes prix.';

  @override
  String get errorFlightsLaunchMessage =>
      'Impossible d\'ouvrir le site partenaire. Réessayez.';

  @override
  String get chatEditMessageAction => 'Modifier';

  @override
  String get chatDeleteMessageAction => 'Supprimer';

  @override
  String get chatEditSheetTitle => 'Modifier le message';

  @override
  String get chatEditSheetSubtitle =>
      'Votre interlocuteur verra la mention « modifié ».';

  @override
  String get chatEditFieldLabel => 'Message';

  @override
  String get chatEditSaveButton => 'Enregistrer';

  @override
  String get chatDeleteConfirmTitle => 'Supprimer ce message ?';

  @override
  String get chatDeleteConfirmMessage =>
      'Votre interlocuteur verra « Message supprimé » à sa place.';

  @override
  String get chatDeleteConfirmButton => 'Supprimer';

  @override
  String get chatMessageEditedLabel => 'modifié';

  @override
  String get chatMessageModerated => 'Message retiré par la modération';

  @override
  String get chatPreviewDeleted => 'Message supprimé';

  @override
  String get chatEditWindowExpired =>
      'Le délai de 15 minutes est passé : ce message ne peut plus être modifié ni supprimé.';

  @override
  String get chatEditConversationLocked =>
      'Cette conversation est fermée : ses messages ne peuvent plus être modifiés.';

  @override
  String get chatEditConversationDisputed =>
      'Un litige est en cours : les messages de cette conversation ne peuvent plus être modifiés.';

  @override
  String get chatEditMuted =>
      'Votre messagerie est suspendue : vous ne pouvez pas modifier vos messages.';

  @override
  String get chatEditInvalidContent =>
      'Ce texte ne peut pas être envoyé. Les coordonnées personnelles ne sont pas autorisées.';

  @override
  String get chatEditNotEditable => 'Ce message ne peut plus être modifié.';

  @override
  String get chatEditUnavailable =>
      'La modification des messages n\'est pas encore disponible. Réessayez plus tard.';

  @override
  String get chatEditFailed =>
      'Le message n\'a pas pu être modifié. Vérifiez votre connexion et réessayez.';

  @override
  String get chatDeleteFailed =>
      'Le message n\'a pas pu être supprimé. Vérifiez votre connexion et réessayez.';

  @override
  String get errorTripNoLongerAvailableTitle => 'Trajet plus disponible';

  @override
  String get errorTripNoLongerAvailableMessage =>
      'Ce trajet n\'accepte plus de demandes : il est parti, complet ou fermé par le voyageur. Cherchez un autre trajet sur ce corridor.';

  @override
  String get errorSurplusNotOpenTitle => 'Places non ouvertes';

  @override
  String get errorSurplusNotOpenMessage =>
      'Le voyageur n\'a pas ouvert sa place restante à d\'autres expéditeurs.';

  @override
  String get errorReservedSenderCannotBidTitle => 'Colis déjà réservé';

  @override
  String get errorReservedSenderCannotBidMessage =>
      'Vous avez déjà un colis réservé sur ce trajet. Retrouvez-le dans vos activités.';

  @override
  String get errorCannotBidOwnAnnouncementTitle => 'Votre propre trajet';

  @override
  String get errorCannotBidOwnAnnouncementMessage =>
      'Vous ne pouvez pas envoyer un colis sur votre propre trajet.';

  @override
  String get errorDepartureTimePassedTitle => 'Heure de départ passée';

  @override
  String get errorDepartureTimePassedMessage =>
      'L\'heure de départ choisie est déjà passée. Choisissez une heure à venir.';

  @override
  String get errorHandoverDeadlineInPastTitle => 'Date limite passée';

  @override
  String get errorHandoverDeadlineInPastMessage =>
      'La date limite de dépôt des colis est déjà passée. Choisissez une date à venir.';

  @override
  String get errorInvalidDepartureDateTitle => 'Date de départ passée';

  @override
  String get errorInvalidDepartureDateMessage =>
      'La date de départ ne peut pas être dans le passé.';

  @override
  String get errorHandoverAfterDepartureTitle => 'Date limite après le départ';

  @override
  String get errorHandoverAfterDepartureMessage =>
      'La date limite de dépôt doit précéder le départ du voyageur.';

  @override
  String tripEditMobileMoneyCurrencyLockedNotice(String tripCurrency) {
    return 'Ce trajet est publié en $tripCurrency et sa devise ne change plus. Le mobile money reçoit des francs CFA : pour l\'accepter, publiez un nouveau trajet en XOF ou XAF.';
  }

  @override
  String get moneyChannelMobileMoney => 'Mobile Money';

  @override
  String get scanOfflineQueueRetryNow => 'Réessayer maintenant';

  @override
  String get negotiationCashDealConfirmedTitle => 'Accord conclu';

  @override
  String negotiationCashDealConfirmedMessage(String amount) {
    return 'Vous paierez $amount en espèces au voyageur, à la remise du colis. Il règle de son côté les frais de service Yadony pour confirmer l\'envoi.';
  }

  @override
  String get negotiationThreadSeeParcelButton => 'Voir le colis';

  @override
  String get negotiationThreadCounterSameAmountHint =>
      'Indiquez ici votre nouveau prix : c\'est ce montant qui est proposé, pas celui écrit dans le message.';

  @override
  String listingPreviewCurrencyValue(String currencyName, String currencyCode) {
    return 'Devise : $currencyName ($currencyCode)';
  }

  @override
  String get ratingPendingPillLabel => 'À noter';

  @override
  String get tripEditCurrencyLockedHint =>
      'La devise ne peut plus changer : ce trajet a déjà des demandes.';

  @override
  String get errorTripCurrencyLockedTitle => 'Devise figée';

  @override
  String get errorTripCurrencyLockedMessage =>
      'Ce trajet vient de recevoir une demande : sa devise ne peut plus changer. La devise d\'origine a été remise.';

  @override
  String get errorCurrencyUnsupportedTitle => 'Devise non prise en charge';

  @override
  String get errorCurrencyUnsupportedMessage =>
      'Cette devise n\'est pas disponible pour un trajet. Choisissez-en une autre.';

  @override
  String get bidDetailCancelledContactWindowHint =>
      'Vous pouvez encore vous appeler pendant 48 h après l\'annulation.';

  @override
  String negotiationThreadCounterNetAmountLabel(String symbol) {
    return 'Ce que vous recevrez ($symbol)';
  }

  @override
  String negotiationThreadCounterSenderWillPay(String amount) {
    return 'L\'expéditeur paiera $amount';
  }

  @override
  String get errorCounterAmountAmbiguousTitle => 'Montant à préciser';

  @override
  String get errorCounterAmountAmbiguousMessage =>
      'Votre contre-proposition n\'a pas pu être lue. Saisissez à nouveau le montant.';

  @override
  String get errorCounterNetTravelerOnlyTitle => 'Montant non accepté';

  @override
  String get errorCounterNetTravelerOnlyMessage =>
      'Proposez le prix total que vous paierez, frais Yadony inclus.';

  @override
  String get errorMessagingMutedTitle => 'Messagerie suspendue';

  @override
  String get errorMessagingMutedMessage =>
      'Votre messagerie est temporairement suspendue. Envoyez votre prix sans message.';

  @override
  String get errorCounterSameAmountTitle => 'Même montant';

  @override
  String get errorCounterSameAmountMessage =>
      'Ce montant est identique à la dernière proposition : acceptez-la ou changez le prix.';

  @override
  String get requestMyNegotiationYourTurn => 'Votre tour';

  @override
  String get requestMyNegotiationPending => 'Proposition en attente';

  @override
  String get activityFlightAlertsTitle => 'Alertes prix vols';

  @override
  String get activityFlightAlertsEmpty => 'Être prévenu d\'une baisse de prix';

  @override
  String activityFlightAlertsActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alertes actives',
      one: '1 alerte active',
      zero: 'Aucune alerte active',
    );
    return '$_temp0';
  }

  @override
  String activityFlightAlertsHitFlights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vols',
      one: '1 vol',
    );
    return '$_temp0';
  }

  @override
  String activityFlightAlertsHitMany(int count, String price) {
    return '$count alertes · dès $price';
  }

  @override
  String get activityFlightAlertsBestSeen => 'meilleur prix vu';

  @override
  String get activityFlightAlertsCreate => 'Créer';

  @override
  String flightsAlertBelowBy(String amount) {
    return '−$amount sous votre prix';
  }

  @override
  String get flightsAlertAtYourPrice => 'à votre prix';

  @override
  String flightsAlertMaxShort(String price) {
    return 'max $price';
  }

  @override
  String flightsAlertResultHit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vols sous votre prix',
      one: '1 vol sous votre prix',
    );
    return '$_temp0';
  }

  @override
  String get flightsAlertResultHitNoCount => 'Sous votre prix';

  @override
  String flightsAlertCheckedAgo(String ago) {
    return 'vérifiée $ago';
  }

  @override
  String flightsAlertResultAbove(String price) {
    return 'Meilleur prix du moment, encore au-dessus de $price';
  }

  @override
  String get flightsAlertResultNoFlight => 'Aucun vol trouvé pour l\'instant';

  @override
  String get flightsAlertResultPaused => 'En pause : plus de vérification';

  @override
  String get flightsAlertSeeOffers => 'Voir';

  @override
  String get flightsAlertSeeFlights => 'Voir les vols';

  @override
  String get flightsAlertOffersTitleAll => 'Vols de votre alerte';

  @override
  String flightsAlertOffersNoneBelow(String price) {
    return 'Aucun vol sous votre prix pour l\'instant, le moins cher est à $price';
  }

  @override
  String get flightsAlertOffersAboveTitle => 'Au-dessus de votre prix';

  @override
  String flightsAlertAboveBy(String amount) {
    return '+$amount au-dessus';
  }

  @override
  String get flightsAlertOffersTitle => 'Vols trouvés';

  @override
  String flightsAlertOffersBanner(int count, String price) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vols sous votre prix, le moins cher à $price',
      one: '1 vol sous votre prix, à $price',
    );
    return '$_temp0';
  }

  @override
  String flightsAlertOffersMax(String price) {
    return 'prix max $price';
  }

  @override
  String get flightsAlertOffersEmptyTitle =>
      'Plus de vol sous votre prix pour l\'instant';

  @override
  String get flightsAlertOffersEmptyBody =>
      'Les prix ont bougé depuis la dernière vérification. On continue de surveiller et on vous prévient dès qu\'un vol repasse dessous.';

  @override
  String get flightsAlertOffersNoFlightTitle =>
      'Aucun vol trouvé pour l\'instant';

  @override
  String get flightsAlertOffersNoFlightBody =>
      'Aucun prix disponible pour ce trajet et ces dates chez nos partenaires. On continue de surveiller et on vous prévient dès qu\'un vol passe sous votre prix.';

  @override
  String get flightsAlertOffersMoreTitle => 'Plus de vols sur Aviasales';

  @override
  String get flightsAlertOffersMoreBody =>
      'Toutes les compagnies, prix du moment, au premier jour de votre période.';

  @override
  String activityFlightAlertsBelowByTicket(String amount) {
    return '−$amount\nsous votre prix';
  }

  @override
  String get flightsAlertOffersMoreBodyCheapest =>
      'Toutes les compagnies, prix du moment, à la date du vol le moins cher.';

  @override
  String get flightsAlertOffersMoreBodyTomorrow =>
      'Toutes les compagnies, prix du moment, à partir de demain.';

  @override
  String get formDraftExitTitle => 'Garder votre saisie ?';

  @override
  String get formDraftExitMessage =>
      'Enregistrez-la en brouillon pour la reprendre plus tard sur ce téléphone, à l\'étape où vous en êtes.';

  @override
  String get formDraftExitSave => 'Enregistrer le brouillon';

  @override
  String get formDraftExitDiscard => 'Quitter sans enregistrer';

  @override
  String get formDraftExitStay => 'Continuer la saisie';

  @override
  String get formDraftSaveTooltip => 'Enregistrer en brouillon';

  @override
  String get formDraftSavedMessage =>
      'Brouillon enregistré. Vous le retrouverez en revenant publier.';

  @override
  String get formDraftSaveFailedMessage =>
      'Le brouillon n\'a pas pu être enregistré sur ce téléphone.';

  @override
  String get formDraftNothingToSaveMessage =>
      'Rien à enregistrer pour l\'instant.';

  @override
  String get publishCommitmentCheckboxTrip =>
      'J\'ai lu et j\'ai pris connaissance de mes engagements en tant que voyageur.';

  @override
  String get publishCommitmentCheckboxParcel =>
      'J\'ai lu et j\'ai pris connaissance de mes engagements en tant qu\'expéditeur.';

  @override
  String publishCommitmentsIntro(int count) {
    return 'En publiant, vous vous engagez à respecter les CGU de Yadony. Voici l\'essentiel, en $count points.';
  }

  @override
  String publishCommitmentLockedHint(int count) {
    return '**Faites défiler jusqu\'en bas** pour lire les $count engagements : la case à cocher se débloque ensuite.';
  }

  @override
  String publishCommitmentArticle(String refs) {
    return 'Art. $refs';
  }

  @override
  String get publishCommitmentReadTerms => 'Lire les CGU en entier';

  @override
  String get publishIntroNoCardTrip =>
      '**Aucune carte à enregistrer** pour publier.';

  @override
  String get publishIntroNoPaymentParcel => '**Rien à payer pour publier.**';

  @override
  String get publishCommitmentTripGroupBefore => 'Avant de partir';

  @override
  String get publishCommitmentTripGroupDuring => 'Pendant le transport';

  @override
  String get publishCommitmentTripGroupMoney => 'Paiement, litiges et impôts';

  @override
  String get publishCommitmentParcelGroupParcel => 'Votre colis';

  @override
  String get publishCommitmentParcelGroupHandover => 'Remise et livraison';

  @override
  String get publishCommitmentParcelGroupLiability =>
      'Responsabilité et litiges';

  @override
  String get publishCommitmentTrip01 =>
      'Publier des informations **exactes** : trajet, date, kilos, prix, lieux de remise.';

  @override
  String get publishCommitmentTrip02 =>
      'Lire la **déclaration complète** de l\'expéditeur avant d\'accepter un colis.';

  @override
  String get publishCommitmentTrip03 =>
      'N\'accepter que des **contenus autorisés** : refuser tout article interdit ou soumis à autorisation, dans le pays de départ, de transit ou d\'arrivée.';

  @override
  String get publishCommitmentTrip04 =>
      'Respecter la **date et l\'itinéraire** annoncés. Si vous annulez, restituer les colis déjà remis avec le code de retour : sans lui, votre compte reste bloqué.';

  @override
  String get publishCommitmentTrip05 =>
      'Transporter le colis **vous-même**, sans le confier à un tiers.';

  @override
  String get publishCommitmentTrip06 =>
      'À la remise, **vérifier le contenu**, scanner le QR et prendre la photo géolocalisée. Refuser tout colis non conforme.';

  @override
  String get publishCommitmentTrip07 =>
      'Scanner **chaque étape** : départ, transit, arrivée. Chaque scan est horodaté et géolocalisé.';

  @override
  String get publishCommitmentTrip08 =>
      'Être **responsable du colis** du scan de départ jusqu\'à la confirmation de livraison, à hauteur de la valeur déclarée.';

  @override
  String get publishCommitmentTrip09 =>
      'Remettre le colis **au bon destinataire**, en main propre, qui confirme avec son code de livraison.';

  @override
  String get publishCommitmentTrip10 =>
      'Ne **jamais** demander ni accepter de paiement ou de contact hors de Yadony (sauf espèces convenues dans l\'application).';

  @override
  String get publishCommitmentTrip11 =>
      'Régler la **commission Yadony** quand le colis est payé en espèces : elle est prélevée sur votre portefeuille ou votre carte à l\'acceptation.';

  @override
  String get publishCommitmentTrip12 =>
      'Accepter qu\'en cas de litige, Yadony **tranche sur preuves** (scans, photos, messages, déclaration signée), sous 72 h.';

  @override
  String get publishCommitmentTrip13 =>
      'Rester **courtois** : aucun propos haineux, harcèlement ou menace. Tolérance zéro.';

  @override
  String get publishCommitmentTrip14 =>
      'Déclarer **vos revenus** : vous restez seul responsable de votre fiscalité.';

  @override
  String get publishCommitmentTrip15 =>
      'Savoir que Yadony est un **intermédiaire**, pas un transporteur : elle ne répond ni du contenu des colis ni des dommages pendant le transport.';

  @override
  String get publishCommitmentParcel01 =>
      'N\'envoyer que des **contenus licites** et autorisés, dans tous les pays concernés (départ, transit, arrivée).';

  @override
  String get publishCommitmentParcel02 =>
      'Aucun **objet interdit** : drogues, armes, batteries externes, espèces et moyens de paiement, or et bijoux de valeur, contrefaçons, animaux, documents officiels.';

  @override
  String get publishCommitmentParcel03 =>
      'Décrire **honnêtement** le contenu et sa valeur déclarée (500 € maximum). Déclarer les marchandises destinées à la revente.';

  @override
  String get publishCommitmentParcel04 =>
      'Joindre des **photos fidèles** et emballer soigneusement.';

  @override
  String get publishCommitmentParcel05 =>
      'Signer l\'**avertissement** sur les produits interdits : la signature est conservée comme preuve.';

  @override
  String get publishCommitmentParcel06 =>
      'Indiquer les **coordonnées exactes** du destinataire et le prévenir de l\'arrivée du colis.';

  @override
  String get publishCommitmentParcel07 =>
      'Être **présent à la remise**. Le voyageur peut refuser un colis non conforme : vous êtes alors remboursé.';

  @override
  String get publishCommitmentParcel08 =>
      'Demander au destinataire de **confirmer la réception** avec son code, uniquement une fois le colis reçu.';

  @override
  String get publishCommitmentParcel09 =>
      'Ne **jamais** payer ni échanger de contacts hors de Yadony (sauf espèces convenues dans l\'application).';

  @override
  String get publishCommitmentParcel10 =>
      'Prendre en charge les **droits et taxes de douane**. Le voyageur reste libre de refuser le colis.';

  @override
  String get publishCommitmentParcel11 =>
      'Assumer **seul** toute fausse déclaration, y compris en cas de poursuites douanières ou pénales.';

  @override
  String get publishCommitmentParcel12 =>
      'Signaler un problème **sous 48 h** après la livraison, ou un colis non livré sous 15 jours après la date prévue, depuis l\'application.';

  @override
  String get publishCommitmentParcel13 =>
      'Savoir que la **garantie est limitée** : 50 € par incident au plus, dans la limite de la valeur déclarée. Sont exclus : contenu non déclaré ou interdit, photo de livraison géolocalisée absente, litige hors délai.';

  @override
  String get publishCommitmentParcel14 =>
      'Fournir des **preuves** en cas de litige : 3 litiges sans preuve entraînent une suspension automatique.';

  @override
  String get publishCommitmentParcel15 =>
      'Savoir que Yadony est un **intermédiaire**, pas un transporteur. Rester courtois : tolérance zéro.';

  @override
  String get publishCommitmentAcceptFailed =>
      'Votre accord n\'a pas pu être enregistré. Vérifiez votre connexion et réessayez.';

  @override
  String get publishCommitmentOutdated =>
      'Vos engagements ont été mis à jour. Relisez-les avant de continuer.';

  @override
  String get publishDraftsTitleTrip => 'Terminer un trajet commencé ?';

  @override
  String get publishDraftsTitleParcel => 'Terminer une demande commencée ?';

  @override
  String get publishDraftsSubtitle =>
      'Reprenez un brouillon là où vous l\'avez laissé, ou repartez de zéro.';

  @override
  String get publishDraftsNewTrip => 'Créer un nouveau trajet';

  @override
  String get publishDraftsNewParcel => 'Créer une nouvelle demande';

  @override
  String publishDraftLocalStatus(int step, int total, String savedAt) {
    return 'En cours sur ce téléphone · étape $step sur $total · $savedAt';
  }

  @override
  String get publishDraftServerStatus => 'Brouillon complet, prêt à publier';

  @override
  String publishDraftRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get publishDraftNoCity => 'Ville à choisir';

  @override
  String get tripSeriesCardTitle => 'Vous faites ce trajet souvent ?';

  @override
  String get tripSeriesCardBody =>
      'Choisissez d\'autres dates : on prépare le même trajet pour chacune, avec les mêmes villes, kilos, prix et adresses.';

  @override
  String get tripSeriesCardCta => 'Rendre ce trajet récurrent';

  @override
  String get tripSeriesCardHint => 'Choisir d\'autres dates';

  @override
  String tripSeriesCardDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres dates ajoutées',
      one: '1 autre date ajoutée',
    );
    return '$_temp0';
  }

  @override
  String get tripSeriesSheetTitle => 'Quand refaites-vous ce trajet ?';

  @override
  String tripSeriesSheetSubtitle(String from, String to) {
    return '$from → $to, même heure de départ. Touchez les jours à ajouter.';
  }

  @override
  String tripSeriesSourceLegend(String date) {
    return '$date : le trajet que vous venez de publier.';
  }

  @override
  String get tripSeriesMaxHint => '12 dates au maximum.';

  @override
  String get tripSeriesPrevMonth => 'Mois précédent';

  @override
  String get tripSeriesNextMonth => 'Mois suivant';

  @override
  String get tripSeriesPickDates => 'Choisissez au moins une date';

  @override
  String tripSeriesPublishCta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Publier $count trajets',
      one: 'Publier 1 trajet',
    );
    return '$_temp0';
  }

  @override
  String tripSeriesDraftCta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Créer $count brouillons',
      one: 'Créer 1 brouillon',
    );
    return '$_temp0';
  }

  @override
  String get tripSeriesErrorDraftLimit =>
      'Limite de brouillons atteinte. Publiez ou supprimez d\'abord un brouillon.';

  @override
  String get tripSeriesErrorKyc =>
      'Vérifiez votre identité pour publier ces trajets, ou créez des brouillons.';

  @override
  String get tripSeriesErrorProLimit => 'Limite de trajets du mois atteinte.';

  @override
  String get tripSeriesErrorGpProPending =>
      'Votre demande GP Pro est en cours d\'examen. Vous pouvez créer des brouillons en attendant.';

  @override
  String get tripSeriesErrorStripe =>
      'Configurez vos paiements par carte pour publier ces trajets, ou créez des brouillons.';

  @override
  String get tripSeriesErrorGeneric =>
      'Impossible d\'ajouter ces dates pour le moment. Réessayez.';

  @override
  String tripSeriesBadgePublished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets publiés',
      one: '1 trajet publié',
    );
    return '$_temp0';
  }

  @override
  String tripSeriesBadgeDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count brouillons créés',
      one: '1 brouillon créé',
    );
    return '$_temp0';
  }

  @override
  String tripSeriesSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates n\'ont pas pu être ajoutées.',
      one: '1 date n\'a pas pu être ajoutée.',
    );
    return '$_temp0';
  }

  @override
  String get tripTemplateOfferTitle => 'En faire un modèle de trajet ?';

  @override
  String get tripTemplateOfferBody =>
      'La prochaine fois, touchez « Publier un trajet » et retrouvez-le prêt : il ne restera qu\'à choisir la date.';

  @override
  String get tripTemplateNameLabel => 'Nom du modèle';

  @override
  String get tripTemplateSaveCta => 'Enregistrer le modèle';

  @override
  String get tripTemplateSkip => 'Non merci';

  @override
  String get tripTemplateSaved => 'Modèle enregistré';

  @override
  String get tripTemplateSaveFailed =>
      'Impossible d\'enregistrer le modèle. Réessayez.';

  @override
  String get publishSectionDrafts => 'À terminer';

  @override
  String get publishSectionTemplates => 'Mes modèles';

  @override
  String get publishTemplatesTitle => 'Partir d\'un modèle ?';

  @override
  String get publishTemplatesSubtitle =>
      'Choisissez un modèle, il ne restera qu\'à choisir la date. Ou créez un nouveau trajet.';

  @override
  String get publishTemplateUse => 'Utiliser';

  @override
  String publishDraftSeriesTitle(String from, String to, int count) {
    return '$from → $to · $count dates';
  }

  @override
  String get publishDraftSeriesStatus => 'Brouillons prêts à publier';

  @override
  String get flightsPassengersLabel => 'Passagers';

  @override
  String flightsPassengersAdults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adultes',
      one: '1 adulte',
    );
    return '$_temp0';
  }

  @override
  String flightsPassengersChildren(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enfants',
      one: '1 enfant',
    );
    return '$_temp0';
  }

  @override
  String flightsPassengersInfants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bébés',
      one: '1 bébé',
    );
    return '$_temp0';
  }

  @override
  String get flightsPassengersSheetTitle => 'Qui voyage ?';

  @override
  String get flightsPassengersAdultsTitle => 'Adultes';

  @override
  String get flightsPassengersAdultsHint => '12 ans et plus';

  @override
  String get flightsPassengersChildrenTitle => 'Enfants';

  @override
  String get flightsPassengersChildrenHint => 'De 2 à 11 ans';

  @override
  String get flightsPassengersInfantsTitle => 'Bébés';

  @override
  String get flightsPassengersInfantsHint => 'Moins de 2 ans';

  @override
  String get flightsPassengersRules =>
      '9 passagers au maximum, un bébé par adulte.';

  @override
  String get flightsPassengersPriceNote =>
      'Les prix affichés restent par adulte. Le prix final pour tous les passagers s\'affiche sur Aviasales.';

  @override
  String get flightsPassengersValidate => 'Valider';

  @override
  String flightsPassengersDecrease(String category) {
    return '$category, un de moins';
  }

  @override
  String flightsPassengersIncrease(String category) {
    return '$category, un de plus';
  }

  @override
  String get flightsPricePerAdult => 'par adulte';

  @override
  String flightsPriceTotalFor(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $total pour $count pers.',
    );
    return '$_temp0';
  }

  @override
  String get flightsPriceFinalOnPartner => 'Prix final sur Aviasales';

  @override
  String get parcelLinkTitle => 'Colis';

  @override
  String get parcelLinkNotLinkedTitle =>
      'Ce colis n\'est pas lié à votre compte';

  @override
  String get parcelLinkNotLinkedBody =>
      'Si vous devez le récupérer, demandez à l\'expéditeur d\'indiquer votre numéro, ou écrivez au support.';

  @override
  String get parcelLinkRetry => 'Réessayer';

  @override
  String get assistantTranscriptYou => 'Vous';

  @override
  String get assistantTranscriptAssistant => 'Assistant';

  @override
  String get assistantTranscriptHeader => 'Échange avec l\'assistant :';

  @override
  String get assistantEscalationDefaultSubject =>
      'Question depuis l\'assistant';

  @override
  String get assistantTitle => 'Assistant Yadony';

  @override
  String get assistantBadge => 'IA';

  @override
  String get assistantSubtitle => 'Répond sur le fonctionnement de l\'app';

  @override
  String get assistantWelcome =>
      'Bonjour ! Je suis l\'assistant de Yadony. Posez-moi une question sur l\'app : je vous explique et je vous emmène au bon écran.';

  @override
  String get assistantDisclaimer =>
      'Je suis une IA et je peux me tromper. Je peux retrouver vos colis ; pour un paiement ou votre compte, un membre de l\'équipe vous répond. Ne saisissez pas de données personnelles.';

  @override
  String get assistantSuggestionsTitle => 'Questions fréquentes';

  @override
  String get assistantSuggestion1 => 'Comment envoyer un colis ?';

  @override
  String get assistantSuggestion2 => 'Comment proposer un trajet ?';

  @override
  String get assistantSuggestion3 => 'Quand le voyageur est-il payé ?';

  @override
  String get assistantSuggestion4 => 'Comment vérifier mon identité ?';

  @override
  String get assistantSuggestion5 => 'Où est mon colis ?';

  @override
  String get assistantParcelChoices => 'Vos colis';

  @override
  String get assistantParcelFallback => 'Colis';

  @override
  String get assistantParcelRoleSender => 'Votre envoi';

  @override
  String get assistantParcelRoleTraveler => 'Vous le transportez';

  @override
  String get assistantParcelRoleRecipient => 'À recevoir';

  @override
  String get assistantParcelStatusPending => 'En attente du voyageur';

  @override
  String get assistantInputHint => 'Posez votre question…';

  @override
  String get assistantSend => 'Envoyer';

  @override
  String assistantGoTo(String label) {
    return 'Y aller : $label';
  }

  @override
  String get assistantThumbUp => 'Réponse utile';

  @override
  String get assistantThumbDown => 'Réponse pas utile';

  @override
  String get assistantTalkToHuman => 'Parler à un humain';

  @override
  String get assistantEscalationTitle => 'Besoin qu\'on regarde votre compte ?';

  @override
  String get assistantEscalationBody =>
      'L\'équipe Yadony reçoit votre question et cet échange. Vous retrouverez sa réponse dans Messages, conversation Yadony Support.';

  @override
  String get assistantEscalate => 'Écrire à l\'équipe';

  @override
  String get assistantEscalationFailed =>
      'Le message n\'est pas parti. Réessayez.';

  @override
  String get assistantError =>
      'Je n\'ai pas pu répondre. Vérifiez votre connexion.';

  @override
  String get assistantRetry => 'Réessayer';

  @override
  String get assistantQuota =>
      'Vous avez posé beaucoup de questions aujourd\'hui. Réessayez demain, ou écrivez à l\'équipe.';

  @override
  String get assistantTyping => 'L\'assistant écrit';

  @override
  String get assistantMenu => 'Plus d\'options';

  @override
  String get assistantReset => 'Nouvelle conversation';

  @override
  String get assistantOpen => 'Ouvrir l\'assistant';

  @override
  String assistantQuotaWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il vous reste $count questions aujourd\'hui. Ensuite, l\'équipe peut prendre le relais.',
      one:
          'Il vous reste 1 question aujourd\'hui. Ensuite, l\'équipe peut prendre le relais.',
      zero:
          'C\'était votre dernière question pour aujourd\'hui. Réessayez demain, ou écrivez à l\'équipe.',
    );
    return '$_temp0';
  }

  @override
  String assistantCharCount(int count) {
    return '$count/500';
  }

  @override
  String get assistantUnavailable =>
      'L\'assistant n\'est pas disponible pour le moment. Vous pouvez écrire à l\'équipe.';

  @override
  String get assistantHintTitle => 'Une question sur l\'app ?';

  @override
  String get assistantHintBody =>
      'Je vous guide jusqu\'au bon écran. Glissez-moi où vous voulez.';

  @override
  String get assistantMascotteGreeting => 'Comment puis-je vous aider ?';

  @override
  String get maintenanceTitle => 'Yadony est en maintenance';

  @override
  String get maintenanceDefaultMessage =>
      'Nous améliorons l\'application. Revenez un peu plus tard : vos colis, trajets et paiements sont en sécurité.';

  @override
  String maintenanceEstimatedEnd(String time) {
    return 'Retour prévu vers $time';
  }

  @override
  String get maintenanceAutoReopen =>
      'Cette page se fermera toute seule dès que Yadony sera de nouveau disponible.';

  @override
  String get maintenanceRetry => 'Réessayer';

  @override
  String get gpProBadgeLabel => 'GP Pro';

  @override
  String get gpProBadgeSemantics =>
      'Badge GP Pro, voyageur régulier vérifié par Yadony';

  @override
  String get gpProInfoTitle => 'Qu\'est-ce qu\'un GP Pro ?';

  @override
  String get gpProInfoBody =>
      'Un GP Pro est un voyageur professionnel. Son profil, avec sa raison sociale et son numéro d\'entreprise, a été examiné par l\'équipe Yadony. Ce badge est différent de l\'abonnement PRO et de l\'identité vérifiée : il n\'est ni payant ni automatique.';

  @override
  String get gpProScreenTitle => 'GP Pro';

  @override
  String get gpProFailureTitle => 'Impossible de charger votre statut GP Pro';

  @override
  String get gpProFailureBody => 'Vérifiez votre connexion, puis réessayez.';

  @override
  String get gpProUnavailableTitle => 'Indisponible pour le moment';

  @override
  String get gpProUnavailableBody =>
      'La demande de badge GP Pro n\'est pas accessible pour le moment. Réessayez plus tard.';

  @override
  String get gpProIntroTitle => 'Devenir GP Pro';

  @override
  String get gpProIntroBody =>
      'Vous transportez des colis à titre professionnel ? Indiquez votre entreprise et demandez le badge GP Pro. L\'équipe Yadony examine chaque demande.';

  @override
  String get gpProKycTitle => 'Vérifiez d\'abord votre identité';

  @override
  String get gpProKycBody =>
      'Le badge GP Pro est réservé aux voyageurs dont l\'identité est vérifiée. Vérifiez la vôtre, puis revenez faire votre demande.';

  @override
  String get gpProKycCta => 'Vérifier mon identité';

  @override
  String get gpProFrequencyLabel => 'À quelle fréquence voyagez-vous ?';

  @override
  String get gpProFrequencyWeekly => 'Chaque semaine';

  @override
  String get gpProFrequencyTwiceAMonth => 'Deux fois par mois';

  @override
  String get gpProFrequencyMonthly => 'Une fois par mois';

  @override
  String get gpProFrequencyLessOften => 'Moins souvent';

  @override
  String get gpProPiecesTitle => 'Justificatifs (facultatif)';

  @override
  String get gpProPiecesHint =>
      'Ils aident l\'équipe à examiner votre demande. Images seulement, 4 au plus.';

  @override
  String get gpProPiecesPrivacy =>
      'Vos documents servent uniquement à examiner votre demande. Ils sont supprimés dès que nous avons décidé.';

  @override
  String get gpProAddPiece => 'Ajouter un justificatif';

  @override
  String get gpProPieceTypeTitle => 'Quel justificatif ?';

  @override
  String get gpProPieceSourceTitle => 'Ajouter une image';

  @override
  String get gpProDocTypeBusinessRegistration =>
      'Registre d\'entreprise (Kbis, SIRET, NINEA, RCCM…)';

  @override
  String get gpProDocTypeTravelProof => 'Billet ou carte d\'embarquement';

  @override
  String get gpProDocTypeSocialProfile => 'Capture d\'un réseau social';

  @override
  String get gpProDocTypeOther => 'Autre document';

  @override
  String get gpProPieceUploading => 'Envoi en cours…';

  @override
  String get gpProPieceReady => 'Ajouté';

  @override
  String get gpProPieceFailed => 'Échec de l\'envoi, retirez-le';

  @override
  String get gpProRemovePiece => 'Retirer ce justificatif';

  @override
  String get gpProSubmit => 'Envoyer ma demande';

  @override
  String get gpProCancel => 'Annuler ma demande';

  @override
  String get gpProCancelDialogTitle => 'Annuler votre demande ?';

  @override
  String get gpProCancelDialogBody =>
      'Votre demande et vos justificatifs seront supprimés. Vous pourrez en faire une nouvelle plus tard.';

  @override
  String get gpProCancelDialogConfirm => 'Annuler la demande';

  @override
  String get gpProCancelDialogKeep => 'Garder ma demande';

  @override
  String get gpProRestart => 'Refaire une demande';

  @override
  String get gpProPendingTitle => 'En cours d\'examen';

  @override
  String get gpProPendingBody =>
      'L\'équipe Yadony examine votre demande. Vous serez prévenu dès qu\'elle aura décidé.';

  @override
  String get gpProAwaitingKycTitle => 'En attente de votre identité';

  @override
  String get gpProAwaitingKycBody =>
      'Votre demande partira dès que votre identité sera vérifiée';

  @override
  String get gpProActiveTitle => 'Vous êtes GP Pro';

  @override
  String get gpProActiveBody =>
      'Votre badge apparaît à côté de votre nom sur vos trajets, votre profil et vos conversations.';

  @override
  String get gpProRejectedTitle => 'Refusée';

  @override
  String get gpProRejectedBody =>
      'Votre demande n\'a pas été acceptée. Vous pouvez en faire une nouvelle.';

  @override
  String get gpProRevokedTitle => 'Retiré';

  @override
  String get gpProRevokedBody =>
      'L\'équipe Yadony a retiré votre badge GP Pro. Vous pouvez faire une nouvelle demande.';

  @override
  String gpProReason(String reason) {
    return 'Motif : $reason';
  }

  @override
  String get gpProSummaryFrequency => 'Fréquence';

  @override
  String get gpProSummaryCommercialName => 'Raison sociale';

  @override
  String get gpProErrorNetwork =>
      'Connexion impossible. Vérifiez votre réseau, puis réessayez.';

  @override
  String get gpProErrorTooManyDocuments =>
      '4 justificatifs au plus par demande.';

  @override
  String get gpProErrorDocumentInvalid =>
      'Ce justificatif n\'est pas accepté. Envoyez une image de 5 Mo au plus.';

  @override
  String get gpProErrorStorageUnavailable =>
      'Les justificatifs sont momentanément indisponibles. Réessayez plus tard.';

  @override
  String get gpProErrorKycRequired =>
      'Vérifiez d\'abord votre identité pour envoyer votre demande.';

  @override
  String get gpProErrorGeneric => 'Une erreur est survenue. Réessayez.';

  @override
  String get aiFormDraftEntryTitle => 'Dites-le, on remplit pour vous';

  @override
  String get aiFormDraftEntryBodyTrip =>
      'Décrivez votre trajet à voix haute. L\'IA prépare le formulaire, vous vérifiez avant de publier.';

  @override
  String get aiFormDraftEntryBodyPackage =>
      'Décrivez votre envoi à voix haute. L\'IA prépare le formulaire, vous vérifiez avant de publier.';

  @override
  String get aiFormDraftEntrySubtitle => 'L\'IA prépare le formulaire.';

  @override
  String get aiFormDraftEntryCta => 'Créer avec l\'IA';

  @override
  String get aiConsentTitle => 'Assistant IA : votre accord';

  @override
  String get aiConsentIntro =>
      'L\'assistant et « Créer avec l\'IA » s\'appuient sur un fournisseur d\'intelligence artificielle extérieur à Yadony. Avant la première utilisation, voici ce qui lui est envoyé.';

  @override
  String get aiConsentPointSent =>
      'Votre question et la conversation en cours, ou le texte que vous dictez ou saisissez pour remplir un formulaire.';

  @override
  String get aiConsentPointParcel =>
      'Si vous demandez où en est un colis : son trajet, son étape et l\'état du paiement.';

  @override
  String get aiConsentPointNotSent =>
      'Jamais votre nom, votre numéro de téléphone, votre e-mail ni le numéro de suivi de vos colis.';

  @override
  String get aiConsentPointProvider =>
      'Fournisseur actuel : Anthropic (modèle Claude), aux États-Unis. Vos messages sont donc transférés hors de l\'Union européenne.';

  @override
  String get aiConsentPointStorage =>
      'Yadony ne conserve pas vos conversations. N\'y écrivez pas de données personnelles.';

  @override
  String get aiConsentRefuseNote =>
      'Si vous refusez, rien n\'est envoyé et vous pouvez toujours écrire à l\'équipe Yadony depuis le support.';

  @override
  String get aiConsentPrivacyLink => 'Lire la politique de confidentialité';

  @override
  String get aiConsentAccept => 'Accepter et continuer';

  @override
  String get aiConsentDecline => 'Refuser';

  @override
  String get aiFormDraftSheetTitleTrip => 'Créer un trajet avec l\'IA';

  @override
  String get aiFormDraftSheetTitlePackage => 'Envoyer avec l\'IA';

  @override
  String get aiFormDraftWelcomeTrip =>
      'Racontez-moi votre trajet : d\'où vous partez, où vous allez, quand, combien de kilos, votre prix et comment vous voulez être payé.';

  @override
  String get aiFormDraftWelcomePackage =>
      'Racontez-moi votre envoi : d\'où à où, vers quelle date, le poids, ce qu\'il contient, votre budget et comment vous payez.';

  @override
  String get aiFormDraftListening => 'J\'écoute… appuyez pour envoyer';

  @override
  String get aiFormDraftLiveTranscript => 'Transcription en direct';

  @override
  String get aiFormDraftInputHint => 'Votre réponse';

  @override
  String get aiFormDraftSend => 'Envoyer';

  @override
  String get aiFormDraftMicStart => 'Parler';

  @override
  String get aiFormDraftMicUnavailable =>
      'Activez le micro dans les réglages pour parler.';

  @override
  String get aiFormDraftUnderstoodTitle => 'Déjà compris';

  @override
  String get aiFormDraftChipGrid => 'Mes prix par article';

  @override
  String get aiFormDraftChipDirect => 'Sans escale';

  @override
  String aiFormDraftChipTolerance(int days) {
    return '± $days j';
  }

  @override
  String get aiFormDraftMissingRoute => 'Trajet ?';

  @override
  String get aiFormDraftMissingDate => 'Date ?';

  @override
  String get aiFormDraftMissingTime => 'Heure ?';

  @override
  String get aiFormDraftMissingTransport => 'Transport ?';

  @override
  String get aiFormDraftMissingCapacity => 'Kilos ?';

  @override
  String get aiFormDraftMissingPrice => 'Prix ?';

  @override
  String get aiFormDraftMissingPayment => 'Paiement ?';

  @override
  String get aiFormDraftMissingWeight => 'Poids ?';

  @override
  String get aiFormDraftMissingContent => 'Contenu ?';

  @override
  String get aiFormDraftMissingBudget => 'Budget ?';

  @override
  String get aiFormDraftCorrectPrompt => 'Que voulez-vous corriger ?';

  @override
  String get aiFormDraftQuestionFallback => 'Pouvez-vous préciser ?';

  @override
  String get aiFormDraftReadyTitle => 'C\'est tout bon';

  @override
  String get aiFormDraftReadyBodyTrip =>
      'Voici votre trajet. Je remplis le formulaire, vous vérifiez chaque étape avant de publier.';

  @override
  String get aiFormDraftReadyBodyPackage =>
      'Voici votre demande. Je remplis le formulaire, vous vérifiez chaque étape avant de publier.';

  @override
  String get aiFormDraftTurnLimit =>
      'Je remplis avec ce que j\'ai compris, complétez le reste dans le formulaire.';

  @override
  String get aiFormDraftSummaryDeparture => 'Départ';

  @override
  String get aiFormDraftSummaryDesiredDate => 'Date souhaitée';

  @override
  String aiFormDraftSummaryAround(String date) {
    return 'Vers le $date';
  }

  @override
  String aiFormDraftSummaryTolerance(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'à $days jours près',
      one: 'à 1 jour près',
      zero: 'date exacte',
    );
    return '$_temp0';
  }

  @override
  String get aiFormDraftSummaryCapacity => 'Capacité';

  @override
  String get aiFormDraftSummaryPrice => 'Prix';

  @override
  String get aiFormDraftSummaryGrid => 'Articles';

  @override
  String get aiFormDraftSummaryGridValue => 'Mes prix par article';

  @override
  String get aiFormDraftSummaryPayment => 'Paiement';

  @override
  String get aiFormDraftSummaryParcel => 'Colis';

  @override
  String get aiFormDraftSummaryContent => 'Contenu';

  @override
  String get aiFormDraftSummaryBudget => 'Budget';

  @override
  String get aiFormDraftSummaryPhotoHint =>
      'Ajoutez une photo de votre colis à l\'étape 2 : les voyageurs répondent plus vite.';

  @override
  String get aiFormDraftCorrect => 'Corriger quelque chose';

  @override
  String get aiFormDraftApply => 'Remplir le formulaire';

  @override
  String get aiFormDraftApplyPartial => 'Remplir avec ce qui est compris';

  @override
  String get aiFormDraftQuotaMessage =>
      'Vous avez beaucoup utilisé l\'IA aujourd\'hui, réessayez demain ou remplissez le formulaire.';

  @override
  String get aiFormDraftDegradedMessage =>
      'L\'IA ne répond pas pour le moment.';

  @override
  String get aiFormDraftNetworkError =>
      'La connexion a échoué. Vérifiez votre réseau puis réessayez.';

  @override
  String get aiFormDraftRetry => 'Réessayer';

  @override
  String get aiFormDraftWarningDepartureUnknown =>
      'Je n\'ai pas reconnu la ville de départ : choisissez-la dans le formulaire.';

  @override
  String get aiFormDraftWarningArrivalUnknown =>
      'Je n\'ai pas reconnu la ville d\'arrivée : choisissez-la dans le formulaire.';

  @override
  String get aiFormDraftWarningNoGrid =>
      'Vous n\'avez pas encore de prix par article : j\'ai mis le prix au kilo.';

  @override
  String get aiFormDraftWarningCardNotConfigured =>
      'Pour être payé par carte, terminez la configuration de vos paiements. Je vous le rappelle à l\'étape Prix.';

  @override
  String get aiFormDraftWarningCardCurrency =>
      'La carte n\'est pas proposée dans cette devise : choisissez un autre moyen de paiement.';

  @override
  String get aiFormDraftWarningMobileMoney =>
      'Le mobile money n\'est proposé qu\'en franc CFA : je ne l\'ai pas coché.';

  @override
  String get aiFormDraftWarningPlaneOnly =>
      'Seul l\'avion est proposé pour le moment : le trajet sera publié en avion.';

  @override
  String get aiFormDraftWarningBudget =>
      'Ce budget sort des montants acceptés : saisissez-le à l\'étape 3.';

  @override
  String get aiFormDraftFilledBanner =>
      'Rempli par l\'IA. Vérifiez chaque champ avant de publier.';

  @override
  String get aiFormDraftTalkAgain => 'Reparler';

  @override
  String get assistantMicListening => 'Je vous écoute… Touchez pour envoyer';

  @override
  String get assistantMicTooltipStart => 'Poser ma question à voix haute';

  @override
  String get assistantMicTooltipStop => 'Arrêter et envoyer ma question';

  @override
  String get assistantMicUnavailable =>
      'Micro indisponible : écrivez votre question.';

  @override
  String get assistantNextQuestionsTitle => 'Vous pourriez aussi demander';

  @override
  String assistantDiscoverySemantics(String text) {
    return 'À découvrir dans Yadony : $text';
  }

  @override
  String get mobileMoneyPayerSectionLabel => 'Compte qui paie';

  @override
  String get mobileMoneyCountrySearchHint => 'Rechercher un pays';

  @override
  String get mobileMoneyCountryUpcoming => 'Bientôt';

  @override
  String get mobileMoneyCountryUpcomingSubtitle =>
      'Mobile money pas encore disponible';

  @override
  String get mobileMoneyCountryUnavailableNotice =>
      'En attendant, rechargez par carte bancaire ou avec un code de recharge.';

  @override
  String get mobileMoneyCountryNotSupported =>
      'Le mobile money n\'est pas disponible pour ce pays.';

  @override
  String get mobileMoneyOperatorLabel => 'Opérateur';

  @override
  String mobileMoneyOperatorNumberLabel(String operator) {
    return 'Numéro $operator';
  }

  @override
  String mobileMoneyNumberRecognized(String operator) {
    return 'Numéro $operator reconnu';
  }

  @override
  String mobileMoneyOperatorSwitched(String operator) {
    return 'C\'est un numéro $operator : l\'opérateur a été changé.';
  }

  @override
  String get mobileMoneyNumberUnrecognized =>
      'Ce numéro n\'est reconnu par aucun opérateur de ce pays.';

  @override
  String get mobileMoneyRecognitionFailed =>
      'Vérification impossible pour le moment.';

  @override
  String get mobileMoneyOperatorNotAccepted => 'Non accepté';

  @override
  String mobileMoneyNumberOperatorNotAccepted(String operator) {
    return 'C\'est un numéro $operator, que ce voyageur n\'accepte pas.';
  }

  @override
  String mobileMoneyCountryOtherCurrency(String currency) {
    return 'Ce paiement se fait en $currency';
  }

  @override
  String get mobileMoneyPayerHelper => 'Le vôtre ou celui d\'un proche.';

  @override
  String get mobileMoneyPayParcelTitle => 'Payer le colis';

  @override
  String get mobileMoneyPaySupplementTitle => 'Payer le supplément';

  @override
  String get mobileMoneyPayAmendmentTitle => 'Payer la modification';

  @override
  String get mobileMoneyExpiredAmendment =>
      'Cette modification n\'est plus à payer : la demande a expiré ou a été close. Le colis reste tel qu\'il était.';

  @override
  String get amendmentPaidSnackbar => 'Modification payée';

  @override
  String amendmentPay(String amount) {
    return 'Payer $amount';
  }

  @override
  String get mobileMoneyOverdueBody =>
      'Si vous validez quand même dans les prochaines minutes, votre paiement sera pris en compte.';

  @override
  String get mobileMoneyPaymentFailedTitle => 'Paiement non abouti';

  @override
  String get mobileMoneyPaidToTravelerLabel => 'Versé au voyageur';

  @override
  String get mobileMoneyPaidToTravelerValue => 'À la livraison';

  @override
  String mobileMoneyOperatorAlreadyAdded(String operator) {
    return 'Vous avez déjà un compte $operator.';
  }

  @override
  String mobileMoneyPayoutNumberWrongOperator(
    String operator,
    String accountOperator,
  ) {
    return 'C\'est un numéro $operator. Saisissez un numéro $accountOperator.';
  }

  @override
  String mobileMoneyNumberNotOperator(String operator) {
    return 'Ce numéro n\'est pas un numéro $operator.';
  }

  @override
  String get walletTopupSwitchToCard => 'Recharger par carte';

  @override
  String get walletTopupMmRingCaption => 'pour valider';

  @override
  String walletTopupMmSmsSentTitle(String number) {
    return 'SMS envoyé au $number';
  }

  @override
  String get walletTopupMmSmsSentBody =>
      'Ouvrez-le et cliquez sur le lien pour valider le paiement.';

  @override
  String walletTopupMmPromptTitle(String number) {
    return 'Demande envoyée au $number';
  }

  @override
  String get walletTopupMmPromptBody =>
      'Une fenêtre s\'affiche sur votre téléphone : validez avec votre code secret.';

  @override
  String get walletTopupMmGenericBody =>
      'Validez le paiement sur votre téléphone (SMS ou fenêtre de votre opérateur).';

  @override
  String get walletTopupMmOverdueTitle => 'Pas encore validé';

  @override
  String get walletTopupMmOverdueBody =>
      'Si vous validez quand même dans les prochaines minutes, votre solde sera crédité.';

  @override
  String get walletTopupMmResend => 'Renvoyer une demande';

  @override
  String get walletTopupMmFailedTitle => 'Recharge non aboutie';

  @override
  String get walletTopupMmFromLabel => 'Depuis';

  @override
  String walletTopupMmFromValue(String operator, String last2) {
    return '$operator ••$last2';
  }

  @override
  String walletTopupFromAccount(String operator, String last2) {
    return 'Depuis $operator ••$last2';
  }

  @override
  String get walletTopupChangeAccount => 'Changer';

  @override
  String walletTopupCreditedLine(String currency) {
    return 'Crédité sur votre portefeuille $currency';
  }

  @override
  String walletTopupAmountBounds(String min, String max) {
    return 'Entre $min et $max';
  }

  @override
  String get walletTopupFailureInsufficientBalance =>
      'Solde insuffisant sur votre compte mobile money.';

  @override
  String get walletTopupFailureNotApproved =>
      'Le paiement n\'a pas été validé sur votre téléphone.';

  @override
  String get walletTopupFailurePayerLimit =>
      'Votre opérateur a refusé : plafond de paiement atteint.';

  @override
  String get walletTopupFailureInvalidNumber =>
      'Ce numéro ne peut pas payer par mobile money.';

  @override
  String get walletTopupFailureProviderUnavailable =>
      'Votre opérateur est indisponible pour le moment. Réessayez plus tard.';

  @override
  String get walletTopupFailureExpired =>
      'La demande a expiré avant d\'être validée.';

  @override
  String get walletTopupFailureOther =>
      'Le paiement a été refusé par l\'opérateur.';

  @override
  String walletTopupCreditedLineUnchanged(String currency, String active) {
    return 'Crédité sur votre portefeuille $currency. Votre portefeuille $active ne bouge pas.';
  }

  @override
  String walletTopupAmountAtLeast(String min) {
    return 'Au moins $min';
  }

  @override
  String walletTopupAmountAtMost(String max) {
    return 'Au plus $max';
  }

  @override
  String get priceGridCommissionNoticeGrid =>
      'Vous encaissez exactement votre montant : les frais de service Yadony sont payés par l\'expéditeur. En espèces, vous les avancez sur votre solde Yadony et l\'expéditeur vous les rembourse dans le paiement.';

  @override
  String priceGridSenderWillPayMessageGrid(String paid, String fee) {
    return 'L\'expéditeur paiera $paid, dont $fee de frais de service Yadony.';
  }

  @override
  String get promoIneffectiveCommissionMinimum =>
      'Ce code ne change rien sur ce montant';

  @override
  String get bidCreateServiceFeeLineLabel => 'Frais de service';

  @override
  String get faqPaymentsCommissionAGrid =>
      'Les frais de service couvrent les frais de paiement, le support, la prévention de la fraude et le développement de la plateforme. Ils dépendent du prix du transport et sont payés par l\'expéditeur. En espèces, le voyageur les avance sur son solde Yadony et l\'expéditeur les lui rembourse dans le paiement. Le montant exact est affiché avant de confirmer.';

  @override
  String bidNegotiationGridLineServiceFee(String line) {
    return '$line + frais de service';
  }

  @override
  String get bidNegotiationHeroServiceFeeIncluded => 'Frais de service compris';

  @override
  String get bidDetailRequestSupplementLabel => 'Demander un supplément';

  @override
  String get bidDetailRequestSupplementSubtitle =>
      'Le colis vaut plus que prévu : l\'expéditeur paie la différence';

  @override
  String get bidDetailScanBlockedSupplement =>
      'Un supplément attend la réponse de l\'expéditeur : le scan est bloqué.';

  @override
  String get bidDetailScanBlockedSupplementCommission =>
      'Le scan est bloqué tant que vous n\'avez pas validé le paiement de votre commission.';

  @override
  String get supplementRequestTitle => 'Demander un supplément';

  @override
  String get supplementRequestIntro =>
      'Le colis ne correspond pas à la déclaration ? Demandez la différence à l\'expéditeur. Il paie par le même moyen que le colis, ou refuse.';

  @override
  String get supplementRequestSuggestionsLabel => 'Montants suggérés';

  @override
  String supplementRequestSuggestionKg(String amount) {
    return '+1 kg : $amount';
  }

  @override
  String supplementRequestSuggestionItem(String label, String amount) {
    return '$label : $amount';
  }

  @override
  String supplementRequestAmountLabel(String currency) {
    return 'Montant pour vous ($currency)';
  }

  @override
  String supplementRequestAmountHint(String min, String max) {
    return 'Entre $min et $max';
  }

  @override
  String supplementRequestAmountOutOfRange(String min, String max) {
    return 'Le montant doit être compris entre $min et $max.';
  }

  @override
  String get supplementRequestReasonLabel => 'Motif';

  @override
  String get supplementReasonGridItem => 'Article de votre grille de prix';

  @override
  String get supplementReasonGridItemHint =>
      'Par exemple un téléphone déclaré au kilo';

  @override
  String get supplementReasonExtraWeight => 'Poids supérieur à la déclaration';

  @override
  String get supplementReasonOther => 'Autre';

  @override
  String get supplementRequestDetailsLabel => 'Précisions';

  @override
  String get supplementRequestDetailsHint =>
      'Facultatif : ce que vous avez constaté';

  @override
  String get supplementRequestDetailsRequiredHint =>
      'Expliquez l\'écart à l\'expéditeur';

  @override
  String get supplementRequestPhotoLabel => 'Photo du colis';

  @override
  String get supplementRequestPhotoHelp =>
      'Obligatoire : l\'expéditeur la voit avec votre demande.';

  @override
  String get supplementRecapNet => 'Pour vous';

  @override
  String get supplementRecapCommission => 'Frais de service Yadony';

  @override
  String get supplementRecapGross => 'Payé par l\'expéditeur';

  @override
  String get supplementRequestNotice =>
      'Le scan de remise reste bloqué jusqu\'à la réponse de l\'expéditeur, 2 h au plus. S\'il refuse, transportez le colis au prix prévu ou refusez-le, sans pénalité.';

  @override
  String get supplementRequestSubmit => 'Envoyer la demande';

  @override
  String supplementRequestSubmitAmount(String amount) {
    return 'Demander $amount';
  }

  @override
  String get supplementRequestLoadFailed =>
      'Impossible de charger les montants possibles.';

  @override
  String get supplementRequestSent => 'Demande envoyée à l\'expéditeur';

  @override
  String get supplementCardTitle => 'Supplément de prix';

  @override
  String supplementDeadline(String time) {
    return 'Réponse attendue avant $time';
  }

  @override
  String supplementReasonWithItem(String label) {
    return 'Article : $label';
  }

  @override
  String get supplementTravelerPending => 'En attente de l\'expéditeur';

  @override
  String get supplementTravelerPendingNotice =>
      'Le scan de remise est bloqué en attendant sa réponse.';

  @override
  String get supplementTravelerPaymentPending =>
      'L\'expéditeur est en train de payer';

  @override
  String get supplementWithdraw => 'Retirer la demande';

  @override
  String get supplementWithdrawConfirmTitle => 'Retirer la demande ?';

  @override
  String get supplementWithdrawConfirmMessage =>
      'L\'expéditeur est prévenu et vous pourrez scanner le colis au prix prévu.';

  @override
  String get supplementWithdrawn => 'Demande retirée';

  @override
  String get supplementTravelerDeclined =>
      'L\'expéditeur a refusé le supplément';

  @override
  String get supplementTravelerExpired =>
      'L\'expéditeur n\'a pas répondu à temps';

  @override
  String get supplementTravelerClosedHelp =>
      'Transportez le colis au prix prévu, ou refusez-le sans pénalité.';

  @override
  String supplementTravelerPaid(String amount) {
    return 'Supplément payé : +$amount pour vous';
  }

  @override
  String get supplementTravelerPaidHelp =>
      'Versé avec le paiement du colis, après la livraison.';

  @override
  String supplementTravelerPaidOut(String amount) {
    return 'Supplément versé : +$amount';
  }

  @override
  String get supplementRefunded => 'Supplément remboursé à l\'expéditeur';

  @override
  String get supplementSenderPendingTitle =>
      'Le voyageur demande un supplément';

  @override
  String supplementSenderAmount(String amount) {
    return '$amount de plus';
  }

  @override
  String get supplementSenderPendingHelp =>
      'Il a constaté un écart avec votre déclaration. Si vous refusez, il transporte le colis au prix prévu ou le refuse.';

  @override
  String get supplementDecline => 'Refuser le supplément';

  @override
  String get supplementDeclineConfirmTitle => 'Refuser le supplément ?';

  @override
  String get supplementDeclineConfirmMessage =>
      'Le voyageur pourra transporter le colis au prix prévu ou le refuser.';

  @override
  String get supplementDeclined => 'Supplément refusé';

  @override
  String get supplementSenderDeclined => 'Vous avez refusé le supplément';

  @override
  String get supplementSenderExpired => 'La demande de supplément a expiré';

  @override
  String supplementSenderPaid(String amount) {
    return 'Supplément payé : $amount';
  }

  @override
  String get supplementSenderPaymentPending =>
      'Paiement du supplément en cours';

  @override
  String get supplementPhotoSemantics => 'Photo du colis prise par le voyageur';

  @override
  String get errorSupplementDisabledTitle => 'Supplément indisponible';

  @override
  String get errorSupplementDisabledMessage =>
      'Les demandes de supplément ne sont pas encore ouvertes.';

  @override
  String get errorSupplementRailUnsupportedTitle =>
      'Moyen de paiement non pris en charge';

  @override
  String get errorSupplementRailUnsupportedMessage =>
      'Un supplément n\'est pas encore possible avec le moyen de paiement de ce colis.';

  @override
  String get errorSupplementAmountOutOfRangeTitle => 'Montant hors limites';

  @override
  String get errorSupplementAmountOutOfRangeMessage =>
      'Ce montant n\'est pas accepté pour un supplément.';

  @override
  String get errorSupplementLimitReachedTitle => 'Plus de demande possible';

  @override
  String get errorSupplementLimitReachedMessage =>
      'Vous avez déjà fait le nombre maximal de demandes de supplément pour ce colis.';

  @override
  String get errorSupplementLockedTitle => 'Départ trop proche';

  @override
  String get errorSupplementLockedMessage =>
      'Un supplément ne se demande plus juste avant le départ.';

  @override
  String get errorSupplementAlreadyActiveTitle => 'Demande déjà en cours';

  @override
  String get errorSupplementAlreadyActiveMessage =>
      'Une demande de supplément existe déjà pour ce colis.';

  @override
  String get errorSupplementNotPendingTitle => 'Demande déjà traitée';

  @override
  String get errorSupplementNotPendingMessage =>
      'Cette demande de supplément n\'attend plus de réponse.';

  @override
  String get errorSupplementExpiredTitle => 'Demande expirée';

  @override
  String get errorSupplementExpiredMessage =>
      'Le délai de réponse à ce supplément est passé.';

  @override
  String get errorSupplementNotFoundTitle => 'Supplément introuvable';

  @override
  String get errorSupplementNotFoundMessage =>
      'Cette demande de supplément n\'existe plus.';

  @override
  String get errorInvalidPhotoUrlTitle => 'Photo refusée';

  @override
  String get errorInvalidPhotoUrlMessage =>
      'Cette photo n\'a pas pu être enregistrée. Reprenez-la.';

  @override
  String get errorHandoverSupplementPendingTitle => 'Supplément en attente';

  @override
  String get errorHandoverSupplementPendingMessage =>
      'Un supplément attend la réponse de l\'expéditeur. Scannez le colis une fois qu\'il a répondu.';

  @override
  String get supplementSenderRefunded => 'Le supplément vous a été remboursé';

  @override
  String supplementPay(String amount) {
    return 'Payer $amount';
  }

  @override
  String get supplementPaidSnackbar => 'Supplément payé';

  @override
  String get supplementPaymentContextLabel => 'Supplément de prix du colis';

  @override
  String get supplementTravelerRefundPending =>
      'Remboursement de l\'expéditeur en cours';

  @override
  String get supplementSenderRefundPending =>
      'Remboursement du supplément en cours';

  @override
  String get supplementSenderPayHelp =>
      'Payez avec le bouton en bas de l\'écran, ou refusez ici.';

  @override
  String get errorSupplementPaymentProcessingTitle => 'Paiement en cours';

  @override
  String get errorSupplementPaymentProcessingMessage =>
      'Le paiement du supplément est en cours de traitement. Revenez dans quelques minutes.';

  @override
  String get errorSupplementPaymentCreationFailedTitle =>
      'Paiement indisponible';

  @override
  String get errorSupplementPaymentCreationFailedMessage =>
      'Impossible de préparer le paiement du supplément. Réessayez.';

  @override
  String get errorPaymentBusyTitle => 'Paiement en cours de validation';

  @override
  String get errorPaymentBusyMessage =>
      'Un paiement est en cours de validation. Réessayez dans un instant.';

  @override
  String get errorStripeUnavailableTitle => 'Service de paiement injoignable';

  @override
  String get errorStripeUnavailableMessage =>
      'Le service de paiement est momentanément injoignable. Réessayez.';

  @override
  String get supplementPaymentConfirming =>
      'Paiement reçu, confirmation en cours. Le colis se met à jour dans un instant.';

  @override
  String get mobileMoneyExpiredSupplement =>
      'Ce supplément n\'est plus à payer : la demande a expiré ou a été close. Le colis reste au prix prévu.';

  @override
  String get supplementMobileMoneyNotConfirmed =>
      'Paiement du supplément pas encore confirmé.';

  @override
  String get supplementSenderMobileMoneyPending =>
      'Paiement mobile money du supplément en attente';

  @override
  String get supplementCommissionSourceTitle =>
      'Frais de service du supplément';

  @override
  String get supplementCommissionSourceHelp =>
      'Elle est prélevée maintenant et vous est rendue si l\'expéditeur refuse, ne répond pas à temps ou si le colis n\'est pas livré. L\'expéditeur vous remet le total en espèces.';

  @override
  String get supplementCommissionSourceWallet => 'Mon solde Yadony';

  @override
  String get supplementCommissionSourceWalletHint =>
      'Prélevée maintenant sur votre solde';

  @override
  String supplementCommissionSourceWalletCurrency(String currency) {
    return 'Mon solde $currency';
  }

  @override
  String get supplementCommissionSourceCard => 'Ma carte des frais de service';

  @override
  String get supplementCommissionSourceCardHint =>
      'Débitée maintenant, votre banque peut demander une validation';

  @override
  String get supplementCommissionUnfundedHint =>
      'Choisissez votre carte ou un autre solde ci-dessus, ou rechargez votre solde.';

  @override
  String get supplementCommissionCardMissing =>
      'Aucune carte des frais de service enregistrée. Ajoutez-en une, ou payez avec votre solde.';

  @override
  String get supplementCommissionRetryNotice =>
      'Votre demande est enregistrée, mais les frais de service n\'ont pas encore été prélevés. Réessayez pour l\'envoyer à l\'expéditeur.';

  @override
  String get supplementCommissionRetry => 'Réessayer le paiement';

  @override
  String get supplementCommissionAuthInterrupted =>
      'Validation bancaire interrompue : rien n\'a été prélevé. Réessayez.';

  @override
  String get supplementCommissionProcessing =>
      'Demande enregistrée : paiement des frais de service en cours de validation';

  @override
  String get supplementRecapGrossCash => 'Remis en espèces par l\'expéditeur';

  @override
  String get supplementTravelerCommissionPending =>
      'Frais de service à valider';

  @override
  String get supplementTravelerCommissionPendingHelp =>
      'Validez le paiement des frais de service pour envoyer la demande à l\'expéditeur. Sans validation sous 30 minutes, elle est annulée sans frais.';

  @override
  String get supplementCommissionConfirm => 'Valider le paiement';

  @override
  String get supplementCommissionConfirmedSnackbar =>
      'Frais de service payés : demande envoyée à l\'expéditeur';

  @override
  String get supplementTravelerCashCommissionHelp =>
      'Frais de service prélevés. Ils vous sont rendus si la demande n\'aboutit pas.';

  @override
  String supplementTravelerCashPaid(String amount) {
    return 'Supplément accepté : l\'expéditeur vous remet $amount en espèces';
  }

  @override
  String get supplementTravelerCashPaidHelp =>
      'Recevez le complément en main propre à la remise du colis.';

  @override
  String get supplementTravelerCommissionRefunded =>
      'Les frais de service du supplément vous ont été rendus.';

  @override
  String get supplementTravelerCommissionRefundPending =>
      'Les frais de service du supplément vous seront rendus sous peu.';

  @override
  String get supplementTravelerCancelled => 'Demande de supplément annulée';

  @override
  String get supplementTravelerCancelledNoCharge =>
      'Rien n\'a été prélevé sur votre solde ni sur votre carte.';

  @override
  String get supplementTravelerCashRefunded =>
      'Colis non livré : rendez le complément en espèces à l\'expéditeur';

  @override
  String supplementCashAccept(String amount) {
    return 'Accepter $amount';
  }

  @override
  String get supplementSenderCashHelp =>
      'Acceptez avec le bouton en bas de l\'écran puis remettez le complément en espèces au voyageur, ou refusez ici.';

  @override
  String get supplementCashConfirmTitle => 'Accepter le supplément';

  @override
  String supplementCashConfirmMessage(String amount) {
    return 'Vous remettrez $amount en espèces au voyageur, en main propre, à la remise du colis.';
  }

  @override
  String get supplementCashConfirmHelp =>
      'Le scan de remise se débloque dès votre accord. Rien n\'est payé dans l\'application.';

  @override
  String supplementCashConfirmButton(String amount) {
    return 'Je remettrai $amount en espèces';
  }

  @override
  String supplementCashAcceptedSnackbar(String amount) {
    return 'Supplément accepté : remettez $amount en espèces au voyageur';
  }

  @override
  String supplementSenderCashPaid(String amount) {
    return 'Supplément accepté : $amount à remettre en espèces';
  }

  @override
  String get supplementSenderCashRefunded =>
      'Colis non livré : le voyageur vous rend le complément en espèces';

  @override
  String get walletTxTypeSupplementCommission =>
      'Frais de service de supplément';

  @override
  String get walletTxTypeSupplementCommissionRefund =>
      'Frais de service de supplément rendus';

  @override
  String get walletTxTypeOther => 'Mouvement du solde';

  @override
  String get errorSupplementCommissionUnfundedTitle => 'Solde insuffisant';

  @override
  String get errorSupplementCommissionUnfundedMessage =>
      'Votre solde ne couvre pas les frais de service du supplément. Rechargez-le ou payez par carte.';

  @override
  String get errorSupplementCommissionCardDeclinedTitle => 'Carte refusée';

  @override
  String get errorSupplementCommissionCardDeclinedMessage =>
      'Votre carte des frais de service a été refusée : rien n\'a été prélevé et la demande est annulée.';

  @override
  String get errorSupplementCommissionChargeFailedTitle =>
      'Frais de service non prélevés';

  @override
  String get errorSupplementCommissionChargeFailedMessage =>
      'Le débit des frais de service n\'a pas abouti. Réessayez.';

  @override
  String get errorCommissionMethodMissingTitle =>
      'Carte des frais de service manquante';

  @override
  String get errorCommissionMethodMissingMessage =>
      'Enregistrez une carte pour les frais de service, ou payez avec votre solde.';

  @override
  String get errorFundingCurrencyInvalidTitle => 'Devise non prise en charge';

  @override
  String get errorFundingCurrencyInvalidMessage =>
      'Ce portefeuille ne peut pas payer les frais de service. Choisissez-en un autre.';

  @override
  String get mobileMoneyPayoutAccountsSectionLabel => 'Vos comptes';

  @override
  String get mobileMoneyPayoutAccountAdd => 'Ajouter un compte';

  @override
  String get mobileMoneyPayoutAccountChangeNumber => 'Changer de numéro';

  @override
  String get mobileMoneyPayoutAccountRemove => 'Retirer';

  @override
  String mobileMoneyPayoutAccountActions(String operator) {
    return 'Options du compte $operator';
  }

  @override
  String mobileMoneyPayoutAccountsRule(String operators) {
    return 'Les expéditeurs vous paient avec $operators. Vous recevez sur le compte du même réseau.';
  }

  @override
  String mobileMoneyPayoutAccountsSuggested(String operators) {
    return 'Vous acceptiez aussi $operators sur le même numéro. Ajoutez un compte pour chacun afin d\'être payé sur le bon réseau.';
  }

  @override
  String get mobileMoneyPayoutAccountsEmpty =>
      'Ajoutez le compte mobile money qui recevra vos gains. Il peut être différent de votre numéro Yadony.';

  @override
  String get mobileMoneyPayoutAccountGone => 'Ce compte a déjà été retiré.';

  @override
  String get mobileMoneyPayoutSectionLabel => 'Compte qui reçoit';

  @override
  String get mobileMoneyOperatorAdded => 'Ajouté';

  @override
  String get mobileMoneyPayoutReviewTitle => 'C\'est bien votre numéro ?';

  @override
  String get mobileMoneyPayoutReviewBody =>
      'Vos gains seront envoyés ici. Un chiffre faux et l\'argent part chez quelqu\'un d\'autre.';

  @override
  String mobileMoneyPayoutReviewOperatorCountry(
    String operator,
    String country,
  ) {
    return '$operator · $country';
  }

  @override
  String get mobileMoneyPayoutReviewConfirm => 'Oui, c\'est mon numéro';

  @override
  String get mobileMoneyPayoutReviewEdit => 'Corriger';

  @override
  String mobileMoneyPayoutRemoveTitle(String operator) {
    return 'Retirer $operator ?';
  }

  @override
  String mobileMoneyPayoutRemoveBody(String operator) {
    return 'Les expéditeurs ne pourront plus vous payer avec $operator.';
  }

  @override
  String get mobileMoneyPayoutRemoveConfirm => 'Retirer ce compte';

  @override
  String mobileMoneyPayoutLockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis attendent encore leur versement sur ce compte.',
      one: '1 colis attend encore son versement sur ce compte.',
    );
    return '$_temp0';
  }

  @override
  String get mobileMoneyPayoutLockedHint =>
      'Vous pourrez le retirer ou changer de numéro une fois le versement reçu.';

  @override
  String get mobileMoneyPayoutLockedConfirm => 'Compris';

  @override
  String demandesTripFilterLabel(String route) {
    return 'Trajet : $route';
  }

  @override
  String get demandesTripFilterFallback => 'Ce trajet';

  @override
  String get demandesTripFilterClear => 'Voir toutes les demandes';

  @override
  String get demandesTripEmptyPendingTitle =>
      'Aucune demande à traiter pour ce trajet';

  @override
  String get demandesTripEmptyDescription =>
      'Les demandes reçues sur ce trajet apparaîtront ici.';

  @override
  String tripTimeInCity(String time, String city) {
    return '$time, heure de $city';
  }

  @override
  String tripTimeInCityElided(String time, String city) {
    return '$time, heure d\'$city';
  }

  @override
  String get listingHandoverClosedBadge => 'Dépôt clos';

  @override
  String get listingHandoverClosedMessage =>
      'La date limite de dépôt des colis est passée : ce trajet n\'accepte plus de demande.';

  @override
  String get similarTripsTitle => 'Autres annonces sur ce trajet';

  @override
  String get similarTripsSubtitle =>
      'Ces trajets ne correspondent pas exactement à vos critères.';

  @override
  String get similarTripsNoExactMatch =>
      'Aucun trajet ne correspond exactement à votre recherche.';

  @override
  String unmetDate(String requested, String actual) {
    return 'Départ le $actual au lieu du $requested';
  }

  @override
  String unmetMinKg(String requested, String actual) {
    return '$actual kg disponibles au lieu de $requested';
  }

  @override
  String unmetMaxKg(String requested, String actual) {
    return '$actual kg disponibles, plus que les $requested kg souhaités';
  }

  @override
  String unmetTransport(String requested, String actual) {
    return 'Transport : $actual (demandé : $requested)';
  }

  @override
  String unmetMinRating(String requested, String actual) {
    return 'Note de $actual au lieu de $requested minimum';
  }

  @override
  String unmetContentType(String requested) {
    return 'N\'accepte pas : $requested';
  }

  @override
  String get unmetRadius => 'Hors de la zone de retrait choisie';

  @override
  String unmetWeekend(String actual) {
    return 'Départ un $actual (pas un week-end)';
  }

  @override
  String get unmetUrgent => 'Départ hors de la fenêtre urgente';

  @override
  String get unmetGpPro => 'Voyageur non GP Pro';

  @override
  String get unmetGeneric => 'Ne correspond pas à l\'un de vos critères';

  @override
  String get openListingsTitle => 'En cours';

  @override
  String get openListingsFilterAll => 'Tout';

  @override
  String get openListingsFilterTrips => 'Trajets';

  @override
  String get openListingsFilterRequests => 'Demandes';

  @override
  String get openListingsEmpty => 'Rien en cours pour le moment.';

  @override
  String openListingsPostedAgo(String when) {
    return 'En ligne $when';
  }

  @override
  String get openListingsCollapseLabel => 'Replier la section';

  @override
  String get openListingsExpandLabel => 'Déplier la section';

  @override
  String get profilePublicRatingTapSemantics => 'Voir les avis';

  @override
  String get errorAmendmentDisabledTitle => 'Modification indisponible';

  @override
  String get errorAmendmentDisabledMessage =>
      'La modification des colis n\'est pas ouverte pour le moment.';

  @override
  String get errorAmendmentNotEligibleTitle => 'Modification impossible';

  @override
  String get errorAmendmentNotEligibleMessage =>
      'Ce colis ne peut plus être modifié.';

  @override
  String get errorAmendmentAlreadyOpenTitle => 'Demande déjà en cours';

  @override
  String get errorAmendmentAlreadyOpenMessage =>
      'Une modification de ce colis attend déjà une réponse.';

  @override
  String get errorAmendmentLimitReachedTitle => 'Plus de modification possible';

  @override
  String get errorAmendmentLimitReachedMessage =>
      'Ce colis a atteint le nombre maximal de modifications.';

  @override
  String get errorAmendmentRailUnavailableTitle =>
      'Moyen de paiement indisponible';

  @override
  String get errorAmendmentRailUnavailableMessage =>
      'Ce moyen de paiement n\'est plus proposé pour cette modification. Choisissez-en un autre.';

  @override
  String get errorAmendmentAmountOutOfRangeTitle => 'Montant non accepté';

  @override
  String get errorAmendmentAmountOutOfRangeMessage =>
      'Le montant de cette modification n\'est pas accepté.';

  @override
  String get errorAmendmentCapacityUnavailableTitle => 'Plus assez de place';

  @override
  String get errorAmendmentCapacityUnavailableMessage =>
      'Le trajet n\'a plus assez de kilos libres pour cette modification.';

  @override
  String get errorAmendmentEmptyTitle => 'Rien à ajouter';

  @override
  String get errorAmendmentEmptyMessage =>
      'Ajoutez des kilos ou au moins un article avant d\'envoyer la demande.';

  @override
  String get errorAmendmentItemUnknownTitle => 'Article introuvable';

  @override
  String get errorAmendmentItemUnknownMessage =>
      'Un des articles choisis n\'existe plus dans la grille de prix.';

  @override
  String get errorAmendmentExpiredTitle => 'Demande expirée';

  @override
  String get errorAmendmentExpiredMessage =>
      'Le délai de réponse à cette modification est passé.';

  @override
  String get errorAmendmentPaymentInProgressTitle => 'Paiement en cours';

  @override
  String get errorAmendmentPaymentInProgressMessage =>
      'Le paiement de cette modification est en cours de validation. Patientez un instant.';

  @override
  String get errorAmendmentCaptureFailedTitle => 'Paiement non encaissé';

  @override
  String get errorAmendmentCaptureFailedMessage =>
      'Le paiement n\'a pas pu être encaissé. Rien n\'est débité, la demande est annulée.';

  @override
  String get errorAmendmentCommissionUnfundedTitle => 'Solde insuffisant';

  @override
  String get errorAmendmentCommissionUnfundedMessage =>
      'Votre solde ne couvre pas la commission Yadony de cette modification. Rechargez-le pour accepter.';

  @override
  String get errorAmendmentNotFoundTitle => 'Modification introuvable';

  @override
  String get errorAmendmentNotFoundMessage =>
      'Cette modification n\'existe plus.';

  @override
  String get errorHandoverAmendmentPendingTitle => 'Modification en attente';

  @override
  String get errorHandoverAmendmentPendingMessage =>
      'Une modification du colis attend la réponse du voyageur. Scannez le colis une fois qu\'il a répondu.';

  @override
  String get errorHandoverSenderNoShowPendingTitle => 'Remise bloquée';

  @override
  String get errorHandoverSenderNoShowPendingMessage =>
      'Votre déclaration d\'absence est examinée par l\'équipe Yadony : la remise attend sa décision. Contactez le support si l\'expéditeur est venu.';

  @override
  String get bidDetailSenderHandoverBlockedByNoShow =>
      'L\'équipe Yadony examine la contestation : la remise attend sa décision.';

  @override
  String get errorNoShowAlreadyDecidedTitle => 'Déclaration déjà traitée';

  @override
  String get errorNoShowAlreadyDecidedMessage =>
      'Cette déclaration a déjà été traitée.';

  @override
  String get amendmentEntryButton => 'Ajouter des kilos ou des articles';

  @override
  String get amendmentSheetTitle => 'Modifier mon colis';

  @override
  String amendmentSheetKgLabel(String price, String free) {
    return 'Kilos en plus · $price/kg · $free kg libres';
  }

  @override
  String amendmentSheetKgValue(String kg) {
    return '+$kg kg';
  }

  @override
  String amendmentSheetItemsLabel(String name) {
    return 'Articles de la grille de $name';
  }

  @override
  String get amendmentSheetPayLabel => 'Payer la différence par';

  @override
  String get amendmentRailCard => 'Carte';

  @override
  String get amendmentRailMobileMoney => 'Mobile money';

  @override
  String get amendmentRailCash => 'Espèces';

  @override
  String get amendmentCashNoteCardParcel =>
      'Votre colis reste payé par carte. Seule la différence se règle en espèces, en main propre à la remise.';

  @override
  String get amendmentTotalLabel => 'À payer en plus';

  @override
  String amendmentSubmitCard(String amount) {
    return 'Bloquer $amount et envoyer';
  }

  @override
  String amendmentSubmit(String name) {
    return 'Envoyer la demande à $name';
  }

  @override
  String get amendmentSenderTitle => 'Modification du colis';

  @override
  String amendmentSenderPendingStatus(String name) {
    return 'En attente de $name';
  }

  @override
  String get amendmentSenderPendingLine => 'En plus, en espèces à la remise';

  @override
  String amendmentSenderPendingDeadline(
    String deadline,
    String hours,
    String kg,
  ) {
    return 'Réponse attendue avant le $deadline ($hours h). Sans réponse, la demande est annulée et votre colis reste à $kg.';
  }

  @override
  String get amendmentCancelButton => 'Annuler ma demande';

  @override
  String amendmentSenderRefusedStatus(String name) {
    return '$name n\'a pas accepté la modification';
  }

  @override
  String amendmentSenderRefusedBody(String kg) {
    return 'Votre colis reste à $kg, au prix prévu. Rien ne vous est demandé en plus.';
  }

  @override
  String amendmentSenderAcceptedStatus(String name) {
    return 'Modification acceptée par $name';
  }

  @override
  String amendmentSenderAcceptedBody(String summary) {
    return 'Votre colis passe à $summary.';
  }

  @override
  String get amendmentPaymentTitle => 'Paiement';

  @override
  String amendmentPaymentInitial(String method) {
    return 'Colis initial · $method';
  }

  @override
  String amendmentPaymentAmendment(String method) {
    return 'Modification · $method';
  }

  @override
  String get amendmentPaymentPendingBadge => 'En attente';

  @override
  String get amendmentPaymentTotal => 'Total du colis';

  @override
  String get amendmentPaymentHeldByCard =>
      'Payé par carte, gardé jusqu\'à la livraison';

  @override
  String get amendmentPaymentHeldOnline =>
      'Payé en ligne, gardé jusqu\'à la livraison';

  @override
  String amendmentLineSupplement(String method) {
    return 'Supplément de prix · $method';
  }

  @override
  String amendmentPaymentCashToHand(String name) {
    return 'À remettre en espèces à $name';
  }

  @override
  String amendmentTravelerInviteStatus(String name) {
    return '$name veut agrandir son colis';
  }

  @override
  String amendmentTravelerDeadline(String deadline, String hours) {
    return 'Répondez avant le $deadline · $hours h';
  }

  @override
  String get amendmentTravelerForYou => 'Pour vous en plus';

  @override
  String amendmentTravelerCashNote(
    String name,
    String amount,
    String commission,
  ) {
    return 'Payé en espèces par $name à la remise : $amount. Si vous acceptez, la commission Yadony de $commission est prélevée sur votre solde.';
  }

  @override
  String amendmentAccept(String amount) {
    return 'Accepter ($amount)';
  }

  @override
  String get amendmentDecline => 'Refuser';

  @override
  String get amendmentNotBrought => 'Les kilos en plus ne sont pas là';

  @override
  String get amendmentGainTitle => 'Ce que vous recevez';

  @override
  String amendmentGainInitial(String method) {
    return 'Demande initiale · $method';
  }

  @override
  String amendmentGainAmendment(String method) {
    return 'Modification · $method';
  }

  @override
  String get amendmentGainTotal => 'Total pour vous';

  @override
  String get amendmentGainPaidOut =>
      'Versé sur votre compte après la livraison';

  @override
  String amendmentGainCashDue(String elide, String name) {
    String _temp0 = intl.Intl.selectLogic(elide, {
      'yes': 'd\'',
      'other': 'de ',
    });
    return 'À récupérer en espèces auprès $_temp0$name';
  }

  @override
  String get amendmentLineMethodCard => 'carte';

  @override
  String get amendmentLineMethodMobileMoney => 'mobile money';

  @override
  String get amendmentLineMethodCash => 'espèces';

  @override
  String get amendmentLineMethodUnknown => 'autre moyen';

  @override
  String amendmentGainCommissionNote(String amount) {
    return 'dont $amount de commission Yadony, déjà prélevée sur votre solde';
  }

  @override
  String amendmentGainHandoverNote(String amount) {
    return 'À la remise, récupérez $amount en espèces avant de scanner le QR du colis.';
  }

  @override
  String get amendmentPaymentContextLabel => 'Modification du colis';

  @override
  String amendmentSheetKgLabelOpen(String price) {
    return 'Kilos en plus · $price/kg';
  }

  @override
  String get amendmentSheetLoadFailed =>
      'Impossible de charger les options de modification.';

  @override
  String get amendmentQuantityLess => 'Moins';

  @override
  String get amendmentQuantityMore => 'Plus';

  @override
  String amendmentSentSnackbar(String name) {
    return 'Demande envoyée à $name';
  }

  @override
  String get amendmentSenderPendingLineCard =>
      'En plus, bloqué sur votre carte';

  @override
  String get amendmentSenderPendingLineMobileMoney =>
      'En plus, à payer en mobile money';

  @override
  String get amendmentSenderPayNow =>
      'Payez maintenant pour que la modification soit prise en compte.';

  @override
  String amendmentSenderExpiredStatus(String name) {
    return '$name n\'a pas répondu à temps';
  }

  @override
  String get amendmentSenderCancelledStatus => 'Demande annulée';

  @override
  String get amendmentSenderCaptureFailedStatus =>
      'Le paiement de la modification a échoué';

  @override
  String get amendmentCancelConfirmTitle => 'Annuler votre demande ?';

  @override
  String get amendmentCancelConfirmMessage =>
      'Votre colis reste tel qu\'il est. Un montant bloqué sur votre carte est libéré.';

  @override
  String get amendmentCancelledSnackbar => 'Demande annulée';

  @override
  String amendmentTravelerCardNote(String name, String amount) {
    return 'Payé par carte par $name : $amount. Versé sur votre compte après la livraison.';
  }

  @override
  String amendmentTravelerMobileMoneyNote(String name, String amount) {
    return '$name paiera $amount en mobile money après votre acceptation.';
  }

  @override
  String amendmentTravelerWaitingPayment(String name) {
    return 'En attente du paiement de $name';
  }

  @override
  String get amendmentTravelerCommissionPending =>
      'Commission en cours de validation';

  @override
  String get amendmentTravelerAcceptedStatus => 'Modification acceptée';

  @override
  String get amendmentTravelerAcceptedBody =>
      'Récupérez les kilos en plus à la remise. S\'ils ne sont pas là, dites-le avant de scanner le QR.';

  @override
  String get amendmentTravelerDeclinedStatus =>
      'Vous avez refusé la modification';

  @override
  String get amendmentTravelerExpiredStatus => 'Modification expirée';

  @override
  String amendmentTravelerCancelledStatus(String name) {
    return '$name a annulé sa demande';
  }

  @override
  String get amendmentTravelerClosedStatus => 'Modification non acquise';

  @override
  String get amendmentTravelerParcelWeight => 'Poids du colis';

  @override
  String amendmentTravelerParcelWeightValue(String from, String to) {
    return '$from → $to kg';
  }

  @override
  String get amendmentAcceptedSnackbar => 'Modification acceptée';

  @override
  String get amendmentDeclinedSnackbar => 'Modification refusée';

  @override
  String get amendmentDeclineConfirmTitle => 'Refuser la modification ?';

  @override
  String get amendmentDeclineConfirmMessage =>
      'Le colis garde ses kilos d\'origine et son prix.';

  @override
  String get amendmentNotBroughtConfirmTitle =>
      'Les kilos en plus ne sont pas là ?';

  @override
  String get amendmentNotBroughtConfirmMessage =>
      'La modification sera annulée et l\'expéditeur remboursé. Le colis reste à son poids d\'origine.';

  @override
  String get amendmentNotBroughtSnackbar =>
      'Modification annulée, l\'expéditeur est remboursé';

  @override
  String get amendmentScanBlocked =>
      'Une modification attend votre réponse : le scan est bloqué.';

  @override
  String get amendmentScanBlockedSender =>
      'Une modification attend l\'expéditeur : le scan est bloqué.';

  @override
  String get amendmentCommissionAuthInterrupted =>
      'Validation interrompue, réessayez d\'accepter.';

  @override
  String amendmentSenderNotBroughtStatus(String name) {
    return '$name a signalé que les kilos en plus n\'étaient pas là';
  }

  @override
  String amendmentSenderBodyCardReleased(String kg) {
    return 'Votre colis reste à $kg. Le montant bloqué sur votre carte est libéré.';
  }

  @override
  String amendmentSenderRefundBody(String kg) {
    return 'Votre colis reste à $kg. La modification vous est remboursée sur votre moyen de paiement.';
  }

  @override
  String get amendmentSenderRefundPendingStatus =>
      'Remboursement de la modification en cours';

  @override
  String get amendmentSenderRefundedStatus => 'Modification remboursée';

  @override
  String get amendmentTravelerCommissionPendingHelp =>
      'Votre acceptation n\'est pas encore finalisée : la commission Yadony doit être validée avant la fin du délai.';

  @override
  String get amendmentCommissionFinalize => 'Finaliser la commission';

  @override
  String get amendmentCommissionProcessingSnackbar =>
      'Commission en cours de traitement, la modification sera confirmée dès sa validation.';

  @override
  String amendmentTravelerCashNoteNoCommission(String name, String amount) {
    return 'Payé en espèces par $name à la remise : $amount.';
  }

  @override
  String amendmentDeadlineFormat(String date, String time) {
    return '$date à $time';
  }

  @override
  String get walletBalancesButtonTooltip => 'Mes soldes';

  @override
  String get walletBalancesSheetTitle => 'Mes soldes';

  @override
  String get walletBalancesSheetHint =>
      'Chaque solde reste dans sa devise : rien n\'est converti. La devise du total est aussi celle de vos recharges par carte et de vos nouvelles annonces. Vos envois en cours ne changent pas.';

  @override
  String get walletBalancesTotalBadge => 'devise du total';

  @override
  String get walletBalancesUseForTotal => 'Utiliser pour le total';

  @override
  String walletBalancesEquivalent(String amount) {
    return '≈ $amount au taux du jour';
  }

  @override
  String walletBalancesChangeWarning(String currency, String amount) {
    return 'Le total sera calculé en $currency : environ $amount au taux du jour. Vos soldes ne changent pas. Les taux peuvent varier d\'un jour à l\'autre.';
  }

  @override
  String walletBalancesChangeWarningNoAmount(String currency) {
    return 'Le total sera calculé en $currency, au taux du jour. Vos soldes ne changent pas. Les taux peuvent varier d\'un jour à l\'autre.';
  }

  @override
  String walletBalancesConfirm(String currency) {
    return 'Calculer le total en $currency';
  }

  @override
  String walletHeroTotalInLabel(String code) {
    return 'Total estimé ($code)';
  }

  @override
  String walletTxSourceNote(String amount) {
    return 'pour $amount';
  }

  @override
  String walletShortfallAllWallets(String amount) {
    return 'Tous vos portefeuilles réunis en règlent $amount';
  }

  @override
  String walletShortfallStillMissing(String missing) {
    return 'Il manque encore $missing';
  }

  @override
  String walletShortfallExcludedFrozen(String currency) {
    return 'Le portefeuille $currency n\'est pas pris en compte : un remboursement est en cours';
  }

  @override
  String walletShortfallExcludedRate(String currency) {
    return 'Le portefeuille $currency n\'est pas pris en compte : taux du jour indisponible';
  }

  @override
  String get commissionAllocationTitle => 'Comment vos frais seront réglés';

  @override
  String commissionAllocationIntro(String amount) {
    return 'Frais de service : $amount. Ils seront prélevés ainsi :';
  }

  @override
  String commissionAllocationLine(String wallet, String amount) {
    return 'Portefeuille $wallet : $amount';
  }

  @override
  String commissionAllocationConverted(
    String covered,
    String unit,
    String rate,
  ) {
    return 'Pour $covered, au taux du jour : $unit = $rate';
  }

  @override
  String get commissionAllocationNote =>
      'Conversion au taux du jour, sans marge. Indicatif : le prélèvement réel peut être inférieur, jamais supérieur.';

  @override
  String get commissionAllocationConfirm => 'Accepter et régler';

  @override
  String get trackingConsentTitle => 'Partager l\'avancée de votre trajet ?';

  @override
  String get trackingConsentIntro =>
      'Quand vous transportez un colis, son expéditeur peut suivre l\'avancée de votre voyage.';

  @override
  String get trackingConsentPointApproximate =>
      'Il voit la ville la plus proche et la progression du trajet, jamais votre position exacte.';

  @override
  String get trackingConsentPointOptional =>
      'C\'est facultatif : si vous refusez, rien ne change pour vos colis.';

  @override
  String get trackingConsentPointWhileUsing =>
      'Yadony n\'utilise votre position que lorsque l\'application est ouverte.';

  @override
  String get trackingConsentChangeLater =>
      'Vous pouvez changer d\'avis à tout moment dans les réglages de confidentialité.';

  @override
  String get trackingConsentAccept => 'Autoriser';

  @override
  String get trackingConsentDecline => 'Pas maintenant';

  @override
  String get trackingConsentSettingsSection => 'Suivi de trajet';

  @override
  String get trackingConsentSettingsLabel =>
      'Partager l\'avancée de mes trajets';

  @override
  String get trackingConsentSettingsSubtitle =>
      'L\'expéditeur voit la ville la plus proche et la progression, jamais la position exacte.';

  @override
  String get trackingConsentSettingsOffSnackbar =>
      'Partage désactivé. L\'autorisation de position reste réglable dans les réglages de votre téléphone.';

  @override
  String get trackingConsentSettingsOpenSystemSnackbar =>
      'La position est refusée dans votre téléphone. Autorisez-la dans les réglages du système pour activer le partage.';

  @override
  String get tripSummaryEarningsLabel => 'Gain estimé';

  @override
  String get tripSummaryEarningsNote =>
      'Versé après la livraison de chaque colis.';

  @override
  String get tripDepartButton => 'Je pars';

  @override
  String get tripDepartConfirmedSnackbar => 'C\'est noté, bon voyage !';

  @override
  String get tripTodoRequestsTitle => 'Demandes à traiter';

  @override
  String tripTodoRequestsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes attendent votre réponse',
      one: 'Une demande attend votre réponse',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDepartSummary => 'Confirmez le départ de votre trajet';

  @override
  String get tripTodoDepartIntro =>
      'Confirmez votre départ : vos expéditeurs voient que le trajet est lancé.';

  @override
  String get tripTodoCardReadySummary =>
      'Acceptez aussi la carte sur ce trajet';

  @override
  String get tripTodoCardActivateSummary =>
      'Recevez plus de colis grâce à la carte';

  @override
  String get tripStatusFullMessage =>
      'Trajet complet : plus de demande possible. Vous pouvez reporter le départ. Pour annuler, contactez le support.';

  @override
  String get tripStatusFullNoRescheduleMessage =>
      'Trajet complet : plus de demande possible. Pour annuler, contactez le support.';

  @override
  String get tripStatusArrivedMessage =>
      'Trajet arrivé : vos colis attendent leurs destinataires.';

  @override
  String get tripStatusCancelledMessage =>
      'Trajet annulé. Les colis déjà remis suivent la procédure de retour.';

  @override
  String get tripStatusRemovedMessage =>
      'Ce trajet a été retiré par l\'équipe Yadony.';

  @override
  String get travelerTrackingBadgeEnRoute => 'En route';

  @override
  String get travelerTrackingBadgeArrived => 'Arrivé';

  @override
  String get travelerTrackingBadgeNotActivated =>
      'Suivi non activé par le voyageur';

  @override
  String travelerTrackingBadgeStale(String age) {
    return 'Dernière position $age';
  }

  @override
  String get travelerTrackingNotActivatedHint =>
      'Le voyageur n\'a pas activé le partage de sa position approximative.';

  @override
  String travelerTrackingNearCity(String city) {
    return 'Près de $city';
  }

  @override
  String travelerTrackingUpdated(String age) {
    return 'Mis à jour $age';
  }

  @override
  String travelerTrackingProgressPct(int pct) {
    return '$pct %';
  }

  @override
  String travelerTrackingProgressSemantics(int pct) {
    return 'Avancement du trajet : $pct %';
  }

  @override
  String get travelerTrackingNow => 'Maintenant';

  @override
  String travelerTrackingLastPosition(String age) {
    return 'Dernière position, $age';
  }

  @override
  String get travelerTrackingOpenTimeline => 'Voir toutes les étapes et photos';

  @override
  String travelerTrackingAgoDays(int days) {
    return 'il y a $days j';
  }

  @override
  String get errorWalletTopupAboveMaxTitle => 'Montant trop élevé';

  @override
  String get errorWalletTopupAboveMaxMessage =>
      'Une recharge par carte est limitée à 1 000 €, ou l\'équivalent dans la devise de votre portefeuille. Choisissez un montant plus petit.';

  @override
  String get errorWalletDisputeHoldTitle => 'Solde bloqué';

  @override
  String get errorWalletDisputeHoldMessage =>
      'Une recharge par carte de cette devise fait l\'objet d\'une contestation bancaire. Le solde reste bloqué jusqu\'à la fin de la contestation. Contactez le support.';

  @override
  String get errorWalletExternalRefundHoldTitle => 'Solde bloqué';

  @override
  String get errorWalletExternalRefundHoldMessage =>
      'Une recharge de cette devise vous a déjà été remboursée sur votre carte. Le solde reste bloqué le temps que l\'équipe le régularise. Contactez le support.';

  @override
  String get walletTxTypeTopupDisputed => 'Recharge contestée';

  @override
  String get walletTxTypeTopupDisputeReversed =>
      'Contestation close en votre faveur';

  @override
  String get tripTileItinerary => 'Itinéraire et lieux';

  @override
  String get tripTilePayments => 'Paiements';

  @override
  String get tripTileConditions => 'Conditions';

  @override
  String get tripTilePoster => 'Affiche';

  @override
  String get tripTileArrival => 'Arrivée';

  @override
  String tripTileItineraryPickup(String place) {
    return 'Remise : $place';
  }

  @override
  String tripTileItineraryDelivery(String place) {
    return 'Retrait : $place';
  }

  @override
  String tripTileConditionsAccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count types acceptés',
      one: '1 type accepté',
    );
    return '$_temp0';
  }

  @override
  String tripTileConditionsRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count types refusés',
      one: '1 type refusé',
    );
    return '$_temp0';
  }

  @override
  String get tripTilePosterSubtitle => 'Partager le trajet';

  @override
  String get tripTilePosterIntro =>
      'Votre trajet en image, avec un lien et une légende prêts à envoyer sur WhatsApp ou les réseaux sociaux.';

  @override
  String get tripTileArrivalEmpty =>
      'Aucune instruction de retrait pour l\'instant. Dites aux destinataires où et quand récupérer leur colis.';

  @override
  String get tripTilePaymentsNetworksTitle => 'Réseaux mobile money';

  @override
  String tripTilePaymentsCashOnlyNote(String section) {
    return 'Ce trajet n\'accepte que les espèces. Pour ajouter la carte, voyez « $section ».';
  }

  @override
  String get tripTileArrivalEditButton => 'Modifier les instructions';

  @override
  String get tripSectionYourTrip => 'Votre trajet';

  @override
  String get tripOwnerMenuTooltip => 'Options du trajet';

  @override
  String get tripMenuEditSubtitle => 'Villes, dates, kilos, prix et conditions';

  @override
  String get tripMenuRecurringSubtitle => 'Le même trajet à d\'autres dates';

  @override
  String get tripMenuSaveTemplate => 'Enregistrer en modèle';

  @override
  String get tripMenuSaveTemplateSubtitle =>
      'Pour le republier en quelques gestes';

  @override
  String get tripMenuDeleteSubtitle => 'Le trajet disparaît de vos trajets';

  @override
  String get tripMenuArrivalReadSubtitle => 'Ce que voient les destinataires';

  @override
  String tripDirectRequestLabel(int count) {
    return 'Demande 1 sur $count';
  }

  @override
  String tripDirectRequestSeeAll(int count) {
    return 'Voir les $count demandes';
  }

  @override
  String get tripParcelsLineInTransit => 'en route';

  @override
  String tripParcelsLineTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
      zero: 'Aucun colis',
    );
    return '$_temp0';
  }

  @override
  String get tripParcelsSearchHint => 'Rechercher un colis, un nom, un suivi';

  @override
  String tripParcelsSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis trouvés',
      one: '1 colis trouvé',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSearchEmpty(String query) {
    return 'Aucun colis ne correspond à « $query »';
  }

  @override
  String get tripParcelsSearchClear => 'Effacer la recherche';

  @override
  String get tripActivityRequestsEmpty =>
      'Aucune demande à traiter pour le moment.';

  @override
  String get tripActivityParcelsOpenList => 'Ouvrir la liste des colis';

  @override
  String get tripGainOnlineLabel => 'En ligne';

  @override
  String get tripGainCashLabel => 'En espèces';

  @override
  String get tripGainCashNote => 'À recevoir en main propre.';

  @override
  String tripGainCashGrossNote(String gross, String commission) {
    return '$gross à recevoir en main propre, dont $commission de frais de service avancés sur votre solde Yadony.';
  }

  @override
  String get tripGainTotalLabel => 'Total estimé';

  @override
  String get tripOwnerParcelsFilterAll => 'Tous';

  @override
  String get tripTodoUrgentLabel => 'Urgent';

  @override
  String get tripTodoNextLabel => 'Prochaine action';

  @override
  String tripTodoMoreRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count autres à traiter',
      one: '+ 1 autre à traiter',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoMoreRowSubtitle => 'Voir toute la liste';

  @override
  String tripTodoBadge(int count) {
    return 'À traiter · $count';
  }

  @override
  String tripTodoBadgeSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choses à traiter',
      one: '1 chose à traiter',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDuePassed => 'Délai dépassé';

  @override
  String tripTodoDueInMinutes(int minutes) {
    return 'Expire dans $minutes min';
  }

  @override
  String tripTodoDueInHours(int hours) {
    return 'Expire dans $hours h';
  }

  @override
  String tripTodoDueBeforeTime(String time) {
    return 'Avant $time';
  }

  @override
  String tripTodoDueBeforeDate(String date, String time) {
    return 'Avant le $date à $time';
  }

  @override
  String tripTodoDueBanner(String due, String consequence) {
    return '$due, sinon $consequence.';
  }

  @override
  String get tripTodoDuePassedBanner => 'Délai dépassé.';

  @override
  String get tripTodoConsequencePresence =>
      'l\'expéditeur ne sait pas si vous serez au rendez-vous';

  @override
  String get tripTodoConsequenceScan => 'vous êtes déclaré absent';

  @override
  String get tripTodoConsequenceAmendment => 'la modification expire';

  @override
  String get tripTodoConsequenceSupplement => 'le supplément est perdu';

  @override
  String get tripTodoConsequenceSenderAbsence =>
      'c\'est vous qui êtes déclaré absent';

  @override
  String get tripTodoConsequenceReturn => 'l\'équipe Yadony est alertée';

  @override
  String get tripTodoConsequenceCancelled => 'le colis est annulé';

  @override
  String get tripTodoConsequenceCancelledOrAbsent =>
      'le colis est annulé ou vous êtes déclaré absent';

  @override
  String get tripTodoParcelConsequenceCancelled => 'Sinon le colis est annulé';

  @override
  String get tripTodoParcelConsequenceAbsent =>
      'Sinon vous êtes déclaré absent';

  @override
  String get tripTodoPresenceTitle => 'Présence à confirmer';

  @override
  String tripTodoPresenceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis : rassurez les expéditeurs',
      one: '1 colis : rassurez l\'expéditeur',
    );
    return '$_temp0';
  }

  @override
  String tripTodoScanTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Récupérer $count colis',
      one: 'Récupérer 1 colis',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoScanSubtitle => 'Lisez le QR du colis à la remise';

  @override
  String tripTodoAmendmentTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications à traiter',
      one: 'Modification à traiter',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoAmendmentSubtitle => 'La remise attend votre réponse';

  @override
  String tripTodoAmendmentButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les modifications',
      one: 'Voir la modification',
    );
    return '$_temp0';
  }

  @override
  String tripTodoSupplementTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Frais de $count suppléments à valider',
      one: 'Frais du supplément à valider',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoSupplementSubtitle =>
      'Validez le paiement des frais de service';

  @override
  String get tripTodoSenderAbsenceSubtitle =>
      'La date limite de dépôt est passée';

  @override
  String get tripTodoSenderAbsenceButton => 'Signaler l\'absence';

  @override
  String tripTodoReturnTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rendre $count colis',
      one: 'Rendre 1 colis',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoReturnSubtitle =>
      'Saisissez le code de retour de l\'expéditeur';

  @override
  String get tripTodoReturnButton => 'Saisir le code de retour';

  @override
  String get tripTodoArriveSubtitle => 'Indiquez où retirer les colis';

  @override
  String tripTodoDeliverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Valider $count remises',
      one: 'Valider 1 remise',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDeliverSubtitle =>
      'Photo et code de retrait du destinataire';

  @override
  String tripTodoNotifyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Prévenir $count destinataires',
      one: 'Prévenir 1 destinataire',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoNotifySubtitle => 'Dites-leur que leur colis est arrivé';

  @override
  String tripTodoRecipientDeclinedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinataires ont refusé',
      one: 'Le destinataire a refusé',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoRecipientDeclinedSubtitle =>
      'Demandez un autre destinataire à l\'expéditeur';

  @override
  String get tripTodoRecipientDeclinedButton => 'Voir le destinataire';

  @override
  String get tripTodoInstructionsSubtitle =>
      'À renseigner pour les destinataires';

  @override
  String get tripTodoInstructionsButton => 'Ajouter les instructions';

  @override
  String tripTodoRateTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noter $count expéditeurs',
      one: 'Noter 1 expéditeur',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoRateSubtitle => 'Votre avis aide les autres voyageurs';

  @override
  String tripTodoRateButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noter les expéditeurs',
      one: 'Noter l\'expéditeur',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoPublishTitle => 'Publier le trajet';

  @override
  String get tripTodoPublishSubtitle =>
      'Les expéditeurs ne le voient pas encore';

  @override
  String tripTodoDeliveryContestTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Contester $count signalements',
      one: 'Contester 1 signalement',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDeliveryContestSubtitle =>
      'L\'expéditeur dit que vous ne livrez pas';

  @override
  String tripTodoDeliveryContestButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les signalements',
      one: 'Voir le signalement',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoConsequenceDeliveryContest =>
      'l\'équipe tranche sans votre version';

  @override
  String tripTodoPickupCodeTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count codes de retrait à renouveler',
      one: 'Code de retrait à renouveler',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoPickupCodeSubtitle =>
      'Demandez un nouveau code à l\'expéditeur';

  @override
  String tripTodoPickupCodeButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les colis',
      one: 'Voir le colis',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsLineAwaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attendent votre geste',
      one: '1 attend votre geste',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsLineExternal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hors Yadony',
      one: '1 hors Yadony',
    );
    return '$_temp0';
  }

  @override
  String get tripParcelAwaitingSemantics => 'Attend votre geste';

  @override
  String get videoModalPrimaryFallback => 'Voir la vidéo';

  @override
  String get videoModalSecondaryFallback => 'Commencer';

  @override
  String get videoModalHighlightsTitle => 'Avec Yadony, vous pouvez';

  @override
  String get videoModalPlayerEndSearch => 'Rechercher un trajet';

  @override
  String get videoModalPlayerEndPublish => 'Publier mon trajet';

  @override
  String get videoModalPlayerError =>
      'La vidéo ne peut pas être lue pour le moment.';

  @override
  String videoModalThumbnailSemantics(String title) {
    return 'Lire la vidéo : $title';
  }

  @override
  String get moneyKeywordWarningTitle => 'Envoi d\'argent interdit';

  @override
  String get moneyKeywordWarningBody =>
      'Les espèces, chèques et cartes bancaires ne peuvent pas être confiés à un voyageur (CGU, article 4). Si votre colis n\'en contient pas, ignorez ce message.';

  @override
  String get travelerStatusChipIndividual => 'Particulier';

  @override
  String get travelerStatusSheetTitle => 'Vous voyagez en tant que ?';

  @override
  String get travelerStatusSheetSubtitle =>
      'Les expéditeurs le verront sur votre profil.';

  @override
  String get travelerStatusOptionIndividual => 'Particulier';

  @override
  String get travelerStatusOptionIndividualBody => 'Ce n\'est pas mon métier';

  @override
  String get errorTravelerStatusRequiredTitle => 'Statut à indiquer';

  @override
  String get errorTravelerStatusRequiredMessage =>
      'Indiquez si vous voyagez en tant que particulier ou GP Pro pour continuer à publier.';

  @override
  String get errorTravelerStatusInvalidTitle => 'Demande GP Pro nécessaire';

  @override
  String get errorTravelerStatusInvalidMessage =>
      'Pour voyager à titre professionnel, faites une demande GP Pro.';

  @override
  String get profileFieldTravelerStatusAllCaps => 'Statut de voyageur';

  @override
  String get bidCreateIndividualTravelerTitle =>
      'Ce voyageur est un particulier.';

  @override
  String get bidCreateIndividualTravelerBody =>
      'Le droit de la consommation ne s\'applique pas à votre accord avec lui.';

  @override
  String get travelerStatusRegistrationInvalid =>
      '4 caractères minimum : lettres, chiffres, espace, point, barre oblique ou tiret.';

  @override
  String get infoModalCloseFallback => 'D\'accord';

  @override
  String get infoModalOpenFallback => 'Ouvrir';

  @override
  String profilePublicBusinessLineNumber(String number) {
    return 'Immatriculation n° $number';
  }

  @override
  String get profilePublicBusinessDeclared =>
      'Entreprise déclarée par le voyageur';

  @override
  String get gpProExplainerBody =>
      'Un GP Pro est un voyageur professionnel : il transporte des colis dans le cadre d\'une activité déclarée. Son profil a été examiné par l\'équipe Yadony. Ce badge n\'est pas une garantie de Yadony sur le transport.';

  @override
  String get profileEditSectionActivity => 'Activité';

  @override
  String get profileTravelerStatusNotSet => 'Non renseigné';

  @override
  String get profileTravelerStatusGpPro => 'GP Pro';

  @override
  String profileTravelerStatusGpProNamed(String name) {
    return 'GP Pro · $name';
  }

  @override
  String get profileTravelerStatusChoose => 'Choisir';

  @override
  String get profileTravelerStatusPending => 'En validation';

  @override
  String get profileTravelerStatusHint =>
      'Particulier ou GP Pro : affiché aux expéditeurs sur votre profil.';

  @override
  String get gpProManageTitle => 'Votre statut GP Pro';

  @override
  String get gpProManageHint =>
      'Pour retrouver le badge GP Pro, il faudra refaire une demande.';

  @override
  String get gpProManageResign => 'Redevenir particulier';

  @override
  String get gpProResignConfirmTitle => 'Redevenir particulier ?';

  @override
  String get gpProResignConfirmBody =>
      'Vous perdrez le badge GP Pro et les informations de votre entreprise. Pour le retrouver, il faudra refaire une demande.';

  @override
  String get gpProResignDone => 'Vous êtes de nouveau particulier.';

  @override
  String get gpProResignFailed =>
      'Impossible de redevenir particulier pour le moment. Réessayez.';

  @override
  String get travelerStatusOptionGpPro => 'GP Pro';

  @override
  String get travelerStatusOptionGpProBody =>
      'Je transporte à titre professionnel';

  @override
  String get travelerStatusIndividualConfirmation =>
      'En choisissant Particulier, je confirme voyager à titre personnel.';

  @override
  String get publishBlockedAppBarTitle => 'Créer un trajet';

  @override
  String publishBlockedStatusTitle(int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'Limite de $limit trajets atteinte ce mois-ci',
      one: 'Limite de $limit trajet atteinte ce mois-ci',
    );
    return '$_temp0';
  }

  @override
  String get publishBlockedStatusTitleNoLimit =>
      'Limite de trajets atteinte ce mois-ci';

  @override
  String get publishBlockedStatusBody =>
      'Pour continuer, dites-nous comment vous voyagez.';

  @override
  String get publishBlockedLimitTitle =>
      'Vous ne pouvez plus créer de trajet ce mois-ci';

  @override
  String publishBlockedLimitBody(int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'Un particulier peut publier $limit trajets par mois.',
      one: 'Un particulier peut publier $limit trajet par mois.',
    );
    return '$_temp0';
  }

  @override
  String publishBlockedResumeOn(String date) {
    return 'Vous pourrez de nouveau publier à partir du $date.';
  }

  @override
  String get publishBlockedResumeNextMonth =>
      'Vous pourrez de nouveau publier le mois prochain.';

  @override
  String get publishBlockedBecomeGpPro =>
      'Pour publier davantage, devenez GP Pro.';

  @override
  String get publishBlockedBecomeGpProCta => 'Devenir GP Pro';

  @override
  String get publishBlockedPendingTitle =>
      'Votre demande GP Pro est en cours d\'examen';

  @override
  String get publishBlockedPendingBody =>
      'L\'équipe Yadony vous prévient par notification. Vous pourrez publier dès la validation.';

  @override
  String get publishBlockedPendingCta => 'Voir ma demande';

  @override
  String get gpProBusinessNameLabel => 'Raison sociale';

  @override
  String get gpProRegistrationLabel => 'Numéro d\'entreprise';

  @override
  String get gpProRegistrationHint => 'SIRET, NINEA, RCCM ou équivalent.';

  @override
  String get gpProRegistrationInvalid =>
      'Entre 4 et 40 caractères, en commençant par une lettre ou un chiffre (espace, point, barre oblique et tiret acceptés ensuite).';

  @override
  String get gpProCountryLabel => 'Pays d\'immatriculation';

  @override
  String get gpProErrorBusinessIncomplete =>
      'Renseignez la raison sociale, le numéro d\'entreprise et le pays.';

  @override
  String get errorMonthlyLimitReachedTitle => 'Limite mensuelle atteinte';

  @override
  String get errorMonthlyLimitReachedMessage =>
      'Vous avez atteint votre limite de trajets pour ce mois-ci. Vous pourrez publier de nouveau le mois prochain, ou devenir GP Pro.';

  @override
  String get errorGpProPendingTitle => 'Demande GP Pro en cours d\'examen';

  @override
  String get errorGpProPendingMessage =>
      'Vous pourrez publier dès que l\'équipe Yadony aura validé votre demande GP Pro.';

  @override
  String publishBlockedResumeOnFirst(String month) {
    return 'Vous pourrez de nouveau publier à partir du 1er $month.';
  }

  @override
  String get videoModalDontShowAgain => 'Ne plus afficher';

  @override
  String get profileSectionGpPro => 'GP Pro';

  @override
  String get profileGpProBecome => 'Devenir GP Pro';

  @override
  String get profileGpProBecomeSubtitle =>
      'Profil professionnel validé par l\'équipe.';

  @override
  String get profileGpProApplication => 'Demande GP Pro';

  @override
  String get profileGpProActivePill => 'Actif';

  @override
  String get taxInfoScreenTitle => 'Informations fiscales';

  @override
  String get taxInfoReason =>
      'Obligation légale de transmission à l\'administration fiscale. Vos informations sont chiffrées.';

  @override
  String get taxInfoLearnMore => 'En savoir plus';

  @override
  String get taxInfoNeverBlocking =>
      'Rien n\'est bloqué dans l\'app : vous pouvez le faire plus tard.';

  @override
  String get taxInfoNumberLabel => 'Numéro fiscal';

  @override
  String get taxInfoNumberHint =>
      'Le numéro d\'identification fiscale attribué par votre pays de résidence fiscale.';

  @override
  String get taxInfoNumberInvalid =>
      'Entre 4 et 40 caractères : lettres et chiffres, avec espace, point, tiret ou barre oblique au milieu.';

  @override
  String get taxInfoCountryLabel => 'Pays d\'émission du numéro';

  @override
  String get taxInfoVatLabel => 'Numéro de TVA (facultatif)';

  @override
  String get taxInfoSummaryVatLabel => 'Numéro de TVA';

  @override
  String get taxInfoVatNone => 'Non renseigné';

  @override
  String get taxInfoSummaryTitle => 'Informations enregistrées';

  @override
  String get taxInfoSummaryBody =>
      'Elles sont chiffrées. Pour votre sécurité, le numéro n\'est jamais affiché en entier.';

  @override
  String get taxInfoSave => 'Enregistrer';

  @override
  String get taxInfoLater => 'Plus tard';

  @override
  String get taxInfoEdit => 'Modifier';

  @override
  String get taxInfoCancelEdit => 'Annuler';

  @override
  String get taxInfoSaved => 'Informations fiscales enregistrées.';

  @override
  String get taxInfoUnavailableTitle => 'Rien à renseigner';

  @override
  String get taxInfoUnavailableBody =>
      'Aucune information fiscale ne vous est demandée pour le moment.';

  @override
  String get taxInfoClose => 'Fermer';

  @override
  String get taxInfoFailureTitle => 'Chargement impossible';

  @override
  String get taxInfoFailureBody => 'Vérifiez votre connexion, puis réessayez.';

  @override
  String get taxInfoErrorInvalid =>
      'Ce numéro n\'a pas été accepté. Vérifiez-le, puis réessayez.';

  @override
  String get taxInfoErrorNetwork =>
      'Connexion impossible. Vérifiez votre réseau, puis réessayez.';

  @override
  String get taxInfoErrorUnavailable =>
      'Cette fonction n\'est pas disponible pour le moment.';

  @override
  String get taxInfoErrorGeneric =>
      'Enregistrement impossible pour le moment. Réessayez dans un instant.';

  @override
  String get taxInfoBannerTitle => 'Informations fiscales';

  @override
  String get taxInfoBannerBody =>
      'Obligation légale de transmission à l\'administration fiscale. Cela ne bloque rien.';

  @override
  String get taxInfoBannerAction => 'Compléter';

  @override
  String get taxInfoRowLabel => 'Informations fiscales';

  @override
  String get taxInfoRowSubtitle => 'Voir ou modifier';

  @override
  String get taxInfoCountryHint => 'Le pays qui a délivré ce numéro.';

  @override
  String get taxInfoSaveMissingNumber =>
      'Renseignez votre numéro fiscal pour enregistrer.';

  @override
  String get taxInfoSaveMissingVat =>
      'Vérifiez le numéro de TVA pour enregistrer.';

  @override
  String get taxInfoSaveMissingCountry =>
      'Choisissez le pays d\'émission du numéro pour enregistrer.';

  @override
  String get taxInfoCollectIntro =>
      'La loi nous oblige à transmettre chaque année aux impôts les sommes reçues par les voyageurs qui habitent dans l\'Union européenne (obligation DAC7).';

  @override
  String get taxInfoCollectNoTax =>
      'Cela n\'entraîne pas forcément d\'impôt pour vous.';

  @override
  String get taxInfoCollectPrefilled =>
      'Nous avons déjà repris les informations de votre pièce d\'identité.';

  @override
  String taxInfoCollectMissing(String fields) {
    return 'Il nous manque seulement : $fields.';
  }

  @override
  String get taxInfoMissingName => 'vos nom et prénom';

  @override
  String get taxInfoMissingBirthDate => 'votre date de naissance';

  @override
  String get taxInfoMissingAddress => 'votre adresse';

  @override
  String get taxInfoMissingTaxNumber => 'votre numéro fiscal';

  @override
  String get taxInfoWhereToFind =>
      'Où trouver votre numéro fiscal ? Il est en haut de votre déclaration de revenus ou de votre avis d\'impôt, et dans votre espace particulier sur impots.gouv.fr.';

  @override
  String get taxInfoKnownTitle => 'Repris de votre pièce d\'identité';

  @override
  String get taxInfoKnownProfileTitle => 'Déjà dans votre profil';

  @override
  String get taxInfoNameLabel => 'Nom et prénom';

  @override
  String get taxInfoFirstNameLabel => 'Prénom';

  @override
  String get taxInfoLastNameLabel => 'Nom';

  @override
  String get taxInfoBirthDateLabel => 'Date de naissance';

  @override
  String get taxInfoAddressLabel => 'Adresse';

  @override
  String get taxInfoStreetLabel => 'Numéro et rue';

  @override
  String get taxInfoLine2Label => 'Complément (facultatif)';

  @override
  String get taxInfoPostalCodeLabel => 'Code postal';

  @override
  String get taxInfoCityLabel => 'Ville';

  @override
  String taxInfoAddressCountry(String country) {
    return 'Pays de résidence : $country';
  }

  @override
  String get taxInfoNotMyAddress => 'Ce n\'est plus mon adresse';

  @override
  String get taxInfoKeepAddress => 'Garder l\'adresse de ma pièce';

  @override
  String get taxInfoNoTaxNumber => 'Je n\'ai pas de numéro fiscal';

  @override
  String get taxInfoBirthPlaceLabel => 'Lieu de naissance (ville, pays)';

  @override
  String get taxInfoBirthPlaceHint =>
      'Sans numéro fiscal, indiquez votre lieu de naissance (ville et pays).';

  @override
  String get taxInfoBirthPlaceSaved =>
      'Lieu de naissance déjà enregistré. Saisissez-le de nouveau pour le changer.';

  @override
  String get taxInfoNumberFrInvalid =>
      'Le numéro fiscal français compte exactement 13 chiffres.';

  @override
  String get taxInfoFieldInvalid => 'Valeur refusée. Vérifiez ce champ.';

  @override
  String get taxInfoSaveMissingName =>
      'Renseignez vos nom et prénom pour enregistrer.';

  @override
  String get taxInfoSaveMissingBirthDate =>
      'Choisissez votre date de naissance pour enregistrer.';

  @override
  String get taxInfoSaveMissingAddress =>
      'Complétez votre adresse pour enregistrer.';

  @override
  String get taxInfoSaveMissingBirthPlace =>
      'Renseignez votre lieu de naissance pour enregistrer.';

  @override
  String get taxInfoSaveMissingResidence =>
      'Choisissez votre pays de résidence pour enregistrer.';

  @override
  String get taxInfoErrorReadOnly =>
      'Cette information vient de votre pièce d\'identité et ne peut pas être modifiée.';

  @override
  String get taxInfoErrorNotApplicable =>
      'Ces informations ne vous sont pas demandées.';

  @override
  String get taxInfoResidenceTitle => 'Votre pays de résidence';

  @override
  String get taxInfoResidenceBody =>
      'Indiquez le pays où vous habitez. Si c\'est un pays de l\'Union européenne, la loi nous demande quelques informations fiscales (obligation DAC7). Sinon, vous n\'avez rien d\'autre à fournir.';

  @override
  String get taxInfoResidenceLabel => 'Pays de résidence';

  @override
  String get taxInfoResidenceHint => 'Le pays de votre adresse principale.';

  @override
  String get taxInfoResidenceSaved =>
      'Pays enregistré. Vous n\'avez rien d\'autre à fournir.';

  @override
  String get taxInfoResidenceSavedMore =>
      'Pays enregistré. Il nous manque encore quelques informations.';

  @override
  String get taxInfoNotConcerned =>
      'Aucune information fiscale ne vous est demandée.';

  @override
  String get taxInfoCompleteTitle => 'Tout est à jour';

  @override
  String get taxInfoCompleteBody => 'Vous n\'avez rien d\'autre à fournir.';

  @override
  String get taxInfoRowSubtitleToComplete => 'À compléter';

  @override
  String get taxInfoTeamWillContact =>
      'L\'équipe Yadony vous contactera pour compléter ce dossier.';

  @override
  String get taxInfoBannerResidenceBody =>
      'Indiquez votre pays de résidence. Cela ne bloque rien.';

  @override
  String get taxInfoNothingNew =>
      'Nous avons bien reçu vos informations. L\'équipe Yadony reviendra vers vous si besoin.';

  @override
  String get taxInfoVatWillBeErased =>
      'Laisser ce champ vide supprime votre numéro de TVA enregistré.';

  @override
  String get inquiryAskTileTitle => 'Poser une question';

  @override
  String inquiryAskTileSubtitle(String name) {
    return 'Écrivez à $name avant de réserver';
  }

  @override
  String get inquiryAskUnavailable =>
      'Les questions ne sont plus possibles sur ce trajet.';

  @override
  String get inquiryAskNotYetAvailable =>
      'Poser une question n\'est pas encore disponible.';

  @override
  String inquiryAskTileBadge(int limit) {
    return '$limit messages';
  }

  @override
  String inquiryQuotaRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages restants',
      one: '1 message restant',
      zero: 'Plus de message avant réservation',
    );
    return '$_temp0';
  }

  @override
  String inquiryIntroNote(int limit, String name) {
    return 'Vous pouvez envoyer $limit messages avant de réserver. $name peut répondre sans limite. Texte seul, sans photo.';
  }

  @override
  String get inquiryLimitReachedNote =>
      'Limite atteinte. Réservez pour continuer la discussion.';

  @override
  String inquiryLockedBarMessage(int limit, String name) {
    return 'Vous avez utilisé vos $limit messages. Faites une demande à $name pour continuer à discuter sans limite.';
  }

  @override
  String get inquiryBookingCardTitle => 'Prêt à réserver ?';

  @override
  String get inquirySendLimitError =>
      'Limite de messages atteinte. Réservez pour continuer.';

  @override
  String get tripLikeTooltip => 'J\'aime';

  @override
  String get tripUnlikeTooltip => 'Je n\'aime plus';

  @override
  String tripLikeCountSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes aiment ce trajet',
      one: '$count personne aime ce trajet',
    );
    return '$_temp0';
  }

  @override
  String get tripLikeLoginInviteTitle => 'Connectez-vous pour aimer ce trajet.';

  @override
  String get tripLikeLoginInviteBody =>
      'Un j\'aime est lié à votre compte : il montre au voyageur que son trajet intéresse.';

  @override
  String get tripShareLoginInviteTitle =>
      'Connectez-vous pour partager ce trajet.';

  @override
  String get tripShareLoginInviteBody =>
      'Avec un compte Yadony, partagez l\'affiche du trajet : image, lien et légende prêts à envoyer.';

  @override
  String get phoneVerificationNone => 'Non vérifié';

  @override
  String get phoneVerificationYadony => 'Vérifié par Yadony';

  @override
  String get phoneVerificationSms => 'Vérifié';

  @override
  String get contactPhoneDeclareTitle => 'Pas de SMS dans ce pays';

  @override
  String get contactPhoneDeclareMessage =>
      'Les SMS n\'arrivent pas dans ce pays. Vous pouvez enregistrer ce numéro sans le vérifier : il servira à vous appeler et à vous retrouver, jamais à vous connecter ni à payer.';

  @override
  String get contactPhoneDeclareAction => 'Enregistrer sans vérifier';

  @override
  String get contactPhoneDeclaredSuccess => 'Numéro enregistré.';

  @override
  String get errorPhoneDeclareNotAllowedTitle => 'Code SMS disponible';

  @override
  String get errorPhoneDeclareNotAllowedMessage =>
      'Ce numéro peut recevoir un code par SMS. Touchez « Envoyer le code » pour le vérifier.';

  @override
  String get usernameSheetTitle => 'Mon identifiant';

  @override
  String get usernameSheetIntro =>
      'C\'est ce que les autres saisissent pour vous ajouter comme destinataire. Il ne montre ni votre nom ni votre numéro.';

  @override
  String get usernameFieldLabel => 'Identifiant';

  @override
  String get usernameTaken => 'Cet identifiant est déjà pris.';

  @override
  String get usernameRecentlyReleased =>
      'Cet identifiant a servi récemment, il n\'est pas encore libre.';

  @override
  String get usernameAvailable => 'Disponible';

  @override
  String get usernameTrySuggestions => 'Essayez plutôt';

  @override
  String get usernameInvalidFormat =>
      'Utilisez 3 à 20 caractères : minuscules, chiffres, point et tiret bas.';

  @override
  String get usernameReserved =>
      'Cet identifiant est réservé. Choisissez-en un autre.';

  @override
  String get usernameLooksLikePhone =>
      'Un identifiant ne peut pas ressembler à un numéro de téléphone.';

  @override
  String usernameChangeTooSoon(String date) {
    return 'Modification possible le $date.';
  }

  @override
  String get usernameUnchanged => 'C\'est déjà votre identifiant.';

  @override
  String get usernameSaved => 'Identifiant modifié';

  @override
  String get usernameHelp =>
      '3 à 20 caractères : minuscules, chiffres, point et tiret bas. Modifiable une fois tous les 30 jours.';

  @override
  String get usernameHelpAvailable =>
      '3 à 20 caractères : minuscules, chiffres, point et tiret bas. Votre identifiant actuel reste réservé 30 jours.';

  @override
  String get usernameChangeTooSoonNoDate =>
      'Vous avez déjà changé d\'identifiant récemment. Réessayez plus tard.';

  @override
  String get usernameQuota =>
      'Trop de vérifications pour le moment. Réessayez dans une heure.';

  @override
  String get usernameCheckFailed => 'Vérification impossible. Réessayez.';

  @override
  String get usernameCopied => 'Identifiant copié';

  @override
  String usernameCopySemantics(String username) {
    return 'Identifiant $username, toucher pour copier';
  }

  @override
  String get profileEditUsernameLabel => 'Identifiant Yadony';

  @override
  String get usernameUnavailableNow => 'Indisponible pour le moment';

  @override
  String get usernameGuestForbidden =>
      'Créez un compte pour choisir votre identifiant.';

  @override
  String get designateYadonyUserChoice => 'Un utilisateur Yadony';

  @override
  String get designateYadonyUserTitle => 'Un utilisateur Yadony';

  @override
  String get designateYadonyUserIntro =>
      'Saisissez son identifiant. Il confirmera qu\'il est bien le destinataire.';

  @override
  String get designateYadonyUserChoose => 'Choisir';

  @override
  String get designateYadonyUserUnavailable =>
      'Cette désignation n\'est pas encore disponible.';

  @override
  String get designatedUserPending => 'En attente de confirmation';

  @override
  String get recipientNotConfirmedLabel => 'Destinataire non confirmé';

  @override
  String get errorRecipientIsTravelerTitle => 'Destinataire impossible';

  @override
  String get errorRecipientIsTravelerMessage =>
      'Le voyageur de ce trajet ne peut pas être le destinataire du colis. Choisissez une autre personne.';

  @override
  String get errorRecipientLookupQuotaTitle => 'Trop de recherches';

  @override
  String get errorRecipientLookupQuotaMessage =>
      'Trop de recherches. Réessayez dans une heure.';

  @override
  String get errorRecipientModeConflictTitle => 'Destinataire en double';

  @override
  String get errorRecipientModeConflictMessage =>
      'Choisissez un identifiant Yadony ou saisissez un nom et un numéro, pas les deux.';

  @override
  String get errorRecipientRequiredTitle => 'Destinataire manquant';

  @override
  String get errorRecipientRequiredMessage =>
      'Indiquez un destinataire pour ce colis.';

  @override
  String get designateYadonyUserAlreadyRecipient =>
      'C\'est déjà le destinataire de ce colis.';

  @override
  String get recipientChangeUsernameWarning =>
      'Ce compte remplace l\'ancien destinataire : le code de retrait et le lien de suivi seront renouvelés, et l\'ancien destinataire n\'y aura plus accès.';

  @override
  String get cancelScaleNoticeText =>
      'Annulation : des frais peuvent s\'appliquer après acceptation par le voyageur.';

  @override
  String get cancelScaleNoticeLink => 'Voir le barème';

  @override
  String get cancelScaleSheetTitle => 'Barème des frais d\'annulation';

  @override
  String cancelScaleMoreThan(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Plus de $days jours avant le départ',
      one: 'Plus de 1 jour avant le départ',
    );
    String _temp1 = intl.Intl.pluralLogic(
      percent,
      locale: localeName,
      other: '$percent %',
      zero: 'aucun frais',
    );
    return '$_temp0 : $_temp1';
  }

  @override
  String cancelScaleBetween(int from, int to, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      from,
      locale: localeName,
      other: '$from jours',
      one: '1 jour',
    );
    String _temp1 = intl.Intl.pluralLogic(
      to,
      locale: localeName,
      other: '$to jours',
      one: '1 jour',
    );
    return 'De $_temp0 à $_temp1 : $percent %';
  }

  @override
  String cancelScaleLessThan(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'de $days jours',
      one: 'd\'un jour',
    );
    return 'Moins $_temp0, jour du départ ou après : $percent %';
  }

  @override
  String cancelScaleCap(String fee) {
    return 'Plafond : $fee par colis';
  }

  @override
  String get cancelScaleExactAmount =>
      'Le montant exact est affiché avant que vous confirmiez une annulation.';

  @override
  String get cancelScaleCashNote =>
      'Les frais ne s\'appliquent pas aux paiements en espèces.';

  @override
  String nextActionSenderAcceptedTitle(String traveler) {
    return 'Préparez la remise avec $traveler';
  }

  @override
  String nextActionSenderAcceptedBody(String recipient) {
    return 'Ouvrez le QR avant la rencontre. Après son scan, vous recevrez le code de retrait à donner à $recipient.';
  }

  @override
  String nextActionSenderCodeTitle(String recipient) {
    return 'Envoyez le code à $recipient';
  }

  @override
  String nextActionSenderCodeBody(String traveler) {
    return 'Sans ce code, $traveler ne lui remettra pas le colis.';
  }

  @override
  String nextActionSenderArrivedTitle(String city) {
    return 'Votre colis est arrivé à $city';
  }

  @override
  String nextActionSenderArrivedBody(String recipient) {
    return '$recipient doit présenter son code pour prendre le colis. Rappelez-le-lui au besoin.';
  }

  @override
  String get nextActionSelfKeepCodeTitle => 'Gardez votre code de retrait';

  @override
  String nextActionSelfKeepCodeBody(String traveler) {
    return 'Sans ce code, $traveler ne vous remettra pas le colis.';
  }

  @override
  String get nextActionSelfWithdrawTitle => 'Retirez votre colis';

  @override
  String nextActionSelfWithdrawBody(String traveler) {
    return 'Donnez votre code à $traveler pour récupérer le colis.';
  }

  @override
  String nextActionTravelerAcceptedTitle(String sender) {
    return 'À la remise, scannez le QR de $sender';
  }

  @override
  String get nextActionTravelerAcceptedBody =>
      'À l\'arrivée, ne remettez rien sans le code à 6 chiffres du destinataire.';

  @override
  String get nextActionTravelerTransitTitle => 'Rappel pour l\'arrivée';

  @override
  String get nextActionTravelerTransitBody =>
      'Le destinataire vous donnera un code à 6 chiffres. Ce n\'est pas le numéro DON-…';

  @override
  String get nextActionTravelerArrivedTitle => 'Ne remettez rien sans le code';

  @override
  String nextActionTravelerArrivedBody(String recipient, String sender) {
    return 'Demandez à $recipient son code à 6 chiffres. Sans code, appelez $sender.';
  }

  @override
  String get nextActionRecipientArrivedTitle => 'Retirez votre colis';

  @override
  String nextActionRecipientArrivedBody(String traveler) {
    return 'Donnez votre code à $traveler pour récupérer le colis.';
  }

  @override
  String get nextActionFallbackTraveler => 'votre voyageur';

  @override
  String get nextActionFallbackSender => 'l\'expéditeur';

  @override
  String get nextActionFallbackRecipientYour => 'votre destinataire';

  @override
  String get nextActionFallbackCity => 'la ville d\'arrivée';

  @override
  String nextActionTravelerArrivedBodyNoName(String sender) {
    return 'Demandez au destinataire son code à 6 chiffres. Sans code, appelez $sender.';
  }

  @override
  String get nextActionSelfWithdrawBodyNoName =>
      'Donnez votre code au voyageur pour récupérer le colis.';

  @override
  String get nextActionRecipientArrivedBodyNoName =>
      'Donnez votre code au voyageur pour récupérer le colis.';

  @override
  String bidDetailSendCodeTo(String name) {
    return 'Envoyer le code à $name';
  }

  @override
  String get bidDetailSendCode => 'Envoyer le code';

  @override
  String bidDetailResendCodeTo(String name) {
    return 'Renvoyer le code à $name';
  }

  @override
  String get bidDetailResendCode => 'Renvoyer le code';

  @override
  String get bidDetailSeeMyCode => 'Voir mon code';

  @override
  String get bidDetailValidateWithCode => 'Valider avec le code';

  @override
  String parcelCallPerson(String name) {
    return 'Appeler $name';
  }

  @override
  String get parcelCallTraveler => 'Appeler le voyageur';

  @override
  String get parcelCallSender => 'Appeler l\'expéditeur';

  @override
  String get scanConfirmNoCodeTitle => 'Pas de code, pas de remise';

  @override
  String get scanConfirmNoCodeQuestion => 'Le destinataire n\'a pas le code ?';

  @override
  String get parcelModalFallbackRecipient => 'votre destinataire';

  @override
  String get parcelModalFallbackTraveler => 'votre voyageur';

  @override
  String get parcelModalFallbackSender => 'l\'expéditeur';

  @override
  String get parcelModalFallbackArrivalCity => 'la ville d\'arrivée';

  @override
  String tripPublishKgPriceDecrease(String step) {
    return 'Baisser le prix de $step';
  }

  @override
  String tripPublishKgPriceIncrease(String step) {
    return 'Monter le prix de $step';
  }

  @override
  String tripPublishKgPriceSemantics(String price) {
    return 'Prix au kilo : $price';
  }

  @override
  String get tripPublishKgPriceMostCommon =>
      'Prix le plus courant sur ce trajet';

  @override
  String tripPublishKgPriceReset(String price) {
    return 'Revenir au prix conseillé ($price)';
  }

  @override
  String tripPublishKgPriceBounds(String min, String max) {
    return 'Entre $min et $max le kilo';
  }

  @override
  String tripPublishEarningsIfFull(String kg) {
    return 'Si vous remplissez vos $kg kg';
  }

  @override
  String get tripPublishEarningsPerKg => 'Pour chaque kilo transporté';

  @override
  String tripPublishEarningsAmount(String amount) {
    return 'Vous touchez $amount';
  }

  @override
  String get tripPublishEarningsFeesNote =>
      'Les frais Yadony sont payés par l\'expéditeur, en plus de votre prix.';

  @override
  String get tripPublishItemPricesTitle => 'Prix par article';

  @override
  String get tripPublishItemPricesOptional => 'Facultatif';

  @override
  String get tripPublishItemPricesPitch =>
      'Un téléphone ou un ordinateur pèse peu mais vaut plus. Fixez-leur un prix, l\'expéditeur le voit tout de suite.';

  @override
  String tripPublishItemPriceExample(String label, String price) {
    return '$label · $price';
  }

  @override
  String get tripPublishItemPricesAddCta => 'Ajouter mes prix';

  @override
  String tripPublishItemPricesRestPerKg(String price) {
    return 'Le reste est compté au kilo, à $price/kg.';
  }

  @override
  String get tripPublishPaymentMethodMissing =>
      'Choisissez au moins un moyen de paiement';

  @override
  String get tripEditKgPriceNoneInfo =>
      'Ce trajet est vendu uniquement aux prix par article';

  @override
  String get tripEditKgPriceAddCta => 'Ajouter un prix au kilo';

  @override
  String get tripEditKgPriceRemoveCta => 'Retirer le prix au kilo';

  @override
  String get tripPublishDepartureBlockLabel => 'Départ';

  @override
  String get tripPublishArrivalBlockLabel => 'Arrivée';

  @override
  String get tripPublishOptionalSuffix => '(facultatif)';

  @override
  String get tripPublishArrivalTimeLabel => 'Heure d\'arrivée';

  @override
  String get tripPublishStopsBlockLabel => 'Escales';

  @override
  String get tripPublishFieldPickupAddressName => 'Lieu de remise';

  @override
  String get tripPublishFieldDeliveryAddressName => 'Lieu de récupération';

  @override
  String get tripPublishFieldTransportModeName => 'Mode de transport';

  @override
  String tripStepMissingBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il reste $count champs obligatoires à remplir avant de continuer.',
      one: 'Il reste 1 champ obligatoire à remplir avant de continuer.',
    );
    return '$_temp0';
  }

  @override
  String tripStepMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il manque $count champs :',
      one: 'Il manque 1 champ :',
    );
    return '$_temp0';
  }

  @override
  String get tripRecurrenceSubtitle =>
      'Mêmes villes, kilos, prix et adresses à chaque date';

  @override
  String get tripRecurrenceWeekly => 'Chaque semaine';

  @override
  String get tripRecurrenceBiweekly => 'Toutes les 2 semaines';

  @override
  String get tripRecurrenceMonthly => 'Chaque mois';

  @override
  String tripRecurrenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets seront publiés',
      one: '1 trajet sera publié',
    );
    return '$_temp0';
  }

  @override
  String get tripRecurrenceChooseDates => 'Choisir les dates';

  @override
  String get tripRecurrencePickDateFirst =>
      'Choisissez d\'abord la date de départ : les dates suivantes en découlent.';

  @override
  String get tripRecurrenceMultiLegHint =>
      'Pas de récurrence pour un voyage en plusieurs étapes. Retirez les étapes ajoutées pour la proposer.';

  @override
  String get tripRecurrenceDatesSheetTitle => 'Dates de vos trajets';

  @override
  String tripRecurrenceDatesSheetSubtitle(String date) {
    return 'Le premier trajet part le $date. Touchez un jour pour l\'ajouter ou le retirer.';
  }

  @override
  String get tripRecurrenceDatesDone => 'Valider';

  @override
  String tripRecurrenceSeriesPublishing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Publication des $count autres dates…',
      one: 'Publication de l\'autre date…',
    );
    return '$_temp0';
  }

  @override
  String get tripPublishedItemPricesProposalTitle =>
      'Vous n\'avez pas mis de prix par article';

  @override
  String get tripPublishedItemPricesProposalBody =>
      'Les téléphones et ordinateurs rapportent plus avec un prix fixe. Voici les prix pratiqués sur ce trajet : gardez-les ou changez-les.';

  @override
  String get tripPublishedItemPricesNextTrips =>
      'Ils vaudront pour vos prochains trajets, pas pour celui-ci.';

  @override
  String get tripPublishedItemPricesEmptyBody =>
      'Un téléphone ou un ordinateur rapporte plus avec un prix fixe. Vos prix vaudront pour vos prochains trajets.';

  @override
  String get tripPublishedItemPricesAddCta => 'Ajouter';

  @override
  String get tripPublishedItemPricesAddedTitle =>
      'Prix ajoutés pour vos prochains trajets';

  @override
  String tripPublishedItemPricesAddedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count prix par article dans votre profil. Ce trajet garde son prix au kilo.',
      one:
          '1 prix par article dans votre profil. Ce trajet garde son prix au kilo.',
    );
    return '$_temp0';
  }

  @override
  String get tripPublishedItemPricesSeeCta => 'Voir mes prix';

  @override
  String get tripPublishedItemPricesAddFailed =>
      'Les prix n\'ont pas pu être ajoutés. Réessayez.';

  @override
  String get nextActionSelfAcceptedBody =>
      'Ouvrez le QR avant la rencontre. Après son scan, vous recevrez votre code de retrait : gardez-le pour l\'arrivée.';

  @override
  String nextActionTravelerArrivedBodyContact(String recipient, String sender) {
    return 'Demandez à $recipient son code à 6 chiffres. Sans code, contactez $sender.';
  }

  @override
  String nextActionTravelerArrivedBodyNoNameContact(String sender) {
    return 'Demandez au destinataire son code à 6 chiffres. Sans code, contactez $sender.';
  }

  @override
  String get publishIntroKycNotice =>
      'Vous vérifierez votre identité avant de publier, en 2 minutes.';

  @override
  String get publishKycGateTitle => 'Dernière étape : vérifiez votre identité';

  @override
  String get publishKycGateBodyTrip =>
      'Votre trajet est enregistré. Vérifiez votre identité (environ 2 minutes) puis publiez-le. Les expéditeurs voient que vous êtes vérifié : c\'est ce qui les met en confiance.';

  @override
  String get publishKycGateBodyRequest =>
      'Votre demande est enregistrée. Vérifiez votre identité (environ 2 minutes) puis publiez-la. Les voyageurs voient que vous êtes vérifié : c\'est ce qui les met en confiance.';

  @override
  String get publishKycGateBodyUnsaved =>
      'Vérifiez votre identité (environ 2 minutes) puis publiez. Les autres membres voient que vous êtes vérifié : c\'est ce qui les met en confiance.';

  @override
  String get publishKycGateRejectedNote =>
      'Votre précédente vérification n\'a pas abouti : recommencez-la avec une pièce d\'identité valide.';

  @override
  String get publishKycGateVerifyAction => 'Vérifier mon identité';

  @override
  String get publishKycGatePendingTitle => 'Vérification en cours';

  @override
  String get publishKycGatePendingBodyTrip =>
      'Nous vérifions votre identité et vous préviendrons dès que c\'est fait. Votre trajet est enregistré : il vous attend pour être publié.';

  @override
  String get publishKycGatePendingBodyRequest =>
      'Nous vérifions votre identité et vous préviendrons dès que c\'est fait. Votre demande est enregistrée : elle vous attend pour être publiée.';

  @override
  String get publishKycGatePendingBodyUnsaved =>
      'Nous vérifions votre identité et vous préviendrons dès que c\'est fait.';

  @override
  String get publishKycGatePendingStatusAction => 'Voir ma vérification';

  @override
  String get kycSessionUnavailable =>
      'La vérification d\'identité est momentanément indisponible. Réessayez dans quelques minutes.';

  @override
  String get kycSessionUnavailableDraftSaved =>
      'La vérification d\'identité est momentanément indisponible. Votre saisie est enregistrée : réessayez dans quelques minutes.';

  @override
  String get bidKycGateBody =>
      'Votre demande est prête. Vérifiez votre identité (environ 2 minutes) puis envoyez-la.';

  @override
  String get bidKycGatePendingBody =>
      'Nous vérifions votre identité et vous préviendrons dès que c\'est fait. Votre demande reste prête sur cet écran : vous l\'enverrez dès que votre identité sera vérifiée.';

  @override
  String get bidKycGateVerifiedMessage =>
      'Identité vérifiée : nous envoyons votre demande.';

  @override
  String seriesDatesSheetTitle(String name) {
    return 'Dates de $name';
  }

  @override
  String seriesDatesSheetSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates',
      one: '1 date',
    );
    return '$_temp0';
  }

  @override
  String seriesDatesMoreSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les $count autres dates',
      one: 'Voir 1 autre date',
    );
    return '$_temp0';
  }

  @override
  String get seriesDateOpenError =>
      'Impossible d\'ouvrir ce trajet pour le moment.';

  @override
  String get errorCompanyRequiredTitle => 'Réservé aux sociétés';

  @override
  String get errorCompanyRequiredMessage =>
      'Cette fonction est réservée aux comptes société.';

  @override
  String get errorStoreLimitReachedTitle => 'Limite de magasins atteinte';

  @override
  String get errorStoreLimitReachedMessage =>
      'Vous ne pouvez pas ajouter d\'autre magasin. Archivez-en un ou contactez le support.';

  @override
  String get errorStoreInUseTitle => 'Magasin encore utilisé';

  @override
  String get errorStoreInUseMessage =>
      'Ce magasin est le départ ou l\'arrivée d\'un trajet en cours. Archivez-le une fois ce trajet terminé.';

  @override
  String get errorStoreHoursInvalidTitle => 'Horaires incorrects';

  @override
  String get errorStoreHoursInvalidMessage =>
      'Vérifiez les horaires : l\'ouverture doit être avant la fermeture, sans chevauchement.';

  @override
  String get errorStorePhoneInvalidTitle => 'Numéro incorrect';

  @override
  String get errorStorePhoneInvalidMessage =>
      'Entrez le numéro avec l\'indicatif du pays, par exemple +33 6 12 34 56 78.';

  @override
  String get errorStoreTimezoneInvalidTitle => 'Fuseau horaire incorrect';

  @override
  String get errorStoreTimezoneInvalidMessage =>
      'Choisissez de nouveau le pays et la ville du magasin.';

  @override
  String get errorStoreNotActiveTitle => 'Magasin archivé';

  @override
  String get errorStoreNotActiveMessage =>
      'Ce magasin n\'est plus actif. Choisissez-en un autre.';

  @override
  String get errorStoreRequiredForStorekeeperTitle => 'Choisissez un magasin';

  @override
  String get errorStoreRequiredForStorekeeperMessage =>
      'Un magasinier doit être rattaché à un magasin.';

  @override
  String get errorStoreNotAllowedForTravelerTitle => 'Pas de magasin ici';

  @override
  String get errorStoreNotAllowedForTravelerMessage =>
      'Un voyageur n\'est pas rattaché à un magasin. Retirez le magasin choisi.';

  @override
  String get errorCompanyMemberExistsTitle => 'Déjà dans l\'équipe';

  @override
  String get errorCompanyMemberExistsMessage =>
      'Cette personne fait déjà partie de votre équipe ou a déjà une invitation.';

  @override
  String get errorInviteLinkInvalidTitle => 'Lien expiré';

  @override
  String get errorInviteLinkInvalidMessage =>
      'Ce lien n\'est plus valable. Demandez-en un nouveau à la société.';

  @override
  String get errorInviteLinkLimitReachedTitle => 'Trop de liens';

  @override
  String get errorInviteLinkLimitReachedMessage =>
      'Vous avez déjà trop de liens actifs. Annulez-en un avant d\'en créer un autre.';

  @override
  String get errorInviteSelfTitle => 'C\'est votre compte';

  @override
  String get errorInviteSelfMessage =>
      'Vous ne pouvez pas vous inviter vous-même.';

  @override
  String get errorKycRequiredTitle => 'Identité à vérifier';

  @override
  String get errorKycRequiredMessage =>
      'Vérifiez votre identité pour continuer.';

  @override
  String get errorStorekeeperKycRequiredTitle => 'Identité à vérifier';

  @override
  String get errorStorekeeperKycRequiredMessage =>
      'Vérifiez votre identité pour recevoir et remettre des colis.';

  @override
  String get errorWrongStoreTitle => 'Autre magasin';

  @override
  String get errorWrongStoreMessage =>
      'Ce colis doit aller dans un autre magasin.';

  @override
  String get errorRecipientNotNotifiableTitle =>
      'Destinataire à prévenir autrement';

  @override
  String get errorRecipientNotNotifiableMessage =>
      'Ce destinataire ne peut pas être prévenu par WhatsApp depuis le magasin.';

  @override
  String get errorStoreSelectionConflictTitle => 'Magasin à revoir';

  @override
  String get errorStoreSelectionConflictMessage =>
      'Le magasin choisi ne va pas avec ce trajet. Choisissez-le de nouveau.';

  @override
  String get errorDepartureStoreLockedTitle => 'Magasin de départ figé';

  @override
  String get errorDepartureStoreLockedMessage =>
      'Un colis est déjà remis : le magasin de départ ne peut plus changer.';

  @override
  String get errorArrivalStoreLockedTitle => 'Magasin d\'arrivée figé';

  @override
  String get errorArrivalStoreLockedMessage =>
      'Un colis est déjà arrivé à ce magasin, vous ne pouvez plus le changer.';

  @override
  String get errorStoresCompanyOnlyTitle => 'Réservé aux sociétés';

  @override
  String get errorStoresCompanyOnlyMessage =>
      'Seules les sociétés peuvent choisir un magasin pour leurs trajets.';

  @override
  String get errorNoArrivalStoreTitle => 'Pas de magasin d\'arrivée';

  @override
  String get errorNoArrivalStoreMessage =>
      'Ce trajet n\'a pas de magasin d\'arrivée. Remettez le colis au destinataire.';

  @override
  String get errorParcelIssueForbiddenTitle => 'Action non autorisée';

  @override
  String get errorParcelIssueForbiddenMessage =>
      'Vous ne pouvez pas signaler un problème sur ce colis.';

  @override
  String get errorParcelIssueNotAvailableTitle => 'Signalement impossible';

  @override
  String get errorParcelIssueNotAvailableMessage =>
      'Ce colis ne peut plus être signalé pour le moment.';

  @override
  String get errorParcelIssueReasonInvalidTitle => 'Motif à choisir';

  @override
  String get errorParcelIssueReasonInvalidMessage =>
      'Choisissez un motif dans la liste.';

  @override
  String errorWrongStoreNamedMessage(String store) {
    return 'Ce colis doit aller au magasin $store.';
  }

  @override
  String get companyStoresTitle => 'Mes magasins';

  @override
  String companyStoresRowSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count magasins, leurs horaires',
      one: '1 magasin, ses horaires',
      zero: 'Ajoutez votre premier magasin',
    );
    return '$_temp0';
  }

  @override
  String get companyStoresAdd => 'Ajouter un magasin';

  @override
  String get companyStoresEmptyTitle => 'Aucun magasin pour l\'instant';

  @override
  String get companyStoresEmptyDescription =>
      'Ajoutez le lieu où vos clients déposent ou récupèrent leurs colis.';

  @override
  String get storeStatusOpen => 'Ouvert';

  @override
  String get storeStatusClosed => 'Fermé';

  @override
  String storeStatusOpenNext(String next) {
    return 'Ouvert · $next';
  }

  @override
  String storeStatusClosedNext(String next) {
    return 'Fermé · $next';
  }

  @override
  String storeStorekeepers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count magasiniers',
      one: '1 magasinier',
      zero: 'Aucun magasinier',
    );
    return '$_temp0';
  }

  @override
  String get storeOptions => 'Options du magasin';

  @override
  String get storeArchive => 'Archiver';

  @override
  String storeArchiveTitle(String name) {
    return 'Archiver $name ?';
  }

  @override
  String get storeArchiveMessage =>
      'Il ne sera plus proposé pour vos trajets, et ses magasiniers quitteront votre équipe.';

  @override
  String get storeArchiveConfirm => 'Archiver';

  @override
  String get storeArchived => 'Magasin archivé';

  @override
  String get storeHoursEveryDay => 'Tous les jours';

  @override
  String storeHoursDayRange(String from, String to) {
    return '$from au $to';
  }

  @override
  String storeHoursLine(String days, String hours) {
    return '$days, $hours';
  }

  @override
  String storeHoursRange(String open, String close) {
    return '$open à $close';
  }

  @override
  String get storeHoursClosedAllWeek => 'Fermé tous les jours';

  @override
  String get storeTimePatternHour => 'H\'h\'';

  @override
  String get storeTimePatternHourMinutes => 'H\'h\'mm';

  @override
  String get storeTimeMidnight => 'minuit';

  @override
  String get storeFormNewTitle => 'Nouveau magasin';

  @override
  String get storeFormEditTitle => 'Modifier le magasin';

  @override
  String get storeFormNameLabel => 'Nom du magasin';

  @override
  String get storeFormNameHint => 'Ex. Magasin de Paris 18e';

  @override
  String get storeFormNameMissing => 'Donnez un nom au magasin.';

  @override
  String get storeFormAddressLabel => 'Adresse du magasin';

  @override
  String get storeFormAddressHint => 'Tapez la rue ou le quartier';

  @override
  String get storeFormAddressMissing => 'Indiquez l\'adresse du magasin.';

  @override
  String get storeFormAddressNotLocated =>
      'Choisissez l\'adresse dans la liste pour la placer sur la carte.';

  @override
  String get storeFormAddressOffline =>
      'Pas de réseau. Réessayez de choisir l\'adresse.';

  @override
  String get storeFormAddressResolveFailed =>
      'L\'adresse n\'a pas pu être placée sur la carte. Réessayez.';

  @override
  String get storeFormCityLabel => 'Ville';

  @override
  String get storeFormCityMissing => 'Indiquez la ville.';

  @override
  String get storeFormCountryLabel => 'Pays';

  @override
  String get storeFormCountryPickerTitle => 'Pays du magasin';

  @override
  String get storeFormPhoneLabel => 'Téléphone du magasin (facultatif)';

  @override
  String get storeFormPhoneHint => 'Ex. +225 07 00 00 00 00';

  @override
  String get storeFormPhoneHelp =>
      'Les expéditeurs qui ont un colis chez vous voient ce numéro.';

  @override
  String get storeFormPhoneInvalid =>
      'Ce numéro ne semble pas correct. Écrivez-le avec l\'indicatif, par exemple +225 07 00 00 00 00.';

  @override
  String get storeFormSave => 'Enregistrer';

  @override
  String get storeFormSaved => 'Magasin enregistré';

  @override
  String get storeFormFixErrors => 'Vérifiez les champs en rouge.';

  @override
  String get storeFormNotFound => 'Ce magasin n\'existe plus.';

  @override
  String get storeHoursDaysTitle => 'Jours d\'ouverture';

  @override
  String get storeHoursTimesTitle => 'Horaires';

  @override
  String get storeHoursSameEveryDay => 'Mêmes horaires tous les jours';

  @override
  String get storeHoursOpensAt => 'Ouvre à';

  @override
  String get storeHoursClosesAt => 'Ferme à';

  @override
  String get storeHoursAddRange => 'Ajouter d\'autres horaires';

  @override
  String get storeHoursRemoveRange => 'Retirer ces horaires';

  @override
  String get storeHoursNoOpenDay => 'Choisissez au moins un jour d\'ouverture.';

  @override
  String get storeHoursOpenBeforeClose =>
      'L\'heure d\'ouverture doit être avant l\'heure de fermeture.';

  @override
  String get storeHoursOverlap =>
      'Ces horaires se chevauchent. Changez une des heures.';

  @override
  String get storeHoursTooMany => 'Pas plus de 3 horaires par jour.';

  @override
  String get errorCompanyMemberSelfTitle => 'C\'est votre compte';

  @override
  String get errorCompanyMemberSelfMessage =>
      'Vous ne pouvez pas vous inviter vous-même. Saisissez le pseudo d\'une autre personne.';

  @override
  String get errorCompanyInvitationCooldownTitle => 'Un peu trop tôt';

  @override
  String get errorCompanyInvitationCooldownMessage =>
      'Cette personne a quitté l\'équipe ou refusé il y a peu. Réessayez dans quelques jours.';

  @override
  String get errorCompanyInvitationLimitTitle =>
      'Trop d\'invitations en attente';

  @override
  String get errorCompanyInvitationLimitMessage =>
      'Attendez des réponses, ou annulez une invitation, avant d\'en envoyer d\'autres.';

  @override
  String get errorCompanyMemberStateTitle => 'Déjà traité';

  @override
  String get errorCompanyMemberStateMessage =>
      'Cette demande a déjà reçu une réponse. La liste est mise à jour.';

  @override
  String get errorCompanyMemberNotFoundTitle => 'Plus dans l\'équipe';

  @override
  String get errorCompanyMemberNotFoundMessage =>
      'Cette personne ne fait plus partie de votre équipe.';

  @override
  String get companyListRefreshFailed =>
      'La liste n\'a pas pu être mise à jour.';

  @override
  String get companyTeamTitle => 'Mon équipe';

  @override
  String get companyTeamAdd => 'Ajouter une personne';

  @override
  String get companyTeamRowEmpty => 'Invitez vos voyageurs et magasiniers';

  @override
  String companyTeamRowTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyageurs',
      one: '1 voyageur',
    );
    return '$_temp0';
  }

  @override
  String companyTeamRowStorekeepers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count magasiniers',
      one: '1 magasinier',
    );
    return '$_temp0';
  }

  @override
  String companyTeamRowBoth(String travelers, String storekeepers) {
    return '$travelers et $storekeepers';
  }

  @override
  String companyTeamRowPending(int count) {
    return '$count à confirmer';
  }

  @override
  String companyTeamSectionPending(int count) {
    return 'À confirmer ($count)';
  }

  @override
  String companyTeamSectionTravelers(int count) {
    return 'Voyageurs ($count)';
  }

  @override
  String companyTeamSectionStorekeepers(int count) {
    return 'Magasiniers ($count)';
  }

  @override
  String companyTeamSectionLinks(int count) {
    return 'Liens envoyés ($count)';
  }

  @override
  String get companyTeamFooter =>
      'Chaque personne a son propre compte Yadony. Vous l\'invitez par WhatsApp ou avec son pseudo.';

  @override
  String get companyTeamEmptyTitle => 'Votre équipe est vide';

  @override
  String get companyTeamEmptyDescription =>
      'Invitez vos voyageurs et vos magasiniers par WhatsApp : touchez « Ajouter une personne ».';

  @override
  String get teamRoleTraveler => 'Voyageur';

  @override
  String get teamRoleStorekeeper => 'Magasinier';

  @override
  String teamPendingAccepted(String role) {
    return 'A accepté votre lien · $role';
  }

  @override
  String teamPendingAcceptedStore(String role, String store) {
    return 'A accepté votre lien · $role, $store';
  }

  @override
  String get teamPendingStoreInactive =>
      'Son magasin n\'est plus actif. Choisissez-en un autre.';

  @override
  String get teamConfirm => 'Confirmer';

  @override
  String get teamReject => 'Refuser';

  @override
  String get teamMemberInvited => 'Invitation envoyée';

  @override
  String get teamMemberPendingPill => 'En attente';

  @override
  String get teamMemberUnknown => 'Membre';

  @override
  String get teamOptionActivity => 'Voir ses activités';

  @override
  String get teamOptionChangeStore => 'Changer de magasin';

  @override
  String get teamOptionRemove => 'Retirer de l\'équipe';

  @override
  String get teamOptionCancelInvite => 'Annuler l\'invitation';

  @override
  String teamRemoveTitle(String name) {
    return 'Retirer $name de l\'équipe ?';
  }

  @override
  String get teamRemoveMessage =>
      'Cette personne ne pourra plus agir pour votre société. Vous pourrez l\'inviter de nouveau plus tard.';

  @override
  String get teamRemoveConfirm => 'Retirer';

  @override
  String teamCancelInviteTitle(String name) {
    return 'Annuler l\'invitation de $name ?';
  }

  @override
  String get teamCancelInviteMessage =>
      'Cette personne ne pourra plus l\'accepter.';

  @override
  String get teamCancelInviteConfirm => 'Oui, annuler';

  @override
  String get teamDoneConfirmed => 'Ajouté à l\'équipe';

  @override
  String get teamDoneRejected => 'Demande refusée';

  @override
  String get teamDoneRemoved => 'Retiré de l\'équipe';

  @override
  String get teamDoneStoreChanged => 'Magasin changé';

  @override
  String get teamDoneLinkRevoked => 'Lien annulé';

  @override
  String get teamStorePickerTitle => 'Choisir son magasin';

  @override
  String get teamLinkTraveler => 'Lien voyageur';

  @override
  String teamLinkStorekeeper(String store) {
    return 'Lien magasinier · $store';
  }

  @override
  String teamLinkExpires(String date) {
    return 'Valable jusqu\'au $date';
  }

  @override
  String get teamLinkRevoke => 'Annuler';

  @override
  String get teamAddRoleTitle => 'Son rôle';

  @override
  String get teamAddRoleTravelerHint => 'Il transporte les colis.';

  @override
  String get teamAddRoleStorekeeperHint =>
      'Il reçoit les colis et les remet aux destinataires.';

  @override
  String get teamAddNoStoreHint => 'Ajoutez d\'abord un magasin.';

  @override
  String get teamAddStoreTitle => 'Son magasin';

  @override
  String get teamAddStoreMissing => 'Choisissez son magasin.';

  @override
  String get teamAddHowTitle => 'Comment ça marche';

  @override
  String get teamAddHowStep1 => 'Vous envoyez un lien par WhatsApp.';

  @override
  String get teamAddHowStep2 =>
      'La personne installe Yadony et crée son compte.';

  @override
  String get teamAddHowStep3 => 'Elle accepte, puis vous la confirmez ici.';

  @override
  String get teamAddWhatsApp => 'Envoyer par WhatsApp';

  @override
  String get teamAddByUsername => 'Chercher par pseudo';

  @override
  String get teamAddUsernameLabel => 'Son pseudo Yadony';

  @override
  String get teamAddUsernameHelp =>
      'Par pseudo, la personne rejoint l\'équipe dès qu\'elle accepte.';

  @override
  String get teamAddUsernameNotFound =>
      'Aucun compte avec ce pseudo. Vérifiez l\'orthographe.';

  @override
  String get teamAddInvite => 'Envoyer l\'invitation';

  @override
  String get teamAddBackToWhatsApp => 'Envoyer plutôt par WhatsApp';

  @override
  String get teamSharedDone =>
      'Lien envoyé. La personne apparaîtra dans « À confirmer ».';

  @override
  String teamInviteMessageTraveler(String company, String url) {
    return 'Bonjour, $company vous invite à rejoindre son équipe sur Yadony, comme voyageur. Ouvrez ce lien pour accepter : $url\nIl ne marche qu\'une fois : ne le transférez pas.';
  }

  @override
  String teamInviteMessageStorekeeper(
    String company,
    String store,
    String url,
  ) {
    return 'Bonjour, $company vous invite à rejoindre son équipe sur Yadony, comme magasinier au magasin $store. Ouvrez ce lien pour accepter : $url\nIl ne marche qu\'une fois : ne le transférez pas.';
  }

  @override
  String teamInviteMessageTravelerAnon(String url) {
    return 'Bonjour, voici votre invitation à rejoindre une équipe sur Yadony, comme voyageur. Ouvrez ce lien pour accepter : $url\nIl ne marche qu\'une fois : ne le transférez pas.';
  }

  @override
  String teamInviteMessageStorekeeperAnon(String store, String url) {
    return 'Bonjour, voici votre invitation à rejoindre une équipe sur Yadony, comme magasinier au magasin $store. Ouvrez ce lien pour accepter : $url\nIl ne marche qu\'une fois : ne le transférez pas.';
  }

  @override
  String get teamActivityTitle => 'Activités';

  @override
  String teamActivityTitleNamed(String name) {
    return 'Activités de $name';
  }

  @override
  String get teamActivityEmptyTitle => 'Aucune activité pour l\'instant';

  @override
  String get teamActivityEmptyDescription =>
      'Les colis reçus, remis ou livrés par cette personne apparaîtront ici.';

  @override
  String get teamActivityMore => 'Voir plus';

  @override
  String get teamActivityMoreFailed => 'La suite n\'a pas pu être chargée.';

  @override
  String teamActivityParcel(String number) {
    return 'Colis $number';
  }

  @override
  String get teamActivityStepFallback => 'Étape du suivi';

  @override
  String get tripCarrierTitle => 'Voyageur du trajet';

  @override
  String get tripCarrierHelp =>
      'Qui transporte les colis. Vous pouvez le choisir plus tard.';

  @override
  String get tripCarrierChoose => 'Choisir un voyageur';

  @override
  String get tripCarrierNone => 'Aucun voyageur';

  @override
  String get tripCarrierNoneSubtitle => 'Je transporte moi-même';

  @override
  String get tripCarrierChangeNote =>
      'Vous pouvez changer jusqu\'au départ. Dès qu\'un colis est remis au voyageur, ce n\'est plus possible.';

  @override
  String get tripCarrierPending => 'À choisir';

  @override
  String get tripCarrierSelf => 'Vous transportez les colis';

  @override
  String get tripCarrierEmptyTeam =>
      'Ajoutez d\'abord un voyageur dans Mon équipe.';

  @override
  String get tripCarrierSaved => 'Voyageur du trajet enregistré.';

  @override
  String get tripCarrierMenuSubtitle => 'Qui transporte les colis';

  @override
  String get tripStoreLockedDeparture =>
      'Un colis est déjà passé par ce magasin : il ne peut plus changer.';

  @override
  String get tripStoreLockedArrival =>
      'Un colis est déjà arrivé à ce magasin : il ne peut plus changer.';

  @override
  String get errorTripAlreadyStartedTitle => 'Trajet déjà parti';

  @override
  String get errorTripAlreadyStartedMessage =>
      'Le trajet est parti : son voyageur ne peut plus changer.';

  @override
  String get errorCarrierLockedTitle => 'Voyageur déjà en route';

  @override
  String get errorCarrierLockedMessage =>
      'Un colis lui est déjà remis : le voyageur du trajet ne peut plus changer.';

  @override
  String get errorCarrierNotMemberTitle => 'Pas dans votre équipe';

  @override
  String get errorCarrierNotMemberMessage =>
      'Cette personne n\'est plus dans votre équipe. Choisissez un autre voyageur.';

  @override
  String get errorCarrierKycRequiredTitle => 'Identité à vérifier';

  @override
  String get errorCarrierKycRequiredMessage =>
      'Le voyageur du trajet doit d\'abord vérifier son identité.';

  @override
  String get errorWeeklyLimitReachedTitle => 'Trop de trajets cette semaine';

  @override
  String get errorWeeklyLimitReachedMessage =>
      'Limite de trajets de la semaine atteinte.';

  @override
  String tripCarrierWeeklyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Un voyageur peut avoir $count trajets par semaine au plus.',
      one: 'Un voyageur peut avoir 1 trajet par semaine au plus.',
    );
    return '$_temp0';
  }

  @override
  String get tripCarrierLoadFailed =>
      'Votre équipe n\'a pas pu être chargée. Vérifiez votre connexion, puis réessayez.';

  @override
  String get tripDraftStoreMissing =>
      'Le magasin de votre brouillon n\'a pas été retrouvé : son adresse est gardée. Choisissez-le de nouveau si besoin.';

  @override
  String get storePlaceRoute => 'Itinéraire';

  @override
  String get storePlaceCall => 'Appeler';

  @override
  String get profilePublicStoresSectionLabel => 'Magasins';

  @override
  String get storePlacesPrivateNote =>
      'Les horaires et le téléphone du magasin ne s\'affichent que pour vous, car vous avez un colis chez cette société.';

  @override
  String get profilePublicStoresPhoneNote =>
      'Le téléphone d\'un magasin apparaît dans la fiche de votre colis, une fois votre envoi confirmé.';

  @override
  String workBlockTitle(String company) {
    return 'Je travaille pour $company';
  }

  @override
  String get workBlockTitleFallback => 'Je travaille pour une société';

  @override
  String get workTileToReceiveTitle => 'Colis à recevoir';

  @override
  String get workTileToReceiveSubtitle => 'Attendus au magasin';

  @override
  String get workTileToDeliverTitle => 'Colis à livrer';

  @override
  String get workTileToDeliverSubtitle => 'Le destinataire vient';

  @override
  String get workTileScanTitle => 'Scanner un colis';

  @override
  String get workTileScanSubtitle => 'Recevoir ou remettre';

  @override
  String workTileCountSemantics(String title, int count) {
    return '$title : $count';
  }

  @override
  String get storeParcelsTitle => 'Colis du magasin';

  @override
  String storeParcelsSubtitle(String store, String company) {
    return '$store · $company';
  }

  @override
  String get storeParcelsTabToReceive => 'À recevoir';

  @override
  String get storeParcelsTabToDeliver => 'À livrer';

  @override
  String get storeParcelsSearchHint => 'Numéro ou prénom';

  @override
  String get storeParcelsScan => 'Scanner un colis';

  @override
  String get storeParcelsEmptyToReceiveTitle => 'Aucun colis attendu';

  @override
  String get storeParcelsEmptyToReceiveBody =>
      'Les colis des trajets de votre société apparaîtront ici.';

  @override
  String get storeParcelsEmptyToDeliverTitle => 'Aucun colis à livrer';

  @override
  String get storeParcelsEmptyToDeliverBody =>
      'Les colis arrivés au magasin apparaîtront ici.';

  @override
  String get storeParcelsNoMatchTitle => 'Aucun colis trouvé';

  @override
  String get storeParcelsNoMatchBody => 'Vérifiez le numéro ou le prénom.';

  @override
  String get storeParcelsMore => 'Voir plus';

  @override
  String get storeParcelsMoreFailed =>
      'La suite n\'a pas pu se charger. Réessayez.';

  @override
  String get storeParcelsWrongStore =>
      'Vous ne travaillez plus pour ce magasin. Demandez à votre société.';

  @override
  String get storeParcelStatusExpected => 'Attendu';

  @override
  String get storeParcelStatusOnTheWay => 'En route';

  @override
  String get storeParcelStatusArrived => 'Au magasin';

  @override
  String get storeParcelStatusToHandOver => 'Reçu, à remettre';

  @override
  String storeParcelWeight(String weight) {
    return '$weight kg';
  }

  @override
  String storeParcelFrom(String name) {
    return 'de $name';
  }

  @override
  String storeParcelFor(String name) {
    return 'Pour $name';
  }

  @override
  String storeParcelDeparture(String date, String route) {
    return 'Départ $date, $route';
  }

  @override
  String storeParcelDepartureNoRoute(String date) {
    return 'Départ $date';
  }

  @override
  String get storeReceivePanelTitle => 'Colis à recevoir';

  @override
  String get storeReceivePanelEmptyBody =>
      'Scannez le QR du colis quand il arrive.';

  @override
  String get storeScanSheetTitle => 'Colis scanné';

  @override
  String get storeStepDeparture => 'Au départ';

  @override
  String get storeStepOnTheWay => 'En route';

  @override
  String get storeStepArrived => 'Arrivé';

  @override
  String get storeStepDelivered => 'Livré';

  @override
  String storeStepperSemantics(int current, String label) {
    return 'Étape $current sur 4 : $label';
  }

  @override
  String get storeReceiveDepartureLead =>
      'L\'expéditeur vous remet ce colis. Vérifiez-le, puis confirmez.';

  @override
  String get storeReceiveArrivalLead =>
      'Le voyageur vous remet ce colis. Vérifiez-le, puis confirmez.';

  @override
  String get storeReceiveDepartureNote =>
      'Le colis reste au magasin jusqu\'au départ du voyageur.';

  @override
  String get storeReceiveArrivalNote =>
      'Quand vous confirmez, le destinataire reçoit l\'adresse et les horaires du magasin.';

  @override
  String get storeParcelReceived => 'Colis reçu';

  @override
  String get storeHandoverLead =>
      'Le voyageur vient chercher ce colis. Confirmez que vous le lui remettez.';

  @override
  String storeHandoverOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres colis de ce trajet sont au magasin.',
      one: '1 autre colis de ce trajet est au magasin.',
    );
    return '$_temp0';
  }

  @override
  String get storeHandoverOne => 'Remettre ce colis';

  @override
  String storeHandoverAll(int count) {
    return 'Remettre les $count colis';
  }

  @override
  String storeBatchLabel(int count) {
    return '$count colis';
  }

  @override
  String get storeRowRoute => 'Trajet';

  @override
  String get storeRowSender => 'Envoyé par';

  @override
  String get storeRowRecipient => 'Pour';

  @override
  String get storeRowContent => 'Contenu';

  @override
  String get storeRowReceivedAt => 'Reçu le';

  @override
  String get storeRowBy => 'Par';

  @override
  String get storeRowStore => 'Magasin';

  @override
  String get storeRowGoesTo => 'Ce colis va à';

  @override
  String get storeRowYouAreAt => 'Vous êtes à';

  @override
  String get storeAlreadyTitle => 'Colis déjà reçu';

  @override
  String get storeAlreadyLead => 'Ce colis est déjà au magasin. Rien à faire.';

  @override
  String get storeViewParcel => 'Voir le colis';

  @override
  String get storeWrongTitle => 'Mauvais magasin';

  @override
  String get storeWrongLead => 'Ce colis n\'est pas pour votre magasin.';

  @override
  String get storeWrongNote =>
      'Ne le prenez pas. Rendez-le à la personne qui vous l\'a donné.';

  @override
  String get storeKycTitle => 'Vérifiez votre identité';

  @override
  String get storeKycBody =>
      'Pour recevoir ou remettre des colis, votre identité doit être vérifiée.';

  @override
  String get storeNotFoundTitle => 'Colis introuvable';

  @override
  String get storeNotFoundBody =>
      'Ce colis n\'est pas dans votre magasin. Vérifiez le numéro.';

  @override
  String get storeNotFoundQrBody => 'Ce colis n\'est pas dans votre magasin.';

  @override
  String get storeOfflineTitle => 'Pas de réseau';

  @override
  String get storeOfflineBody =>
      'Vous pouvez recevoir les colis de votre liste : ils partiront au retour du réseau. Pour remettre un colis au voyageur, il faut du réseau.';

  @override
  String get storeOfflineUnknownBody =>
      'Ce colis n\'est pas dans votre liste. Réessayez quand vous aurez du réseau.';

  @override
  String get storeFailureTitle => 'Colis non lu';

  @override
  String get storeNumberTitle => 'Le QR ne marche pas ?';

  @override
  String get storeNumberLabel => 'Numéro du colis';

  @override
  String get storeNumberHint => 'DON-…';

  @override
  String get storeNumberSearch => 'Chercher le colis';

  @override
  String get storeSearchByName => 'Chercher par nom';

  @override
  String get storeDeliverTitle => 'Livrer le colis';

  @override
  String storeDeliverFor(String name) {
    return 'Pour $name';
  }

  @override
  String storeDeliverAskCode(String name) {
    return 'Demandez à $name son code à 6 chiffres.';
  }

  @override
  String get storeDeliverAskCodeNoName =>
      'Demandez au destinataire son code à 6 chiffres.';

  @override
  String get storeDeliverButton => 'Colis livré';

  @override
  String get storeDeliverButtonHint =>
      'Le bouton s\'activera dès que les 6 chiffres seront entrés.';

  @override
  String get storeDeliverTriesRule =>
      'Après 3 essais, le code est bloqué. L\'expéditeur doit en créer un nouveau.';

  @override
  String get storeDeliverWrongTitle => 'Code incorrect';

  @override
  String storeDeliverWrongBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il vous reste $count essais. Redemandez le code au destinataire ou à l\'expéditeur.',
      one:
          'Il vous reste 1 essai. Redemandez le code au destinataire ou à l\'expéditeur.',
    );
    return '$_temp0';
  }

  @override
  String get storeDeliverBlockedTitle => 'Code bloqué';

  @override
  String get storeDeliverBlockedBody =>
      'L\'expéditeur doit créer un nouveau code dans l\'app. Revenez ensuite avec le nouveau code.';

  @override
  String get storeDeliverOfflineBody =>
      'La livraison demande le réseau. Réessayez une fois connecté.';

  @override
  String get storeDeliverKeypadDelete => 'Effacer';

  @override
  String storeDeliverCodeSemantics(int count) {
    return 'Code saisi : $count chiffres sur 6';
  }

  @override
  String get storeDeliveredTitle => 'Colis livré';

  @override
  String storeDeliveredBody(String number) {
    return '$number est livré. C\'est terminé.';
  }

  @override
  String get storeConfirmDeliveryTitle => 'Confirmer la livraison';

  @override
  String storeConfirmDeliveryQuestion(String number, String name) {
    return 'Vous livrez $number à $name ?';
  }

  @override
  String storeConfirmDeliveryQuestionNoName(String number) {
    return 'Vous livrez $number ?';
  }

  @override
  String get storeConfirmDeliveryWarning => 'Vous ne pourrez plus annuler.';

  @override
  String get storeConfirmDeliveryYes => 'Oui, livrer le colis';

  @override
  String get storeConfirmDeliveryNo => 'Non, revenir';

  @override
  String get storeNotifyButton => 'Prévenir par WhatsApp';

  @override
  String storeNotifyTitle(String name) {
    return 'Prévenir $name';
  }

  @override
  String get storeNotifyTitleNoName => 'Prévenir le destinataire';

  @override
  String storeNotifyLead(String number) {
    return '$number est au magasin.';
  }

  @override
  String get storeNotifyBody =>
      'Le destinataire n\'a pas l\'app Yadony. Le message lui dit où et quand venir, avec son code.';

  @override
  String get storeNotifyLater => 'Plus tard';

  @override
  String get storeNotifyNotOpened =>
      'WhatsApp ne s\'ouvre pas. Vérifiez qu\'il est installé.';

  @override
  String get storeNotifyUnavailable =>
      'Ce destinataire ne peut plus être prévenu d\'ici.';

  @override
  String get storeNotifyOffline =>
      'Pas de réseau. Réessayez une fois connecté.';

  @override
  String get storeNotifyFailed =>
      'Le message n\'a pas pu être préparé. Réessayez.';

  @override
  String get storeIssueTitle => 'Signaler un problème';

  @override
  String storeIssueQuestion(String number) {
    return 'Que se passe-t-il avec $number ?';
  }

  @override
  String get storeIssueDamaged => 'Colis abîmé';

  @override
  String get storeIssueOpened => 'Colis ouvert';

  @override
  String get storeIssueWrongParcel => 'Mauvais colis';

  @override
  String get storeIssueMissing => 'Colis manquant';

  @override
  String get storeIssuePhoto => 'Prendre une photo';

  @override
  String get storeIssuePhotoHint => 'Facultatif, mais ça aide.';

  @override
  String get storeIssuePhotoAdded => 'Photo ajoutée';

  @override
  String get storeIssuePhotoRemove => 'Retirer la photo';

  @override
  String get storeIssuePhotoFailed =>
      'La photo n\'a pas pu être prise. Vous pouvez envoyer sans.';

  @override
  String get storeIssueNotice => 'La société et l\'expéditeur seront prévenus.';

  @override
  String get storeIssueSent =>
      'Problème signalé. La société et l\'expéditeur sont prévenus.';

  @override
  String get storeIssueAlready =>
      'Ce problème est déjà signalé. Rien à refaire.';

  @override
  String get storeHandedOverTitle => 'Déjà remis';

  @override
  String get storeHandedOverLead =>
      'Ce colis est déjà remis au voyageur. Rien à faire.';

  @override
  String get storeRowHandedOverAt => 'Remis le';

  @override
  String get storeDeliveredAlreadyTitle => 'Colis déjà livré';

  @override
  String get storeDeliveredAlreadyLead =>
      'Ce colis est déjà livré au destinataire. Rien à faire.';

  @override
  String get storeRowDeliveredAt => 'Livré le';

  @override
  String get storeConfirmDeliveryQuestionGeneric => 'Vous livrez ce colis ?';

  @override
  String get carrierTripsTileTitle => 'Mes trajets à faire';

  @override
  String get carrierTripsTileSubtitle => 'Confiés par la société';

  @override
  String get carrierTripsTitle => 'Mes trajets à faire';

  @override
  String carrierTripsForCompany(String company) {
    return 'Pour $company';
  }

  @override
  String get carrierTripsEmptyTitle => 'Aucun trajet pour l\'instant';

  @override
  String get carrierTripsEmptyBody =>
      'Quand votre société vous confie un trajet, il apparaît ici.';

  @override
  String carrierTripRoute(String from, String to) {
    return '$from vers $to';
  }

  @override
  String carrierTripParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
      zero: 'Aucun colis',
    );
    return '$_temp0';
  }

  @override
  String get carrierTripDetailTitle => 'Mon trajet';

  @override
  String get carrierTripParcelsHeader => 'Les colis';

  @override
  String get carrierTripNoParcels => 'Aucun colis pour l\'instant.';

  @override
  String carrierTripPickUpAt(String store) {
    return 'Prendre les colis : $store';
  }

  @override
  String carrierTripDropAt(String store) {
    return 'Les déposer : $store';
  }

  @override
  String get carrierTripNoScan =>
      'Vous ne scannez rien. Le magasin s\'en occupe.';

  @override
  String get carrierTripTookButton => 'J\'ai pris les colis';

  @override
  String get carrierTripArrivedButton => 'Je suis arrivé';

  @override
  String get carrierTripButtonsNote =>
      'Ces boutons sont facultatifs. Le premier qui appuie compte : vous ou le magasinier.';

  @override
  String get carrierTripQueuedNote =>
      'Pas de réseau. Ce sera envoyé dès son retour.';

  @override
  String get carrierTripActionSaved => 'C\'est noté.';

  @override
  String get carrierTripActionFailed => 'Pas envoyé';

  @override
  String get carrierTripStatusExpected => 'Attendu';

  @override
  String get carrierTripStatusAtStore => 'Au magasin';

  @override
  String get carrierTripStatusWithYou => 'Avec vous';

  @override
  String get carrierTripStatusArrived => 'Déposé';

  @override
  String get carrierTripStatusOther => 'En cours';

  @override
  String get carrierTripNotFoundTitle => 'Ce trajet n\'est plus à faire';

  @override
  String get carrierTripNotFoundBody =>
      'Votre société l\'a peut-être retiré, ou il est terminé.';

  @override
  String storeDeliverWrongBodyNamed(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il vous reste $count essais. Redemandez le code à $name.',
      one: 'Il vous reste 1 essai. Redemandez le code à $name.',
    );
    return '$_temp0';
  }

  @override
  String get storeDeliveredBodyGeneric => 'Le colis est livré. C\'est terminé.';

  @override
  String get storeIssueQuestionGeneric => 'Que se passe-t-il avec ce colis ?';

  @override
  String get carrierTripDetailsPending =>
      'Les détails de ce trajet ne sont pas encore disponibles.';

  @override
  String inviteTitle(String company) {
    return '$company vous invite';
  }

  @override
  String get inviteTitleAnon => 'Une société vous invite';

  @override
  String inviteRoleStorekeeperAt(String store) {
    return 'Magasinier · $store';
  }

  @override
  String get inviteBodyTraveler =>
      'Vous transporterez les colis de ses trajets.';

  @override
  String get inviteBodyStorekeeper =>
      'Vous recevrez et remettrez les colis au magasin.';

  @override
  String get inviteConfirmNote =>
      'La société confirmera ensuite votre arrivée.';

  @override
  String get invitationStorekeeperKycNotice =>
      'Vous pouvez accepter. Votre identité sera demandée avant de scanner des colis.';

  @override
  String get inviteAccept => 'Accepter';

  @override
  String get inviteRefuse => 'Refuser';

  @override
  String get inviteWaitingTitle => 'En attente de la société';

  @override
  String get inviteWaitingBody => 'Nous vous prévenons dès qu\'elle confirme.';

  @override
  String get inviteStepAccount => 'Compte';

  @override
  String get inviteStepIdentity => 'Identité';

  @override
  String get inviteStepConfirmation => 'Confirmation';

  @override
  String get inviteStepDone => 'Fait';

  @override
  String get inviteStepPending => 'En attente';

  @override
  String get inviteWaitingButton => 'Compris';

  @override
  String get inviteInvalidTitle => 'Ce lien ne marche plus';

  @override
  String get inviteInvalidBody =>
      'Un lien d\'invitation sert une seule fois et dure 7 jours. Demandez un nouveau lien à la société.';

  @override
  String get inviteInvalidButton => 'Retour à l\'accueil';

  @override
  String invitationBannerMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations d\'équipe',
      one: '1 invitation d\'équipe',
    );
    return '$_temp0';
  }

  @override
  String get invitationBannerHint => 'Touchez pour répondre';

  @override
  String get invitationsTitle => 'Invitations';

  @override
  String get invitationsEmpty => 'Aucune invitation en attente.';

  @override
  String get invitationAcceptedMessage => 'Vous faites partie de l\'équipe.';

  @override
  String get invitationRefusedMessage => 'Invitation refusée.';

  @override
  String get inviteScreenTitle => 'Invitation';

  @override
  String get inviteKycTitle => 'Vérifiez d\'abord votre identité';

  @override
  String get inviteKycBody =>
      'Après la vérification, vous revenez ici et vous touchez Accepter.';

  @override
  String get inviteVerifyIdentity => 'Vérifier mon identité';

  @override
  String get inviteLater => 'Plus tard';

  @override
  String get inviteUnavailableTitle => 'Invitation indisponible';

  @override
  String get inviteUnavailableBody =>
      'Cette invitation n\'est pas disponible pour le moment.';

  @override
  String get inviteInvalidUsernameNote => 'Invité par pseudo ? Ouvrez Moi.';

  @override
  String get inviteKycWhy =>
      'Une personne qui reçoit des colis doit avoir une identité vérifiée. Cela prend quelques minutes, avec une pièce d\'identité et un selfie.';

  @override
  String pendingExitWrite(String name) {
    return 'Écrire à $name';
  }

  @override
  String get pendingExitWriteFallback => 'Écrire';

  @override
  String get pendingExitMessages => 'Messages';

  @override
  String get pendingExitSupport => 'Support';

  @override
  String get pendingListUpdated =>
      'La liste a changé entre-temps : vérifiez avant de répondre.';

  @override
  String get errorDeclarationNotOpenTitle => 'Déclaration déjà traitée';

  @override
  String get errorDeclarationNotOpenMessage =>
      'Cette déclaration n\'attend plus cette réponse. Rafraîchissez l\'écran.';

  @override
  String get errorDeclarationListStaleTitle => 'Liste de colis périmée';

  @override
  String get errorDeclarationListStaleMessage =>
      'Un colis de cette liste a changé depuis votre dernier affichage. Rien n\'a été confirmé : rafraîchissez l\'écran.';

  @override
  String get errorDeclarationNotFoundTitle => 'Déclaration introuvable';

  @override
  String get errorDeclarationNotFoundMessage =>
      'Cette déclaration n\'existe pas.';

  @override
  String get errorAbsenceReportOpenTitle => 'Signalement d\'absence en cours';

  @override
  String get errorAbsenceReportOpenMessage =>
      'Un signalement d\'absence est en cours sur ce colis : il décide de la suite.';

  @override
  String get errorDeliveryDisputeOpenTitle => 'Litige de livraison en cours';

  @override
  String get errorDeliveryDisputeOpenMessage =>
      'Un litige est ouvert sur la livraison de ce colis : l\'équipe Yadony tranche avant toute nouvelle déclaration.';

  @override
  String get errorBidNotDeliverableTitle => 'Colis pas en route';

  @override
  String get errorBidNotDeliverableMessage =>
      'Ce colis n\'est pas en cours de livraison.';

  @override
  String get errorParcelAlreadyDeliveredTitle => 'Colis déjà livré';

  @override
  String get errorParcelAlreadyDeliveredMessage =>
      'Ce colis est déjà livré. Rafraîchissez l\'écran.';

  @override
  String get errorInvalidDeclarationActionTitle => 'Action inconnue';

  @override
  String get errorInvalidDeclarationActionMessage =>
      'Cette action n\'existe pas pour une déclaration de colis.';

  @override
  String pendingAskHandoverTitle(String name) {
    return 'Avez-vous remis votre colis à $name ?';
  }

  @override
  String pendingAskHandoverDeadline(String when) {
    return 'Date limite de dépôt : $when.';
  }

  @override
  String pendingAskHandoverBody(String name) {
    return '$name n\'a pas encore enregistré la remise dans l\'app.';
  }

  @override
  String get pendingAskHandoverYes => 'Oui, je l\'ai donné';

  @override
  String get pendingAskHandoverNotYet => 'Non, pas encore';

  @override
  String pendingConfirmHandoverBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count réponses attendues',
      one: '1 réponse attendue',
    );
    return '$_temp0';
  }

  @override
  String pendingConfirmHandoverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Avez-vous reçu ces colis ?',
      one: 'Avez-vous reçu ce colis ?',
    );
    return '$_temp0';
  }

  @override
  String pendingConfirmHandoverBody(int count, String trip) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ces expéditeurs disent vous avoir remis leur colis pour $trip.',
      one: 'Cet expéditeur dit vous avoir remis son colis pour $trip.',
    );
    return '$_temp0 Répondez pour continuer à utiliser Yadony.';
  }

  @override
  String pendingParcelDeclaredOn(String summary, String day) {
    return '$summary · donné le $day';
  }

  @override
  String get pendingNotReceived => 'Pas reçu';

  @override
  String get pendingReceived => 'Reçu';

  @override
  String get pendingReceivedAll => 'J\'ai tout reçu';

  @override
  String get pendingConfirmHandoverFootnote =>
      'Une erreur ? Vous pourrez corriger votre réponse depuis la page du colis.';

  @override
  String pendingConfirmOneTitle(String name) {
    return 'Avez-vous bien reçu le colis de $name ?';
  }

  @override
  String pendingConfirmOneTitleElided(String name) {
    return 'Avez-vous bien reçu le colis d\'$name ?';
  }

  @override
  String get pendingConfirmOnePhotoNote =>
      'Une photo du colis vous sera proposée. Elle est facultative, mais vous protège en cas de désaccord.';

  @override
  String get pendingConfirmOneResponsibility =>
      'Le colis sera sous votre responsabilité jusqu\'à la livraison.';

  @override
  String get pendingConfirmOneYes => 'Oui, je l\'ai reçu';

  @override
  String get pendingDenyTitle =>
      'Êtes-vous sûr de ne pas avoir reçu ce colis ?';

  @override
  String get pendingDenyBody =>
      'Vérifiez bien avant de confirmer : votre réponse ouvre un litige.';

  @override
  String get pendingDenySenderRole => 'Expéditeur';

  @override
  String get pendingDenyContent => 'Contenu';

  @override
  String get pendingDenyWeight => 'Poids';

  @override
  String get pendingDenyTrip => 'Trajet';

  @override
  String get pendingDenyDeclaredAt => 'Remise déclarée';

  @override
  String get pendingDenyTrackingNumber => 'N° du colis';

  @override
  String pendingDenyNotice(String name) {
    return 'Nous prévenons $name, et l\'équipe Yadony examinera le litige avec vous deux.';
  }

  @override
  String get pendingDenyYes => 'Oui, je ne l\'ai pas reçu';

  @override
  String pendingCertifyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vous certifiez avoir reçu ces $count colis ?',
      one: 'Vous certifiez avoir reçu ce colis ?',
    );
    return '$_temp0';
  }

  @override
  String get pendingCertifyBody =>
      'Vérifiez chaque colis. Une fois certifiés, ils sont sous votre responsabilité jusqu\'à la livraison.';

  @override
  String get pendingCertifyTotal => 'Total';

  @override
  String pendingCertifyCount(int count) {
    return '$count colis';
  }

  @override
  String get pendingCertifyMissing =>
      'Il en manque un ? Revenez en arrière et répondez colis par colis.';

  @override
  String get pendingCertifyYes => 'Oui, je certifie';

  @override
  String get pendingPhotoOptional => 'Facultatif';

  @override
  String get pendingPhotoSkip => 'Passer';

  @override
  String pendingPhotoTitle(String name) {
    return 'Photographiez le colis de $name';
  }

  @override
  String pendingPhotoTitleElided(String name) {
    return 'Photographiez le colis d\'$name';
  }

  @override
  String get pendingPhotoHelp =>
      'Cadrez le colis en entier, étiquette visible si possible.';

  @override
  String get pendingPhotoTake => 'Prendre la photo';

  @override
  String get pendingPhotoTaken => 'Photo prise';

  @override
  String get pendingPhotoDone => 'Terminer';

  @override
  String pendingPhotosBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis confirmés',
      one: '1 colis confirmé',
    );
    return '$_temp0';
  }

  @override
  String get pendingPhotosTitle => 'Voulez-vous prendre les colis en photo ?';

  @override
  String get pendingPhotosBody =>
      'Facultatif. Une photo vous protège en cas de désaccord à la livraison.';

  @override
  String get pendingPhotoSlot => 'Ajouter une photo';

  @override
  String get pendingPhotosSkipAll => 'Passer sans photo';

  @override
  String get pendingPhotoFailed => 'Photo non envoyée';

  @override
  String get parcelDeclarationHandoverTitle => 'Colis remis au voyageur ?';

  @override
  String parcelDeclarationHandoverBody(String name) {
    return 'Si $name a votre colis sans avoir scanné le QR, dites-le ici : $name confirmera la réception.';
  }

  @override
  String get parcelDeclarationHandoverButton => 'J\'ai donné mon colis';

  @override
  String parcelDeclarationHandoverConfirmTitle(String name) {
    return 'Vous avez remis votre colis à $name ?';
  }

  @override
  String parcelDeclarationSent(String name) {
    return 'C\'est noté : $name doit confirmer la réception.';
  }

  @override
  String chatHandoverPrompt(String name) {
    return 'Colis remis à $name ?';
  }

  @override
  String pendingAskDeliveryTitle(String name) {
    return 'Avez-vous livré le colis de $name ?';
  }

  @override
  String pendingAskDeliveryTitleElided(String name) {
    return 'Avez-vous livré le colis d\'$name ?';
  }

  @override
  String pendingAskDeliveryArrived(String city, String day) {
    return 'Votre trajet est arrivé à $city le $day.';
  }

  @override
  String get pendingAskDeliveryNoCode =>
      'Aucun code de retrait n\'a été saisi pour ce colis.';

  @override
  String pendingDeliveryFor(String name) {
    return 'Pour $name';
  }

  @override
  String get pendingDeliveryPhotoTitle => 'Photo de la remise';

  @override
  String get pendingDeliveryPhotoHelp => 'Facultative, utile en cas de litige';

  @override
  String get pendingAskDeliveryYes => 'Oui, je l\'ai livré';

  @override
  String get pendingAskDeliveryNotYet => 'Pas encore';

  @override
  String get pendingSendWithoutPhoto => 'Envoyer sans photo';

  @override
  String get errorDeliveryPhotoFailedTitle =>
      'La photo n\'a pas pu être envoyée';

  @override
  String get errorDeliveryPhotoFailedMessage =>
      'Réessayez, ou déclarez la livraison sans photo.';

  @override
  String pendingConfirmDeliveryTitle(String name) {
    return '$name dit avoir livré votre colis';
  }

  @override
  String pendingConfirmDeliveryAsk(String recipient) {
    return 'Vérifiez auprès de $recipient avant de répondre.';
  }

  @override
  String get pendingConfirmDeliveryAskFallback =>
      'Vérifiez auprès du destinataire avant de répondre.';

  @override
  String pendingConfirmDeliveryWhen(String moment) {
    return 'Livré le $moment';
  }

  @override
  String pendingConfirmDeliveryPhotoBy(String place, String name) {
    return '$place · photo de $name';
  }

  @override
  String pendingConfirmDeliveryAuto(int hours, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Sans réponse, la livraison déclarée par $name sera validée automatiquement dans $hours h.',
      zero:
          'Sans réponse, la livraison déclarée par $name sera validée automatiquement dans moins d\'une heure.',
    );
    return '$_temp0';
  }

  @override
  String get parcelDeclarationReceivedTitle => 'Colis arrivé ?';

  @override
  String parcelDeclarationReceivedBody(String name) {
    return 'Si le destinataire a bien reçu le colis, confirmez-le : le paiement sera versé à $name.';
  }

  @override
  String get parcelDeclarationReceivedBodyCash =>
      'Si le destinataire a bien reçu le colis, confirmez-le : la livraison sera validée.';

  @override
  String get parcelDeclarationReceivedConfirmTitle =>
      'Confirmer la réception ?';

  @override
  String parcelDeclarationReceivedConfirmBody(String name) {
    return 'Le paiement sera versé à $name. Vous ne pourrez plus revenir en arrière.';
  }

  @override
  String get parcelDeclarationReceivedConfirmBodyCash =>
      'La livraison sera validée. Vous ne pourrez plus revenir en arrière.';

  @override
  String get parcelDeclarationReceivedConfirm => 'Confirmer';

  @override
  String get parcelDeclarationDeliveredTitle => 'Colis livré ?';

  @override
  String get parcelDeclarationDeliveredBody =>
      'Si le destinataire ne vous a pas donné son code de retrait, déclarez la livraison ici.';

  @override
  String get parcelDeclarationDeliveredButton => 'J\'ai livré';

  @override
  String get parcelDeclarationReceivedDone => 'Livraison confirmée.';

  @override
  String get pendingDeniedNoticeBadge => 'Litige ouvert';

  @override
  String pendingDeniedNoticeTitle(String name) {
    return '$name dit ne pas avoir reçu votre colis';
  }

  @override
  String pendingDeniedNoticeBody(String moment) {
    return 'Vous avez indiqué l\'avoir remis le $moment. Un litige est ouvert : l\'équipe Yadony va vous contacter tous les deux.';
  }

  @override
  String get pendingDeniedNoticeBodyNoMoment =>
      'Un litige est ouvert : l\'équipe Yadony va vous contacter tous les deux.';

  @override
  String get pendingDeniedNoticeProofTitle => 'Préparez vos preuves';

  @override
  String get pendingDeniedNoticeProofBody =>
      'Photo de la remise, messages échangés, lieu et heure du rendez-vous.';

  @override
  String get pendingDeniedNoticeSafeTitle => 'Votre colis reste protégé';

  @override
  String get pendingDeniedNoticeSafeBody =>
      'Rien n\'est annulé ni versé tant que l\'équipe n\'a pas tranché.';

  @override
  String get pendingDeniedNoticeOk => 'J\'ai compris';

  @override
  String get pendingDeniedNoticeMistake => 'Je ne l\'ai pas encore remis';

  @override
  String pendingDeliveryDeniedTitle(String name) {
    return '$name dit que le colis n\'a pas été reçu';
  }

  @override
  String pendingDeliveryDeniedBody(String recipient, String moment) {
    return 'Vous avez déclaré l\'avoir livré à $recipient le $moment.';
  }

  @override
  String pendingDeliveryDeniedBodyNoRecipient(String moment) {
    return 'Vous avez déclaré l\'avoir livré le $moment.';
  }

  @override
  String get pendingDeliveryDeniedBlocked =>
      'La livraison n\'est pas validée tant que ce désaccord n\'est pas réglé.';

  @override
  String get pendingDeliveryDeniedContestTitle => 'Vous l\'avez bien livré ?';

  @override
  String get pendingDeliveryDeniedContestBody =>
      'Contestez avec vos preuves : photo, messages, lieu de remise.';

  @override
  String get pendingDeliveryDeniedWithdrawTitle =>
      'Le colis est encore avec vous ?';

  @override
  String get pendingDeliveryDeniedWithdrawBody =>
      'Il repasse en « à livrer ». Convenez d\'un nouveau rendez-vous.';

  @override
  String get pendingDeliveryDeniedContest => 'Contester';

  @override
  String get pendingDeliveryDeniedWithdraw => 'Je ne l\'ai pas livré';

  @override
  String parcelDeclarationWaitingTraveler(String name) {
    return 'Remise déclarée : $name doit confirmer.';
  }

  @override
  String parcelDeclarationWaitingSender(String name, String moment) {
    return 'Livraison déclarée : $name doit confirmer. Validation automatique le $moment.';
  }

  @override
  String parcelDeclarationWaitingSenderNoAuto(String name) {
    return 'Livraison déclarée : $name doit confirmer.';
  }

  @override
  String get parcelDeclarationCorrectTitle => 'Vous avez répondu « Pas reçu »';

  @override
  String get parcelDeclarationCorrectBody =>
      'Un litige est ouvert. Si vous avez finalement le colis, corrigez votre réponse.';

  @override
  String get parcelDeclarationCorrectButton => 'Je l\'ai reçu';

  @override
  String get parcelDeclarationCorrected =>
      'Réponse corrigée : la remise est confirmée.';

  @override
  String get parcelDeclarationWithdrawn => 'Déclaration retirée.';

  @override
  String get bidWizardTitle => 'Faire une demande';

  @override
  String stepProgressSemantics(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String get bidWizardNext => 'Suivant';

  @override
  String get bidWizardPrevious => 'Précédent';

  @override
  String get bidWizardMissingHint => 'Complétez ce qui est en orange';

  @override
  String get bidWizardWeightTitle => 'Combien de kilos voulez-vous envoyer ?';

  @override
  String get bidWizardItemsTitle => 'Quels articles envoyez-vous ?';

  @override
  String bidWizardKgLeft(String kg) {
    return 'Il reste $kg kg dans la valise du voyageur.';
  }

  @override
  String get bidWizardWeightTip =>
      'Repère : un téléphone pèse environ 0,5 kg, une paire de chaussures environ 1 kg.';

  @override
  String get bidWizardPriceForWeight => 'Prix pour ce poids';

  @override
  String bidWizardPricePerKgIncl(String price) {
    return '$price / kg, frais de service inclus';
  }

  @override
  String get bidWizardComposeTitle => 'Composez votre colis';

  @override
  String get bidWizardFixedPriceItems => 'Articles à prix fixe';

  @override
  String get bidWizardByKilo => 'Au kilo';

  @override
  String bidWizardKgPriceAndLeft(String price, String kg) {
    return '$price / kg · reste $kg kg';
  }

  @override
  String bidWizardKgPrice(String price) {
    return '$price / kg';
  }

  @override
  String bidWizardSelectionFeesIncluded(String selection) {
    return '$selection, frais inclus';
  }

  @override
  String get bidWizardRequired => 'Obligatoire';

  @override
  String get bidWizardPhotoTitle => 'Photo du colis';

  @override
  String get bidWizardPhotoMinimum => 'Au moins 1 photo';

  @override
  String get bidWizardMissingWeight =>
      'Choisissez le poids avec + ou un raccourci';

  @override
  String get bidWizardMissingItems => 'Choisissez au moins un article';

  @override
  String get bidWizardMissingProposal => 'Indiquez le prix que vous proposez';

  @override
  String get bidWizardWeightLess => 'Retirer 0,5 kg';

  @override
  String get bidWizardWeightMore => 'Ajouter 0,5 kg';

  @override
  String bidWizardYourPrice(String symbol) {
    return 'Votre prix ($symbol)';
  }

  @override
  String get bidWizardParcelTitle => 'Montrez-nous votre colis';

  @override
  String get bidWizardParcelSubtitle =>
      'La photo protège les deux parties si le colis remis ne correspond pas à la description.';

  @override
  String get bidWizardContentQuestion => 'Qu\'y a-t-il dedans ?';

  @override
  String get bidWizardOtherChip => 'Autre';

  @override
  String get bidWizardOtherLabel => 'Précisez le contenu';

  @override
  String get bidWizardOtherHint => 'Ex. pièces de téléphone, jouets';

  @override
  String get bidWizardMissingPhoto => 'Ajoutez une photo du colis';

  @override
  String get bidWizardPhotoUploading => 'Patientez, la photo s\'envoie';

  @override
  String get bidWizardMissingContent => 'Touchez au moins un contenu';

  @override
  String get bidWizardMissingOther => 'Écrivez ce que contient le colis';

  @override
  String get bidWizardRecipientTitle => 'Qui reçoit le colis ?';

  @override
  String get bidWizardYadonyAccount => 'Le destinataire a un compte Yadony';

  @override
  String get bidWizardYadonyAccountOff =>
      'Cochez pour le choisir par son identifiant.';

  @override
  String get bidWizardYadonyAccountOn =>
      'Il suit le colis dans son app et confirme la réception.';

  @override
  String get bidWizardNameLabel => 'Prénom et nom';

  @override
  String get bidWizardPhoneLabel => 'Téléphone, il recevra le code de retrait';

  @override
  String get bidWizardPickSavedRecipient => 'Choisir dans mes destinataires';

  @override
  String get bidWizardValueSub => 'Prix d\'achat ou de remplacement';

  @override
  String get bidWizardMissingAccount => 'Choisissez le compte du destinataire';

  @override
  String get bidWizardMissingName => 'Indiquez le prénom et le nom';

  @override
  String get bidWizardMissingPhone => 'Indiquez le numéro de téléphone';

  @override
  String get bidWizardMissingValue => 'Indiquez la valeur estimée du colis';

  @override
  String get bidWizardSummaryTitle => 'Tout est bon ?';

  @override
  String bidWizardEditTile(String label) {
    return 'Modifier $label';
  }

  @override
  String get bidWizardPayQuestion => 'Comment voulez-vous payer ?';

  @override
  String get bidWizardCardShort => 'Argent protégé par Yadony';

  @override
  String get bidWizardCardLong =>
      'Bloqué par Yadony, versé au voyageur à la livraison. Remboursé si le colis n\'arrive pas.';

  @override
  String get bidWizardMobileMoneyShort => 'Après l\'accord du voyageur';

  @override
  String get bidWizardMobileMoneyLong =>
      'Vous recevez la demande de paiement sur votre téléphone quand le voyageur accepte.';

  @override
  String get bidWizardCashShort => 'En main propre, sans protection';

  @override
  String get bidWizardCashLong =>
      'Vous payez le voyageur à la remise du colis. Yadony ne peut pas vous rembourser.';

  @override
  String get bidWizardTotalCard => 'Total par carte, frais inclus';

  @override
  String get bidWizardTotalMobileMoney => 'Total par mobile money';

  @override
  String get bidWizardTotalCash => 'Total en espèces';

  @override
  String bidWizardPayButton(String amount) {
    return 'Payer $amount';
  }

  @override
  String get bidWizardSendButton => 'Envoyer ma demande';

  @override
  String get bidPromoAppliedTitle => 'Code promo appliqué';

  @override
  String get bidPromoRemove => 'Retirer le code promo';

  @override
  String bidPromoPriceBefore(String price) {
    return 'Prix sans le code : $price';
  }

  @override
  String get bidWizardPromoLink => '+ Code promo';

  @override
  String get bidWizardPriceDetail => 'Voir le détail';

  @override
  String get bidWizardApplyPromo => 'Appliquer';

  @override
  String get bidWizardTileWeight => 'Poids';

  @override
  String get bidWizardTileParcel => 'Colis';

  @override
  String get bidWizardTileRecipient => 'Destinataire';

  @override
  String get bidWizardTileValue => 'Valeur';

  @override
  String bidWizardTilePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'aucune photo',
    );
    return '$_temp0';
  }

  @override
  String bidWizardTileParcelValue(String contents, String photos) {
    return '$contents, avec $photos';
  }

  @override
  String bidWizardTileCustomsSigned(String value) {
    return '$value, douane signée';
  }

  @override
  String pendingConfirmDeliveryAutoPaid(int hours, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Sans réponse, la livraison sera validée automatiquement dans $hours h et le paiement versé à $name.',
      zero:
          'Sans réponse, la livraison sera validée automatiquement dans moins d\'une heure et le paiement versé à $name.',
    );
    return '$_temp0';
  }

  @override
  String pendingConfirmDeliveryAutoCash(int hours, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Colis payé en espèces : sans réponse, la livraison déclarée par $name sera validée automatiquement dans $hours h.',
      zero:
          'Colis payé en espèces : sans réponse, la livraison déclarée par $name sera validée automatiquement dans moins d\'une heure.',
    );
    return '$_temp0';
  }

  @override
  String get pendingDeliveryDeniedBlockedPaid =>
      'Votre paiement est bloqué tant que ce désaccord n\'est pas réglé.';

  @override
  String get pendingDeliveryDeniedBlockedCash =>
      'Colis payé en espèces : la livraison n\'est pas validée tant que ce désaccord n\'est pas réglé.';

  @override
  String get errorDeliveryDisputeDecidedTitle => 'Livraison déjà tranchée';

  @override
  String get errorDeliveryDisputeDecidedMessage =>
      'L\'équipe Yadony a déjà tranché un litige sur cette livraison : elle ne peut plus être déclarée. Utilisez le code de retrait du destinataire ou contactez le support.';

  @override
  String get errorDeclarationListEmptyTitle => 'Aucun colis à confirmer';

  @override
  String get errorDeclarationListEmptyMessage =>
      'La liste des colis à confirmer est vide. Rien n\'a été confirmé : rafraîchissez l\'écran.';

  @override
  String get errorNoShowAlreadyReportedTitle => 'Absence déjà signalée';

  @override
  String get errorNoShowAlreadyReportedMessage =>
      'Une absence a déjà été signalée pour ce colis.';

  @override
  String get errorNoShowTooEarlyTitle => 'Trop tôt pour signaler une absence';

  @override
  String get errorNoShowTooEarlyMessage =>
      'Vous pourrez signaler une absence une fois passée l\'heure limite de remise prévue.';

  @override
  String get errorNoShowContestationClosedTitle =>
      'Délai de contestation dépassé';

  @override
  String get errorNoShowContestationClosedMessage =>
      'Le délai pour contester cette déclaration d\'absence est dépassé.';

  @override
  String get parcelDeclarationDeliveryDecided =>
      'L\'équipe Yadony a déjà tranché un litige sur cette livraison : vous ne pouvez plus la déclarer. Utilisez le code de retrait du destinataire ou contactez le support.';

  @override
  String get bidWizardMissingWeightOrItem =>
      'Choisissez un poids ou un article';

  @override
  String bidWizardTileItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String bidWizardTileWeightAndItems(String weight, String items) {
    return '$weight + $items';
  }

  @override
  String get bidWizardSummaryProposal => 'Votre proposition';

  @override
  String bidWizardEditProposal(String amount) {
    return 'Modifier votre proposition : $amount';
  }

  @override
  String get externalParcelBadge => 'Hors Yadony';

  @override
  String get externalParcelStepAtDeparture => 'Enregistré';

  @override
  String get externalParcelStepWithTraveler => 'Remis au voyageur';

  @override
  String get externalParcelStepArrived => 'Arrivé';

  @override
  String get externalParcelStepDelivered => 'Livré';

  @override
  String get externalParcelStepReturned => 'Rendu à l\'expéditeur';

  @override
  String get externalParcelStepCancelled => 'Annulé';

  @override
  String get externalParcelDelivered => 'J\'ai livré';

  @override
  String get externalParcelNotify => 'Prévenir';

  @override
  String externalParcelTitle(String category, String weight) {
    return '$category · $weight kg';
  }

  @override
  String externalParcelNumber(String number) {
    return 'N° $number';
  }

  @override
  String get externalParcelFilterExternal => 'Hors Yadony';

  @override
  String externalShipmentFor(String name) {
    return 'Pour $name';
  }

  @override
  String get externalClaimNotYours =>
      'Aucun colis trouvé avec ce numéro pour votre compte. Vérifiez le numéro, ou demandez au voyageur de vérifier votre téléphone.';

  @override
  String get externalClaimNotYoursLink =>
      'Ce colis n\'est pas lié à votre numéro de téléphone. Demandez au voyageur de le vérifier.';

  @override
  String get externalClaimTooMany =>
      'Trop d\'essais. Réessayez dans quelques minutes.';

  @override
  String get externalClaimAdded => 'Ajouté à vos colis';

  @override
  String get externalClaimSeeParcels => 'Voir mes colis';

  @override
  String externalShipmentFrom(String name) {
    return 'De $name';
  }

  @override
  String externalShipmentCarriedBy(String name) {
    return 'Transporté par $name';
  }

  @override
  String get externalShipmentDetailTitle => 'Colis hors Yadony';

  @override
  String externalShipmentRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get externalShipmentStepsTitle => 'Étapes';

  @override
  String get externalShipmentNoSteps =>
      'Aucune étape enregistrée pour le moment.';

  @override
  String get externalShipmentOpenTracking => 'Ouvrir le suivi';

  @override
  String get externalShipmentTrackingOpenFailed =>
      'Impossible d\'ouvrir le suivi';

  @override
  String get externalShipmentLoadFailed =>
      'Vos colis hors Yadony n\'ont pas pu être chargés.';

  @override
  String get errorExternalParcelTransitionTitle => 'Colis déjà mis à jour';

  @override
  String get errorExternalParcelTransitionMessage =>
      'Ce colis a changé d\'étape entre-temps. La liste vient d\'être actualisée.';

  @override
  String get externalParcelFormTitle => 'Nouveau colis';

  @override
  String get externalParcelFormPhotoSection => 'Photo du colis';

  @override
  String get externalParcelFormParcelSection => 'Colis';

  @override
  String get externalParcelFormSenderSection => 'Expéditeur';

  @override
  String get externalParcelFormRecipientSection => 'Destinataire';

  @override
  String get externalParcelFormPhotoAdd => 'Ajouter une photo';

  @override
  String get externalParcelFormPhotoAddHint =>
      'Prenez le colis en photo ou choisissez-en une.';

  @override
  String get externalParcelFormPhotoChange => 'Changer la photo';

  @override
  String get externalParcelFormPhotoUploading => 'Envoi de la photo…';

  @override
  String get externalParcelFormTakePhoto => 'Prendre une photo';

  @override
  String get externalParcelFormPickPhoto => 'Choisir dans la galerie';

  @override
  String get externalParcelFormWeightLabel => 'Poids du colis (kg)';

  @override
  String get externalParcelFormWeightHint => '12,5';

  @override
  String externalParcelFormWeightRemaining(String weight) {
    return 'Il reste $weight sur ce trajet';
  }

  @override
  String get externalParcelFormCategoryLabel => 'Nature du colis';

  @override
  String get externalParcelFormCategoryHint => 'Que contient le colis ?';

  @override
  String get externalParcelFormSenderNameLabel => 'Nom de l\'expéditeur';

  @override
  String get externalParcelFormSenderPhoneLabel => 'Téléphone de l\'expéditeur';

  @override
  String get externalParcelFormRecipientNameLabel => 'Nom du destinataire';

  @override
  String get externalParcelFormRecipientPhoneLabel =>
      'Téléphone du destinataire';

  @override
  String get externalParcelFormSubmit => 'Enregistrer le colis';

  @override
  String get externalParcelFormPhotoRequired => 'Ajoutez la photo du colis.';

  @override
  String get externalParcelFormPhotoTooLarge =>
      'Cette photo est trop lourde. Choisissez-en une autre.';

  @override
  String get externalParcelFormPhotoInvalid =>
      'Ce fichier n\'est pas une photo utilisable. Choisissez-en une autre.';

  @override
  String get externalParcelFormPhotoUploadFailed =>
      'La photo n\'a pas pu être envoyée. Réessayez.';

  @override
  String get externalParcelFormPhotoUploadingWait =>
      'La photo est en cours d\'envoi. Patientez un instant.';

  @override
  String get externalParcelFormWeightRequired => 'Indiquez le poids du colis.';

  @override
  String get externalParcelFormWeightInvalid =>
      'Indiquez un poids d\'au moins 0,1 kg.';

  @override
  String get externalParcelFormWeightExceeds =>
      'Ce poids dépasse la place disponible sur ce trajet.';

  @override
  String get externalParcelFormCategoryRequired =>
      'Choisissez la nature du colis.';

  @override
  String get externalParcelFormCategoryInvalid =>
      'Cette nature n\'est pas reconnue. Choisissez-en une autre.';

  @override
  String get externalParcelFormNameRequired => 'Indiquez un nom.';

  @override
  String get externalParcelFormPhoneRequired =>
      'Indiquez un numéro de téléphone.';

  @override
  String get externalParcelFormPhoneInvalid => 'Ce numéro n\'est pas valide.';

  @override
  String get errorExternalParcelNotEligibleTitle => 'Trajet non éligible';

  @override
  String get errorExternalParcelNotEligibleMessage =>
      'Ce trajet ne peut pas recevoir de colis hors Yadony : il doit être ouvert, vendu au kilo et sans colis dédié.';

  @override
  String get errorExternalParcelLimitTitle => 'Trop de colis sur ce trajet';

  @override
  String get errorExternalParcelLimitMessage =>
      'Ce trajet porte déjà le maximum de colis hors Yadony. Vous ne pouvez plus en ajouter.';

  @override
  String get errorFeatureDisabledTitle => 'Fonction indisponible';

  @override
  String get errorFeatureDisabledMessage =>
      'Cette fonction n\'est pas disponible pour le moment. Réessayez plus tard.';

  @override
  String get externalParcelShareTitleSender => 'Prévenir l\'expéditeur';

  @override
  String get externalParcelShareTitleRecipient => 'Prévenir le destinataire';

  @override
  String externalParcelShareHint(String name) {
    return 'Message prêt pour $name. Yadony n\'envoie rien : il part depuis votre téléphone.';
  }

  @override
  String get externalParcelShareWhatsApp => 'WhatsApp';

  @override
  String get externalParcelShareSms => 'SMS';

  @override
  String get externalParcelShareCopyLink => 'Copier le lien';

  @override
  String get externalParcelShareLinkCopied => 'Lien copié';

  @override
  String get externalParcelShareOpenFailed => 'Impossible d\'ouvrir l\'app';

  @override
  String get externalParcelShareGoneTitle => 'Contacts effacés';

  @override
  String get externalParcelShareGoneBody =>
      'Ce colis est clos depuis longtemps : les coordonnées ont été effacées, il n\'y a plus personne à prévenir.';

  @override
  String get externalDeliveryTitle => 'Avez-vous livré ce colis ?';

  @override
  String get externalDeliveryYes => 'Livré';

  @override
  String get externalDeliveryNotYet => 'Pas encore';

  @override
  String get externalDeliveryReturned => 'Rendu à l\'expéditeur';

  @override
  String get externalParcelOwnerDetailTitle => 'Détail du colis';

  @override
  String get externalParcelReturnAction => 'Rendu à l\'expéditeur';

  @override
  String get externalParcelCancelAction => 'Annuler le colis';

  @override
  String get externalParcelReturnConfirmTitle =>
      'Rendre ce colis à l\'expéditeur ?';

  @override
  String get externalParcelReturnConfirmBody =>
      'Le colis sera marqué comme rendu à son expéditeur. Vous ne pourrez plus le modifier.';

  @override
  String get externalParcelReturnConfirmYes => 'Oui, rendu';

  @override
  String get externalParcelCancelConfirmTitle => 'Annuler ce colis ?';

  @override
  String get externalParcelCancelConfirmBody =>
      'Le colis sera annulé et ses kilos redeviendront disponibles sur le trajet. Cette action est définitive.';

  @override
  String get externalParcelCancelConfirmYes => 'Annuler le colis';

  @override
  String get externalParcelCancelUnavailable =>
      'Le trajet est parti : ce colis ne peut plus être annulé, seulement livré ou rendu.';

  @override
  String get gpShowcaseTabTrips => 'Trajets';

  @override
  String get gpShowcaseTabPrices => 'Prix';

  @override
  String get gpShowcaseTabReviews => 'Avis';

  @override
  String get gpShowcaseTabInfo => 'Infos';

  @override
  String get gpShowcaseTabStores => 'Magasins';

  @override
  String gpShowcaseStatReviews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis',
      one: '1 avis',
      zero: 'aucun avis',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseStatTrips => 'trajets faits';

  @override
  String get gpShowcaseStatResponse => 'pour répondre';

  @override
  String gpShowcaseOpenTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count départs ouverts',
      one: '1 départ ouvert',
      zero: 'Aucun départ ouvert',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseNoTripBody =>
      'Abonnez-vous pour être prévenu de son prochain départ.';

  @override
  String get gpShowcasePricesTitle => 'Le prix de vos articles';

  @override
  String get gpShowcasePricesBeforeFee =>
      'Prix du voyageur, hors frais de service. Le total exact s\'affiche dans la demande.';

  @override
  String get gpShowcasePerKgTitle => 'Tout le reste, au kilo';

  @override
  String get gpShowcasePerKgOnlyTitle => 'Tout se paie au kilo';

  @override
  String gpShowcasePerKgFrom(String price) {
    return 'Dès $price le kilo';
  }

  @override
  String get gpShowcasePerKgUnknown => 'Le prix dépend du trajet choisi';

  @override
  String gpShowcaseItemAdd(String label) {
    return 'Ajouter : $label';
  }

  @override
  String gpShowcaseItemRemove(String label) {
    return 'Retirer : $label';
  }

  @override
  String gpShowcaseSelection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseChooseTrip => 'Choisir un trajet';

  @override
  String get gpShowcaseSendParcel => 'Envoyer un colis';

  @override
  String get gpShowcaseMessage => 'Écrire';

  @override
  String gpShowcaseReviewsOutOf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sur $count avis',
      one: 'sur 1 avis',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseNoReviewsTitle => 'Pas encore d\'avis';

  @override
  String get gpShowcaseNoReviewsBody =>
      'Les avis apparaissent après une livraison. Son identité est vérifiée par Yadony.';

  @override
  String get gpShowcasePickTripTitle => 'Quel départ ?';

  @override
  String get gpShowcasePickTripAskTitle => 'Sur quel départ ?';

  @override
  String gpShowcaseTripKgFree(String kg) {
    return '$kg kg libres';
  }

  @override
  String get gpShowcaseTripItemsFit => 'Vos articles passent';

  @override
  String get gpShowcaseTripKgOnly => 'Au kilo seulement';

  @override
  String gpShowcaseItemsMissing(String labels) {
    return 'Ce trajet ne propose pas : $labels. Ajoutez-les au poids.';
  }

  @override
  String get gpShowcaseNoTripTitle => 'Aucun départ ouvert';

  @override
  String gpShowcaseNoTripMessage(String name) {
    return '$name n\'a pas de départ ouvert pour le moment. Abonnez-vous pour être prévenu du prochain.';
  }

  @override
  String get gpShowcaseFollowing =>
      'Vous êtes abonné : vous serez prévenu de son prochain départ.';

  @override
  String get gpShowcaseTripsLoadError =>
      'Impossible de charger ses départs pour le moment.';

  @override
  String get shellTabHome => 'Accueil';

  @override
  String get homeHubServicesTitle => 'Nos services';

  @override
  String get homeHubSeeAll => 'Tout voir';

  @override
  String get homeHubCurrentTitle => 'En ce moment';

  @override
  String homeHubActionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count à faire',
      one: '1 à faire',
    );
    return '$_temp0';
  }

  @override
  String homeHubActionRequestsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes reçues',
      one: '1 demande reçue',
    );
    return '$_temp0';
  }

  @override
  String get homeHubActionRequestsSubtitle => 'À accepter ou refuser';

  @override
  String get homeHubActionRequestsCta => 'Voir';

  @override
  String homeHubActionNegotiationsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count discussions de prix',
      one: '1 discussion de prix',
    );
    return '$_temp0';
  }

  @override
  String get homeHubActionNegotiationsSubtitle => 'À vous de répondre';

  @override
  String get homeHubActionNegotiationsCta => 'Répondre';

  @override
  String get homeHubServiceSendParcel => 'Envoyer un colis';

  @override
  String get homeHubServicePublishTrip => 'Publier un trajet';

  @override
  String get homeHubServiceFlights => 'Billets d\'avion';

  @override
  String get homeHubServiceTrack => 'Suivre un colis';

  @override
  String get homeHubServiceScan => 'Scanner un colis';

  @override
  String get homeHubServiceAlerts => 'Mes alertes';

  @override
  String get homeHubServiceWallet => 'Mon portefeuille';

  @override
  String get homeHubServiceReferral => 'Parrainage';

  @override
  String get homeHubServiceShopping => 'Shopping';

  @override
  String get homeHubServiceTemplates => 'Modèles de trajet';

  @override
  String get homeHubServiceMyParcels => 'Mes colis';

  @override
  String get homeHubServiceMyTrips => 'Mes trajets';

  @override
  String get homeHubServiceRecipients => 'Mes destinataires';

  @override
  String get homeHubServiceAddresses => 'Mes adresses';

  @override
  String get homeHubServicePriceGrid => 'Grille de prix';

  @override
  String get homeHubServiceFavorites => 'Mes favoris';

  @override
  String get homeHubServiceHelp => 'Aide et support';

  @override
  String get homeHubServiceAssistant => 'Assistant';

  @override
  String get homeHubSoon => 'Bientôt';

  @override
  String get homeHubSoonMessage => 'Bientôt disponible sur Yadony';

  @override
  String get homeHubAllServicesTitle => 'Tous les services';

  @override
  String get homeHubFamilySend => 'Envoyer';

  @override
  String get homeHubFamilyTravel => 'Voyager';

  @override
  String get homeHubFamilyFlights => 'Billets et alertes';

  @override
  String get homeHubFamilyAccount => 'Mon compte';

  @override
  String get homeHubFamilySoon => 'Bientôt';

  @override
  String get homeHubTravelersTitle => 'Voyageurs disponibles';

  @override
  String get homeHubParcelsTitle => 'Colis à transporter';

  @override
  String homeHubSeeTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les $count voyageurs',
      one: 'Voir le voyageur',
    );
    return '$_temp0';
  }

  @override
  String homeHubSeeParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les $count colis',
      one: 'Voir le colis',
    );
    return '$_temp0';
  }

  @override
  String get homeHubSeeAllResults => 'Voir tout';

  @override
  String get homeHubEmptyTravelers => 'Aucun voyageur pour le moment';

  @override
  String get homeHubEmptyParcels => 'Aucun colis à transporter pour le moment';

  @override
  String get homeHubOffersTitle => 'Nos offres';

  @override
  String get homeHubReferralBadge => 'Parrainage';

  @override
  String get homeHubReferralTitle => 'Invitez vos proches';

  @override
  String get homeHubReferralBody =>
      'Une récompense pour vous quand leur premier colis est livré';

  @override
  String get homeHubReferralCta => 'Partager mon lien';

  @override
  String get homeHubListTrips => 'Trajets';

  @override
  String get homeHubListParcels => 'Colis';

  @override
  String homeHubSeriesAlso(String dates) {
    return 'Aussi les $dates';
  }

  @override
  String homeHubSeriesMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count autres',
      one: '+ 1 autre',
    );
    return '$_temp0';
  }

  @override
  String homeHubSeriesSheetTitle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les $count départs de $name',
      one: 'Le départ de $name',
    );
    return '$_temp0';
  }

  @override
  String get homeHubSeriesSheetSubtitle =>
      'Même personne, même trajet. Touchez un départ pour l\'ouvrir.';

  @override
  String get homeHubSeriesThisDeparture => 'Ce départ';

  @override
  String get homeRouteChange => 'Changer';

  @override
  String homeRouteDepartures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count départs',
      one: '1 départ',
      zero: 'Aucun départ',
    );
    return '$_temp0';
  }

  @override
  String homeRouteParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
      zero: 'Aucun colis',
    );
    return '$_temp0';
  }

  @override
  String get homeRouteSourceRecent => 'votre dernière recherche';

  @override
  String get homeRouteSourceRequest => 'votre dernière demande';

  @override
  String get homeRouteSourceAlert => 'votre alerte';

  @override
  String homeRouteSourceTrip(String date) {
    return 'votre départ du $date';
  }

  @override
  String homeRouteSeeDepartures(int count) {
    return 'Voir les $count départs';
  }

  @override
  String get homeRouteAlertBody =>
      'Vous serez prévenu dès qu\'un voyageur propose ce trajet.';

  @override
  String get homeRouteAlertBodyParcels =>
      'Vous serez prévenu dès qu\'un colis est demandé sur ce trajet.';

  @override
  String get homeRouteEmptyBody =>
      'De nouveaux trajets sont publiés chaque jour.';

  @override
  String homeRouteAlsoTo(String city) {
    return 'Aussi vers $city';
  }

  @override
  String get homeRouteSheetTitle => 'Vos trajets';

  @override
  String get homeRouteSheetSubtitle =>
      'Choisissez celui à afficher sur l\'accueil.';

  @override
  String get homeRouteOther => 'Autre trajet';

  @override
  String get homeRouteOriginRecent => 'Recherche récente';

  @override
  String get homeRouteOriginRequest => 'Demande de colis';

  @override
  String get homeRouteOriginAlert => 'Alerte';

  @override
  String get homeRouteOtherTravelers => 'Autres voyageurs';

  @override
  String homeRouteRatingSemantics(String rating) {
    return 'Note $rating sur 5';
  }

  @override
  String get composerQuickHintTrips => 'Ville, voyageur ou n° de colis';

  @override
  String get composerQuickHintParcels => 'Ville, expéditeur ou n° de colis';

  @override
  String get composerQuickTravelers => 'Voyageurs';

  @override
  String get composerQuickSenders => 'Expéditeurs';

  @override
  String get composerQuickCities => 'Villes';

  @override
  String composerQuickTrack(String number) {
    return 'Suivre le colis $number';
  }

  @override
  String composerQuickTravelerListings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count départs en ligne',
      one: '1 départ en ligne',
    );
    return '$_temp0';
  }

  @override
  String composerQuickSenderListings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes en ligne',
      one: '1 demande en ligne',
    );
    return '$_temp0';
  }

  @override
  String composerQuickNoResult(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get composerQuickFlexibleDate => 'Date flexible';

  @override
  String get composerRecentTitle => 'Récemment';

  @override
  String get composerDestinationsTitle => 'Destinations du moment';

  @override
  String get composerQuickClear => 'Effacer la recherche';

  @override
  String get composerSectionWhatISend => 'Ce que j\'envoie';

  @override
  String get ratingMeaningTraveler1Title => 'très mauvais';

  @override
  String get ratingMeaningTraveler1Body =>
      'Grave problème : colis non conforme, absent au rendez-vous ou comportement inacceptable.';

  @override
  String get ratingMeaningTraveler2Title => 'décevant';

  @override
  String get ratingMeaningTraveler2Body =>
      'Plusieurs soucis : gros retard, injoignable ou colis mal emballé.';

  @override
  String get ratingMeaningTraveler3Title => 'correct';

  @override
  String get ratingMeaningTraveler3Body =>
      'Le colis est parti, mais il y a eu un vrai souci.';

  @override
  String get ratingMeaningTraveler4Title => 'bien';

  @override
  String get ratingMeaningTraveler4Body =>
      'Tout s\'est bien passé, avec un petit détail à améliorer.';

  @override
  String get ratingMeaningTraveler5Title => 'parfait';

  @override
  String get ratingMeaningTraveler5Body =>
      'Ponctuel, colis conforme à ce qui était annoncé. Je recommande.';

  @override
  String get ratingMeaningSender1Title => 'très mauvais';

  @override
  String get ratingMeaningSender1Body =>
      'Grave problème : colis perdu, abîmé ou jamais livré, ou comportement inacceptable.';

  @override
  String get ratingMeaningSender2Title => 'décevant';

  @override
  String get ratingMeaningSender2Body =>
      'Plusieurs soucis : gros retard de livraison, injoignable ou colis mal traité.';

  @override
  String get ratingMeaningSender3Title => 'correct';

  @override
  String get ratingMeaningSender3Body =>
      'Le colis est arrivé, mais avec un vrai souci (retard, peu de nouvelles).';

  @override
  String get ratingMeaningSender4Title => 'bien';

  @override
  String get ratingMeaningSender4Body =>
      'Bien livré, avec un petit détail à améliorer.';

  @override
  String get ratingMeaningSender5Title => 'parfait';

  @override
  String get ratingMeaningSender5Body =>
      'Livré à l\'heure, en bon état, toujours joignable. Je recommande.';

  @override
  String get ratingTagTravelerOnTime => 'ponctuel';

  @override
  String get ratingTagTravelerParcelAsDescribed => 'colis conforme';

  @override
  String get ratingTagTravelerWellPacked => 'bien emballé';

  @override
  String get ratingTagTravelerReachable => 'joignable';

  @override
  String get ratingTagTravelerPleasant => 'agréable';

  @override
  String get ratingTagTravelerNoShow => 'absent au rendez-vous';

  @override
  String get ratingTagTravelerParcelNotAsDescribed => 'colis non conforme';

  @override
  String get ratingTagTravelerBadlyPacked => 'mal emballé';

  @override
  String get ratingTagTravelerUnreachable => 'injoignable';

  @override
  String get ratingTagTravelerVeryLate => 'gros retard';

  @override
  String get ratingTagTravelerBehaviour => 'comportement';

  @override
  String get ratingTagSenderOnTime => 'à l\'heure';

  @override
  String get ratingTagSenderGoodCondition => 'colis en bon état';

  @override
  String get ratingTagSenderReachable => 'joignable';

  @override
  String get ratingTagSenderKeptInformed => 'm\'a tenu au courant';

  @override
  String get ratingTagSenderPleasant => 'agréable';

  @override
  String get ratingTagSenderParcelDamaged => 'colis abîmé';

  @override
  String get ratingTagSenderNotDelivered => 'colis pas livré';

  @override
  String get ratingTagSenderVeryLate => 'gros retard';

  @override
  String get ratingTagSenderUnreachable => 'injoignable';

  @override
  String get ratingTagSenderNoNews => 'pas de nouvelles';

  @override
  String get ratingTagSenderBehaviour => 'comportement';

  @override
  String get ratingQueueTitle => 'vos avis à donner';

  @override
  String ratingQueueProgress(int current, int total) {
    return '$current sur $total';
  }

  @override
  String ratingQueueQuestion(String name) {
    return 'comment ça s\'est passé avec $name ?';
  }

  @override
  String get ratingQueueGoodTags => 'ce qui s\'est bien passé (facultatif)';

  @override
  String get ratingQueueBadTags =>
      'qu\'est-ce qui n\'a pas été ? (au moins un choix)';

  @override
  String get ratingQueueComment => 'un mot pour les autres (facultatif)';

  @override
  String ratingQueueNext(String name) {
    return 'suivant : $name';
  }

  @override
  String get ratingQueueSend => 'envoyer';

  @override
  String get ratingQueueLater => 'plus tard';

  @override
  String get ratingQueueReport => 'signaler';

  @override
  String ratingQueueDoneTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vos $count avis sont envoyés',
      one: 'votre avis est envoyé',
    );
    return 'merci, $_temp0';
  }

  @override
  String get ratingQueueHiddenNote =>
      'votre avis reste caché tant que l\'autre personne n\'a pas noté, ou 14 jours au plus.';

  @override
  String get ratingQueueEmpty => 'rien à noter pour l\'instant';

  @override
  String get ratingQueueNoticeClosed => 'cet avis n\'est plus à donner';

  @override
  String get ratingQueueNoticeTagsInvalid => 'vérifiez les cases cochées';

  @override
  String get ratingQueueNoticeSendFailed => 'envoi impossible, réessayez';

  @override
  String ratingQueueTripLine(String from, String to, String date) {
    return '$from → $to · $date';
  }

  @override
  String ratingQueueParcelLine(int count, String weight, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colis',
      one: '1 colis',
    );
    return '$_temp0 · $weight kg · remis le $date';
  }

  @override
  String ratingQueueMeaningTitle(int stars, String title) {
    return '$stars ★  $title';
  }

  @override
  String get ratingQueueSerious => 'un problème sérieux avec le colis ?';

  @override
  String ratingQueueVisibleWhen(String name) {
    return 'visible quand $name aura noté';
  }

  @override
  String get ratingQueuePublished => 'avis publié';

  @override
  String ratingQueueDoneStars(int stars) {
    return '★ $stars';
  }

  @override
  String get ratingQueueDoneButton => 'terminé';

  @override
  String get ratingQueueBack => 'retour';

  @override
  String get ratingQueueLoadFailed => 'impossible de charger vos avis';

  @override
  String get ratingQueueRetry => 'réessayer';

  @override
  String ratingPendingSheetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count avis à donner',
      one: '1 avis à donner',
    );
    return '$_temp0';
  }

  @override
  String get ratingPendingSheetBody =>
      'ça prend une minute et ça aide les autres membres à choisir.';

  @override
  String get ratingPendingSheetCta => 'donner mes avis';

  @override
  String ratingPendingSheetDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'encore $days jours pour noter',
      one: 'encore 1 jour pour noter',
      zero: 'dernier jour pour noter',
    );
    return '$_temp0';
  }

  @override
  String get tripWizardStepRouteTitle => 'Où allez-vous ?';

  @override
  String get tripWizardStepWhenTitle => 'Quand partez-vous ?';

  @override
  String get tripWizardStepPickupTitle => 'Où vous remet-on les colis ?';

  @override
  String get tripWizardStepDeliveryTitle => 'Où récupère-t-on les colis ?';

  @override
  String get tripWizardStepKilosTitle => 'Combien de kilos emportez-vous ?';

  @override
  String get tripWizardStepPriceTitle => 'À quel prix le kilo ?';

  @override
  String get tripWizardStepItemPricesTitle => 'Des prix par article ?';

  @override
  String get tripWizardStepContentTitle =>
      'Que prenez-vous dans votre valise ?';

  @override
  String get tripWizardStepSummaryTitle => 'Tout est bon ?';

  @override
  String get tripWizardRouteSubtitle =>
      'Les expéditeurs vous trouvent par ces deux villes.';

  @override
  String get tripWizardMissingDepartureCity => 'Choisissez la ville de départ';

  @override
  String get tripWizardMissingArrivalCity => 'Choisissez la ville d\'arrivée';

  @override
  String get tripWizardMissingBothCities =>
      'Choisissez les villes de départ et d\'arrivée';

  @override
  String get tripWizardCarrierTitle => 'Qui fait ce voyage ?';

  @override
  String get tripWizardCarrierHelp =>
      'Le porteur reçoit les colis et les notifications du trajet.';

  @override
  String get tripWizardCarrierCompany => 'La société';

  @override
  String tripWizardCarrierTeam(int count) {
    return 'Toute l\'équipe ($count)';
  }

  @override
  String get tripWizardCarrierSearchHint => 'Nom ou identifiant';

  @override
  String tripWizardCarrierRecent(String route) {
    return 'Récents sur $route';
  }

  @override
  String get tripWizardCarrierRecentPlain => 'Récents';

  @override
  String tripWizardCarrierTeamSection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes',
      one: '1 personne',
    );
    return 'Toute l\'équipe · $_temp0';
  }

  @override
  String tripWizardCarrierChoose(String name) {
    return 'Choisir $name';
  }

  @override
  String tripWizardCarrierNoResult(String query) {
    return 'Personne ne correspond à « $query ».';
  }

  @override
  String get tripWizardMissingDate => 'Choisissez la date de départ';

  @override
  String get tripWizardMissingTime => 'Choisissez l\'heure de départ';

  @override
  String get tripWizardMissingDateAndTime =>
      'Choisissez la date et l\'heure de départ';

  @override
  String get tripWizardHandoverPrefix => 'Colis remis au plus tard le ';

  @override
  String get tripWizardHandoverHintEve =>
      'Choisi pour vous : la veille du départ.';

  @override
  String get tripWizardHandoverHintBefore =>
      'Choisi pour vous : avant le départ.';

  @override
  String get tripWizardHandoverHintEdited => 'Choisie par vous.';

  @override
  String get tripWizardHandoverEdit => 'Modifier';

  @override
  String get tripWizardMoreOptionsTitle => 'Plus d\'options';

  @override
  String get tripWizardMoreOptionsSubtitle =>
      'Heure d\'arrivée, escales, trajet régulier';

  @override
  String get tripWizardOptionalShort => 'facultatif';

  @override
  String get tripWizardAddStops => '+ Ajouter';

  @override
  String get tripWizardRecurrenceNo => 'Non';

  @override
  String tripWizardPickupSubtitle(String city) {
    return 'À $city, le jour du départ.';
  }

  @override
  String get tripWizardPickupSubtitleNoCity => 'Le jour du départ.';

  @override
  String tripWizardDeliverySubtitle(String city) {
    return 'À $city, à votre arrivée.';
  }

  @override
  String get tripWizardDeliverySubtitleNoCity => 'À votre arrivée.';

  @override
  String get tripWizardPlacesStoresLabel => 'Vos magasins';

  @override
  String get tripWizardPlacesAddressesLabel => 'Vos adresses';

  @override
  String get tripWizardPlacesLastUsed => 'dernière utilisée';

  @override
  String get tripWizardPlacesStoreTag => 'magasin';

  @override
  String get tripWizardPlacesMyPosition => 'Ma position';

  @override
  String get tripWizardPlacesOtherAddress => 'Autre adresse';

  @override
  String tripWizardPlacesSearchHint(String city) {
    return 'Chercher un quartier, une rue à $city';
  }

  @override
  String get tripWizardPlacesSearchHintNoCity =>
      'Chercher un quartier, une rue';

  @override
  String tripWizardMissingPlaceSearch(String city) {
    return 'Cherchez un quartier ou une rue à $city';
  }

  @override
  String get tripWizardMissingPlaceSearchNoCity =>
      'Cherchez un quartier ou une rue';

  @override
  String tripWizardMissingPlaceChoose(String city) {
    return 'Choisissez une adresse à $city';
  }

  @override
  String get tripWizardPlacesNotesLabel => 'Comment vous remettre le colis ?';

  @override
  String get tripWizardPlacesNotesHint =>
      'Ex. : je suis joignable au guichet 5 de 9 h à 18 h, appelez-moi à l\'arrivée.';

  @override
  String get tripWizardPlacesNotesHelp =>
      'Les expéditeurs le lisent avant de venir récupérer leur colis.';

  @override
  String get tripWizardCapacityKgTitle => 'Kilos disponibles';

  @override
  String tripWizardCapacityKgValue(String kg) {
    return '$kg kg';
  }

  @override
  String get tripWizardCapacityKgDecrease => 'Un kilo de moins';

  @override
  String get tripWizardCapacityKgIncrease => 'Un kilo de plus';

  @override
  String tripWizardCapacityKgSemantics(String kg) {
    return '$kg kilos disponibles';
  }

  @override
  String get tripWizardCapacityPriceTitle => 'Prix au kilo';

  @override
  String get tripWizardCapacityPriceSuggested => 'Prix conseillé';

  @override
  String tripWizardCapacityGain(String amount) {
    return 'Si tous vos kilos partent, vous recevez $amount';
  }

  @override
  String get tripWizardCapacityItemsOnHint =>
      'Préremplis avec les prix de la route';

  @override
  String get tripWizardCapacityItemsOffHint =>
      'Désactivés : seulement le prix au kilo';

  @override
  String get tripWizardItemPricesSubtitle =>
      'Pour les objets qu\'on ne pèse pas : valise, téléphone, carton… Facultatif.';

  @override
  String get tripWizardItemPricesDecline => 'Non, c\'est bon comme ça';

  @override
  String get tripWizardItemPricesDeclineHint =>
      'Passe à l\'écran suivant sans prix par article ; le prix au kilo reste.';

  @override
  String get tripWizardCapacityItemsEdit => 'Modifier mes prix';

  @override
  String get tripWizardCapacityNegotiableHint =>
      'Vous restez libre de refuser.';

  @override
  String get tripWizardMissingKg => 'Indiquez combien de kilos vous emportez';

  @override
  String get tripWizardContentSubtitle =>
      'Facultatif. Les expéditeurs le voient avant de vous écrire.';

  @override
  String get tripWizardContentSkip => 'Passer';

  @override
  String get tripWizardContentAcceptedTitle => 'J\'accepte';

  @override
  String get tripWizardContentRefusedTitle => 'Je refuse';

  @override
  String get tripWizardContentOptional => 'facultatif';

  @override
  String get tripWizardContentAlwaysForbidden =>
      'Armes, drogues, liquides inflammables et espèces sont toujours interdits.';

  @override
  String get tripWizardSummaryTileRoute => 'Trajet';

  @override
  String get tripWizardSummaryTileDeparture => 'Départ';

  @override
  String get tripWizardSummaryTilePlaces => 'Lieux';

  @override
  String get tripWizardSummaryTileKg => 'Kilos et prix';

  @override
  String get tripWizardSummaryTileContent => 'Contenu';

  @override
  String get tripWizardSummaryTileItemPrices => 'Prix par article';

  @override
  String get tripSummaryShoppingLabel => 'Achats en ligne';

  @override
  String get tripWizardSummaryTilePayment => 'Paiement';

  @override
  String tripWizardSummaryHandover(String when) {
    return 'remise avant le $when';
  }

  @override
  String get tripWizardSummaryModalities => 'modalités précisées';

  @override
  String tripWizardSummaryPricePerKg(String price) {
    return '$price le kilo';
  }

  @override
  String get tripWizardSummaryNegotiable => 'propositions acceptées';

  @override
  String get tripWizardSummaryItemPrices => 'prix par article inclus';

  @override
  String get tripWizardSummaryNotSpecified => 'non précisé';

  @override
  String tripWizardSummaryAccepted(String list) {
    return 'accepte : $list';
  }

  @override
  String tripWizardSummaryRefused(String list) {
    return 'refuse : $list';
  }

  @override
  String tripWizardSummaryEdit(String section) {
    return 'Modifier : $section';
  }

  @override
  String get tripWizardPaymentTitle => 'Comment voulez-vous être payé ?';

  @override
  String get tripWizardPaymentCashSubtitle =>
      'L\'expéditeur vous paie à la remise du colis. Frais de service avancés sur votre solde.';

  @override
  String get tripWizardPaymentCardSubtitle =>
      'Paiement protégé : l\'argent est bloqué puis versé à la livraison.';

  @override
  String get tripWizardPaymentActivate => 'Activer';

  @override
  String get tripWizardPaymentMissing => 'Gardez au moins un moyen de paiement';

  @override
  String tripWizardCurrencyLine(String currency, String code) {
    return 'Prix en $currency ($code)';
  }

  @override
  String tripWizardCurrencyLineDefault(String currency, String code) {
    return 'Prix en $currency ($code), devise du pays de départ';
  }

  @override
  String get tripWizardCurrencyChange => 'Changer';

  @override
  String get tripWizardLegsQuestion => 'Vous continuez vers une autre ville ?';

  @override
  String get tripWizardLegsAdd => 'Ajouter une étape';

  @override
  String get tripWizardPublishButton => 'Publier mon trajet';

  @override
  String get tripWizardSaveDraft => 'Enregistrer en brouillon';

  @override
  String get tripWizardPublishOpen => 'Publier le trajet';

  @override
  String get tripWizardPublishSheetTitle => 'Vérifiez votre trajet';

  @override
  String get priceItemSuitcase23 => 'Valise 23 kg';

  @override
  String get priceItemSuitcase23Hint => 'Valise de soute standard';

  @override
  String get priceItemSuitcase32 => 'Valise 32 kg';

  @override
  String get priceItemSuitcase32Hint => 'Grande valise de soute';

  @override
  String get priceItemBag10 => 'Sac 10 kg';

  @override
  String get priceItemBag10Hint => 'Sac de sport ou bagage cabine';

  @override
  String get priceItemMediumBox => 'Carton moyen';

  @override
  String get priceItemMediumBoxHint =>
      'Environ 50 × 40 × 40 cm, jusqu\'à 15 kg';

  @override
  String get priceItemPhone => 'Téléphone';

  @override
  String get priceItemPhoneHint => 'Dans sa boîte';

  @override
  String get priceItemLaptop => 'Ordinateur portable';

  @override
  String get priceItemLaptopHint => 'Avec son chargeur';

  @override
  String get priceItemTv => 'Télévision';

  @override
  String get priceItemTvHint => 'Jusqu\'à 55 pouces, emballée';

  @override
  String get priceItemUnitSuitcase => 'par valise';

  @override
  String get priceItemUnitBag => 'par sac';

  @override
  String get priceItemUnitBox => 'par carton';

  @override
  String get priceItemUnitPhone => 'par téléphone';

  @override
  String get priceItemUnitLaptop => 'par ordinateur';

  @override
  String get priceItemUnitTv => 'par télé';

  @override
  String get priceItemUnitOther => 'par article';

  @override
  String get priceIdeaRiceBag => 'Sac de riz 25 kg';

  @override
  String get priceIdeaTablet => 'Tablette';

  @override
  String get priceIdeaShoes => 'Paire de chaussures';

  @override
  String get priceIdeaDocuments => 'Enveloppe de documents';

  @override
  String get priceIdeaSmallBox => 'Petit carton';

  @override
  String get priceIdeaLargeBox => 'Grand carton';

  @override
  String get priceIdeaConsole => 'Console de jeux';

  @override
  String get priceIdeaFoodParcel => 'Colis alimentaire';

  @override
  String get priceIdeaBicycle => 'Vélo';

  @override
  String get priceIdeaTyre => 'Pneu';

  @override
  String priceGridTakeAt(String price) {
    return 'Je prends à $price';
  }

  @override
  String get priceGridTake => 'Je prends';

  @override
  String priceGridKeepAt(String price) {
    return 'Garder à $price';
  }

  @override
  String get priceGridKeep => 'Garder';

  @override
  String get priceGridRemoveItem => 'Retirer cet article';

  @override
  String priceGridRoutePricePill(String price) {
    return 'Prix habituel sur ce trajet : $price';
  }

  @override
  String get priceGridOtherTitle => 'Autre chose';

  @override
  String get priceGridOtherTileHint => 'Sac de riz, vélo, tablette…';

  @override
  String get priceGridOtherSubtitle =>
      'Écrivez ce que vous prenez, puis votre prix.';

  @override
  String get priceGridOtherNameLabel => 'Quoi ?';

  @override
  String get priceGridOtherNameHint => 'Ex. : Sac de riz 25 kg';

  @override
  String get priceGridOtherIdeas => 'Idées';

  @override
  String get priceGridOtherPriceLabel => 'Votre prix pour un article';

  @override
  String priceGridAddAt(String price) {
    return 'Ajouter à $price';
  }

  @override
  String get priceGridVitrineAdd => 'Ajouter';

  @override
  String get priceGridVitrineSubtitle =>
      'Touchez ce que vous prenez, puis fixez votre prix.';

  @override
  String priceGridVitrineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles à votre prix · valables sur tous vos trajets',
      one: '1 article à votre prix · valable sur tous vos trajets',
      zero: 'Aucun article pour l\'instant',
    );
    return '$_temp0';
  }

  @override
  String priceGridVitrineTileAddSemantics(String label) {
    return 'Ajouter $label';
  }

  @override
  String priceGridVitrineTileEditSemantics(String label, String price) {
    return '$label, $price, modifier';
  }

  @override
  String get errorShoppingTooHeavyTitle => 'Commande trop lourde';

  @override
  String get errorShoppingTooHeavyMessage =>
      'Ce voyageur accepte moins de kilos par commande. Réduisez le poids ou choisissez un autre voyageur.';

  @override
  String get errorShoppingOptionLockedTitle => 'Réglage impossible';

  @override
  String get errorShoppingOptionLockedMessage =>
      'Ce trajet est parti ou terminé : l\'option « Je reçois des achats en ligne » ne peut plus changer.';

  @override
  String get errorShoppingAirOnlyTitle => 'Trajet en avion uniquement';

  @override
  String get errorShoppingAirOnlyMessage =>
      'Un colis achat en ligne ne peut voyager que sur un trajet en avion. Choisissez un autre trajet.';

  @override
  String get errorShoppingStoreTripTitle => 'Trajet non compatible';

  @override
  String get errorShoppingStoreTripMessage =>
      'Ce trajet de magasin ne peut pas recevoir de colis achat en ligne. Choisissez un autre trajet.';

  @override
  String get errorShoppingValueRequiredTitle => 'Valeur des achats requise';

  @override
  String get errorShoppingValueRequiredMessage =>
      'Indiquez la valeur de vos achats pour envoyer un colis achat en ligne.';

  @override
  String get errorShoppingDeliveryInPastTitle => 'Date de livraison passée';

  @override
  String get errorShoppingDeliveryInPastMessage =>
      'La date de livraison estimée est passée. Cherchez de nouveau un voyageur.';

  @override
  String get errorShoppingDeliveryTooLateTitle => 'Livraison trop tardive';

  @override
  String get errorShoppingDeliveryTooLateMessage =>
      'Le marchand livrerait trop près du départ du voyageur. Choisissez un autre trajet.';

  @override
  String get errorShoppingConsentRequiredTitle => 'Accord de réception requis';

  @override
  String get errorShoppingConsentRequiredMessage =>
      'Avant de répondre, indiquez où vous recevrez le colis et confirmez que vous acceptez de le recevoir.';

  @override
  String get errorShoppingConsentLockedTitle => 'Accord verrouillé';

  @override
  String get errorShoppingConsentLockedMessage =>
      'L\'accord ne peut plus être modifié à ce stade.';

  @override
  String get errorShoppingAddressRequiredTitle =>
      'Adresse de réception requise';

  @override
  String get errorShoppingAddressRequiredMessage =>
      'Indiquez l\'adresse où le marchand livrera le colis : rue, code postal, ville et pays.';

  @override
  String get errorShoppingPickupAddressNotFoundTitle => 'Adresse introuvable';

  @override
  String get errorShoppingPickupAddressNotFoundMessage =>
      'Cette adresse enregistrée est introuvable. Choisissez-en une autre ou saisissez-la de nouveau.';

  @override
  String get errorShoppingInvalidPhoneTitle => 'Numéro incomplet';

  @override
  String get errorShoppingInvalidPhoneMessage =>
      'Écrivez le numéro avec l\'indicatif du pays, par exemple +33 6 12 34 56 78, ou laissez vide.';

  @override
  String get errorShoppingCartProofRequiredTitle => 'Panier à joindre';

  @override
  String get errorShoppingCartProofRequiredMessage =>
      'Ajoutez au moins un article ou une capture de votre panier pour que le voyageur voie ce que vous voulez acheter.';

  @override
  String get errorShoppingInvalidCartUrlTitle => 'Lien du panier invalide';

  @override
  String get errorShoppingInvalidCartUrlMessage =>
      'Ce lien de panier n\'est pas valide. Collez l\'adresse complète de la page du marchand.';

  @override
  String get errorShoppingInvalidPhotoKeyTitle => 'Photo non reconnue';

  @override
  String get errorShoppingInvalidPhotoKeyMessage =>
      'Cette photo n\'a pas été reconnue. Ajoutez-la de nouveau, puis réessayez.';

  @override
  String get errorShoppingOrdersLockedTitle => 'Commandes verrouillées';

  @override
  String get errorShoppingOrdersLockedMessage =>
      'Vous pouvez enregistrer ou modifier une commande une fois le colis accepté, et tant que le voyageur ne l\'a pas reçu.';

  @override
  String get errorShoppingTooManyOrdersTitle => 'Trop de commandes';

  @override
  String get errorShoppingTooManyOrdersMessage =>
      'Vous avez atteint le maximum de 10 commandes pour ce colis.';

  @override
  String get errorShoppingInvalidTrackingUrlTitle => 'Lien de suivi invalide';

  @override
  String get errorShoppingInvalidTrackingUrlMessage =>
      'Le lien de suivi doit commencer par https://. Vérifiez-le, puis réessayez.';

  @override
  String get errorShoppingInvalidCurrencyTitle => 'Devise non reconnue';

  @override
  String get errorShoppingInvalidCurrencyMessage =>
      'La devise saisie n\'est pas reconnue. Utilisez un code à trois lettres, comme EUR ou USD.';

  @override
  String get errorShoppingAlreadyReceivedTitle => 'Colis déjà réceptionné';

  @override
  String get errorShoppingAlreadyReceivedMessage =>
      'La réception de ce colis est déjà enregistrée.';

  @override
  String get errorShoppingReceptionNotAllowedTitle => 'Réception impossible';

  @override
  String get errorShoppingReceptionNotAllowedMessage =>
      'Ce colis n\'est pas dans un état qui permet d\'enregistrer sa réception. Actualisez l\'écran, puis réessayez.';

  @override
  String get errorShoppingProblemReasonRequiredTitle =>
      'Motif du problème requis';

  @override
  String get errorShoppingProblemReasonRequiredMessage =>
      'Indiquez ce qui ne va pas avec le colis pour signaler un problème.';

  @override
  String get errorShoppingStrayNotAllowedTitle => 'Déclaration impossible';

  @override
  String get errorShoppingStrayNotAllowedMessage =>
      'Vous ne pouvez déclarer l\'arrivée d\'un carton que sur un colis annulé ou refusé.';

  @override
  String get errorShoppingStrayAlreadyDeclaredTitle => 'Déjà déclaré';

  @override
  String get errorShoppingStrayAlreadyDeclaredMessage =>
      'L\'arrivée de ce carton a déjà été déclarée.';

  @override
  String get errorShoppingHandoverByReceptionTitle => 'Remise par la réception';

  @override
  String get errorShoppingHandoverByReceptionMessage =>
      'Pour un colis achat en ligne, la remise s\'enregistre en confirmant la réception du colis, sans scan.';

  @override
  String get errorShoppingNoShowNotApplicableTitle => 'Absence non applicable';

  @override
  String get errorShoppingNoShowNotApplicableMessage =>
      'Le signalement d\'absence ne s\'applique pas à un colis achat en ligne.';

  @override
  String get errorShoppingCancelAfterReceptionTitle => 'Annulation impossible';

  @override
  String get errorShoppingCancelAfterReceptionMessage =>
      'Le voyageur a déjà réceptionné ce colis : il ne peut plus être annulé. Contactez le support si besoin.';

  @override
  String get errorShoppingRefusalRequiresProblemTitle =>
      'Problème à signaler d\'abord';

  @override
  String get errorShoppingRefusalRequiresProblemMessage =>
      'Pour refuser un colis achat en ligne, signalez d\'abord le problème constaté à la réception.';

  @override
  String get shoppingCategoryFashion => 'Mode';

  @override
  String get shoppingCategoryElectronics => 'Électronique';

  @override
  String get shoppingCategoryBeauty => 'Beauté';

  @override
  String get shoppingCategoryHome => 'Maison';

  @override
  String get shoppingCategorySport => 'Sport';

  @override
  String get shoppingCategoryOther => 'Autre';

  @override
  String get shoppingHomeIntro =>
      'Commandez sur vos sites préférés en France. Un voyageur Yadony reçoit le colis et vous l\'apporte.';

  @override
  String get shoppingHomeHowTitle => 'Comment ça marche';

  @override
  String get shoppingHomeStep1 =>
      'Choisissez vos articles sur le site du marchand.';

  @override
  String get shoppingHomeStep2 => 'Trouvez un voyageur avant de payer.';

  @override
  String get shoppingHomeStep3 =>
      'Vous payez chez le marchand, le voyageur reçoit votre commande et vous apporte le colis.';

  @override
  String get shoppingHomeSearchHint =>
      'Chercher une boutique ou coller un lien';

  @override
  String get shoppingHomeCategoryAll => 'Tout';

  @override
  String get shoppingHomeEmpty =>
      'Aucune boutique ne correspond. Collez le lien du site, ou choisissez « Autre site ».';

  @override
  String get shoppingOngoingTitle => 'En cours';

  @override
  String shoppingOngoingOrderTitle(String merchant) {
    return 'À commander chez $merchant';
  }

  @override
  String shoppingOngoingOrderLine(String traveler, String date) {
    return '$traveler part le $date';
  }

  @override
  String shoppingOngoingOrderLineNoDate(String traveler) {
    return 'Accepté par $traveler';
  }

  @override
  String shoppingOngoingPayTitle(String merchant) {
    return 'Transport à payer pour $merchant';
  }

  @override
  String shoppingOngoingSelectionTitle(String merchant) {
    return 'Votre liste chez $merchant';
  }

  @override
  String shoppingOngoingResume(String merchant) {
    return 'Reprendre chez $merchant';
  }

  @override
  String shoppingOngoingTalkTitle(String traveler) {
    return 'En discussion avec $traveler';
  }

  @override
  String shoppingOngoingConfirming(String traveler) {
    return 'Prix accepté, $traveler doit confirmer';
  }

  @override
  String get shoppingOngoingOrder => 'Commander';

  @override
  String get shoppingOngoingPay => 'Payer';

  @override
  String shoppingParcelTitle(String merchant) {
    return 'Colis $merchant';
  }

  @override
  String shoppingParcelCopyNumber(String number) {
    return 'copier le numéro de suivi $number';
  }

  @override
  String get shoppingParcelTabParcel => 'Colis';

  @override
  String get shoppingParcelTabDiscussion => 'Discussion';

  @override
  String shoppingParcelTabUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages non lus',
      one: '1 message non lu',
    );
    return '$_temp0';
  }

  @override
  String shoppingParcelLeaves(String date) {
    return 'Part le $date';
  }

  @override
  String shoppingParcelYouLeave(String date) {
    return 'Vous partez le $date';
  }

  @override
  String shoppingParcelLeft(String date) {
    return 'Départ le $date';
  }

  @override
  String shoppingMerchantDeliveryDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Livré en France en ~$days jours',
      one: 'Livré en France en ~1 jour',
    );
    return '$_temp0';
  }

  @override
  String get shoppingOtherSiteTitle => 'Autre site';

  @override
  String get shoppingOtherSiteSubtitle => 'Collez le lien d\'un article';

  @override
  String get shoppingOtherSiteSheetSubtitle =>
      'Le site s\'ouvre dans Yadony. Vous trouverez ensuite un voyageur avant de payer.';

  @override
  String get shoppingOtherSiteFieldLabel => 'Lien du site';

  @override
  String get shoppingOtherSiteFieldHint => 'https://www.exemple.fr/article';

  @override
  String get shoppingOpenSite => 'Ouvrir ce site';

  @override
  String get shoppingLinkNotHttps =>
      'Yadony n\'ouvre que les sites sécurisés. Collez une adresse qui commence par https://';

  @override
  String get shoppingLinkTooLong =>
      'Ce lien est trop long. Collez un lien plus court.';

  @override
  String get shoppingLinkHasCredentials =>
      'Ce lien contient un identifiant avant le signe @. Collez l\'adresse du site sans cette partie.';

  @override
  String get shoppingLinkHasFragment =>
      'Retirez ce qui suit le signe # à la fin du lien, puis réessayez.';

  @override
  String get shoppingLinkHasSpaces =>
      'Ce lien contient des espaces. Collez seulement l\'adresse du site, sans autre texte.';

  @override
  String get shoppingLinkNotWebsite =>
      'Ce lien ne ressemble pas à un site web sécurisé. Vérifiez l\'adresse, par exemple www.zara.com/fr.';

  @override
  String get shoppingLinkPending =>
      'Ce lien n\'est pas encore valide. Touchez Rechercher pour savoir pourquoi.';

  @override
  String shoppingSiteHostLine(String host) {
    return '$host dans Yadony';
  }

  @override
  String get shoppingSiteHelp => 'Aide';

  @override
  String shoppingSiteReminder(String merchant) {
    return 'Vous payez $merchant directement, avec votre carte. Votre carte va chez le marchand, pas chez Yadony.';
  }

  @override
  String get shoppingSiteReminderGeneric =>
      'Vous payez ce marchand directement, avec votre carte. Votre carte va chez le marchand, pas chez Yadony.';

  @override
  String get shoppingSiteReminderClose => 'Fermer le rappel';

  @override
  String get shoppingSiteLinkBlocked => 'Ce lien ne peut pas s\'ouvrir ici';

  @override
  String get shoppingSiteErrorTitle => 'Impossible d\'afficher ce site';

  @override
  String get shoppingSiteErrorBody =>
      'Vérifiez votre connexion, puis réessayez. Si le site ne s\'ouvre toujours pas, ouvrez-le dans votre navigateur.';

  @override
  String get shoppingSiteOpenInBrowser => 'Ouvrir dans le navigateur';

  @override
  String get shoppingSiteBrowserFailed => 'Impossible d\'ouvrir le navigateur';

  @override
  String get shoppingSiteBrowserNote =>
      'Votre panier ne suit pas dans le navigateur. L\'adresse de livraison reste sur la fiche de votre colis.';

  @override
  String shoppingDestinationLine(String city) {
    return 'Livrer à $city';
  }

  @override
  String get shoppingDestinationUnknown => 'Où faut-il livrer ?';

  @override
  String get shoppingDestinationUnknownBody =>
      'Choisissez votre ville pour voir qui y part en avion depuis la France.';

  @override
  String get shoppingDestinationChoose => 'Choisir une ville';

  @override
  String get shoppingDestinationChange => 'Changer';

  @override
  String get shoppingDestinationField => 'Ville de livraison';

  @override
  String get shoppingWhoBrings => 'Qui vous l\'apporte ?';

  @override
  String shoppingDepartsOn(String date) {
    return 'Part $date';
  }

  @override
  String get shoppingMoreTravelers => 'Voir plus de voyageurs';

  @override
  String shoppingVerifiedOnly(String traveler) {
    return '$traveler ne prend que les profils vérifiés.';
  }

  @override
  String get shoppingVerify => 'Vérifier';

  @override
  String get shoppingWhereToBuy => 'Où voulez-vous acheter ?';

  @override
  String shoppingShopsInTime(String traveler) {
    return 'Ces boutiques livrent chez $traveler avant son départ.';
  }

  @override
  String get shoppingShopsNoTraveler =>
      'Préparez votre liste. Vous choisirez un voyageur ensuite.';

  @override
  String shoppingOrderBefore(String date) {
    return 'Jusqu\'au $date';
  }

  @override
  String get shoppingOneItem => 'Un article';

  @override
  String get shoppingOneItemHint => 'Coller son lien';

  @override
  String shoppingShopsTooLate(String shops, String traveler) {
    return '$shops : trop tard pour $traveler.';
  }

  @override
  String shoppingSeeTraveler(String traveler) {
    return 'Voir $traveler';
  }

  @override
  String get shoppingSeeAnother => 'Voir un autre';

  @override
  String shoppingOtherDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count autres dates',
      one: '+ 1 autre date',
    );
    return '$_temp0';
  }

  @override
  String shoppingDateFrom(String date, String city) {
    return '$date, $city';
  }

  @override
  String shoppingShopsTooLateDate(String shops, String date) {
    return '$shops : trop tard pour le $date';
  }

  @override
  String shoppingSeeDate(String date) {
    return 'Voir le $date';
  }

  @override
  String shoppingShopLateForOrder(
    String merchant,
    String traveler,
    String date,
  ) {
    return '$merchant livre trop tard pour $traveler (départ le $date). Choisissez un autre départ, votre liste est gardée.';
  }

  @override
  String shoppingShopLateForDate(String merchant, String date) {
    return '$merchant livre trop tard pour le $date';
  }

  @override
  String shoppingLinkOtherDate(String traveler, String departure, String date) {
    return '$traveler part aussi le $departure : à commander jusqu\'au $date.';
  }

  @override
  String shoppingLinkOpenFor(String date) {
    return 'Ouvrir pour le $date';
  }

  @override
  String get shoppingNotPartner =>
      'Yadony n\'est pas partenaire de ces boutiques.';

  @override
  String shoppingNobodyTitle(String city) {
    return 'Personne ne part vers $city pour l\'instant';
  }

  @override
  String get shoppingNobodyBody =>
      'Créez une alerte. Dès qu\'un voyageur publie son trajet, nous vous prévenons et vous faites vos achats.';

  @override
  String get shoppingPrepareList => 'Préparer ma liste';

  @override
  String get shoppingTravelerGone =>
      'Votre voyageur n\'est plus disponible. Vérifiez qui vous l\'apporte.';

  @override
  String get shoppingDestinationConfirm => 'Voir qui part';

  @override
  String shoppingTravelerGoneForOrder(String traveler) {
    return '$traveler n\'est plus disponible pour cette commande. Choisissez un autre voyageur, votre liste est gardée.';
  }

  @override
  String shoppingWithTravelerBefore(String traveler, String date) {
    return 'Avec $traveler, à commander jusqu\'au $date';
  }

  @override
  String shoppingWithTraveler(String traveler) {
    return 'Avec $traveler';
  }

  @override
  String shoppingShopLateFor(String merchant, String traveler) {
    return '$merchant livre trop tard pour $traveler';
  }

  @override
  String get shoppingThisSite => 'Ce site';

  @override
  String get shoppingLinkSheetTitle => 'Collez le lien de l\'article';

  @override
  String get shoppingLinkSheetField => 'Lien';

  @override
  String shoppingLinkInTime(String traveler, String date) {
    return 'Avec $traveler, jusqu\'au $date';
  }

  @override
  String shoppingLinkUnknownShop(int days) {
    return 'Nous ne connaissons pas cette boutique. Nous comptons $days jours de livraison.';
  }

  @override
  String shoppingLinkOtherTraveler(String traveler, String date) {
    return '$traveler part assez tard : à commander jusqu\'au $date.';
  }

  @override
  String get shoppingLinkNobody =>
      'Personne ne part assez tard pour l\'instant.';

  @override
  String get shoppingLinkOpen => 'Ouvrir l\'article';

  @override
  String shoppingLinkOpenWith(String traveler) {
    return 'Ouvrir avec $traveler';
  }

  @override
  String get shoppingLinkOpenAnyway => 'Ouvrir quand même';

  @override
  String get shoppingFindTraveler => 'Trouver un voyageur';

  @override
  String get shoppingTripsTitle => 'Choisir un voyageur';

  @override
  String shoppingTripsDeliveryDate(String date) {
    return 'Chez le voyageur vers le $date';
  }

  @override
  String shoppingTripsMerchantRange(String merchant, int min, int max) {
    return '$merchant annonce $min à $max jours : nous retenons la fin du délai';
  }

  @override
  String shoppingTripsMerchantDays(String merchant, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return '$merchant annonce $_temp0';
  }

  @override
  String shoppingTripsOtherSiteRange(int min, int max) {
    return 'Un autre site livre souvent en $min à $max jours : nous retenons la fin du délai';
  }

  @override
  String get shoppingTripsSlowBadge => 'Livraison lente';

  @override
  String get shoppingTripsSlowNote =>
      'Les colis de cette boutique arrivent souvent en retard';

  @override
  String shoppingTripsDepartureNote(String country, String date) {
    return 'Trajets en avion au départ de $country à partir du $date';
  }

  @override
  String get shoppingTripsEmptyTitle =>
      'Aucun voyageur ne part assez tard pour cette commande';

  @override
  String get shoppingTripsEmptyBody =>
      'Créez une alerte : nous vous prévenons dès qu\'un voyageur part en avion après cette date.';

  @override
  String get shoppingTripsCreateAlert => 'Créer une alerte';

  @override
  String get shoppingTripsErrorTitle => 'Impossible d\'afficher les voyageurs';

  @override
  String get shoppingTripsErrorBody =>
      'Vérifiez votre connexion, puis réessayez.';

  @override
  String get shoppingTripsLoadMoreFailed =>
      'Impossible d\'afficher la suite des voyageurs.';

  @override
  String get shoppingProposalWeightLabel => 'Poids estimé';

  @override
  String get shoppingCashMethodLabel => 'Espèces à la livraison';

  @override
  String get shoppingProposalPriceTitle => 'Votre prix pour le transport';

  @override
  String get shoppingProposalNoItems =>
      'Aucun article de cette boutique dans votre liste. Ajoutez-en un pour réserver.';

  @override
  String get shoppingProposalDeliveryOutdated =>
      'La date de livraison a changé. Choisissez de nouveau votre voyageur.';

  @override
  String get shoppingProposalAgreementPending =>
      'Ce voyageur a déjà accepté une de vos commandes sur ce trajet. Payez-la avant d\'en proposer une autre.';

  @override
  String get shoppingProposalAlreadyBid =>
      'Vous avez déjà une proposition en cours sur ce trajet.';

  @override
  String get shoppingProposalCashNotAllowed =>
      'Les espèces ne sont pas disponibles pour cette commande. Choisissez un autre moyen.';

  @override
  String get shoppingProposalCashNotAllowedOtherTraveler =>
      'Les espèces ne sont pas disponibles pour cette commande. Choisissez un autre voyageur.';

  @override
  String get shoppingCashNotAcceptedSender =>
      'Le voyageur n\'accepte plus les espèces : annulez votre demande et refaites-la par carte ou Mobile Money.';

  @override
  String get shoppingCashNotAcceptedTraveler =>
      'Votre trajet n\'accepte plus les espèces. Rouvrez les espèces sur votre trajet, ou refusez la proposition.';

  @override
  String shoppingCashThreadTraveler(String gross, String commission) {
    return 'Paiement en espèces à la livraison. Le destinataire vous remet $gross en main propre : gardez le colis tant que vous n\'êtes pas payé. En acceptant, vous avancez $commission de frais de service, compris dans ce montant.';
  }

  @override
  String shoppingCashThreadTravelerNoFee(String gross) {
    return 'Paiement en espèces à la livraison. Le destinataire vous remet $gross en main propre : gardez le colis tant que vous n\'êtes pas payé.';
  }

  @override
  String shoppingCashThreadSender(String gross) {
    return 'Paiement en espèces à la livraison : la personne qui reçoit le colis remettra $gross au voyageur. Prévenez-la.';
  }

  @override
  String shoppingCashConsentLine(String gross) {
    return 'Payé en espèces à la livraison : $gross';
  }

  @override
  String shoppingCashTravelerHint(String gross) {
    return 'Prix accepté. Avancez les frais de service pour confirmer le colis : ils sont compris dans les $gross que vous recevrez en espèces à la livraison.';
  }

  @override
  String shoppingCashAtDeliveryAmount(String amount) {
    return 'À régler en espèces à la livraison : $amount';
  }

  @override
  String get shoppingCashGainTopLabel => 'À encaisser à la livraison';

  @override
  String shoppingCashGainNote(String net, String commission) {
    return '$net pour vous et $commission de frais de service que vous avez avancés : la personne qui reçoit le colis vous remet le tout.';
  }

  @override
  String shoppingCashCollectTitle(String amount) {
    return 'Encaissez $amount avant de remettre le colis';
  }

  @override
  String get shoppingCashCollectBody =>
      'Demandez l\'argent, puis le code du destinataire. Sans paiement, gardez le colis et contactez l\'expéditeur.';

  @override
  String shoppingCashCollectCheck(String amount) {
    return 'J\'ai reçu $amount en espèces';
  }

  @override
  String shoppingCashCollectHint(String amount) {
    return 'Cochez « J\'ai reçu $amount en espèces » pour confirmer.';
  }

  @override
  String shoppingCashCounterRecipientPays(String amount) {
    return 'Le destinataire paiera $amount';
  }

  @override
  String get shoppingCashRefusalNotice =>
      'Paiement en espèces à la livraison : vous n\'avez rien encaissé, rien à rendre. Les frais de service Yadony déjà réglés vous sont rendus.';

  @override
  String get shoppingRefusedReason => 'Colis refusé à sa réception';

  @override
  String get shoppingRefusedReasonSender =>
      'Le voyageur a refusé le colis à sa réception';

  @override
  String get shoppingProposalRateLimited =>
      'Trop de propositions en peu de temps. Réessayez dans un moment.';

  @override
  String shoppingReserveTitle(String traveler) {
    return 'Réserver $traveler';
  }

  @override
  String get shoppingReserveTitleGeneric => 'Réserver ce voyageur';

  @override
  String shoppingReserveSend(String traveler) {
    return 'Envoyer à $traveler';
  }

  @override
  String get shoppingReserveSendGeneric => 'Envoyer la demande';

  @override
  String shoppingReserveCount(int step, int total) {
    return '$step sur $total';
  }

  @override
  String shoppingReserveTrip(String departure, String arrival, String date) {
    return '$departure vers $arrival, $date';
  }

  @override
  String shoppingReserveParcelTitle(String traveler) {
    return 'Que transporte $traveler ?';
  }

  @override
  String get shoppingReserveReviewTitle => 'Vérifiez et envoyez';

  @override
  String get shoppingReserveReviewParcel => 'Colis';

  @override
  String shoppingReserveList(String merchant) {
    return 'Ma liste chez $merchant';
  }

  @override
  String get shoppingReserveWeightAuto => 'D\'après vos articles';

  @override
  String get shoppingReserveWeightByHand => 'Réglé par vous';

  @override
  String shoppingReserveWeightMax(String traveler, String weight) {
    return '$traveler prend $weight au plus';
  }

  @override
  String shoppingReserveRecipient(String city) {
    return 'Remis à $city à';
  }

  @override
  String shoppingReserveMe(String name) {
    return 'Moi, $name';
  }

  @override
  String get shoppingReserveNobody => 'À indiquer';

  @override
  String get shoppingReserveByCard => 'Par carte, après son accord';

  @override
  String get shoppingReserveByMobileMoney =>
      'Par Mobile Money, après son accord';

  @override
  String get shoppingReserveByCash => 'En espèces, à la livraison';

  @override
  String shoppingReserveItemsTotal(String merchant) {
    return 'Articles, payés à $merchant';
  }

  @override
  String get shoppingReserveTransport => 'Transport';

  @override
  String get shoppingReserveTotal => 'Total';

  @override
  String shoppingReserveApprox(String amount) {
    return '≈ $amount';
  }

  @override
  String shoppingReserveAbout(String amount) {
    return 'environ $amount';
  }

  @override
  String shoppingReserveUnpriced(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles n\'ont pas de prix : pas de total possible.',
      one: 'Un article n\'a pas de prix : pas de total possible.',
      zero:
          'Nous ne savons pas convertir le prix de vos articles : pas de total possible.',
    );
    return '$_temp0';
  }

  @override
  String get shoppingReserveOffer => 'Proposer un prix';

  @override
  String shoppingReserveOffered(String price) {
    return 'Votre prix, au lieu de $price';
  }

  @override
  String get shoppingReserveCustomsLine =>
      'En envoyant, vous confirmez : rien d\'interdit, et la douane à votre charge.';

  @override
  String shoppingReserveCashMe(String amount, String city) {
    return 'Préparez $amount : vous les remettez en main propre en recevant le colis, à $city. Yadony ne garde pas cet argent et ne peut pas le rembourser.';
  }

  @override
  String shoppingReserveCashOther(String amount, String city) {
    return 'Prévoyez $amount : la personne qui reçoit le colis les remet en main propre, à $city. Yadony ne garde pas cet argent et ne peut pas le rembourser.';
  }

  @override
  String get shoppingReserveNothingNow => 'Vous ne payez rien maintenant.';

  @override
  String get shoppingReserveMissingPrice =>
      'Proposez d\'abord un prix pour le transport.';

  @override
  String get shoppingReserveMissingValue =>
      'Indiquez la valeur de votre commande.';

  @override
  String get shoppingReserveMissingMethod =>
      'Ce voyageur n\'accepte aucun moyen de paiement disponible ici.';

  @override
  String get shoppingReserveMissingRecipient =>
      'Dites d\'abord qui récupère le colis.';

  @override
  String get shoppingReserveMissingName => 'Indiquez son prénom et son nom.';

  @override
  String get shoppingReserveMissingPhone =>
      'Indiquez son numéro de téléphone complet.';

  @override
  String get shoppingReserveMissingCustoms => 'Cochez la case pour continuer.';

  @override
  String get shoppingReserveSent => 'Demande envoyée.';

  @override
  String get shoppingReserveMethodTitle => 'Comment payer le transport ?';

  @override
  String shoppingReserveMethodsOf(String traveler) {
    return 'Ceux que $traveler accepte sur ce trajet.';
  }

  @override
  String get shoppingReserveMethodCard => 'Par carte';

  @override
  String get shoppingReserveMethodMobileMoney => 'Mobile Money';

  @override
  String get shoppingReserveMethodCash => 'En espèces';

  @override
  String shoppingReserveMethodCardHint(String traveler) {
    return 'Quand $traveler aura accepté';
  }

  @override
  String get shoppingReserveMethodMobileMoneyHint =>
      'Depuis votre numéro, ou celui d\'un proche';

  @override
  String shoppingReserveMethodCashHint(String city) {
    return 'À la livraison, à $city';
  }

  @override
  String shoppingReserveTransportFor(String weight) {
    return 'Transport, $weight, frais compris';
  }

  @override
  String get shoppingReservePriceAsked => 'Prix demandé';

  @override
  String shoppingReservePriceHint(String traveler) {
    return '$traveler peut accepter, refuser ou proposer un autre prix. Un prix trop bas a moins de chances d\'être accepté.';
  }

  @override
  String get shoppingReservePriceLess => 'Baisser le prix';

  @override
  String get shoppingReservePriceMore => 'Augmenter le prix';

  @override
  String get shoppingReservePriceValidate => 'Valider ce prix';

  @override
  String shoppingReserveWhoTitle(String city) {
    return 'Qui récupère le colis à $city ?';
  }

  @override
  String get shoppingReserveSomeoneElse => 'Un proche';

  @override
  String get shoppingReserveSomeoneElseHint => 'Je donne son nom et son numéro';

  @override
  String get shoppingReservePickupCode =>
      'Le code de retrait arrive par SMS sur ce numéro.';

  @override
  String get shoppingRequestScreenTitle => 'Votre demande';

  @override
  String shoppingRequestStepPriceAgreed(String price) {
    return 'Prix accepté : $price';
  }

  @override
  String shoppingRequestOverdueTitle(String traveler) {
    return '$traveler n\'a pas encore accepté';
  }

  @override
  String get shoppingRequestOverdueBody =>
      'Vous pouvez attendre, ou choisir quelqu\'un d\'autre. Votre demande reste ouverte 7 jours, sauf si vous l\'annulez.';

  @override
  String get shoppingRequestOfferBody => 'Vous ne payez rien maintenant.';

  @override
  String shoppingRequestQuote(String message) {
    return '« $message »';
  }

  @override
  String get shoppingRequestOfferTheirs => 'Nouveau prix';

  @override
  String get shoppingRequestDecline => 'Refuser';

  @override
  String shoppingRequestRefusedTitle(String traveler) {
    return '$traveler ne peut pas prendre votre colis';
  }

  @override
  String get shoppingRequestCancelledTitle => 'Vous avez arrêté cette demande';

  @override
  String get shoppingRequestExpiredTitle => 'Cette demande est fermée';

  @override
  String get shoppingRequestClosedBody => 'Rien n\'a été payé ni commandé.';

  @override
  String get shoppingRequestPayBody =>
      'Payez le transport pour voir son adresse.';

  @override
  String get shoppingRequestPayCard => 'Par carte';

  @override
  String get shoppingRequestPayMobileMoney => 'Par Mobile Money';

  @override
  String shoppingRequestPayButton(String price) {
    return 'Payer $price';
  }

  @override
  String get shoppingRequestDoneTitle => 'Votre place est réservée';

  @override
  String get shoppingRequestRefundedBody =>
      'Rien n\'a été commandé. Le transport que vous avez payé vous est rendu.';

  @override
  String get shoppingRequestOverdueWaitBody =>
      'Vous pouvez encore attendre. Votre demande reste ouverte 7 jours, sauf si vous l\'annulez.';

  @override
  String shoppingAddressOrderLate(String date) {
    return 'La date limite pour commander, le $date, est passée : votre achat risque d\'arriver après le départ.';
  }

  @override
  String get shoppingRequestCancel => 'Annuler ma demande';

  @override
  String get shoppingRequestCancelTitle => 'Annuler votre demande ?';

  @override
  String shoppingRequestCancelBody(String traveler) {
    return 'Rien n\'a été payé. Nous prévenons $traveler.';
  }

  @override
  String get shoppingRequestCancelConfirm => 'Oui, annuler';

  @override
  String get shoppingRequestCancelKeep => 'Garder ma demande';

  @override
  String get shoppingAddressConfirmed => 'Colis confirmé';

  @override
  String get shoppingAddressSeeParcel => 'Voir mon colis';

  @override
  String get shoppingAddressErrorTitle => 'Impossible d\'afficher l\'adresse';

  @override
  String get shoppingReserveShop => 'la boutique';

  @override
  String get shoppingSelectionDone => 'C\'est bon';

  @override
  String get shoppingThreadExpiry =>
      'Fermée après 7 jours sans nouvelle proposition';

  @override
  String shoppingDealReplyBy(String day, String time, String date) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'today': 'Répond avant aujourd\'hui, $time',
      'tomorrow': 'Répond avant demain, $time',
      'other': 'Répond avant le $date, $time',
    });
    return '$_temp0';
  }

  @override
  String get shoppingDealWaiting => 'Regarde votre liste';

  @override
  String get shoppingDealOverdue => 'N\'a pas encore accepté';

  @override
  String get shoppingDealOffers => 'Propose un autre prix';

  @override
  String get shoppingDealAccepted => 'A accepté';

  @override
  String get shoppingDealMustConfirm => 'Doit confirmer le colis';

  @override
  String get shoppingDealAwaitsAnswer => 'Attend votre réponse';

  @override
  String get shoppingDealLooksAtPrice => 'Regarde votre prix';

  @override
  String get shoppingDealMustPay => 'Doit payer le transport';

  @override
  String get shoppingDealAwaitsConfirm => 'Attend votre confirmation';

  @override
  String get shoppingDealClosed => 'Demande fermée';

  @override
  String get shoppingDealStateToAnswer => 'À répondre';

  @override
  String get shoppingDealStateToConfirm => 'À confirmer';

  @override
  String get shoppingDealStateClosed => 'Fermée';

  @override
  String shoppingDealDeparture(String date) {
    return 'Départ $date';
  }

  @override
  String get shoppingDealShow => 'Voir le détail de la demande';

  @override
  String get shoppingDealHide => 'Replier le détail de la demande';

  @override
  String get shoppingDealPayment => 'Paiement';

  @override
  String shoppingDealRequestOf(String elide, String sender) {
    String _temp0 = intl.Intl.selectLogic(elide, {
      'yes': 'd\'',
      'other': 'de ',
    });
    return 'Demande $_temp0$sender';
  }

  @override
  String shoppingDealItemsFrom(int count, String merchant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles $merchant',
      one: '1 article $merchant',
    );
    return '$_temp0';
  }

  @override
  String shoppingDealTransport(String price) {
    return 'Transport : $price';
  }

  @override
  String shoppingDealForYou(String price) {
    return 'Pour vous : $price';
  }

  @override
  String shoppingDealTheyOffer(String name) {
    return '$name propose';
  }

  @override
  String get shoppingDealYouOffer => 'Vous proposez';

  @override
  String shoppingDealInsteadOf(String price) {
    return 'au lieu de $price';
  }

  @override
  String shoppingDealTheyRefused(String name) {
    return '$name a refusé la demande';
  }

  @override
  String shoppingDealTheyStopped(String name) {
    return '$name a arrêté la demande';
  }

  @override
  String get shoppingDealYouRefused => 'Vous avez refusé cette demande';

  @override
  String shoppingDealPayNothing(String merchant) {
    return 'Ne payez rien chez $merchant avant sa réponse.';
  }

  @override
  String get shoppingDealReplyRoom => 'Avez-vous encore de la place ?';

  @override
  String shoppingDealReplyDate(String date) {
    return 'Le carton arrive vers le $date, ça va ?';
  }

  @override
  String shoppingDealAcceptTitle(String price) {
    return 'Vous acceptez $price ?';
  }

  @override
  String shoppingDealWithItems(String price) {
    return 'Avec vos articles : $price';
  }

  @override
  String get shoppingDealOtherPrice => 'Autre prix';

  @override
  String get shoppingDealPayCard =>
      'Carte, Apple Pay ou Google Pay. L\'argent reste bloqué jusqu\'à la livraison.';

  @override
  String get shoppingDealPayMobileMoney =>
      'Par Mobile Money. L\'argent reste bloqué jusqu\'à la livraison.';

  @override
  String get shoppingDealPaid => 'Paiement reçu';

  @override
  String get shoppingDealAddressSoon =>
      'L\'adresse de livraison arrive ici dans un instant.';

  @override
  String shoppingDealConfirmTitle(String traveler) {
    return '$traveler doit confirmer le colis';
  }

  @override
  String shoppingDealCashBody(String price) {
    return 'Rien à payer ici : $price en espèces, à remettre à la livraison. Ne commandez rien avant.';
  }

  @override
  String get shoppingDealConfirmBody => 'Ne commandez rien avant.';

  @override
  String shoppingDealOrderBefore(String date) {
    return 'Commandez jusqu\'au $date';
  }

  @override
  String get shoppingDealOrderNow => 'Vous pouvez commander';

  @override
  String get shoppingDealAddressFollows =>
      'L\'adresse vous suit sur le site, prête à copier.';

  @override
  String shoppingDealDeliverTo(String traveler) {
    return 'Faites livrer chez $traveler';
  }

  @override
  String shoppingDealForDriver(String phone) {
    return '$phone pour le livreur';
  }

  @override
  String get shoppingDealCancelledTitle => 'Ce colis est annulé';

  @override
  String get shoppingDealCancelledBody =>
      'Le détail est sur la fiche du colis.';

  @override
  String shoppingDealNet(String price) {
    return '$price pour vous';
  }

  @override
  String shoppingDealBoxArrives(String date) {
    return 'Le carton arrive chez vous vers le $date';
  }

  @override
  String shoppingDealSenderAnswers(String sender) {
    return '$sender doit répondre à votre prix';
  }

  @override
  String shoppingDealSenderPays(String sender) {
    return '$sender doit payer le transport';
  }

  @override
  String get shoppingDealWeTellYou =>
      'Nous vous prévenons dès que c\'est fait.';

  @override
  String get shoppingDealRefuse => 'Refuser la demande';

  @override
  String shoppingReserveWord(String traveler) {
    return 'Un mot pour $traveler (facultatif)';
  }

  @override
  String get chatVoiceNotOpenYetTitle => 'Messages vocaux pas encore ouverts';

  @override
  String get chatVoiceBeforePaymentMessage =>
      'Les messages vocaux et les appels s\'ouvrent une fois la demande confirmée.';

  @override
  String get shoppingChatBannerTitle => 'Commande en discussion';

  @override
  String get shoppingChatBannerLink => 'Voir les propositions';

  @override
  String get shoppingSiteCardFindTitle => 'Avant de payer, trouvez un voyageur';

  @override
  String get shoppingSiteCardFindNote =>
      'Vous ne payez rien tant qu\'un voyageur n\'a pas accepté.';

  @override
  String get shoppingSiteCardChooseTitle => 'Quel colis commandez-vous ?';

  @override
  String shoppingSiteCardParcelLine(String merchant, String date) {
    return '$merchant, départ le $date';
  }

  @override
  String shoppingSiteCardOptionDetail(String traveler, String date) {
    return 'Avec $traveler, départ le $date';
  }

  @override
  String shoppingSiteCardOptionTraveler(String traveler) {
    return 'Avec $traveler';
  }

  @override
  String get shoppingSiteCardCollapse => 'Réduire la carte';

  @override
  String get shoppingSiteCardExpand => 'Afficher la carte';

  @override
  String get shoppingSiteCardLoading => 'Chargement de votre colis';

  @override
  String get shoppingSelectionAdd => 'Ajouter';

  @override
  String shoppingSelectionOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ma liste : $count articles',
      one: 'Ma liste : 1 article',
      zero: 'Ma liste : aucun article',
    );
    return '$_temp0';
  }

  @override
  String get shoppingSelectionAdded => 'Ajouté à votre liste';

  @override
  String get shoppingSelectionFull =>
      'Votre liste compte déjà 20 articles. Retirez-en un pour en ajouter un autre.';

  @override
  String get shoppingSelectionNotProductPage =>
      'Ouvrez la page d\'un article pour l\'ajouter. Le panier, la caisse et votre compte ne sont jamais lus.';

  @override
  String get shoppingSelectionListingPage =>
      'Ouvrez la fiche d\'un article pour l\'ajouter.';

  @override
  String get shoppingSelectionPageChanged =>
      'La page vient de changer. Touchez de nouveau le bouton.';

  @override
  String get shoppingSelectionReadFailed =>
      'Impossible de lire cette page. Réessayez.';

  @override
  String get shoppingSelectionTitle => 'Ma liste';

  @override
  String get shoppingSelectionEmpty =>
      'Votre liste est vide. Ouvrez la page d\'un article et touchez Ajouter.';

  @override
  String get shoppingSelectionSwitchTitle => 'Continuer vos achats';

  @override
  String get shoppingSelectionSwitchHint =>
      'Changez de boutique sans perdre votre liste';

  @override
  String get shoppingSiteHelpTitle => 'Acheter avec Yadony';

  @override
  String get shoppingSiteHelpMerchantCart =>
      'Le panier du marchand reste à vous : il servira à payer après l\'accord du voyageur.';

  @override
  String get shoppingSelectionRemove => 'Retirer';

  @override
  String get shoppingSelectionNoPrice => 'Prix non lu';

  @override
  String get shoppingSelectionEditHint => 'Modifier les précisions';

  @override
  String get shoppingItemDetailsEditTitle => 'Précisions de l\'article';

  @override
  String get shoppingItemDetailsQuantity => 'Quantité';

  @override
  String get shoppingItemDetailsQuantityLess => 'Une de moins';

  @override
  String get shoppingItemDetailsQuantityMore => 'Une de plus';

  @override
  String get shoppingItemDetailsOptions => 'Taille, couleur, précisions';

  @override
  String get shoppingItemDetailsOptionsHint => 'Ex. : M, bleu marine';

  @override
  String get shoppingItemDetailsSave => 'Valider';

  @override
  String get shoppingItemDetailsSkip => 'Passer';

  @override
  String get shoppingSelectionMerged =>
      'Même article, mêmes précisions : la quantité est mise à jour';

  @override
  String get shoppingSelectionAlready => 'Ajouté';

  @override
  String get shoppingSelectionReserve => 'Réserver';

  @override
  String get shoppingPageLinesTitle => 'Dans votre liste';

  @override
  String get shoppingPageLinesAddAnother => 'Ajouter une autre taille';

  @override
  String get shoppingSelectionManualName => 'Nom de l\'article';

  @override
  String get shoppingSelectionManualPrice => 'Prix (facultatif)';

  @override
  String get shoppingItemPriceTooHigh =>
      'Indiquez un montant de 100 000 au plus.';

  @override
  String get shoppingSelectionManualPhoto => 'Joindre une photo';

  @override
  String get shoppingSelectionManualPhotoAttached => 'Photo jointe';

  @override
  String shoppingSelectionItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles',
      one: '1 article',
    );
    return '$_temp0';
  }

  @override
  String shoppingItemsOf(String elide, String name) {
    String _temp0 = intl.Intl.selectLogic(elide, {
      'yes': 'd\'',
      'other': 'de ',
    });
    return 'Liste $_temp0$name';
  }

  @override
  String get shoppingItemsYours => 'Votre liste';

  @override
  String get shoppingItemOpen => 'Voir l\'article';

  @override
  String shoppingItemOpenLabel(String name) {
    return 'Voir l\'article, $name';
  }

  @override
  String shoppingItemsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count autres articles',
      one: '+ 1 autre article',
    );
    return '$_temp0';
  }

  @override
  String get shoppingItemsSheetTitle => 'Articles demandés';

  @override
  String get shoppingItemNoPrice => 'Prix non indiqué';

  @override
  String get shoppingItemOpenFailed => 'Impossible d\'ouvrir l\'article.';

  @override
  String get shoppingCardRefusedTitle =>
      'Votre carte a été refusée par le marchand ?';

  @override
  String get shoppingCardRefusedIntro =>
      'Le paiement se fait chez le marchand : Yadony ne voit pas votre carte. Voici ce qui règle le plus souvent le problème.';

  @override
  String get shoppingCardRefusedOtherCard => 'Essayez une autre carte.';

  @override
  String get shoppingCardRefusedBankApp =>
      'Activez les paiements en ligne et internationaux dans l\'appli de votre banque.';

  @override
  String get shoppingCardRefusedLimit =>
      'Vérifiez le plafond de paiement de votre carte.';

  @override
  String get shoppingCardRefusedTransport =>
      'Le transport déjà payé reste remboursable : annulez avant la réception du colis.';

  @override
  String get shoppingCardRefusedOk => 'Compris';

  @override
  String get shoppingCaptureFailed =>
      'Impossible d\'ouvrir cette image. Choisissez-en une autre.';

  @override
  String shoppingSummaryTitle(String merchant, String value) {
    return 'Achat en ligne $merchant · $value';
  }

  @override
  String shoppingSummaryDelivery(String date) {
    return 'Livraison estimée chez le voyageur vers le $date';
  }

  @override
  String shoppingPriceApprox(String converted, String original) {
    return '≈ $converted ($original)';
  }

  @override
  String shoppingItemQuantity(int count) {
    return 'Quantité $count';
  }

  @override
  String shoppingItemExtras(int count, String options) {
    return 'Quantité $count · $options';
  }

  @override
  String get shoppingConsentTitle => 'Où voulez-vous recevoir ce colis ?';

  @override
  String shoppingConsentSubtitle(String sender, String merchant) {
    return '$sender verra ces infos après votre accord et le paiement, et les mettra sur sa commande chez $merchant.';
  }

  @override
  String get shoppingConsentNewAddress => 'Nouvelle adresse';

  @override
  String get shoppingConsentStreetLabel => 'Numéro et rue';

  @override
  String get shoppingConsentStreetHint => 'Ex. 24 rue des Pyrénées';

  @override
  String get shoppingConsentExtraLabel => 'Complément (facultatif)';

  @override
  String get shoppingConsentExtraHint => 'Ex. Bât. B, 3e étage, code 1234';

  @override
  String get shoppingConsentNameLabel => 'Nom sur le colis';

  @override
  String get shoppingConsentNameHelp =>
      'Le livreur demande ce nom. Vous pouvez le modifier.';

  @override
  String get shoppingConsentPhoneLabel => 'Numéro à appeler pour la livraison';

  @override
  String get shoppingConsentPhoneHint => 'Ex. : +33 6 12 34 56 78';

  @override
  String get shoppingConsentPhoneHelp =>
      'Le livreur vous appelle ici. Mettez le numéro que vous voulez, ou laissez vide.';

  @override
  String get shoppingConsentPhoneIncomplete =>
      'Numéro incomplet. Écrivez-le avec l\'indicatif, ou laissez vide.';

  @override
  String shoppingDecisionPhone(String phone) {
    return 'Téléphone : $phone';
  }

  @override
  String shoppingDecisionContactHint(String sender) {
    return '$sender les verra après votre accord et le paiement';
  }

  @override
  String get shoppingConsentCheckbox =>
      'J\'accepte de recevoir ce colis chez moi et de vérifier son contenu à la réception.';

  @override
  String shoppingConsentAfter(String sender, String merchant) {
    return 'Après votre accord, $sender passe commande chez $merchant avec sa propre carte.';
  }

  @override
  String get shoppingConsentAddressesLoading => 'Chargement de vos adresses';

  @override
  String get shoppingSenderFallback => 'L\'expéditeur';

  @override
  String get shoppingSenderFallbackMid => 'l\'expéditeur';

  @override
  String get shoppingTravelerFallback => 'Le voyageur';

  @override
  String get shoppingMerchantFallback => 'le marchand';

  @override
  String shoppingRequestTitle(String merchant) {
    return 'Achat en ligne $merchant';
  }

  @override
  String get shoppingRequestTitleBare => 'Achat en ligne';

  @override
  String shoppingRequestDelivered(String date) {
    return 'Livré chez vous vers le $date';
  }

  @override
  String get shoppingRequestCheck =>
      'Vous ouvrez et vérifiez le contenu avant de le prendre';

  @override
  String shoppingRequestCartOf(String elide, String sender) {
    String _temp0 = intl.Intl.selectLogic(elide, {
      'yes': 'd\'',
      'other': 'de ',
    });
    return 'Panier $_temp0$sender';
  }

  @override
  String get shoppingRequestYourCart => 'Votre panier';

  @override
  String get shoppingRequestCartPhoto => 'Agrandir la capture du panier';

  @override
  String shoppingRefusedTitle(String traveler) {
    return '$traveler ne peut pas recevoir votre colis.';
  }

  @override
  String get shoppingRefusedNothingPaid => 'Rien n\'a été payé ni commandé.';

  @override
  String get shoppingFindAnother => 'Trouver un autre voyageur';

  @override
  String get shoppingRedoSelection => 'Refaire ma liste';

  @override
  String shoppingDeliverTo(String traveler) {
    return 'Livrer chez $traveler';
  }

  @override
  String get shoppingTravelerFallbackMid => 'le voyageur';

  @override
  String get shoppingDeliveryStreetLabel => 'Rue';

  @override
  String get shoppingDeliveryExtraLabel => 'Complément';

  @override
  String get shoppingDeliveryCityLabel => 'Code postal et ville';

  @override
  String get shoppingCopied => 'Copié';

  @override
  String get shoppingCopyAll => 'Tout copier';

  @override
  String get shoppingCopyAllDone => 'Adresse complète copiée';

  @override
  String shoppingCopyField(String field) {
    return 'Copier : $field';
  }

  @override
  String get shoppingPhoneLabel => 'Téléphone';

  @override
  String get shoppingPhoneReveal => 'Afficher le numéro';

  @override
  String get shoppingPhoneHidden =>
      'Le voyageur ne partage pas son numéro. Indiquez le vôtre dans la commande si le transporteur le demande.';

  @override
  String get shoppingCopyChipName => 'Nom';

  @override
  String get shoppingCopyChipStreet => 'Rue';

  @override
  String get shoppingCopyChipExtra => 'Complément';

  @override
  String get shoppingCopyChipPostalCode => 'Code postal';

  @override
  String get shoppingCopyChipCity => 'Ville';

  @override
  String get shoppingCopyChipPhone => 'Téléphone';

  @override
  String get shoppingCopyChipDone => 'Copié';

  @override
  String get shoppingCopyPhoneHidden => 'Numéro masqué';

  @override
  String shoppingOrderAt(String merchant) {
    return 'Commander chez $merchant';
  }

  @override
  String get shoppingOpenShop => 'Ouvrir la boutique';

  @override
  String get shoppingOrderPlaced => 'C\'est commandé';

  @override
  String get shoppingShopOpenFailed =>
      'Impossible d\'ouvrir la boutique. Ouvrez-la depuis votre navigateur.';

  @override
  String shoppingOrderSheetTitle(String merchant) {
    return 'Votre commande $merchant';
  }

  @override
  String get shoppingOrderSheetTitleBare => 'Votre commande';

  @override
  String shoppingOrderSheetSubtitle(String traveler) {
    return '$traveler verra ces infos pour reconnaître votre colis à la réception.';
  }

  @override
  String get shoppingOrderNumberLabel => 'Numéro de commande';

  @override
  String get shoppingOrderNumberHint => 'Ex. ZR48201937';

  @override
  String get shoppingOrderMoreDetails => 'Plus de détails';

  @override
  String get shoppingOrderOptional => '(facultatif)';

  @override
  String get shoppingOrderMoreHelp =>
      'Date annoncée par la boutique et lien de suivi. Vous pouvez les ajouter plus tard.';

  @override
  String get shoppingOrderAmountLabel => 'Montant payé';

  @override
  String get shoppingOrderAmountPrefilled =>
      'Repris de votre demande. Corrigez-le si vous avez payé un autre montant.';

  @override
  String get shoppingOrderAmountInvalid => 'Indiquez un montant supérieur à 0.';

  @override
  String get shoppingOrderDateLabel => 'Date annoncée par la boutique';

  @override
  String get shoppingOrderDateUnknown => 'Pas encore connue';

  @override
  String get shoppingOrderDateClear => 'Effacer la date';

  @override
  String get shoppingOrderTrackingLabel => 'Lien de suivi';

  @override
  String get shoppingOrderTrackingHint => 'Commence par https://';

  @override
  String get shoppingOrderTrackingInvalid =>
      'Collez un lien qui commence par https://';

  @override
  String get shoppingOrderCaptureLabel => 'Capture de la confirmation';

  @override
  String get shoppingOrderCaptureAdd => 'Joindre une capture';

  @override
  String get shoppingOrderCaptureAttached => 'Capture jointe';

  @override
  String get shoppingOrderCaptureRemove => 'Retirer la capture';

  @override
  String get shoppingOrderDelete => 'Supprimer la commande';

  @override
  String get shoppingOrderDeleteTitle => 'Supprimer cette commande ?';

  @override
  String shoppingOrderDeleteBody(String traveler) {
    return '$traveler ne la verra plus.';
  }

  @override
  String get shoppingOrderSaved => 'Commande enregistrée';

  @override
  String get shoppingOrderDeleted => 'Commande supprimée';

  @override
  String shoppingOrdersTitle(int count, String merchant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vos commandes $merchant',
      one: 'Votre commande $merchant',
    );
    return '$_temp0';
  }

  @override
  String shoppingOrdersTitleBare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vos commandes',
      one: 'Votre commande',
    );
    return '$_temp0';
  }

  @override
  String shoppingOrderIndex(int index) {
    return 'Commande $index';
  }

  @override
  String get shoppingOrderNumberRow => 'Numéro';

  @override
  String get shoppingOrderTrackingRow => 'Suivi';

  @override
  String get shoppingOrderOpenTracking => 'Ouvrir le suivi';

  @override
  String get shoppingOrderTrackingFailed => 'Impossible d\'ouvrir le suivi.';

  @override
  String get shoppingOrderCaptureRow => 'Capture';

  @override
  String get shoppingOrderSeeCapture => 'Voir la capture';

  @override
  String get shoppingOrderAdd => 'Ajouter une commande';

  @override
  String get shoppingOrderConfirmTitle => 'C\'est commandé ?';

  @override
  String shoppingOrderConfirmSubtitle(String traveler, String merchant) {
    return 'Nous prévenons $traveler qu\'un colis $merchant va arriver.';
  }

  @override
  String shoppingOrderConfirmSubtitleBare(String traveler) {
    return 'Nous prévenons $traveler qu\'un colis va arriver.';
  }

  @override
  String get shoppingOrderConfirmYes => 'Oui, c\'est commandé';

  @override
  String get shoppingOrderConfirmNo => 'Pas encore';

  @override
  String get shoppingOrderCaptureHelp =>
      'La page « Merci pour votre commande » suffit';

  @override
  String get shoppingOrderCaptureAddShort => 'Ajouter une capture';

  @override
  String get shoppingOrderNumberOr => 'Ou le numéro de commande';

  @override
  String get shoppingOrderAddLater =>
      'Facultatif, vous pourrez l\'ajouter plus tard.';

  @override
  String get shoppingOrderNumberRequired => 'Saisissez le numéro de commande.';

  @override
  String get shoppingNextTripFull =>
      'Ce voyage n\'a plus assez de place pour ce colis.';

  @override
  String get shoppingOrderAddNumber => 'Ajouter le numéro';

  @override
  String get shoppingCartPanelTitle => 'Mettez ces articles dans le panier';

  @override
  String shoppingCartPanelProgress(int done, int total) {
    return '$done sur $total';
  }

  @override
  String shoppingCartPanelDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vos $count articles sont dans le panier',
      one: 'Votre article est dans le panier',
    );
    return '$_temp0';
  }

  @override
  String get shoppingCartPanelExpand => 'Afficher la liste';

  @override
  String get shoppingCartPanelCollapse => 'Réduire la liste';

  @override
  String get shoppingCartItemOpen => 'Ouvrir';

  @override
  String get shoppingCartItemDone => 'Fait';

  @override
  String shoppingCartItemInCart(String name) {
    return '$name, dans le panier';
  }

  @override
  String shoppingSiteDeliverAt(String traveler, String city) {
    return 'À livrer chez $traveler, à $city';
  }

  @override
  String get shoppingSiteAddressButton => 'Son adresse';

  @override
  String get shoppingCopyPhoneOnTap => 'S\'affiche à la copie';

  @override
  String get shoppingCopyComplete => 'Adresse complète';

  @override
  String get shoppingCopyCompleteBody => 'Vous pouvez payer la boutique';

  @override
  String get shoppingCopyGivePhone => 'Téléphone : donnez le vôtre';

  @override
  String shoppingCopyChipCopied(String field) {
    return '$field, déjà copié';
  }

  @override
  String shoppingTrackToTraveler(String traveler) {
    return 'En route vers $traveler';
  }

  @override
  String shoppingTrackAtTraveler(String traveler) {
    return 'Bien arrivé chez $traveler';
  }

  @override
  String shoppingTrackToCity(String city) {
    return 'En route vers $city';
  }

  @override
  String shoppingTrackAtCity(String city) {
    return 'Arrivé à $city';
  }

  @override
  String get shoppingTrackDelivered => 'Livré';

  @override
  String shoppingTrackLeftBehind(String city) {
    return 'Resté à $city';
  }

  @override
  String shoppingTrackLeavesIn(String traveler, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$traveler part dans $days jours',
      one: '$traveler part demain',
      zero: '$traveler part aujourd\'hui',
    );
    return '$_temp0';
  }

  @override
  String get shoppingTrackNotArrived => 'Votre colis n\'est pas encore arrivé';

  @override
  String get shoppingTrackLineOrdered => 'Commandé';

  @override
  String shoppingTrackLineOrderedAt(String merchant) {
    return 'Commandé chez $merchant';
  }

  @override
  String shoppingTrackLineDeparture(String city) {
    return 'Départ de $city';
  }

  @override
  String shoppingTrackLinePickup(String city) {
    return 'À retirer à $city';
  }

  @override
  String shoppingTrackAround(String date) {
    return 'vers le $date';
  }

  @override
  String shoppingTrackFrom(String date) {
    return 'dès le $date';
  }

  @override
  String shoppingTrackAfter(String date) {
    return 'après le $date';
  }

  @override
  String get shoppingTrackDateUnknown => 'date à venir';

  @override
  String shoppingDeferredLeftBare(String traveler) {
    return 'À son départ, $traveler n\'avait pas encore reçu votre colis.';
  }

  @override
  String shoppingNextTripFree(String date) {
    return '$date, kilos libres';
  }

  @override
  String get shoppingNextTripLoadFailed =>
      'Vos trajets n\'ont pas pu être chargés.';

  @override
  String shoppingLateTitle(String merchant) {
    return 'Et si $merchant livre en retard ?';
  }

  @override
  String shoppingLateBody(String traveler) {
    return 'Le colis attend le prochain voyage de $traveler, au même prix, ou vous annulez sans frais.';
  }

  @override
  String shoppingDeferredLeft(String traveler, String date) {
    return 'À son départ, le $date, $traveler n\'avait pas encore reçu votre colis.';
  }

  @override
  String get shoppingDeferredQuestion => 'Que voulez-vous faire ?';

  @override
  String get shoppingDeferredWait => 'Attendre son prochain voyage';

  @override
  String shoppingDeferredNextDate(String date) {
    return 'Prochain départ le $date, au même prix.';
  }

  @override
  String get shoppingDeferredNoDate =>
      'Pas encore de date. Nous vous prévenons dès qu\'elle est connue.';

  @override
  String shoppingDeferredWaiting(String traveler) {
    return 'Vous attendez le prochain voyage de $traveler';
  }

  @override
  String get shoppingDeferredCancelLine =>
      'Annuler sans frais, tant que le colis n\'est pas ajouté à un voyage.';

  @override
  String shoppingDeferredPickup(String traveler) {
    return 'Votre colis est chez $traveler. Si vous annulez, vous avez 30 jours pour le faire récupérer.';
  }

  @override
  String get shoppingDeferredLimit =>
      'Sans nouveau voyage au bout de 60 jours, la demande s\'annule sans frais.';

  @override
  String shoppingDeferredWaitSaved(String traveler) {
    return 'C\'est noté, nous prévenons $traveler.';
  }

  @override
  String shoppingParcelDeparts(String traveler, String date) {
    return '$traveler part le $date';
  }

  @override
  String shoppingParcelExpected(String traveler, String date) {
    return '$traveler devrait le recevoir vers le $date';
  }

  @override
  String shoppingParcelPickupFrom(String date) {
    return 'À retirer dès le $date';
  }

  @override
  String shoppingParcelPickupAfter(String date) {
    return 'À retirer après le $date';
  }

  @override
  String shoppingParcelReady(String recipient) {
    return '$recipient peut le retirer avec son code.';
  }

  @override
  String get shoppingParcelReadyYou => 'Retirez-le avec votre code.';

  @override
  String get shoppingParcelCopyByLine => 'Ligne par ligne';

  @override
  String get shoppingParcelCopyHelp => 'Aide pour copier l\'adresse';

  @override
  String shoppingParcelAddressTitle(String elide, String traveler) {
    String _temp0 = intl.Intl.selectLogic(elide, {
      'yes': 'd\'',
      'other': 'de ',
    });
    return 'Adresse $_temp0$traveler';
  }

  @override
  String get shoppingParcelAddressTitleBare => 'Adresse du voyageur';

  @override
  String get shoppingParcelPhoneRow => 'Téléphone, pour le livreur';

  @override
  String shoppingParcelStepTraveler(String traveler) {
    return 'Chez $traveler';
  }

  @override
  String get shoppingParcelStepDeparture => 'Départ';

  @override
  String get shoppingParcelStepPickup => 'À retirer';

  @override
  String get shoppingParcelStepPickedUp => 'Retiré';

  @override
  String get shoppingParcelNumberMissing => 'Numéro de commande à ajouter';

  @override
  String get shoppingParcelNumberAdd => 'Ajouter';

  @override
  String shoppingParcelAtTraveler(String traveler, String city) {
    return 'Chez $traveler, à $city';
  }

  @override
  String get shoppingParcelAddressAgain =>
      'Son adresse, pour une autre commande';

  @override
  String get shoppingParcelAddressOnly => 'Son adresse';

  @override
  String shoppingParcelToPay(String amount, String merchant) {
    return '$amount à payer à $merchant';
  }

  @override
  String get shoppingParcelTripTracking => 'Suivi du voyage';

  @override
  String get shoppingParcelCodeHint => 'À donner pour retirer le colis';

  @override
  String shoppingParcelPickedBy(String recipient, String city) {
    return 'Retiré par $recipient, à $city';
  }

  @override
  String shoppingParcelPickedByYou(String city) {
    return 'Retiré par vous, à $city';
  }

  @override
  String get shoppingParcelCodeLeaves => 'Le code part à l\'arrivée du colis';

  @override
  String get shoppingParcelYourCode => 'Avec votre code de retrait';

  @override
  String get shoppingParcelTransportPaid => 'Transport payé';

  @override
  String shoppingParcelTransportHeld(String amount) {
    return '$amount, bloqués jusqu\'à la livraison';
  }

  @override
  String shoppingParcelTransportReleased(String amount) {
    return '$amount, libérés à la livraison';
  }

  @override
  String get shoppingParcelTransportCash => 'Transport en espèces';

  @override
  String shoppingParcelTransportCashDue(String amount) {
    return '$amount à remettre à la livraison';
  }

  @override
  String shoppingParcelTransportCashDone(String amount) {
    return '$amount remis à la livraison';
  }

  @override
  String get shoppingParcelTransportToPay => 'Transport à payer';

  @override
  String get shoppingParcelLateHint => 'Attendre, ou annuler sans frais';

  @override
  String shoppingParcelOrders(int count, String merchant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commandes $merchant',
      one: 'Commande $merchant',
    );
    return '$_temp0';
  }

  @override
  String shoppingParcelOrdersBare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commandes',
      one: 'Votre commande',
    );
    return '$_temp0';
  }

  @override
  String get shoppingParcelRecipientHint => 'Poids, contenu, coordonnées';

  @override
  String get shoppingNextTripTitle => 'Cet achat n\'est pas parti avec vous';

  @override
  String shoppingNextTripWaiting(String sender) {
    return '$sender attend votre prochain voyage. Choisissez celui où vous l\'emportez.';
  }

  @override
  String shoppingNextTripNotChosen(String sender) {
    return '$sender n\'a pas encore choisi d\'attendre ou d\'annuler. Vous pourrez l\'ajouter ensuite.';
  }

  @override
  String shoppingNextTripNone(String sender, String city) {
    return '$sender attend votre prochain voyage, 60 jours au plus. Publiez un trajet vers $city pour y ajouter ce colis.';
  }

  @override
  String shoppingNextTripRoute(String from, String to) {
    return '$from vers $to';
  }

  @override
  String shoppingNextTripRoom(String date, String weight) {
    return '$date, il vous reste $weight';
  }

  @override
  String shoppingNextTripNoRoom(String date) {
    return '$date, plus assez de place';
  }

  @override
  String get shoppingNextTripAdd => 'L\'ajouter à ce voyage';

  @override
  String shoppingNextTripAdded(String date) {
    return 'Colis ajouté à votre voyage du $date';
  }

  @override
  String get errorShoppingNotDeferredTitle => 'Colis déjà traité';

  @override
  String get errorShoppingNotDeferredMessage =>
      'Ce colis n\'attend plus un prochain voyage : il est déjà ajouté, terminé ou annulé.';

  @override
  String get errorShoppingMovedToNextTripTitle =>
      'Votre achat a un nouveau voyage';

  @override
  String get errorShoppingMovedToNextTripMessage =>
      'Le voyageur vient d\'ajouter votre achat à un autre voyage : rien n\'est annulé. Vérifiez la nouvelle date avant de décider.';

  @override
  String get errorShoppingNextTripClientChoiceTitle => 'Pas encore de choix';

  @override
  String get errorShoppingNextTripClientChoiceMessage =>
      'L\'expéditeur doit d\'abord choisir d\'attendre votre prochain voyage. Écrivez-lui depuis le colis.';

  @override
  String get errorShoppingNextTripProblemTitle => 'Problème à régler d\'abord';

  @override
  String get errorShoppingNextTripProblemMessage =>
      'Vous avez signalé un problème sur cet achat : confirmez sa réception avant de l\'ajouter à un voyage.';

  @override
  String get errorShoppingNextTripNotPossibleTitle => 'Trajet non adapté';

  @override
  String get errorShoppingNextTripNotPossibleMessage =>
      'Choisissez un de vos trajets en avion vers la même ville, dans les 60 jours d\'attente de l\'expéditeur.';

  @override
  String shoppingReceptionTitle(String traveler) {
    return 'Reçu par $traveler';
  }

  @override
  String shoppingReceptionDate(String date) {
    return 'Le $date';
  }

  @override
  String shoppingReceptionDateWeight(String date, String weight) {
    return 'Le $date · $weight';
  }

  @override
  String get shoppingReceptionConform => 'Conforme à votre commande';

  @override
  String get shoppingProblemForbiddenContent => 'Contenu interdit ou refusé';

  @override
  String get shoppingProblemMissingOrDifferent =>
      'Article manquant ou différent';

  @override
  String get shoppingProblemDamaged => 'Colis abîmé';

  @override
  String get shoppingProblemOther => 'Autre problème';

  @override
  String shoppingReceptionPhoto(int index) {
    return 'Photo $index de la réception';
  }

  @override
  String shoppingStepperPosition(int step, int total) {
    return 'Étape $step sur $total';
  }

  @override
  String shoppingStepperNext(String label) {
    return 'Ensuite : $label';
  }

  @override
  String shoppingStepperSemantics(int step, int total, String label) {
    return 'Étape $step sur $total : $label';
  }

  @override
  String get shoppingStepToOrder => 'À commander';

  @override
  String get shoppingStepOrdered => 'Commandé';

  @override
  String get shoppingStepReceivedByYou => 'Reçu par vous';

  @override
  String get shoppingStampReceived => 'Reçu';

  @override
  String get shoppingStampDeferred => 'Reporté';

  @override
  String get shoppingStampProblem => 'Problème signalé';

  @override
  String shoppingLineToOrder(String traveler, String merchant) {
    return '$traveler a accepté : commandez chez $merchant.';
  }

  @override
  String shoppingLineOrderedOn(String traveler, String date) {
    return 'Attendu chez $traveler vers le $date';
  }

  @override
  String shoppingLineOrdered(String traveler) {
    return 'Attendu chez $traveler';
  }

  @override
  String shoppingLineReceived(String traveler) {
    return '$traveler a reçu votre colis.';
  }

  @override
  String get shoppingLineDeferred =>
      'Pas reçu avant le départ : en attente d\'un prochain voyage.';

  @override
  String shoppingLineReceivedDeferred(String traveler) {
    return 'Reçu par $traveler après son départ : il partira avec un prochain trajet.';
  }

  @override
  String shoppingLineProblem(String traveler) {
    return '$traveler a signalé un problème à la réception.';
  }

  @override
  String shoppingLineToOrderTraveler(String sender, String merchant) {
    return '$sender va commander chez $merchant.';
  }

  @override
  String shoppingLineOrderedOnTraveler(String date) {
    return 'Attendu chez vous vers le $date';
  }

  @override
  String get shoppingLineOrderedTraveler => 'Attendu chez vous';

  @override
  String get shoppingLineReceivedTraveler => 'Vous avez reçu ce colis.';

  @override
  String get shoppingLineReceivedDeferredTraveler =>
      'Reçu après votre départ : il partira avec un prochain trajet.';

  @override
  String get shoppingLineProblemTraveler =>
      'Vous avez signalé un problème à la réception.';

  @override
  String get shoppingReportProblem => 'Signaler un problème';

  @override
  String get shoppingCancelLocked =>
      'Colis reçu par le voyageur : il ne peut plus être annulé ici. Pour un problème, utilisez « Signaler un problème ».';

  @override
  String get trackingStepReceivedByTraveler => 'Reçu par le voyageur';

  @override
  String get shoppingOptionTitle => 'Je reçois des achats en ligne';

  @override
  String get shoppingOptionPitch =>
      'Un client commande chez Zara ou Amazon. Vous recevez le colis chez vous et vous l\'emportez.';

  @override
  String shoppingOptionExample(String weight, String amount) {
    return 'Exemple : $weight = $amount pour vous';
  }

  @override
  String shoppingOptionSummary(String place, String weight) {
    return '$place, $weight maximum';
  }

  @override
  String get shoppingOptionAddressTitle => 'Où recevoir les colis ?';

  @override
  String get shoppingOptionAddressPrivate =>
      'Seul le client dont vous acceptez la commande voit ces infos.';

  @override
  String get shoppingOptionHomeLabel => 'Chez moi';

  @override
  String get shoppingOptionMaxWeight => 'Maximum par commande';

  @override
  String shoppingOptionRefused(String types) {
    return 'Vous ne prenez pas : $types. Cela se change dans le contenu de votre trajet.';
  }

  @override
  String get shoppingOptionEnable => 'Activer';

  @override
  String get shoppingOptionDisable => 'Désactiver';

  @override
  String get shoppingOptionAddressMissing =>
      'Choisissez une adresse de réception';

  @override
  String get shoppingOptionSaved => 'Option enregistrée.';

  @override
  String get shoppingOptionDisabled => 'Option désactivée.';

  @override
  String get shoppingOptionNotSaved =>
      'Votre trajet est enregistré, mais pas l\'option « Achats en ligne ». Réglez-la depuis votre trajet.';

  @override
  String shoppingDecisionMargin(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours avant votre départ',
      one: '1 jour avant votre départ',
    );
    return '$_temp0';
  }

  @override
  String shoppingDecisionAddressHint(String sender) {
    return '$sender la verra après votre accord et le paiement';
  }

  @override
  String get shoppingDecisionCheck => 'Vous ouvrez et vérifiez le colis';

  @override
  String get shoppingDecisionCheckHint =>
      'S\'il y a un problème, vous pouvez le refuser';

  @override
  String get shoppingDecisionCommitment =>
      'En acceptant ou en proposant un prix, vous recevez ce colis chez vous et vous vérifiez son contenu.';

  @override
  String get shoppingReceiveIntro => 'Ouvrez-le et vérifiez en trois gestes.';

  @override
  String get shoppingReceiveArrived => 'Le colis est arrivé ?';

  @override
  String get shoppingReceiveStepItems => 'Cochez ce qui est dedans';

  @override
  String get shoppingReceiveStepPhoto => 'Prenez une photo';

  @override
  String get shoppingReceiveStepWeight => 'Pesez le colis';

  @override
  String get shoppingReceiveContentMatches =>
      'Le contenu correspond à la commande';

  @override
  String get shoppingReceiveWeightMissing => 'À saisir';

  @override
  String get shoppingReceiveAllGood => 'Tout est bon, je le garde';

  @override
  String get shoppingReceiveProblemCta => 'Il y a un problème';

  @override
  String get shoppingReceiveBackToCheck => 'Revenir à la vérification';

  @override
  String get shoppingReceiveCta => 'Je l\'ai reçu';

  @override
  String get shoppingReceiveTitle => 'Réception du colis';

  @override
  String shoppingReceiveOrderLine(String merchant, String sender) {
    return 'Commande $merchant · $sender';
  }

  @override
  String get shoppingReceivePhotosLabel => 'Photos du contenu';

  @override
  String get shoppingReceivePhotosCount => '1 à 4';

  @override
  String get shoppingReceivePhotoAdd => 'Ajouter';

  @override
  String get shoppingReceivePhotoUploading => 'Photo en cours d\'envoi';

  @override
  String shoppingReceivePhoto(int index) {
    return 'Photo $index du contenu';
  }

  @override
  String get shoppingReceivePhotoUploadFailed =>
      'La photo n\'a pas pu être envoyée. Réessayez.';

  @override
  String get shoppingReceiveWeightLabel => 'Poids réel';

  @override
  String shoppingReceiveWeightPlanned(String weight) {
    return 'prévu : $weight';
  }

  @override
  String get shoppingReceiveReasonLabel => 'Quel est le problème ?';

  @override
  String shoppingReceiveCommentLabel(String sender) {
    return 'Un mot pour $sender';
  }

  @override
  String get shoppingReceiveCommentHint => 'Conseillé : dites ce qui ne va pas';

  @override
  String shoppingReceiveProblemPhotoTip(String sender) {
    return 'Une photo de ce qui ne va pas aide $sender à agir.';
  }

  @override
  String get shoppingReceiveSubmitProblem => 'Signaler le problème';

  @override
  String shoppingReceiveNoticeConform(String sender) {
    return 'Nous prévenons $sender dès votre confirmation.';
  }

  @override
  String shoppingReceiveNoticeProblem(String sender) {
    return '$sender et l\'équipe Yadony seront prévenus.';
  }

  @override
  String shoppingReceiveDoneSnack(String sender) {
    return 'Réception confirmée : nous prévenons $sender.';
  }

  @override
  String get shoppingReceiveDeferredSnack =>
      'Colis reçu. Il partira avec votre prochain trajet.';

  @override
  String shoppingReceiveProblemSnack(String sender) {
    return 'Problème signalé. $sender et l\'équipe Yadony sont prévenus.';
  }

  @override
  String get shoppingReceiveOfferTitle => 'Colis reçu';

  @override
  String get shoppingReceiveOfferPlanned => 'Prévu';

  @override
  String shoppingReceiveOfferHeavier(String weight) {
    return 'Le colis pèse $weight de plus que prévu';
  }

  @override
  String shoppingReceiveOfferBody(String sender) {
    return 'Vous pouvez demander un supplément à $sender, qui pourra l\'accepter ou le refuser.';
  }

  @override
  String get shoppingReceiveOfferDeferred =>
      'Il partira avec votre prochain trajet.';

  @override
  String get shoppingReceiveGuardTitle => 'Réception en attente';

  @override
  String shoppingReceiveGuardSupplement(String sender) {
    return 'Un supplément attend la réponse de $sender. Confirmez la réception dès sa réponse.';
  }

  @override
  String get shoppingReceiveGuardAmendment =>
      'Une modification du colis attend votre réponse. Répondez-y depuis la fiche du colis, puis confirmez la réception.';

  @override
  String get shoppingReceiveGuardSenderNoShow =>
      'Un signalement sur ce colis est en cours d\'examen par l\'équipe Yadony. Vous pourrez confirmer la réception après sa décision.';

  @override
  String shoppingReceiveSupplementPendingWarning(String sender) {
    return 'Un supplément attend encore la réponse de $sender. Si la réception ne passe pas tout de suite, réessayez dès sa réponse.';
  }

  @override
  String shoppingTripBlockTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Colis attendus chez vous · $count',
      one: 'Colis attendu chez vous',
    );
    return '$_temp0';
  }

  @override
  String shoppingTripCardTitle(String merchant) {
    return 'Commande $merchant';
  }

  @override
  String shoppingTripSender(String sender) {
    return 'Expéditeur : $sender';
  }

  @override
  String shoppingTripOrderNumber(String number) {
    return 'N° de commande $number';
  }

  @override
  String shoppingTripExpectedOn(String date) {
    return 'Attendu vers le $date';
  }

  @override
  String get shoppingTripTrackingLabel => 'Suivi du livreur';

  @override
  String get shoppingStrayCardTitle => 'Un carton est arrivé ?';

  @override
  String shoppingStrayCardBody(String sender) {
    return 'La commande a été annulée, mais le colis est quand même arrivé chez vous ? Déclarez-le pour prévenir $sender.';
  }

  @override
  String get shoppingStrayCta => 'J\'ai reçu le carton';

  @override
  String get shoppingStraySheetTitle => 'J\'ai reçu le carton';

  @override
  String shoppingStraySheetSubtitle(String sender) {
    return 'La commande a été annulée, mais un carton est arrivé chez vous. Déclarez-le pour prévenir $sender, qui pourra le faire récupérer.';
  }

  @override
  String get shoppingStrayPhotosLabel => 'Photos';

  @override
  String get shoppingStrayPhotosHint => 'facultatif, jusqu\'à 4';

  @override
  String get shoppingStrayCommentLabel => 'Commentaire';

  @override
  String get shoppingStrayCommentOptional => 'facultatif';

  @override
  String get shoppingStrayCommentHint =>
      'Par exemple : le carton est arrivé hier, il est fermé.';

  @override
  String shoppingStrayAddressHidden(String sender) {
    return 'Votre adresse reste masquée pour $sender.';
  }

  @override
  String get shoppingStraySubmit => 'Déclarer';

  @override
  String shoppingStrayDoneSnack(String sender) {
    return 'Carton déclaré. Nous prévenons $sender.';
  }

  @override
  String shoppingStrayNoticeTitle(String traveler) {
    return 'Le colis est arrivé chez $traveler';
  }

  @override
  String shoppingStrayNoticeDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String shoppingStrayNoticeBody(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return 'Le voyageur a reçu le colis malgré l\'annulation. Il vous reste $_temp0 pour le faire récupérer, jusqu\'au $date (un proche en France, ou une étiquette de retour du marchand).';
  }

  @override
  String get shoppingStrayNoticeHidden =>
      'L\'adresse reste masquée : parlez-en au voyageur dans la conversation.';

  @override
  String get shoppingStrayWriteTraveler => 'Écrire au voyageur';

  @override
  String get shoppingStrayNoticeExpired =>
      'Le voyageur a reçu le colis malgré l\'annulation. Le délai est écoulé, le support prend le relais.';

  @override
  String get shoppingJourneyChoose => 'Choisir';

  @override
  String get shoppingJourneyReserve => 'Réserver';

  @override
  String get shoppingJourneyOrder => 'Commander';

  @override
  String shoppingJourneySemantics(int step, String title) {
    return 'Étape $step sur 3 : $title';
  }

  @override
  String get shoppingJourneyDone => 'Les 3 étapes sont faites';

  @override
  String get shoppingPayGuardTitle => 'Attendez avant de payer';

  @override
  String get shoppingPayGuardBody =>
      'Vous n\'avez pas encore l\'adresse d\'un voyageur. Sans elle, votre commande n\'arrivera pas.';

  @override
  String get shoppingPayGuardStep1 => 'Réservez un voyageur, sans rien payer.';

  @override
  String get shoppingPayGuardStep2 => 'Il accepte et vous donne son adresse.';

  @override
  String get shoppingPayGuardStep3 => 'Vous revenez payer ici.';

  @override
  String get shoppingPayGuardMakeList => 'Faire ma liste';

  @override
  String get shoppingPayGuardPay => 'Payer sans Yadony';

  @override
  String get shoppingProgressTravelerReplies => 'Le voyageur répond';

  @override
  String get shoppingProgressTravelerConfirms => 'Le voyageur confirme';

  @override
  String get shoppingProgressOrderAtStore => 'Commandez chez le marchand';

  @override
  String get shoppingProgressOrderSaved => 'Commande enregistrée';

  @override
  String get shoppingProgressReceived => 'Reçu par le voyageur';

  @override
  String get shoppingProgressOnTheWay => 'En route vers vous';

  @override
  String get shoppingProgressOnTheWayToRecipient =>
      'En route vers votre destinataire';

  @override
  String get shoppingProgressPayTransport => 'À vous de régler le transport';

  @override
  String shoppingWaitingTitle(String traveler) {
    return 'En attente de $traveler';
  }

  @override
  String get shoppingWaitingTitleGeneric => 'En attente du voyageur';

  @override
  String shoppingWaitingBody(String traveler) {
    return '$traveler regarde votre liste. Vous serez prévenu dès sa réponse. Vous ne payez pas vos articles en attendant.';
  }

  @override
  String get shoppingWaitingCashTitle => 'Prix accepté';

  @override
  String shoppingWaitingCashBody(String traveler) {
    return '$traveler doit encore confirmer le colis. Ne commandez rien avant : son adresse s\'affichera ici dès sa confirmation.';
  }

  @override
  String get shoppingWaitingBackHome => 'Retour à l\'accueil';

  @override
  String get shoppingCopyHelpLine =>
      'Collez chaque ligne dans le champ de même nom chez le marchand.';

  @override
  String get shoppingCopyHelpFromYadony => 'Sur Yadony';

  @override
  String get shoppingCopyHelpToMerchant => 'Chez le marchand';

  @override
  String get shoppingCopyFieldName => 'Nom';

  @override
  String get shoppingCopyFieldAddress => 'Adresse';

  @override
  String get shoppingCopyFieldPostalCode => 'Code postal';

  @override
  String get shoppingCopyFieldCity => 'Ville';

  @override
  String get shoppingCopyHelpNeedHelp => 'Besoin d\'aide ?';

  @override
  String get shoppingCopyHelpWhatsappMessage =>
      'Bonjour Yadony, j\'ai besoin d\'aide pour commander chez le marchand avec l\'adresse du voyageur.';

  @override
  String shoppingSenderDeliveryLine(String date) {
    return 'Livraison chez le voyageur vers le $date.';
  }

  @override
  String get shoppingSenderDeliveryLineNoDate => 'Livraison chez le voyageur.';

  @override
  String get errorTooManyRegistrationsTitle => 'Trop de créations de compte';

  @override
  String get errorTooManyRegistrationsMessage =>
      'Trop de créations de compte depuis ce réseau. Réessayez un peu plus tard, ou connectez-vous si vous avez déjà un compte.';

  @override
  String errorTooManyRegistrationsRetryMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'Trop de créations de compte depuis ce réseau. Réessayez dans $_temp0, ou connectez-vous si vous avez déjà un compte.';
  }

  @override
  String get tripCapacityIncreaseTitle => 'Augmenter la capacité';

  @override
  String tripCapacityIncreaseIntro(String requested, String remaining) {
    return 'Cette demande pèse $requested et il reste $remaining sur ce trajet. Augmentez la capacité pour l\'accepter, ou refusez-la.';
  }

  @override
  String get tripCapacityIncreaseNewTotal => 'Nouvelle capacité du trajet';

  @override
  String get tripCapacityIncreaseHint =>
      'Les kilos des colis déjà acceptés restent pris : seuls les kilos libres augmentent.';

  @override
  String get tripCapacityIncreaseButton => 'Augmenter la capacité';

  @override
  String get errorCapacityNotIncreasedTitle => 'Capacité inchangée';

  @override
  String get errorCapacityNotIncreasedMessage =>
      'La nouvelle capacité doit être supérieure à celle du trajet. Augmentez-la d\'au moins un kilo.';

  @override
  String get errorCapacityNotIncreasableTitle => 'Capacité non modifiable';

  @override
  String get errorCapacityNotIncreasableMessage =>
      'La capacité ne peut être augmentée que sur un trajet actif ou complet vendu au kilo. Refusez cette demande si elle ne tient pas.';

  @override
  String get errorTripCapacityTooHighTitle => 'Capacité trop élevée';

  @override
  String get errorTripCapacityTooHighMessage =>
      'Cette capacité dépasse ce que le mode de transport de votre trajet permet. Choisissez un total plus bas ou refusez la demande.';

  @override
  String get wheelTitle => 'Roue des récompenses';

  @override
  String get wheelGoldTitle => 'Roue en or';

  @override
  String get wheelHeadline => 'Tournez, c\'est gratuit';

  @override
  String get wheelSubhead => 'Gagnez une réduction sur vos frais Yadony.';

  @override
  String get wheelGoldHeadline => 'La roue en or est à vous';

  @override
  String get wheelGoldSubhead =>
      'Gagnez du solde Yadony ou une réduction sur vos frais.';

  @override
  String wheelSemantics(String prizes) {
    return 'Roue des récompenses. Lots : $prizes.';
  }

  @override
  String get wheelSegmentLost => 'Perdu';

  @override
  String get wheelSegmentFree => 'Offerts';

  @override
  String wheelSegmentPercent(int percent) {
    return '-$percent %';
  }

  @override
  String wheelChancesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances',
      one: '1 chance',
      zero: 'Aucune chance',
    );
    return '$_temp0';
  }

  @override
  String get wheelSpinAction => 'Tourner la roue';

  @override
  String get wheelRulesLink => 'Règles et chances de gain';

  @override
  String get wheelLostTitle => 'Perdu cette fois';

  @override
  String wheelLostMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Il vous reste $count chances.',
      one: 'Il vous reste 1 chance.',
      zero: 'C\'était votre dernière chance de la série.',
    );
    return '$_temp0';
  }

  @override
  String get wheelSpinFailed =>
      'Pas de réponse du serveur. Réessayez, votre tour est gardé.';

  @override
  String wheelWinFeePercent(int percent) {
    return 'Gagné : jusqu\'à -$percent % sur vos frais';
  }

  @override
  String get wheelWinFeeFree => 'Gagné : frais offerts';

  @override
  String wheelWinWallet(String amount) {
    return 'Gagné : $amount sur votre solde';
  }

  @override
  String get wheelWinCodeBody =>
      'Le code est rangé dans Mes récompenses. Il est réservé à votre compte.';

  @override
  String wheelWinExpiry(String date) {
    return 'À utiliser avant le $date, une seule fois.';
  }

  @override
  String get wheelWinOnce => 'À utiliser une seule fois.';

  @override
  String wheelMinimumFee(String amount) {
    return 'Frais minimum de $amount par envoi.';
  }

  @override
  String get wheelMinimumFeeUnknown =>
      'Un minimum de frais reste dû par envoi.';

  @override
  String get wheelWinWalletBody =>
      'Quand vous voyagez, ce solde règle les frais de service des colis payés en espèces. Il ne se retire pas en argent.';

  @override
  String get wheelWinSendAction => 'Envoyer un colis';

  @override
  String get wheelWinWalletAction => 'Voir mon solde';

  @override
  String wheelCopyCodeSemantics(String code) {
    return 'Copier le code $code';
  }

  @override
  String get wheelCodeCopied => 'Code copié';

  @override
  String wheelNextChancesIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vos $count prochaines chances dans',
      one: 'Votre prochaine chance dans',
      zero: 'Vos prochaines chances dans',
    );
    return '$_temp0';
  }

  @override
  String wheelCountdownDays(int days, int hours) {
    return '$days j $hours h';
  }

  @override
  String wheelCountdownHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String wheelCountdownMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String wheelCountdownSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String wheelDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String wheelDurationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count heures',
      one: '1 heure',
    );
    return '$_temp0';
  }

  @override
  String wheelDurationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get wheelReminderLabel => 'Me prévenir quand la roue est prête';

  @override
  String get wheelCapReachedLabel =>
      'Gains du mois atteints. La roue revient le';

  @override
  String get wheelReplayTitle => 'Ou rejouez tout de suite';

  @override
  String get wheelGoldLockedTitle => 'La roue en or est fermée';

  @override
  String get wheelGoldLockedBody =>
      'Elle s\'ouvre à chaque colis livré, avec de plus gros lots.';

  @override
  String get wheelSuspendedTitle => 'La roue en or est en pause';

  @override
  String get wheelSuspendedBody =>
      'Un litige est ouvert sur le colis qui l\'a débloquée. Vos chances reviennent s\'il se règle en faveur de la livraison.';

  @override
  String get wheelAgeTitle => 'Réservée aux 18 ans et plus';

  @override
  String get wheelAgeBody =>
      'La roue est réservée aux personnes âgées de 18 ans ou plus.';

  @override
  String get wheelAgeConfirm => 'J\'ai 18 ans ou plus';

  @override
  String get wheelAgeDecline => 'Pas encore';

  @override
  String get wheelClosedTitle => 'La roue n\'est pas disponible';

  @override
  String get wheelClosedBody =>
      'Elle n\'est pas ouverte pour votre compte en ce moment.';

  @override
  String get wheelGoldCardTitle => 'La roue en or';

  @override
  String get wheelGoldCardBody =>
      'S\'ouvre à chaque colis livré, avec de plus gros lots.';

  @override
  String get wheelPlayAction => 'Jouer';

  @override
  String wheelChancesToWin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances pour gagner',
      one: '1 chance pour gagner',
    );
    return '$_temp0';
  }

  @override
  String wheelBackAt(String when) {
    return 'Prochaines chances : $when';
  }

  @override
  String wheelBackOn(String date) {
    return 'De retour le $date';
  }

  @override
  String get wheelPausedShort => 'En pause';

  @override
  String get wheelObjectiveAccount => 'Terminer mon compte';

  @override
  String get wheelObjectivePayment => 'Ajouter un moyen de paiement';

  @override
  String get wheelObjectiveTrip => 'Créer un trajet';

  @override
  String wheelObjectiveOnceReward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances, une seule fois',
      one: '1 chance, une seule fois',
    );
    return '$_temp0';
  }

  @override
  String wheelObjectiveParcelReward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances dès qu\'il est confirmé',
      one: '1 chance dès qu\'il est confirmé',
    );
    return '$_temp0';
  }

  @override
  String wheelObjectiveTripReward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances au premier colis accepté',
      one: '1 chance au premier colis accepté',
    );
    return '$_temp0';
  }

  @override
  String get wheelObjectiveDone => 'Chances déjà reçues';

  @override
  String get wheelNotificationsTitle => 'Autorisez les notifications';

  @override
  String get wheelNotificationsBody =>
      'Les notifications de Yadony sont coupées dans les réglages de votre téléphone. Autorisez-les pour savoir quand la roue est prête.';

  @override
  String get wheelRulesTitle => 'Règles de la roue';

  @override
  String get wheelRulesGoldTitle => 'Règles de la roue en or';

  @override
  String get wheelRulesOdds => 'Chances de gain, à chaque tour';

  @override
  String wheelOddsPercent(String value) {
    return '$value %';
  }

  @override
  String get wheelRulesHow => 'Comment ça marche';

  @override
  String get wheelRuleFree =>
      'La roue est gratuite. Aucun achat n\'est nécessaire pour jouer.';

  @override
  String get wheelRuleGoldFree =>
      'La roue en or est gratuite. Elle s\'ouvre à chaque colis livré.';

  @override
  String wheelRuleChances(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Une série donne $count chances. Elle se termine dès que vous gagnez.',
      one: 'Une série donne 1 chance.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleCooldown(String duration) {
    return 'Une nouvelle série arrive $duration après la précédente.';
  }

  @override
  String wheelRuleExpiry(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Une chance reste valable $count jours.',
      one: 'Une chance reste valable 1 jour.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleCap(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gains au maximum par mois.',
      one: '1 gain au maximum par mois.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleMinimumFee(String amount) {
    return 'Les réductions portent sur les frais Yadony, avec un minimum de $amount par envoi. Seul le lot « Frais offerts » les efface.';
  }

  @override
  String wheelRuleCodeValidity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Un code gagné s\'utilise une fois, dans les $count jours.',
      one: 'Un code gagné s\'utilise une fois, dans la journée.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleAge(int age) {
    return 'Réservée aux personnes de $age ans et plus, dans les pays où elle est ouverte.';
  }

  @override
  String get wheelRulePersonal =>
      'Les gains sont personnels. Ils ne se cèdent pas, ne se revendent pas et ne se retirent pas en argent.';

  @override
  String get wheelRuleOneAccount =>
      'Un compte par personne. Les gains obtenus par fraude sont annulés.';

  @override
  String get wheelRuleServer =>
      'Le tirage est fait par les serveurs de Yadony.';

  @override
  String get wheelRuleStores =>
      'Apple et Google ne sont ni organisateurs ni partenaires de ce jeu.';

  @override
  String get wheelRuleOrganizer =>
      'Organisateur et contact : voir les conditions d\'utilisation de Yadony.';

  @override
  String get wheelRuleTermsLink => 'Lire les conditions';

  @override
  String rewardFeePercent(int percent) {
    return 'Jusqu\'à -$percent % sur vos frais';
  }

  @override
  String get rewardFeeFree => 'Frais offerts';

  @override
  String rewardPricePercent(int percent) {
    return '-$percent % sur votre envoi';
  }

  @override
  String rewardWalletPrize(String amount) {
    return '$amount sur votre solde';
  }

  @override
  String get rewardWalletUse =>
      'Pour régler les frais des colis payés en espèces quand vous voyagez.';

  @override
  String get rewardsTitle => 'Mes récompenses';

  @override
  String rewardsToUseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count à utiliser',
      one: '1 à utiliser',
      zero: 'Vos codes et vos gains',
    );
    return '$_temp0';
  }

  @override
  String get rewardsTabToUse => 'À utiliser';

  @override
  String get rewardsTabUsed => 'Utilisées';

  @override
  String get rewardsTabExpired => 'Expirées';

  @override
  String get rewardsEmptyToUse => 'Aucun code à utiliser';

  @override
  String get rewardsEmptyToUseBody =>
      'Vos gains de la roue et du parrainage arrivent ici.';

  @override
  String get rewardsEmptyUsed => 'Aucune récompense utilisée';

  @override
  String get rewardsEmptyExpired => 'Aucune récompense expirée';

  @override
  String get rewardOriginWheel => 'Gagné à la roue';

  @override
  String get rewardOriginGold => 'Gagné à la roue en or';

  @override
  String get rewardOriginReferral => 'Récompense de parrainage';

  @override
  String get rewardOriginWelcome => 'Cadeau de bienvenue';

  @override
  String rewardObtainedOn(String origin, String date) {
    return '$origin, le $date.';
  }

  @override
  String rewardExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Expire dans $count jours.',
      one: 'Expire dans 1 jour.',
      zero: 'Expire aujourd\'hui.',
    );
    return '$_temp0';
  }

  @override
  String rewardValidUntil(String date) {
    return 'Valable jusqu\'au $date.';
  }

  @override
  String rewardUsedOn(String date) {
    return 'Utilisé le $date.';
  }

  @override
  String rewardExpiredOn(String date) {
    return 'Expiré le $date.';
  }

  @override
  String get rewardCodesTitle => 'Vos codes';

  @override
  String get errorWheelNotReadyTitle => 'La roue n\'est pas prête';

  @override
  String get errorWheelNotReadyMessage =>
      'Vous n\'avez pas de chance à jouer pour le moment.';

  @override
  String get errorWheelMonthlyCapTitle => 'Gains du mois atteints';

  @override
  String get errorWheelMonthlyCapMessage =>
      'Vous pourrez rejouer le mois prochain.';

  @override
  String get errorWheelSuspendedMessage =>
      'Un litige est ouvert sur le colis qui l\'a débloquée.';

  @override
  String get wheelSegmentReward => 'Récompense';

  @override
  String get wheelWinReward => 'Gagné : une récompense';

  @override
  String get wheelWinRewardBody => 'Votre gain est rangé dans Mes récompenses.';

  @override
  String get wheelWinRewardAction => 'Voir mes récompenses';

  @override
  String get wheelLateLost => 'Votre dernier tour : perdu cette fois.';

  @override
  String get wheelModalReadyTitle => 'Votre roue est prête';

  @override
  String wheelModalReadyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances de gagner une réduction sur vos frais Yadony.',
      one: '1 chance de gagner une réduction sur vos frais Yadony.',
    );
    return '$_temp0';
  }

  @override
  String wheelModalEarnedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances gagnées',
      one: '1 chance gagnée',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalSenderBody =>
      'Merci pour votre envoi. Jouez maintenant ou plus tard, vos chances vous attendent.';

  @override
  String get wheelModalTravelerBody =>
      'Votre trajet a son premier colis. Jouez maintenant ou plus tard, vos chances vous attendent.';

  @override
  String get wheelModalAccountBody =>
      'Votre compte est terminé. Jouez maintenant ou plus tard, vos chances vous attendent.';

  @override
  String get wheelModalTripTitle => 'Un colis et la roue s\'ouvre';

  @override
  String wheelModalTripBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Dès que ce trajet reçoit son premier colis, vous gagnez $count chances.',
      one: 'Dès que ce trajet reçoit son premier colis, vous gagnez 1 chance.',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalRequestTitle => 'Un voyageur et la roue s\'ouvre';

  @override
  String wheelModalRequestBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dès que votre colis est confirmé, vous gagnez $count chances.',
      one: 'Dès que votre colis est confirmé, vous gagnez 1 chance.',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalSearchTitle => 'Publiez votre demande';

  @override
  String wheelModalSearchBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les voyageurs vous répondent. Votre colis confirmé vous donne $count chances à la roue.',
      one:
          'Les voyageurs vous répondent. Votre colis confirmé vous donne 1 chance à la roue.',
    );
    return '$_temp0';
  }

  @override
  String get wheelStepTripPublished => 'Trajet publié';

  @override
  String get wheelStepFirstParcel => 'Premier colis accepté';

  @override
  String get wheelStepRequestPublished => 'Demande publiée';

  @override
  String get wheelStepParcelConfirmed => 'Colis confirmé';

  @override
  String wheelStepChances(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances à la roue',
      one: '1 chance à la roue',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalShareTrip => 'Partager mon trajet';

  @override
  String get wheelModalShareRequest => 'Partager ma demande';

  @override
  String get wheelModalPublishRequest => 'Publier ma demande';

  @override
  String get errorWheelKeyConflictTitle => 'Le tour n\'est pas parti';

  @override
  String get errorWheelKeyConflictMessage =>
      'Vos chances sont intactes. Touchez le bouton pour rejouer.';
}
