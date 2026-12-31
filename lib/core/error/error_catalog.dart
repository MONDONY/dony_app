import 'package:dony/core/config/cancellation_fee_flag.dart';
import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// How an error should be presented to the user.
///
/// - [info]    : neutral message (snackbar bleu).
/// - [warning] : action utilisateur attendue (snackbar orange).
/// - [error]   : échec de l'action (snackbar rouge).
/// - [critical]: bloque le flow (dialog rouge avec CTA).
enum ErrorSeverity { info, warning, error, critical }

/// Self-contained presentation payload for a single error case.
class ErrorPresentation {
  const ErrorPresentation({
    required this.title,
    required this.message,
    required this.severity,
    required this.icon,
  });

  final String title;
  final String message;
  final ErrorSeverity severity;
  final IconData icon;
}

/// Entrée du catalogue : textes résolus à la demande dans la langue voulue.
class _Entry {
  const _Entry({
    required this.title,
    required this.message,
    required this.severity,
    required this.icon,
  });

  final String Function(AppLocalizations l) title;
  final String Function(AppLocalizations l) message;
  final ErrorSeverity severity;
  final IconData icon;

  ErrorPresentation resolve(AppLocalizations l) => ErrorPresentation(
    title: title(l),
    message: message(l),
    severity: severity,
    icon: icon,
  );
}

/// Resolves an [AppException] (or raw error) to a user-facing
/// [ErrorPresentation] in the current app language (French by default).
///
/// Lookup order:
///   1. `error.code` matched against [_byCode] (back-end business codes).
///   2. Runtime type of the exception (Offline, Timeout, …).
///   3. Generic catch-all.
abstract final class ErrorCatalog {
  /// Business codes emitted by the Spring Boot back-end via
  /// `DonyBusinessException` → ProblemDetail `code`.
  /// Source: `dony-back/.../DonyBusinessException` invocations (29 codes).
  static final Map<String, _Entry> _byCode = {
    // ─── Mobile money (pawaPay) ───────────────────────────────────────
    // Rail de versement voyageur (Wave / Orange Money) : activation du
    // compte de versement (`mobile-money-account-*`, `MobileMoneyAccountService`)
    // et paiement d'un bid par l'expéditeur (`mobile-money-payment-*`,
    // `mobile-money-deposit-*`, `mobile-money-operation-*`,
    // `mobile-money-provider-*`, `MobileMoneyBidPaymentService` /
    // `PawapayOperationService` / `PawapayErrors`). Le code
    // `payment-method-unavailable-for-currency`, partagé avec la carte,
    // reste documenté plus bas avec son groupe d'origine.
    'mobile-money-disabled': _Entry(
      title: (l) => l.errorMobileMoneyDisabledTitle,
      message: (l) => l.errorMobileMoneyDisabledMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // Le message ne présume plus d'un profil à compléter : l'app propose
    // maintenant la saisie du numéro directement dans le flux (formulaire de
    // versement, relance de paiement) plutôt que de renvoyer vers le profil.
    'mobile-money-phone-required': _Entry(
      title: (l) => l.errorMobileMoneyPhoneRequiredTitle,
      message: (l) => l.errorMobileMoneyPhoneRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-account-unsupported': _Entry(
      title: (l) => l.errorMobileMoneyAccountUnsupportedTitle,
      message: (l) => l.errorMobileMoneyAccountUnsupportedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // Comptes de versement (`MobileMoneyPayoutAccountService`, back) : le
    // `detail` traduit côté back nomme l'opérateur (« Ce numéro est un
    // numéro MTN. »), d'où leur place dans `_serverDetailCodes`. Le texte
    // ci-dessous ne sert qu'en repli (detail vide ou technique).
    'mobile-money-account-wrong-network': _Entry(
      title: (l) => l.errorMobileMoneyAccountWrongNetworkTitle,
      message: (l) => l.errorMobileMoneyAccountWrongNetworkMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-account-exists': _Entry(
      title: (l) => l.errorMobileMoneyAccountExistsTitle,
      message: (l) => l.errorMobileMoneyAccountExistsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-account-not-found': _Entry(
      title: (l) => l.errorMobileMoneyAccountNotFoundTitle,
      message: (l) => l.errorMobileMoneyAccountNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-account-required': _Entry(
      title: (l) => l.errorMobileMoneyAccountRequiredTitle,
      message: (l) => l.errorMobileMoneyAccountRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-currency-mismatch': _Entry(
      title: (l) => l.errorMobileMoneyCurrencyMismatchTitle,
      message: (l) => l.errorMobileMoneyCurrencyMismatchMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-not-available': _Entry(
      title: (l) => l.errorMobileMoneyNotAvailableTitle,
      message: (l) => l.errorMobileMoneyNotAvailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-payer-unsupported': _Entry(
      title: (l) => l.errorMobileMoneyPayerUnsupportedTitle,
      message: (l) => l.errorMobileMoneyPayerUnsupportedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // 422 renvoyée quand le numéro payeur, une fois normalisé côté client
    // (normalizePayerPhone), reste invalide pour tout opérateur mobile
    // money (aucun réseau ne le reconnaît).
    'mobile-money-invalid-phone': _Entry(
      title: (l) => l.errorMobileMoneyInvalidPhoneTitle,
      message: (l) => l.errorMobileMoneyInvalidPhoneMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-deposit-rejected': _Entry(
      title: (l) => l.errorMobileMoneyDepositRejectedTitle,
      message: (l) => l.errorMobileMoneyDepositRejectedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'mobile-money-payment-expired': _Entry(
      title: (l) => l.errorMobileMoneyPaymentExpiredTitle,
      message: (l) => l.errorMobileMoneyPaymentExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // 409 : le paiement a déjà quitté l'état PENDING (confirmé, expiré ou
    // refusé) au moment où le client agit dessus, ex. régénération de lien
    // (MobileMoneyBidPaymentService) — rien à corriger côté utilisateur,
    // un simple constat, comme `bid-already-paid`/`payment-already-completed`
    // plus bas.
    'mobile-money-payment-not-pending': _Entry(
      title: (l) => l.errorMobileMoneyPaymentNotPendingTitle,
      message: (l) => l.errorMobileMoneyPaymentNotPendingMessage,
      severity: ErrorSeverity.info,
      icon: Icons.info_outline_rounded,
    ),
    // 409 : un dépôt pawaPay est déjà en cours pour ce bid
    // (PawapayOperationService), aligné sur `active-transactions` plus bas
    // (même sévérité et icône : une opération en cours empêche l'action).
    'mobile-money-operation-in-progress': _Entry(
      title: (l) => l.errorMobileMoneyOperationInProgressTitle,
      message: (l) => l.errorMobileMoneyOperationInProgressMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.pending_rounded,
    ),
    // 502 : pawaPay ne répond pas (PawapayErrors), aligné sur les autres
    // services externes indisponibles plus bas (`SERVER_ERROR`,
    // `email-service-error`, `firebase-error` : sévérité error).
    'mobile-money-provider-unavailable': _Entry(
      title: (l) => l.errorMobileMoneyProviderUnavailableTitle,
      message: (l) => l.errorMobileMoneyProviderUnavailableMessage,
      severity: ErrorSeverity.error,
      icon: Icons.cloud_off_rounded,
    ),
    'invalid-payment-method': _Entry(
      title: (l) => l.errorInvalidPaymentMethodTitle,
      message: (l) => l.errorInvalidPaymentMethodMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),

    // ─── Budget d'une demande hors du plafond de sa devise ──────────────
    // Le serveur borne le budget dans la devise de la demande (560 € mis à
    // l'échelle). Le formulaire l'empêche déjà ; l'entrée couvre un client
    // pas à jour ou une devise dont le taux a bougé, sans « Erreur réseau ».
    'request/budget-out-of-bounds': _Entry(
      title: (l) => l.errorRequestBudgetOutOfBoundsTitle,
      message: (l) => l.errorRequestBudgetOutOfBoundsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    ),
    // ─── Course à la commission (accord en espèces) ──────────────────
    // Sans ces deux entrées, le voyageur qui perd la course lit « Action
    // impossible, l'état actuel ne permet pas cette action », soit exactement
    // le message technique que la règle métier proscrit : il doit comprendre
    // qu'un autre voyageur a réglé avant lui.
    'request/already-accepted': _Entry(
      title: (l) => l.errorRequestAlreadyAcceptedTitle,
      message: (l) => l.errorRequestAlreadyAcceptedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'trip/no-parcel-departed': _Entry(
      title: (l) => l.errorTripNoParcelDepartedTitle,
      message: (l) => l.errorTripNoParcelDepartedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    // Billets d'avion en affiliation (com.yadony.api.flights).
    'flights-unavailable': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsUnavailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-provider-error': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsProviderMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-same-airport': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsInvalidQueryMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-date-past': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsInvalidQueryMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-return-before-departure': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsInvalidQueryMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-invalid-date': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsInvalidQueryMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-invalid-code': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsInvalidQueryMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'flights-period-too-long': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsPeriodMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'flights-invalid-period': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsPeriodMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'flight-alert-duplicate': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightAlertDuplicateMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.notifications_active_outlined,
    ),
    'flight-alert-limit-reached': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightAlertLimitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.notifications_off_outlined,
    ),
    'flights-account-required': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsAccountRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_outline_rounded,
    ),
    'flights-launch-failed': _Entry(
      title: (l) => l.errorFlightsTitle,
      message: (l) => l.errorFlightsLaunchMessage,
      severity: ErrorSeverity.error,
      icon: Icons.open_in_new_rounded,
    ),
    'depart-required': _Entry(
      title: (l) => l.errorDepartRequiredTitle,
      message: (l) => l.errorDepartRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.qr_code_scanner_rounded,
    ),
    'parcel-refusal-locked': _Entry(
      title: (l) => l.errorParcelRefusalLockedTitle,
      message: (l) => l.errorParcelRefusalLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_takeoff_rounded,
    ),
    // ─── Modification d'un colis accepté (`BidAmendmentService`) ────────
    'amendment-disabled': _Entry(
      title: (l) => l.errorAmendmentDisabledTitle,
      message: (l) => l.errorAmendmentDisabledMessage,
      severity: ErrorSeverity.info,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-not-eligible': _Entry(
      title: (l) => l.errorAmendmentNotEligibleTitle,
      message: (l) => l.errorAmendmentNotEligibleMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-already-open': _Entry(
      title: (l) => l.errorAmendmentAlreadyOpenTitle,
      message: (l) => l.errorAmendmentAlreadyOpenMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-limit-reached': _Entry(
      title: (l) => l.errorAmendmentLimitReachedTitle,
      message: (l) => l.errorAmendmentLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-rail-unavailable': _Entry(
      title: (l) => l.errorAmendmentRailUnavailableTitle,
      message: (l) => l.errorAmendmentRailUnavailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-amount-out-of-range': _Entry(
      title: (l) => l.errorAmendmentAmountOutOfRangeTitle,
      message: (l) => l.errorAmendmentAmountOutOfRangeMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-capacity-unavailable': _Entry(
      title: (l) => l.errorAmendmentCapacityUnavailableTitle,
      message: (l) => l.errorAmendmentCapacityUnavailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-empty': _Entry(
      title: (l) => l.errorAmendmentEmptyTitle,
      message: (l) => l.errorAmendmentEmptyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-item-unknown': _Entry(
      title: (l) => l.errorAmendmentItemUnknownTitle,
      message: (l) => l.errorAmendmentItemUnknownMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-expired': _Entry(
      title: (l) => l.errorAmendmentExpiredTitle,
      message: (l) => l.errorAmendmentExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-payment-in-progress': _Entry(
      title: (l) => l.errorAmendmentPaymentInProgressTitle,
      message: (l) => l.errorAmendmentPaymentInProgressMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-capture-failed': _Entry(
      title: (l) => l.errorAmendmentCaptureFailedTitle,
      message: (l) => l.errorAmendmentCaptureFailedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-commission-unfunded': _Entry(
      title: (l) => l.errorAmendmentCommissionUnfundedTitle,
      message: (l) => l.errorAmendmentCommissionUnfundedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'amendment-not-found': _Entry(
      title: (l) => l.errorAmendmentNotFoundTitle,
      message: (l) => l.errorAmendmentNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    // ─── Supplément de prix à la remise (`BidSupplementService`) ────────
    'supplement-disabled': _Entry(
      title: (l) => l.errorSupplementDisabledTitle,
      message: (l) => l.errorSupplementDisabledMessage,
      severity: ErrorSeverity.info,
      icon: Icons.info_outline_rounded,
    ),
    'supplement-rail-unsupported': _Entry(
      title: (l) => l.errorSupplementRailUnsupportedTitle,
      message: (l) => l.errorSupplementRailUnsupportedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.payments_outlined,
    ),
    // Message avec les bornes `min`/`max`/`currency` du ProblemDetail quand
    // elles sont lisibles (`_supplementAmountOutOfRangeMessage`).
    'supplement-amount-out-of-range': _Entry(
      title: (l) => l.errorSupplementAmountOutOfRangeTitle,
      message: (l) => l.errorSupplementAmountOutOfRangeMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    ),
    'supplement-limit-reached': _Entry(
      title: (l) => l.errorSupplementLimitReachedTitle,
      message: (l) => l.errorSupplementLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'supplement-locked': _Entry(
      title: (l) => l.errorSupplementLockedTitle,
      message: (l) => l.errorSupplementLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_takeoff_rounded,
    ),
    'supplement-already-active': _Entry(
      title: (l) => l.errorSupplementAlreadyActiveTitle,
      message: (l) => l.errorSupplementAlreadyActiveMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_top_rounded,
    ),
    'supplement-not-pending': _Entry(
      title: (l) => l.errorSupplementNotPendingTitle,
      message: (l) => l.errorSupplementNotPendingMessage,
      severity: ErrorSeverity.info,
      icon: Icons.task_alt_rounded,
    ),
    'supplement-expired': _Entry(
      title: (l) => l.errorSupplementExpiredTitle,
      message: (l) => l.errorSupplementExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_outlined,
    ),
    'supplement-not-found': _Entry(
      title: (l) => l.errorSupplementNotFoundTitle,
      message: (l) => l.errorSupplementNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.search_off_rounded,
    ),
    // Paiement par carte du supplément (`BidSupplementCardRail`).
    'supplement-payment-processing': _Entry(
      title: (l) => l.errorSupplementPaymentProcessingTitle,
      message: (l) => l.errorSupplementPaymentProcessingMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_top_rounded,
    ),
    'supplement-payment-creation-failed': _Entry(
      title: (l) => l.errorSupplementPaymentCreationFailedTitle,
      message: (l) => l.errorSupplementPaymentCreationFailedMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.credit_card_off_rounded,
    ),
    // Commission du supplément d'un colis payé en espèces, prélevée au
    // voyageur à la demande (`BidSupplementCashRail`, PR A4).
    'supplement-commission-unfunded': _Entry(
      title: (l) => l.errorSupplementCommissionUnfundedTitle,
      message: (l) => l.errorSupplementCommissionUnfundedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_wallet_outlined,
    ),
    // Avertissement (snackbar), pas une boîte de dialogue : la feuille de
    // demande se referme juste après l'avoir montré.
    'supplement-commission-card-declined': _Entry(
      title: (l) => l.errorSupplementCommissionCardDeclinedTitle,
      message: (l) => l.errorSupplementCommissionCardDeclinedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.credit_card_off_rounded,
    ),
    'supplement-commission-charge-failed': _Entry(
      title: (l) => l.errorSupplementCommissionChargeFailedTitle,
      message: (l) => l.errorSupplementCommissionChargeFailedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.credit_card_off_rounded,
    ),
    'commission-method-missing': _Entry(
      title: (l) => l.errorCommissionMethodMissingTitle,
      message: (l) => l.errorCommissionMethodMissingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.add_card_rounded,
    ),
    'funding-currency-invalid': _Entry(
      title: (l) => l.errorFundingCurrencyInvalidTitle,
      message: (l) => l.errorFundingCurrencyInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.currency_exchange_rounded,
    ),
    'payment-busy': _Entry(
      title: (l) => l.errorPaymentBusyTitle,
      message: (l) => l.errorPaymentBusyMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_top_rounded,
    ),
    'stripe-unavailable': _Entry(
      title: (l) => l.errorStripeUnavailableTitle,
      message: (l) => l.errorStripeUnavailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.cloud_off_rounded,
    ),
    'invalid-photo-url': _Entry(
      title: (l) => l.errorInvalidPhotoUrlTitle,
      message: (l) => l.errorInvalidPhotoUrlMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.no_photography_outlined,
    ),
    // Scan DEPART refusé tant qu'un supplément attend l'expéditeur. La file
    // hors ligne garde l'étape et la renvoie plus tard (`handoverRetryLaterCodes`).
    'handover-supplement-pending': _Entry(
      title: (l) => l.errorHandoverSupplementPendingTitle,
      message: (l) => l.errorHandoverSupplementPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    // Scan DEPART refusé tant qu'une modification attend le voyageur (même
    // traitement que le supplément : `handoverRetryLaterCodes`).
    'handover-amendment-pending': _Entry(
      title: (l) => l.errorHandoverAmendmentPendingTitle,
      message: (l) => l.errorHandoverAmendmentPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    // Scan DEPART refusé tant que la déclaration d'absence de l'expéditeur
    // est contestée ou confirmée : l'équipe tranche, rien à attendre de
    // l'expéditeur (d'où le marteau, pas le sablier). Une déclaration encore
    // en attente, elle, est levée par le scan. La file hors ligne garde
    // l'étape et la renvoie plus tard (`handoverRetryLaterCodes`).
    'handover-sender-noshow-pending': _Entry(
      title: (l) => l.errorHandoverSenderNoShowPendingTitle,
      message: (l) => l.errorHandoverSenderNoShowPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.gavel_rounded,
    ),
    // Contestation d'une déclaration d'absence déjà levée (scan de départ)
    // ou tranchée par l'équipe : la fiche du colis est relue
    // (`BidDetailScreen`).
    'noshow-already-decided': _Entry(
      title: (l) => l.errorNoShowAlreadyDecidedTitle,
      message: (l) => l.errorNoShowAlreadyDecidedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.task_alt_rounded,
    ),
    // Signalement d'absence à la remise (`report-noshow`,
    // `report-traveler-noshow`) et sa contestation (`contest-noshow`) : refus
    // métier qui répondaient 500 avant yadony-back #811. Chacun relit la fiche
    // du colis (`CancellationError.noShowOutOfDate`). Le colis qui n'est plus
    // `ACCEPTED` répond `bid-not-accepted`, déjà au catalogue.
    'noshow-already-reported': _Entry(
      title: (l) => l.errorNoShowAlreadyReportedTitle,
      message: (l) => l.errorNoShowAlreadyReportedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.task_alt_rounded,
    ),
    'noshow-too-early': _Entry(
      title: (l) => l.errorNoShowTooEarlyTitle,
      message: (l) => l.errorNoShowTooEarlyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),
    'noshow-contestation-closed': _Entry(
      title: (l) => l.errorNoShowContestationClosedTitle,
      message: (l) => l.errorNoShowContestationClosedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_outlined,
    ),
    'already-bid': _Entry(
      title: (l) => l.errorAlreadyBidTitle,
      message: (l) => l.errorAlreadyBidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    // FLUTTER-F9 : le voyageur tente de retirer une offre que l'expéditeur a
    // acceptée et paie, ou d'annuler ou supprimer le trajet qui la porte (back :
    // NegotiationService#cancelNegotiation, AnnouncementService#deleteAnnouncement,
    // CancellationService#cancelTrip).
    'offer-accepted-awaiting-payment': _Entry(
      title: (l) => l.errorOfferAcceptedAwaitingPaymentTitle,
      message: (l) => l.errorOfferAcceptedAwaitingPaymentMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_top_rounded,
    ),
    // FLUTTER-F9 : l'expéditeur paie une offre qui n'attend plus de paiement
    // (retirée, expirée). `request/not-yet-accepted` est la même situation vue
    // depuis l'étape « compléter les détails » qui précède le paiement.
    'thread/not-awaiting-payment': _Entry(
      title: (l) => l.errorOfferNoLongerPayableTitle,
      message: (l) => l.errorOfferNoLongerPayableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.undo_rounded,
    ),
    'request/not-yet-accepted': _Entry(
      title: (l) => l.errorOfferNoLongerPayableTitle,
      message: (l) => l.errorOfferNoLongerPayableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.undo_rounded,
    ),
    'thread/not-awaiting-commission': _Entry(
      title: (l) => l.errorThreadNotAwaitingCommissionTitle,
      message: (l) => l.errorThreadNotAwaitingCommissionMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // ─── Auth / accès ────────────────────────────────────────────────
    'unauthorized': _Entry(
      title: (l) => l.errorUnauthorizedTitle,
      message: (l) => l.errorUnauthorizedMessage,
      severity: ErrorSeverity.error,
      icon: Icons.lock_outline,
    ),
    'reauth-required': _Entry(
      title: (l) => l.errorReauthRequiredTitle,
      message: (l) => l.errorReauthRequiredMessage,
      severity: ErrorSeverity.error,
      icon: Icons.lock_reset_rounded,
    ),
    'forbidden': _Entry(
      title: (l) => l.errorForbiddenTitle,
      message: (l) => l.errorForbiddenMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'access-denied': _Entry(
      title: (l) => l.errorAccessDeniedTitle,
      message: (l) => l.errorAccessDeniedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.do_not_disturb_alt_rounded,
    ),
    'account-banned': _Entry(
      title: (l) => l.errorAccountBannedTitle,
      message: (l) => l.errorAccountBannedMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.gpp_bad_rounded,
    ),
    // 403 de `POST /auth/register` : la ligne supprimée de ce compte Firebase
    // est un compte finalisé (rôles conservés) ou banni, jamais réactivable
    // par une simple inscription (`AuthService.register`).
    'account-reactivation-denied': _Entry(
      title: (l) => l.errorAccountReactivationDeniedTitle,
      message: (l) => l.errorAccountReactivationDeniedMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.gpp_bad_rounded,
    ),
    // Émis par `_AuthInterceptor.onRequest` (api_client.dart) quand
    // `FirebaseAuth.currentUser.getIdToken()` échoue : sans entrée dédiée,
    // le code retombait sur le type `UnauthorizedException` générique
    // (`unauthorized`), qui pousse à se reconnecter alors que la session
    // Firebase est valide — seul le rafraîchissement du jeton a échoué.
    'auth-token-unavailable': _Entry(
      title: (l) => l.errorAuthTokenUnavailableTitle,
      message: (l) => l.errorAuthTokenUnavailableMessage,
      severity: ErrorSeverity.error,
      icon: Icons.lock_outline_rounded,
    ),

    // ─── Connexion : repli générique d'AuthBloc._friendlyError ─────────
    // Les huit entrées `firebase-*` qui vivaient ici référençaient une méthode
    // disparue (`_friendlyFirebaseError`) : plus aucun émetteur, retirées. Le
    // parcours téléphone passe par le back (`phone-otp-*` ci-dessous).
    'auth-generic-error': _Entry(
      title: (l) => l.errorAuthGenericErrorTitle,
      message: (l) => l.errorAuthGenericErrorMessage,
      severity: ErrorSeverity.error,
      icon: Icons.error_outline_rounded,
    ),

    // Codes émis par le backend (POST /auth/sms-otp/*), préfixés `phone-otp-`
    // pour ne jamais collisionner avec les codes homonymes de l'email OTP
    // (`otp-invalid`/`otp-expired` plus bas) ni ceux de confirmation de
    // livraison — un OTP téléphone expiré ne doit pas afficher un texte pensé
    // pour un autre canal.
    'phone-otp-invalid': _Entry(
      title: (l) => l.errorPhoneOtpInvalidTitle,
      message: (l) => l.errorPhoneOtpInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.password_rounded,
    ),
    'phone-otp-expired': _Entry(
      title: (l) => l.errorPhoneOtpExpiredTitle,
      message: (l) => l.errorPhoneOtpExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_rounded,
    ),
    'phone-otp-attempts-exceeded': _Entry(
      title: (l) => l.errorPhoneOtpAttemptsExceededTitle,
      message: (l) => l.errorPhoneOtpAttemptsExceededMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    'phone-otp-rate-limit': _Entry(
      title: (l) => l.errorPhoneOtpRateLimitTitle,
      message: (l) => l.errorPhoneOtpRateLimitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    'phone-already-set': _Entry(
      title: (l) => l.errorPhoneAlreadySetTitle,
      message: (l) => l.errorPhoneAlreadySetMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'phone-already-exists': _Entry(
      title: (l) => l.errorPhoneAlreadyExistsTitle,
      message: (l) => l.errorPhoneAlreadyExistsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    // Le numéro appartient à un compte dont la suppression est programmée :
    // se connecter avec ce numéro annule la suppression (409 du back,
    // YADONY-FLUTTER-PROD-Y).
    'phone-pending-deletion': _Entry(
      title: (l) => l.errorPhonePendingDeletionTitle,
      message: (l) => l.errorPhonePendingDeletionMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    // 503 du back quand le code SMS ne peut pas partir : SMS coupés, numéro
    // réservé aux inscrits, ou indicatif bloqué depuis l'admin (les SMS
    // n'arrivent pas dans ce pays). Le `detail` traduit côté back nomme le
    // pays et oriente vers l'e-mail, Google ou Apple, d'où sa place dans
    // `_serverDetailCodes` ; ce texte ne sert qu'en repli.
    // 409 du back à l'enregistrement d'un numéro sans SMS : le pays n'est pas
    // dans la liste des pays bloqués, donc le code SMS reste la seule voie.
    // Message dédié : l'inverse du refus SMS (ici le SMS fonctionne).
    'phone-declare-not-allowed': _Entry(
      title: (l) => l.errorPhoneDeclareNotAllowedTitle,
      message: (l) => l.errorPhoneDeclareNotAllowedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'sms-otp-disabled': _Entry(
      title: (l) => l.errorSmsOtpDisabledTitle,
      message: (l) => l.errorSmsOtpDisabledMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),

    // Le transporteur SMS (Twilio 21211/21614) refuse le numéro lui-même : le
    // back répond désormais 422 au lieu d'un « code envoyé » qui n'arrivait
    // jamais (Sentry YADONY-BACK-STAGING-2, +225 à neuf chiffres).
    'invalid-phone-number': _Entry(
      title: (l) => l.errorInvalidPhoneNumberTitle,
      message: (l) => l.errorInvalidPhoneNumberMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),

    // ─── Annonces / trajets ──────────────────────────────────────────
    // Acceptation d'une demande espèces (accept-with-commission, 409) : les
    // kilos libres du trajet ne couvrent plus le colis, ou le trajet est
    // fermé. Refus définitifs : le bouton « Accepter » est désactivé
    // (BidAcceptanceBloc.definitiveRefusalCodes).
    'capacity-insufficient': _Entry(
      title: (l) => l.errorCapacityInsufficientTitle,
      message: (l) => l.errorCapacityInsufficientMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.luggage_outlined,
    ),
    // Le voyageur augmente la capacité de son trajet pour accepter une demande
    // plus lourde que les kilos restants (POST /announcements/{id}/capacity).
    'capacity-not-increased': _Entry(
      title: (l) => l.errorCapacityNotIncreasedTitle,
      message: (l) => l.errorCapacityNotIncreasedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.luggage_outlined,
    ),
    'capacity-not-increasable': _Entry(
      title: (l) => l.errorCapacityNotIncreasableTitle,
      message: (l) => l.errorCapacityNotIncreasableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.luggage_outlined,
    ),
    'trip-capacity-too-high': _Entry(
      title: (l) => l.errorTripCapacityTooHighTitle,
      message: (l) => l.errorTripCapacityTooHighMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.luggage_outlined,
    ),
    'announcement-not-accepting': _Entry(
      title: (l) => l.errorAnnouncementNotAcceptingTitle,
      message: (l) => l.errorAnnouncementNotAcceptingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    // Paiement d'une négociation dont le trajet est terminé ou annulé
    // (initiate-payment / accept, 422).
    'announcement/not-active': _Entry(
      title: (l) => l.errorAnnouncementNotActiveTitle,
      message: (l) => l.errorAnnouncementNotActiveMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    // Paiement carte refusé : le voyageur n'a pas fini son compte de
    // versement Stripe (initiate-payment, 422).
    'traveler-not-eligible': _Entry(
      title: (l) => l.errorTravelerNotEligibleTitle,
      message: (l) => l.errorTravelerNotEligibleMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_outlined,
    ),
    'announcement-not-found': _Entry(
      title: (l) => l.errorAnnouncementNotFoundTitle,
      message: (l) => l.errorAnnouncementNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.search_off_rounded,
    ),
    // Le voyageur tente de modifier un trajet (dates, capacité, prix…) sur
    // lequel des colis sont déjà acceptés (announcement_bloc.dart, 409).
    'announcement-update-blocked': _Entry(
      title: (l) => l.errorAnnouncementUpdateBlockedTitle,
      message: (l) => l.errorAnnouncementUpdateBlockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'currency-mismatch': _Entry(
      title: (l) => l.errorCurrencyMismatchTitle,
      message: (l) => l.errorCurrencyMismatchMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.currency_exchange_rounded,
    ),
    // ─── Pays (la devise en est dérivée côté serveur) ────────────────
    // Sans ces trois entrées, un voyageur qui a passé l'étape pays (ce que le
    // parcours autorise) lit un message générique au moment de créer son
    // compte de paiement, sans aucun moyen de deviner quoi corriger.
    'country-required': _Entry(
      title: (l) => l.errorCountryRequiredTitle,
      message: (l) => l.errorCountryRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.public_rounded,
    ),
    'country-locked': _Entry(
      title: (l) => l.errorCountryLockedTitle,
      message: (l) => l.errorCountryLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    // Serveur antérieur à FLUTTER-8F : la devise active restait verrouillée
    // tant qu'un portefeuille n'était pas vide.
    'currency-locked': _Entry(
      title: (l) => l.errorCurrencyLockedTitle,
      message: (l) => l.errorCurrencyLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    // Modification d'un trajet : une demande ou une négociation porte sur ces
    // villes, l'expéditeur paierait un trajet qui ne va plus où il l'a demandé.
    'trip-cities-locked': _Entry(
      title: (l) => l.errorTripCitiesLockedTitle,
      message: (l) => l.errorTripCitiesLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    // Modification d'un trajet (FLUTTER-KV, yadony-back #515) : une demande
    // ou une offre est arrivée, la devise ne peut plus changer. Le bloc
    // renomme le `currency-locked` du serveur, partagé avec le portefeuille.
    'announcement/currency-locked': _Entry(
      title: (l) => l.errorTripCurrencyLockedTitle,
      message: (l) => l.errorTripCurrencyLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    'currency-unsupported': _Entry(
      title: (l) => l.errorCurrencyUnsupportedTitle,
      message: (l) => l.errorCurrencyUnsupportedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.currency_exchange_rounded,
    ),
    'country-unsupported': _Entry(
      title: (l) => l.errorCountryUnsupportedTitle,
      message: (l) => l.errorCountryUnsupportedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.public_off_rounded,
    ),
    'deletion-impossible': _Entry(
      title: (l) => l.errorDeletionImpossibleTitle,
      message: (l) => l.errorDeletionImpossibleMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.event_busy_rounded,
    ),
    // 409 de l'annulation d'un trajet qui porte un colis engagé (ACCEPTED,
    // HANDED_OVER, IN_TRANSIT, ARRIVED) : il faut annuler les colis d'abord.
    // Texte fixe du catalogue, traduit FR/EN avec l'app.
    'trip-has-parcels': _Entry(
      title: (l) => l.errorTripHasParcelsTitle,
      message: (l) => l.errorTripHasParcelsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    // 409 de l'annulation d'un colis dont le dépôt est payé sans remboursement
    // possible : le motif exact vient du back (`_serverDetailCodes`), le texte
    // fixe ne sert qu'en repli, sans règle de remboursement inventée.
    'deposit-paid-no-refund': _Entry(
      title: (l) => l.errorDepositPaidNoRefundTitle,
      message: (l) => l.errorDepositPaidNoRefundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    // Suppression de compte bloquée par un escrow actif (RequestDeletion /
    // ConfirmImmediateDeletion, account_deletion_bloc.dart) : cette entrée
    // n'atteint l'utilisateur que si `AccountDeletionError` parvient jusqu'à
    // `ErrorPresenter` (listener générique de profile_screen.dart) — les deux
    // sheets de suppression interceptent `isEscrowBlocked` avant et affichent
    // leur propre texte (`EscrowBlockDialog`, `deletionEscrowBlocked*`).
    'escrow-blocked': _Entry(
      title: (l) => l.errorEscrowBlockedTitle,
      message: (l) => l.errorEscrowBlockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_clock_rounded,
    ),
    'pro-limit-reached': _Entry(
      title: (l) => l.errorProLimitReachedTitle,
      message: (l) => l.errorProLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.workspace_premium_outlined,
    ),
    // Prix au kilo hors des bornes de la devise (FLUTTER-GK) : plancher de
    // 1 €/kg et plafond de 500 €/kg convertis. Trajet simple, étape (avec
    // `legIndex`), modification, récurrence (`price-out-of-bounds`) et modèle
    // (`trip-template/price-out-of-bounds`). Les formulaires bornent déjà la
    // saisie : ce message ne sort que si l'écran et le serveur divergent.
    'price-out-of-bounds': _Entry(
      title: (l) => l.errorPriceOutOfBoundsTitle,
      message: (l) => l.errorPriceOutOfBoundsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.price_change_outlined,
    ),
    'trip-template/price-out-of-bounds': _Entry(
      title: (l) => l.errorPriceOutOfBoundsTitle,
      message: (l) => l.errorPriceOutOfBoundsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.price_change_outlined,
    ),
    // Voyage à plusieurs étapes (FLUTTER-4D), refus de POST /announcements/trips.
    'trip-leg-city-mismatch': _Entry(
      title: (l) => l.errorTripLegCityMismatchTitle,
      message: (l) => l.errorTripLegCityMismatchMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.alt_route_rounded,
    ),
    'trip-leg-date-before-previous': _Entry(
      title: (l) => l.errorTripLegDateTitle,
      message: (l) => l.errorTripLegDateMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_outlined,
    ),
    'trip-legs-count': _Entry(
      title: (l) => l.errorTripLegsCountTitle,
      message: (l) => l.errorTripLegsCountMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.alt_route_rounded,
    ),
    'trip-legs-draft-mismatch': _Entry(
      title: (l) => l.errorTripLegsDraftMismatchTitle,
      message: (l) => l.errorTripLegsDraftMismatchMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.drafts_outlined,
    ),
    'draft-limit-reached': _Entry(
      title: (l) => l.errorDraftLimitReachedTitle,
      message: (l) => l.errorDraftLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.drafts_outlined,
    ),
    'budget-below-commission-minimum': _Entry(
      title: (l) => l.errorBudgetBelowCommissionMinimumTitle,
      message: (l) => l.errorBudgetBelowCommissionMinimumMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.price_change_outlined,
    ),
    'not-a-draft': _Entry(
      title: (l) => l.errorNotADraftTitle,
      message: (l) => l.errorNotADraftMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.info_outline_rounded,
    ),
    'publishing-suspended': _Entry(
      title: (l) => l.errorPublishingSuspendedTitle,
      message: (l) => l.errorPublishingSuspendedMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.gpp_bad_rounded,
    ),
    'kyc-not-verified': _Entry(
      title: (l) => l.errorKycNotVerifiedTitle,
      message: (l) => l.errorKycNotVerifiedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    'traveler-status-required': _Entry(
      title: (l) => l.errorTravelerStatusRequiredTitle,
      message: (l) => l.errorTravelerStatusRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    'monthly-limit-reached': _Entry(
      title: (l) => l.errorMonthlyLimitReachedTitle,
      message: (l) => l.errorMonthlyLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'gp-pro-pending': _Entry(
      title: (l) => l.errorGpProPendingTitle,
      message: (l) => l.errorGpProPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    'traveler-status-invalid': _Entry(
      title: (l) => l.errorTravelerStatusInvalidTitle,
      message: (l) => l.errorTravelerStatusInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    'departure-date-passed': _Entry(
      title: (l) => l.errorDepartureDatePassedTitle,
      message: (l) => l.errorDepartureDatePassedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),

    // ─── Magasins, magasiniers et équipe d'une société ─────────────────
    'company-required': _Entry(
      title: (l) => l.errorCompanyRequiredTitle,
      message: (l) => l.errorCompanyRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.business_outlined,
    ),
    'store-limit-reached': _Entry(
      title: (l) => l.errorStoreLimitReachedTitle,
      message: (l) => l.errorStoreLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'store-in-use': _Entry(
      title: (l) => l.errorStoreInUseTitle,
      message: (l) => l.errorStoreInUseMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'store-hours-invalid': _Entry(
      title: (l) => l.errorStoreHoursInvalidTitle,
      message: (l) => l.errorStoreHoursInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),
    'store-phone-invalid': _Entry(
      title: (l) => l.errorStorePhoneInvalidTitle,
      message: (l) => l.errorStorePhoneInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_outlined,
    ),
    'store-timezone-invalid': _Entry(
      title: (l) => l.errorStoreTimezoneInvalidTitle,
      message: (l) => l.errorStoreTimezoneInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.public_rounded,
    ),
    'store-not-active': _Entry(
      title: (l) => l.errorStoreNotActiveTitle,
      message: (l) => l.errorStoreNotActiveMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'store-required-for-storekeeper': _Entry(
      title: (l) => l.errorStoreRequiredForStorekeeperTitle,
      message: (l) => l.errorStoreRequiredForStorekeeperMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'store-not-allowed-for-traveler': _Entry(
      title: (l) => l.errorStoreNotAllowedForTravelerTitle,
      message: (l) => l.errorStoreNotAllowedForTravelerMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'company-member-exists': _Entry(
      title: (l) => l.errorCompanyMemberExistsTitle,
      message: (l) => l.errorCompanyMemberExistsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.group_outlined,
    ),
    'company-member-self': _Entry(
      title: (l) => l.errorCompanyMemberSelfTitle,
      message: (l) => l.errorCompanyMemberSelfMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_outline_rounded,
    ),
    // Le back cite le délai ({0} jours) : le texte n'en dépend pas.
    'company-invitation-cooldown': _Entry(
      title: (l) => l.errorCompanyInvitationCooldownTitle,
      message: (l) => l.errorCompanyInvitationCooldownMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),
    'company-invitation-limit': _Entry(
      title: (l) => l.errorCompanyInvitationLimitTitle,
      message: (l) => l.errorCompanyInvitationLimitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.group_outlined,
    ),
    'company-member-state': _Entry(
      title: (l) => l.errorCompanyMemberStateTitle,
      message: (l) => l.errorCompanyMemberStateMessage,
      severity: ErrorSeverity.info,
      icon: Icons.group_outlined,
    ),
    'company-member-not-found': _Entry(
      title: (l) => l.errorCompanyMemberNotFoundTitle,
      message: (l) => l.errorCompanyMemberNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.group_off_outlined,
    ),
    'invite-link-invalid': _Entry(
      title: (l) => l.errorInviteLinkInvalidTitle,
      message: (l) => l.errorInviteLinkInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.link_off_rounded,
    ),
    'invite-link-limit-reached': _Entry(
      title: (l) => l.errorInviteLinkLimitReachedTitle,
      message: (l) => l.errorInviteLinkLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.link_rounded,
    ),
    'invite-self': _Entry(
      title: (l) => l.errorInviteSelfTitle,
      message: (l) => l.errorInviteSelfMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_outline_rounded,
    ),
    'kyc-required': _Entry(
      title: (l) => l.errorKycRequiredTitle,
      message: (l) => l.errorKycRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    'storekeeper-kyc-required': _Entry(
      title: (l) => l.errorStorekeeperKycRequiredTitle,
      message: (l) => l.errorStorekeeperKycRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    'wrong-store': _Entry(
      title: (l) => l.errorWrongStoreTitle,
      message: (l) => l.errorWrongStoreMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'recipient-not-notifiable': _Entry(
      title: (l) => l.errorRecipientNotNotifiableTitle,
      message: (l) => l.errorRecipientNotNotifiableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.notifications_off_outlined,
    ),
    'store-selection-conflict': _Entry(
      title: (l) => l.errorStoreSelectionConflictTitle,
      message: (l) => l.errorStoreSelectionConflictMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'departure-store-locked': _Entry(
      title: (l) => l.errorDepartureStoreLockedTitle,
      message: (l) => l.errorDepartureStoreLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    'arrival-store-locked': _Entry(
      title: (l) => l.errorArrivalStoreLockedTitle,
      message: (l) => l.errorArrivalStoreLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    'stores-company-only': _Entry(
      title: (l) => l.errorStoresCompanyOnlyTitle,
      message: (l) => l.errorStoresCompanyOnlyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.business_outlined,
    ),
    // ─── Voyageur d'un trajet de société (« Voyageur du trajet ») ────────
    'not-a-company': _Entry(
      title: (l) => l.errorCompanyRequiredTitle,
      message: (l) => l.errorCompanyRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.business_outlined,
    ),
    'trip-already-started': _Entry(
      title: (l) => l.errorTripAlreadyStartedTitle,
      message: (l) => l.errorTripAlreadyStartedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_takeoff_rounded,
    ),
    'carrier-locked-parcel-remitted': _Entry(
      title: (l) => l.errorCarrierLockedTitle,
      message: (l) => l.errorCarrierLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    'carrier-not-member': _Entry(
      title: (l) => l.errorCarrierNotMemberTitle,
      message: (l) => l.errorCarrierNotMemberMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.group_off_outlined,
    ),
    'carrier-kyc-required': _Entry(
      title: (l) => l.errorCarrierKycRequiredTitle,
      message: (l) => l.errorCarrierKycRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    // Le back dit la limite et la semaine (texte traduit) : voir
    // `_serverDetailCodes`. Le texte ci-dessous ne sert qu'en repli, neutre :
    // le code vaut aussi pour le plafond d'un voyageur ordinaire.
    'weekly-limit-reached': _Entry(
      title: (l) => l.errorWeeklyLimitReachedTitle,
      message: (l) => l.errorWeeklyLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'no-arrival-store': _Entry(
      title: (l) => l.errorNoArrivalStoreTitle,
      message: (l) => l.errorNoArrivalStoreMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.storefront_outlined,
    ),
    'parcel-issue-forbidden': _Entry(
      title: (l) => l.errorParcelIssueForbiddenTitle,
      message: (l) => l.errorParcelIssueForbiddenMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.report_problem_outlined,
    ),
    'parcel-issue-not-available': _Entry(
      title: (l) => l.errorParcelIssueNotAvailableTitle,
      message: (l) => l.errorParcelIssueNotAvailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.report_problem_outlined,
    ),
    'parcel-issue-reason-invalid': _Entry(
      title: (l) => l.errorParcelIssueReasonInvalidTitle,
      message: (l) => l.errorParcelIssueReasonInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.report_problem_outlined,
    ),

    // ─── Colis / Bids ────────────────────────────────────────────────
    'bid-not-found': _Entry(
      title: (l) => l.errorBidNotFoundTitle,
      message: (l) => l.errorBidNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.search_off_rounded,
    ),
    // Le voyageur n'accepte que les profils vérifiés : c'est son choix, pas un
    // blocage de Yadony. Le message oriente vers la vérification d'identité, qui
    // est la seule issue pour cet expéditeur.
    'contact-kyc-required': _Entry(
      title: (l) => l.errorContactKycRequiredTitle,
      message: (l) => l.errorContactKycRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    // 422 : proposition de prix sous le « Prix minimum par kg » du voyageur.
    // Le message cite le minimum (brut, devise du trajet) que le back pose en
    // propriétés du ProblemDetail (`minPricePerKg`, `currency`) : voir
    // `_bidBelowMinPriceMessage`. Ce texte-ci n'est que le repli.
    'bid-below-min-price': _Entry(
      title: (l) => l.errorBidBelowMinPriceTitle,
      message: (l) => l.errorBidBelowMinPriceFallbackMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.price_change_outlined,
    ),
    // ─── Appels audio (POST /conversations/{id}/calls) ────────────────
    'call-already-in-progress': _Entry(
      title: (l) => l.errorCallInProgressTitle,
      message: (l) => l.errorCallInProgressMessage,
      severity: ErrorSeverity.info,
      icon: Icons.phone_in_talk_rounded,
    ),
    'call-out-of-window': _Entry(
      title: (l) => l.errorCallOutOfWindowTitle,
      message: (l) => l.errorCallOutOfWindowMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    // 403 : appelant à l'identité non vérifiée. L'app l'intercepte avant (feuille
    // de vérification) ; ce message n'est que le repli si le serveur tranche.
    'call-kyc-required': _Entry(
      title: (l) => l.errorCallKycRequiredTitle,
      message: (l) => l.errorCallKycRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.badge_outlined,
    ),
    'call-blocked': _Entry(
      title: (l) => l.errorCallBlockedTitle,
      message: (l) => l.errorCallBlockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'call-callee-unavailable': _Entry(
      title: (l) => l.errorCallCalleeUnavailableTitle,
      message: (l) => l.errorCallCalleeUnavailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'call-conversation-closed': _Entry(
      title: (l) => l.errorCallConversationClosedTitle,
      message: (l) => l.errorCallConversationClosedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    // GET /conversations/bid/{bidId} : l'autre partie a supprimé son compte
    // avant qu'un fil existe (yadony-back #690, YADONY-BACK-STAGING-1R).
    // 404 côté back : sans cette entrée, le générique « introuvable ».
    'conversation-counterpart-deleted': _Entry(
      title: (l) => l.errorConversationCounterpartDeletedTitle,
      message: (l) => l.errorConversationCounterpartDeletedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_off_outlined,
    ),
    'call-not-participant': _Entry(
      title: (l) => l.errorCallBlockedTitle,
      message: (l) => l.errorCallNotParticipantMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'call-provider-unavailable': _Entry(
      title: (l) => l.errorCallProviderUnavailableTitle,
      message: (l) => l.errorCallProviderUnavailableMessage,
      severity: ErrorSeverity.error,
      icon: Icons.cloud_off_rounded,
    ),
    'calls-disabled': _Entry(
      title: (l) => l.errorCallsDisabledTitle,
      message: (l) => l.errorCallsDisabledMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'bid-not-accepted': _Entry(
      title: (l) => l.errorBidNotAcceptedTitle,
      message: (l) => l.errorBidNotAcceptedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.pending_actions_rounded,
    ),
    // Déclarations de remise et de livraison (yadony-back #809). Une réponse
    // périmée (`declaration-not-open`, `declaration-list-stale`,
    // `declaration-not-found`, `parcel-already-delivered`) est rattrapée par
    // la fenêtre, qui relit la liste ; ces textes servent ailleurs (fiche du
    // colis, conversation).
    'declaration-not-open': _Entry(
      title: (l) => l.errorDeclarationNotOpenTitle,
      message: (l) => l.errorDeclarationNotOpenMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.refresh_rounded,
    ),
    'declaration-list-stale': _Entry(
      title: (l) => l.errorDeclarationListStaleTitle,
      message: (l) => l.errorDeclarationListStaleMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.refresh_rounded,
    ),
    'declaration-not-found': _Entry(
      title: (l) => l.errorDeclarationNotFoundTitle,
      message: (l) => l.errorDeclarationNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.search_off_rounded,
    ),
    'absence-report-open': _Entry(
      title: (l) => l.errorAbsenceReportOpenTitle,
      message: (l) => l.errorAbsenceReportOpenMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.pending_actions_rounded,
    ),
    'delivery-dispute-open': _Entry(
      title: (l) => l.errorDeliveryDisputeOpenTitle,
      message: (l) => l.errorDeliveryDisputeOpenMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.gavel_rounded,
    ),
    // 409 de « J'ai livré » quand l'équipe a déjà tranché un litige sur la
    // livraison de ce colis (yadony-back #811) : plus aucune déclaration,
    // la livraison passe par le code de retrait ou le support. La fiche du
    // colis montre « Contacter le support » avec ce message et remplace
    // « J'ai livré » par un bandeau (`ParcelDeclarationOffer.deliveryDecided`).
    'delivery-dispute-decided': _Entry(
      title: (l) => l.errorDeliveryDisputeDecidedTitle,
      message: (l) => l.errorDeliveryDisputeDecidedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.gavel_rounded,
    ),
    // 422 de « J'ai tout reçu » envoyé avec une liste vide (yadony-back
    // #811). La fenêtre n'envoie jamais de liste vide ; si cela arrive, elle
    // le traite comme une liste périmée (`kStaleDeclarationCodes`).
    'declaration-list-empty': _Entry(
      title: (l) => l.errorDeclarationListEmptyTitle,
      message: (l) => l.errorDeclarationListEmptyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.refresh_rounded,
    ),
    'bid-not-deliverable': _Entry(
      title: (l) => l.errorBidNotDeliverableTitle,
      message: (l) => l.errorBidNotDeliverableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    'parcel-already-delivered': _Entry(
      title: (l) => l.errorParcelAlreadyDeliveredTitle,
      message: (l) => l.errorParcelAlreadyDeliveredMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    // Code de l'app, jamais du back : la photo de la livraison n'est pas
    // partie, rien n'a été déclaré (`PendingConfirmationBloc`,
    // `ParcelDeclarationCubit`).
    'delivery-photo-failed': _Entry(
      title: (l) => l.errorDeliveryPhotoFailedTitle,
      message: (l) => l.errorDeliveryPhotoFailedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.no_photography_outlined,
    ),
    'invalid-declaration-action': _Entry(
      title: (l) => l.errorInvalidDeclarationActionTitle,
      message: (l) => l.errorInvalidDeclarationActionMessage,
      severity: ErrorSeverity.error,
      icon: Icons.error_outline_rounded,
    ),
    'bid-not-delivered': _Entry(
      title: (l) => l.errorBidNotDeliveredTitle,
      message: (l) => l.errorBidNotDeliveredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    'invalid-bid-status': _Entry(
      title: (l) => l.errorInvalidBidStatusTitle,
      message: (l) => l.errorInvalidBidStatusMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.error_outline_rounded,
    ),
    'use-confirm-delivery': _Entry(
      title: (l) => l.errorUseConfirmDeliveryTitle,
      message: (l) => l.errorUseConfirmDeliveryMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),

    // ─── Tracking / QR / codes ───────────────────────────────────────
    'qr-not-ready': _Entry(
      title: (l) => l.errorQrNotReadyTitle,
      message: (l) => l.errorQrNotReadyMessage,
      severity: ErrorSeverity.info,
      icon: Icons.qr_code_2_rounded,
    ),
    // Second scan DEPART sur un colis déjà remis : le back répond 409 au lieu
    // du 500 d'index unique (Sentry YADONY-BACK-STAGING-8). Rien à refaire.
    'depart-already-scanned': _Entry(
      title: (l) => l.errorDepartAlreadyScannedTitle,
      message: (l) => l.errorDepartAlreadyScannedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    'code-not-generated': _Entry(
      title: (l) => l.errorCodeNotGeneratedTitle,
      message: (l) => l.errorCodeNotGeneratedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.dialpad_rounded,
    ),
    'topup-code-not-found': _Entry(
      title: (l) => l.errorTopupCodeNotFoundTitle,
      message: (l) => l.errorTopupCodeNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.search_off_rounded,
    ),
    'topup-code-expired': _Entry(
      title: (l) => l.errorTopupCodeExpiredTitle,
      message: (l) => l.errorTopupCodeExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_rounded,
    ),
    'topup-code-exhausted': _Entry(
      title: (l) => l.errorTopupCodeExhaustedTitle,
      message: (l) => l.errorTopupCodeExhaustedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    'topup-code-already-redeemed': _Entry(
      title: (l) => l.errorTopupCodeAlreadyRedeemedTitle,
      message: (l) => l.errorTopupCodeAlreadyRedeemedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.check_circle_outline_rounded,
    ),
    'topup-code-revoked': _Entry(
      title: (l) => l.errorTopupCodeRevokedTitle,
      message: (l) => l.errorTopupCodeRevokedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'topup-code-too-many-attempts': _Entry(
      title: (l) => l.errorTopupCodeTooManyAttemptsTitle,
      message: (l) => l.errorTopupCodeTooManyAttemptsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_bottom_rounded,
    ),
    'wallet-refund-pending': _Entry(
      title: (l) => l.errorWalletRefundPendingTitle,
      message: (l) => l.errorWalletRefundPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    // Plafond d'une recharge par carte (WalletTopupOrchestrator, 1 000 € convertis).
    'wallet-topup-above-max': _Entry(
      title: (l) => l.errorWalletTopupAboveMaxTitle,
      message: (l) => l.errorWalletTopupAboveMaxMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.price_change_rounded,
    ),
    // Recharge par carte contestée auprès de la banque (WalletDisputeService) : devise gelée.
    'wallet-dispute-hold': _Entry(
      title: (l) => l.errorWalletDisputeHoldTitle,
      message: (l) => l.errorWalletDisputeHoldMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_clock_rounded,
    ),
    // Une recharge de cette devise a déjà été remboursée sur la carte en dehors de l'app :
    // le back gèle la devise jusqu'à ce que l'équipe régularise le solde.
    'wallet-external-refund-hold': _Entry(
      title: (l) => l.errorWalletExternalRefundHoldTitle,
      message: (l) => l.errorWalletExternalRefundHoldMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_clock_rounded,
    ),
    // Colis hors Yadony : le geste n'est plus permis (colis déjà avancé, par
    // exemple livré depuis un autre appareil). La liste est relue.
    'external-parcel-invalid-transition': _Entry(
      title: (l) => l.errorExternalParcelTransitionTitle,
      message: (l) => l.errorExternalParcelTransitionMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.sync_problem_rounded,
    ),
    // Colis hors Yadony, création (422 du back) : trajet qui ne peut pas en
    // recevoir (fermé, au volume ou dédié) et plafond de colis par trajet. Le
    // formulaire garde la saisie et affiche ces messages au-dessus du bouton.
    'external-parcel-trip-not-eligible': _Entry(
      title: (l) => l.errorExternalParcelNotEligibleTitle,
      message: (l) => l.errorExternalParcelNotEligibleMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'external-parcel-trip-limit': _Entry(
      title: (l) => l.errorExternalParcelLimitTitle,
      message: (l) => l.errorExternalParcelLimitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    // Colis achat en ligne (yadony-back, lot 1) : refus de création, accord de
    // réception, commandes, réception et carton arrivé seul. Textes fixes, le
    // `detail` du back n'est pas relayé.
    'shopping-air-only': _Entry(
      title: (l) => l.errorShoppingAirOnlyTitle,
      message: (l) => l.errorShoppingAirOnlyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_rounded,
    ),
    'shopping-store-trip-not-supported': _Entry(
      title: (l) => l.errorShoppingStoreTripTitle,
      message: (l) => l.errorShoppingStoreTripMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'shopping-too-heavy': _Entry(
      title: (l) => l.errorShoppingTooHeavyTitle,
      message: (l) => l.errorShoppingTooHeavyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.scale_rounded,
    ),
    'shopping-option-locked': _Entry(
      title: (l) => l.errorShoppingOptionLockedTitle,
      message: (l) => l.errorShoppingOptionLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_clock_rounded,
    ),
    'shopping-value-required': _Entry(
      title: (l) => l.errorShoppingValueRequiredTitle,
      message: (l) => l.errorShoppingValueRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.edit_note_rounded,
    ),
    'shopping-delivery-in-past': _Entry(
      title: (l) => l.errorShoppingDeliveryInPastTitle,
      message: (l) => l.errorShoppingDeliveryInPastMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'shopping-delivery-too-late': _Entry(
      title: (l) => l.errorShoppingDeliveryTooLateTitle,
      message: (l) => l.errorShoppingDeliveryTooLateMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'shopping-reception-consent-required': _Entry(
      title: (l) => l.errorShoppingConsentRequiredTitle,
      message: (l) => l.errorShoppingConsentRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.assignment_late_rounded,
    ),
    'shopping-consent-locked': _Entry(
      title: (l) => l.errorShoppingConsentLockedTitle,
      message: (l) => l.errorShoppingConsentLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    'shopping-reception-address-required': _Entry(
      title: (l) => l.errorShoppingAddressRequiredTitle,
      message: (l) => l.errorShoppingAddressRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.location_off_outlined,
    ),
    'shopping-pickup-address-not-found': _Entry(
      title: (l) => l.errorShoppingPickupAddressNotFoundTitle,
      message: (l) => l.errorShoppingPickupAddressNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.location_off_outlined,
    ),
    'shopping-invalid-phone': _Entry(
      title: (l) => l.errorShoppingInvalidPhoneTitle,
      message: (l) => l.errorShoppingInvalidPhoneMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.phone_disabled_rounded,
    ),
    'shopping-cart-proof-required': _Entry(
      title: (l) => l.errorShoppingCartProofRequiredTitle,
      message: (l) => l.errorShoppingCartProofRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.shopping_cart_outlined,
    ),
    'shopping-invalid-cart-url': _Entry(
      title: (l) => l.errorShoppingInvalidCartUrlTitle,
      message: (l) => l.errorShoppingInvalidCartUrlMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.link_off_rounded,
    ),
    'invalid-photo-key': _Entry(
      title: (l) => l.errorShoppingInvalidPhotoKeyTitle,
      message: (l) => l.errorShoppingInvalidPhotoKeyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.image_not_supported_outlined,
    ),
    'shopping-orders-locked': _Entry(
      title: (l) => l.errorShoppingOrdersLockedTitle,
      message: (l) => l.errorShoppingOrdersLockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    'shopping-too-many-orders': _Entry(
      title: (l) => l.errorShoppingTooManyOrdersTitle,
      message: (l) => l.errorShoppingTooManyOrdersMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    'shopping-invalid-tracking-url': _Entry(
      title: (l) => l.errorShoppingInvalidTrackingUrlTitle,
      message: (l) => l.errorShoppingInvalidTrackingUrlMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.link_off_rounded,
    ),
    'shopping-invalid-currency': _Entry(
      title: (l) => l.errorShoppingInvalidCurrencyTitle,
      message: (l) => l.errorShoppingInvalidCurrencyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.payments_outlined,
    ),
    'shopping-already-received': _Entry(
      title: (l) => l.errorShoppingAlreadyReceivedTitle,
      message: (l) => l.errorShoppingAlreadyReceivedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    'shopping-reception-not-allowed': _Entry(
      title: (l) => l.errorShoppingReceptionNotAllowedTitle,
      message: (l) => l.errorShoppingReceptionNotAllowedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'shopping-problem-reason-required': _Entry(
      title: (l) => l.errorShoppingProblemReasonRequiredTitle,
      message: (l) => l.errorShoppingProblemReasonRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.report_problem_outlined,
    ),
    'shopping-stray-not-allowed': _Entry(
      title: (l) => l.errorShoppingStrayNotAllowedTitle,
      message: (l) => l.errorShoppingStrayNotAllowedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'shopping-stray-already-declared': _Entry(
      title: (l) => l.errorShoppingStrayAlreadyDeclaredTitle,
      message: (l) => l.errorShoppingStrayAlreadyDeclaredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.check_circle_outline_rounded,
    ),
    'shopping-handover-by-reception-only': _Entry(
      title: (l) => l.errorShoppingHandoverByReceptionTitle,
      message: (l) => l.errorShoppingHandoverByReceptionMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.qr_code_scanner_rounded,
    ),
    'shopping-noshow-not-applicable': _Entry(
      title: (l) => l.errorShoppingNoShowNotApplicableTitle,
      message: (l) => l.errorShoppingNoShowNotApplicableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_off_outlined,
    ),
    'shopping-cancel-after-reception': _Entry(
      title: (l) => l.errorShoppingCancelAfterReceptionTitle,
      message: (l) => l.errorShoppingCancelAfterReceptionMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.cancel_outlined,
    ),
    'shopping-not-deferred': _Entry(
      title: (l) => l.errorShoppingNotDeferredTitle,
      message: (l) => l.errorShoppingNotDeferredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_available_outlined,
    ),
    'shopping-next-trip-client-choice': _Entry(
      title: (l) => l.errorShoppingNextTripClientChoiceTitle,
      message: (l) => l.errorShoppingNextTripClientChoiceMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_empty_outlined,
    ),
    'shopping-next-trip-problem': _Entry(
      title: (l) => l.errorShoppingNextTripProblemTitle,
      message: (l) => l.errorShoppingNextTripProblemMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.report_problem_outlined,
    ),
    'shopping-next-trip-not-possible': _Entry(
      title: (l) => l.errorShoppingNextTripNotPossibleTitle,
      message: (l) => l.errorShoppingNextTripNotPossibleMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_outlined,
    ),
    'shopping-moved-to-next-trip': _Entry(
      title: (l) => l.errorShoppingMovedToNextTripTitle,
      message: (l) => l.errorShoppingMovedToNextTripMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_outlined,
    ),
    'shopping-refusal-requires-problem': _Entry(
      title: (l) => l.errorShoppingRefusalRequiresProblemTitle,
      message: (l) => l.errorShoppingRefusalRequiresProblemMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.report_problem_outlined,
    ),
    // Fonction éteinte côté serveur (404 `feature-disabled`) : la plupart des
    // écrans la masquent sans rien dire ; ce message sert à ceux qui ont déjà
    // ouvert un formulaire (colis hors Yadony) et aux boutons de déclaration
    // (`declaration_card`, `chat_handover_link`, `confirmation_frame`), qui
    // affichent désormais « Fonction indisponible » au lieu de « Introuvable ».
    'feature-disabled': _Entry(
      title: (l) => l.errorFeatureDisabledTitle,
      message: (l) => l.errorFeatureDisabledMessage,
      severity: ErrorSeverity.info,
      icon: Icons.flag_outlined,
    ),
    'code-expired': _Entry(
      title: (l) => l.errorCodeExpiredTitle,
      message: (l) => l.errorCodeExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_rounded,
    ),
    'code-incorrect': _Entry(
      title: (l) => l.errorCodeIncorrectTitle,
      message: (l) => l.errorCodeIncorrectMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.password_rounded,
    ),
    // Code de retrait bloqué après trois essais faux, ou absent sur un colis
    // déjà remis (back FLUTTER-G1). Attendre ne débloque rien, contrairement
    // à `too-many-attempts` (OTP) : seul l'expéditeur peut générer un nouveau
    // code, le voyageur doit le lui demander.
    'code-blocked': _Entry(
      title: (l) => l.errorCodeBlockedTitle,
      message: (l) => l.errorCodeBlockedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_outline_rounded,
    ),
    // Demande de nouveau code de retrait par le voyageur (back #461,
    // FLUTTER-G2). Le délai de 15 min est d'abord traité par
    // PickupCodeRequestCubit, qui affiche les minutes restantes : ces entrées
    // sont le repli d'un écran qui passerait par ErrorPresenter.
    'code-still-valid': _Entry(
      title: (l) => l.errorCodeStillValidTitle,
      message: (l) => l.errorCodeStillValidMessage,
      severity: ErrorSeverity.info,
      icon: Icons.password_rounded,
    ),
    'code-request-not-allowed': _Entry(
      title: (l) => l.errorCodeRequestNotAllowedTitle,
      message: (l) => l.errorCodeRequestNotAllowedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.inventory_2_outlined,
    ),
    'code-request-too-soon': _Entry(
      title: (l) => l.errorCodeRequestTooSoonTitle,
      message: (l) => l.errorCodeRequestTooSoonMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_top_rounded,
    ),
    // Code de livraison saisi avant le départ du trajet : le back (#419,
    // FLUTTER-CB) répond 422 au lieu de terminer le colis et de libérer le
    // séquestre. Rien à corriger dans le code, il suffit d'attendre.
    'trip-not-departed': _Entry(
      title: (l) => l.errorTripNotDepartedTitle,
      message: (l) => l.errorTripNotDepartedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),
    'tracking-number-mismatch': _Entry(
      title: (l) => l.errorTrackingNumberMismatchTitle,
      message: (l) => l.errorTrackingNumberMismatchMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.password_rounded,
    ),
    'tracking-number-required': _Entry(
      title: (l) => l.errorTrackingNumberRequiredTitle,
      message: (l) => l.errorTrackingNumberRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.password_rounded,
    ),
    'too-many-attempts': _Entry(
      title: (l) => l.errorTooManyAttemptsTitle,
      message: (l) => l.errorTooManyAttemptsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    'too-many-refreshes': _Entry(
      title: (l) => l.errorTooManyRefreshesTitle,
      message: (l) => l.errorTooManyRefreshesMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.refresh_rounded,
    ),
    'invalid-timestamp': _Entry(
      title: (l) => l.errorInvalidTimestampTitle,
      message: (l) => l.errorInvalidTimestampMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.access_time_rounded,
    ),
    'invalid-window': _Entry(
      title: (l) => l.errorInvalidWindowTitle,
      message: (l) => l.errorInvalidWindowMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),

    // ─── Annulations / litiges ───────────────────────────────────────
    'already-cancelled': _Entry(
      title: (l) => l.errorAlreadyCancelledTitle,
      message: (l) => l.errorAlreadyCancelledMessage,
      severity: ErrorSeverity.info,
      icon: Icons.cancel_outlined,
    ),
    'active-transactions': _Entry(
      title: (l) => l.errorActiveTransactionsTitle,
      message: (l) => l.errorActiveTransactionsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.pending_rounded,
    ),
    'invalid-status': _Entry(
      title: (l) => l.errorInvalidStatusTitle,
      message: (l) => l.errorInvalidStatusMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.error_outline_rounded,
    ),
    'not-pending-deletion': _Entry(
      title: (l) => l.errorNotPendingDeletionTitle,
      message: (l) => l.errorNotPendingDeletionMessage,
      severity: ErrorSeverity.info,
      icon: Icons.info_outline_rounded,
    ),

    // ─── Évaluations ─────────────────────────────────────────────────
    'already-rated': _Entry(
      title: (l) => l.errorAlreadyRatedTitle,
      message: (l) => l.errorAlreadyRatedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.star_outline_rounded,
    ),
    'rating-window-expired': _Entry(
      title: (l) => l.errorRatingWindowExpiredTitle,
      message: (l) => l.errorRatingWindowExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_rounded,
    ),

    // ─── Négociation ─────────────────────────────────────────────────
    // Trois codes déjà portés par `negotiation_bloc._handleCommissionResponse`
    // pour le règlement (par le voyageur) de la commission d'un accord cash.
    // `commission/failed` NE va PAS dans `_serverDetailCodes` : `r.error` y
    // porte un code machine kebab-case
    // (`CashCommissionService.settleNegotiationCommission` : no-commission-card,
    // card-status-<statut Stripe>, card-declined, stripe-error) qui ne doit
    // jamais atteindre l'utilisateur brut (Ruling R35) — `lookup()` le traduit
    // via `_commissionFailureMessage` avant affichage. `commission/confirm-failed`
    // n'y va pas non plus (voir `_serverDetailCodes`) : son detail est une
    // phrase serveur non traduite, jamais un code machine.
    'commission/confirm-failed': _Entry(
      title: (l) => l.errorCommissionConfirmFailedTitle,
      message: (l) => l.errorCommissionConfirmFailedMessage,
      severity: ErrorSeverity.error,
      icon: Icons.error_outline_rounded,
    ),
    'commission/3ds-interrupted': _Entry(
      title: (l) => l.errorCommission3dsInterruptedTitle,
      message: (l) => l.errorCommission3dsInterruptedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.gpp_maybe_rounded,
    ),
    'commission/failed': _Entry(
      title: (l) => l.errorCommissionFailedTitle,
      message: (l) => l.errorCommissionFailedMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.credit_card_off_rounded,
    ),
    // Contre-offre d'un fil de TRAJET (`POST /bids/{bidId}/negotiation/counter`,
    // FLUTTER-NS, yadony-back #516). Le voyageur saisit son net, l'expéditeur
    // le brut : un seul des deux montants part.
    'counter-amount-ambiguous': _Entry(
      title: (l) => l.errorCounterAmountAmbiguousTitle,
      message: (l) => l.errorCounterAmountAmbiguousMessage,
      severity: ErrorSeverity.error,
      icon: Icons.error_outline_rounded,
    ),
    'counter-net-traveler-only': _Entry(
      title: (l) => l.errorCounterNetTravelerOnlyTitle,
      message: (l) => l.errorCounterNetTravelerOnlyMessage,
      severity: ErrorSeverity.error,
      icon: Icons.error_outline_rounded,
    ),
    // Messagerie coupée par l'équipe : un texte joint à une demande ou à une
    // contre-offre est refusé, le prix seul passe. Même code pour un appel et
    // une question avant réservation : le détail du serveur dit lequel.
    'messaging-muted': _Entry(
      title: (l) => l.errorMessagingMutedTitle,
      message: (l) => l.errorMessagingMutedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.speaker_notes_off_outlined,
    ),
    'counter-same-amount': _Entry(
      title: (l) => l.errorCounterSameAmountTitle,
      message: (l) => l.errorCounterSameAmountMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.price_change_outlined,
    ),
    'negotiation/commission-charge-failed': _Entry(
      title: (l) => l.errorNegotiationCommissionChargeFailedTitle,
      message: (l) => l.errorNegotiationCommissionChargeFailedMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.account_balance_wallet_outlined,
    ),
    // Dépôt mobile money d'un fil de négociation (colis) :
    // `POST /negotiations/{id}/mobile-money/*` (`NegotiationDepositService`).
    // Tutoiement, l'expéditeur est le payeur sur ces écrans.
    //
    // 409 : le fil n'est pas (ou plus) en AWAITING_DEPOSIT quand l'expéditeur
    // renonce ou reprend le dépôt. Simple constat, comme
    // `mobile-money-payment-not-pending`.
    'negotiation/not-awaiting-deposit': _Entry(
      title: (l) => l.errorNegotiationNotAwaitingDepositTitle,
      message: (l) => l.errorNegotiationNotAwaitingDepositMessage,
      severity: ErrorSeverity.info,
      icon: Icons.info_outline_rounded,
    ),
    // 409 : l'opérateur a déjà accepté la demande, le renoncement est refusé
    // tant que la confirmation finale n'est pas tombée (aligné sur
    // `mobile-money-operation-in-progress`).
    'negotiation/deposit-in-flight': _Entry(
      title: (l) => l.errorNegotiationDepositInFlightTitle,
      message: (l) => l.errorNegotiationDepositInFlightMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.pending_rounded,
    ),
    // 422 : le voyageur n'a pas de compte de versement mobile money actif
    // dans la devise du fil au moment du dépôt.
    'negotiation/traveler-cannot-receive-mobile-money': _Entry(
      title: (l) => l.errorNegotiationTravelerCannotReceiveMobileMoneyTitle,
      message: (l) => l.errorNegotiationTravelerCannotReceiveMobileMoneyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // Refus du checkout d'un accord de prix négocié sur un trajet. Le payeur
    // est toujours l'expéditeur, d'où le vouvoiement.
    'bid-not-negotiated': _Entry(
      title: (l) => l.errorBidNotNegotiatedTitle,
      message: (l) => l.errorBidNotNegotiatedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.receipt_long_outlined,
    ),
    'bid-not-awaiting-payment': _Entry(
      title: (l) => l.errorBidNotAwaitingPaymentTitle,
      message: (l) => l.errorBidNotAwaitingPaymentMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_empty_rounded,
    ),
    // 409 de l'acceptation d'une demande espèces par le voyageur : la demande
    // a été annulée, refusée ou a expiré entre-temps. Le refus tombe avant
    // tout débit (`CashCommissionService.acceptCashBid`), d'où la phrase
    // rassurante sur la commission.
    'bid-not-pending': _Entry(
      title: (l) => l.errorBidNotPendingTitle,
      message: (l) => l.errorBidNotPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_empty_rounded,
    ),
    'bid-already-paid': _Entry(
      title: (l) => l.errorBidAlreadyPaidTitle,
      message: (l) => l.errorBidAlreadyPaidMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    'payment-already-completed': _Entry(
      title: (l) => l.errorPaymentAlreadyCompletedTitle,
      message: (l) => l.errorPaymentAlreadyCompletedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    // 409 de l'annulation avant paiement (POST /bids/{id}/cancel-before-payment) :
    // le paiement vient d'être autorisé, le colis rechargé montre l'annulation
    // avec remboursement ; ou un paiement est en cours de validation.
    // Frais d'annulation allumés : le colis payé peut être accepté, son
    // annulation retient alors des frais, plus de remboursement entier promis.
    'payment-already-authorized': _Entry(
      title: (l) => l.errorPaymentAlreadyAuthorizedTitle,
      message: (l) => cancellationFeeActive
          ? l.errorPaymentAlreadyAuthorizedMessageWithFee
          : l.errorPaymentAlreadyAuthorizedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    'payment-in-progress': _Entry(
      title: (l) => l.errorPaymentInProgressTitle,
      message: (l) => l.errorPaymentInProgressMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_empty_rounded,
    ),
    'traveler-stripe-invalid': _Entry(
      title: (l) => l.errorTravelerStripeInvalidTitle,
      message: (l) => l.errorTravelerStripeInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.credit_card_off_outlined,
    ),
    'payment-method/traveler-insufficient-funds-cash': _Entry(
      title: (l) => l.errorPaymentMethodTravelerInsufficientFundsCashTitle,
      message: (l) => l.errorPaymentMethodTravelerInsufficientFundsCashMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_wallet_outlined,
    ),
    'payment-method/no-commission-card': _Entry(
      title: (l) => l.errorPaymentMethodNoCommissionCardTitle,
      message: (l) => l.errorPaymentMethodNoCommissionCardMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.credit_card_outlined,
    ),
    // 422 : le moyen de paiement demandé au checkout d'un colis n'est pas
    // dans l'ensemble calculé par le serveur pour ce fil (déclaré par
    // l'expéditeur, puis filtré par ce que le voyageur peut honorer).
    'payment-method/not-in-available-set': _Entry(
      title: (l) => l.errorPaymentMethodNotInAvailableSetTitle,
      message: (l) => l.errorPaymentMethodNotInAvailableSetMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // 422 (back PR #295) : mobile money demandé alors que le voyageur n'a pas
    // de compte de versement dans la devise du fil. Contrairement à
    // `payment-method/card-capability-required`, qui a sa feuille dédiée
    // (`PaymentCapabilityBlock._byCode`), ce code n'a pas d'écran propre : il
    // est affiché via cette entrée du catalogue.
    // 422 (NegotiationService.assertNonEmptyOrThrow) : la demande accepte
    // plusieurs modes et le voyageur n'en honore aucun. Retombait sur le
    // message générique, affiché de surcroît sous la feuille d'offre
    // (FLUTTER-4W : « je ne peux pas confirmer »).
    'payment-method/none-available': _Entry(
      title: (l) => l.errorPaymentMethodNoneAvailableTitle,
      message: (l) => l.errorPaymentMethodNoneAvailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.payments_outlined,
    ),
    // 422 : demande en espèces seules, portefeuille du voyageur insuffisant
    // pour garantir la commission.
    'payment-method/cash-funds-required': _Entry(
      title: (l) => l.errorCashFundsRequiredTitle,
      message: (l) => l.errorCashFundsRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_wallet_outlined,
    ),
    'payment-method/mobile-money-capability-required': _Entry(
      title: (l) => l.errorPaymentMethodMobileMoneyCapabilityRequiredTitle,
      message: (l) => l.errorPaymentMethodMobileMoneyCapabilityRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),

    // ─── Devises et rechargement du portefeuille ─────────────────────
    // Sans ces entrées, ces codes retombaient sur le générique « Données
    // invalides » : le message du serveur, qui disait pourtant quoi faire,
    // n'atteignait jamais l'utilisateur.
    //
    // Seul `wallet-topup-stripe-error` appartient au rechargement. Les deux
    // autres viennent des parcours de paiement d'un colis :
    // `payment-method-unavailable-for-currency` est levé par
    // `BidService.resolvePaymentMethodFor` et `PaymentService.createEscrow`
    // pour la carte, désormais aussi par le rail mobile money (pawaPay)
    // pour la même raison de devise : le message reste donc générique au
    // moyen de paiement plutôt que de nommer la carte.
    // `unsupported-currency` par `CurrencyCatalog.resolve`.
    'wallet-topup-stripe-error': _Entry(
      title: (l) => l.errorWalletTopupStripeErrorTitle,
      message: (l) => l.errorWalletTopupStripeErrorMessage,
      severity: ErrorSeverity.error,
      icon: Icons.account_balance_wallet_outlined,
    ),
    // ─── Recharge du portefeuille par mobile money ───────────────────
    // `WalletMobileMoneyTopupService` (back). Principe retenu en relecture :
    // le detail du serveur n'est affiché que lorsqu'il porte une information
    // que l'app ne possède pas déjà. Sinon l'app écrit son propre message,
    // dans son ton (tutoiement, comme le reste du parcours de recharge).
    //
    // `topup-amount-out-of-range` et `topup-phone-unsupported` sont dans
    // `_serverDetailCodes` : le premier porte les bornes réelles dans la
    // devise de l'opérateur, le second la liste des opérateurs réellement
    // couverts pour ce numéro (même nature que
    // `mobile-money-account-unsupported`, déjà dans l'ensemble). Le texte
    // ci-dessous ne sert que de repli si le detail n'est pas exploitable.
    'topup-amount-out-of-range': _Entry(
      title: (l) => l.errorTopupAmountOutOfRangeTitle,
      message: (l) => l.errorTopupAmountOutOfRangeMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    ),
    // `topup-already-pending` et `topup-phone-required` sont volontairement
    // absents de `_serverDetailCodes` : leur detail backend n'apporte rien
    // que l'app ne sache déjà, et il est rédigé en vouvoiement alors que tout
    // le parcours de recharge tutoie (« Valide le paiement sur ton
    // téléphone », « Payer avec un autre numéro »). L'app écrit donc son
    // propre texte plutôt que d'afficher le detail brut.
    // ─── Note du voyageur par le destinataire (FLUTTER-CA) ────────────
    // `reception-already-rated` n'est pas ici : l'écran recharge le détail
    // et l'explique lui-même, ce n'est pas une erreur pour l'utilisateur.
    'reception-rating-not-allowed': _Entry(
      title: (l) => l.errorReceptionRatingNotAllowedTitle,
      message: (l) => l.errorReceptionRatingNotAllowedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),
    'reception-not-recipient': _Entry(
      title: (l) => l.errorReceptionNotRecipientTitle,
      message: (l) => l.errorReceptionNotRecipientMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'topup-already-pending': _Entry(
      title: (l) => l.errorTopupAlreadyPendingTitle,
      message: (l) => l.errorTopupAlreadyPendingMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.pending_rounded,
    ),
    'topup-phone-required': _Entry(
      title: (l) => l.errorTopupPhoneRequiredTitle,
      message: (l) => l.errorTopupPhoneRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // Numéro reconnu mais inexploitable pour une recharge (réseau fermé,
    // devise non prise en charge, pays inconnu...). Dans
    // `_serverDetailCodes` : voir le commentaire de groupe ci-dessus.
    'topup-phone-unsupported': _Entry(
      title: (l) => l.errorTopupPhoneUnsupportedTitle,
      message: (l) => l.errorTopupPhoneUnsupportedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'topup-not-found': _Entry(
      title: (l) => l.errorTopupNotFoundTitle,
      message: (l) => l.errorTopupNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.search_off_rounded,
    ),
    'payment-method-unavailable-for-currency': _Entry(
      title: (l) => l.errorPaymentMethodUnavailableForCurrencyTitle,
      message: (l) => l.errorPaymentMethodUnavailableForCurrencyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.credit_card_off_outlined,
    ),
    'unsupported-currency': _Entry(
      title: (l) => l.errorUnsupportedCurrencyTitle,
      message: (l) => l.errorUnsupportedCurrencyMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.currency_exchange_outlined,
    ),

    // ─── Externes (Stripe, Google) ───────────────────────────────────
    // Les deux 409 du compte Connect. Le client crée désormais le compte
    // avant de demander le lien d'onboarding, mais un compte effacé côté
    // Stripe ou un client pas à jour peut encore les rencontrer : sans ces
    // entrées, l'utilisateur lit « L'état actuel ne permet pas cette action »
    // sur un écran qui ne lui propose qu'un seul bouton.
    'stripe-account-required': _Entry(
      title: (l) => l.errorStripeAccountRequiredTitle,
      message: (l) => l.errorStripeAccountRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_outlined,
    ),
    // Stripe exige un email de contact pour ouvrir un compte de paiement ; un
    // compte inscrit par téléphone n'en a pas. Sans cette entrée, le 422
    // tombait sur le message générique de validation et l'utilisateur ne
    // savait pas quoi faire (FLUTTER-3T). L'écran d'onboarding paiement
    // ajoute le bouton qui mène à l'ajout d'email.
    // Report de trajet (vol annulé, voyage repoussé) et réponse de l'expéditeur.
    'reschedule-limit-reached': _Entry(
      title: (l) => l.errorRescheduleLimitReachedTitle,
      message: (l) => l.errorRescheduleLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_repeat_rounded,
    ),
    'reschedule-in-transit': _Entry(
      title: (l) => l.errorRescheduleInTransitTitle,
      message: (l) => l.errorRescheduleInTransitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flight_takeoff_rounded,
    ),
    'reschedule-invalid-status': _Entry(
      title: (l) => l.errorRescheduleInvalidStatusTitle,
      message: (l) => l.errorRescheduleInvalidStatusMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'reschedule-same-date': _Entry(
      title: (l) => l.errorRescheduleSameDateTitle,
      message: (l) => l.errorRescheduleSameDateMessage,
      severity: ErrorSeverity.info,
      icon: Icons.event_rounded,
    ),
    'handover-deadline-past': _Entry(
      title: (l) => l.errorHandoverDeadlinePastTitle,
      message: (l) => l.errorHandoverDeadlinePastMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'no-reschedule-pending': _Entry(
      title: (l) => l.errorNoReschedulePendingTitle,
      message: (l) => l.errorNoReschedulePendingMessage,
      severity: ErrorSeverity.info,
      icon: Icons.event_available_rounded,
    ),
    'reschedule-decision-closed': _Entry(
      title: (l) => l.errorRescheduleDecisionClosedTitle,
      message: (l) => l.errorRescheduleDecisionClosedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_clock_rounded,
    ),
    'announcement-not-active': _Entry(
      title: (l) => l.errorTripNoLongerAvailableTitle,
      message: (l) => l.errorTripNoLongerAvailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'surplus-not-open': _Entry(
      title: (l) => l.errorSurplusNotOpenTitle,
      message: (l) => l.errorSurplusNotOpenMessage,
      severity: ErrorSeverity.info,
      icon: Icons.luggage_outlined,
    ),
    'reserved-sender-cannot-bid': _Entry(
      title: (l) => l.errorReservedSenderCannotBidTitle,
      message: (l) => l.errorReservedSenderCannotBidMessage,
      severity: ErrorSeverity.info,
      icon: Icons.inventory_2_outlined,
    ),
    'cannot-bid-own-announcement': _Entry(
      title: (l) => l.errorCannotBidOwnAnnouncementTitle,
      message: (l) => l.errorCannotBidOwnAnnouncementMessage,
      severity: ErrorSeverity.info,
      icon: Icons.person_off_outlined,
    ),
    'departure-time-passed': _Entry(
      title: (l) => l.errorDepartureTimePassedTitle,
      message: (l) => l.errorDepartureTimePassedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.schedule_rounded,
    ),
    'handover-deadline-in-past': _Entry(
      title: (l) => l.errorHandoverDeadlineInPastTitle,
      message: (l) => l.errorHandoverDeadlineInPastMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'invalid-departure-date': _Entry(
      title: (l) => l.errorInvalidDepartureDateTitle,
      message: (l) => l.errorInvalidDepartureDateMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'handover-after-departure': _Entry(
      title: (l) => l.errorHandoverAfterDepartureTitle,
      message: (l) => l.errorHandoverAfterDepartureMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'handover-deadline-passed': _Entry(
      title: (l) => l.errorHandoverDeadlinePassedTitle,
      message: (l) => l.errorHandoverDeadlinePassedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.event_busy_rounded,
    ),
    'contact-email-required': _Entry(
      title: (l) => l.errorContactEmailRequiredTitle,
      message: (l) => l.errorContactEmailRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.alternate_email_rounded,
    ),
    // Création du compte Connect (États-Unis, Canada) : le token est créé sur
    // l'appareil avec la clé publiable, puis le compte par le serveur.
    'account-token-required': _Entry(
      title: (l) => l.errorAccountTokenRequiredTitle,
      message: (l) => l.errorAccountTokenRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.system_update_rounded,
    ),
    'stripe-account-creation-rejected': _Entry(
      title: (l) => l.errorStripeAccountCreationRejectedTitle,
      message: (l) => l.errorStripeAccountCreationRejectedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_outlined,
    ),
    'stripe-account-token-failed': _Entry(
      title: (l) => l.errorStripeAccountTokenFailedTitle,
      message: (l) => l.errorStripeAccountTokenFailedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.cloud_off_rounded,
    ),
    'stripe-account-invalid': _Entry(
      title: (l) => l.errorStripeAccountInvalidTitle,
      message: (l) => l.errorStripeAccountInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.account_balance_outlined,
    ),
    'stripe-error': _Entry(
      title: (l) => l.errorStripeErrorTitle,
      message: (l) => l.errorStripeErrorMessage,
      severity: ErrorSeverity.critical,
      icon: Icons.credit_card_off_rounded,
    ),
    'google-timeout': _Entry(
      title: (l) => l.errorGoogleTimeoutTitle,
      message: (l) => l.errorGoogleTimeoutMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.location_off_rounded,
    ),

    // ─── Email OTP ───────────────────────────────────────────────────
    'otp-invalid': _Entry(
      title: (l) => l.errorOtpInvalidTitle,
      message: (l) => l.errorOtpInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.mark_email_unread_outlined,
    ),
    'otp-expired': _Entry(
      title: (l) => l.errorOtpExpiredTitle,
      message: (l) => l.errorOtpExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_rounded,
    ),
    // Le budget d'essais est compté par adresse, pas par code : demander un
    // nouveau code ne le remet donc pas à zéro. L'ancien texte invitait pourtant
    // à le faire, envoyant l'utilisateur vers une action qui ne débloquait rien.
    'otp-attempts-exceeded': _Entry(
      title: (l) => l.errorOtpAttemptsExceededTitle,
      message: (l) => l.errorOtpAttemptsExceededMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    'email-already-exists': _Entry(
      title: (l) => l.errorEmailAlreadyExistsTitle,
      message: (l) => l.errorEmailAlreadyExistsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.email_outlined,
    ),
    // 409 au rattachement : l'adresse identifie le compte Firebase, elle
    // s'ajoute mais ne se remplace pas. À distinguer de « email-already-exists »,
    // qui vise une adresse prise par quelqu'un d'autre.
    'email-already-set': _Entry(
      title: (l) => l.errorEmailAlreadySetTitle,
      message: (l) => l.errorEmailAlreadySetMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.email_outlined,
    ),
    // Titre distinct de « Trop de tentatives » : ce cas vise les codes demandés,
    // l'autre les codes mal saisis. Un titre commun laissait croire à l'utilisateur
    // qu'il s'était trompé alors qu'il avait seulement trop cliqué sur « Renvoyer ».
    'rate-limit': _Entry(
      title: (l) => l.errorRateLimitTitle,
      message: (l) => l.errorRateLimitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.speed_rounded,
    ),
    // Renvoyé quand l'envoi de l'email échoue chez le prestataire (503). Sans
    // cette entrée, l'écran affichait « Quelque chose s'est mal passé de notre
    // côté », qui ne dit pas que réessayer suffit souvent.
    'email-service-error': _Entry(
      title: (l) => l.errorEmailServiceErrorTitle,
      message: (l) => l.errorEmailServiceErrorMessage,
      severity: ErrorSeverity.error,
      icon: Icons.mark_email_unread_outlined,
    ),
    // Échec de création du jeton d'authentification côté serveur (500).
    'firebase-error': _Entry(
      title: (l) => l.errorFirebaseErrorTitle,
      message: (l) => l.errorFirebaseErrorMessage,
      severity: ErrorSeverity.error,
      icon: Icons.lock_reset_rounded,
    ),

    // ─── Codes promo ─────────────────────────────────────────────────
    'promo-not-found': _Entry(
      title: (l) => l.errorPromoNotFoundTitle,
      message: (l) => l.errorPromoNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.discount_outlined,
    ),
    'promo-expired': _Entry(
      title: (l) => l.errorPromoExpiredTitle,
      message: (l) => l.errorPromoExpiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.timer_off_rounded,
    ),
    'promo-limit-reached': _Entry(
      title: (l) => l.errorPromoLimitReachedTitle,
      message: (l) => l.errorPromoLimitReachedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'promo-not-eligible': _Entry(
      title: (l) => l.errorPromoNotEligibleTitle,
      message: (l) => l.errorPromoNotEligibleMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.do_not_disturb_alt_rounded,
    ),

    // ─── Parrainage ──────────────────────────────────────────────────
    'referral-code-not-found': _Entry(
      title: (l) => l.errorReferralCodeNotFoundTitle,
      message: (l) => l.errorReferralCodeNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_search_rounded,
    ),
    'self-referral': _Entry(
      title: (l) => l.errorSelfReferralTitle,
      message: (l) => l.errorSelfReferralMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    'already-referred': _Entry(
      title: (l) => l.errorAlreadyReferredTitle,
      message: (l) => l.errorAlreadyReferredMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    // Récompense de parrainage au choix (yadony-back #528,
    // `POST /me/referral/rewards/{invitationId}/choose`).
    'referral-invitation-not-found': _Entry(
      title: (l) => l.errorReferralInvitationNotFoundTitle,
      message: (l) => l.errorReferralInvitationNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_search_rounded,
    ),
    'referral-reward-already-chosen': _Entry(
      title: (l) => l.errorReferralRewardAlreadyChosenTitle,
      message: (l) => l.errorReferralRewardAlreadyChosenMessage,
      severity: ErrorSeverity.info,
      icon: Icons.check_circle_outline_rounded,
    ),
    'referral-reward-not-available': _Entry(
      title: (l) => l.errorReferralRewardNotAvailableTitle,
      message: (l) => l.errorReferralRewardNotAvailableMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_empty_rounded,
    ),
    'referral-reward-choice-invalid': _Entry(
      title: (l) => l.errorReferralRewardChoiceInvalidTitle,
      message: (l) => l.errorReferralRewardChoiceInvalidMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.block_rounded,
    ),
    // Roue des récompenses (`POST /me/wheels/{kind}/spins`).
    'wheel-not-ready': _Entry(
      title: (l) => l.errorWheelNotReadyTitle,
      message: (l) => l.errorWheelNotReadyMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_empty_rounded,
    ),
    'wheel-key-conflict': _Entry(
      title: (l) => l.errorWheelKeyConflictTitle,
      message: (l) => l.errorWheelKeyConflictMessage,
      severity: ErrorSeverity.info,
      icon: Icons.refresh_rounded,
    ),
    'wheel-monthly-cap': _Entry(
      title: (l) => l.errorWheelMonthlyCapTitle,
      message: (l) => l.errorWheelMonthlyCapMessage,
      severity: ErrorSeverity.info,
      icon: Icons.hourglass_empty_rounded,
    ),
    'wheel-suspended': _Entry(
      title: (l) => l.wheelSuspendedTitle,
      message: (l) => l.errorWheelSuspendedMessage,
      severity: ErrorSeverity.info,
      icon: Icons.pause_circle_outline_rounded,
    ),
    'wheel-closed': _Entry(
      title: (l) => l.wheelClosedTitle,
      message: (l) => l.wheelClosedBody,
      severity: ErrorSeverity.info,
      icon: Icons.lock_outline_rounded,
    ),
    'wheel-age-required': _Entry(
      title: (l) => l.wheelAgeTitle,
      message: (l) => l.wheelAgeBody,
      severity: ErrorSeverity.info,
      icon: Icons.cake_outlined,
    ),
    // Code de réduction personnel (récompense de parrainage) saisi au
    // paiement par un autre compte que son titulaire.
    'promo-not-owner': _Entry(
      title: (l) => l.errorPromoNotOwnerTitle,
      message: (l) => l.errorPromoNotOwnerMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.lock_person_rounded,
    ),

    // ─── Auth (parcours de connexion) ─────────────────────────────────
    'guest-session-failed': _Entry(
      title: (l) => l.errorGuestSessionFailedTitle,
      message: (l) => l.errorGuestSessionFailedMessage,
      severity: ErrorSeverity.error,
      icon: Icons.wifi_off_rounded,
    ),

    // ─── Utilisateur ─────────────────────────────────────────────────
    'user-not-found': _Entry(
      title: (l) => l.errorUserNotFoundTitle,
      message: (l) => l.errorUserNotFoundMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_off_rounded,
    ),

    // ─── Destinataire d'un colis (désignation par identifiant) ─────────
    'recipient-is-traveler': _Entry(
      title: (l) => l.errorRecipientIsTravelerTitle,
      message: (l) => l.errorRecipientIsTravelerMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_off_rounded,
    ),
    'recipient-lookup-quota': _Entry(
      title: (l) => l.errorRecipientLookupQuotaTitle,
      message: (l) => l.errorRecipientLookupQuotaMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_top_rounded,
    ),
    'recipient-mode-conflict': _Entry(
      title: (l) => l.errorRecipientModeConflictTitle,
      message: (l) => l.errorRecipientModeConflictMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    ),
    'recipient-required': _Entry(
      title: (l) => l.errorRecipientRequiredTitle,
      message: (l) => l.errorRecipientRequiredMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.person_add_alt_rounded,
    ),

    // ─── Synthétiques (transport / interceptor) ──────────────────────
    'OFFLINE': _Entry(
      title: (l) => l.errorOfflineTitle,
      message: (l) => l.errorOfflineMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.signal_wifi_off_rounded,
    ),
    'TIMEOUT': _Entry(
      title: (l) => l.errorTimeoutTitle,
      message: (l) => l.errorTimeoutMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.hourglass_disabled_rounded,
    ),
    // ─── Limites de photos ────────────────────────────────────────────
    'photo-upload-quota-exceeded': _Entry(
      title: (l) => l.errorPhotoQuotaTitle,
      message: (l) => l.errorPhotoQuotaMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.photo_library_rounded,
    ),
    'tracking-photo-limit-reached': _Entry(
      title: (l) => l.errorPhotoQuotaTitle,
      message: (l) => l.errorTrackingPhotoLimitMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.photo_library_rounded,
    ),
    'file-too-large': _Entry(
      title: (l) => l.errorImageTooLargeTitle,
      message: (l) => l.errorFileTooLargeMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.image_not_supported_rounded,
    ),
    'image/too-large': _Entry(
      title: (l) => l.errorImageTooLargeTitle,
      message: (l) => l.errorImageTooLargeMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.image_not_supported_rounded,
    ),
    'too-many-registrations': _Entry(
      title: (l) => l.errorTooManyRegistrationsTitle,
      message: (l) => l.errorTooManyRegistrationsMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.speed_rounded,
    ),
    'RATE_LIMITED': _Entry(
      title: (l) => l.errorRateLimitedTitle,
      message: (l) => l.errorRateLimitedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.speed_rounded,
    ),
    'SERVER_ERROR': _Entry(
      title: (l) => l.errorServerErrorTitle,
      message: (l) => l.errorServerErrorMessage,
      severity: ErrorSeverity.error,
      icon: Icons.cloud_off_rounded,
    ),
    'SERVICE_UNAVAILABLE': _Entry(
      title: (l) => l.errorServiceUnavailableTitle,
      message: (l) => l.errorServiceUnavailableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.cloud_off_rounded,
    ),
    'CANCELLED': _Entry(
      title: (l) => l.errorCancelledTitle,
      message: (l) => l.errorCancelledMessage,
      severity: ErrorSeverity.info,
      icon: Icons.cancel_outlined,
    ),

    // ─── Signalements (ReportService.java) ─────────────────────────────
    // Ces trois codes 422/403 sont en pratique hors d'atteinte depuis l'UI
    // (incident_report_screen.dart n'envoie jamais un motif hors cible, ne
    // laisse pas signaler son propre profil, et IncidentPhotosCubit.maxPhotos
    // plafonne à 4 avant le MAX_PHOTOS = 5 du back), mais restent couverts
    // pour ne pas relayer un message serveur brut si le contrat évolue.
    'reason-not-applicable': _Entry(
      title: (l) => l.errorReportReasonNotApplicableTitle,
      message: (l) => l.errorReportReasonNotApplicableMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    ),
    'cannot-report-self': _Entry(
      title: (l) => l.errorReportCannotReportSelfTitle,
      message: (l) => l.errorReportCannotReportSelfMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    'too-many-photos': _Entry(
      title: (l) => l.errorReportTooManyPhotosTitle,
      message: (l) => l.errorReportTooManyPhotosMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.image_not_supported_outlined,
    ),
    'photo-not-owned': _Entry(
      title: (l) => l.errorReportPhotoNotOwnedTitle,
      message: (l) => l.errorReportPhotoNotOwnedMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.flag_outlined,
    ),
    // Trajet en mode « au kilo » sans prix par kg (création ou modification,
    // `AnnouncementService`) : un 422 sans détail par champ retombait sur le
    // message générique « Vérifiez les informations saisies » (FLUTTER-RX).
    'invalid-price': _Entry(
      title: (l) => l.errorValidationTitle,
      message: (l) => l.errorInvalidPriceMessage,
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    ),
  };

  /// Codes dont le `detail` renvoyé par le back est déjà rédigé pour
  /// l'utilisateur (ex: devise du portefeuille, réseau indisponible) et plus
  /// précis que le texte fixe du catalogue. Ensemble fermé : tout autre code
  /// garde son texte de catalogue même si le serveur fournit un detail.
  static const Set<String> _serverDetailCodes = {
    // Messagerie coupée : le back dit ce qui est refusé (envoyer un texte avec
    // son prix, appeler, poser une question).
    'messaging-muted',
    // Colis achat en ligne : livraison trop proche du départ. Le back traduit
    // son `detail` (Accept-Language) avec le nombre de jours exigés entre
    // l'arrivée chez le voyageur et son départ : plus précis que le texte
    // fixe, qui reste le repli.
    'shopping-delivery-too-late',
    // Commande plus lourde que ce que le voyageur accepte : le back dit son
    // maximum en kilos.
    'shopping-too-heavy',
    'mobile-money-account-unsupported',
    'mobile-money-account-wrong-network',
    'mobile-money-account-exists',
    'mobile-money-account-not-found',
    'topup-amount-out-of-range',
    'topup-phone-unsupported',
    // Envoi du code SMS refusé (503) : le back traduit son `detail` selon
    // Accept-Language et y nomme le pays bloqué (« Les codes SMS n'arrivent
    // pas en ce moment en Côte d'Ivoire… ») ou le motif (SMS coupés, numéro
    // à ajouter au profil après une inscription par e-mail, Google ou Apple).
    // Bien plus précis que le texte fixe, qui reste le repli.
    'sms-otp-disabled',
    // Annulation d'un colis refusée parce que le dépôt est payé : le back
    // rédige le motif (traduit selon Accept-Language), l'app n'invente pas de
    // texte sur les remboursements.
    'deposit-paid-no-refund',
    // Voyageur du trajet à son plafond de la semaine : le back traduit son
    // `detail` (Accept-Language) avec la limite et le jour où elle se
    // libère, plus utile que le texte fixe.
    'weekly-limit-reached',
    // `commission/confirm-failed` EXCLU (relecture finale du lot K) :
    // `ConfirmAcceptanceResponse.fail(...)` (`CashCommissionService`, back)
    // rédige une phrase ("PaymentIntent status: ...", "Erreur Stripe : ...")
    // qui ne passe jamais par `messagesResolver`, contrairement aux trois
    // codes ci-dessus (mobile money / recharge, traduits côté back). La
    // relayer afficherait du français à un utilisateur anglais : ce code
    // garde donc le texte fixe du catalogue
    // (`errorCommissionConfirmFailedMessage`).
  };

  /// Codes connus du catalogue, pour les tests de traduction.
  @visibleForTesting
  static Iterable<String> get debugCodes => _byCode.keys;

  /// Resolves an exception to its presentation, in [l10n] or, by default, in
  /// the current app language ([AppL10n.current]). Never returns null:
  /// always falls back to a generic message rather than leaking technical
  /// details to the user.
  static ErrorPresentation lookup(Object? error, {AppLocalizations? l10n}) {
    final l = l10n ?? AppL10n.current;
    if (error is AppException) {
      // 429 métier : le code du back prime sur le générique 'RATE_LIMITED'.
      final entry =
          (error is RateLimitException ? _byCode[error.apiCode] : null) ??
          _byCode[error.code];
      if (entry != null) {
        final p = entry.resolve(l);
        // Ruling R35 : `r.error` de `commission/failed` est un code machine
        // kebab-case (jamais une phrase) — le traduire avant affichage plutôt
        // que de le relayer via `_serverDetailCodes` comme les autres codes.
        if (error.code == 'bid-below-min-price') {
          return ErrorPresentation(
            title: p.title,
            message: _bidBelowMinPriceMessage(error, l) ?? p.message,
            severity: p.severity,
            icon: p.icon,
          );
        }
        if (error.code == 'supplement-amount-out-of-range') {
          return ErrorPresentation(
            title: p.title,
            message: _supplementAmountOutOfRangeMessage(error, l) ?? p.message,
            severity: p.severity,
            icon: p.icon,
          );
        }
        if (error is RateLimitException &&
            error.apiCode == 'too-many-registrations') {
          return ErrorPresentation(
            title: p.title,
            message: _tooManyRegistrationsMessage(error, l) ?? p.message,
            severity: p.severity,
            icon: p.icon,
          );
        }
        if (error.code == 'wrong-store') {
          return ErrorPresentation(
            title: p.title,
            message: _wrongStoreMessage(error, l) ?? p.message,
            severity: p.severity,
            icon: p.icon,
          );
        }
        if (error.code == 'commission/failed') {
          return ErrorPresentation(
            title: p.title,
            message: _commissionFailureMessage(
              error.message.trim(),
              l,
              p.message,
            ),
            severity: p.severity,
            icon: p.icon,
          );
        }
        // Précédent : `_validationPresentation` construit déjà le message
        // depuis les violations du back plutôt que depuis un texte fixe.
        if (_serverDetailCodes.contains(error.code) &&
            _isUserFacingDetail(error.message)) {
          return ErrorPresentation(
            title: p.title,
            message: error.message.trim(),
            severity: p.severity,
            icon: p.icon,
          );
        }
        return p;
      }
      return _byType(error, l);
    }
    return _generic.resolve(l);
  }

  /// « Ce voyageur n'accepte pas moins de {prix}/kg », depuis les propriétés
  /// `minPricePerKg` et `currency` du ProblemDetail. `null` si elles manquent
  /// ou sont illisibles : l'appelant retombe alors sur le texte générique.
  static String? _bidBelowMinPriceMessage(
    AppException error,
    AppLocalizations l,
  ) {
    if (error is! ValidationException) return null;
    final ext = error.extensions;
    final raw = ext?['minPricePerKg'];
    final amount = raw is num ? raw.toDouble() : double.tryParse('$raw');
    if (amount == null || amount <= 0) return null;
    final currency = SupportedCurrency.fromCodeOrDefault(
      ext?['currency'] as String?,
    );
    return l.errorBidBelowMinPriceMessage(
      CurrencyFormatter.format(amount, currency),
    );
  }

  /// « Réessayez dans {minutes} minutes », depuis `retryAfterSeconds` arrondi
  /// à la minute supérieure. `null` sans durée lisible : texte sans durée.
  static String? _tooManyRegistrationsMessage(
    RateLimitException error,
    AppLocalizations l,
  ) {
    final seconds = error.retryAfterSeconds;
    if (seconds == null || seconds <= 0) return null;
    return l.errorTooManyRegistrationsRetryMessage((seconds + 59) ~/ 60);
  }

  /// « Ce colis doit aller au magasin {nom} », depuis `expectedStoreName` du
  /// ProblemDetail 403 `wrong-store`. `null` sans nom lisible : le texte
  /// générique du catalogue reste.
  static String? _wrongStoreMessage(AppException error, AppLocalizations l) {
    if (error is! ForbiddenException) return null;
    final name = error.extensions?['expectedStoreName'];
    if (name is! String || name.trim().isEmpty) return null;
    return l.errorWrongStoreNamedMessage(name.trim());
  }

  /// « Le montant doit être compris entre {min} et {max} », depuis les
  /// propriétés `min`, `max` et `currency` du ProblemDetail. `null` si elles
  /// manquent ou sont illisibles.
  static String? _supplementAmountOutOfRangeMessage(
    AppException error,
    AppLocalizations l,
  ) {
    if (error is! ValidationException) return null;
    final ext = error.extensions;
    double? read(Object? raw) =>
        raw is num ? raw.toDouble() : double.tryParse('${raw ?? ''}');
    final min = read(ext?['min']);
    final max = read(ext?['max']);
    if (min == null || max == null) return null;
    final currency = SupportedCurrency.fromCodeOrDefault(
      ext?['currency'] as String?,
    );
    return l.supplementRequestAmountOutOfRange(
      CurrencyFormatter.format(min, currency, compact: true),
      CurrencyFormatter.format(max, currency, compact: true),
    );
  }

  /// Traduit le code machine kebab-case renvoyé par
  /// `CashCommissionService.settleNegotiationCommission` (`r.error`) dans le
  /// cas `commission/failed`. Ruling R35 : ce code ne doit jamais atteindre
  /// l'utilisateur brut — trois codes connus ont chacun leur texte, tout
  /// `card-status-<statut Stripe>` (l'un des statuts terminaux inattendus de
  /// PaymentIntent) partage un repli générique, et [fallback] (le message de
  /// base du catalogue) couvre tout autre code, connu ou non, y compris un
  /// message vide.
  static String _commissionFailureMessage(
    String raw,
    AppLocalizations l,
    String fallback,
  ) {
    switch (raw) {
      case 'no-commission-card':
        return l.errorCommissionFailedNoCardMessage;
      case 'card-declined':
        return l.errorCommissionFailedCardDeclinedMessage;
      case 'stripe-error':
        return l.errorCommissionFailedStripeErrorMessage;
    }
    if (raw.startsWith('card-status-')) {
      return l.errorCommissionFailedCardStatusMessage;
    }
    return fallback;
  }

  /// Garde simple : un detail rédigé pour l'utilisateur est court, tient sur
  /// une ligne, et ne ressemble pas à une exception technique échappée
  /// jusqu'à l'UI.
  static bool _isUserFacingDetail(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty || trimmed.length > 200) return false;
    if (trimmed.startsWith('DioException') ||
        trimmed.startsWith('Exception') ||
        trimmed.startsWith('HttpException')) {
      return false;
    }
    return !trimmed.contains('\n') && !trimmed.contains('{');
  }

  /// Whether a given error has a dedicated entry in the catalog.
  /// Useful for tests and dev tooling — prod UI never branches on this.
  static bool isKnown(Object? error) {
    if (error is! AppException) return false;
    return _byCode.containsKey(error.code);
  }

  // ─── Type-based fallbacks ──────────────────────────────────────────

  static ErrorPresentation _byType(AppException error, AppLocalizations l) {
    if (error is OfflineException) return _byCode['OFFLINE']!.resolve(l);
    if (error is TimeoutException) return _byCode['TIMEOUT']!.resolve(l);
    if (error is RateLimitException) {
      return _byCode['RATE_LIMITED']!.resolve(l);
    }
    if (error is ServiceUnavailableException) {
      return _byCode['SERVICE_UNAVAILABLE']!.resolve(l);
    }
    if (error is ServerException) return _byCode['SERVER_ERROR']!.resolve(l);
    if (error is UnauthorizedException) {
      return _byCode['unauthorized']!.resolve(l);
    }
    if (error is ForbiddenException) return _byCode['forbidden']!.resolve(l);
    if (error is NotFoundException) return _notFoundGeneric.resolve(l);
    if (error is ValidationException) {
      return _validationPresentation(error, l);
    }
    if (error is ConflictException) return _conflictGeneric.resolve(l);
    if (error is StorageException) return _storageGeneric.resolve(l);
    return _networkGeneric.resolve(l);
  }

  static final _Entry _notFoundGeneric = _Entry(
    title: (l) => l.errorNotFoundTitle,
    message: (l) => l.errorNotFoundMessage,
    severity: ErrorSeverity.warning,
    icon: Icons.search_off_rounded,
  );

  static final _Entry _validationGeneric = _Entry(
    title: (l) => l.errorValidationTitle,
    message: (l) => l.errorValidationMessage,
    severity: ErrorSeverity.warning,
    icon: Icons.rule_rounded,
  );

  /// Construit un message à partir des violations renvoyées par le backend
  /// (ex. « La capacité doit être d'au moins 1 kg ») au lieu du générique, pour
  /// que l'utilisateur sache exactement quel champ corriger.
  /// Les violations restent le texte du serveur ; elles seront traduites côté
  /// backend (spec 6.3).
  static ErrorPresentation _validationPresentation(
    ValidationException error,
    AppLocalizations l,
  ) {
    final errs = error.errors;
    if (errs == null || errs.isEmpty) return _validationGeneric.resolve(l);
    final messages = errs.values
        .expand((list) => list)
        .where((m) => m.trim().isNotEmpty)
        .toSet()
        .toList();
    if (messages.isEmpty) return _validationGeneric.resolve(l);
    return ErrorPresentation(
      title: l.errorValidationTitle,
      message: messages.join('\n'),
      severity: ErrorSeverity.warning,
      icon: Icons.rule_rounded,
    );
  }

  static final _Entry _conflictGeneric = _Entry(
    title: (l) => l.errorConflictTitle,
    message: (l) => l.errorConflictMessage,
    severity: ErrorSeverity.error,
    icon: Icons.error_outline_rounded,
  );

  static final _Entry _storageGeneric = _Entry(
    title: (l) => l.errorStorageTitle,
    message: (l) => l.errorStorageMessage,
    severity: ErrorSeverity.error,
    icon: Icons.sd_storage_outlined,
  );

  static final _Entry _networkGeneric = _Entry(
    title: (l) => l.errorNetworkTitle,
    message: (l) => l.errorNetworkMessage,
    severity: ErrorSeverity.error,
    icon: Icons.wifi_off_rounded,
  );

  static final _Entry _generic = _Entry(
    title: (l) => l.errorGenericTitle,
    message: (l) => l.errorGenericMessage,
    severity: ErrorSeverity.error,
    icon: Icons.error_outline_rounded,
  );
}
