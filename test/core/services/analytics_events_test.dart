import 'package:dony/core/services/analytics_events.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all event names are non-empty snake_case strings', () {
    final events = [
      AnalyticsEvents.signupStarted,
      AnalyticsEvents.companyStoresViewed,
      AnalyticsEvents.companyStoresLoadFailed,
      AnalyticsEvents.companyStoreArchived,
      AnalyticsEvents.companyStoreArchiveFailed,
      AnalyticsEvents.companyStoreSaved,
      AnalyticsEvents.companyStoreSaveFailed,
      AnalyticsEvents.companyStoreFormInvalid,
      AnalyticsEvents.companyTeamViewed,
      AnalyticsEvents.companyTeamLoadFailed,
      AnalyticsEvents.companyTeamMemberConfirmed,
      AnalyticsEvents.companyTeamMemberRejected,
      AnalyticsEvents.companyTeamMemberRemoved,
      AnalyticsEvents.companyTeamStoreChanged,
      AnalyticsEvents.companyTeamInviteLinkRevoked,
      AnalyticsEvents.companyTeamActionFailed,
      AnalyticsEvents.companyTeamMemberInvited,
      AnalyticsEvents.companyTeamInviteFailed,
      AnalyticsEvents.companyTeamActivityViewed,
      AnalyticsEvents.companyTeamActivityLoadFailed,
      AnalyticsEvents.companyTeamInviteLinkShared,
      AnalyticsEvents.companyTeamInviteLinkFailed,
      AnalyticsEvents.taxInfoOpened,
      AnalyticsEvents.taxInfoSaved,
      AnalyticsEvents.taxInfoSaveFailed,
      AnalyticsEvents.taxInfoLater,
      AnalyticsEvents.profileTaxInfoTapped,
      AnalyticsEvents.otpSubmitted,
      AnalyticsEvents.signupCompleted,
      AnalyticsEvents.analyticsConsentAnswered,
      AnalyticsEvents.countryOnboardingSelected,
      AnalyticsEvents.countryOnboardingSkipped,
      AnalyticsEvents.loginSuccess,
      AnalyticsEvents.loginFailed,
      AnalyticsEvents.kycStarted,
      AnalyticsEvents.kycCompleted,
      AnalyticsEvents.firstStepsChoice,
      AnalyticsEvents.homePublishSheetOpened,
      AnalyticsEvents.homePublishTapped,
      AnalyticsEvents.kycFailed,
      AnalyticsEvents.announcementCreated,
      AnalyticsEvents.announcementViewed,
      AnalyticsEvents.bidSubmitted,
      AnalyticsEvents.bidAccepted,
      AnalyticsEvents.bidRejected,
      AnalyticsEvents.paymentInitiated,
      AnalyticsEvents.paymentSucceeded,
      AnalyticsEvents.connectOnboardingLinkOpened,
      AnalyticsEvents.connectOnboardingCompleted,
      AnalyticsEvents.connectOnboardingStillPending,
      AnalyticsEvents.connectOnboardingFailed,
      AnalyticsEvents.paymentFailed,
      AnalyticsEvents.mobileMoneyAwaiting,
      AnalyticsEvents.qrScanSuccess,
      AnalyticsEvents.deliveryConfirmed,
      AnalyticsEvents.packageRequestCreated,
      AnalyticsEvents.packageRequestSearched,
      AnalyticsEvents.negotiationOfferMade,
      AnalyticsEvents.negotiationOfferAccepted,
      AnalyticsEvents.conversationOpened,
      AnalyticsEvents.messageSent,
      AnalyticsEvents.inquiryOpened,
      AnalyticsEvents.inquiryOpenFailed,
      AnalyticsEvents.inquiryLimitReached,
      AnalyticsEvents.inquiryBookingTapped,
      AnalyticsEvents.walletTopupStarted,
      AnalyticsEvents.walletTopupCompleted,
      AnalyticsEvents.walletActiveCurrencySwitched,
      AnalyticsEvents.ratingSubmitted,
      AnalyticsEvents.storeReviewRequested,
      AnalyticsEvents.storeListingOpened,
      AnalyticsEvents.cancellationInitiated,
      AnalyticsEvents.rematchAccepted,
      AnalyticsEvents.upgradeToProStarted,
      AnalyticsEvents.referralShared,
      AnalyticsEvents.analyticsConsentChanged,
      AnalyticsEvents.accountDeletionRequested,
      AnalyticsEvents.aiFormDraftOpened,
      AnalyticsEvents.aiFormDraftVoiceUsed,
      AnalyticsEvents.aiFormDraftTurn,
      AnalyticsEvents.aiFormDraftReady,
      AnalyticsEvents.aiFormDraftApplied,
      AnalyticsEvents.aiFormDraftDegraded,
      AnalyticsEvents.aiFormDraftQuotaExceeded,
      AnalyticsEvents.bidSupplementSheetOpened,
      AnalyticsEvents.bidSupplementRequested,
      AnalyticsEvents.bidSupplementRequestFailed,
      AnalyticsEvents.bidSupplementWithdrawn,
      AnalyticsEvents.bidSupplementViewed,
      AnalyticsEvents.bidSupplementDeclined,
      AnalyticsEvents.bidSupplementActionFailed,
      AnalyticsEvents.bidSupplementCashAccepted,
      AnalyticsEvents.bidSupplementCommissionResumed,
      AnalyticsEvents.handoverBlockedSupplement,
      AnalyticsEvents.bidAmendmentSheetOpened,
      AnalyticsEvents.bidAmendmentRequested,
      AnalyticsEvents.bidAmendmentRequestFailed,
      AnalyticsEvents.bidAmendmentViewed,
      AnalyticsEvents.bidAmendmentCancelled,
      AnalyticsEvents.bidAmendmentAccepted,
      AnalyticsEvents.bidAmendmentDeclined,
      AnalyticsEvents.bidAmendmentNotBrought,
      AnalyticsEvents.bidAmendmentActionFailed,
      AnalyticsEvents.bidAmendmentPaymentStarted,
      AnalyticsEvents.handoverBlockedAmendment,
      AnalyticsEvents.handoverBlockedSenderNoShow,
      AnalyticsEvents.cancellationFeePreviewFailed,
      AnalyticsEvents.cancellationFeeConfigFailed,
      AnalyticsEvents.shoppingOpened,
      AnalyticsEvents.shoppingMerchantOpened,
      AnalyticsEvents.shoppingOngoingShown,
      AnalyticsEvents.shoppingOngoingTapped,
      AnalyticsEvents.shoppingOngoingFailed,
      AnalyticsEvents.shoppingSiteOpened,
      AnalyticsEvents.shoppingSiteHelpOpened,
      AnalyticsEvents.shoppingSiteBrowserOpened,
      AnalyticsEvents.shoppingSiteLoadFailed,
      AnalyticsEvents.shoppingFindTravelerTapped,
      AnalyticsEvents.shoppingTripsViewed,
      AnalyticsEvents.shoppingTripsEmpty,
      AnalyticsEvents.shoppingTripsFailed,
      AnalyticsEvents.shoppingTripsAlertTapped,
      AnalyticsEvents.shoppingTripChosen,
      AnalyticsEvents.shoppingProposalSent,
      AnalyticsEvents.shoppingProposalFailed,
      AnalyticsEvents.shoppingThreadChatOpened,
      AnalyticsEvents.shoppingRequestSummaryToggled,
      AnalyticsEvents.shoppingQuickReplyUsed,
      AnalyticsEvents.shoppingSiteCardState,
      AnalyticsEvents.shoppingOrderTappedFromSite,
      AnalyticsEvents.shoppingSiteCardFailed,
      AnalyticsEvents.shoppingSelectionItemAdded,
      AnalyticsEvents.shoppingSelectionReadFailed,
      AnalyticsEvents.shoppingSelectionDetailsSaved,
      AnalyticsEvents.shoppingSelectionDetailsSkipped,
      AnalyticsEvents.shoppingSelectionMerchantSwitched,
      AnalyticsEvents.shoppingItemLinkOpened,
      AnalyticsEvents.blocError,
    ];
    for (final e in events) {
      expect(e, isNotEmpty);
      expect(e, matches(RegExp(r'^[a-z][a-z_]+$')));
    }
    expect(
      events.toSet().length,
      events.length,
      reason: 'Duplicate event name',
    );
  });

  test('noms exacts des événements de la modification d\'un colis', () {
    expect(
      AnalyticsEvents.bidAmendmentSheetOpened,
      'bid_amendment_sheet_opened',
    );
    expect(AnalyticsEvents.bidAmendmentRequested, 'bid_amendment_requested');
    expect(
      AnalyticsEvents.bidAmendmentRequestFailed,
      'bid_amendment_request_failed',
    );
    expect(AnalyticsEvents.bidAmendmentViewed, 'bid_amendment_viewed');
    expect(AnalyticsEvents.bidAmendmentCancelled, 'bid_amendment_cancelled');
    expect(AnalyticsEvents.bidAmendmentAccepted, 'bid_amendment_accepted');
    expect(AnalyticsEvents.bidAmendmentDeclined, 'bid_amendment_declined');
    expect(AnalyticsEvents.bidAmendmentNotBrought, 'bid_amendment_not_brought');
    expect(
      AnalyticsEvents.bidAmendmentActionFailed,
      'bid_amendment_action_failed',
    );
    expect(
      AnalyticsEvents.bidAmendmentPaymentStarted,
      'bid_amendment_payment_started',
    );
    expect(
      AnalyticsEvents.handoverBlockedAmendment,
      'handover_blocked_amendment',
    );
  });

  test('nom exact du partage d\'un lien d\'invitation d\'équipe', () {
    // Préfixe `company_team_` comme les autres événements de l'équipe.
    expect(
      AnalyticsEvents.companyTeamInviteLinkShared,
      'company_team_invite_link_shared',
    );
    expect(
      AnalyticsEvents.companyTeamInviteLinkFailed,
      'company_team_invite_link_failed',
    );
  });

  test('nom exact de la remise bloquée par une absence contestée', () {
    expect(
      AnalyticsEvents.handoverBlockedSenderNoShow,
      'handover_blocked_sender_noshow',
    );
  });

  test('nom exact de l\'échec de l\'aperçu des frais d\'annulation', () {
    expect(
      AnalyticsEvents.cancellationFeePreviewFailed,
      'cancellation_fee_preview_failed',
    );
  });

  test('nom exact de l\'échec de la configuration des frais d\'annulation', () {
    expect(
      AnalyticsEvents.cancellationFeeConfigFailed,
      'cancellation_fee_config_failed',
    );
  });

  test('noms exacts des mesures de la vitrine Shopping', () {
    expect(AnalyticsEvents.shoppingOpened, 'shopping_opened');
    expect(AnalyticsEvents.shoppingMerchantOpened, 'shopping_merchant_opened');
  });

  test('noms exacts de « En cours » sur la vitrine Shopping', () {
    expect(AnalyticsEvents.shoppingOngoingShown, 'shopping_ongoing_shown');
    expect(AnalyticsEvents.shoppingOngoingTapped, 'shopping_ongoing_tapped');
    expect(AnalyticsEvents.shoppingOngoingFailed, 'shopping_ongoing_failed');
  });

  test('noms exacts des mesures du site marchand dans l\'app', () {
    expect(AnalyticsEvents.shoppingSiteOpened, 'shopping_site_opened');
    expect(AnalyticsEvents.shoppingSiteHelpOpened, 'shopping_site_help_opened');
    expect(
      AnalyticsEvents.shoppingSiteBrowserOpened,
      'shopping_site_browser_opened',
    );
    expect(AnalyticsEvents.shoppingSiteLoadFailed, 'shopping_site_load_failed');
  });

  test('noms exacts de « Choisir un voyageur »', () {
    expect(AnalyticsEvents.shoppingTripsViewed, 'shopping_trips_viewed');
    expect(AnalyticsEvents.shoppingTripsEmpty, 'shopping_trips_empty');
    expect(AnalyticsEvents.shoppingTripsFailed, 'shopping_trips_failed');
    expect(
      AnalyticsEvents.shoppingTripsAlertTapped,
      'shopping_trips_alert_tapped',
    );
    expect(AnalyticsEvents.shoppingTripChosen, 'shopping_trip_chosen');
  });

  test('noms exacts de « Réserver »', () {
    expect(AnalyticsEvents.shoppingProposalSent, 'shopping_proposal_sent');
    expect(AnalyticsEvents.shoppingProposalFailed, 'shopping_proposal_failed');
    expect(
      AnalyticsEvents.shoppingThreadChatOpened,
      'shopping_thread_chat_opened',
    );
    expect(
      AnalyticsEvents.shoppingRequestSummaryToggled,
      'shopping_request_summary_toggled',
    );
    expect(AnalyticsEvents.shoppingQuickReplyUsed, 'shopping_quick_reply_used');
  });

  test('noms exacts de l’accueil Shopping par voyageur', () {
    expect(
      [
        AnalyticsEvents.shoppingDeparturesViewed,
        AnalyticsEvents.shoppingDeparturesEmpty,
        AnalyticsEvents.shoppingDeparturesFailed,
        AnalyticsEvents.shoppingDepartureChosen,
        AnalyticsEvents.shoppingDestinationChanged,
        AnalyticsEvents.shoppingTripChecked,
      ],
      [
        'shopping_departures_viewed',
        'shopping_departures_empty',
        'shopping_departures_failed',
        'shopping_departure_chosen',
        'shopping_destination_changed',
        'shopping_trip_checked',
      ],
    );
  });

  test('nom exact de « Trouver un voyageur » du site marchand', () {
    expect(
      AnalyticsEvents.shoppingFindTravelerTapped,
      'shopping_find_traveler_tapped',
    );
  });

  test('noms exacts de la carte du bas du site marchand', () {
    expect(AnalyticsEvents.shoppingSiteCardState, 'shopping_site_card_state');
    expect(
      AnalyticsEvents.shoppingOrderTappedFromSite,
      'shopping_order_tapped_from_site',
    );
    expect(AnalyticsEvents.shoppingSiteCardFailed, 'shopping_site_card_failed');
  });

  test('noms exacts de « Ajouter à ma sélection » du site marchand', () {
    expect(
      AnalyticsEvents.shoppingSelectionItemAdded,
      'shopping_selection_item_added',
    );
    expect(
      AnalyticsEvents.shoppingSelectionReadFailed,
      'shopping_selection_read_failed',
    );
    expect(
      AnalyticsEvents.shoppingSelectionDetailsSaved,
      'shopping_selection_details_saved',
    );
    expect(
      AnalyticsEvents.shoppingSelectionDetailsSkipped,
      'shopping_selection_details_skipped',
    );
    expect(
      AnalyticsEvents.shoppingSelectionMerchantSwitched,
      'shopping_selection_merchant_switched',
    );
  });
}
