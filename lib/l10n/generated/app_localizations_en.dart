// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonOk => 'OK';

  @override
  String get commonClose => 'Close';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguagePhone => 'Phone language';

  @override
  String get errorMobileMoneyDisabledTitle => 'Mobile money unavailable';

  @override
  String get errorMobileMoneyDisabledMessage =>
      'Mobile money payments aren\'t available right now. Choose another payment method.';

  @override
  String get errorMobileMoneyPhoneRequiredTitle => 'Phone number missing';

  @override
  String get errorMobileMoneyPhoneRequiredMessage =>
      'Enter the mobile money number to use to continue.';

  @override
  String get errorMobileMoneyAccountUnsupportedTitle => 'Number not supported';

  @override
  String get errorMobileMoneyAccountUnsupportedMessage =>
      'Your number isn\'t linked to a supported mobile money provider, or its currency doesn\'t match your region.';

  @override
  String get errorMobileMoneyAccountRequiredTitle => 'Payout account required';

  @override
  String get errorMobileMoneyAccountRequiredMessage =>
      'Turn on mobile money payouts before accepting this offer.';

  @override
  String get errorMobileMoneyAccountWrongNetworkTitle =>
      'Number from another operator';

  @override
  String get errorMobileMoneyAccountWrongNetworkMessage =>
      'This number belongs to another operator. Choose this number\'s operator.';

  @override
  String get errorMobileMoneyAccountExistsTitle => 'Account already added';

  @override
  String get errorMobileMoneyAccountExistsMessage =>
      'You already have an account with this operator in this country. Change its number instead of adding another one.';

  @override
  String get errorMobileMoneyAccountNotFoundTitle => 'Account not found';

  @override
  String get errorMobileMoneyAccountNotFoundMessage =>
      'This payout account no longer exists. Go back to your account list.';

  @override
  String get errorMobileMoneyCurrencyMismatchTitle => 'Different currency';

  @override
  String get errorMobileMoneyCurrencyMismatchMessage =>
      'Your mobile money payout account isn\'t in this trip\'s currency.';

  @override
  String get errorMobileMoneyNotAvailableTitle => 'Mobile money not offered';

  @override
  String get errorMobileMoneyNotAvailableMessage =>
      'This traveler doesn\'t accept mobile money payments.';

  @override
  String get errorMobileMoneyPayerUnsupportedTitle => 'Number not supported';

  @override
  String get errorMobileMoneyPayerUnsupportedMessage =>
      'Check the number that will pay, or try another number.';

  @override
  String get errorMobileMoneyInvalidPhoneTitle => 'Number not recognized';

  @override
  String get errorMobileMoneyInvalidPhoneMessage =>
      'No mobile money provider recognizes this number. Check it and try again.';

  @override
  String get errorMobileMoneyDepositRejectedTitle => 'Payment declined';

  @override
  String get errorMobileMoneyDepositRejectedMessage =>
      'The provider declined the payment request. Try again, or use another number.';

  @override
  String get errorMobileMoneyPaymentExpiredTitle => 'Time\'s up';

  @override
  String get errorMobileMoneyPaymentExpiredMessage =>
      'The payment deadline has passed. Make the traveler a new offer.';

  @override
  String get errorMobileMoneyPaymentNotPendingTitle =>
      'Payment already processed';

  @override
  String get errorMobileMoneyPaymentNotPendingMessage =>
      'This payment is no longer pending.';

  @override
  String get errorMobileMoneyOperationInProgressTitle =>
      'Operation in progress';

  @override
  String get errorMobileMoneyOperationInProgressMessage =>
      'A mobile money operation is already in progress for this parcel. Please wait a moment.';

  @override
  String get errorMobileMoneyProviderUnavailableTitle => 'Service unavailable';

  @override
  String get errorMobileMoneyProviderUnavailableMessage =>
      'The mobile money service isn\'t responding. Try again in a few minutes.';

  @override
  String get errorInvalidPaymentMethodTitle => 'Invalid payment method';

  @override
  String get errorInvalidPaymentMethodMessage =>
      'This payment method isn\'t recognized. Update the app.';

  @override
  String get errorRequestBudgetOutOfBoundsTitle => 'Price too high';

  @override
  String get errorRequestBudgetOutOfBoundsMessage =>
      'This price is above the limit for this currency. Lower the amount and try again.';

  @override
  String get errorRequestAlreadyAcceptedTitle => 'This parcel is taken';

  @override
  String get errorRequestAlreadyAcceptedMessage =>
      'Another traveler paid the service fee before you, so this parcel is no longer available to you.';

  @override
  String get errorTripNoParcelDepartedTitle => 'No parcel picked up';

  @override
  String get errorTripNoParcelDepartedMessage =>
      'Scan the departure of at least one parcel before marking your trip as arrived.';

  @override
  String get errorDepartRequiredTitle => 'Scan the departure first';

  @override
  String get errorDepartRequiredMessage =>
      'The departure must be scanned when you pick up the parcel, before the transit step.';

  @override
  String get errorParcelRefusalLockedTitle => 'The trip has left';

  @override
  String get errorParcelRefusalLockedMessage =>
      'You can no longer refuse this parcel once the trip has left.';

  @override
  String get errorThreadNotAwaitingCommissionTitle => 'This parcel is taken';

  @override
  String get errorThreadNotAwaitingCommissionMessage =>
      'This offer no longer needs payment. It was settled another way or the time limit has passed.';

  @override
  String get errorUnauthorizedTitle => 'Session expired';

  @override
  String get errorUnauthorizedMessage => 'Sign in again to continue.';

  @override
  String get errorReauthRequiredTitle => 'Sign in again';

  @override
  String get errorReauthRequiredMessage =>
      'For your security, sign in again to do this.';

  @override
  String get errorForbiddenTitle => 'Action not allowed';

  @override
  String get errorForbiddenMessage => 'You don\'t have permission to do this.';

  @override
  String get errorAccessDeniedTitle => 'Access denied';

  @override
  String get errorAccessDeniedMessage => 'You can\'t access this content.';

  @override
  String get errorAccountBannedTitle => 'Account suspended';

  @override
  String get errorAccountBannedMessage =>
      'Your account has been suspended. Contact support for more information.';

  @override
  String get errorAccountReactivationDeniedTitle => 'Account closed';

  @override
  String get errorAccountReactivationDeniedMessage =>
      'This account was deleted or suspended and can\'t be reactivated. Contact support if you think this is a mistake.';

  @override
  String get errorAuthTokenUnavailableTitle => 'Authentication failed';

  @override
  String get errorAuthTokenUnavailableMessage =>
      'We couldn\'t verify your identity. Try again in a moment.';

  @override
  String get errorAuthGenericErrorTitle => 'Sign-in failed';

  @override
  String get errorAuthGenericErrorMessage =>
      'Something went wrong while signing in. Try again.';

  @override
  String get errorPhoneOtpInvalidTitle => 'Incorrect code';

  @override
  String get errorPhoneOtpInvalidMessage =>
      'The verification code you entered is incorrect.';

  @override
  String get errorPhoneOtpExpiredTitle => 'Code expired';

  @override
  String get errorPhoneOtpExpiredMessage =>
      'This code has expired. Request a new one.';

  @override
  String get errorPhoneOtpAttemptsExceededTitle => 'Too many attempts';

  @override
  String get errorPhoneOtpAttemptsExceededMessage =>
      'Too many attempts. Try again in a few minutes.';

  @override
  String get errorPhoneOtpRateLimitTitle => 'Too many requests';

  @override
  String get errorPhoneOtpRateLimitMessage =>
      'Too many codes sent. Try again in a few minutes.';

  @override
  String get errorPhoneAlreadySetTitle => 'Number already set';

  @override
  String get errorPhoneAlreadySetMessage =>
      'A phone number is already linked to this account.';

  @override
  String get errorPhoneAlreadyExistsTitle => 'Number already in use';

  @override
  String get errorPhoneAlreadyExistsMessage =>
      'This number already has its own Yadony account. Sign in with this number, or contact support to merge your accounts.';

  @override
  String get errorPhonePendingDeletionTitle => 'Account being deleted';

  @override
  String get errorPhonePendingDeletionMessage =>
      'This number belongs to an account that is being deleted. Sign in with this number to cancel the deletion.';

  @override
  String get contactPhoneConflictSupportSubject =>
      'Number already used by another account';

  @override
  String contactPhoneConflictSupportMessage(String phone) {
    return 'Hello, I want to add the number $phone to my account, but it is already linked to another Yadony account. Can you help me merge my accounts?';
  }

  @override
  String get contactEmailChangeSupportSubject =>
      'Change my account email address';

  @override
  String contactEmailChangeSupportMessage(String email) {
    return 'Hello, I would like to replace my account email address ($email) with a new one.';
  }

  @override
  String get errorSmsOtpDisabledTitle => 'SMS unavailable';

  @override
  String get errorSmsOtpDisabledMessage =>
      'SMS sign-in isn\'t available for this number. Sign in with your email address, Google or Apple.';

  @override
  String get errorInvalidPhoneNumberTitle => 'Number unreachable';

  @override
  String get errorInvalidPhoneNumberMessage =>
      'This number can\'t receive text messages. Check the country code and the number of digits, then try again.';

  @override
  String get errorAnnouncementNotFoundTitle => 'Trip not found';

  @override
  String get errorAnnouncementNotFoundMessage =>
      'This trip no longer exists or has been removed.';

  @override
  String get errorCurrencyMismatchTitle => 'Different currency';

  @override
  String get errorCurrencyMismatchMessage =>
      'This trip is no longer available in your currency. Change your country in Settings to see it.';

  @override
  String get errorCountryRequiredTitle => 'Country missing';

  @override
  String get errorCountryRequiredMessage =>
      'Set your country in Settings, under Preferences, before creating your payment account. It sets your currency and can\'t be changed afterwards.';

  @override
  String get errorCountryLockedTitle => 'Country of residence locked';

  @override
  String get errorCountryLockedMessage =>
      'You can\'t change your country of residence: card payments are already activated in this country. Contact support to have it changed.';

  @override
  String get errorCountryUnsupportedTitle => 'Country not served';

  @override
  String get errorCountryUnsupportedMessage =>
      'Yadony doesn\'t serve this country yet. Choose another one.';

  @override
  String get errorDeletionImpossibleTitle => 'Can\'t delete';

  @override
  String get errorDeletionImpossibleMessage =>
      'This trip has parcels. Cancel the parcels first, then the trip.';

  @override
  String get errorTripHasParcelsTitle => 'Can\'t cancel';

  @override
  String get errorTripHasParcelsMessage =>
      'This trip has parcels. Cancel the parcels first, then the trip.';

  @override
  String get errorDepositPaidNoRefundTitle => 'Can\'t cancel';

  @override
  String get errorDepositPaidNoRefundMessage =>
      'This cancellation isn\'t possible for this parcel.';

  @override
  String get errorProLimitReachedTitle => 'Monthly limit reached';

  @override
  String get errorProLimitReachedMessage =>
      'You\'ve reached your listing limit for this month. Upgrade to Pro to post without limits.';

  @override
  String get errorDraftLimitReachedTitle => 'Draft limit reached';

  @override
  String get errorDraftLimitReachedMessage =>
      'Upgrade to Pro to create more drafts.';

  @override
  String get errorBudgetBelowCommissionMinimumTitle => 'Price too low';

  @override
  String get errorBudgetBelowCommissionMinimumMessage =>
      'This amount does not cover the Yadony service fee.';

  @override
  String get errorNotADraftTitle => 'Already posted';

  @override
  String get errorNotADraftMessage => 'This trip isn\'t a draft.';

  @override
  String get errorPublishingSuspendedTitle => 'Posting suspended';

  @override
  String get errorPublishingSuspendedMessage =>
      'Posting is suspended on your account. Contact support.';

  @override
  String get errorKycNotVerifiedTitle => 'Identity not verified';

  @override
  String get errorKycNotVerifiedMessage =>
      'Verify your identity before posting a trip.';

  @override
  String get errorDepartureDatePassedTitle => 'Departure date has passed';

  @override
  String get errorDepartureDatePassedMessage =>
      'Change the departure date before posting this trip.';

  @override
  String get errorBidNotFoundTitle => 'Request not found';

  @override
  String get errorBidNotFoundMessage => 'This parcel request no longer exists.';

  @override
  String get errorContactKycRequiredTitle => 'Verified profile required';

  @override
  String get errorContactKycRequiredMessage =>
      'This person only accepts verified profiles. Verify your identity to send them an offer.';

  @override
  String get errorBidBelowMinPriceTitle => 'Price too low';

  @override
  String errorBidBelowMinPriceMessage(String price) {
    return 'This traveler doesn\'t accept less than $price/kg';
  }

  @override
  String get errorBidBelowMinPriceFallbackMessage =>
      'This traveler doesn\'t accept such a low price per kg. Offer a higher price.';

  @override
  String get errorBidNotAcceptedTitle => 'Step not possible for this parcel';

  @override
  String get errorBidNotAcceptedMessage =>
      'This parcel isn\'t at a stage that allows this action. Its status may have changed in the meantime (trip marked as arrived, parcel delivered or cancelled).';

  @override
  String get errorBidNotDeliveredTitle => 'Parcel not delivered';

  @override
  String get errorBidNotDeliveredMessage =>
      'The parcel must be delivered before you can do this.';

  @override
  String get errorCallInProgressTitle => 'Call already in progress';

  @override
  String get errorCallInProgressMessage =>
      'A call is already in progress in this conversation.';

  @override
  String get errorCallOutOfWindowTitle => 'Calling no longer available';

  @override
  String get errorCallOutOfWindowMessage =>
      'Calling is available from order acceptance until 3 days after delivery.';

  @override
  String get errorCallKycRequiredTitle => 'Verification required';

  @override
  String get errorCallKycRequiredMessage =>
      'Only accounts with a verified identity can call. Verify your identity to call.';

  @override
  String get errorCallBlockedTitle => 'Call not possible';

  @override
  String get errorCallBlockedMessage => 'You can\'t call this person.';

  @override
  String get errorCallCalleeUnavailableTitle => 'Person unreachable';

  @override
  String get errorCallCalleeUnavailableMessage =>
      'This person can\'t be called right now. Send them a message instead.';

  @override
  String get errorCallConversationClosedTitle => 'Conversation closed';

  @override
  String get errorCallConversationClosedMessage =>
      'This conversation is closed, calling is no longer possible.';

  @override
  String get errorConversationCounterpartDeletedTitle =>
      'Conversation unavailable';

  @override
  String get errorConversationCounterpartDeletedMessage =>
      'This member deleted their account, so you can no longer message them.';

  @override
  String get errorCallNotParticipantMessage =>
      'You\'re not part of this conversation.';

  @override
  String get errorCallProviderUnavailableTitle =>
      'Calling temporarily unavailable';

  @override
  String get errorCallProviderUnavailableMessage =>
      'The call couldn\'t be started. Try again in a moment.';

  @override
  String get errorCallsDisabledTitle => 'Calls unavailable';

  @override
  String get errorCallsDisabledMessage => 'Calls aren\'t available right now.';

  @override
  String get errorInvalidBidStatusTitle => 'Invalid parcel status';

  @override
  String get errorInvalidBidStatusMessage =>
      'The parcel\'s current status doesn\'t allow this.';

  @override
  String get errorUseConfirmDeliveryTitle => 'Confirm the delivery';

  @override
  String get errorUseConfirmDeliveryMessage =>
      'To finish, use the recipient\'s delivery confirmation screen.';

  @override
  String get errorQrNotReadyTitle => 'QR code not ready yet';

  @override
  String get errorQrNotReadyMessage =>
      'The QR code will be available once the sender has completed the payment.';

  @override
  String get errorDepartAlreadyScannedTitle => 'Departure already scanned';

  @override
  String get errorDepartAlreadyScannedMessage =>
      'This parcel\'s departure is already recorded. You can move on to the next step.';

  @override
  String get errorCodeNotGeneratedTitle => 'No code yet';

  @override
  String get errorCodeNotGeneratedMessage =>
      'No confirmation code has been generated for this delivery yet.';

  @override
  String get errorCodeExpiredTitle => 'Code expired';

  @override
  String get errorCodeExpiredMessage =>
      'This code has expired. Ask the sender to generate a new one.';

  @override
  String get errorTopupCodeNotFoundTitle => 'Unknown code';

  @override
  String get errorTopupCodeNotFoundMessage =>
      'This top-up code does not exist. Check the spelling.';

  @override
  String get errorTopupCodeExpiredTitle => 'Code expired';

  @override
  String get errorTopupCodeExpiredMessage =>
      'This top-up code is no longer valid.';

  @override
  String get errorTopupCodeExhaustedTitle => 'Code used up';

  @override
  String get errorTopupCodeExhaustedMessage =>
      'All uses of this code have already been taken.';

  @override
  String get errorTopupCodeAlreadyRedeemedTitle => 'Code already used';

  @override
  String get errorTopupCodeAlreadyRedeemedMessage =>
      'You have already used this code on your account.';

  @override
  String get errorTopupCodeRevokedTitle => 'Code disabled';

  @override
  String get errorTopupCodeRevokedMessage =>
      'This top-up code was disabled by the Yadony team.';

  @override
  String get errorTopupCodeTooManyAttemptsTitle => 'Too many attempts';

  @override
  String get errorTopupCodeTooManyAttemptsMessage =>
      'Too many wrong codes. Try again in an hour.';

  @override
  String get errorWalletRefundPendingTitle => 'Refund in progress';

  @override
  String get errorWalletRefundPendingMessage =>
      'A refund request is in progress for this currency. Try again once it is processed.';

  @override
  String get errorCodeIncorrectTitle => 'Incorrect code';

  @override
  String get errorCodeIncorrectMessage =>
      'The code you entered is incorrect. Check with the sender.';

  @override
  String get errorTripNotDepartedTitle => 'Trip not departed yet';

  @override
  String get errorTripNotDepartedMessage =>
      'Delivery can only be confirmed once the trip has departed. Please try again after the trip.';

  @override
  String get errorTooManyAttemptsTitle => 'Too many attempts';

  @override
  String get errorTooManyAttemptsMessage =>
      'You\'ve made too many attempts. Wait a few minutes before trying again.';

  @override
  String get errorTooManyRefreshesTitle => 'Limit reached';

  @override
  String get errorTooManyRefreshesMessage =>
      'You\'ve already refreshed the code several times. Wait before generating a new one.';

  @override
  String get errorInvalidTimestampTitle => 'Invalid timestamp';

  @override
  String get errorInvalidTimestampMessage =>
      'The scan\'s timestamp doesn\'t add up. Try again once you\'re online.';

  @override
  String get errorInvalidWindowTitle => 'Outside the time slot';

  @override
  String get errorInvalidWindowMessage =>
      'This isn\'t allowed outside the scheduled time slot.';

  @override
  String get errorAlreadyCancelledTitle => 'Already canceled';

  @override
  String get errorAlreadyCancelledMessage => 'This has already been canceled.';

  @override
  String get errorActiveTransactionsTitle => 'Can\'t do this';

  @override
  String get errorActiveTransactionsMessage =>
      'Some transactions are in progress. Finish or cancel them before continuing.';

  @override
  String get errorInvalidStatusTitle => 'Invalid status';

  @override
  String get errorInvalidStatusMessage =>
      'The current status doesn\'t allow this.';

  @override
  String get errorNotPendingDeletionTitle => 'No deletion requested';

  @override
  String get errorNotPendingDeletionMessage =>
      'There\'s no pending account deletion request.';

  @override
  String get errorAlreadyRatedTitle => 'Already rated';

  @override
  String get errorAlreadyRatedMessage =>
      'You\'ve already left a rating for this delivery.';

  @override
  String get errorRatingWindowExpiredTitle => 'Time\'s up';

  @override
  String get errorRatingWindowExpiredMessage =>
      'The time to rate this delivery has passed.';

  @override
  String get errorNegotiationCommissionChargeFailedTitle =>
      'Deal not confirmed';

  @override
  String get errorNegotiationCommissionChargeFailedMessage =>
      'We couldn\'t charge the service fee to the traveler, so the deal isn\'t confirmed. They\'ve just been asked to top up their wallet. Try again afterwards.';

  @override
  String get errorNegotiationNotAwaitingDepositTitle => 'No payment pending';

  @override
  String get errorNegotiationNotAwaitingDepositMessage =>
      'This conversation isn\'t waiting for a mobile money payment.';

  @override
  String get errorNegotiationDepositInFlightTitle => 'Payment being confirmed';

  @override
  String get errorNegotiationDepositInFlightMessage =>
      'Your provider is still processing the payment. Please wait a moment.';

  @override
  String get errorNegotiationTravelerCannotReceiveMobileMoneyTitle =>
      'Mobile money unavailable';

  @override
  String get errorNegotiationTravelerCannotReceiveMobileMoneyMessage =>
      'The traveler can\'t receive mobile money payouts in this currency. Choose another payment method.';

  @override
  String get errorBidNotNegotiatedTitle => 'Nothing to pay here';

  @override
  String get errorBidNotNegotiatedMessage =>
      'This parcel didn\'t come from a price negotiation, so there\'s no payment to start from this screen.';

  @override
  String get errorBidNotAwaitingPaymentTitle => 'Deal can\'t be paid';

  @override
  String get errorBidNotAwaitingPaymentMessage =>
      'This negotiation isn\'t waiting for a card payment. Open it again to see where it stands.';

  @override
  String get errorBidNotPendingTitle => 'Request no longer available';

  @override
  String get errorBidNotPendingMessage =>
      'This request isn\'t waiting for an answer anymore: it was cancelled, declined or has expired. No commission was charged. Refresh to see its latest status.';

  @override
  String get errorBidAlreadyPaidTitle => 'Already paid';

  @override
  String get errorBidAlreadyPaidMessage =>
      'This parcel is already paid. Refresh to see its latest status.';

  @override
  String get errorPaymentAlreadyCompletedTitle => 'Already paid';

  @override
  String get errorPaymentAlreadyCompletedMessage =>
      'This parcel is already paid. Find it in My parcels to follow what happens next.';

  @override
  String get errorTravelerStripeInvalidTitle => 'Traveler not set up';

  @override
  String get errorTravelerStripeInvalidMessage =>
      'The traveler hasn\'t finished setting up their payments. Card payment isn\'t possible for now. Contact them from the conversation.';

  @override
  String get errorPaymentMethodTravelerInsufficientFundsCashTitle =>
      'Insufficient balance';

  @override
  String get errorPaymentMethodTravelerInsufficientFundsCashMessage =>
      'Your wallet doesn\'t have enough funds to pay the Yadony service fee for a cash payment. Top it up or add a card.';

  @override
  String get errorPaymentMethodNoCommissionCardTitle => 'Card required';

  @override
  String get errorPaymentMethodNoCommissionCardMessage =>
      'Add a card for the service fee first, so you can pay in cash when your balance is too low.';

  @override
  String get errorPaymentMethodNotInAvailableSetTitle =>
      'Payment method not offered';

  @override
  String get errorPaymentMethodNotInAvailableSetMessage =>
      'This payment method isn\'t available for this offer. Choose another one.';

  @override
  String get errorPaymentMethodMobileMoneyCapabilityRequiredTitle =>
      'Mobile money unavailable';

  @override
  String get errorPaymentMethodMobileMoneyCapabilityRequiredMessage =>
      'The traveler doesn\'t have a mobile money payout account in this currency.';

  @override
  String get errorWalletTopupStripeErrorTitle => 'Top-up unavailable';

  @override
  String get errorWalletTopupStripeErrorMessage =>
      'We couldn\'t set up the top-up. Try again in a moment.';

  @override
  String get errorTopupAmountOutOfRangeTitle => 'Amount out of range';

  @override
  String get errorTopupAmountOutOfRangeMessage =>
      'This amount is outside the allowed top-up limits. Adjust the amount and try again.';

  @override
  String get errorTopupAlreadyPendingTitle => 'Top-up already in progress';

  @override
  String get errorTopupAlreadyPendingMessage =>
      'A top-up is already in progress. Approve it on your phone, or wait for it to expire before starting a new one.';

  @override
  String get errorTopupPhoneRequiredTitle => 'Phone number missing';

  @override
  String get errorTopupPhoneRequiredMessage =>
      'Enter the number that will pay for the top-up.';

  @override
  String get errorTopupPhoneUnsupportedTitle => 'Number not supported';

  @override
  String get errorTopupPhoneUnsupportedMessage =>
      'This number can\'t be used for a mobile money top-up. Check it or try another number.';

  @override
  String get errorTopupNotFoundTitle => 'Top-up not found';

  @override
  String get errorTopupNotFoundMessage =>
      'This top-up no longer exists or its link has expired.';

  @override
  String get errorPaymentMethodUnavailableForCurrencyTitle =>
      'Payment method unavailable';

  @override
  String get errorPaymentMethodUnavailableForCurrencyMessage =>
      'This payment method isn\'t offered in this trip\'s currency.';

  @override
  String get errorUnsupportedCurrencyTitle => 'Currency not supported';

  @override
  String get errorUnsupportedCurrencyMessage =>
      'This currency isn\'t available yet. Check your account currency in Settings.';

  @override
  String get errorContactEmailRequiredTitle => 'Email address required';

  @override
  String get errorContactEmailRequiredMessage =>
      'To create your payment account, Stripe needs an email address. Add one to your account, then come back here.';

  @override
  String get errorAccountTokenRequiredTitle => 'Update required';

  @override
  String get errorAccountTokenRequiredMessage =>
      'To turn on card payments from your country, update Yadony to the latest version, then try again.';

  @override
  String get errorStripeAccountCreationRejectedTitle =>
      'Payment account refused';

  @override
  String get errorStripeAccountCreationRejectedMessage =>
      'Stripe could not create your payment account with the information sent. Check your email address and your identity, then try again. If it keeps happening, contact support.';

  @override
  String get errorStripeAccountTokenFailedTitle => 'Could not reach Stripe';

  @override
  String get errorStripeAccountTokenFailedMessage =>
      'We could not send your details to Stripe. Check your connection, then try again.';

  @override
  String get errorStripeAccountRequiredTitle => 'Stripe account needed';

  @override
  String get errorStripeAccountRequiredMessage =>
      'Your payment account hasn\'t been created yet. Tap the button again to start setting it up.';

  @override
  String get errorStripeAccountInvalidTitle => 'Invalid payment account';

  @override
  String get errorStripeAccountInvalidMessage =>
      'Your payment account is no longer valid. Tap the button again to create a new one.';

  @override
  String get errorStripeErrorTitle => 'Payment declined';

  @override
  String get errorStripeErrorMessage =>
      'The payment couldn\'t be processed. Check your card or try again in a moment.';

  @override
  String get errorGoogleTimeoutTitle => 'Service unavailable';

  @override
  String get errorGoogleTimeoutMessage =>
      'The location service is slow to respond. Try again in a few seconds.';

  @override
  String get errorOtpInvalidTitle => 'Invalid code';

  @override
  String get errorOtpInvalidMessage =>
      'The code you entered is incorrect or has already been used. Check the code you received by email.';

  @override
  String get errorOtpExpiredTitle => 'Code expired';

  @override
  String get errorOtpExpiredMessage =>
      'This code has expired. Go back and request a new one.';

  @override
  String get errorOtpAttemptsExceededTitle => 'Too many attempts';

  @override
  String get errorOtpAttemptsExceededMessage =>
      'Too many incorrect attempts. Wait a few minutes. Requesting a new code won\'t unlock it.';

  @override
  String get errorEmailAlreadyExistsTitle => 'Email already in use';

  @override
  String get errorEmailAlreadyExistsMessage =>
      'This email address is already linked to another account.';

  @override
  String get errorEmailAlreadySetTitle => 'Email already set';

  @override
  String get errorEmailAlreadySetMessage =>
      'An email address is already linked to this account and can\'t be replaced.';

  @override
  String get errorRateLimitTitle => 'Too many codes requested';

  @override
  String get errorRateLimitMessage =>
      'You\'ve requested several codes in a row. Wait a few minutes before asking for another one.';

  @override
  String get errorEmailServiceErrorTitle => 'Couldn\'t send';

  @override
  String get errorEmailServiceErrorMessage =>
      'The email couldn\'t be sent. Check the address you entered and try again.';

  @override
  String get errorFirebaseErrorTitle => 'Can\'t sign in';

  @override
  String get errorFirebaseErrorMessage =>
      'Sign-in couldn\'t be completed. Try again in a moment.';

  @override
  String get errorPromoNotFoundTitle => 'Promo code not found';

  @override
  String get errorPromoNotFoundMessage =>
      'This promo code doesn\'t exist. Check what you entered and try again. A referral code goes in at sign-up or under Profile › “I have a referral code”.';

  @override
  String get errorPromoExpiredTitle => 'Promo code expired';

  @override
  String get errorPromoExpiredMessage =>
      'This promo code isn\'t valid (expired or not active yet).';

  @override
  String get errorPromoLimitReachedTitle => 'Promo code used up';

  @override
  String get errorPromoLimitReachedMessage =>
      'This promo code has reached its usage limit (overall or per user).';

  @override
  String get errorPromoNotEligibleTitle => 'Promo code doesn\'t apply';

  @override
  String get errorPromoNotEligibleMessage =>
      'This promo code isn\'t available for your profile.';

  @override
  String get errorReferralCodeNotFoundTitle => 'Code not found';

  @override
  String get errorReferralCodeNotFoundMessage =>
      'This referral code doesn\'t exist. Check what you entered and try again.';

  @override
  String get errorSelfReferralTitle => 'Self-referral not allowed';

  @override
  String get errorSelfReferralMessage =>
      'You can\'t use your own referral code.';

  @override
  String get errorAlreadyReferredTitle => 'Code already used';

  @override
  String get errorAlreadyReferredMessage =>
      'You\'ve already used a referral code.';

  @override
  String get errorReferralInvitationNotFoundTitle => 'Invitation not found';

  @override
  String get errorReferralInvitationNotFoundMessage =>
      'This invitation no longer exists. Refresh the Referral page.';

  @override
  String get errorReferralRewardAlreadyChosenTitle => 'Reward already chosen';

  @override
  String get errorReferralRewardAlreadyChosenMessage =>
      'You\'ve already chosen the reward for this invitation.';

  @override
  String get errorReferralRewardNotAvailableTitle => 'Reward not available yet';

  @override
  String get errorReferralRewardNotAvailableMessage =>
      'It unlocks when your referral\'s first parcel is delivered.';

  @override
  String get errorReferralRewardChoiceInvalidTitle => 'Choice not possible';

  @override
  String get errorReferralRewardChoiceInvalidMessage =>
      'This reward isn\'t offered. Pick another option.';

  @override
  String get errorPromoNotOwnerTitle => 'Personal code';

  @override
  String get errorPromoNotOwnerMessage =>
      'This code is reserved for the account that received it as a referral reward.';

  @override
  String get errorUserNotFoundTitle => 'User not found';

  @override
  String get errorUserNotFoundMessage => 'This user account no longer exists.';

  @override
  String get errorOfflineTitle => 'No connection';

  @override
  String get errorOfflineMessage =>
      'Check your internet connection and try again. Your offline scans will sync when you\'re back online.';

  @override
  String get errorTimeoutTitle => 'The server is taking a while';

  @override
  String get errorTimeoutMessage =>
      'The request took too long. Try again in a few seconds.';

  @override
  String get errorPhotoQuotaTitle => 'Photo limit reached';

  @override
  String get errorPhotoQuotaMessage =>
      'You\'ve reached today\'s photo limit. Try again tomorrow.';

  @override
  String get errorTrackingPhotoLimitMessage =>
      'This parcel already has the maximum number of tracking photos.';

  @override
  String get errorFileTooLargeMessage => 'Image too large (5 MB maximum).';

  @override
  String get errorImageTooLargeTitle => 'Image rejected';

  @override
  String get errorImageTooLargeMessage => 'Image too large.';

  @override
  String get trackingPhotoDropped =>
      'Step saved without a photo: the server rejected the photo.';

  @override
  String get errorRateLimitedTitle => 'Too many requests';

  @override
  String get errorRateLimitedMessage =>
      'You\'ve made too many requests in a short time. Wait a moment before trying again.';

  @override
  String get errorServerErrorTitle => 'Server error';

  @override
  String get errorServerErrorMessage =>
      'Something went wrong on our side. We\'re looking into it. Try again in a moment.';

  @override
  String get errorServiceUnavailableTitle => 'Service unavailable';

  @override
  String get errorServiceUnavailableMessage =>
      'Service temporarily unavailable, please try again in a moment.';

  @override
  String get errorCancelledTitle => 'Action canceled';

  @override
  String get errorCancelledMessage => 'The action was canceled.';

  @override
  String get errorNotFoundTitle => 'Not found';

  @override
  String get errorNotFoundMessage =>
      'This item can\'t be found or has been deleted.';

  @override
  String get errorValidationTitle => 'Invalid information';

  @override
  String get errorValidationMessage =>
      'Check the information you entered and try again.';

  @override
  String get errorInvalidPriceMessage =>
      'Enter a price per kg above 0, or choose the price grid.';

  @override
  String get errorConflictTitle => 'Can\'t do this';

  @override
  String get errorConflictMessage => 'The current status doesn\'t allow this.';

  @override
  String get errorStorageTitle => 'Storage unavailable';

  @override
  String get errorStorageMessage =>
      'Can\'t access local storage. Restart the app.';

  @override
  String get errorNetworkTitle => 'Network error';

  @override
  String get errorNetworkMessage =>
      'Something went wrong. Check your connection and try again.';

  @override
  String get errorGenericTitle => 'Something went wrong';

  @override
  String get errorGenericMessage =>
      'Try again in a moment. If the problem continues, contact support.';

  @override
  String get networkFallbackSessionExpired => 'Session expired';

  @override
  String get networkFallbackAccessDenied => 'Access denied';

  @override
  String get networkFallbackNotFound => 'Resource not found';

  @override
  String get networkFallbackConflict => 'Conflict';

  @override
  String get networkFallbackInvalidData => 'Invalid information';

  @override
  String get networkFallbackInvalidRequest => 'Invalid request';

  @override
  String get networkFallbackTooManyAttempts => 'Too many attempts';

  @override
  String get networkFallbackServerError => 'Server error';

  @override
  String get networkFallbackNetworkError => 'Network error';

  @override
  String get countryNameDe => 'Germany';

  @override
  String get countryNameAt => 'Austria';

  @override
  String get countryNameBe => 'Belgium';

  @override
  String get countryNameCy => 'Cyprus';

  @override
  String get countryNameHr => 'Croatia';

  @override
  String get countryNameEs => 'Spain';

  @override
  String get countryNameEe => 'Estonia';

  @override
  String get countryNameFi => 'Finland';

  @override
  String get countryNameFr => 'France';

  @override
  String get countryNameGr => 'Greece';

  @override
  String get countryNameIe => 'Ireland';

  @override
  String get countryNameIt => 'Italy';

  @override
  String get countryNameLv => 'Latvia';

  @override
  String get countryNameLt => 'Lithuania';

  @override
  String get countryNameLu => 'Luxembourg';

  @override
  String get countryNameMt => 'Malta';

  @override
  String get countryNameNl => 'Netherlands';

  @override
  String get countryNamePt => 'Portugal';

  @override
  String get countryNameGb => 'United Kingdom';

  @override
  String get countryNameSk => 'Slovakia';

  @override
  String get countryNameSi => 'Slovenia';

  @override
  String get countryNameCh => 'Switzerland';

  @override
  String get countryNameCa => 'Canada';

  @override
  String get countryNameUs => 'United States';

  @override
  String get countryNameBj => 'Benin';

  @override
  String get countryNameBf => 'Burkina Faso';

  @override
  String get countryNameCi => 'Côte d\'Ivoire';

  @override
  String get countryNameGw => 'Guinea-Bissau';

  @override
  String get countryNameMl => 'Mali';

  @override
  String get countryNameNe => 'Niger';

  @override
  String get countryNameSn => 'Senegal';

  @override
  String get countryNameTg => 'Togo';

  @override
  String get countryNameCm => 'Cameroon';

  @override
  String get countryNameCf => 'Central African Republic';

  @override
  String get countryNameCg => 'Congo';

  @override
  String get countryNameGa => 'Gabon';

  @override
  String get countryNameGq => 'Equatorial Guinea';

  @override
  String get countryNameTd => 'Chad';

  @override
  String get countryZoneEurope => 'Europe';

  @override
  String get countryZoneNorthAmerica => 'North America';

  @override
  String get countryZoneWestAfrica => 'West Africa';

  @override
  String get countryZoneCentralAfrica => 'Central Africa';

  @override
  String get errorGuestSessionFailedTitle => 'Browsing unavailable';

  @override
  String get errorGuestSessionFailedMessage =>
      'Couldn\'t start browsing without an account. Check your connection.';

  @override
  String get authCountrySaveError => 'Couldn\'t save your country. Try again.';

  @override
  String get authCountryChoiceSaveError =>
      'Couldn\'t save your choice. Try again.';

  @override
  String get authUserFallbackName => 'User';

  @override
  String get authBiometricUnlockReason =>
      'Unlock Yadony to access your account';

  @override
  String get authMethodIllustrationLabel =>
      'Yadony traveler holding a secured parcel';

  @override
  String get authMethodSecureBadge => 'Secure';

  @override
  String get authMethodTitle => 'Sign in with confidence';

  @override
  String get authMethodSubtitle =>
      'Your messages, your payment and your parcel tracking are protected at every step.';

  @override
  String get authMethodContinueWithApple => 'Continue with Apple';

  @override
  String get authMethodContinueWithEmail => 'Continue with email';

  @override
  String get authMethodContinueWithPhone => 'Continue with phone';

  @override
  String get authMethodContinueWithGoogle => 'Continue with Google';

  @override
  String get authMethodOr => 'OR';

  @override
  String get authMethodGuestSemantics =>
      'Browse without an account. Access limited to search. Sign-in required to post, contact, book or pay.';

  @override
  String get authMethodBrowseWithoutAccount => 'Browse without an account';

  @override
  String get authMethodGuestNotice =>
      'Limited access: search only. Sign-in required to post, contact, book or pay.';

  @override
  String get authLegalPrefix => 'I accept the ';

  @override
  String get authLegalTermsLink => 'Terms of Use';

  @override
  String get authLegalMiddle => ' and the ';

  @override
  String get authLegalPrivacyLink => 'Privacy Policy';

  @override
  String get authLegalZeroTolerance =>
      '. Objectionable content and abusive users are not tolerated. Such content is removed and its author banned.';

  @override
  String get authTermsRequired =>
      'Tick the box to accept the terms before continuing.';

  @override
  String get authTermsCheckboxSemantics =>
      'Accept the Terms of Use and Privacy Policy';

  @override
  String get authEmailStepLabel => 'Email';

  @override
  String get authEmailTitle => 'Your email address';

  @override
  String get authEmailBody => 'Enter your email address to get a sign-in code.';

  @override
  String get authEmailFootnote =>
      'We protect your access without sharing your email with travelers.';

  @override
  String get authEmailHint => 'example@email.com';

  @override
  String get authEmailSpamHint =>
      'Check your spam folder if you don\'t get the code.';

  @override
  String get authEmailSendCode => 'Send code';

  @override
  String get authEmailPreferSms => 'Prefer SMS?';

  @override
  String get authPhoneDialCodeTitle => 'Country code';

  @override
  String get authPhoneStepLabel => 'Phone';

  @override
  String get authPhoneTitle => 'Your number';

  @override
  String get authPhoneBody =>
      'We\'ll text you a 6-digit code to check that it\'s really you.';

  @override
  String get authPhoneFootnote =>
      'Your number is only used to secure your account and your Yadony messages.';

  @override
  String get authPhoneNumberLabel => 'Phone number';

  @override
  String get authPhoneEnterNumber => 'Enter your number';

  @override
  String get authPhoneNumberTooShort => 'Number too short';

  @override
  String get authPhoneGetSmsCode => 'Get SMS code';

  @override
  String get authPhoneContinueWithEmail => 'Continue with an email address';

  @override
  String get authPhoneSmsBlockedOtherMethod => 'See options';

  @override
  String get authOtpEnterSixDigits => 'Enter the 6-digit code';

  @override
  String get authOtpSessionExpired => 'Session expired, please start again';

  @override
  String get authOtpEmailVerified => 'Email verified!';

  @override
  String get authOtpPhoneAdded => 'Number added!';

  @override
  String get authOtpStepEmail => 'Email code';

  @override
  String get authOtpStepSms => 'SMS code';

  @override
  String get authOtpEmailTitle => 'Got the code?';

  @override
  String get authOtpPhoneTitle => 'Enter the code';

  @override
  String authOtpCodeSentTo(String contact) {
    return 'Code sent to $contact';
  }

  @override
  String authOtpCodeSentToPhone(String contact) {
    return 'Code sent to $contact';
  }

  @override
  String get authOtpFootnote =>
      'The code expires quickly to keep your Yadony account protected.';

  @override
  String authOtpResendIn(int seconds) {
    return 'Resend code ($seconds s)';
  }

  @override
  String get authOtpResend => 'Resend code';

  @override
  String get authOtpVerify => 'Verify';

  @override
  String get authDialCodeSearchHint => 'Search for a country or code';

  @override
  String get authDialCodeNoMatch => 'No matching country';

  @override
  String get authFlowIllustrationLabel => 'Secure Yadony sign-in';

  @override
  String get authFlowProtectedBadge => 'Protected sign-in';

  @override
  String get authFlowSkipForNow => 'Skip for now';

  @override
  String get profileBasicsEyebrow => 'Optional';

  @override
  String get profileBasicsTitle => 'Let\'s get acquainted';

  @override
  String get profileBasicsBody =>
      'Your first name is visible to other members. Your country sets up payments. You can fill everything in later.';

  @override
  String get profileBasicsFirstNameLabel => 'First name';

  @override
  String get profileBasicsLastNameLabel => 'Last name';

  @override
  String get profileBasicsCountryLabel => 'Country of residence';

  @override
  String get profileBasicsCountryPrefilledHint =>
      'Suggested from your phone number. You can change it.';

  @override
  String get profileBasicsSaveError =>
      'We couldn\'t save this right now. Try again or skip this step.';

  @override
  String get referralAutoAppliedMessage => 'Referral code applied.';

  @override
  String get referralSignupEyebrow => 'Optional';

  @override
  String get referralSignupTitle => 'Got a referral code?';

  @override
  String get referralSignupBody =>
      'Enter the code of the person who invited you to get a welcome code.';

  @override
  String get referralSignupFootnote =>
      'You can skip this step and enter a code later from your profile.';

  @override
  String get referralSignupCodeLabel => 'Referral code';

  @override
  String get referralSignupCodeHint => 'E.g. JEAN0234';

  @override
  String get referralSignupApply => 'Apply code';

  @override
  String get referralSignupSkip => 'Skip';

  @override
  String get authRequiredTitle => 'Sign-in required';

  @override
  String get authRequiredSignIn => 'Sign in';

  @override
  String get authRequiredKeepExploring => 'Keep exploring';

  @override
  String get authRequiredFreeSearchTitle => 'Browse freely';

  @override
  String get authRequiredFreeSearchBody =>
      'You can browse parcel requests and compare trips.';

  @override
  String get authRequiredProtectedTitle => 'Protected actions';

  @override
  String get authRequiredOfferSubtitle => 'Sign in to offer your trip safely.';

  @override
  String get authRequiredOfferBody =>
      'Signing in protects messages, offers and parcel tracking.';

  @override
  String get authRequiredReportSubtitle => 'Sign in to report a listing.';

  @override
  String get authRequiredReportBody =>
      'Reports are tied to an account to prevent abuse and better protect the community.';

  @override
  String get authRequiredExploreSubtitle => 'Sign in to use this action.';

  @override
  String get authRequiredExploreBody =>
      'Posting, contacting, booking or paying requires a Yadony account.';

  @override
  String get authOnboardingHandoffEyebrow => 'Step 1';

  @override
  String get authOnboardingHandoffTitle => 'Get your parcel ready.';

  @override
  String get authOnboardingHandoffSubtitle =>
      'Enter the destination and parcel size, then find an available traveler.';

  @override
  String get authOnboardingHandoffStep1Title => 'Create the listing';

  @override
  String get authOnboardingHandoffStep1Subtitle =>
      'Departure, arrival, parcel size.';

  @override
  String get authOnboardingHandoffStep2Title => 'Choose a traveler';

  @override
  String get authOnboardingHandoffStep2Subtitle =>
      'Profile, trip and availability.';

  @override
  String get authOnboardingHandoffStep3Title => 'Drop off the parcel';

  @override
  String get authOnboardingHandoffStep3Subtitle =>
      'The journey starts with the scan.';

  @override
  String get authOnboardingSecurityEyebrow => 'Security';

  @override
  String get authOnboardingSecurityTitle => 'Every drop-off is safeguarded.';

  @override
  String get authOnboardingSecuritySubtitle =>
      'Yadony protects profiles, payments and every key step of the parcel\'s journey.';

  @override
  String get authOnboardingChipVerifiedIdentity => 'Verified identity';

  @override
  String get authOnboardingChipPaymentOnHold => 'Payment on hold';

  @override
  String get authOnboardingChipTrackingQr => 'Tracking QR code';

  @override
  String get authOnboardingChipProofOfDropOff => 'Proof of drop-off';

  @override
  String get authOnboardingTrackingEyebrow => 'Real time';

  @override
  String get authOnboardingTrackingTitle => 'Keep track of your parcel.';

  @override
  String get authOnboardingTrackingSubtitle =>
      'Tracking moves forward at every step, from handover to the traveler until delivery.';

  @override
  String get authOnboardingTrackingStep1Title => 'Dropped off';

  @override
  String get authOnboardingTrackingStep1Subtitle =>
      'The parcel is handed to the traveler.';

  @override
  String get authOnboardingTrackingStep2Title => 'On the way';

  @override
  String get authOnboardingTrackingStep2Subtitle =>
      'The traveler can check in along the way.';

  @override
  String get authOnboardingTrackingStep3Title => 'Delivery';

  @override
  String get authOnboardingTrackingStep3Subtitle =>
      'The recipient\'s confirmation ends the trip.';

  @override
  String get authOnboardingDestinationsEyebrow => 'Destinations';

  @override
  String get authOnboardingDestinationsTitle => 'Your parcels go further.';

  @override
  String get authOnboardingDestinationsSubtitle =>
      'Yadony connects available countries with travelers already making the trip.';

  @override
  String get authOnboardingDestinationsStep6Title => 'Hand over on arrival';

  @override
  String get authOnboardingDestinationsStep6Subtitle =>
      'The recipient confirms receipt.';

  @override
  String get authOnboardingDestinationsStep7Title => 'Release the payment';

  @override
  String get authOnboardingDestinationsStep7Subtitle =>
      'The traveler gets paid once delivery succeeds.';

  @override
  String get authOnboardingChipAfrica => 'Africa';

  @override
  String get authOnboardingChipAvailableCountries => 'Available countries';

  @override
  String get authOnboardingImageLabel => 'Yadony onboarding scene';

  @override
  String get authOnboardingSkip => 'Skip';

  @override
  String get authOnboardingRouteDropOff => 'Drop-off';

  @override
  String get authOnboardingRouteDeparture => 'Departure';

  @override
  String get authOnboardingRouteTransit => 'In transit';

  @override
  String get authOnboardingRouteArrival => 'Arrival';

  @override
  String get authOnboardingRouteDelivery => 'Delivery';

  @override
  String get authOnboardingGetStarted => 'Get started';

  @override
  String get authOnboardingNext => 'Next';

  @override
  String get authOnboardingLegalPrefix => 'By continuing, you agree to our ';

  @override
  String get authOnboardingLegalTermsLink => 'Terms of Use';

  @override
  String get authOnboardingLegalMiddle => ' and our ';

  @override
  String get authOnboardingLegalPrivacyLink => 'Privacy Policy';

  @override
  String get authCountryTitle => 'Which country do you live in?';

  @override
  String get authCountrySubtitle =>
      'We\'ll adapt the currency, trips and availability to your country.';

  @override
  String get authCountryFieldLabel => 'Country';

  @override
  String get authCountryFieldHint => 'E.g. Senegal, France, Canada';

  @override
  String get authCountryFieldHelper =>
      'Type your country, then pick a suggestion.';

  @override
  String get authCountrySaving => 'Saving country...';

  @override
  String get authCountryDeleteDialogTitle => 'Permanently delete the account?';

  @override
  String get authCountryDeleteDialogMessage =>
      'Your Yadony account and all related data will be deleted. This action cannot be undone.';

  @override
  String get authCountryDeleteDialogConfirm => 'Confirm deletion';

  @override
  String get authCountryUnavailableTitle =>
      'Yadony isn\'t available in this country yet';

  @override
  String get authCountryUnavailableBody =>
      'You can continue to send parcels. Trips and carrying parcels won\'t be available from this account.';

  @override
  String get authCountryContinueAsSender => 'Continue and send parcels';

  @override
  String get authCountryDeleteAccount => 'Delete my account';

  @override
  String authCountryOptionSavingLabel(String country, String currency) {
    return 'Selected country: $country, currency $currency. Saving.';
  }

  @override
  String authCountryOptionSelectLabel(String country, String currency) {
    return 'Select $country, currency $currency';
  }

  @override
  String get authConsentAccept => 'Accept';

  @override
  String get authConsentTitle => 'One last thing';

  @override
  String get authConsentBody =>
      'To improve Yadony, we\'d like to measure how the app is used and record the screen in an anonymised way. Photos, the fields you fill in, and the payment, identity, messaging and sign-in screens are never recorded. It\'s optional.';

  @override
  String get authConsentFootnote =>
      'Never your payments, identity or phone number. You can change your mind in Settings.';

  @override
  String get authConsentPointScreens => 'Screens visited and features used';

  @override
  String get authConsentPointGestures =>
      'Screen recording, without photos or filled-in fields, to spot what gets in the way';

  @override
  String get authConsentPointNeverPersonal =>
      'Never your payments, bank cards, identity or messages';

  @override
  String get authConsentPointChangeAnytime =>
      'Can be changed anytime in Settings';

  @override
  String get authConsentDecline => 'No thanks';

  @override
  String get consentSheetTitle => 'Help us improve Yadony';

  @override
  String get consentSheetBody =>
      'We measure how the app is used so we can fix what gets in the way. No data is sold. Until you answer, nothing is measured.';

  @override
  String get consentSheetDecline => 'Decline';

  @override
  String get authLocalSwitchAccountTitle => 'Switch account?';

  @override
  String get authLocalSwitchAccountMessage =>
      'You\'ll be signed out of this account. You\'ll need to sign in again and set up a new PIN.';

  @override
  String get authLocalOtherAccount => 'Other account';

  @override
  String get authLocalEnterPin => 'Enter your PIN';

  @override
  String get authLocalLastAttempt => 'Last attempt before lockout';

  @override
  String authLocalAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attempts left',
      one: '$count attempt left',
    );
    return '$_temp0';
  }

  @override
  String authLocalRetryIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Try again in $seconds seconds',
      one: 'Try again in $seconds second',
    );
    return '$_temp0';
  }

  @override
  String get countryNameCd => 'DR Congo';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonClearFilters => 'Clear filters';

  @override
  String get parcelSizeSmall => 'Small';

  @override
  String get parcelSizeMedium => 'Medium';

  @override
  String get parcelSizeLarge => 'Large';

  @override
  String get cityClearCity => 'Clear city';

  @override
  String get cityChooseCity => 'Choose a city';

  @override
  String get cityChooseFromList => 'Choose a city from the list';

  @override
  String get cityRecentSection => 'Recent';

  @override
  String get cityDepartureLabel => 'Departure';

  @override
  String get cityArrivalLabel => 'Arrival';

  @override
  String get citySwapLabel => 'Swap departure and arrival';

  @override
  String get shellTabActivity => 'Activity';

  @override
  String get shellTabSearch => 'Search';

  @override
  String get shellTabMessages => 'Messages';

  @override
  String get shellTabProfile => 'Profile';

  @override
  String get shellOrbTracking => 'Tracking';

  @override
  String get shellPlaceholderConfirmPayment => 'Confirm payment';

  @override
  String get shellPlaceholderAdmin => 'Admin';

  @override
  String get shellRequestsTitle => 'Requests';

  @override
  String get shellPrivacyPolicyTitle => 'Privacy Policy';

  @override
  String homeCorridorFrom(String dep) {
    return 'From $dep';
  }

  @override
  String homeCorridorTo(String arr) {
    return 'To $arr';
  }

  @override
  String get homeCorridorAll => 'All routes';

  @override
  String get homePullToList => 'Pull up to see the list';

  @override
  String homePullToTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pull up to see the $count travelers',
      one: 'Pull up to see the traveler',
    );
    return '$_temp0';
  }

  @override
  String homePullToParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pull up to see the $count parcels',
      one: 'Pull up to see the parcel',
    );
    return '$_temp0';
  }

  @override
  String get homePullToMap => 'Pull down to see the map';

  @override
  String homeCrossParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels are looking for a traveler',
      one: '$count parcel is looking for a traveler',
    );
    return '$_temp0';
  }

  @override
  String homeCrossParcelsRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels are looking for a traveler on $dep → $arr',
      one: '$count parcel is looking for a traveler on $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeCrossParcelsFrom(int count, String dep) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels are looking for a traveler from $dep',
      one: '$count parcel is looking for a traveler from $dep',
    );
    return '$_temp0';
  }

  @override
  String homeCrossParcelsTo(int count, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels are looking for a traveler to $arr',
      one: '$count parcel is looking for a traveler to $arr',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers are traveling',
      one: '$count traveler is traveling',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelersRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers are traveling on $dep → $arr',
      one: '$count traveler is traveling on $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelersFrom(int count, String dep) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers are traveling from $dep',
      one: '$count traveler is traveling from $dep',
    );
    return '$_temp0';
  }

  @override
  String homeCrossTravelersTo(int count, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers are traveling to $arr',
      one: '$count traveler is traveling to $arr',
    );
    return '$_temp0';
  }

  @override
  String homeAlertTrip(String dep, String arr) {
    return 'Alert me when a trip appears on $dep → $arr';
  }

  @override
  String homeAlertParcel(String dep, String arr) {
    return 'Alert me when a parcel appears on $dep → $arr';
  }

  @override
  String get homeLocateError => 'Couldn\'t find your location. Try again.';

  @override
  String get homeMaxWeightTitle => 'Max parcel weight';

  @override
  String get homeParcelSizeTitle => 'Parcel size';

  @override
  String homeListTravelersNearby(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers nearby',
      one: '$count traveler nearby',
    );
    return '$_temp0';
  }

  @override
  String homeListTravelersRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers for $dep → $arr',
      one: '$count traveler for $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeListTravelersCorridor(int count, String corridor) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers · $corridor',
      one: '$count traveler · $corridor',
    );
    return '$_temp0';
  }

  @override
  String homeListParcelsMatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matching parcels',
      one: '$count matching parcel',
    );
    return '$_temp0';
  }

  @override
  String homeListParcelsRoute(int count, String dep, String arr) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels to carry for $dep → $arr',
      one: '$count parcel to carry for $dep → $arr',
    );
    return '$_temp0';
  }

  @override
  String homeListParcelsCorridor(int count, String corridor) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels to carry · $corridor',
      one: '$count parcel to carry · $corridor',
    );
    return '$_temp0';
  }

  @override
  String get homeListSubtitleNoTraveler => 'No one is offering this trip yet';

  @override
  String get homeListSubtitleTravelersCanCarry => 'They can carry your parcel';

  @override
  String get homeListSubtitleActiveTripsUnknown => 'With your active trips';

  @override
  String homeListSubtitleActiveTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'With your $count active trips',
      one: 'With your active trip',
    );
    return '$_temp0';
  }

  @override
  String get homeListSubtitleNoRequest => 'No parcel requests yet';

  @override
  String get homeListSubtitleYouCanCarry => 'You can carry them on your trip';

  @override
  String get homeSort => 'Sort';

  @override
  String get homeConnectionErrorTitle => 'Can\'t connect';

  @override
  String get homeRequestsLoadError =>
      'Couldn\'t load parcel requests. Check your connection and try again.';

  @override
  String get homeEmptyParcelsFiltered => 'No parcels match these filters';

  @override
  String get homeEmptyParcelsSoon => 'No parcel requests yet';

  @override
  String get homeEmptyParcelsFilteredHint =>
      'Change or remove your filters to see more parcel requests.';

  @override
  String get homeEmptyParcelsSoonHint =>
      'Requests posted by senders will appear here. Check back a little later.';

  @override
  String get homeTripsLoadError =>
      'Couldn\'t load trips. Check your connection and try again.';

  @override
  String get homeEmptyTravelersNearby => 'No travelers nearby';

  @override
  String get homeEmptyTravelersFiltered => 'No travelers match these filters';

  @override
  String get homeEmptyTravelersRoute => 'No travelers on this route';

  @override
  String get homeEmptyNearbyHint => 'Widen your area or turn off “Near me”';

  @override
  String get homeEmptyTravelersFilteredHint =>
      'Change your filters to see more travelers.';

  @override
  String get homeEmptyTravelersRouteHint =>
      'New trips are posted every day. Check back soon.';

  @override
  String get homeMapButton => 'Map';

  @override
  String get homeListButton => 'List';

  @override
  String get homeMapNoTripsInZoneTitle => 'No trips in this area';

  @override
  String get homeMapNoTripsInZoneHint => 'Move the map or show all trips.';

  @override
  String get homeMapSeeAllTrips => 'See all trips';

  @override
  String homeNearMeWiden(int km) {
    return 'Widen to $km km';
  }

  @override
  String get homeNearMeDisable => 'Turn off “Near me”';

  @override
  String homeNearMeChip(int km) {
    return 'Near me · $km km';
  }

  @override
  String get homeMapSummaryClose => 'Close trip preview';

  @override
  String homeRadiusKm(int km) {
    return 'Radius · $km km';
  }

  @override
  String get homeDepartureDateTitle => 'Departure date';

  @override
  String get commonDateToday => 'Today';

  @override
  String get commonDateThisWeek => 'This week';

  @override
  String get commonDateThisMonthLong => 'This month';

  @override
  String get homeChoosePeriod => 'Choose a period';

  @override
  String get homeMinRatingTitle => 'Minimum rating';

  @override
  String get homeRatingOnlyFive => '★ 5.0 only';

  @override
  String homeRatingAndUp(String rating) {
    return '★ $rating and up';
  }

  @override
  String get homeWeightCapacityTitle => 'Weight capacity';

  @override
  String homeWeightSliderMaxOpen(int kg) {
    return '$kg+ kg';
  }

  @override
  String homeFilterChipsCapacityRange(int min, int max) {
    return '$min to $max kg';
  }

  @override
  String get homeMaxPriceTitle => 'Maximum price';

  @override
  String get homeAnyPrice => 'Any price';

  @override
  String get homeComposerTitleTrips => 'Filter trips';

  @override
  String get homeComposerTitleParcels => 'Filter parcels';

  @override
  String get homeComposerClearAll => 'Clear all';

  @override
  String get homeComposerMoreFilters => 'More filters';

  @override
  String get homeComposerMoreFiltersHint =>
      'Content type, transport, rating, stops, payment';

  @override
  String get homeComposerSectionWhen => 'When';

  @override
  String get homeComposerSectionAroundMe => 'Around me';

  @override
  String get homeComposerSearch => 'Search';

  @override
  String homeComposerSearchWithCount(int count) {
    return 'Search ($count)';
  }

  @override
  String get homeComposerSectionWeightPrice => 'Weight and price';

  @override
  String get homeComposerSectionContents => 'My parcel contains';

  @override
  String get homeComposerContentHint => 'Search for a content type…';

  @override
  String get homeComposerSectionQuickFilters => 'Quick filters';

  @override
  String get homeComposerMinRating => 'Rating ≥ 4.5';

  @override
  String get homeComposerWeekend => 'Weekend';

  @override
  String get homeComposerVerifiedIdentity => 'Verified identity';

  @override
  String get homeComposerSectionUrgency => 'Departure urgency';

  @override
  String get homeComposerUrgencyHint => 'Filter trips by how soon they leave';

  @override
  String get homeComposerSectionMaxWeight => 'Maximum weight';

  @override
  String get homeComposerSectionParcelSize => 'Parcel size';

  @override
  String get homeComposerForMyTrips => 'For my trips';

  @override
  String get homeComposerAlertTip =>
      'Tip: you can get alerts for new matching parcels in Settings, Notifications.';

  @override
  String get homeComposerAroundMe => 'Around me';

  @override
  String get homeComposerLocating => 'Finding your location…';

  @override
  String get commonDateThisMonth => 'This month';

  @override
  String get homeModeSelectorSending => 'I\'m sending';

  @override
  String get homeModeSelectorTraveling => 'I\'m traveling';

  @override
  String homeModeSelectorTravelersAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers available',
      one: '$count traveler available',
    );
    return '$_temp0';
  }

  @override
  String get homeModeSelectorTravelersSubtitle => 'Travelers available';

  @override
  String homeModeSelectorParcelsToCarry(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels to carry',
      one: '$count parcel to carry',
    );
    return '$_temp0';
  }

  @override
  String get homeModeSelectorParcelsSubtitle => 'Parcels to carry';

  @override
  String get homeFilterChipsDate => 'Date';

  @override
  String get homeFilterChipsAnyDate => 'Any date';

  @override
  String get homeFilterChipsRating => 'Rating';

  @override
  String get homeFilterChipsWeight => 'Weight';

  @override
  String get homeFilterChipsPrice => 'Price';

  @override
  String get homeFilterChipsSize => 'Size';

  @override
  String get homeFilterChipsUrgent => '🔥 Urgent';

  @override
  String get homeFilterChipsSuitcase23 => '🧳 23 kg suitcase';

  @override
  String get homeFilterFieldsPeriod => 'Period';

  @override
  String get homeFilterFieldsMaxPrice => 'Max price';

  @override
  String get homeFilterFieldsAll => 'Any';

  @override
  String get homeFilterFieldsChoose => 'Choose';

  @override
  String get homeFilterFieldsMinWeight => 'Min weight';

  @override
  String get homeFilterFieldsMinWeightTitle => 'Minimum trip weight';

  @override
  String get homeFilterFieldsTransportMode => 'Transport mode';

  @override
  String get homeMapOpenPrice => 'Open price';

  @override
  String get homeMapRequests => 'Parcel requests';

  @override
  String get homeMapNoRequestsNearby => 'No parcel requests within this radius';

  @override
  String get homeMapNoRequestsYet => 'No parcel requests yet';

  @override
  String get homeMapEmptyNearbyHint => 'Widen your area or turn off “Near me”';

  @override
  String get homeMapEmptyHint =>
      'Check back soon, new parcel requests are posted every day';

  @override
  String get homeNoActiveTripTitle => 'No active trip';

  @override
  String get homeNoActiveTripBody =>
      'This filter only shows parcels that fit your upcoming trips. Post a trip to use it.';

  @override
  String get homeNoActiveTripPublish => 'Post a trip';

  @override
  String get homeFilterFieldsTransport => 'Transport';

  @override
  String get homeFilterFieldsDate => 'Date';

  @override
  String get homeNearMeTitle => 'Near me';

  @override
  String get homeNearMeConfirm => 'Turn on the filter';

  @override
  String get homeNearMeExplanation =>
      'We only keep listings whose drop-off point is within this radius of you.';

  @override
  String get homeLocationPermissionOpenSettings => 'Open settings';

  @override
  String get homeLocationPermissionServiceOffTitle => 'Location is off';

  @override
  String get homeLocationPermissionDeniedTitle => 'Location access denied';

  @override
  String get homeLocationPermissionServiceOffBody =>
      'Turn on your phone\'s location to see what\'s near you.';

  @override
  String get homeLocationPermissionDeniedBody =>
      'Allow location access in your settings to use “Near me” and see where you are on the map.';

  @override
  String get shellTermsTitle => 'Terms of Use';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonBack => 'Back';

  @override
  String get commonSend => 'Send';

  @override
  String get commonShare => 'Share';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonSeeAll => 'See all';

  @override
  String commonDateAtTime(String date, String time) {
    return '$date at $time';
  }

  @override
  String commonListPair(String first, String second) {
    return '$first and $second';
  }

  @override
  String commonListLast(String head, String last) {
    return '$head, and $last';
  }

  @override
  String get tripKgFree => 'Flexible kg';

  @override
  String get tripFixedPrice => 'Fixed price';

  @override
  String get tripTravelerFallbackName => 'Traveler';

  @override
  String get tripTransportPlane => 'Plane';

  @override
  String get tripTransportCar => 'Car';

  @override
  String get tripTransportTrain => 'Train';

  @override
  String get tripTransportBus => 'Bus';

  @override
  String get tripTransportBoat => 'Boat';

  @override
  String get tripTransportOther => 'Other';

  @override
  String get tripUrgencyVeryUrgent => '< 3d';

  @override
  String get tripUrgencyUrgent => '3–7d';

  @override
  String get tripUrgencySoon => '7–14d';

  @override
  String get tripUrgencyLater => '14d+';

  @override
  String get tripCapacitySuitcase23 => '1 suitcase (23 kg)';

  @override
  String get tripCapacitySuitcase32 => '1 suitcase (32 kg)';

  @override
  String get tripCapacityCustom => 'Custom';

  @override
  String get tripPublishTitle => 'Post a trip';

  @override
  String get tripPublishEditTitle => 'Edit trip';

  @override
  String get tripPublishDedicatedTitle => 'Create the trip for this request';

  @override
  String get tripPublishSubmitDedicated => 'Confirm the trip';

  @override
  String get tripPublishPreviewButton => 'Preview';

  @override
  String get tripPublishFieldDepartureCityRequired => 'Departure city required';

  @override
  String get tripPublishFieldArrivalCityRequired => 'Arrival city required';

  @override
  String get tripPublishFieldDepartureDateRequired => 'Departure date required';

  @override
  String get tripPublishFieldDepartureTimeRequired => 'Departure time required';

  @override
  String get tripPublishFieldTransportModeRequired => 'Transport mode required';

  @override
  String get tripPublishFieldHandoverDeadlineRequired =>
      'Drop-off deadline required';

  @override
  String get tripPublishFieldPickupAddressRequired =>
      'Parcel drop-off location required';

  @override
  String get tripPublishFieldDeliveryAddressRequired =>
      'Pickup location required';

  @override
  String get tripPublishHandoverDeadlineInvalid =>
      'The deadline must be before departure.';

  @override
  String get tripPublishHandoverDeadlineBeforeDeparture =>
      'The drop-off deadline must be before departure';

  @override
  String get tripPublishOfferSentWithTrip => 'Offer sent with the linked trip.';

  @override
  String get tripPublishTripLinked => 'Trip linked. The sender can now pay.';

  @override
  String get tripPublishSuccessTitleEdit => 'Trip updated!';

  @override
  String get tripPublishSuccessTitleCreate => 'Trip posted!';

  @override
  String tripPublishSuccessSubtitle(String departureCity, String arrivalCity) {
    return 'Your trip $departureCity → $arrivalCity is live.';
  }

  @override
  String get tripPublishSuccessCta => 'View my trip';

  @override
  String get tripPublishSuccessParcelsCta => 'See parcels for this trip';

  @override
  String get tripPublishSuccessShareCta => 'Share my poster';

  @override
  String get tripPublishMonthlyLimitTitle => 'Monthly limit reached';

  @override
  String get tripPublishDraftLimitTitle => 'Draft limit reached';

  @override
  String tripPublishTemplateAppliedMessage(String label) {
    return 'Template “$label” applied';
  }

  @override
  String get tripPublishDropoffSectionLabel => 'Parcel drop-off';

  @override
  String get tripPublishHandoverDeadlineLabel => 'Drop-off deadline';

  @override
  String get tripPublishHandoverDeadlineSubtitle =>
      'Latest date senders can hand you their parcels';

  @override
  String get tripPublishHandoverDeadlineChoose => 'Choose';

  @override
  String get tripPublishLockedBannerTitle => 'Trip dedicated to the request';

  @override
  String get tripPublishLockedBannerSubtitle =>
      'Route, capacity and price are locked. The date must stay within the sender\'s tolerance window.';

  @override
  String get tripPublishFieldLockedCorridorMessage =>
      'The cities of this trip can no longer be changed.';

  @override
  String get tripPublishFieldLockedDateMessage =>
      'The departure date of this trip can no longer be changed.';

  @override
  String get requestPublishIntroTitle => 'Post a parcel';

  @override
  String get firstStepsDoneLabel => 'Sign-up complete';

  @override
  String get firstStepsTitle => 'What would you like to start with?';

  @override
  String get firstStepsSubtitle =>
      'Your choice personalizes your home. You can change it at any time.';

  @override
  String get firstStepsLater => 'Later, go to home';

  @override
  String get firstStepsSendTitle => 'Send a parcel';

  @override
  String get firstStepsSendSubtitle => 'Find a traveler on your route.';

  @override
  String get firstStepsTravelTitle => 'Travel with parcels';

  @override
  String get firstStepsTravelSubtitle =>
      'Post your trip and sell your spare kilos.';

  @override
  String get firstStepsBrowseTitle => 'I\'ll just look around';

  @override
  String get firstStepsLaterShort => 'Later';

  @override
  String get firstStepsIdentityNote =>
      'Your identity is only verified when you send a parcel or post a trip.';

  @override
  String get tripPublishIntroVerifiedTextTrip =>
      'Identity verified. You can post your trip safely.';

  @override
  String get requestPublishIntroVerifiedText =>
      'Identity verified. You can post your shipping request safely.';

  @override
  String get tripPublishIntroEngagementsTitleTrip =>
      'Your commitments as a traveler';

  @override
  String get requestPublishIntroEngagementsTitle =>
      'Your commitments as a sender';

  @override
  String get tripPublishPricePerKgSectionLabel => 'Price per kg';

  @override
  String get tripPublishNegotiableToggleTitle => 'I accept price proposals';

  @override
  String get tripPublishNegotiableToggleSubtitle =>
      'Senders will be able to propose an amount, and you\'re always free to decline';

  @override
  String get tripPublishPaymentMethodsSectionLabel =>
      'Accepted payment methods';

  @override
  String get tripPublishCardPaymentTitle => 'Card payment (Stripe)';

  @override
  String get tripPublishCardPaymentSubtitle => 'Secure payment by default';

  @override
  String get tripPublishCashLabel => 'Cash';

  @override
  String get tripPublishCashLockedSubtitle =>
      'Always accepted on this trip. Service fee advanced from your Yadony balance when you accept the parcel, paid back by the sender in the cash payment';

  @override
  String get tripPublishCashLockedExplanation =>
      'Without card payment on this trip, cash always stays accepted: it is how senders can book.';

  @override
  String get tripPublishCardActiveExplanation =>
      'Card payment is on for this trip: senders can pay by card, and the money is held until delivery.';

  @override
  String get tripPublishCardCheckingSubtitle =>
      'Checking your payment account…';

  @override
  String get tripPublishCashSubtitle =>
      'Service fee advanced from your Yadony balance when you accept the parcel, paid back by the sender in the cash payment';

  @override
  String get tripPublishAcceptedContentSectionLabel => 'What I accept';

  @override
  String get tripPublishRefusedContentSectionLabel => 'What I refuse';

  @override
  String get tripPublishRefusedContentHint => 'E.g. Liquids, Perishable goods…';

  @override
  String get tripPublishNoteToSendersSectionLabel => 'Note to senders';

  @override
  String get tripPublishNoteToSendersHint =>
      'E.g. I prefer well-packed parcels. Contact me before departure.';

  @override
  String get tripPublishCashOnlyBannerNoConnect =>
      'Card payment depends on the country of residence in your profile, not on the country you\'re in. Stripe doesn\'t cover it yet: your trips are posted in cash, and in mobile money for trips in XOF or XAF.';

  @override
  String tripPublishCashOnlyBannerNoConnectCountry(String country) {
    return 'Card payment depends on the country of residence in your profile ($country), not on the country you\'re in. Stripe doesn\'t cover it yet: your trips are posted in cash, and in mobile money for trips in XOF or XAF.';
  }

  @override
  String get tripPublishActivateCardPaymentsCta => 'Activate card payments';

  @override
  String get tripPublishCardNotConfiguredSubtitle =>
      'Not set up, turn it on to offer secure payment';

  @override
  String get tripPublishMobileMoneyIneligibleSubtitle =>
      'Available for trips in XOF or XAF';

  @override
  String get tripPublishMobileMoneyInactiveSubtitle =>
      'Not set up, activate it to accept it';

  @override
  String get tripPublishCardUnavailableSubtitle => 'Unavailable on this trip';

  @override
  String get tripPublishCardConnectInactiveNotice =>
      'Stripe Connect isn\'t activated, so card payment isn\'t available on your trips.';

  @override
  String tripPublishCardCurrencyUnavailableNotice(String currency) {
    return 'Card payment isn\'t offered for trips in $currency.';
  }

  @override
  String get tripPublishMobileMoneyInactiveNotice =>
      'Mobile money isn\'t activated, so you can\'t accept it on this trip yet.';

  @override
  String tripPublishMobileMoneyCurrencyNotice(
    String accountCurrency,
    String tripCurrency,
  ) {
    return 'Your mobile money receives $accountCurrency. This trip is in $tripCurrency: publish it in $accountCurrency to accept mobile money.';
  }

  @override
  String tripPublishMobileMoneyCurrencyNoticeGeneric(String tripCurrency) {
    return 'Your mobile money receives CFA francs. This trip is in $tripCurrency: publish it in XOF or XAF to accept mobile money.';
  }

  @override
  String tripPublishSwitchCurrencyCta(String currency) {
    return 'Publish in $currency';
  }

  @override
  String get tripPublishActivateMobileMoneyCta => 'Activate mobile money';

  @override
  String get tripPublishLockedPriceNoteTitle => 'Price set by the negotiation';

  @override
  String get tripPublishLockedPriceNoteSubtitle =>
      'This parcel\'s amount was agreed with the sender and can\'t be changed here.';

  @override
  String get tripPublishAgreedPriceLabel => 'Total price agreed';

  @override
  String get tripPublishGridPreviewLabel => 'Your prices per item';

  @override
  String tripPublishGridPreviewConvertedNote(String currency) {
    return 'Converted from $currency at today\'s rate';
  }

  @override
  String get tripPublishCorridorConfirmedBadge => 'Confirmed';

  @override
  String get tripPublishRouteSectionLabel => 'Trip';

  @override
  String get tripPublishDepartureCityLabel => 'Departure city';

  @override
  String get tripPublishArrivalCityLabel => 'Arrival city';

  @override
  String get tripPublishDepartureTimeLabel => 'Departure time';

  @override
  String get tripPublishArrivalTimeOptionalLabel => 'Arrival time (optional)';

  @override
  String get tripPublishClearArrivalTimeTooltip => 'Clear arrival time';

  @override
  String get tripPublishDepartureDateLabel => 'Departure date';

  @override
  String get tripPublishUrgentDepartureWarning =>
      '🔥 Departure soon · this trip will be flagged urgent';

  @override
  String get tripPublishCapacityAvailableLabel => 'Available capacity';

  @override
  String tripPublishSuitcaseCount(int count, int kg) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suitcases of $kg kg',
      one: '$count suitcase of $kg kg',
    );
    return '$_temp0';
  }

  @override
  String tripPublishYouOfferKg(int kg) {
    return 'You offer $kg kg';
  }

  @override
  String get tripPublishDecreaseQuantityTooltip => 'Decrease quantity';

  @override
  String get tripPublishIncreaseQuantityTooltip => 'Increase quantity';

  @override
  String get tripPublishUnlimitedCapacityTitle => 'Unlimited capacity';

  @override
  String get tripPublishUnlimitedCapacitySubtitle =>
      'Sold by the kilo · the sender chooses the weight';

  @override
  String get tripPublishCapacityKgFieldLabel => 'Capacity (kg)';

  @override
  String get tripPublishCapacityKgFieldHint =>
      'Enter the total capacity you\'re offering';

  @override
  String tripPublishCurrencySemanticsLabel(
    String currencyName,
    String currencyCode,
  ) {
    return 'Publishing currency: $currencyName, $currencyCode. Users in another currency see a converted price. Payment stays in this currency. Button, change currency.';
  }

  @override
  String tripPublishCurrencyBannerTitle(
    String currencyName,
    String currencyCode,
  ) {
    return 'Posted in $currencyName ($currencyCode)';
  }

  @override
  String get tripPublishCurrencyBannerSubtitle =>
      'Users in another currency see a converted price. Payment stays in this currency.';

  @override
  String get tripPublishCurrencyChangeCta => 'Change';

  @override
  String get tripPublishPlacesCapacityStepLabel => 'Locations & capacity';

  @override
  String get tripPublishPriceConditionsStepLabel => 'Price & conditions';

  @override
  String get tripPublishHandoverLocationsLabel => 'Drop-off locations';

  @override
  String get tripPublishHandoverLocationsSubtitle =>
      'Specify the exact drop-off and pickup location';

  @override
  String get tripPublishLockedCapacityNote => 'Capacity set by the request';

  @override
  String addressGpsPosition(String lat, String lng) {
    return 'GPS location ($lat, $lng)';
  }

  @override
  String get addressGpsDisabledTitle => 'GPS disabled';

  @override
  String get addressLocationDeniedTitle => 'Location access denied';

  @override
  String get addressLocationDeniedForeverTitle =>
      'Location access permanently denied';

  @override
  String get addressGpsDisabledMessage =>
      'Turn on location services in your system settings.';

  @override
  String get addressLocationDeniedMessage =>
      'Turn on location access in your settings to use this feature.';

  @override
  String get addressOpenSettingsButton => 'Open settings';

  @override
  String get addressPositionUnavailableTitle => 'Position unavailable';

  @override
  String get addressPositionUnavailableMessage =>
      'Couldn\'t get your position right now. Try again.';

  @override
  String get addressReverseGeocodeFailedTitle => 'Address not found';

  @override
  String get addressReverseGeocodeFailedMessage =>
      'Couldn\'t convert your position into an address. Try again.';

  @override
  String get addressSelectFailedMessage =>
      'Couldn\'t select this address. Try again.';

  @override
  String get addressSearchHint => 'Search for an address…';

  @override
  String get addressConfirmButton => 'Confirm this address';

  @override
  String get addressOfflineTitle => 'Connection required';

  @override
  String get addressOfflineSubtitle =>
      'Check your connection to search for an address.';

  @override
  String get addressSearchErrorTitle => 'Error';

  @override
  String get addressSearchErrorSubtitle =>
      'Couldn\'t search for an address. Try again.';

  @override
  String get addressNoResultsTitle => 'No results';

  @override
  String get addressNoResultsSubtitle => 'Try “Use my current location”.';

  @override
  String get addressUseCurrentLocation => 'Use my current location';

  @override
  String get addressRecentSearchesHeader => 'Recent searches';

  @override
  String get addressSavedAddressesHeader => 'My saved addresses';

  @override
  String get addressAddNewTitle => 'Add an address';

  @override
  String get addressAddNewSubtitle => 'Save it for next time';

  @override
  String get addressDefaultBadge => 'Default';

  @override
  String get addressPickupSheetTitle => '📦  Drop-off address';

  @override
  String get addressDeliverySheetTitle => '🗺️  Delivery address';

  @override
  String get addressFieldRequiredError => 'Address required';

  @override
  String get addressFieldSearchHint => 'Type to search for an address…';

  @override
  String get addressFieldNoResultsHint =>
      'No results, try \"My current location\"';

  @override
  String get addressOfflineInlineMessage =>
      'Connection required to search for an address';

  @override
  String get addressSelectorDropoffLabel => 'Choose a drop-off address';

  @override
  String get addressSelectorDropoffSubtitle =>
      'Where you collect parcels from senders';

  @override
  String get addressSelectorDeliveryLabel => 'Choose a delivery address';

  @override
  String get addressSelectorDeliverySubtitle =>
      'Where you drop off parcels at destination';

  @override
  String get tripPosterTimePattern => 'h:mm a';

  @override
  String get tripPosterHandoverLabel => 'Drop-off';

  @override
  String get tripPosterPickupLabel => 'Pickup';

  @override
  String tripPosterFromPrice(String price) {
    return 'from $price';
  }

  @override
  String get tripPosterUnitPerItem => 'per item';

  @override
  String get tripPosterPriceUnavailable => 'Price unavailable';

  @override
  String tripPosterPricePerKg(String price) {
    return '$price per kg';
  }

  @override
  String tripPosterPriceFromItem(String price) {
    return 'from $price per item';
  }

  @override
  String get tripPosterTitle => 'My poster';

  @override
  String get posterTitleShared => 'Poster';

  @override
  String get tripPosterNotFoundTitle => 'Trip not found';

  @override
  String get tripPosterNotFoundDescription =>
      'Couldn\'t load this trip right now.';

  @override
  String tripPosterCaptionCorridor(String departure, String arrival) {
    return '$departure to $arrival';
  }

  @override
  String tripPosterCaptionDeparture(String day) {
    return 'Departure on $day';
  }

  @override
  String tripPosterCaptionDeadline(String deadline) {
    return 'Last drop-off on $deadline';
  }

  @override
  String tripPosterCaptionHandover(String address) {
    return 'Drop-off: $address';
  }

  @override
  String tripPosterCaptionPickup(String address) {
    return 'Pickup: $address';
  }

  @override
  String get tripPosterCaptionCta => 'Book your kilos here:';

  @override
  String get tripPosterCaptionFooter =>
      'Secure payment, parcel tracking, verified traveler.';

  @override
  String tripPosterShareSubject(String departure, String arrival) {
    return 'Trip $departure to $arrival';
  }

  @override
  String get tripPosterShareError => 'Couldn\'t share the poster';

  @override
  String get tripPosterSaveError => 'Couldn\'t save the poster';

  @override
  String get tripPosterSaveSuccess => 'Poster saved to your gallery';

  @override
  String get gallerySaveAccessDenied =>
      'Allow Yadony to add photos in Settings, then try again.';

  @override
  String get gallerySaveOpenSettings => 'Open Settings';

  @override
  String get gallerySaveNotEnoughSpace =>
      'Not enough storage on your phone to save the image.';

  @override
  String get tripPosterCaptionCopied => 'Caption copied';

  @override
  String get tripPosterLinkCopiedMessage => 'Link copied';

  @override
  String get tripPosterInstructions =>
      'Post this poster as usual, then paste the caption into your post\'s text. The link becomes clickable there, unlike an address written on the image.';

  @override
  String get tripPosterShareButton => 'Share the poster';

  @override
  String get tripFooterAddExternalParcel => 'Add a parcel';

  @override
  String get tripMenuAddExternalParcelSubtitle =>
      'Parcel handed to you directly';

  @override
  String get tripPosterCopyCaptionButton => 'Copy the caption';

  @override
  String get tripPosterCopyLinkButton => 'Copy the link';

  @override
  String get tripPosterSaveButton => 'Save to gallery';

  @override
  String get tripPosterGroupButton => 'Post in the Yadony group';

  @override
  String get tripPosterGroupSheetTitle => 'Your post is ready';

  @override
  String get tripPosterGroupStepCaption => 'Caption and link copied';

  @override
  String get tripPosterGroupStepImage => 'Poster saved to your gallery';

  @override
  String get tripPosterGroupStepPaste =>
      'In the group, create a post: paste the caption, then add the poster from your gallery.';

  @override
  String get tripPosterGroupOpenButton => 'Open the group';

  @override
  String get tripPosterGroupError =>
      'Couldn\'t prepare the post. Please try again.';

  @override
  String get errorAnnouncementUpdateBlockedTitle => 'Can\'t edit this trip';

  @override
  String get errorAnnouncementUpdateBlockedMessage =>
      'Parcels have already been accepted for this trip';

  @override
  String get tripTemplateListTitle => 'My trip templates';

  @override
  String get tripTemplateNewLabel => 'New template';

  @override
  String get tripTemplateLoadErrorTitle => 'Loading error';

  @override
  String get tripTemplateLoadErrorFallback => 'Something went wrong.';

  @override
  String get tripTemplateEmptyTitle => 'No templates';

  @override
  String get tripTemplateEmptyDescription =>
      'Create reusable trip templates to post your listings in seconds.';

  @override
  String get tripTemplateCreateAction => 'Create a template';

  @override
  String get tripTemplateGridPriceLabel => 'price per item';

  @override
  String get tripTemplateDeleteDialogTitle => 'Delete template';

  @override
  String tripTemplateDeleteDialogMessage(String label) {
    return 'Are you sure you want to delete \"$label\"? This action can\'t be undone.';
  }

  @override
  String get tripTemplateScheduleRecurrenceAction =>
      'Schedule the recurring trip';

  @override
  String get tripTemplateNameSectionLabel => 'Template name';

  @override
  String get tripTemplateNameFieldLabel => 'Name';

  @override
  String get tripTemplateNameFieldHint => 'E.g. My Paris → Dakar';

  @override
  String get tripTemplateTripSectionLabel => 'Trip';

  @override
  String get tripTemplateScheduleSectionLabel => 'Schedule';

  @override
  String get tripTemplateDepartureTimeFieldLabel => 'Departure time';

  @override
  String get tripTemplateDepartureShortLabel => 'Departure';

  @override
  String get tripTemplateArrivalTimeFieldLabel => 'Arrival time';

  @override
  String get tripTemplateArrivalShortLabel => 'Arrival';

  @override
  String get tripTemplateHandoverDeadlineSectionLabel => 'Drop-off deadline';

  @override
  String get tripTemplateHandoverDeadlineHint =>
      'At the latest, how many days before departure should the parcel be dropped off?';

  @override
  String get tripTemplateHandoverNone => 'None';

  @override
  String get tripTemplateHandoverSameDay => 'Same day';

  @override
  String tripTemplateHandoverDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '$count day before',
    );
    return '$_temp0';
  }

  @override
  String tripTemplateOptionalSuffix(String label) {
    return '$label (optional)';
  }

  @override
  String tripTemplateClearFieldSemantic(String label) {
    return 'Clear $label';
  }

  @override
  String get tripTemplateEditTitle => 'Edit template';

  @override
  String get tripTemplateSaveButton => 'Save template';

  @override
  String get tripTemplateUpdatedMessage => 'Template updated';

  @override
  String get tripTemplateSavedMessage => 'Template saved';

  @override
  String get tripTemplateRecurrenceActivatedMessage =>
      'Recurring trip activated. Your trips will be posted automatically.';

  @override
  String get tripTemplateRecurrenceTitle => 'Recurring trip';

  @override
  String get tripTemplateActivateRecurrenceButton => 'Make it a recurring trip';

  @override
  String get tripTemplateNoPricePerKgWarning =>
      'This template has no price per kg';

  @override
  String get tripTemplateRepeatDaysSectionLabel => 'Repeat days';

  @override
  String get tripTemplateRecurrenceDepartureTimeSectionLabel =>
      'Departure time';

  @override
  String get tripTemplateOptionalTimeHint => 'Optional: pick a time';

  @override
  String get tripTemplateClearTimeSemantic => 'Clear the departure time';

  @override
  String get tripTemplateLocationsSectionLabel => 'Locations';

  @override
  String get tripTemplatePickupFieldLabel => 'Parcel drop-off location *';

  @override
  String get tripTemplateDeliveryFieldLabel => 'Pickup location *';

  @override
  String get tripTemplateActiveLabel => 'Recurring trip on';

  @override
  String get tripTemplateActiveDescription =>
      'Automatically posts upcoming trips';

  @override
  String get contentCategoryDocuments => 'Documents & paperwork';

  @override
  String get contentCategoryDryFood => 'Dry food';

  @override
  String get contentCategoryFreshFood => 'Fresh / perishable food';

  @override
  String get contentCategoryCosmetics => 'Cosmetics & perfume';

  @override
  String get contentCategoryClothing => 'Clothing & fabrics';

  @override
  String get contentCategoryShoes => 'Shoes';

  @override
  String get contentCategoryTraditionalMedicine => 'Traditional medicine';

  @override
  String get contentCategoryElectronics => 'Phones & electronics';

  @override
  String get contentCategoryBooks => 'Books';

  @override
  String get contentCategoryGifts => 'Gifts & toys';

  @override
  String get contentCategoryOther => 'Other';

  @override
  String contentCategoryAdd(String label) {
    return 'Add \"$label\"';
  }

  @override
  String get contentCategoryRemove => 'Remove this category';

  @override
  String get paymentMethodCard => 'Card';

  @override
  String get paymentMethodCash => 'Cash';

  @override
  String get paymentMethodMobileMoney => 'Mobile money';

  @override
  String requestThreadYouReceive(String amount) {
    return 'You receive $amount';
  }

  @override
  String requestThreadYouPay(String amount) {
    return 'You pay $amount';
  }

  @override
  String requestWeightRange(String min, String max) {
    return 'Between $min and $max kg';
  }

  @override
  String get requestSenderFallbackName => 'Yadony user';

  @override
  String get requestBudgetRequired => 'Enter a budget to continue';

  @override
  String requestTimeJustNow(String verb) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'created just now',
      'other': 'posted just now',
    });
    return '$_temp0';
  }

  @override
  String requestTimeMinutesAgo(String verb, int minutes) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'created $minutes min ago',
      'other': 'posted $minutes min ago',
    });
    return '$_temp0';
  }

  @override
  String requestTimeHoursAgo(String verb, int hours) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'created $hours h ago',
      'other': 'posted $hours h ago',
    });
    return '$_temp0';
  }

  @override
  String requestTimeYesterday(String verb, String time) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'created yesterday, $time',
      'other': 'posted yesterday, $time',
    });
    return '$_temp0';
  }

  @override
  String requestTimeOn(String verb, String date) {
    String _temp0 = intl.Intl.selectLogic(verb, {
      'created': 'created on $date',
      'other': 'posted on $date',
    });
    return '$_temp0';
  }

  @override
  String get contentCategoryHintDefault => 'Add a content type…';

  @override
  String get requestCreateEditWarningTitle => 'Edit your request?';

  @override
  String get requestCreateEditWarningMessage =>
      'Travelers are currently negotiating this request. Editing it will cancel all pending offers. They will need to propose a new trip.';

  @override
  String get requestCreateEditWarningConfirm => 'Edit anyway';

  @override
  String get requestCreateStepTitleEdit => 'Edit the request';

  @override
  String get requestCreateStepTitleTrip => 'The trip';

  @override
  String get requestCreateStepTitlePackage => 'The parcel';

  @override
  String get requestCreateStepTitleBudget => 'The price';

  @override
  String get requestCreateDraftSavedTitle => 'Draft saved!';

  @override
  String get requestCreateEditedTitle => 'Request updated!';

  @override
  String get requestCreatePublishedTitle => 'Request posted!';

  @override
  String get requestCreateDraftSavedSubtitle =>
      'You can post it whenever you\'re ready.';

  @override
  String get requestCreateEditedSubtitle => 'Your changes are live.';

  @override
  String get requestCreatePublishedSubtitle =>
      'Travelers are notified. You\'ll receive offers soon.';

  @override
  String get requestCreateViewDraftCta => 'View my draft';

  @override
  String get requestCreateViewRequestCta => 'View my request';

  @override
  String get requestCreateGenericError => 'Couldn\'t create the request';

  @override
  String get requestCreateDraftLimitTitle => 'Draft limit reached';

  @override
  String get requestCreateCguPrefix => 'By posting, you accept the ';

  @override
  String get requestCreateCguLink => 'Terms of Use';

  @override
  String get requestCreatePublishingLabel => 'Posting…';

  @override
  String get requestCreatePreviewButton => 'Preview';

  @override
  String get requestCreateDepartureRequired => 'Departure city required';

  @override
  String get requestCreateArrivalRequired => 'Arrival city required';

  @override
  String get requestCreateArrivalSameAsDeparture =>
      'Choose a different city from the departure';

  @override
  String get requestCreateDateOptionalLabel => 'Date (optional)';

  @override
  String get requestCreateNoDateHint =>
      'Without a date, every traveler on this route can make an offer. Your request stays visible for 60 days.';

  @override
  String get requestCreateClearDate => 'Clear date';

  @override
  String get requestDateFlexible => 'Flexible date';

  @override
  String get requestCreateToleranceExactHint =>
      'Only travelers leaving on that exact day will be able to respond.';

  @override
  String requestCreateToleranceRangeHint(String from, String to) {
    return 'Travelers leaving between $from and $to will be able to respond.';
  }

  @override
  String get requestCreateAirplaneOnlyMode => 'only mode available';

  @override
  String get requestCreateTrajetSectionLabel => 'Trip';

  @override
  String get requestCreateTrajetQuestion => 'Where from, where to?';

  @override
  String get requestCreateDateFieldLabel => 'Date';

  @override
  String get requestCreateToleranceFieldLabel => 'Flexibility';

  @override
  String get requestCreateUrgentDateHint =>
      '🔥 Date is close, this request will be marked urgent';

  @override
  String requestCreateToleranceShort(int count) {
    return '± $count d';
  }

  @override
  String get requestCreateDateExact => 'Exact date';

  @override
  String requestCreateDateFlex(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '± $count days',
      one: '± $count day',
    );
    return '$_temp0';
  }

  @override
  String requestCreateMaxCategories(int max) {
    return 'Maximum $max categories';
  }

  @override
  String get requestCreateCategoryRequired => 'Choose at least one category';

  @override
  String get requestCreateAutrePrecisionTitle =>
      'Specify the content (optional)';

  @override
  String get requestCreateAutrePrecisionSubtitle =>
      'This helps the traveler know what they\'re carrying.';

  @override
  String get requestCreateAutrePrecisionValidate => 'Confirm';

  @override
  String get requestCreateAutrePrecisionHint => 'E.g. Musical instruments';

  @override
  String get requestCreateStep2Title => 'Describe your parcel';

  @override
  String get requestCreateStep2Subtitle =>
      'This information helps travelers know if they can carry your shipment.';

  @override
  String get requestCreateWeightLabel => 'Approximate weight';

  @override
  String get requestCreateContentLabel => 'Content';

  @override
  String get requestCreateContentHint =>
      'Type to search, or write your own category.';

  @override
  String get requestCreateDescriptionLabel => 'Description (optional)';

  @override
  String get requestCreateDescriptionHint =>
      'Useful details: fragile, exact content, drop-off instructions…';

  @override
  String get requestCreateWeightInvalid => 'Invalid value';

  @override
  String get requestCreateBudgetSubtitle =>
      'Check your request, then enter the price to show travelers.';

  @override
  String get requestCreatePriceModeLabel => 'How do you want to set the price?';

  @override
  String get requestCreatePriceModeOpenTitle => 'I\'m open to offers';

  @override
  String get requestCreatePriceModeOpenSubtitle =>
      'Travelers propose their price';

  @override
  String get requestCreatePriceModeFixedTitle => 'I set my price';

  @override
  String get requestCreatePriceModeFixedSubtitle => 'A fixed amount';

  @override
  String get requestCreateCurrencyLabel => 'Currency';

  @override
  String get requestCreateBudgetLabelNegotiable =>
      'Total price of your shipment';

  @override
  String get requestCreateBudgetLabelFixed => 'Your parcel price';

  @override
  String get requestCreateBudgetHintNegotiable =>
      'For your whole parcel, not per kilo or per item.';

  @override
  String get requestCreateBudgetHintFixed =>
      'Travelers will see this amount and can accept it as is.';

  @override
  String get requestCreatePromoLabel => 'Promo code (optional)';

  @override
  String get requestCreatePromoHint => 'E.g. WELCOME10';

  @override
  String get requestCreatePromoAppliedFallback => 'Code applied';

  @override
  String get requestCreatePaymentAcceptedLabel => 'Accepted payment';

  @override
  String get requestCreatePaymentHint => 'Choose how you\'ll pay the traveler.';

  @override
  String get requestCreateMobileMoneyAccountRequired =>
      'To accept mobile money, set up your mobile money account first. Otherwise, untick Mobile money to publish.';

  @override
  String get requestCreateMobileMoneyAccountCta =>
      'Set up my mobile money account';

  @override
  String get requestCreateKeepOnePaymentMethod =>
      'Keep at least one payment method.';

  @override
  String get requestCreatePublishInfoBanner =>
      'Once posted, travelers on this trip are notified. You\'ll get a notification at the first offer.';

  @override
  String get requestCreatePriceSectionLabel => 'Price';

  @override
  String get requestCreatePriceBasisTotal => 'Total price';

  @override
  String get requestCreatePriceBasisPerKilo => 'Price per kilo';

  @override
  String get requestCreatePriceBasisPerKiloNeedsWeight =>
      'Enter the parcel weight first to set a price per kilo.';

  @override
  String requestCreatePriceUnitTotal(String symbol) {
    return '$symbol total';
  }

  @override
  String requestCreatePriceUnitPerKilo(String symbol) {
    return '$symbol / kg';
  }

  @override
  String get requestCreatePerKiloInputHint => 'E.g. 5.00';

  @override
  String requestCreatePerKiloComputed(
    String weight,
    String perKilo,
    String total,
  ) {
    return '$weight × $perKilo = $total total';
  }

  @override
  String get requestCreateShipmentPriceLabel => 'Shipment price';

  @override
  String get requestCreateCurrencyLockedTag => 'locked';

  @override
  String requestCreateShipmentPriceWithCalc(String weight, String perKilo) {
    return 'Shipment price ($weight × $perKilo)';
  }

  @override
  String get currencySelectorTitleRequest => 'Request currency';

  @override
  String get currencySelectorValidate => 'Confirm';

  @override
  String get currencySelectorRowCard => 'Card · Cash';

  @override
  String get currencySelectorRowMobileMoney => 'Mobile money · Cash';

  @override
  String get currencySelectorRowCash => 'Cash only';

  @override
  String get requestCreateBudgetInputHint => 'E.g. 40.00';

  @override
  String get requestCreateBudgetEmpty => 'Enter a price';

  @override
  String requestCreateBudgetRange(String min, String max) {
    return 'Between $min and $max.';
  }

  @override
  String get requestCreateCommissionLabel => 'Service fee';

  @override
  String get requestCreatePromoBoostLabel =>
      'Thanks to the promo code, the traveler gets';

  @override
  String get requestCreateTravelerReceivesLabel => 'The traveler will receive';

  @override
  String get requestCreatePromoDiscountLabel => 'Promo code discount';

  @override
  String get requestCreateYouPayLabel => 'You will pay';

  @override
  String get requestBudgetBelowServiceFee =>
      'This price is too low to cover the service fee.';

  @override
  String requestCreateCurrencySemanticLabel(String name, String code) {
    return 'Request currency: $name, $code. Button, change the currency.';
  }

  @override
  String requestCreateCurrencyLockedSemanticLabel(String name, String code) {
    return 'Request currency: $name, $code. Cannot be changed.';
  }

  @override
  String get requestCreateChangeCurrency => 'Change';

  @override
  String get requestCreatePhotoUnsupported => 'Unsupported or too large image';

  @override
  String get requestCreateTakePhoto => 'Take a photo';

  @override
  String get requestCreatePickFromGallery => 'Choose from the gallery';

  @override
  String get requestCreatePhotosLabel => 'Parcel photos';

  @override
  String get requestCreatePhotosHint =>
      'Visible to travelers. Added to the offer once a trip is linked.';

  @override
  String get promoCodeNotReferralHint =>
      'Yadony promo code (not a referral code).';

  @override
  String get requestCreatePhotosCategoryReminder =>
      'Make sure the photographed contents match the declared category.';

  @override
  String get requestCreateAddPhotoSemantic => 'Add a photo of the parcel';

  @override
  String get requestCreatePhotoUploadFailed => 'Photo upload failed';

  @override
  String get requestCreateRetryPhotoUpload => 'Retry sending the photo';

  @override
  String get requestCreateAddPhotoTitle => 'Add a photo';

  @override
  String get requestCreateAddPhotoSubtitle =>
      'Strongly recommended, reassures the traveler';

  @override
  String get requestCreateRemovePhoto => 'Remove this photo';

  @override
  String get requestCreateCompleteDetailsTitle => 'Check & complete';

  @override
  String get requestCreateDetailsSaved => 'Details saved';

  @override
  String get requestCreateRecipientSection => 'Recipient';

  @override
  String get requestCreateRecipientNameLabel => 'Full name';

  @override
  String get requestCreateRequiredField => 'Required';

  @override
  String get requestCreateRecipientPhoneLabel => 'Phone';

  @override
  String get requestCreateRecipientPhoneFormat => 'E.164 format (+221…)';

  @override
  String get requestCreateRecipientCityLabel => 'City / town';

  @override
  String get requestCreateRecipientCityHint => 'E.g. Dakar (optional)';

  @override
  String get requestCreatePaymentMethodSection => 'Payment method';

  @override
  String get requestCreateSendingLabel => 'Sending…';

  @override
  String get requestCreateContinueToPayment => 'Continue to payment';

  @override
  String get requestCreateRecapTitle => 'Summary';

  @override
  String get requestCreateRecapTrip => 'Trip';

  @override
  String get requestCreateRecapTravelDate => 'Travel date';

  @override
  String get requestCreateRecapWeight => 'Weight';

  @override
  String get requestCreateRecapSize => 'Size';

  @override
  String get requestCreateRecapPrice => 'Price to pay';

  @override
  String get requestDetailTitle => 'My request';

  @override
  String get requestDetailNoticeActionFailed =>
      'Something went wrong. Try again in a moment.';

  @override
  String get requestDetailNoticeInvitationSent =>
      'Invitation sent. The traveler has been notified.';

  @override
  String get requestDetailNoticeInvitationRefused =>
      'This traveler can\'t be invited.';

  @override
  String get requestDetailNoticeInvitationNotInvitable =>
      'This request no longer accepts invitations.';

  @override
  String get requestDetailNoticeInvitationLimitReached =>
      'Invitation limit reached for this request.';

  @override
  String get requestDetailMoreActionsTooltip => 'More actions';

  @override
  String get requestDetailCancelDialogTitle => 'Cancel this request?';

  @override
  String get requestDetailCancelDialogMessage =>
      'This action can\'t be undone. Travelers won\'t be able to respond to it anymore.';

  @override
  String get requestDetailErrorNotFoundTitle => 'This request no longer exists';

  @override
  String get requestDetailErrorNotFoundMessage =>
      'It may have been canceled or deleted.';

  @override
  String get requestDetailErrorLoadTitle => 'We couldn\'t load your request';

  @override
  String get requestDetailErrorLoadMessage =>
      'Check your connection, then try again. Your request hasn\'t changed.';

  @override
  String get requestTravelerFallbackNameLower => 'the traveler';

  @override
  String get requestListTitle => 'My requests';

  @override
  String get requestListErrorFallback => 'Error';

  @override
  String get requestListEmptyTitle => 'You haven\'t sent anything yet';

  @override
  String get requestListEmptyDescription =>
      'Post your first request and get offers from travelers within hours.';

  @override
  String get requestListEmptyCta => '+ Post my first request';

  @override
  String get requestListSearchHint => 'City, category…';

  @override
  String get requestListFilterAllLabel => 'All';

  @override
  String get requestListFilterOpenLabel => 'Open';

  @override
  String get requestListFilterClosedLabel => 'Unsuccessful';

  @override
  String get requestListFilterDraftLabel => 'Drafts';

  @override
  String get requestListEmptySearchResult => 'No results for this search';

  @override
  String get requestListEmptyOpen => 'No open requests';

  @override
  String get requestListEmptyClosed => 'No unsuccessful requests';

  @override
  String get requestListEmptyDraft => 'No drafts';

  @override
  String get requestListEmptyAll => 'No requests';

  @override
  String get requestListNewFab => 'New request';

  @override
  String get requestListEditCta => 'Edit →';

  @override
  String get requestListStatusDraft => 'Draft';

  @override
  String get requestListStatusOpen => 'Open';

  @override
  String get requestListStatusNegotiating => 'Negotiating';

  @override
  String get requestListStatusAccepted => 'Accepted';

  @override
  String get requestListStatusCompleted => 'Delivered';

  @override
  String get requestListStatusExpired => 'Expired';

  @override
  String get requestListStatusCancelled => 'Canceled';

  @override
  String get requestListTimeJustNow => 'just now';

  @override
  String requestListTimeMinutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String requestListTimeHoursAgo(int hours) {
    return '${hours}h ago';
  }

  @override
  String requestListTimeDaysAgo(int days) {
    return '${days}d ago';
  }

  @override
  String get requestEnvoyerHubTitle => 'Send';

  @override
  String get requestEnvoyerHubNewButton => '+ New';

  @override
  String requestDetailViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count views',
      one: '$count view',
    );
    return '$_temp0';
  }

  @override
  String requestDetailViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'seen by $count people',
      one: 'seen by $count person',
      zero: 'not seen yet',
    );
    return '$_temp0';
  }

  @override
  String requestDetailTravelersWillSee(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers will see it',
      one: '$count traveler will see it',
    );
    return '$_temp0';
  }

  @override
  String requestDetailTravelersOnRouteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers on your route',
      one: '$count traveler on your route',
    );
    return '$_temp0';
  }

  @override
  String get requestDetailNotVisibleTitle => 'Not visible yet';

  @override
  String get requestDetailNotVisibleMessage =>
      'Post your request so travelers can propose a price.';

  @override
  String requestDetailCashCommissionTitle(String name) {
    return '$name is paying their Yadony service fee';
  }

  @override
  String get requestDetailCashCommissionMessage =>
      'Cash deal found. Until it\'s done, you can still choose someone else.';

  @override
  String get requestDetailFinalizeTitle => 'Finalize to secure their spot';

  @override
  String get requestDetailFinalizeMessage =>
      'Your money stays held by Yadony until the parcel is dropped off.';

  @override
  String get requestDetailExpiredTitle => 'Date passed without a deal';

  @override
  String get requestDetailExpiredMessage =>
      'No traveler was selected in time. Your info is kept, just choose new dates.';

  @override
  String get requestDetailCancelledTitle => 'You canceled this request';

  @override
  String get requestDetailCancelledMessage =>
      'Travelers can no longer respond to it.';

  @override
  String get requestDetailNoSearchTitle =>
      'We couldn\'t load travelers right now';

  @override
  String get requestDetailNoSearchMessage =>
      'Try again later, or share your request directly in the meantime.';

  @override
  String get requestDetailOffersReceivedTitle => 'Offers received';

  @override
  String get requestDetailSingleChoiceTitle => 'Only one choice';

  @override
  String get requestDetailSingleChoiceMessage =>
      'The other candidates will be automatically declined.';

  @override
  String get requestDetailInterestedTravelersTitle => 'Interested travelers';

  @override
  String get requestDetailOffersTitle => 'Offers';

  @override
  String get requestDetailSelectedOfferTitle => 'Selected offer';

  @override
  String get requestDetailTripNotCompletedTitle =>
      'This trip didn\'t go through';

  @override
  String get requestDetailTripNotCompletedMessage =>
      'The traveler couldn\'t complete the delivery. Post a similar request to find someone else.';

  @override
  String get requestDetailYourTravelerFallback => 'your traveler';

  @override
  String get requestDetailStubCashPaid => 'paid in person';

  @override
  String get requestDetailStubCashPending => 'to pay in person at drop-off';

  @override
  String get requestDetailStubPaidToTraveler => 'paid to the traveler';

  @override
  String get requestDetailStubHeldByYadony => 'paid, held by Yadony';

  @override
  String get requestTravelerFallbackName => 'The traveler';

  @override
  String requestTravelerAddingTrip(String name) {
    return '$name is adding their trip';
  }

  @override
  String get requestOfferDealFound => 'Deal found';

  @override
  String get requestOfferCashDealCommissionPending =>
      'Cash deal, service fee pending';

  @override
  String get requestOfferAvailableForParcel => 'Available for your parcel';

  @override
  String get requestOfferChooseCta => 'Choose';

  @override
  String get requestOfferYourTurn => 'Your turn to respond';

  @override
  String get requestOfferRespondCta => 'Respond';

  @override
  String requestOfferWaitingFor(String name) {
    return 'Waiting for $name';
  }

  @override
  String get requestOfferYouPayCaption => 'you pay';

  @override
  String requestAvailableKg(String weight) {
    return '$weight kg available';
  }

  @override
  String get requestDetailMenuUnpublishLabel => 'Unpublish';

  @override
  String get requestDetailMenuUnpublishConsequence =>
      'Becomes a draft again, hidden from travelers';

  @override
  String get requestDetailMenuDuplicateLabel => 'Duplicate the request';

  @override
  String get requestDetailMenuDuplicateConsequence =>
      'Same parcel, new dates or a new trip';

  @override
  String get requestDetailMenuCancelLabel => 'Cancel the request';

  @override
  String get requestDetailMenuCancelConsequence => 'Irreversible';

  @override
  String get requestTravelersOnRouteTitle => 'Travelers on your route';

  @override
  String requestNoTravelersTitle(String corridor) {
    return 'No traveler on $corridor yet';
  }

  @override
  String get requestNoTravelersMessage =>
      'Trips often show up the week of departure. We\'ll let you know as soon as a traveler posts one.';

  @override
  String get requestNoTravelersAlertCta => 'Get alerted about new trips';

  @override
  String get requestNoTravelersWidenDatesCta => 'Widen my dates';

  @override
  String requestStatusOffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers',
      one: '$count offer',
    );
    return '$_temp0';
  }

  @override
  String requestStatusCandidates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count interested travelers',
      one: '$count interested traveler',
    );
    return '$_temp0';
  }

  @override
  String get requestStatusDraft => 'Draft';

  @override
  String get requestStatusLive => 'Live';

  @override
  String get requestStatusPendingCommission => 'Pending';

  @override
  String get requestStatusToFinalize => 'To finalize';

  @override
  String get requestStatusConfirmed => 'Confirmed';

  @override
  String get requestStatusDelivered => 'Delivered';

  @override
  String get requestStatusExpired => 'Expired';

  @override
  String get requestStatusCancelled => 'Canceled';

  @override
  String get requestDetailPublishCta => 'Post';

  @override
  String get requestDetailOpenThreadCta => 'Open the conversation';

  @override
  String get requestDetailPayCta => 'Pay';

  @override
  String requestDetailPayCtaWithAmount(String amount) {
    return 'Pay $amount';
  }

  @override
  String get requestDetailTrackParcelCta => 'Track my parcel';

  @override
  String requestDetailRateCta(String name) {
    return 'Rate $name';
  }

  @override
  String get requestDetailRepublishCta => 'Republish with new dates';

  @override
  String get requestDetailPublishSimilarCta => 'Post a similar request';

  @override
  String get requestDetailMessageCta => 'Message';

  @override
  String requestTicketRouteSemantic(
    String departure,
    String arrival,
    String date,
  ) {
    return '$departure to $arrival, $date';
  }

  @override
  String get requestTicketPriceUndefined => 'Price to be set';

  @override
  String get requestTicketNegotiable => 'negotiable';

  @override
  String get requestTicketFixedPrice => 'fixed price';

  @override
  String get requestTicketViewPhotosSemantic => 'View parcel photos';

  @override
  String get requestProgressDealAndPayment => 'Deal and payment';

  @override
  String requestProgressHandoverTo(String name) {
    return 'Parcel drop-off to $name';
  }

  @override
  String get requestProgressInTransit => 'Traveling';

  @override
  String requestProgressDeliveryTo(String city) {
    return 'Delivery to $city';
  }

  @override
  String requestYourParcelWeight(String weight) {
    return 'your parcel: $weight kg';
  }

  @override
  String get requestTravelerInvited => 'Invited';

  @override
  String get requestTravelerInviteCta => 'Invite';

  @override
  String get requestDetailLoadingSemantic => 'Loading your request';

  @override
  String requestToleranceDays(int days) {
    return '±${days}d';
  }

  @override
  String requestReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '$count review',
    );
    return '$_temp0';
  }

  @override
  String get requestPublicTitle => 'Shipping request';

  @override
  String get requestDescriptionLabel => 'Description';

  @override
  String get requestPublicFromLabel => 'From';

  @override
  String get requestPublicToLabel => 'To';

  @override
  String get requestPublicNoPhoto => 'No photo for this parcel';

  @override
  String get requestPublicPhotoOpenLabel => 'View photo full screen';

  @override
  String get requestPublicReportTooltip => 'Report';

  @override
  String get requestPublicReportSheetTitle => 'Report this request';

  @override
  String get requestPublicReportReasonProhibited => 'Prohibited content';

  @override
  String get requestPublicReportReasonScam => 'Scam / fraud';

  @override
  String get requestPublicReportReasonInappropriate => 'Inappropriate content';

  @override
  String get requestPublicReportReasonOther => 'Other reason';

  @override
  String get requestPublicReportSuccess => 'Request reported. Thanks.';

  @override
  String get requestPublicReportError => 'Can\'t report right now';

  @override
  String get requestPublicFirmPriceBadge => 'Fixed price';

  @override
  String requestPublicDesiredDate(String date, String tolerance) {
    return 'on $date ($tolerance)';
  }

  @override
  String get requestPublicParcelHintBag => 'Bag';

  @override
  String get requestPublicParcelHintBox => 'Box';

  @override
  String get requestPublicParcelHintSuitcase => 'Suitcase';

  @override
  String get requestPublicCategoriesLabel => 'Categories';

  @override
  String get requestPublicBudget => 'Budget';

  @override
  String get requestCardTravelerReceives => 'You receive';

  @override
  String get requestPublicZonesLabel => 'Zones';

  @override
  String get requestPublicPickupLabel => 'Drop-off';

  @override
  String get requestPublicDeliveryLabel => 'Delivery';

  @override
  String get requestPublicPaymentTitle => 'Accepted payment methods';

  @override
  String get requestPublicPaymentSubtitle =>
      'The sender will pick one of these when paying: nothing to choose on your side';

  @override
  String get requestPublicProposeTripCta => 'Propose my trip';

  @override
  String get requestPublicReassureSecured =>
      'Secure payment: paid out after delivery';

  @override
  String get requestPublicReassureNegotiable =>
      'You propose your price, the sender replies';

  @override
  String get requestPublicViewNegotiationCta => 'View my negotiation';

  @override
  String get requestPublicViewProposalCta => 'View my proposal';

  @override
  String get requestPublicTakePackageCta => 'Take this parcel';

  @override
  String requestPublicTakeAt(String price) {
    return 'Take it for $price · Fixed price';
  }

  @override
  String get requestPublicOfferConfirmed => 'Offer confirmed';

  @override
  String get requestSearchTitle => 'Open requests';

  @override
  String get requestSearchEmptyMessage => 'No request matches your filter';

  @override
  String requestSearchBudgetLine(String amount) {
    return 'Budget: $amount';
  }

  @override
  String requestListYourTripOn(String date) {
    return 'Your trip on $date';
  }

  @override
  String get requestBudgetFreeLabel => 'Open budget';

  @override
  String get requestFavoriteToggleError => 'Action failed, try again';

  @override
  String requestSenderShipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shipments',
      one: '$count shipment',
    );
    return '$_temp0';
  }

  @override
  String requestMatchingBudgetPerKg(String amount) {
    return 'Budget $amount/kg';
  }

  @override
  String get requestPreviewTitle => 'Preview your request';

  @override
  String get requestPreviewPublishCta => 'Post my request';

  @override
  String get requestPreviewSaveDraftCta => 'Save as draft';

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
  String get requestPreviewDropoffLabel => 'Drop-off';

  @override
  String get requestPreviewPaymentLabel => 'Payment';

  @override
  String get requestPreviewOpenToOffers => 'Open to offers';

  @override
  String requestPreviewBudgetIndicative(String amount) {
    return 'Estimated budget: $amount';
  }

  @override
  String requestPreviewFixedPrice(String amount) {
    return 'Fixed price: $amount';
  }

  @override
  String requestCarouselSeeAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See $count requests',
      one: 'See the request',
    );
    return '$_temp0';
  }

  @override
  String get requestCarouselEmptyTitle => 'No requests nearby';

  @override
  String get requestCarouselWidenZoneCta => 'Widen the area';

  @override
  String get requestStatusChipOpen => 'Open';

  @override
  String get requestStatusChipNegotiating => 'Negotiating';

  @override
  String get requestStatusChipAccepted => 'Accepted';

  @override
  String get requestSenderProfileTitle => 'Sender profile';

  @override
  String get requestSenderMoreOptionsTooltip => 'More options';

  @override
  String get requestSenderVerifiedIdentity => 'Verified identity';

  @override
  String get requestSenderNewMember => 'New member';

  @override
  String get requestPickerModifyTripCta => 'Edit trip';

  @override
  String get requestPickerPriceUnavailable => 'Unavailable';

  @override
  String get requestPickerCashEnabled => 'Cash accepted';

  @override
  String get requestPickerCashDisabled => 'Cash not accepted';

  @override
  String requestPickerKgAvailable(String kg) {
    return '$kg kg available';
  }

  @override
  String get requestPickerLoadErrorMessage => 'Can\'t load your trips';

  @override
  String get requestPickerNoMatchTitle => 'None of your trips match';

  @override
  String get requestPickerMatchingTitle => 'Your matching trips';

  @override
  String get requestPickerEmptyCreateHint =>
      'Create a trip that matches this request';

  @override
  String get requestPickerCreateTripCta => 'Create a new trip';

  @override
  String get requestCarouselCardPriceFree => 'Open price';

  @override
  String get requestPreviewPhotosLabel => 'Photos';

  @override
  String get requestCreateRecapTransport => 'Transport';

  @override
  String get requestCreateRecapPackage => 'Parcel';

  @override
  String get listingDeleteTripConfirmTitle => 'Delete this trip?';

  @override
  String get listingDeleteTripCancelledMessage =>
      'This action is irreversible. The canceled trip and all related requests will be permanently removed from the platform.';

  @override
  String get listingDeleteTripActiveMessage =>
      'This action is irreversible. The trip will no longer be visible to senders.';

  @override
  String get listingTripDetailTitle => 'Trip details';

  @override
  String get listingAnnouncementGoneMessage => 'This listing no longer exists';

  @override
  String get listingHeroTripLabel => 'Trip';

  @override
  String get listingPickupLocationsTitle => 'Drop-off locations';

  @override
  String get listingHandoverDeadlineTitle => 'Parcel drop-off deadline';

  @override
  String get listingCapacityAvailableLabel => 'Available capacity';

  @override
  String get listingPricingModeLabel => 'Pricing';

  @override
  String get listingPricePerKgLabel => 'Price per kg';

  @override
  String get listingPriceGridShort => 'Per item';

  @override
  String get listingPriceUnavailableShort => 'Unavailable';

  @override
  String listingSeeRequestsButton(int count) {
    return 'See requests ($count)';
  }

  @override
  String get listingEditTripButton => 'Edit this trip';

  @override
  String get listingCancelTripButton => 'Cancel this trip';

  @override
  String get listingDeleteTripButton => 'Delete this trip';

  @override
  String get listingTripLockedMessage => 'This trip can no longer be edited.';

  @override
  String get listingStatusActive => 'Active';

  @override
  String get listingStatusFull => 'Full';

  @override
  String get listingStatusCompleted => 'Completed';

  @override
  String get listingStatusCancelled => 'Canceled';

  @override
  String listingHandoverUntil(String date) {
    return 'Until $date';
  }

  @override
  String get listingSearchDestinationHint => 'Search a destination…';

  @override
  String get tripPinTooltip => 'Pin to the top';

  @override
  String get tripUnpinTooltip => 'Unpin';

  @override
  String get tripPinnedSnackbar => 'Trip pinned to the top';

  @override
  String get tripUnpinnedSnackbar => 'Trip unpinned';

  @override
  String get listingFilterAllChip => 'All';

  @override
  String get listingFilterDraftsChip => 'Drafts';

  @override
  String get listingFilterActiveChip => 'Active';

  @override
  String get listingFilterCompletedChip => 'Completed';

  @override
  String get listingFilterCancelledChip => 'Canceled';

  @override
  String get listingHeaderTitle => 'My trips';

  @override
  String get listingNewTripPill => '+ Trip';

  @override
  String get listingLoadErrorTitle => 'We couldn\'t load your trips';

  @override
  String get listingEmptyNoTripsTitle => 'No upcoming trips';

  @override
  String get listingEmptyDraftTitle => 'No drafts';

  @override
  String get listingEmptyActiveTitle => 'No active trips';

  @override
  String get listingEmptyCompletedTitle => 'No history';

  @override
  String get listingEmptyCancelledTitle => 'No cancellations';

  @override
  String get listingEmptyAllTitle => 'No trips found';

  @override
  String get listingEmptyNoTripsDesc =>
      'Post your first trip and start carrying parcels.';

  @override
  String get listingEmptyDraftDesc =>
      'Your trips saved without publishing will appear here.';

  @override
  String get listingEmptyActiveDesc =>
      'Your ongoing and upcoming trips will appear here.';

  @override
  String get listingEmptyCompletedDesc =>
      'Your past and completed trips will appear here.';

  @override
  String get listingEmptyCancelledDesc =>
      'Your canceled trips will appear here.';

  @override
  String get listingEmptyAllDesc => 'No trips match your search.';

  @override
  String get listingHeroTripLabelCaps => 'Trip';

  @override
  String get listingCapacityAvailableSuffix => 'available';

  @override
  String get listingPricingSuffixTarifaire => 'price';

  @override
  String get listingPricingSuffixPrix => 'price';

  @override
  String get listingPaymentsAcceptedTitle => 'Accepted payment methods';

  @override
  String get listingCashOnlyNudgeMessage =>
      'Cash-only trip. Many senders prefer to pay by card, so enabling this option increases your chances of receiving parcels.';

  @override
  String get listingActivateCardPaymentsButton => 'Activate card payments';

  @override
  String get listingCashOnlyCardReadyMessage =>
      'Card payment is on for your account, but this trip still only accepts cash.';

  @override
  String get listingEnableCardOnTripButton => 'Add card to this trip';

  @override
  String get listingAcceptedContentTitle => 'What I accept';

  @override
  String get listingRefusedContentTitle => 'What I refuse';

  @override
  String get listingSenderNoteTitle => 'Note to senders';

  @override
  String get listingBadgeActive => '● Active';

  @override
  String get listingBadgeDraft => '✎ Draft';

  @override
  String get listingBadgeFull => '● Full';

  @override
  String get listingBadgeInProgress => '● In progress';

  @override
  String get listingBadgeCompleted => '✓ Completed';

  @override
  String get listingBadgeCancelled => '✕ Canceled';

  @override
  String listingReservedKgLabel(String kg) {
    return '$kg kg reserved';
  }

  @override
  String listingOpenKgLabel(String kg) {
    return '$kg kg open';
  }

  @override
  String get listingPickupParcelTitleShort => 'Parcel drop-off';

  @override
  String get listingDeliveryPickupTitle => 'Pickup';

  @override
  String get listingAlreadyHasParcelMessage =>
      'You already have a parcel on this trip';

  @override
  String get listingTripClosedMessage =>
      'This trip has left: it no longer accepts requests.';

  @override
  String get listingSeeMyParcelButton => 'See my parcel';

  @override
  String get listingAlreadyNegotiatingMessage =>
      'You already have a price discussion on this trip';

  @override
  String get errorAlreadyBidTitle => 'Request already sent';

  @override
  String get errorAlreadyBidMessage =>
      'You already have an ongoing request on this trip. Find it in My parcels.';

  @override
  String get listingMakeRequestButton => 'Make a request';

  @override
  String get listingNegotiableTripPrefix => 'Negotiable trip · ';

  @override
  String get listingProposePriceLink => 'Propose a price';

  @override
  String get listingPricePerKiloLabel => 'per kilo';

  @override
  String listingApproxPricePerKg(String price) {
    return 'approx. $price/kg';
  }

  @override
  String listingApproxPrice(String price) {
    return 'approx. $price';
  }

  @override
  String get listingDepositDeadlineLabel => 'drop-off deadline';

  @override
  String get listingPriceGridLabel => 'Price per item';

  @override
  String listingItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get listingPricePerItemTitle => 'Price per item';

  @override
  String listingSeeAllPricesButton(int count) {
    return 'See all prices ($count)';
  }

  @override
  String get listingPickupParcelTitle => 'Parcel drop-off';

  @override
  String get listingReportTripLink => 'Report this trip';

  @override
  String get listingBlockTravelerLink => 'Block this traveler';

  @override
  String get listingFavoriteAddedMessage => 'Trip saved';

  @override
  String get listingFavoriteRemovedMessage => 'Trip removed from saved';

  @override
  String get listingFavoriteToggleErrorMessage =>
      'Couldn\'t update your saved items';

  @override
  String listingKgAvailableLabel(String kg) {
    return '$kg kg available';
  }

  @override
  String listingSuitcaseCapacityLabel(int count, int kg) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suitcases of $kg kg',
      one: '$count suitcase of $kg kg',
    );
    return '$_temp0';
  }

  @override
  String listingSuitcaseShort(int n) {
    return 'S$n';
  }

  @override
  String listingSuitcaseRemaining(String free, int size) {
    return '$free of $size kg';
  }

  @override
  String get listingSuitcaseFull => 'full';

  @override
  String get listingSuitcaseGaugeRemaining => 'Remaining';

  @override
  String get listingSuitcaseGaugeReserved => 'Reserved';

  @override
  String get listingSuitcaseGaugeExternal => 'Outside Yadony';

  @override
  String listingSuitcaseExternalSemantics(String weight) {
    return '$weight outside Yadony';
  }

  @override
  String get listingIdentityBadge => 'Verified';

  @override
  String get listingCategoriesAcceptedTitle => 'Accepted parcel types';

  @override
  String get listingTravelerMessageTitle => 'Traveler\'s message';

  @override
  String get listingRouteLabel => 'Directions';

  @override
  String get listingCashOnlyWarningBold => 'Cash-only trip. ';

  @override
  String get listingCashOnlyWarningBody =>
      'Payment is made directly to the traveler in person. Yadony does not put your money on hold and cannot refund it automatically in case of a dispute.';

  @override
  String listingHabitualOperatorNotAcceptedCard(String operator) {
    return 'You usually pay with $operator, which this traveler does not accept. You will be able to pay by card.';
  }

  @override
  String listingHabitualOperatorNotAcceptedCash(String operator) {
    return 'You usually pay with $operator, which this traveler does not accept. You will be able to pay in cash.';
  }

  @override
  String get listingNewRatingLabel => 'New';

  @override
  String listingTravelerTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '· $count trips',
      one: '· $count trip',
    );
    return '$_temp0';
  }

  @override
  String searchCardViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count views',
      one: '$count view',
      zero: '0 views',
    );
    return '$_temp0';
  }

  @override
  String get listingPreviewTitle => 'Preview your listing';

  @override
  String get listingPublishButton => 'Post the listing';

  @override
  String get listingSaveDraftButton => 'Save as draft';

  @override
  String get listingPreviewDepartureLabel => 'Departure';

  @override
  String get listingRowLabelPickup => 'Drop-off';

  @override
  String get listingRowLabelCapacity => 'Capacity';

  @override
  String get listingRowLabelPayment => 'Payment';

  @override
  String get listingPaymentCardCash => 'Card + Cash';

  @override
  String get listingPaymentCardOnly => 'Card only';

  @override
  String get listingRowLabelAccept => 'Accepts';

  @override
  String get listingRowLabelRefuse => 'Refuses';

  @override
  String get listingRowLabelNote => 'Note';

  @override
  String get listingPriceTooLowWarning =>
      'Low price. You\'ll be able to change it after posting.';

  @override
  String get listingPriceTooHighWarning =>
      'High price. You\'ll be able to change it after posting.';

  @override
  String get listingStatusInProgress => 'In progress';

  @override
  String listingDateTodayLabel(String date) {
    return 'Today · $date';
  }

  @override
  String listingDateTomorrowLabel(String date) {
    return 'Tomorrow · $date';
  }

  @override
  String listingDateInDaysLabel(int days, String date) {
    return 'Departs in $days days · $date';
  }

  @override
  String get listingRetryActionMessage => 'Action failed, try again';

  @override
  String listingAcceptedBidsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accepted',
      one: '$count accepted',
    );
    return '$_temp0';
  }

  @override
  String listingPendingBidsCount(int count) {
    return '$count pending';
  }

  @override
  String listingSoldOfTotalLabel(String sold, String total) {
    return '$sold sold of $total';
  }

  @override
  String listingAvailableKgLabel(String kg) {
    return '$kg available';
  }

  @override
  String listingSoldLabel(String kg) {
    return '$kg sold';
  }

  @override
  String listingEarnedLabel(String price) {
    return '$price earned';
  }

  @override
  String get listingBidStatusAccepted => 'Request accepted';

  @override
  String get listingBidStatusOnTrip => 'Parcel on this trip';

  @override
  String get listingBidStatusArrived => 'Arrived';

  @override
  String get listingBidStatusPending => 'Request pending';

  @override
  String get listingBidStatusOfferSent => 'Offer sent';

  @override
  String get listingOwnTripMessage =>
      'This is your trip: you can\'t send yourself a request.';

  @override
  String get listingOwnTripManageButton => 'Manage my trip';

  @override
  String get listingYourTripPill => 'Your trip';

  @override
  String get listingProBadge => 'PRO';

  @override
  String get listingNoTravelersNearbyTitle => 'No travelers nearby';

  @override
  String get listingNoTravelersNearbyDesc =>
      'Try widening the radius or changing the date.';

  @override
  String get listingSeeAnnouncementButton => 'See the listing';

  @override
  String listingSeeAnnouncementsCountButton(int count) {
    return 'See the $count listings';
  }

  @override
  String listingRouteDeparturesFrom(String city) {
    return 'Departures from $city';
  }

  @override
  String listingRouteArrivalsTo(String city) {
    return 'Arrivals in $city';
  }

  @override
  String listingRouteTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '$count trip',
    );
    return '$_temp0';
  }

  @override
  String get listingNoTripsOnRoute => 'No trips available on this route';

  @override
  String listingSameAddressTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers available at this address',
      one: '$count traveler available at this address',
    );
    return '$_temp0';
  }

  @override
  String get listingAddressFallback => 'Address';

  @override
  String get listingNearMeDeactivateTooltip => 'Turn off \"Near me\"';

  @override
  String get listingNearMeActivateTooltip => 'See travelers near me';

  @override
  String get listingMapUnavailable =>
      'The map can\'t load right now. Listings are still available in the list.';

  @override
  String get listingMapLocationOff =>
      'Location not shared: the map shows all listings.';

  @override
  String get listingFilterTripsTitle => 'Filter trips';

  @override
  String get listingResetFiltersButton => 'Reset';

  @override
  String listingSearchButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Search · $count filters',
      one: 'Search · $count filter',
      zero: 'Search',
    );
    return '$_temp0';
  }

  @override
  String get listingQuickFiltersTitle => 'Quick filters';

  @override
  String get listingRatingChip => 'Rating ≥ 4.5';

  @override
  String get listingWeekendChip => 'Weekend';

  @override
  String get listingContentContainsTitle => 'My parcel contains';

  @override
  String get listingDepartureUrgencyTitle => 'Departure urgency';

  @override
  String get listingDepartureUrgencyDesc =>
      'Filter trips by how soon they depart';

  @override
  String get listingDeleteTripAssociatedRequestsMessage =>
      'The canceled trip and all related requests will be permanently removed from the platform.';

  @override
  String get listingDeadlineLabel => 'Deadline';

  @override
  String get listingInstructionsCardTitle => 'Traveler\'s instructions';

  @override
  String get listingRowLabelDate => 'Date';

  @override
  String get listingRowLabelPrice => 'Price';

  @override
  String listingPriceEstimateSuffix(String amount) {
    return ' · estimate $amount net';
  }

  @override
  String get bidCreateSendProposalButton => 'Send my proposal';

  @override
  String get bidCreateProposalSentMessage =>
      'Proposal sent, the traveler will get back to you.';

  @override
  String get bidCreateOfferSentTitle => 'Offer sent!';

  @override
  String get bidCreateCashSuccessSubtitle =>
      'Cash payment: if the traveler accepts, you hand over the amount in person at drop-off. If canceled after drop-off, Yadony can\'t refund you right away, but will make sure the traveler gives your money back.';

  @override
  String get bidCreateMobileMoneySuccessSubtitle =>
      'Mobile money payment: if the traveler accepts, you\'ll get a notification and can pay from your phone whenever you want, before the trip\'s drop-off deadline. The amount is kept safe by Yadony until delivery.';

  @override
  String get bidCreateReviewPendingSubtitle =>
      'The traveler will review your request.';

  @override
  String get bidCreateSeeMyShipmentButton => 'View my shipment';

  @override
  String get bidCreateRecipientNameLabel => 'Recipient\'s first and last name';

  @override
  String get bidCreateRecipientNameHint => 'e.g.: Amadou Diallo';

  @override
  String get bidCreateRecipientPhoneLabel => 'Recipient\'s phone number';

  @override
  String get bidCreateRecipientPhoneHint => 'e.g.: +221 77 000 00 00';

  @override
  String get bidCreatePromoSectionLabel => 'Promo code (optional)';

  @override
  String get bidCreatePromoCodeHint => 'E.g. WELCOME10';

  @override
  String get bidCreatePromoAppliedDefaultLabel => 'Code applied';

  @override
  String get bidCreatePaymentMethodSectionLabel => 'Payment method';

  @override
  String get bidCreateRefusedByTravelerSectionLabel =>
      'Refused by the traveler';

  @override
  String get bidCreatePaymentNotConfirmedError =>
      'Payment not confirmed, try again';

  @override
  String bidCreateShipmentToLabel(String city) {
    return 'Shipment to $city';
  }

  @override
  String get bidCreateOfferPaidTitle => 'Offer paid!';

  @override
  String get bidCreateOfferPaidSubtitle =>
      'Your payment is locked and secured until delivery is confirmed. The traveler has been notified of your request.';

  @override
  String get bidCreateWeightLabel => 'Parcel weight';

  @override
  String get bidCreateFreeKgHint => 'Flexible kg: choose your weight';

  @override
  String get bidWizardNoKgLeft =>
      'No free kilos left for now: the traveler can increase their capacity.';

  @override
  String get bidCreateDisclaimerTitle => 'Warning: customs check';

  @override
  String get bidCreateDisclaimerBody =>
      'Prohibited: weapons, drugs, flammable liquids and cash.';

  @override
  String get customsHighValueLead => 'High-value parcel.';

  @override
  String customsHighValueBody(String threshold) {
    return 'Above $threshold, your parcel may be subject to a customs check and, in some cases, seized. In that situation, dealing with customs remains your responsibility. Yadony cannot step in to recover a seized parcel. To ship with peace of mind, declare the true value of your parcel and stick to permitted items.';
  }

  @override
  String get customsSeizureBody =>
      'Your parcel may be subject to a customs check and, in some cases, seized, whatever its value. In that situation, dealing with customs remains your responsibility. Yadony cannot step in to recover a seized parcel. Declare the true value of your parcel and stick to permitted items.';

  @override
  String get customsHighValueAcceptLabel =>
      'I am aware of the risk of customs seizure, I sign & accept';

  @override
  String get customsAcceptRequiredError => 'Tick the box to continue.';

  @override
  String customsThresholdApprox(String eur) {
    return '(about $eur)';
  }

  @override
  String get parcelValueLabel => 'Estimated parcel value';

  @override
  String get parcelValueHint => 'Purchase price or replacement value.';

  @override
  String get parcelValueRequired => 'Enter the estimated value of the parcel.';

  @override
  String get parcelValueHighHint => 'High-value parcel, see below.';

  @override
  String get parcelValueBadge => 'Parcel > €500';

  @override
  String get parcelValueRowLabel => 'Estimated value';

  @override
  String get bidCreateMobileMoneySubtitle => 'Orange Money, MTN, Moov';

  @override
  String get bidCreateCardModeNegotiationBody =>
      'Paid by card once your price is agreed, then locked by Yadony until delivery is confirmed.';

  @override
  String get bidCreateCashEscrowWarning =>
      'Cash payment: no payment on hold, you pay the traveler directly, with no refund guarantee from Yadony.';

  @override
  String get bidCreateArticlesLineLabel => 'Items';

  @override
  String get bidCreatePromoDiscountLabel => 'Promo code discount';

  @override
  String get bidCreateTotalLabel => 'Total';

  @override
  String get bidCreatePromoBadge => 'Promo';

  @override
  String get bidCreateServiceFeeIncludedLabel => 'Yadony service fee included';

  @override
  String get bidCreatePhotosVisibleHint =>
      'Visible to the traveler, they reassure about the content.';

  @override
  String get bidCreateCustomItemsSectionTitle => 'Other items';

  @override
  String get bidCreateCustomItemsSectionHint =>
      'Add what the traveler hasn\'t priced, and propose your price for each item.';

  @override
  String get bidCreateCustomItemsEmpty => 'No items yet.';

  @override
  String get bidCreateCustomItemsTotalLabel => 'Total for other items';

  @override
  String get bidCreateAddItemButton => 'Add an item';

  @override
  String get bidCreateRemoveItemTooltip => 'Remove this item';

  @override
  String get bidCreateAddItemSheetSubtitle =>
      'Describe the item and state the price you\'re proposing for its transport.';

  @override
  String get bidCreateAddItemConfirmButton => 'Add';

  @override
  String get bidCreateCustomItemLabelField => 'Item';

  @override
  String get bidCreateCustomItemLabelHint => 'Bag of rice, boubou, medication';

  @override
  String get bidCreateCustomItemQuantityField => 'Quantity';

  @override
  String bidCreateCustomItemPriceField(String symbol) {
    return 'Price ($symbol)';
  }

  @override
  String bidCreateGridItemSemanticSelected(
    String label,
    String price,
    int quantity,
  ) {
    return '$label, $price per unit, $quantity selected';
  }

  @override
  String bidCreateGridItemSemanticUnit(String label, String price) {
    return '$label, $price per unit';
  }

  @override
  String bidCreateGridItemRemoveSemantic(String label) {
    return 'Remove one $label';
  }

  @override
  String bidCreateGridItemAddSemantic(String label) {
    return 'Add one $label';
  }

  @override
  String bidCreateDisclaimerSigned(String dateTime) {
    return 'Disclaimer signed on $dateTime';
  }

  @override
  String get tripPublishCashCommissionIntro =>
      'You\'ll only be able to accept a cash-paid parcel if the Yadony service fee can be collected ';

  @override
  String get tripPublishCashCommissionHighlight => 'from your wallet first';

  @override
  String get tripPublishCashCommissionOutro =>
      '. Otherwise, you\'ll need to top it up or add a valid card when accepting.';

  @override
  String get negotiationStageToPay => 'to pay';

  @override
  String get negotiationStageAwaitingPayment => 'awaiting payment';

  @override
  String get negotiationStageDealAgreed => 'deal agreed';

  @override
  String get negotiationStageClosed => 'closed';

  @override
  String get negotiationStageProposal => 'proposal';

  @override
  String get bidSenderFallbackName => 'Sender';

  @override
  String bidTravelerTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '$count trip',
    );
    return '$_temp0';
  }

  @override
  String bidSenderShipments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shipments',
      one: '$count shipment',
    );
    return '$_temp0';
  }

  @override
  String bidSubmittedOn(String date) {
    return 'Submitted on $date';
  }

  @override
  String get negotiationThreadTitle => 'Price discussion';

  @override
  String get negotiationThreadErrorTitle => 'Discussion unavailable';

  @override
  String get negotiationThreadYouWouldReceive => 'You would receive';

  @override
  String get negotiationThreadYouWouldPay => 'You would pay';

  @override
  String negotiationThreadRoundLabel(int round, int maxRounds) {
    return 'Round $round of $maxRounds';
  }

  @override
  String get negotiationThreadParcelSectionTitle => 'The parcel';

  @override
  String get negotiationThreadViewParcel => 'View the parcel';

  @override
  String get negotiationParcelSheetCategory => 'Category';

  @override
  String get negotiationParcelSheetWeight => 'Weight';

  @override
  String get negotiationParcelSheetItems => 'Items';

  @override
  String get negotiationParcelSheetPhotos => 'Photos';

  @override
  String get negotiationParcelSheetDescription => 'Description';

  @override
  String negotiationParcelPhotoSemantics(int index) {
    return 'Enlarge parcel photo $index';
  }

  @override
  String get negotiationThreadExchangesTitle => 'Exchanges';

  @override
  String get negotiationThreadKindCounter => 'Counter-offer';

  @override
  String get negotiationThreadPayHint =>
      'Price accepted. Pay now to secure your spot, the amount stays on hold until delivery.';

  @override
  String get negotiationThreadPayButton => 'Pay';

  @override
  String get negotiationThreadAwaitingSenderPaymentHint =>
      'Price accepted. Awaiting the sender\'s payment.';

  @override
  String get negotiationThreadCashTravelerHint =>
      'Price accepted. Cash payment: advance the service fee from your Yadony balance, the sender pays it back in the cash payment.';

  @override
  String get negotiationThreadCashSenderHint =>
      'Price accepted. Cash payment, awaiting the traveler, you have nothing to pay here.';

  @override
  String negotiationThreadCashCommissionAmount(String amount) {
    return 'Yadony service fee: $amount';
  }

  @override
  String get negotiationThreadDeclineParcelButton => 'Decline the parcel';

  @override
  String get negotiationThreadClosedAccepted =>
      'Price accepted. Head to your parcel for what\'s next.';

  @override
  String get negotiationThreadClosedRejected => 'Proposal declined.';

  @override
  String get negotiationThreadClosedExpired => 'Proposal expired.';

  @override
  String get negotiationThreadClosedDefault => 'Negotiation closed.';

  @override
  String negotiationThreadWaitingForReply(String name) {
    return 'Waiting for $name\'s reply.';
  }

  @override
  String get negotiationThreadYourTurn => 'Your move';

  @override
  String negotiationThreadTheirTurn(String name) {
    return '$name\'s move';
  }

  @override
  String get negotiationThreadCancelButton => 'Cancel the negotiation';

  @override
  String get negotiationThreadCancelSheetTitle => 'Cancel the negotiation?';

  @override
  String get negotiationThreadCancelSheetBody =>
      'The price discussion will be closed for both of you. Your pending offer can no longer be accepted.';

  @override
  String get negotiationThreadCancelSheetReofferNote =>
      'You can make a new offer on this trip as long as it stays open.';

  @override
  String get negotiationThreadCancelSheetConfirm => 'Cancel the negotiation';

  @override
  String get negotiationThreadCancelSheetKeep => 'Keep negotiating';

  @override
  String get negotiationThreadCounterpartyFallback => 'the other party';

  @override
  String get negotiationThreadAcceptButton => 'Accept';

  @override
  String get negotiationThreadCounterButton => 'Counter-propose';

  @override
  String get negotiationThreadRejectButton => 'Decline';

  @override
  String get negotiationThreadCounterSubtitle =>
      'Enter the total amount you\'re proposing. The other party can accept it or respond in turn.';

  @override
  String get negotiationThreadCounterSubmitButton => 'Send my counter-offer';

  @override
  String negotiationThreadCounterAmountLabel(String symbol) {
    return 'Proposed amount ($symbol)';
  }

  @override
  String get negotiationThreadCounterMessageLabel => 'Message (optional)';

  @override
  String get negotiationThreadCounterMessageHint => 'Explain your proposal';

  @override
  String get negotiationThreadPaymentNotConfirmed =>
      'Payment not confirmed, try again';

  @override
  String get negotiationThreadPaymentContextLabel =>
      'Negotiated price for your shipment';

  @override
  String get travelerProfileLoadErrorTitle => 'Loading error';

  @override
  String get travelerProfileLoadErrorDescription => 'Unable to load details';

  @override
  String get profileSheetMoreOptionsTooltip => 'More options';

  @override
  String get profileSheetReviewsTitle => 'Reviews';

  @override
  String get profileSheetNoReviewsYet => 'No reviews yet.';

  @override
  String get profileSheetSeeMoreReviews => 'See more';

  @override
  String get profileSheetProBadge => 'PRO account';

  @override
  String get profileSheetVerifiedBadge => 'Verified identity';

  @override
  String get travelerProfileTripsLabel => 'Trips';

  @override
  String get travelerProfileDeliveryLabel => 'Delivery';

  @override
  String get travelerProfilePhoneHiddenLabel =>
      'Number revealed after acceptance';

  @override
  String get travelerProfileSubscribeLabel => 'Follow this traveler';

  @override
  String get senderProfilePhoneHiddenLabel =>
      '📞 Number revealed after acceptance';

  @override
  String get senderProfilePhoneLoadingLabel => 'Retrieving number…';

  @override
  String get senderProfileShipmentsLabel => 'Shipments';

  @override
  String blockMenuEntryLabel(String name) {
    return 'Block $name';
  }

  @override
  String blockSuccessMessage(String name) {
    return '$name has been blocked';
  }

  @override
  String blockConfirmTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get blockConfirmBody =>
      'They won\'t be able to see your listings or send you offers anymore. You won\'t see theirs either. You can unblock them anytime in Privacy.';

  @override
  String get blockConfirmButton => 'Block';

  @override
  String get bidTravelerRoleTag => 'Traveler';

  @override
  String get voyageurCardCallSemanticLabel => 'Call';

  @override
  String get voyageurCardOpenChatSemanticLabel => 'Open the conversation';

  @override
  String get negotiationStatusBadgeOpen => 'In progress';

  @override
  String get negotiationStatusBadgeAwaitingTrip => 'Awaiting trip';

  @override
  String get negotiationStatusBadgeAwaitingPayment => 'Payment';

  @override
  String get negotiationStatusBadgeAwaitingCommission => 'Fee';

  @override
  String get negotiationStatusBadgeAwaitingDeposit => 'Deposit';

  @override
  String get negotiationStatusBadgeAccepted => 'Accepted';

  @override
  String get negotiationStatusBadgeTerminal => 'Closed';

  @override
  String get negotiationStatusPriceLabelOpen => 'Current price';

  @override
  String get negotiationStatusPriceLabelAwaitingTrip => 'Deal agreed';

  @override
  String get negotiationStatusPriceLabelAwaitingPayment => 'Due';

  @override
  String get negotiationStatusPriceLabelAwaitingCommission => 'Service fee due';

  @override
  String get negotiationStatusPriceLabelAwaitingDeposit =>
      'Deposit in progress';

  @override
  String get negotiationStatusPriceLabelAccepted => 'Request accepted';

  @override
  String get negotiationStatusPriceLabelTerminal => 'Final price';

  @override
  String get negotiationLastRoundWarning =>
      '⚠ Last round: Accept or Decline only';

  @override
  String negotiationRoundCounter(int round, int max) {
    return 'Round $round/$max';
  }

  @override
  String get negotiationMessageNewBadge => 'New';

  @override
  String get negotiationMessageKindProposalBadge => 'Proposal';

  @override
  String get negotiationMessageKindCounterBadge => 'Counter-offer';

  @override
  String get negotiationMessageKindRejectedBadge => 'Declined';

  @override
  String get negotiationNudgeSentMessage => 'Reminder sent';

  @override
  String get negotiationNudgeRateLimitedMessage =>
      'Already sent a reminder recently';

  @override
  String get negotiationNudgeGenericErrorMessage =>
      'Can\'t send a reminder right now, try again later';

  @override
  String get negotiationOpenAwaitingReplyTitle => 'Waiting for a reply';

  @override
  String get negotiationOpenAwaitingReplySubtitle =>
      'You\'ll be notified as soon as the other party replies.';

  @override
  String get negotiationAwaitingTripSenderTitle =>
      'The traveler is preparing their trip';

  @override
  String get negotiationAwaitingTripSenderSubtitle =>
      'You\'ll be notified as soon as they\'ve confirmed it.';

  @override
  String get negotiationLinkTripButton => 'Link a trip to this offer';

  @override
  String get negotiationCreateDedicatedTripButton => 'Create a dedicated trip';

  @override
  String negotiationCompleteAndPayButton(String amount) {
    return 'Complete & pay $amount';
  }

  @override
  String get negotiationAwaitingPaymentTravelerTitle =>
      'Waiting for the sender\'s payment';

  @override
  String get negotiationAwaitingPaymentTravelerSubtitle =>
      'You\'ll be notified as soon as they\'ve paid.';

  @override
  String get negotiationAwaitingDepositTravelerTitle =>
      'The sender is paying by mobile money';

  @override
  String get negotiationAwaitingDepositTravelerSubtitle =>
      'You\'ll be notified as soon as the payment is confirmed.';

  @override
  String get negotiationDepositInProgressTitle =>
      'Mobile money deposit in progress';

  @override
  String get negotiationDepositSubtitleDefault =>
      'Confirm the payment on your phone.';

  @override
  String get negotiationDepositSubtitleExpired =>
      'Time\'s up, the thread will go back to “awaiting payment”.';

  @override
  String negotiationDepositSubtitleExpiring(int minutes) {
    return 'Confirm the payment on your phone. Expires in $minutes min.';
  }

  @override
  String get negotiationResumePaymentButton => 'Resume payment';

  @override
  String get negotiationChangePaymentMethodButton => 'Change payment method';

  @override
  String get negotiationAwaitingCommissionSenderTitle =>
      'Waiting for the traveler\'s confirmation';

  @override
  String get negotiationAwaitingCommissionSenderSubtitle =>
      'Your request stays open: you can keep receiving and accepting other offers until they\'ve paid.';

  @override
  String get negotiationCommissionTravelerBannerTitle =>
      'Confirm you\'re taking this parcel';

  @override
  String negotiationCommissionTravelerBannerSubtitle(String amount) {
    return 'The sender picked your offer. Advance the Yadony service fee, $amount, from your balance before the deadline to take this parcel: the sender pays it back in the cash payment. Otherwise, another traveler may get there first.';
  }

  @override
  String get negotiationPayCommissionButton => 'Pay the service fee';

  @override
  String get negotiationDeclineParcelDialogTitle => 'Give up this parcel?';

  @override
  String get negotiationDeclineParcelDialogMessage =>
      'The request will immediately become available to another traveler. This action is final.';

  @override
  String get negotiationDeclineParcelConfirmButton => 'Give up';

  @override
  String get negotiationDeclineParcelButton => 'Give up this parcel';

  @override
  String get negotiationAcceptedPaidTitle => 'Request accepted and paid';

  @override
  String get negotiationAcceptedTitle => 'Request accepted';

  @override
  String get negotiationAcceptedPaidSubtitle =>
      'You can move on to the next tracking steps.';

  @override
  String get negotiationAcceptedCashSubtitle =>
      'Payment is made in cash at parcel drop-off.';

  @override
  String get negotiationAcceptedOtherSubtitle =>
      'Payment is made at parcel drop-off.';

  @override
  String get negotiationViewShipmentButton => 'View my shipment';

  @override
  String get negotiationEndedMessage => 'This negotiation has ended';

  @override
  String get negotiationNudgeButton => 'Send a reminder';

  @override
  String negotiationAutoReminderSentTitle(String name) {
    return 'Reminder sent to $name';
  }

  @override
  String get negotiationAutoReminderSentAnonymousTitle => 'Reminder sent';

  @override
  String negotiationAutoReminderSentSubtitle(String date, String time) {
    return 'Sent automatically on $date at $time, as there was no reply.';
  }

  @override
  String negotiationSenderAcceptButton(String amount) {
    return 'Accept: You pay $amount';
  }

  @override
  String get negotiationDeclineButton => 'Decline';

  @override
  String negotiationTravelerAcceptButton(String amount) {
    return 'Accept: You receive $amount';
  }

  @override
  String get negotiationCommissionCountdownExpired => 'Time\'s up';

  @override
  String negotiationCommissionCountdownHours(int hours, String minutes) {
    return '${hours}h ${minutes}min left';
  }

  @override
  String negotiationCommissionCountdownMinutes(String minutes, String seconds) {
    return '$minutes:$seconds left';
  }

  @override
  String get negotiationRefuseTripAction => 'Decline this trip';

  @override
  String get negotiationConfirmRefusalButton => 'Confirm the refusal';

  @override
  String get negotiationRefuseTripWarning =>
      'The traveler will need to suggest another trip. This action cannot be undone.';

  @override
  String get negotiationRefusalReasonLabel => 'Reason for refusal (optional)';

  @override
  String get negotiationRefusalReasonHint => 'E.g.: wrong date, trip canceled…';

  @override
  String get negotiationLinkedTripSheetTitle => 'Linked trip';

  @override
  String get negotiationTripRouteLabel => 'Route';

  @override
  String get negotiationTripDepartureDateLabel => 'Departure date';

  @override
  String get negotiationTripDepartureTimeLabel => 'Departure time';

  @override
  String get negotiationTripAvailableWeightLabel => 'Available weight';

  @override
  String get negotiationTripPickupAddressLabel => 'Drop-off address';

  @override
  String get negotiationTripDeliveryAddressLabel => 'Delivery address';

  @override
  String get negotiationTripTravelerNoteLabel => 'Traveler\'s note';

  @override
  String get negotiationEndedSnackbar => 'Negotiation ended';

  @override
  String get negotiationRejectedSnackbar => 'Negotiation declined';

  @override
  String get negotiationGaveUpParcelSnackbar =>
      'You\'ve given up this parcel, it\'s available to another traveler again.';

  @override
  String get negotiationFallbackTitle => 'Negotiation';

  @override
  String get negotiationEndMenuItem => 'End the negotiation';

  @override
  String get negotiationEndDialogTitle => 'End this negotiation?';

  @override
  String get negotiationEndDialogMessage => 'This action is final.';

  @override
  String get negotiationEndDialogConfirmButton => 'End it';

  @override
  String get negotiationListTitle => 'Price discussions';

  @override
  String get negotiationEmptyTitle => 'No negotiations';

  @override
  String get negotiationEmptyDescription =>
      'Your active negotiations will show up here as soon as a traveler makes an offer.';

  @override
  String get negotiationEmptySearchTripAction => 'Search for a trip';

  @override
  String get negotiationSearchHint => 'Traveler, city…';

  @override
  String negotiationFilterAllCountLabel(int count) {
    return 'All ($count)';
  }

  @override
  String negotiationFilterActiveCountLabel(int count) {
    return 'In progress ($count)';
  }

  @override
  String negotiationFilterTerminalCountLabel(int count) {
    return 'Completed ($count)';
  }

  @override
  String get negotiationEmptyActiveFilter => 'No negotiations in progress';

  @override
  String get negotiationEmptyTerminalFilter => 'No completed negotiations';

  @override
  String get negotiationSourcePillRequest => 'Request';

  @override
  String negotiationTravelerFallbackWithId(String id) {
    return 'Traveler $id';
  }

  @override
  String get negotiationStageDealPending => 'deal';

  @override
  String get negotiationStageDepositInProgress => 'deposit in progress';

  @override
  String get negotiationStageCommissionDue => 'service fee due';

  @override
  String get negotiationStagePaid => 'paid';

  @override
  String get negotiationTripCardCounterpartyFallback => 'Counterpart';

  @override
  String negotiationTripCardRoundLabel(int round, String timeAgo) {
    return 'Round $round · $timeAgo';
  }

  @override
  String get negotiationLinkTripScreenTitle => 'Link a trip';

  @override
  String get negotiationSelectTripLabel => 'Select a trip';

  @override
  String get negotiationConfirmTripLabel => 'Confirm this trip';

  @override
  String get negotiationSelectedTripCount => '1 trip';

  @override
  String negotiationLinkTripDate(String date) {
    return 'Travel date: $date';
  }

  @override
  String negotiationLinkTripKgAvailable(String kg) {
    return '$kg kg available';
  }

  @override
  String negotiationAcceptedAtPriceBanner(String amount) {
    return 'Request accepted at $amount';
  }

  @override
  String get negotiationSenderChoosesAmong => 'The sender will choose from';

  @override
  String get errorCommissionConfirmFailedTitle => 'Payment not confirmed';

  @override
  String get errorCommissionConfirmFailedMessage =>
      'We couldn\'t confirm the payment';

  @override
  String get errorCommission3dsInterruptedTitle => 'Authentication interrupted';

  @override
  String get errorCommission3dsInterruptedMessage =>
      'Bank authentication was interrupted';

  @override
  String get errorCommissionFailedTitle => 'Payment declined';

  @override
  String get errorCommissionFailedMessage =>
      'The service fee payment was declined';

  @override
  String get errorCommissionFailedNoCardMessage =>
      'No card is registered to pay the service fee.';

  @override
  String get errorCommissionFailedCardDeclinedMessage =>
      'Your card was declined.';

  @override
  String get errorCommissionFailedStripeErrorMessage =>
      'Payment service error, please try again.';

  @override
  String get errorCommissionFailedCardStatusMessage =>
      'The card payment didn\'t go through.';

  @override
  String get bidAcceptConfirmFailed => 'Confirmation failed';

  @override
  String get bidAcceptBankAuthInterrupted =>
      'Bank authentication was interrupted';

  @override
  String get bidAcceptRefused => 'Acceptance declined';

  @override
  String get negotiationMakeOfferTitle => 'Make an offer';

  @override
  String negotiationMakeOfferTakeAtLabel(String amount) {
    return 'Take for $amount';
  }

  @override
  String get negotiationMakeOfferSendButtonLabel => 'Send offer';

  @override
  String get negotiationMakeOfferSelectTravelDate => 'Select your travel date';

  @override
  String get negotiationMakeOfferSelectTrip => 'Select or create a trip';

  @override
  String get negotiationMakeOfferYourPriceLabel => 'Your price';

  @override
  String get negotiationMakeOfferCapacityLabel => 'Capacity';

  @override
  String get negotiationMakeOfferTravelDateLabel => 'Travel date';

  @override
  String negotiationMakeOfferTravelDateHint(
    String start,
    String end,
    String desired,
    int days,
  ) {
    return 'Between $start and $end (requested $desired ± $days d)';
  }

  @override
  String get negotiationMakeOfferTravelDateHintFlexible =>
      'Flexible date: pick the day you leave.';

  @override
  String negotiationMakeOfferTravelDateHintExact(String desired) {
    return '$desired only (requested date, no flexibility)';
  }

  @override
  String get negotiationMakeOfferSelectDatePlaceholder => 'Select…';

  @override
  String get negotiationMakeOfferMessageLabel => 'Message';

  @override
  String get negotiationMakeOfferMessageOptional => 'optional';

  @override
  String get negotiationMakeOfferMessageHint =>
      'I\'m traveling on that exact day…';

  @override
  String get negotiationMakeOfferInvalidPrice => 'Invalid';

  @override
  String get negotiationMakeOfferOfferSentSnackbar => 'Offer sent';

  @override
  String get negotiationMakeOfferMarketPriceLabel => 'Market price';

  @override
  String get negotiationPaySecurelyTitle => 'Pay securely';

  @override
  String get negotiationAcceptOfferTitle => 'Accept the offer';

  @override
  String get negotiationProcessingLabel => 'Processing…';

  @override
  String negotiationAcceptOfferPayButtonLabel(String amount) {
    return 'Pay ($amount)';
  }

  @override
  String negotiationAcceptOfferConfirmButtonLabel(String amount) {
    return 'Confirm ($amount)';
  }

  @override
  String get negotiationAcceptOfferPaymentContextTraveler =>
      'Payment for the accepted offer';

  @override
  String get negotiationAcceptOfferPaymentContextSender =>
      'Payment for your offer';

  @override
  String get negotiationOfferAcceptedPaidTitle => 'Offer accepted and paid!';

  @override
  String get negotiationOfferAcceptedPaidSubtitle =>
      'Your money is held and secured, the traveler only receives it once delivery is confirmed. Track your parcel from the thread.';

  @override
  String get negotiationTrackShipmentCta => 'Track your shipment';

  @override
  String get negotiationAcceptOfferAgreedSubtitleSender =>
      'You\'ve agreed on the price. The traveler will confirm their trip, then you\'ll finalize the shipment details and payment from the thread.';

  @override
  String get negotiationAcceptOfferAgreedSubtitleTravelerLinked =>
      'You\'ve agreed on the price. The sender will finalize the shipment details and payment, you\'ll be notified at every step.';

  @override
  String get negotiationAcceptOfferAgreedSubtitleTravelerUnlinked =>
      'You\'ve agreed on the price. Next step: link or create a trip for this offer so the sender can finalize the payment.';

  @override
  String get negotiationAgreementConfirmedTitle => 'Agreement confirmed!';

  @override
  String get negotiationGenericErrorSnackbar =>
      'Something went wrong. Please try again.';

  @override
  String get negotiationPriceBreakdownPaidBySender =>
      'Price paid by the sender';

  @override
  String get negotiationPriceBreakdownNetTraveler => 'Traveler\'s price';

  @override
  String get negotiationPriceBreakdownYouReceive => 'You receive';

  @override
  String get negotiationPriceBreakdownCashInHand => 'The sender hands you';

  @override
  String get negotiationPriceBreakdownCashFeeFromBalance =>
      'including the service fee, advanced from your Yadony balance';

  @override
  String get negotiationPriceBreakdownYouKeep => 'For you';

  @override
  String get negotiationPriceBreakdownTotalToSettle => 'Total to settle';

  @override
  String get negotiationPriceBreakdownPromoBadge => 'Promo';

  @override
  String negotiationAcceptOfferInfoTraveler(String price) {
    return 'By accepting, the sender will make the payment. You\'ll receive $price once delivery is confirmed, regardless of any promo code the sender uses.';
  }

  @override
  String get negotiationAcceptOfferInfoSender =>
      'By confirming, the payment is held and secured. The traveler receives the amount once delivery is confirmed.';

  @override
  String get negotiationCounterOfferTitle => 'Make a counter-offer';

  @override
  String negotiationCounterOfferSubtitle(String priceLabel, int round) {
    return '$priceLabel · Round $round/5';
  }

  @override
  String get negotiationCounterOfferYourPriceLabel => 'Your proposed price';

  @override
  String get negotiationCounterOfferMessageLabel => 'Message (optional)';

  @override
  String get negotiationCounterOfferMessageHint => 'Explain your offer…';

  @override
  String get negotiationRejectTitle => 'Decline the negotiation';

  @override
  String get negotiationRejectConfirmLabel => 'Confirm decline';

  @override
  String get negotiationRejectReasonLabel => 'Reason (optional)';

  @override
  String get negotiationPaymentRecapConfirmAgreementTitle =>
      'Confirm the agreement';

  @override
  String get negotiationPaymentRecapMobileMoneyTitle => 'Pay by mobile money';

  @override
  String negotiationPaymentRecapPayButtonLabel(String amount) {
    return 'Pay $amount';
  }

  @override
  String negotiationPaymentRecapPayMobileMoneyButton(String amount) {
    return 'Pay $amount by mobile money';
  }

  @override
  String get negotiationPaymentRecapContextConfirm =>
      'Confirming the agreement';

  @override
  String get negotiationPaymentRecapContextSecure => 'Secure payment';

  @override
  String get negotiationPaymentRecapCashSuccessSubtitle =>
      'Cash payment: you hand the amount to the traveler in person, at parcel drop-off. If canceled after drop-off, Yadony can\'t refund you immediately but will make sure the traveler gives your money back.';

  @override
  String get negotiationPaymentRecapCashHandoverLabel =>
      'To hand over to the traveler (in cash)';

  @override
  String get negotiationPaymentRecapServiceFeeLabel => 'Service fee';

  @override
  String get negotiationPaymentRecapTravelerPriceLabel => 'Traveler\'s price';

  @override
  String get negotiationPaymentRecapTotalToPayLabel => 'Total to pay';

  @override
  String get negotiationPaymentRecapCashNote =>
      'Hand over the full amount in cash to the traveler at parcel drop-off: it includes the service fee the traveler advanced from their Yadony balance.';

  @override
  String get negotiationPaymentRecapMobileMoneyNote =>
      'A payment request arrives on the number shown below. The traveler receives the amount only after delivery is confirmed.';

  @override
  String get negotiationPaymentRecapSecureNote =>
      'The amount is held and secured. The traveler receives it only after delivery is confirmed.';

  @override
  String get negotiationPaymentRecapCashBannerMessage =>
      'Cash payment in person at drop-off';

  @override
  String get negotiationPaymentRecapMobileMoneyBannerMessage =>
      'You confirm the payment on your phone. Yadony holds the money and only releases it to the traveler once delivery is confirmed.';

  @override
  String get negotiationPaymentRecapSecureBannerMessage =>
      'Secure · held until delivery';

  @override
  String get negotiationCommissionSettlementTitle => 'Insufficient balance';

  @override
  String get negotiationCommissionSettlementHint =>
      'Top up your wallet or pay the service fee directly by card.';

  @override
  String get negotiationCommissionSettlementTopupButton => 'Top up my wallet';

  @override
  String get negotiationCommissionSettlementPayCardButton => 'Pay by card';

  @override
  String get negotiationCommissionSettlementAddCardButton => 'Add a card';

  @override
  String get negotiationCardCapabilityRequiredTitle => 'Card payment required';

  @override
  String get negotiationCardCapabilityUnavailableTitle => 'Parcel unavailable';

  @override
  String get negotiationCardCapabilityRequiredBody =>
      'The sender only accepts card payment for this parcel. Activate card payments to link this trip.';

  @override
  String get negotiationCardCapabilityUnavailableBody =>
      'The sender only accepts card payment for this parcel. Receiving card payments depends on the country of residence in your profile, not on the country you\'re in: Stripe doesn\'t yet support opening a payment account from that country. You can link parcels paid in cash.';

  @override
  String get negotiationCardCapabilityActivateButton =>
      'Activate card payments';

  @override
  String get negotiationCardCapabilityUnderstoodButton => 'Got it';

  @override
  String get negotiationCardCapabilityCountryMissingBody =>
      'The sender only accepts card payment for this parcel. Add your country of residence to activate card payments.';

  @override
  String get negotiationCardCapabilitySetCountryButton => 'Add my country';

  @override
  String negotiationCardCapabilityProfileCountry(String country) {
    return 'Your country of residence (profile): $country';
  }

  @override
  String get negotiationCardCapabilityChangeCountryButton =>
      'Change my country of residence';

  @override
  String get requestPublicCardOnlyWarning =>
      'This parcel only accepts card payment: activate card payments to offer your trip.';

  @override
  String get requestPublicCardOnlyWarningCountryMissing =>
      'This parcel only accepts card payment: add your country of residence to activate card payments.';

  @override
  String get requestPublicCardOnlyWarningCountryUnsupported =>
      'This parcel only accepts card payment. Receiving card payments depends on the country of residence in your profile, not on the country you\'re in. Stripe doesn\'t support it from that country yet.';

  @override
  String requestPublicCardOnlyWarningResidenceCountry(String country) {
    return 'This parcel only accepts card payment. Receiving card payments depends on the country of residence in your profile ($country), not on the country you\'re in. Stripe doesn\'t support it from that country yet.';
  }

  @override
  String negotiationCardRoundShortLabel(int round, String timeAgo) {
    return 'Rd. $round/5 · $timeAgo';
  }

  @override
  String get negotiationMakeOfferConfidenceHigh => 'high';

  @override
  String get negotiationMakeOfferConfidenceMedium => 'medium';

  @override
  String get negotiationMakeOfferConfidenceLow => 'low';

  @override
  String get profileSheetRatingLabel => 'Rating';

  @override
  String bidDetailUntil(String date) {
    return 'until $date';
  }

  @override
  String get bidDetailFallbackDestination => 'destination';

  @override
  String get bidDetailReportNoShowConfirmButton => 'Report the no-show';

  @override
  String get bidDetailContestButton => 'I contest';

  @override
  String get bidDetailNoShowReportedTitle => '⏳ No-show reported';

  @override
  String get bidDetailNoShowContestedTitle => '⚖ No-show contested';

  @override
  String get bidDetailDeliveryNoShowReporterContestedSubtitle =>
      'The other party is contesting your report. Our team is reviewing the request and will keep you informed.';

  @override
  String get bidDetailDeliveryNoShowReporterPendingSubtitle =>
      'Report sent. The other party has 24 hours to contest. Our team will then decide.';

  @override
  String get bidDetailDeliveryNoShowContestSentTitle => '⚖ Contest sent';

  @override
  String get bidDetailDeliveryNoShowAlertTitle =>
      '⚠ A no-show has been reported';

  @override
  String get bidDetailDeliveryNoShowContestSentSubtitle =>
      'Your contest has been sent. Our team is reviewing the request and will keep you informed.';

  @override
  String get bidDetailDeliveryNoShowAlertSubtitle =>
      'A delivery no-show has been reported on this shipment. You can contest it if this report is wrong.';

  @override
  String bidDetailDeliveryNoShowAlertSubtitleUntil(String date, String time) {
    return 'A delivery no-show has been reported on this shipment. You can contest it until $date at $time if this report is wrong.';
  }

  @override
  String get bidDetailDeliveryNoShowContestButton => 'Contest this report';

  @override
  String get bidDetailSenderPendingSubtitle =>
      'You\'ll be notified as soon as they reply.';

  @override
  String bidDetailSenderAwaitingPaymentSubtitle(String amount) {
    return 'Your payment of $amount will be held until delivery.';
  }

  @override
  String bidDetailSenderEscrowedSubtitle(String amount) {
    return '$amount on hold. Waiting for the traveler\'s reply.';
  }

  @override
  String get bidDetailSenderAcceptedInstructions =>
      'Show the QR code, or stick it on the parcel.';

  @override
  String get bidDetailSenderTravelerFallback => 'the traveler';

  @override
  String bidDetailSenderHandedOverSubtitleWithDate(String date) {
    return 'Boarding scheduled for $date.';
  }

  @override
  String get bidDetailSenderHandedOverSubtitleDefault => 'Parcel handed over.';

  @override
  String bidDetailSenderInTransitEta(String time, String city) {
    return 'Arrival expected $time in $city.';
  }

  @override
  String bidDetailSenderInTransitEnRoute(String city) {
    return 'On the way to $city.';
  }

  @override
  String get bidDetailSenderInTransitTicketNote =>
      'The pickup code is on your ticket.';

  @override
  String get bidDetailSenderArrivedSubtitleDefault =>
      'The traveler has arrived, pickup instructions are coming soon.';

  @override
  String get bidDetailSenderArrivedSubtitleSeeInstructions =>
      'The traveler has arrived. Their pickup instructions are just below.';

  @override
  String get bidDetailSenderDeliveredSubtitle =>
      'Payment released to the traveler.';

  @override
  String get bidDetailSenderWindowExpiredTitle => '⚠ Drop-off window expired';

  @override
  String bidDetailSenderWindowExpiredSubtitle(String window) {
    return 'Drop-off was possible $window. You can cancel your request at no cost. If the traveler did not show up, report their absence.';
  }

  @override
  String bidDetailSenderWindowExpiredSubtitleWithFee(String window) {
    return 'Drop-off was possible $window. You can cancel your request: a cancellation fee may apply depending on the departure date. If the traveler did not show up, report their absence.';
  }

  @override
  String get bidDetailSenderReportNoShowButton =>
      'Report the traveler\'s no-show';

  @override
  String get bidDetailSenderNoShowSheetTitle => 'Did the traveler not show up?';

  @override
  String get bidDetailSenderNoShowSheetBody =>
      'The traveler didn\'t show up at the drop-off point.';

  @override
  String get bidDetailSenderNoShowSheetHint =>
      'Your shipment will be canceled right away. If you paid online, you\'ll get a full refund.';

  @override
  String get bidDetailSenderContestationExpired => 'Expired';

  @override
  String bidDetailSenderContestCountdown(String timeLeft) {
    return '⏱ Time left to contest: $timeLeft';
  }

  @override
  String get bidDetailSenderNoShowByTravelerTitle =>
      '⚠ No-show reported by the traveler';

  @override
  String get bidDetailSenderNoShowByTravelerSubtitle =>
      'They indicate you weren\'t at the drop-off point.';

  @override
  String get bidDetailSenderConfirmNoShowButton => 'I confirm';

  @override
  String get bidDetailSenderContestSheetTitle => 'Contest the no-show';

  @override
  String get bidDetailSenderContestConfirmButton => 'Confirm the contest';

  @override
  String get bidDetailSenderContestSheetBody =>
      'You\'re contesting the no-show reported by the traveler.';

  @override
  String get bidDetailSenderContestSheetHint =>
      'Our team will review your request and contact you within 24 hours.';

  @override
  String get bidDetailSenderConfirmSheetTitle => 'Confirm your no-show';

  @override
  String get bidDetailSenderConfirmSheetButton => 'Confirm my no-show';

  @override
  String get bidDetailSenderConfirmSheetBody =>
      'By confirming your no-show, the shipment will be canceled and you won\'t be charged.';

  @override
  String get bidDetailSenderConfirmSheetBodyWithFee =>
      'By confirming your no-show, the shipment will be canceled. A cancellation fee may be deducted from your refund depending on the departure date.';

  @override
  String get bidDetailTravelerPendingTitle => '📨 New shipment request';

  @override
  String bidDetailTravelerPendingSubtitle(String amount) {
    return 'You earn $amount if you accept. Check the parcel below, then accept or decline.';
  }

  @override
  String get bidDetailTravelerWindowExpiredTitle =>
      '⚠ Drop-off deadline passed';

  @override
  String bidDetailTravelerWindowExpiredSubtitleWithWindow(String window) {
    return 'Drop-off was possible $window. Did the sender not show up?';
  }

  @override
  String get bidDetailTravelerWindowExpiredSubtitleDefault =>
      'Did the sender not show up at the drop-off point?';

  @override
  String get bidDetailTravelerReportNoShowButton =>
      'Report the sender\'s no-show';

  @override
  String get bidDetailTravelerNoShowSheetTitle => 'Did the sender not show up?';

  @override
  String get bidDetailTravelerNoShowSheetBody =>
      'The sender didn\'t show up at the drop-off point.';

  @override
  String get bidDetailTravelerNoShowSheetHint =>
      'The sender will have 24 hours to contest. If they don\'t respond, the shipment will be canceled.';

  @override
  String get bidDetailTravelerNoShowContestedSubtitle =>
      'The sender is contesting your report. Our team is reviewing the request and will keep you informed.';

  @override
  String get bidDetailTravelerNoShowPendingSubtitle =>
      'Report sent. The sender has 24 hours to confirm or contest. If there\'s no response, the shipment will be canceled automatically.';

  @override
  String bidDetailTravelerNoShowPendingSubtitleUntil(String date, String time) {
    return 'Report sent. The sender has until $date at $time to confirm or contest. If there\'s no response, the shipment will be canceled automatically.';
  }

  @override
  String get bidDetailGainCashTopLabel => 'You collect';

  @override
  String bidDetailGainCashAmount(String amount) {
    return '$amount in cash';
  }

  @override
  String get bidDetailGainCashNote =>
      'Service fee advanced from your Yadony balance, paid back by the sender in this amount.';

  @override
  String bidDetailGainCashGrossDetail(String commission, String net) {
    return '$net for you + $commission service fee, advanced from your Yadony balance and paid back by the sender in this amount.';
  }

  @override
  String get bidDetailGainCashPill => 'Cash';

  @override
  String get bidDetailGainReceivedTopLabel => 'You received';

  @override
  String get bidDetailGainMobileMoneyPaidNote =>
      'Paid to your mobile money account.';

  @override
  String get bidDetailGainPaidPill => '● Paid';

  @override
  String get bidDetailGainReceivingTopLabel => 'You receive';

  @override
  String get bidDetailGainMobileMoneyPendingNote =>
      'Paid to your mobile money account on delivery.';

  @override
  String get bidDetailGainMobileMoneyPill => '📱 mobile money';

  @override
  String get bidDetailGainReceivedPill => '● Received';

  @override
  String get bidDetailGainCancelledTopLabel => 'Payment';

  @override
  String get bidDetailGainCancelledNote => 'Payment canceled.';

  @override
  String get bidDetailGainEscrowedNote => 'Released on delivery.';

  @override
  String get bidDetailGainEscrowedPill => '🔒 on hold';

  @override
  String get bidDetailCardDeclinedTitle => 'Payment declined';

  @override
  String get bidDetailCardDeclinedHint =>
      'Change the card used for your service fee to accept this request.';

  @override
  String get bidDetailChangeCommissionCard => 'Change my service fee card';

  @override
  String get bidDetailInsufficientBalanceTitle => 'Insufficient balance';

  @override
  String get bidDetailInsufficientBalanceHint =>
      'Top up your wallet or pay the service fee directly by card.';

  @override
  String get bidDetailTopupWallet => 'Top up my wallet';

  @override
  String get bidDetailPayByCard => 'Pay by card';

  @override
  String get bidDetailAddCard => 'Add a card';

  @override
  String get bidDetailAcceptedSetHandoverWindow =>
      'Request accepted! Now set the drop-off window.';

  @override
  String get bidDetailTravelerNoShowReportedSnackbar =>
      'Traveler no-show reported: your shipment has been canceled.';

  @override
  String get bidDetailNoShowReportedSnackbar =>
      'No-show reported. The sender has 24 hours to contest.';

  @override
  String get bidDetailDeliveryNoShowReportedSnackbar =>
      'No-show reported. The other party has 24 hours to contest.';

  @override
  String get bidDetailContestSentSnackbar =>
      'Contest sent. Our team will review your request.';

  @override
  String get bidDetailNoShowConfirmedSnackbar =>
      'No-show confirmed. The shipment has been canceled, you will not be charged.';

  @override
  String get bidDetailNoShowConfirmedSnackbarWithFee =>
      'No-show confirmed. The shipment has been canceled.';

  @override
  String get bidDetailCancelledAfterHandoverSnackbar =>
      'Trip canceled. Return the parcel within 3 days using the return code.';

  @override
  String get bidDetailReturnConfirmedSnackbar =>
      'Return confirmed. The parcel has been returned.';

  @override
  String get bidDetailAcceptedSnackbar => 'Request accepted!';

  @override
  String get bidDetailRejectedSnackbar => 'Request declined.';

  @override
  String get bidDetailPresenceConfirmedSnackbar => 'Presence confirmed!';

  @override
  String get bidDetailCancelledSnackbar =>
      'Request canceled. The sender will be refunded.';

  @override
  String get bidDetailDeletedSnackbar => 'Request deleted.';

  @override
  String get bidDetailGoneTitle => 'This request no longer exists';

  @override
  String get bidDetailGoneBody =>
      'It was cancelled and removed. Your current parcels are in My shipments.';

  @override
  String get bidDetailGoneAction => 'View my shipments';

  @override
  String get bidDetailShareTracking => 'Share tracking';

  @override
  String get bidDetailOptionsTitle => 'Options';

  @override
  String get bidDetailDeclineRequestTitle => 'Decline the request';

  @override
  String get bidDetailDeclineRequestSubtitle =>
      'Choose a reason: the sender will see it.';

  @override
  String get bidDetailConfirmDecline => 'Confirm the decline';

  @override
  String get bidRejectionReasonNoCapacity => 'Not enough room';

  @override
  String get bidRejectionReasonContentNotAccepted =>
      'Parcel contents not accepted';

  @override
  String get bidRejectionReasonHandoverNotPossible =>
      'Handover not possible (place or time)';

  @override
  String get bidRejectionReasonTripChanged => 'Change of trip plans';

  @override
  String get bidRejectionReasonOther => 'Other reason';

  @override
  String bidRejectionReasonShown(String reason) {
    return 'Traveler\'s reason: $reason';
  }

  @override
  String get bidDetailConfirmPresence => 'Confirm my presence';

  @override
  String get bidDetailPayMyShipment => 'Pay for my shipment';

  @override
  String get bidDetailDeleteRequest => 'Delete this request';

  @override
  String get bidDetailDeleteRejectedBody =>
      'This declined request will be permanently removed from your list.';

  @override
  String get bidDetailReportTripLabel => 'Report this trip';

  @override
  String get bidDetailReportSubtitle => 'Report a problem to Yadony support';

  @override
  String get bidDetailContactTravelerLabel => 'Contact the traveler';

  @override
  String get bidDetailContactTravelerSubtitle =>
      'Send a message to the traveler';

  @override
  String get bidDetailShareTrackingSubtitle =>
      'Send the tracking link to the recipient';

  @override
  String get bidDetailCancelRefundAutoSubtitle =>
      'Your payment will be refunded automatically';

  @override
  String get bidDetailCancelRefundAutoSubtitleWithFee =>
      'Automatic refund, minus any cancellation fee';

  @override
  String get bidDetailCancelAfterHandoverOptionSubtitle =>
      'Full refund · you get your parcel back';

  @override
  String get bidDetailCancelAfterHandoverOptionSubtitleWithFee =>
      'You get your parcel back · cancellation fee may apply';

  @override
  String get bidDetailRemoveFromHistorySubtitle =>
      'Permanently remove from your history';

  @override
  String get bidDetailCancelConfirmBody =>
      'Are you sure you want to cancel your shipment request? This action is final.';

  @override
  String get bidDetailNo => 'No';

  @override
  String get bidDetailConfirmCancelButton => 'Yes, cancel';

  @override
  String get bidDetailCancelAfterHandoverTitle => 'Cancel after drop-off?';

  @override
  String get bidDetailCancelAfterHandoverBody =>
      'The parcel is already with the traveler. You will be fully refunded and get your parcel back: the traveler will confirm the return by entering your return code.';

  @override
  String get bidDetailCancelAfterHandoverBodyWithFee =>
      'The parcel is already with the traveler. You will get your parcel back: the traveler will confirm the return by entering your return code.';

  @override
  String get bidDetailCancelAfterHandoverBodyUnknownFee =>
      'The parcel is already with the traveler. You will be refunded, minus any cancellation fee, and get your parcel back: the traveler will confirm the return by entering your return code.';

  @override
  String cancelFeeRetained(String fee) {
    return 'A cancellation fee of $fee will be deducted.';
  }

  @override
  String cancelFeeRefunded(String refund) {
    return 'You will get $refund back.';
  }

  @override
  String cancelFeeReasonDays(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'The trip leaves in $days days: the fee is $percent% of the amount paid.',
      one: 'The trip leaves in 1 day: the fee is $percent% of the amount paid.',
    );
    return '$_temp0';
  }

  @override
  String cancelFeeReasonHours(int hours, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'The trip leaves in $hours hours: the fee is $percent% of the amount paid.',
      one:
          'The trip leaves in 1 hour: the fee is $percent% of the amount paid.',
    );
    return '$_temp0';
  }

  @override
  String cancelFeeReasonSoon(int percent) {
    return 'The trip leaves in less than an hour: the fee is $percent% of the amount paid.';
  }

  @override
  String cancelFeeReasonRate(int percent) {
    return 'The fee is $percent% of the amount paid.';
  }

  @override
  String get cancelFeeLaterCostsMore => 'Cancelling later costs more.';

  @override
  String cancelFeeLeavesInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'The trip leaves in $days days.',
      one: 'The trip leaves in 1 day.',
    );
    return '$_temp0';
  }

  @override
  String cancelFeeLeavesInHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'The trip leaves in $hours hours.',
      one: 'The trip leaves in 1 hour.',
    );
    return '$_temp0';
  }

  @override
  String get cancelFeeLeavesSoon => 'The trip leaves in less than an hour.';

  @override
  String cancelFeeCapped(String fee) {
    return 'Fee capped at $fee per parcel.';
  }

  @override
  String get cancelFeeRecheckFailed =>
      'We couldn\'t re-check the amount and it may have gone up. Confirm again to cancel.';

  @override
  String get cancelFeeIncreased =>
      'The fee just went up. Check the amount before you confirm.';

  @override
  String get bidDetailMoreDetails => 'More details';

  @override
  String get bidDetailSectionTodo => 'To do';

  @override
  String get bidDetailSectionShipment => 'Your shipment';

  @override
  String get senderTileSuivi => 'Tracking';

  @override
  String get senderTileLieux => 'Places';

  @override
  String get senderTileColis => 'Parcel and recipient';

  @override
  String senderTileColisSubtitle(String weight, String recipient) {
    return '$weight · for $recipient';
  }

  @override
  String get senderTileDetailsSubtitle => 'Reference, drop-off, tracking link';

  @override
  String get senderTilePrevenirCode => 'Send the pickup code';

  @override
  String get senderTilePrevenirLink => 'Send the tracking link';

  @override
  String get senderTileBadgeCodeReady => 'Code ready';

  @override
  String get senderTileBadgeCurrentStep => 'Current step';

  @override
  String get todoTileBadgeReplyNeeded => 'Reply needed';

  @override
  String get senderTodoAmendmentBadgePending => 'Pending';

  @override
  String get senderTodoAmendmentBadgePaymentDue => 'Payment due';

  @override
  String travelerTodoSupplementSummary(String amount) {
    return '$amount fee to confirm';
  }

  @override
  String get senderTodoRecipientSummary => 'Declined the parcel';

  @override
  String get senderTodoRecipientRequested =>
      'The traveler asks for another one';

  @override
  String senderTodoRescheduleSummary(String deadline) {
    return 'Reply by $deadline';
  }

  @override
  String get senderTodoRescheduleChoice => 'Keep it or cancel at no cost';

  @override
  String senderTodoAmendmentSummary(String weight, String amount) {
    return '$weight extra · $amount';
  }

  @override
  String senderTodoAmendmentAmount(String amount) {
    return '$amount extra';
  }

  @override
  String get bidDetailSectionTransport => 'Your trip';

  @override
  String get travelerTileBadgeTodo => 'To do';

  @override
  String get travelerTileLieux => 'Places';

  @override
  String travelerTileLieuxDropoff(String place) {
    return 'Drop-off in $place';
  }

  @override
  String travelerTileLieuxDeadline(String date, String time) {
    return 'Drop-off before $date at $time';
  }

  @override
  String travelerTileLieuxPickup(String place) {
    return 'Pickup in $place';
  }

  @override
  String get travelerTileColis => 'Parcel and recipient';

  @override
  String travelerTileColisSubtitle(String weight, String recipient) {
    return '$weight · for $recipient';
  }

  @override
  String get travelerTileDetailsSubtitle => 'Reference, drop-off, trip';

  @override
  String get bidDetailSectionDropoff => 'Parcel drop-off';

  @override
  String get bidDetailLocationLabel => 'Location';

  @override
  String get bidDetailHandoverStatusLabel => 'Drop-off';

  @override
  String get bidDetailPresenceConfirmedLabel => 'Presence confirmed';

  @override
  String get bidDetailParcelHandedOverValue => 'Parcel handed over ✓';

  @override
  String get bidDetailYesValue => 'Yes ✓';

  @override
  String get bidDetailNotYetValue => 'Not yet';

  @override
  String get bidDetailPricePerKgLabel => 'Price per kg';

  @override
  String get bidDetailSectionTrackingLink => 'Tracking link';

  @override
  String get bidDetailSectionLegal => 'Legal liability';

  @override
  String get bidDetailDisclaimerSignedNoDate => 'Disclaimer signed';

  @override
  String bidDetailDisclaimerSignedCompact(String date, String time) {
    return 'Disclaimer signed on $date $time';
  }

  @override
  String get bidDetailContactSenderLabel => 'Contact the sender';

  @override
  String get bidDetailContactSenderSubtitle => 'Send a message to the sender';

  @override
  String get bidDetailParcelDetailsLabel => 'Parcel details';

  @override
  String get bidDetailParcelDetailsSubtitle =>
      'View the parcel and recipient information';

  @override
  String get bidDetailReportSenderLabel => 'Report the sender';

  @override
  String get bidDetailCancelTransportLabel => 'Cancel this transport';

  @override
  String get bidDetailCancelTransportHandedOverSubtitle =>
      'You will need to return the parcel within 3 days';

  @override
  String get bidDetailCancelTransportAcceptedSubtitle =>
      'The sender will be refunded automatically';

  @override
  String get bidDetailRefuseParcelLabel => 'The parcel doesn\'t match';

  @override
  String get bidDetailRefuseParcelSubtitle =>
      'Refuse it with no penalty, the sender is refunded';

  @override
  String get parcelRefusalTitle => 'Refuse the parcel';

  @override
  String get parcelRefusalIntro =>
      'The parcel doesn\'t match what the sender declared? Refuse it: you don\'t carry it and you get no penalty.';

  @override
  String get parcelRefusalDeclaredTitle => 'Declared by the sender';

  @override
  String parcelRefusalDeclaredWeight(String weight) {
    return 'Weight: $weight kg';
  }

  @override
  String get parcelRefusalReasonLabel => 'What\'s wrong';

  @override
  String get parcelRefusalReasonContentMismatch =>
      'Content differs from the declaration';

  @override
  String get parcelRefusalReasonContentMismatchHint =>
      'E.g. a phone declared as 1 kg of clothes';

  @override
  String get parcelRefusalReasonOverweight => 'Heavier than declared';

  @override
  String get parcelRefusalReasonProhibited => 'Prohibited item';

  @override
  String get parcelRefusalReasonProhibitedHint =>
      'Or content you refuse on this trip';

  @override
  String get parcelRefusalReasonOther => 'Other reason';

  @override
  String get parcelRefusalDetailsLabel => 'Details';

  @override
  String get parcelRefusalDetailsHint => 'What you noticed (optional)';

  @override
  String get parcelRefusalDetailsRequiredHint => 'Explain what you noticed';

  @override
  String get parcelRefusalPhotoLabel => 'Photo of the parcel';

  @override
  String get parcelRefusalPhotoHelp =>
      'Required: it serves as proof if you disagree.';

  @override
  String get parcelRefusalTakePhoto => 'Take a photo';

  @override
  String get parcelRefusalRetakePhoto => 'Retake the photo';

  @override
  String get parcelRefusalRemovePhoto => 'Remove the photo';

  @override
  String get parcelRefusalPhotoFailed =>
      'This photo couldn\'t be read. Try again.';

  @override
  String get parcelRefusalConsequences =>
      'The sender is notified and fully refunded. Repeated refusals suspend their account.';

  @override
  String get parcelRefusalCashNotice =>
      'Cash payment: give back any money the sender already handed you. The Yadony service fee already paid is given back to you.';

  @override
  String get parcelRefusalHandedOverNotice =>
      'You already scanned this parcel: give it back to the sender on the spot.';

  @override
  String get parcelRefusalSubmit => 'Refuse the parcel';

  @override
  String get parcelRefusalSuccess =>
      'Parcel refused. The sender is notified and refunded.';

  @override
  String get parcelRefusalSuccessCash =>
      'Parcel refused. The sender is notified.';

  @override
  String get bidDetailPayByMobileMoney => 'Pay by mobile money';

  @override
  String get bidDetailShowPickupQr => 'Show the drop-off QR';

  @override
  String get bidDetailTrackParcel => 'Track my parcel';

  @override
  String get bidDetailRateTraveler => 'Rate the traveler';

  @override
  String get bidDetailDeleteRequestQuestionTitle => 'Delete this request?';

  @override
  String get bidDetailDeleteRequestDefaultBody =>
      'It will be permanently removed from your history.';

  @override
  String get bidDetailAwaitingSenderMobileMoneyPayment =>
      'Awaiting the sender\'s payment (mobile money).';

  @override
  String get bidDetailScanParcelQr => 'Scan the parcel QR';

  @override
  String get bidDetailScanTransitLabel => 'Scan the transit';

  @override
  String get bidDetailScanTransitSubtitle =>
      'Optional step: record the parcel\'s passage.';

  @override
  String get bidDetailScanPending => 'Scan on hold';

  @override
  String get bidDetailHandoverLockedLabel => 'Available at departure';

  @override
  String get bidDetailConfirmHandover => 'Confirm the drop-off';

  @override
  String get bidDetailQrSheetTitle => 'Parcel QR';

  @override
  String get bidDetailQrSaveErrorSnackbar => 'Unable to save the image';

  @override
  String get bidDetailQrSavedSnackbar => 'QR code saved to your gallery';

  @override
  String get bidDetailQrShareSubject => 'Yadony parcel QR';

  @override
  String get bidDetailQrShareText => 'QR to show or stick on the parcel.';

  @override
  String get bidDetailQrShareErrorSnackbar => 'Unable to share the QR code';

  @override
  String get bidDetailQrInstructions =>
      'Scanned by the traveler at drop-off, then at every step until pickup. You can also print it and stick it on the parcel.';

  @override
  String get bidDetailReturnCodeTitle => 'Return code';

  @override
  String get bidDetailReturnCodeSubtitle =>
      'To share with the traveler when picking up your parcel';

  @override
  String get bidDetailReturnCodeCopiedSnackbar => 'Code copied';

  @override
  String get bidDetailReturnCopyCode => 'Copy the code';

  @override
  String bidDetailReturnDeadlineHint(String date) {
    return 'The traveler must return the parcel to you before $date. Only give them this code when picking up your parcel.';
  }

  @override
  String get bidDetailReturnNoDeadlineHint =>
      'Only give this code to the traveler when picking up your parcel.';

  @override
  String get bidDetailReturnedTitle => 'Parcel returned';

  @override
  String get bidDetailReturnedSubtitle =>
      'The traveler has confirmed returning the parcel to you.';

  @override
  String get bidDetailReturnEntryTitle => 'Confirm the return';

  @override
  String get bidDetailReturnEntrySubtitle =>
      'Enter the return code provided by the sender';

  @override
  String get bidDetailReturnConfirmButton => 'Confirm the return';

  @override
  String get bidDetailReturnConfirmHint =>
      'By confirming, you declare that you have returned the parcel to the sender.';

  @override
  String get ticketPickupCode => 'Pickup code';

  @override
  String get bidDetailPaymentCardTitle => 'Payment';

  @override
  String bidDetailMobileMoneySecuredLabel(String amount) {
    return 'Mobile money payment, kept safe by Yadony until delivery: $amount';
  }

  @override
  String get bidDetailMobileMoneyBadge => 'Mobile money';

  @override
  String bidDetailCashAtDropoffAmountLabel(String amount) {
    return 'To pay in cash at drop-off: $amount';
  }

  @override
  String get bidDetailCashBadge => 'Cash';

  @override
  String get bidDetailPaymentReleasedLabel => 'Payment released ✓';

  @override
  String bidDetailAmountRefundedLabel(String amount) {
    return '$amount refunded';
  }

  @override
  String bidDetailEscrowedUntilDeliveryLabel(String amount) {
    return '$amount on hold: released at delivery';
  }

  @override
  String get bidDetailPaymentFailedLabel => 'Payment failed';

  @override
  String bidDetailPaymentToPayLabel(String amount) {
    return '$amount to pay';
  }

  @override
  String bidDetailShareTrackingMessage(String url) {
    return 'Track your Yadony parcel in real time:\n$url';
  }

  @override
  String recipientNotifyTitle(String name) {
    return 'Let $name know';
  }

  @override
  String get recipientNotifyFallbackName => 'the recipient';

  @override
  String recipientNotifyBodyLink(String name) {
    return 'Send the tracking link on WhatsApp: $name can follow the parcel in real time, no account needed.';
  }

  @override
  String recipientNotifyBodyCode(String name) {
    return 'The pickup code is ready. Send it to $name: the traveler will ask for it at handover.';
  }

  @override
  String recipientNotifyBodyCodeDelivery(String name) {
    return 'The pickup code is ready. Send it to $name: the traveler will ask for it on delivery.';
  }

  @override
  String get recipientNotifyButtonLink => 'Notify on WhatsApp';

  @override
  String get recipientNotifyButtonCode => 'Send the code on WhatsApp';

  @override
  String recipientNotifyGreeting(String name) {
    return 'Hi $name,';
  }

  @override
  String get recipientNotifyGreetingAnonymous => 'Hi,';

  @override
  String recipientNotifyRoute(String from, String to) {
    return ' ($from → $to)';
  }

  @override
  String recipientNotifyMessageLink(String route, String url) {
    return 'I\'m sending you a parcel with Yadony$route. Follow it in real time: $url';
  }

  @override
  String recipientNotifyMessageCode(String route, String code, String url) {
    return 'for your Yadony parcel$route, the traveler will ask you for this code at handover: $code\nLive tracking: $url';
  }

  @override
  String recipientNotifyMessageCodeDelivery(
    String route,
    String code,
    String url,
  ) {
    return 'for your Yadony parcel$route, the traveler will ask you for this code on delivery: $code\nLive tracking: $url';
  }

  @override
  String recipientNotifyCashLine(String amount) {
    return 'Have $amount in cash ready for the traveler, on delivery.';
  }

  @override
  String get recipientNotifyMessageInvite =>
      'Download Yadony to track your parcels and send your own: https://yadony.com';

  @override
  String bidDetailTrackingShareSubject(String number) {
    return 'Yadony parcel tracking · $number';
  }

  @override
  String get bidSenderRoleTag => 'Sender';

  @override
  String get bidDetailRatingSentBadge => 'Rating sent';

  @override
  String get bidDetailParcelRecipientTitle => 'Parcel & recipient';

  @override
  String get bidDetailCancelRequestLabel => 'Cancel the request';

  @override
  String get bidDetailParcelLabel => 'Parcel';

  @override
  String bidDetailParcelWeightWithAdded(String total, String added) {
    return '$total ($added added)';
  }

  @override
  String get bidDetailRecipientLabel => 'Recipient';

  @override
  String get bidDetailPhoneLabel => 'Phone';

  @override
  String get bidDetailDescriptionLabel => 'Description';

  @override
  String get bidDetailCopyTrackingLinkButton => 'Copy the link';

  @override
  String get bidDetailTrackingLinkCopiedMessage => 'Link copied';

  @override
  String get bidDetailAcceptRequestButton => 'Accept';

  @override
  String get bidDetailDeclineRequestButton => 'Decline';

  @override
  String get bidDetailAskQuestionButton => 'Ask a question';

  @override
  String get ticketReturnCodeButton => 'Return code';

  @override
  String get ticketConfirmReturnButton => 'Confirm the return';

  @override
  String get ticketParcelReturnedLabel => 'Parcel returned';

  @override
  String get ticketViewAlternativeTripsButton => 'View alternative trips';

  @override
  String get ticketQrButtonCompact => 'Parcel QR';

  @override
  String get ticketQrButtonSubtitle => 'To show or stick on the parcel';

  @override
  String get ticketAwaitingTravelerConfirmation =>
      'Waiting for the traveler\'s confirmation';

  @override
  String get ticketAwaitingSenderCardPayment => 'Waiting for your payment';

  @override
  String get ticketSenderAwaitingMobileMoneyHint =>
      'The traveler has accepted: pay by mobile money from the button below to secure your shipment.';

  @override
  String get ticketTravelerAwaitingPayment =>
      'Waiting for the sender\'s payment';

  @override
  String get ticketParcelDeliveredLabel => 'Parcel delivered';

  @override
  String get ticketRequestClosedMessage => 'This request is closed.';

  @override
  String get ticketClosedNoShowReason => 'No-show recorded';

  @override
  String get ticketClosedParcelRefusedReason => 'Parcel refused at handover';

  @override
  String get ticketClosedParcelRefusedReasonSender =>
      'The traveler refused the parcel at handover';

  @override
  String get ticketClosedExpiredReason => 'Request expired';

  @override
  String get ticketHandoverDeadlineExpiredTitle => 'Drop-off deadline passed';

  @override
  String get ticketHandoverDeadlineExpiredSender =>
      'The drop-off deadline has passed: request cancelled. Any payment is refunded to you in full.';

  @override
  String get ticketHandoverDeadlineExpiredTraveler =>
      'The drop-off deadline has passed: request cancelled.';

  @override
  String get ticketMiniStatWeightLabel => 'Weight';

  @override
  String get ticketMiniStatCategoryLabel => 'Type';

  @override
  String get ticketCopyCodeButton => 'Copy the code';

  @override
  String get ticketCodeCopiedSnackbar => 'Code copied';

  @override
  String get ticketUpdatingLabel => 'Updating…';

  @override
  String get ticketHideCodeFromTrackingPageButton =>
      'Remove the code from the tracking page';

  @override
  String get ticketShowCodeOnTrackingPageButton =>
      'Show the code on the tracking page';

  @override
  String get ticketCodeVisibleOnTrackingPageLabel =>
      'Code visible on the tracking page';

  @override
  String get ticketRegeneratingLabel => 'Regenerating…';

  @override
  String ticketRegenerateAvailableInLabel(String remaining) {
    return 'Available in $remaining';
  }

  @override
  String get ticketRegenerateCodeButton => 'Regenerate the code';

  @override
  String ticketRegenerateLimitReachedMessage(String remaining) {
    return 'Limit of 5 regenerations reached. The button will reactivate automatically in $remaining.';
  }

  @override
  String get ticketShareCodeManuallyHint =>
      'Send this code to your recipient by your own means (SMS, WhatsApp…). Don\'t give it to the traveler: they will ask the recipient for it at handover.';

  @override
  String get ticketStatusAwaitingPaymentSenderLabel => 'To pay';

  @override
  String get ticketStatusAwaitingPaymentTravelerLabel => 'Payment pending';

  @override
  String get ticketStatusPendingLabel => 'Pending';

  @override
  String get ticketStatusAcceptedLabel => 'Confirmed';

  @override
  String get ticketStatusHandedOverLabel => 'On the way';

  @override
  String get ticketStatusInTransitLabel => 'In transit';

  @override
  String get ticketStatusArrivedLabel => 'Arrived';

  @override
  String get ticketStatusDeliveredLabel => 'Delivered';

  @override
  String get ticketStatusRejectedLabel => 'Declined';

  @override
  String get ticketStatusCancelledLabel => 'Canceled';

  @override
  String get ticketStatusNoShowLabel => 'No-show';

  @override
  String get ticketStatusParcelRefusedLabel => 'Parcel refused';

  @override
  String get ticketStatusExpiredLabel => 'Expired';

  @override
  String ticketShareTrackingMessage(String trackingNumber) {
    return 'Track my Yadony parcel #$trackingNumber';
  }

  @override
  String ticketShareTrackingMessageWithLink(
    String trackingNumber,
    String link,
  ) {
    return 'Track my Yadony parcel #$trackingNumber in real time:\n$link';
  }

  @override
  String get ticketTrackingNumberSectionLabel => 'Tracking number';

  @override
  String get ticketTrackingNumberCopiedSnackbar => 'Number copied';

  @override
  String get ticketHeaderTagline => 'YADONY · PARCEL TRANSPORT';

  @override
  String get ticketDepartureLabel => 'Departure';

  @override
  String get ticketArrivalLabel => 'Arrival';

  @override
  String get shipmentBadgeInTransit => 'In transit';

  @override
  String get shipmentBadgeArrived => 'Arrived';

  @override
  String get shipmentBadgeHandedOver => 'Handed over';

  @override
  String get shipmentBadgeToHandOver => 'Drop-off due';

  @override
  String get shipmentBadgeWaiting => 'Pending';

  @override
  String get shipmentBadgeDelivered => 'Delivered';

  @override
  String get shipmentBadgeCancelled => 'Canceled';

  @override
  String get shipmentBadgeRejected => 'Declined';

  @override
  String get shipmentBadgeNoShow => 'No-show';

  @override
  String get shipmentBadgeExpired => 'Expired';

  @override
  String get shipmentBadgeParcelRefused => 'Parcel refused';

  @override
  String get shipmentBadgeReturnPending => 'Return pending';

  @override
  String get shipmentStepAcceptedLabel =>
      'Drop-off with the traveler coming up';

  @override
  String get shipmentStepHandedOverLabel =>
      'Parcel handed over to the traveler';

  @override
  String shipmentStepInTransitLabel(String city) {
    return 'On the way to $city';
  }

  @override
  String get shipmentDestinationFallback => 'destination';

  @override
  String get shipmentStepArrivedLabel => 'Arrived, ready to be picked up';

  @override
  String get shipmentStepDeliveredLabel => 'Delivered to destination';

  @override
  String get shipmentCtaTrackParcel => 'Track the parcel →';

  @override
  String get shipmentCtaViewQr => 'View the QR →';

  @override
  String get shipmentCtaDetails => 'Details →';

  @override
  String shipmentParcelWeightLabel(String weight) {
    return 'Parcel $weight';
  }

  @override
  String shipmentParcelWeightForRecipientLabel(
    String weight,
    String recipient,
  ) {
    return 'Parcel $weight · for $recipient';
  }

  @override
  String get shipmentStepperHandedOverLabel => 'Handed over';

  @override
  String get shipmentStepperOnTheWayLabel => 'On the way';

  @override
  String get shipmentStepperArrivedLabel => 'Arrived';

  @override
  String get shipmentStepperDeliveryLabel => 'Delivery';

  @override
  String get shipmentStatusFilterTitle => 'Filter by status';

  @override
  String shipmentStatusFilterApplyWithCount(int count) {
    return 'Apply ($count)';
  }

  @override
  String get shipmentGroupInProgress => 'In progress';

  @override
  String get shipmentGroupWaiting => 'Pending';

  @override
  String get shipmentGroupDelivered => 'Delivered';

  @override
  String get shipmentGroupNotCompleted => 'Not completed';

  @override
  String get shipmentStatusToHandOverOption => 'Drop-off due';

  @override
  String get shipmentStatusHandedOverOption => 'Handed over';

  @override
  String get shipmentStatusInTransitOption => 'In transit';

  @override
  String get shipmentStatusArrivedOption => 'Arrived';

  @override
  String get shipmentStatusAwaitingPaymentOption => 'To pay';

  @override
  String get shipmentStatusPaidOption => 'Paid';

  @override
  String get shipmentStatusDeliveredOption => 'Delivered';

  @override
  String get shipmentStatusCancelledOption => 'Canceled';

  @override
  String get shipmentStatusRejectedOption => 'Declined';

  @override
  String get shipmentStatusParcelRefusedOption => 'Parcel refused';

  @override
  String get shipmentStatusNoShowOption => 'No-show';

  @override
  String get shipmentStatusExpiredOption => 'Expired';

  @override
  String get shipmentPeriodFilterTitle => 'Filter by period';

  @override
  String get shipmentPeriodBasisDepartureLabel => 'Departure date';

  @override
  String get shipmentPeriodBasisCreationLabel => 'Creation date';

  @override
  String get shipmentPeriodLast3MonthsLabel => 'Last 3 months';

  @override
  String get shipmentPeriodThisYearLabel => 'This year';

  @override
  String get shipmentPeriodAllLabel => 'All time';

  @override
  String get shipmentPeriodCustomLabel => 'Custom';

  @override
  String get shipmentPeriodCustomSelectedLabel => 'Custom ✓';

  @override
  String shipmentReimbursementInfoMessage(String cap) {
    return 'In case of confirmed loss after investigation, Yadony reimburses up to $cap € under conditions.';
  }

  @override
  String get shipmentReimbursementSeeConditionsButton => 'See conditions';

  @override
  String get shipmentSearchFieldHint => 'City, recipient, traveler…';

  @override
  String shipmentResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '$count result',
    );
    return '$_temp0';
  }

  @override
  String get shipmentClearAllFiltersLabel => 'Clear all';

  @override
  String get shipmentDeletedSnackbar => 'Shipment deleted';

  @override
  String get shipmentDeleteConfirmTitle => 'Delete this shipment?';

  @override
  String get shipmentDeleteConfirmMessage =>
      'It will be removed from your history. This action is irreversible.';

  @override
  String get shipmentEmptyTitle => 'No shipments yet';

  @override
  String get shipmentEmptyDescription =>
      'Find a traveler and send your parcel to Africa.';

  @override
  String get shipmentEmptySearchTripAction => 'Search for a trip';

  @override
  String get shipmentFilteredEmptyMessage => 'No shipment matches your filters';

  @override
  String get shipmentLoadErrorTitle => 'Loading error';

  @override
  String get shipmentMesColisHeaderTitle => 'My parcels';

  @override
  String get shipmentTabEnRouteLabel => 'On the way';

  @override
  String get shipmentTabPubliesLabel => 'Posted';

  @override
  String get bidListFilterToReview => 'To review';

  @override
  String get bidListFilterAccepted => 'Accepted';

  @override
  String get bidListFilterCompleted => 'Completed';

  @override
  String bidListRequestsToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests to review',
      one: '$count request to review',
    );
    return '$_temp0';
  }

  @override
  String get bidListEmptyAcceptedTitle => 'No accepted requests';

  @override
  String get bidListEmptyAcceptedDescription =>
      'You haven\'t accepted any requests yet.';

  @override
  String get bidListSearchHint => 'Name or tracking number…';

  @override
  String bidListChipAll(int count) {
    return 'All ($count)';
  }

  @override
  String bidListChipActive(int count) {
    return 'Active ($count)';
  }

  @override
  String bidListChipClosed(int count) {
    return 'Closed ($count)';
  }

  @override
  String get bidListNoResultTitle => 'No results';

  @override
  String get bidListEmptyShipmentsTitle => 'No shipments';

  @override
  String bidListNoResultDescription(String query) {
    return 'No shipment matches “$query”.';
  }

  @override
  String get bidListEmptyShipmentsDescription =>
      'No shipment in this category.';

  @override
  String get bidListScanChipLabel => 'Scan QR code';

  @override
  String bidListHiddenOffers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers hidden (minimum price on)',
      one: '$count offer hidden (minimum price on)',
    );
    return '$_temp0';
  }

  @override
  String get bidListAcceptedSnackbar => 'Request accepted!';

  @override
  String get bidListRejectedSnackbar => 'Request declined.';

  @override
  String get bidListDeletedSnackbar => 'Request deleted.';

  @override
  String get bidListCardDeclinedSheetTitle => 'Payment declined';

  @override
  String get bidListCardDeclinedHint =>
      'Change the card used for your service fee to accept this request.';

  @override
  String get bidListChangeCommissionCardButton => 'Change my service fee card';

  @override
  String get bidListWalletInsufficientTitle => 'Insufficient balance';

  @override
  String get bidListWalletInsufficientHint =>
      'Top up your wallet or pay the service fee directly by card.';

  @override
  String get bidListWalletTopupButton => 'Top up my wallet';

  @override
  String get bidListPayByCardButton => 'Pay by card';

  @override
  String get bidListAddCardButton => 'Add a card';

  @override
  String get bidListDeclineButton => 'Decline';

  @override
  String get bidListDeleteDialogTitle => 'Delete this request?';

  @override
  String get bidListDeleteDialogMessage =>
      'This declined request will be permanently removed from your list.';

  @override
  String bidListPendingTitleWithCount(int count) {
    return 'To review ($count)';
  }

  @override
  String get bidListEmptyPendingTitle => 'No requests to review';

  @override
  String get bidListEmptyPendingDescription =>
      'Share your listing to receive requests.';

  @override
  String get bidListDemandesTitle => 'Requests';

  @override
  String get bidListDemandesSearchHint => 'Sender, tracking number…';

  @override
  String get bidListNoSearchResultDescription =>
      'No request matches your search.';

  @override
  String get bidListEmptyNoRequestsDescription =>
      'Post a trip to receive requests from senders.';

  @override
  String get bidListEmptyAcceptedArchiveDescription =>
      'Requests you accept will appear here.';

  @override
  String get bidListEmptyCompletedTitle => 'No completed requests';

  @override
  String get bidListEmptyCompletedDescription =>
      'Your closed requests will be archived here.';

  @override
  String get tripOwnerDeletedSnackbar => 'Trip deleted';

  @override
  String get tripOwnerPublishedTitle => 'Trip posted!';

  @override
  String tripOwnerPublishedSubtitle(String dep, String arr) {
    return 'Your trip $dep → $arr is live.';
  }

  @override
  String get tripOwnerShareMyTrip => 'Share my trip';

  @override
  String tripOwnerShareMessage(
    String dep,
    String arr,
    String date,
    String url,
  ) {
    return '✈️ I\'m traveling $dep → $arr on $date with room in my luggage!\nBook your kilos on Yadony 📦\n$url';
  }

  @override
  String get tripOwnerDraftBannerTitle => 'This trip is a draft';

  @override
  String tripAudienceViewers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people have seen your trip',
      one: '$count person has seen your trip',
      zero: 'No one has seen your trip yet',
    );
    return '$_temp0';
  }

  @override
  String tripAudiencePosterViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count views of your shared poster',
      one: '$count view of your shared poster',
    );
    return '$_temp0';
  }

  @override
  String tripAudienceLikes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count likes',
      one: '$count like',
    );
    return '$_temp0';
  }

  @override
  String get tripOwnerDraftBannerMessage =>
      'It\'s invisible to senders until it\'s published.';

  @override
  String get tripOwnerMarkArrivedButton => 'Arrived at destination';

  @override
  String get tripOwnerDeleteBlockedTitle => 'Deletion not possible';

  @override
  String get tripOwnerDeleteBlockedMessage =>
      'A parcel is committed to this trip. Cancel the parcels first, one by one, then the trip.';

  @override
  String get tripOwnerDeleteBlockedAction => 'See parcels';

  @override
  String get tripMenuCancelBlockedSubtitle => 'Cancel the parcels first';

  @override
  String get tripOwnerCancelTripButton => 'Cancel the trip';

  @override
  String get tripOwnerProLimitTitle => 'Monthly limit reached';

  @override
  String get bidListCardAmountLabel => 'Amount';

  @override
  String get bidListCardFlatRateLabel => 'Flat rate';

  @override
  String bidListCardTrackingNumberLabel(String number) {
    return 'No. $number';
  }

  @override
  String get bidListAcceptButton => 'Accept';

  @override
  String get bidListCashPaymentHint =>
      '💵 Cash payment: awaiting your response';

  @override
  String get bidListEscrowPaymentHint =>
      '💳 Payment received: awaiting your response';

  @override
  String get bidListStatusAccepted => 'Accepted';

  @override
  String get bidListStatusAwaitingPayment => 'Payment pending';

  @override
  String get bidListStatusHandedOver => 'On the way';

  @override
  String get bidListStatusInTransit => 'In transit';

  @override
  String get bidListStatusArrived => 'Arrived';

  @override
  String get bidListStatusDelivered => 'Delivered';

  @override
  String get bidListStatusNoShow => 'No-show';

  @override
  String get bidListStatusParcelRefused => 'Parcel refused';

  @override
  String get bidListStatusCancelled => 'Canceled';

  @override
  String get tripOwnerPublishTile => 'Post';

  @override
  String get tripOwnerUnpublishTile => 'Move to drafts';

  @override
  String get tripOwnerUnpublishDialogTitle => 'Move this trip to drafts?';

  @override
  String get tripOwnerUnpublishDialogMessage =>
      'The trip will go back to drafts and will no longer be visible. You can publish it again.';

  @override
  String get tripOwnerHideTile => 'Hide trip';

  @override
  String get tripOwnerHideDialogTitle => 'Hide this trip?';

  @override
  String get tripOwnerHideDialogMessage =>
      'The trip will no longer appear in searches. Your current parcels are not affected.';

  @override
  String get tripOwnerShowTile => 'Show trip';

  @override
  String get tripOwnerShowDialogTitle => 'Show this trip?';

  @override
  String get tripOwnerShowDialogMessage =>
      'The trip will appear in searches again.';

  @override
  String get tripHiddenBadge => 'Hidden';

  @override
  String get tripOwnerParcelsTile => 'Parcels';

  @override
  String get tripOwnerNoParcelsMessage => 'No parcels on board';

  @override
  String get tripOwnerDeleteDialogTitle => 'Delete this trip?';

  @override
  String get tripOwnerDeleteCancelledMessage =>
      'This action is irreversible. The canceled trip and all associated requests will be permanently removed from the platform.';

  @override
  String get tripOwnerDeleteActiveMessage =>
      'This action is irreversible. The trip will no longer be visible to senders.';

  @override
  String get tripOwnerParcelsSectionTitle => 'Parcels on this trip';

  @override
  String get tripOwnerParcelsEmptyDescription =>
      'Accepted parcels will appear here.';

  @override
  String get tripOwnerParcelsStatusAccepted => 'Accepted';

  @override
  String get tripOwnerParcelsStatusAwaitingPayment => 'Payment pending';

  @override
  String get tripOwnerParcelsStatusHandedOver => 'Handed over';

  @override
  String get tripOwnerParcelsStatusInTransit => 'In transit';

  @override
  String get tripOwnerParcelsStatusArrived => 'Arrived';

  @override
  String get tripOwnerParcelsStatusDelivered => 'Delivered';

  @override
  String get tripOwnerParcelsStatusNoShow => 'No-show';

  @override
  String get tripOwnerParcelsStatusParcelRefused => 'Refused';

  @override
  String get tripOwnerParcelsStatusCancelled => 'Canceled';

  @override
  String get tripOwnerParcelsDefaultContent => 'Parcel';

  @override
  String get tripOwnerArrivalEditingTitle => 'Pickup instructions';

  @override
  String get tripOwnerArrivalSubtitle =>
      'Say where and how to pick up the parcel';

  @override
  String get tripOwnerArrivalConfirmButton => 'Confirm arrival';

  @override
  String get tripOwnerArrivedSnackbar => 'Trip marked as arrived';

  @override
  String get tripOwnerArrivalUpdatedSnackbar => 'Instructions updated';

  @override
  String get tripOwnerArrivalFieldLabel => 'Instructions';

  @override
  String get tripOwnerArrivalFieldLabelOptional => 'Instructions (optional)';

  @override
  String get tripOwnerArrivalFieldHint =>
      'E.g.: Châtelet metro station, exit 3';

  @override
  String get bidCancelDialogTitle => 'Cancel this request?';

  @override
  String get bidCancelAcceptedSubtitle =>
      'The sender will be automatically refunded.';

  @override
  String get bidCancelWarningMessage =>
      'The parcel has already been handed over. You\'ll need to return it to the sender within 3 days by entering the return code they\'ll give you.';

  @override
  String get bidCancelWarningRefundNote =>
      'The sender will be fully refunded. If the payment was in cash, the sender owes nothing and the Yadony service fee is credited back to the traveler.';

  @override
  String get bidCancelReasonRequiredHint => 'Reason for cancellation *';

  @override
  String get bidCancelReasonOptionalHint => 'Reason (optional)';

  @override
  String get bidCancelReasonRequiredError => 'Reason required';

  @override
  String get bidCancelKeepButton => 'Keep';

  @override
  String get bidCancelConfirmButton => 'Cancel the request';

  @override
  String get activityPeriod7Days => '7 days';

  @override
  String get activityPeriod30Days => '30 days';

  @override
  String get activityPeriod12Months => '12 months';

  @override
  String get activityPeriodLast7Days => 'Last 7 days';

  @override
  String get activityPeriodLast30Days => 'Last 30 days';

  @override
  String get activityPeriodLast12Months => 'Last 12 months';

  @override
  String get activityRevenueCard => 'Card';

  @override
  String get activityRevenueMobileMoney => 'Mobile money';

  @override
  String get activityRevenueCash => 'Cash';

  @override
  String get activityRevenueOther => 'Payment';

  @override
  String get activityToolMissingAddress => 'an address';

  @override
  String get activityToolMissingRecipient => 'a recipient';

  @override
  String get activityToolMissingAlert => 'an alert';

  @override
  String get activityToolMissingTemplate => 'a trip template';

  @override
  String get activityToolMissingPriceGrid => 'prices per item';

  @override
  String get activityToolCtaAddresses => 'Add an address';

  @override
  String get activityToolCtaRecipients => 'Add a recipient';

  @override
  String get activityToolCtaAlerts => 'Create an alert';

  @override
  String get activityToolCtaTemplates => 'Create a trip template';

  @override
  String get activityToolCtaPriceGrid => 'Add my prices per item';

  @override
  String activityToolBadgeAddresses(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count addresses',
      one: '$count address',
    );
    return '$_temp0';
  }

  @override
  String activityToolBadgeRecipients(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipients',
      one: '$count recipient',
    );
    return '$_temp0';
  }

  @override
  String activityToolBadgeAlerts(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alerts',
      one: '$count alert',
    );
    return '$_temp0';
  }

  @override
  String activityToolBadgeTemplates(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count templates',
      one: '$count template',
    );
    return '$_temp0';
  }

  @override
  String get activityToolBadgePriceGridReady => 'Set up';

  @override
  String activityToolsMissing(Object items) {
    return 'You still need $items.';
  }

  @override
  String get activityToolTitleAlerts => 'My alerts';

  @override
  String get activityToolTitleTemplates => 'Trip templates';

  @override
  String get activityToolTitlePriceGrid => 'My prices per item';

  @override
  String get activityToolTitleAddresses => 'My addresses';

  @override
  String get activityToolTitleRecipients => 'My recipients';

  @override
  String get activityToolSubtitleTemplates => 'Republish your usual trips';

  @override
  String get activityToolSubtitlePriceGrid => 'Item pricing for your trips';

  @override
  String get activityToolSubtitleAddresses => 'Your saved sending locations';

  @override
  String get activityToolSubtitleRecipients => 'The people you send to';

  @override
  String get activityToolBadgeUnconfigured => 'Not set up';

  @override
  String activityToolHubSemanticsReady(Object label, Object title) {
    return '$title, ready, $label';
  }

  @override
  String activityToolHubSemanticsUnconfigured(Object title) {
    return '$title, not set up';
  }

  @override
  String activityToolMenuSemanticsReady(Object badge, Object label) {
    return '$label: $badge';
  }

  @override
  String activityToolMenuSemanticsUnconfigured(Object label) {
    return '$label: not set up';
  }

  @override
  String get activityHistoryTitle => 'History';

  @override
  String get activityHistorySubtitle => 'Everything that\'s done';

  @override
  String get activityHelpTitleHub => 'Help & support';

  @override
  String get activityHelpSubtitle => 'A question, a problem?';

  @override
  String get activityAlertsSubtitleUnconfigured => 'Be notified before others';

  @override
  String get activityAlertsSubtitleCaughtUp => 'Nothing new for now';

  @override
  String get activityAlertsSubtitleDefault => 'New trips and parcels';

  @override
  String get activityHubTitle => 'Activities';

  @override
  String get activityMenuButtonTooltip => 'Menu';

  @override
  String get activitySectionCurrent => 'Right now';

  @override
  String get activityStatsTitle => 'My statistics';

  @override
  String get activityFlightsSectionTitle => 'Flight tickets';

  @override
  String get activityFlightsSeeAll => 'See all';

  @override
  String get activitySectionTools => 'Tools';

  @override
  String get activityTileTripsLabel => 'Active trips';

  @override
  String get activityTileTripsSubtitle => 'Your upcoming trips';

  @override
  String get activityTileShipmentsLabel => 'My parcels';

  @override
  String get activityTileShipmentsSubtitle => 'Posted, negotiated, on the way';

  @override
  String get activityHeroTravelTitle => 'I\'m traveling';

  @override
  String get activityHeroTravelPitch => 'Earn from your spare kilos';

  @override
  String get activityHeroSendTitle => 'I\'m sending';

  @override
  String get activityHeroSendPitch => 'Hand your parcel to a traveler';

  @override
  String get activityHeroSendCta => 'Send a parcel';

  @override
  String get activityTileRequestsLabel => 'Requests received';

  @override
  String get activityTileRequestsSubtitle => 'Parcels for you to carry';

  @override
  String get activityTileRequestsEmptyHint => 'None for now';

  @override
  String get activityTileNegotiationsLabel => 'Price discussions';

  @override
  String get activityTileNegotiationsSubtitle => 'Propose or accept a rate';

  @override
  String get activityTileNegotiationsEmptyHint => 'None in progress';

  @override
  String get activityRevenueTitle => 'Earnings';

  @override
  String get activityKgSoldTitle => 'Kg sold';

  @override
  String get activityStatTripsLabel => 'Trips';

  @override
  String activityStatTripsPublished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posted',
      one: '$count posted',
    );
    return '$_temp0';
  }

  @override
  String get activityStatParcelsLabel => 'Shipments';

  @override
  String activityStatParcelsSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sent',
      one: '$count sent',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuTrackParcel => 'Track a parcel';

  @override
  String get activityMenuScanParcel => 'Scan a parcel';

  @override
  String get activityMenuSettings => 'Settings';

  @override
  String get activityMenuToolsSection => 'My tools';

  @override
  String activityMenuToolsReady(Object ready, Object total) {
    return '$ready/$total ready';
  }

  @override
  String get activityMenuAccountSection => 'My account';

  @override
  String get activityWalletTitle => 'Wallet';

  @override
  String get activityHelpTitleMenu => 'Help and support';

  @override
  String get activityDetailUnavailable => 'Details unavailable';

  @override
  String get activityKgSoldErrorBody =>
      'We couldn\'t load your kg sold. Check your connection, then try again.';

  @override
  String get activityRevenueErrorBody =>
      'We couldn\'t load your earnings. Check your connection, then try again.';

  @override
  String get activityEmptyPeriodTitle => 'No deliveries in this period';

  @override
  String get activityKgSoldEmptyBody =>
      'Kg sold will appear here once your parcels are delivered.';

  @override
  String get activityRevenueEmptyBody =>
      'Your earnings will appear here once your parcels are delivered and paid.';

  @override
  String activityKgSoldParcels(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '$count parcel',
    );
    return '$_temp0';
  }

  @override
  String activityKgSoldTrips(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '$count trip',
    );
    return '$_temp0';
  }

  @override
  String activityKgSoldParcelsDelivered(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels delivered',
      one: '$count parcel delivered',
    );
    return '$_temp0';
  }

  @override
  String activityKgSoldTripDeparture(Object date) {
    return 'Departed $date';
  }

  @override
  String activityDeliveries(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deliveries',
      one: '$count delivery',
    );
    return '$_temp0';
  }

  @override
  String activityRevenueConversionNote(Object total) {
    return 'On the tile, “$total” is a converted total at the day\'s rate, for reference. Here, each amount keeps its own currency.';
  }

  @override
  String get activityToolsCompleteTitle => 'Your tools are ready';

  @override
  String get activityToolsCompleteBody => 'Post a parcel or a trip in 3 taps';

  @override
  String get activityToolsStartTitle => 'Set up your tools once';

  @override
  String get activityToolsProgressTitle => 'Post in 3 taps';

  @override
  String get activityToolsStartBody =>
      'Addresses, recipients, templates, prices per item, alerts: fill them in once, reuse them every time you post.';

  @override
  String activityToolsProgressBody(Object missing) {
    return '$missing Once your tools are ready, nothing to re-enter.';
  }

  @override
  String get activityToolsStartCta => 'Start with my addresses';

  @override
  String get activityToolsGaugeLabel => 'ready';

  @override
  String get activityToolsGaugeSemantics => 'Preparing your tools';

  @override
  String activityNewCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new',
      one: '$count new',
    );
    return '$_temp0';
  }

  @override
  String activityNewSinceLastVisit(Object label, Object title) {
    return '$title, $label since your last visit';
  }

  @override
  String bidCreateMaxWeightLabel(String maxKg) {
    return 'max $maxKg kg';
  }

  @override
  String get commonDone => 'Done';

  @override
  String get commonLater => 'Later';

  @override
  String get commonLoadError => 'Couldn\'t load';

  @override
  String get commonSomethingWentWrong => 'Something went wrong';

  @override
  String get commonSomethingWentWrongDot => 'Something went wrong.';

  @override
  String get commonTakePhoto => 'Take a photo';

  @override
  String get commonPickFromGallery => 'Choose from gallery';

  @override
  String get commonImageUnsupported => 'Unsupported or too large image';

  @override
  String get commonDefault => 'Default';

  @override
  String get commonDateYesterday => 'Yesterday';

  @override
  String get currencyNameEur => 'Euro';

  @override
  String get currencyNameUsd => 'US dollar';

  @override
  String get currencyNameCad => 'Canadian dollar';

  @override
  String get currencyNameGbp => 'Pound sterling';

  @override
  String get currencyNameChf => 'Swiss franc';

  @override
  String get currencyNameXof => 'West African CFA franc';

  @override
  String get currencyNameXaf => 'Central African CFA franc';

  @override
  String get paymentCardUnavailable =>
      'Card payment is unavailable right now. Try again in a moment.';

  @override
  String get paymentFailedGeneric =>
      'The payment failed. Try again in a moment.';

  @override
  String get paymentCardDeclined =>
      'Your card was declined. Try another card or contact your bank.';

  @override
  String get paymentAuthenticationFailed =>
      'Your bank\'s verification didn\'t go through. Please try again.';

  @override
  String get paymentSheetOpenFailed =>
      'The payment couldn\'t open. Please try again.';

  @override
  String get paymentMethodUnavailable =>
      'This payment method is temporarily unavailable. Please pay by card.';

  @override
  String paymentContextRecipient(String name) {
    return 'Shipment for $name';
  }

  @override
  String get paymentContextDefault => 'Your parcel shipment';

  @override
  String get commissionCardDebitNotice =>
      'This card will be charged the service fee for each cash parcel you accept.';

  @override
  String get commissionCardScreenTitle => 'Service fee card';

  @override
  String get commissionCardLoadError =>
      'Something went wrong. Please try again.';

  @override
  String get paymentNotConfirmedSnackbar => 'Payment not confirmed, try again';

  @override
  String get commissionCardReplaceButton => 'Replace card';

  @override
  String get commissionCardDeleteButton => 'Delete card';

  @override
  String get commissionCardAddErrorMessage => 'Error adding the card.';

  @override
  String get commissionCardDeleteConfirmMessage =>
      'Delete this card? You won\'t be able to accept cash parcels until you register a new one.';

  @override
  String get commissionCardEmptyTitle => 'No card registered';

  @override
  String get commissionCardEmptyBody =>
      'To accept cash payments, register a card we\'ll charge our service fee on for each parcel you accept.';

  @override
  String get commissionCardAddButton => 'Add a card';

  @override
  String get commissionCardExpiredMessage =>
      'Your card has expired. Replace it to reactivate cash payments.';

  @override
  String commissionCardExpiringMessage(String date) {
    return 'Your card expires on $date. Remember to replace it.';
  }

  @override
  String commissionCardExpiryLabel(String date) {
    return 'Expires $date';
  }

  @override
  String get paymentAuthConfirmTitle => 'Confirm payment';

  @override
  String get paymentAuthConfirmMessage =>
      'The amount will be on hold until delivery, then paid to the traveler.';

  @override
  String get paymentScreenTitle => 'Pay for my shipment';

  @override
  String get paymentSecureNotice =>
      'Your payment is secure, released only once the recipient confirms delivery.';

  @override
  String paymentPayButtonLabel(String price) {
    return 'Pay $price';
  }

  @override
  String get paymentSummaryTitle => 'Summary';

  @override
  String get paymentSummaryWeightLabel => 'Weight';

  @override
  String get paymentSummaryPricePerKgLabel => 'Price/kg';

  @override
  String get paymentSummaryTypeLabel => 'Type';

  @override
  String get paymentSummaryFlatRateValue => 'Flat rate for items';

  @override
  String get paymentSummaryTotalLabel => 'You pay';

  @override
  String get paymentEscrowTitle => 'Shipment reserved!';

  @override
  String paymentEscrowSubtitle(String amount) {
    return '$amount is held and secured, then released once the recipient confirms delivery.';
  }

  @override
  String get paymentEscrowCta => 'View my shipments';

  @override
  String get paymentSheetTitle => 'Payment';

  @override
  String get paymentSheetConfirmedTitle => 'Payment confirmed';

  @override
  String get paymentSheetEscrowNote =>
      'Funds are on hold until the parcel is delivered, then paid to the traveler.';

  @override
  String get paymentSheetSecureFooter => 'Payment secured by Stripe';

  @override
  String get mobileMoneyAccountTitle => 'Mobile money payout';

  @override
  String get mobileMoneyAccountLoadError => 'Couldn\'t load your accounts';

  @override
  String get mobileMoneyCountryLabel => 'Country';

  @override
  String get mobileMoneyAllNetworks => 'All networks';

  @override
  String get mobileMoneyDetectedForNumber => 'Detected for this number';

  @override
  String get mobileMoneyPaymentConfirmedSecured =>
      'Payment confirmed, your shipment is secured';

  @override
  String mobileMoneyTimeLeft(String time) {
    return 'Time left $time';
  }

  @override
  String get mobileMoneyTravelerFallback => 'The traveler';

  @override
  String get mobileMoneyPayingNumberLabel => 'Paying number';

  @override
  String mobileMoneyAcceptsAndReceives(String name, String networks) {
    return '$name accepts $networks and receives on the network you choose.';
  }

  @override
  String mobileMoneyPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String get mobileMoneyPhoneRequiredExplanation =>
      'Your Yadony account has no phone number: enter the mobile money number that will pay.';

  @override
  String get mobileMoneyPayerUnsupportedExplanation =>
      'This number can\'t pay by mobile money for this parcel. Enter the mobile money number that will pay (Côte d\'Ivoire, Senegal, Mali…).';

  @override
  String get mobileMoneyPhoneThatWillPayLabel => 'Number that will pay';

  @override
  String get mobileMoneyExpiredBid =>
      'Time\'s up. The request was canceled. Make a new offer to the traveler.';

  @override
  String get mobileMoneyExpiredNegotiation =>
      'Time\'s up. The thread is back to \"to pay\": you can retry the payment or change the payment method from the thread.';

  @override
  String get mobileMoneyPaymentConfirmedTitle => 'Payment confirmed';

  @override
  String get walletTopupMmAwaitingTitle => 'Mobile money top-up';

  @override
  String get walletTopupMmPayWithAnotherNumber => 'Pay with a different number';

  @override
  String get walletTopupMmAmountLabel => 'Amount';

  @override
  String get walletTopupMmCreditedToLabel => 'Credited to';

  @override
  String walletTopupMmCreditedTo(String currency) {
    return '$currency wallet';
  }

  @override
  String walletTopupMmOpenProvider(String provider) {
    return 'Open $provider';
  }

  @override
  String walletShortfallRequired(String amount) {
    return 'Service fee due: $amount';
  }

  @override
  String walletShortfallBalance(String currency, String amount) {
    return '$currency wallet balance: $amount';
  }

  @override
  String walletShortfallCommission(String amount) {
    return 'Service fee: $amount';
  }

  @override
  String walletShortfallCovered(String currency, String amount) {
    return 'Your $currency wallet covers $amount';
  }

  @override
  String walletShortfallMissing(
    String missing,
    String converted,
    String currency,
    String balance,
  ) {
    return 'You\'re short $missing ($converted), and your $currency wallet only has $balance';
  }

  @override
  String walletShortfallCommissionConverted(String amount, String converted) {
    return 'Service fee: $amount ($converted)';
  }

  @override
  String walletShortfallTopUpHint(
    String currency,
    String balance,
    String symbol,
  ) {
    return 'Your $currency wallet only has $balance. Top up in $symbol or $currency, or pay by card.';
  }

  @override
  String get walletTitle => 'My wallet';

  @override
  String get walletInfoTooltip => 'How it works';

  @override
  String get walletInfoTitle => 'How the wallet works';

  @override
  String walletTopupConfirmed(String amount, String currency, String provider) {
    return '+$amount added to your $currency wallet, confirmed by $provider.';
  }

  @override
  String get walletRefundAbsorbedByFees =>
      'This balance can\'t be refunded: the payment provider\'s fees absorb it entirely. It stays usable to pay the Yadony service fee on your cash-paid requests.';

  @override
  String get walletEmptyTransactions => 'No transactions yet';

  @override
  String get walletHistorySectionTitle => 'History';

  @override
  String get walletEstimatedTotalLabel => 'Estimated total';

  @override
  String get walletAvailableBalanceLabel => 'Available balance';

  @override
  String get walletEstimateCompleteNote =>
      'Estimated at today\'s rate, currencies kept separate.';

  @override
  String get walletEstimatePartialNote =>
      'Partial estimate: one currency has no rate.';

  @override
  String get walletRefundRequestSentSnackbar => 'Refund request sent.';

  @override
  String get walletActionTopUp => 'Top up';

  @override
  String get walletActionRefund => 'Refund';

  @override
  String get walletActionRequests => 'Requests';

  @override
  String get walletTxTypeMobileMoneyTopUp => 'Mobile money top-up';

  @override
  String get walletTxTypeTopUp => 'Top-up';

  @override
  String get walletTxTypeBidPayment => 'Parcel payment';

  @override
  String get walletTxTypeCommission => 'Service fee';

  @override
  String get walletTxTypeRefund => 'Refund';

  @override
  String get walletTxTypeReferral => 'Referral';

  @override
  String get walletTxTypeWheel => 'Wheel reward';

  @override
  String get walletTxTypeTopUpCode => 'Top-up code';

  @override
  String get walletTxTypeAdminCredit => 'Yadony credit';

  @override
  String get walletTxTypeAdminDebit => 'Yadony adjustment';

  @override
  String get walletTxTypeForfeited => 'Credit lost (account deleted)';

  @override
  String get walletTxOpenParcelHint => 'View parcel';

  @override
  String get walletTxDateTimePattern => 'MMM d · h:mm a';

  @override
  String get walletRefundProcessingNote =>
      'Refund in progress · within 5 to 10 business days';

  @override
  String get walletRateUnavailable => 'rate unavailable';

  @override
  String walletLockedCurrencySemantics(String currency) {
    return 'Locked currency $currency, this balance stays available in its own currency';
  }

  @override
  String get walletLockedBadge => 'locked';

  @override
  String walletLockedCurrencyNote(String currency) {
    return 'Stays in its original currency ($currency).';
  }

  @override
  String get walletPurposeNote =>
      'Your balance pays the Yadony service fee on requests paid in cash. It does not pay for sending a parcel, which is paid by card, PayPal or mobile money.';

  @override
  String get walletInfoBalanceDesc =>
      'The amount that covers the service fees of your trips paid in cash. You can also request a refund of it.';

  @override
  String get walletInfoTopUpDesc =>
      'Add funds by credit card or mobile money, depending on your currency. The credit appears as soon as the payment is validated.';

  @override
  String get walletInfoRefundDesc =>
      'Request a refund of your balance to your original payment method.';

  @override
  String get walletInfoRequestsDesc =>
      'Find the status of your sent refund requests.';

  @override
  String get walletInfoMultiCurrencyTitle => 'Multiple currencies';

  @override
  String get walletInfoMultiCurrencyDesc =>
      'Your money stays in the currency it was received in. The total at the top is an estimate at today\'s rate, it doesn\'t convert anything.';

  @override
  String get walletInfoChangeCurrencyTitle => 'Change currency';

  @override
  String get walletInfoChangeCurrencyDesc =>
      'Switch from one wallet to another with the “Active wallet” card on this screen. Nothing is converted: each balance stays in its own currency.';

  @override
  String get walletTopupMethodCard => 'Credit card';

  @override
  String get walletTopupPaymentContextLabel => 'Top-up of your Yadony balance';

  @override
  String get walletTopupSuccessTitle => 'Top-up successful!';

  @override
  String get walletTopupSuccessSubtitle =>
      'Your balance will be credited shortly.';

  @override
  String get walletTopupSuccessCta => 'See my balance';

  @override
  String get walletTopupAmountTitle => 'Top up · Step 2/2';

  @override
  String walletTopupCreditNotice(String code) {
    return 'Your Yadony balance will be credited in $code after confirmation.';
  }

  @override
  String get walletTopupProcessing => 'Processing…';

  @override
  String get walletTopupEnterAmount => 'Enter an amount';

  @override
  String walletTopupPayAmount(String amount, String symbol) {
    return 'Pay $amount $symbol';
  }

  @override
  String get walletTopupAmountLabel => 'Amount to top up';

  @override
  String walletTopupBelowMinimum(String amount) {
    return 'Minimum $amount';
  }

  @override
  String walletTopupViaMethod(String amount, String symbol, String method) {
    return 'Top up $amount $symbol via $method';
  }

  @override
  String get walletTopupMethodCardSubtitle => 'Via Stripe · Visa, Mastercard';

  @override
  String get walletTopupMethodMobileMoneySubtitle =>
      'Orange Money, MTN MoMo, Moov';

  @override
  String get walletTopupCodeTileTitle => 'I have a top-up code';

  @override
  String get walletTopupCodeTileSubtitle => 'Code provided by the Yadony team';

  @override
  String get walletTopupCodeSheetTitle => 'Top-up code';

  @override
  String get walletTopupCodeFieldLabel => 'Code';

  @override
  String get walletTopupCodeFieldHint => 'E.g. DAKAR2000';

  @override
  String get walletTopupCodeNotice =>
      'This credit can only pay Yadony service fees. It cannot be refunded or withdrawn.';

  @override
  String get walletTopupCodeSubmit => 'Apply code';

  @override
  String walletTopupCodeSuccess(String amount) {
    return '+$amount added to your balance';
  }

  @override
  String get walletTopupMethodTitle => 'Top up · Step 1/2';

  @override
  String get walletTopupMethodSectionLabel => 'Top-up method';

  @override
  String get walletTopupMethodNextCta => 'Next → Amount';

  @override
  String walletTopupMethodCurrencyNotice(String code) {
    return 'The balance is credited in $code, the mobile operator\'s currency.';
  }

  @override
  String bidCreateContentRefusedByTraveler(String category) {
    return 'This traveler doesn\'t accept “$category”.';
  }

  @override
  String get profilePhotoViewAction => 'View profile photo';

  @override
  String get walletTopupMethodPhoneHint =>
      'Enter your mobile money number: your networks will show up here.';

  @override
  String get walletTopupMethodNoNetworks =>
      'No mobile money network available for this number.';

  @override
  String get walletRefundConfirmTitle => 'Refund my balance';

  @override
  String walletRefundConfirmCta(String amount) {
    return 'Refund $amount';
  }

  @override
  String walletRefundableOnMobileMoney(String amount) {
    return 'Refundable to mobile money: $amount';
  }

  @override
  String walletRefundableOnCard(String amount) {
    return 'Refundable to your card: $amount';
  }

  @override
  String walletRefundable(String amount) {
    return 'Refundable: $amount';
  }

  @override
  String walletRefundExplainUnknown(String currency) {
    return 'The amount goes back to the payment method used for the top-up. Your $currency balance is frozen while this is processed.';
  }

  @override
  String walletRefundExplainMobileMoney(String currency) {
    return 'The amount goes back to the number that paid for the top-up, usually within a few minutes. Your $currency balance is frozen while this is processed.';
  }

  @override
  String get walletRefundExplainCard =>
      'The amount goes back to the card used for the top-up, within 5 to 10 days depending on your bank. Your balance is frozen while this is processed.';

  @override
  String get walletRefundFeeLabel => 'Refund fee';

  @override
  String get walletRefundFeeFreeValue => 'Free';

  @override
  String get walletRefundWillReceiveLabel => 'You\'ll receive';

  @override
  String walletRefundBonusNotice(String amount) {
    return '$amount in bonus isn\'t refundable and stays in your wallet.';
  }

  @override
  String get walletRefundFeeRetainedNotice =>
      'This top-up was never used: the payment provider\'s fees are withheld. They\'re canceled as soon as a top-up has paid a service fee.';

  @override
  String get walletRefundCurrencyTitle => 'Which currency to refund?';

  @override
  String get walletRefundCurrencyHint =>
      'One request per currency. You can make another one afterward.';

  @override
  String get walletRefundFeeFree => 'Refund fee: Free';

  @override
  String walletRefundFee(String amount) {
    return 'Refund fee: $amount';
  }

  @override
  String walletRefundCurrencyChoiceTitle(String amount) {
    return '$amount refundable';
  }

  @override
  String walletRefundCurrencyChoiceSubtitle(String amount) {
    return 'you get $amount';
  }

  @override
  String get walletRefundSelectionTitle => 'Choose a top-up';

  @override
  String get walletRefundSelectionSubtitle => 'Select the top-up(s) to refund';

  @override
  String get walletRefundSelectionEmpty =>
      'No top-up available for refund right now.';

  @override
  String get walletTopupDateTimePattern => 'MMM d, yyyy · h:mm a';

  @override
  String get walletRefundSelectionCta => 'Select a top-up';

  @override
  String walletRefundSelectionCount(int count) {
    return 'Refund ($count)';
  }

  @override
  String get walletRefundRequestsTitle => 'My refunds';

  @override
  String get walletRefundRequestsLoadError =>
      'Couldn\'t load your refund requests.';

  @override
  String get walletRefundRequestsEmpty => 'No refund requests yet.';

  @override
  String get walletRefundStatusInProgress => 'In progress';

  @override
  String get walletRefundStatusRefunded => 'Refunded';

  @override
  String get walletRefundStatusFailed => 'Failed';

  @override
  String get walletRefundRailManual => 'Manual';

  @override
  String get walletDatePattern => 'MMM d, yyyy';

  @override
  String walletRefundFallbackNotice(String destination) {
    return 'The refund is sent to $destination. If the mobile operator refuses it, the money is sent back via a payout to the same number.';
  }

  @override
  String walletRefundFeeDetail(String gross, String fee, String net) {
    return '$gross refundable, $fee in fees withheld, you receive $net';
  }

  @override
  String get payoutTitle => 'Get paid';

  @override
  String get payoutBrowserLaunchFailed =>
      'Unable to open the setup page. Check that a browser is installed.';

  @override
  String get payoutPendingBanner =>
      'Sign-up started but not finished. Resume it to get paid, you\'ll find the information you already entered.';

  @override
  String get payoutRefreshStatus => 'Refresh status';

  @override
  String get payoutResumeSignup => 'Resume my sign-up';

  @override
  String get payoutAddEmailButton => 'Add my email address';

  @override
  String get payoutConnectBankAccount => 'Connect my bank account';

  @override
  String get payoutHeroTitle => 'Connect your\nbank account';

  @override
  String get payoutHeroSubtitle =>
      'Automatically receive your payment within 24h of each confirmed delivery.';

  @override
  String get payoutBenefitSecureTitle => 'Secure payment';

  @override
  String get payoutBenefitSecureSubtitle =>
      'The money is held and secured until delivery is confirmed.';

  @override
  String get payoutBenefitFastTransferTitle => 'Fast transfer';

  @override
  String get payoutBenefitFastTransferSubtitle =>
      'Received in your account within 24h of confirmation.';

  @override
  String get payoutBenefitStripeManagedTitle => 'Managed by Stripe';

  @override
  String get payoutBenefitStripeManagedSubtitle =>
      'Identity verification and compliance are handled by Stripe.';

  @override
  String get payoutActiveTitle => 'Bank account connected';

  @override
  String get payoutActiveSubtitle =>
      'Your Stripe account is active. After each confirmed delivery, the payment is automatically transferred to your bank account within 1 to 2 business days.';

  @override
  String get payoutActiveInfoSecureSubtitle =>
      'The money is held until delivery is confirmed.';

  @override
  String get payoutActiveInfoAutoTransferTitle => 'Automatic transfer';

  @override
  String get payoutActiveInfoAutoTransferSubtitle =>
      'No action needed, Stripe transfers directly to your bank details.';

  @override
  String get payoutActiveInfoBankAccountTitle => 'To your bank account';

  @override
  String get payoutActiveInfoBankAccountSubtitle =>
      'You receive the money in the account linked to your bank details/IBAN, not in a Stripe wallet.';

  @override
  String get payoutSuccessTitle => 'Payments enabled ✓';

  @override
  String get payoutSuccessSubtitle =>
      'Your bank account is connected. You\'ll automatically receive your payments after each delivery.';

  @override
  String get stripeAccountDisabledTitle => 'Payments to activate';

  @override
  String get stripeAccountDisabledHeading => 'Finish setting up your payments';

  @override
  String get stripeAccountDisabledBody =>
      'Your payment account is missing some information, so it can\'t receive money yet. Posting a trip stays blocked until you complete it.';

  @override
  String get stripeAccountDisabledRequirementsHeading =>
      'What you\'ll be asked for';

  @override
  String get stripeAccountDisabledRequirementIdentity =>
      'Your identity, name, date of birth and address';

  @override
  String get stripeAccountDisabledRequirementPayout =>
      'A way to receive your earnings, IBAN or bank account';

  @override
  String get stripeAccountDisabledRequirementTerms =>
      'Acceptance of our payment provider\'s terms';

  @override
  String get stripeAccountDisabledEta =>
      'It takes about two to three minutes. You\'ll be able to pick up where you left off.';

  @override
  String get stripeAccountDisabledCta => 'Complete my information';

  @override
  String get stripeAccountContactSupport => 'Contact Yadony support';

  @override
  String get stripeAccountRejectedTitle => 'Account rejected';

  @override
  String get stripeAccountRejectedBody =>
      'Your Stripe account was rejected. You need to set up a new account to continue.';

  @override
  String stripeAccountRejectedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get stripeAccountRejectedCta => 'Set up my account again';

  @override
  String get stripeAccountRejectedBannerMessage =>
      'Your Stripe account was rejected';

  @override
  String get stripeAccountRejectedBannerCta => 'Reconfigure';

  @override
  String get stripeAccountUnavailableHeading =>
      'Not available yet\nin your country';

  @override
  String get stripeAccountUnavailableBody =>
      'Stripe doesn\'t yet allow opening a payment account from your country. You can keep carrying parcels and get paid in cash, at drop-off.';

  @override
  String get stripeAccountUnavailableResidenceLabel =>
      'Declared country of residence';

  @override
  String get stripeAccountUnavailableCountryBody =>
      'Stripe doesn\'t open payment accounts for this country of residence yet. If you live in another country, such as France or the United States, update your country of residence: you\'ll then be able to turn on card payments.';

  @override
  String get stripeAccountUnavailableNoCountryBody =>
      'Add your country of residence: it decides whether Stripe can open your card payment account, not the country you happen to be in.';

  @override
  String get stripeAccountUnavailableCashNote =>
      'Do you actually live there? You can keep carrying parcels and get paid in cash at drop-off, or by mobile money.';

  @override
  String get stripeAccountUnavailableLockedNote =>
      'Your payment account has already been created in this country: to change your country of residence, contact support.';

  @override
  String get stripeAccountUnavailableChangeCountryCta =>
      'Update my country of residence';

  @override
  String get stripeAccountIdentityRequiredHeading =>
      'Verify your identity\nfirst';

  @override
  String get stripeAccountIdentityRequiredBody =>
      'To receive money, Stripe needs to link your payment account to a verified identity. It\'s just an ID document to photograph, nothing more.';

  @override
  String get stripeAccountIdentityRequiredCta => 'Verify my identity';

  @override
  String get connectOnboardingTitle => 'Stripe Connect account';

  @override
  String get connectOnboardingHeroTitle => 'Complete your\nStripe account';

  @override
  String get connectOnboardingHeroSubtitle =>
      'To post your trip and receive payments, complete your Stripe account. It takes about 5 minutes.';

  @override
  String get connectOnboardingSecurityNotice =>
      'Your data is encrypted and managed directly by Stripe: Yadony never has access to your banking information.';

  @override
  String get connectOnboardingCta => 'Complete my account';

  @override
  String get connectOnboardingBenefitTimeTitle => '5 minutes';

  @override
  String get connectOnboardingBenefitTimeSubtitle =>
      'Fast and guided step by step';

  @override
  String get connectOnboardingBenefitTransferTitle => 'Automatic transfer';

  @override
  String get connectOnboardingBenefitTransferSubtitle =>
      'Received in your account after each confirmed delivery';

  @override
  String get connectOnboardingBenefitSecureTitle => 'Secured by Stripe';

  @override
  String get connectOnboardingBenefitSecureSubtitle =>
      'World leader in online payments';

  @override
  String get connectPendingCompleteCta => 'I completed the form';

  @override
  String get connectPendingLaterCta => 'Come back later';

  @override
  String get connectPendingConfigured => 'Bank account set up!';

  @override
  String get connectPendingNotReceived =>
      'Stripe hasn\'t received all your information yet. Resume the form to finish it.';

  @override
  String get connectPendingTitle => 'Waiting for Stripe';

  @override
  String get connectPendingSubtitle =>
      'Come back here after completing the Stripe form in your browser.';

  @override
  String get chatPreviewPhoto => '📷 Photo';

  @override
  String get chatPreviewLocation => '📍 Shared location';

  @override
  String chatBlockedLength(int max) {
    return 'Message too long ($max characters max).';
  }

  @override
  String get chatBlockedDuplicate => 'You just sent this message.';

  @override
  String get chatBlockedRate =>
      'You\'re sending too many messages. Wait a moment.';

  @override
  String get chatBlockedContact =>
      'For your safety, keep conversations and payment on Yadony. Sharing contact details isn\'t allowed.';

  @override
  String get chatBlockedBanking => 'Sharing bank details isn\'t allowed.';

  @override
  String get chatBlockedUrl => 'External links aren\'t allowed in messages.';

  @override
  String get chatBlockedProfanity =>
      'Keep it polite: this message contains banned words.';

  @override
  String get chatDeleteConversationTitle => 'Delete conversation';

  @override
  String get chatDeleteConversationMessage =>
      'This conversation will be permanently deleted for you and the other person. It can\'t be recreated.';

  @override
  String get chatUnknownConversationLabel => 'Conversation';

  @override
  String get chatCallTooltip => 'Call';

  @override
  String chatReportUser(String name) {
    return 'Report $name';
  }

  @override
  String chatBlockUser(String name) {
    return 'Block $name';
  }

  @override
  String get chatConversationDeletedSnackbar => 'Conversation deleted';

  @override
  String get chatConnectionLostTitle => 'Connection lost';

  @override
  String get chatEmptyStateTitle => 'Start the conversation!';

  @override
  String get chatMessagingMutedTitle => 'Messages suspended';

  @override
  String chatMessagingMutedUntil(String date) {
    return 'An administrator suspended your messages until $date. You can read your conversations but not send messages.';
  }

  @override
  String get chatMessagingMutedIndefinite =>
      'An administrator suspended your messages until further notice. You can read your conversations but not send messages.';

  @override
  String get chatMessagingMutedContactSupport => 'Contact support';

  @override
  String get chatSendRejected =>
      'Your message couldn\'t be sent: you can\'t write in this conversation right now.';

  @override
  String get chatSendFailed =>
      'Your message couldn\'t be sent. Check your connection and try again.';

  @override
  String get chatReadOnlyBannerMessage =>
      'The other person has left this conversation. You\'re in read-only mode.';

  @override
  String get chatRetentionBannerRule =>
      'Messages and photos in this conversation will be deleted 3 days after the parcel is delivered.';

  @override
  String chatRetentionBannerScheduled(String date) {
    return 'Parcel delivered: messages and photos in this conversation will be deleted on $date.';
  }

  @override
  String get chatRetentionBannerPurged =>
      'Messages and photos in this conversation were deleted 3 days after the parcel was delivered.';

  @override
  String get chatMessagesPurgedEmptyTitle => 'Messages deleted';

  @override
  String get chatLinkedTripLabel => 'Linked trip';

  @override
  String get chatBidStatusAccepted => 'Offer accepted';

  @override
  String get chatBidStatusDeliveryConfirmed => 'Delivery confirmed';

  @override
  String get chatBidStatusTripCancelled => 'Trip canceled';

  @override
  String get chatSystemViewTracking => 'View tracking';

  @override
  String get chatMessageDeleted => 'Message deleted';

  @override
  String get chatMessageCopied => 'Message copied';

  @override
  String chatOpenGpProParticipantProfileSemantics(String name) {
    return 'View $name\'s profile, GP Pro';
  }

  @override
  String chatOpenParticipantProfileSemantics(String name) {
    return 'View $name\'s profile';
  }

  @override
  String get presenceOnline => 'Online';

  @override
  String presenceMinutesAgo(int minutes) {
    return 'Active $minutes min ago';
  }

  @override
  String presenceHoursAgo(int hours) {
    return 'Active $hours h ago';
  }

  @override
  String get chatLocationMessageLabel => 'Shared location';

  @override
  String get chatSendingDisabled => 'Sending messages is disabled';

  @override
  String get chatMessageHint => 'Your message…';

  @override
  String get chatSendMessageSemantics => 'Send message';

  @override
  String get conversationListTitle => 'Messages';

  @override
  String get conversationListArchivedTooltip => 'View archived conversations';

  @override
  String get archivedRowLabel => 'Archived';

  @override
  String archivedRowSemantics(int count) {
    return 'Archived ($count)';
  }

  @override
  String get archivedNegotiationsTitle => 'Archived discussions';

  @override
  String get conversationListSearchHint => 'Search conversations…';

  @override
  String get conversationListEmptyResultsTitle => 'No results';

  @override
  String get conversationListEmptyTitle => 'No messages';

  @override
  String conversationListEmptySearchDescription(String query) {
    return 'No conversation matches “$query”.';
  }

  @override
  String get conversationListEmptyDescription =>
      'Your conversations will appear here\nonce an offer is accepted.';

  @override
  String get conversationListEmptyActiveTitle => 'No active conversations';

  @override
  String get conversationListEmptyActiveDescription =>
      'Conversations about delivered or cancelled parcels move to “Done” once read.';

  @override
  String get conversationListEmptyDoneTitle => 'No finished conversations';

  @override
  String get conversationListEmptyDoneDescription =>
      'When a parcel is delivered or cancelled, its conversation moves here once read.';

  @override
  String get conversationFilterActive => 'Active';

  @override
  String get conversationFilterDone => 'Done';

  @override
  String get conversationSectionToday => 'Today';

  @override
  String get conversationSectionThisWeek => 'This week';

  @override
  String get conversationSectionOlder => 'Older';

  @override
  String get conversationArchiveAction => 'Archive';

  @override
  String get conversationArchivedSnackbar => 'Conversation archived';

  @override
  String get conversationDeleteConfirmTitle => 'Delete conversation?';

  @override
  String get conversationDeleteConfirmMessage =>
      'This action can\'t be undone.';

  @override
  String get archivedConversationsTitle => 'Archives';

  @override
  String get archivedConversationsEmptyTitle => 'No archived conversations';

  @override
  String get archivedConversationsEmptyDescription =>
      'Conversations you archive will appear here.';

  @override
  String get conversationUnarchivedSnackbar => 'Conversation unarchived';

  @override
  String conversationSelectionCount(int count) {
    return '$count selected';
  }

  @override
  String get conversationSelectionClose => 'Close selection';

  @override
  String get conversationSelectFinished => 'Select finished';

  @override
  String get conversationSelectFinishedNone =>
      'No finished conversation to select';

  @override
  String get conversationSelectLongPressHint => 'Select';

  @override
  String conversationBatchArchivedSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversations archived',
      one: '1 conversation archived',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchUnarchivedSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversations unarchived',
      one: '1 conversation unarchived',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchDeletedSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conversations deleted',
      one: '1 conversation deleted',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchPartialFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count conversations couldn\'t be updated and stay where they were.',
      one: '1 conversation couldn\'t be updated and stays where it was.',
    );
    return '$_temp0';
  }

  @override
  String conversationBatchDeleteConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count conversations?',
      one: 'Delete 1 conversation?',
    );
    return '$_temp0';
  }

  @override
  String get conversationUnarchiveAction => 'Unarchive';

  @override
  String get conversationLoaderNotFoundTitle => 'Conversation not found';

  @override
  String get conversationLoaderNotFoundDescription =>
      'This conversation couldn\'t be loaded.';

  @override
  String get conversationUserFallback => 'User';

  @override
  String get conversationStartedFallback => 'Conversation started';

  @override
  String get conversationTimeJustNow => 'just now';

  @override
  String get trackingStepDeparture => 'Collection';

  @override
  String get trackingStepTransit => 'Transit';

  @override
  String get trackingStepArrival => 'Arrival';

  @override
  String get trackingStepStoreArrival => 'Arrived at the store';

  @override
  String scanStepToConfirm(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Collection to confirm',
      'TRANSIT': 'Transit to confirm',
      'other': 'Arrival to confirm',
    });
    return '$_temp0';
  }

  @override
  String scanStepLabel(String step) {
    return 'Step: $step';
  }

  @override
  String scanQueueSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count scans pending. We\'ll send them as soon as you\'re back online.',
      one:
          '$count scan pending. We\'ll send it as soon as you\'re back online.',
    );
    return '$_temp0';
  }

  @override
  String get scanAgoUnderMinute => '< 1 min ago';

  @override
  String scanAgoMinutes(int minutes) {
    return '$minutes min ago';
  }

  @override
  String scanAgoHours(int hours) {
    return '${hours}h ago';
  }

  @override
  String scanPhotoTooLarge(int mb) {
    return 'Photo too large (max $mb MB). Try again.';
  }

  @override
  String get scanNumberNotFound => 'Number not found. Check and try again.';

  @override
  String get scanQueuedTitle => 'Scan pending';

  @override
  String get scanUnderstoodButton => 'Got it';

  @override
  String get scanParcelDeliveredTitle => 'Parcel delivered!';

  @override
  String get scanRecordedTitle => 'Scan recorded!';

  @override
  String get scanPhotoOfParcelLabel => 'Parcel photo';

  @override
  String get scanGpsLocationSaved => 'GPS location recorded';

  @override
  String get scanConfirmDeliveryButton => 'Confirm delivery';

  @override
  String get scanConfirmReadingLabel => 'Confirm scan';

  @override
  String get scanConfirmParcelLabel => 'Parcel';

  @override
  String get scanConfirmStepLabel => 'Step';

  @override
  String get scanConfirmConfirmationCodeHint =>
      'Ask the recipient for their 6-digit pickup code. It is not the DON-… tracking number.';

  @override
  String get scanValidateReadingButton => 'Validate scan';

  @override
  String get scanRetakePhotoButton => 'Retake the photo';

  @override
  String get scanConfirmQueuedNoConnectionBody =>
      'Connection too weak right now. Your scan is saved and will send automatically once the network comes through.';

  @override
  String get scanTerminateButton => 'Finish';

  @override
  String get scanChooseTripTitle => 'Choose a trip';

  @override
  String get scanViewMyTripsAction => 'See my trips';

  @override
  String get scanLoadTripsErrorTitle => 'Couldn\'t load your trips';

  @override
  String get scanNoColisConfirmed => 'No parcel confirmed on this trip yet.';

  @override
  String get scanNoHistoryYet => 'No scans yet';

  @override
  String get scanIdentifyTitle => 'Identify the parcel';

  @override
  String get scanOpenQrReaderTitle => 'Open QR reader';

  @override
  String get scanPointQrHint => 'Point at the parcel\'s QR code';

  @override
  String get scanOrDivider => 'OR';

  @override
  String get scanIdentifySubmit => 'Identify →';

  @override
  String get scanWhichStepTitle => 'Which step?';

  @override
  String get scanPhotoMandatoryBadge => 'Photo required';

  @override
  String get scanPhotoOptionalBadge => 'Photo optional';

  @override
  String get scanPhotoOpeningLoading => 'Opening...';

  @override
  String get scanPhotoLocating => 'Locating…';

  @override
  String get scanCameraAccessDenied =>
      'Camera access is denied. Allow it in Settings to take the photo.';

  @override
  String get scanCameraUnavailable =>
      'The camera couldn\'t open. Please try again.';

  @override
  String get scanOpenSettings => 'Settings';

  @override
  String get scanTakePhotoButton => 'Take the photo';

  @override
  String get scanSkipPhotoButton => 'Skip: continue without a photo';

  @override
  String get scanAutoGeolocation => 'Automatic geolocation';

  @override
  String get scanQrPickerTitle => 'Scan the QR code';

  @override
  String get scanTorchTurnOnTooltip => 'Turn on the flashlight';

  @override
  String get scanTorchTurnOffTooltip => 'Turn off the flashlight';

  @override
  String get scanTorchUnavailableTooltip => 'Flashlight unavailable';

  @override
  String get scanQrPickerHint => 'Point at the parcel\'s QR code';

  @override
  String get scanOfflineEventDefaultLabel => 'queued';

  @override
  String get scanOfflineDescPickup => 'Collection recorded';

  @override
  String get scanOfflineDescTransit => 'Transit saved';

  @override
  String get scanOfflineDescDefault => 'Scan saved';

  @override
  String get scanOfflineQueueTitle => 'Offline scans';

  @override
  String get scanOfflineBadge => 'Offline';

  @override
  String scanOfflineQueueSectionTitle(int count) {
    return 'Queue ($count)';
  }

  @override
  String get scanOfflineQueueEmpty => 'No scan pending.';

  @override
  String get scanOfflineFooterHint =>
      'Keep scanning even without a network connection.';

  @override
  String get scanQueueSafeTitle => 'Your scans are safe';

  @override
  String scanOfflineParcelCode(String code) {
    return 'parcel $code';
  }

  @override
  String get scanOfflineDescStoreArrival => 'Parcel received at the store';

  @override
  String get scanOfflineBatchHandoverLabel => 'Handover';

  @override
  String get scanOfflineDescHandoverBatch => 'Parcels handed to the traveler';

  @override
  String get scanOfflineBatchArrivedLabel => 'Arrival';

  @override
  String get scanOfflineDescArrivedBatch => 'Parcels arrived';

  @override
  String scanOfflineTripCode(String code) {
    return 'trip $code';
  }

  @override
  String get scanOfflineBlockedTitle => 'Not sent';

  @override
  String get scanOfflineBlockedWrongStore => 'This parcel is no longer yours';

  @override
  String get scanOfflineBlockedKyc =>
      'Verify your identity in Profile, then try again.';

  @override
  String get scanOfflineBlockedGone => 'This step is no longer possible';

  @override
  String get scanOfflineBlockedDismiss => 'Got it';

  @override
  String get trackingSearchNumberLabel => 'Tracking number';

  @override
  String get receptionConfirmTitle => 'Confirmation';

  @override
  String get receptionConfirmHeading => 'Confirm receipt';

  @override
  String receptionChooseInFrontOf(String name) {
    return 'In front of $name, choose:';
  }

  @override
  String get receptionTabQr => 'Scan QR';

  @override
  String get receptionTabCode => 'Enter code';

  @override
  String get receptionQrTitle => 'Scan the QR code';

  @override
  String get receptionQrDescription =>
      'Ask the traveler to show the QR code on their phone.';

  @override
  String get receptionCodeOptionLabel => 'Option 2 · code';

  @override
  String get receptionCodeTitle => 'Enter the code you received';

  @override
  String receptionCodeExpiresIn(String time) {
    return 'Sent by SMS · expires in $time';
  }

  @override
  String receptionReleaseWarning(String name) {
    return 'By confirming, you release the payment to $name. If something\'s wrong, contest first.';
  }

  @override
  String get receptionContestFirst => 'contest first';

  @override
  String get trackingTimelineShare => 'Share tracking';

  @override
  String get trackingEventDepartureConfirmed => 'Parcel collected';

  @override
  String get trackingEventInTransit => 'In transit';

  @override
  String get trackingEventArrivalConfirmed => 'Arrival confirmed';

  @override
  String get trackingGpsRecorded => 'GPS location recorded';

  @override
  String get trackingValidatedByQr => 'Validated by scanning the QR code';

  @override
  String get trackingValidatedByNumberWithPhoto =>
      'Validated with the number, photo attached';

  @override
  String get trackingValidatedByNumber => 'Validated with the number';

  @override
  String get cancellationConfirmTitle => 'Cancel this trip?';

  @override
  String get cancellationIrreversibleSubtitle => 'This action can\'t be undone';

  @override
  String get cancellationConfirmAction => 'Confirm cancellation';

  @override
  String get cancellationAutoRefundNotice =>
      'All affected senders will be refunded automatically.';

  @override
  String get cancellationReasonFieldLabel => 'Reason';

  @override
  String get cancellationSpecifyLabel => 'Please specify...';

  @override
  String get cancellationSpecifyHint => 'Describe your reason';

  @override
  String get cancellationSelectReasonError => 'Please select a reason';

  @override
  String get cancellationSpecifyReasonError => 'Please specify your reason';

  @override
  String get cancellationConfirmDialogMessage =>
      'This will cancel your trip and automatically refund all affected senders.';

  @override
  String get cancellationTripCanceledSnackbar => 'Trip canceled';

  @override
  String cancellationTripCanceledWithReturnsSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Trip canceled. Return the $count parcels handed to you: their senders have the return code.',
      one:
          'Trip canceled. Return the parcel handed to you: its sender has the return code.',
    );
    return '$_temp0';
  }

  @override
  String get bidDetailReturnContactSenderHint =>
      'Return in progress: contact the traveler to get your parcel back.';

  @override
  String get bidDetailReturnContactTravelerHint =>
      'Return in progress: contact the sender to give their parcel back.';

  @override
  String get deliveryNoShowTravelerNotDeliveringTitle =>
      'The traveler isn\'t delivering';

  @override
  String get deliveryNoShowReportAbsentRecipientTitle =>
      'Report the recipient\'s no-show';

  @override
  String get deliveryNoShowTravelerNotDeliveringSubtitle =>
      'Unreachable or refuses to hand over the parcel';

  @override
  String get deliveryNoShowReportAbsentRecipientSubtitle =>
      'If you\'re on-site and they\'re not answering';

  @override
  String get deliveryNoShowTravelerAbsentSheetTitle =>
      'The traveler didn\'t show up for the handover?';

  @override
  String get deliveryNoShowRecipientAbsentSheetTitle =>
      'The recipient didn\'t show up for the handover?';

  @override
  String get deliveryNoShowConfirmReportAction => 'Confirm the report';

  @override
  String get deliveryNoShowTravelerNotDeliveringBody =>
      'The traveler isn\'t delivering the parcel to your recipient.';

  @override
  String get deliveryNoShowRecipientAbsentBody =>
      'The recipient didn\'t show up at the handover point.';

  @override
  String get deliveryNoShowContestNotice =>
      'The other party has 24 hours to contest. The payment stays on hold during the review. No automatic payout.';

  @override
  String get rematchAlternativesTitle => 'Available alternatives';

  @override
  String get rematchAnnouncementUnavailable =>
      'This listing is no longer available';

  @override
  String get rematchNoTravelersTitle => 'No traveler available';

  @override
  String get rematchNoTravelersDescription =>
      'No traveler available within 72h: your refund is being processed';

  @override
  String rematchTravelersAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers available',
      one: '$count traveler available',
    );
    return '$_temp0';
  }

  @override
  String get rematchTripCancelledTitle => 'Trip canceled';

  @override
  String rematchSendersRefunded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count senders refunded automatically.',
      one: '$count sender refunded automatically.',
    );
    return '$_temp0';
  }

  @override
  String get rematchRefundInProgress => 'Your refund is in progress.';

  @override
  String get rematchParcelReturnTitle => 'Parcel to collect';

  @override
  String get rematchParcelReturnDescription =>
      'Once you get your parcel back, these trips match your shipment.';

  @override
  String get rematchBackHomeAction => 'Back to home';

  @override
  String get ratingRateSender => 'Rate the sender';

  @override
  String ratingRateTraveler(String name) {
    return 'Rate $name';
  }

  @override
  String get ratingSubtitle => 'Your review helps the Yadony community';

  @override
  String get ratingSubmitAction => 'Send rating';

  @override
  String get ratingCommentLabel => 'Comment (optional)';

  @override
  String get ratingCommentHint => 'Share your experience…';

  @override
  String get ratingThanksSnackbar => 'Thanks for your rating!';

  @override
  String ratingStarsSemantics(int index) {
    return 'Rate $index out of 5';
  }

  @override
  String ratingReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '$count review',
    );
    return '$_temp0';
  }

  @override
  String get ratingMyReviewsTitle => 'Reviews received';

  @override
  String get ratingAuthorFallbackName => 'Yadony user';

  @override
  String get ratingEmptyTitle => 'You haven\'t received any reviews yet';

  @override
  String get ratingEmptyDescription =>
      'Ratings and comments left by travelers will appear here.';

  @override
  String get ratingLoadErrorTitle => 'Couldn\'t load reviews';

  @override
  String get ratingReceivedHeader => 'Reviews received';

  @override
  String ratingFilteredHeader(int stars, int count) {
    return '$stars★ reviews · $count';
  }

  @override
  String get ratingShowAll => 'Show all';

  @override
  String ratingTotalReceived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From $count reviews',
      one: 'From $count review',
    );
    return '$_temp0';
  }

  @override
  String ratingDistributionSemantics(int stars, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '$count review',
    );
    return '$stars stars, $_temp0';
  }

  @override
  String ratingQuotedComment(String comment) {
    return '“$comment”';
  }

  @override
  String get ratingReportTooltip => 'Report this review';

  @override
  String get ratingExcludedNotice => 'Excluded from the average';

  @override
  String get cancellationReasonFlightCanceled => 'Flight canceled';

  @override
  String get cancellationReasonPersonalEmergency => 'Personal emergency';

  @override
  String get cancellationReasonHealthIssue => 'Health issue';

  @override
  String get cancellationReasonItineraryChange => 'Itinerary change';

  @override
  String get cancellationReasonOther => 'Other';

  @override
  String get ratingStarVeryDisappointing => 'Very disappointing';

  @override
  String get ratingStarDisappointing => 'Disappointing';

  @override
  String get ratingStarFair => 'Fair';

  @override
  String get ratingStarGood => 'Good';

  @override
  String get ratingStarExcellent => 'Excellent!';

  @override
  String get kycRejectionDocumentExpired =>
      'Your ID document has expired. Use a valid document and try again.';

  @override
  String get kycRejectionDocumentTypeNotSupported =>
      'This document type is not accepted. Use an ID card, a passport, or a driver\'s license.';

  @override
  String get kycRejectionDocumentUnverifiedOther =>
      'The document provided could not be read or verified. Make sure it is sharp, complete, and well lit, then try again.';

  @override
  String get kycRejectionCountryNotSupported =>
      'Your document\'s country is not supported for verification.';

  @override
  String get kycRejectionIdNumberMismatch =>
      'The information on your document could not be confirmed. Make sure it is clearly legible and try again.';

  @override
  String get kycRejectionSelfieDocumentMissingPhoto =>
      'The photo on your document could not be compared with your selfie. Try again with an ID document that has a clear photo.';

  @override
  String get kycRejectionSelfieFaceMismatch =>
      'Your selfie does not match the photo on the document. Retry the verification in good lighting conditions.';

  @override
  String get kycRejectionSelfieUnverified =>
      'Your selfie could not be verified. Try again in a well-lit place, without glasses or headwear.';

  @override
  String get kycRejectionUnderSupportedAge =>
      'Identity verification is reserved for adults.';

  @override
  String get kycRejectionConsentDeclined =>
      'You declined to give your consent, which is required to verify your identity.';

  @override
  String get kycRejectionSessionCanceled =>
      'The verification was closed before it was completed.';

  @override
  String get kycRejectionGeneric =>
      'We could not verify your identity. Make sure your document is legible and try again.';

  @override
  String get kycAbandonSheetTitle => 'What\'s stopping you?';

  @override
  String get kycAbandonSheetSubtitle =>
      'One tap helps us improve verification.';

  @override
  String get kycAbandonReasonNoDocument => 'I don\'t have my ID with me';

  @override
  String get kycAbandonReasonPrivacy => 'I\'d rather not share my documents';

  @override
  String get kycAbandonReasonTooLong => 'It takes too long';

  @override
  String get kycAbandonReasonTechnical => 'It\'s not working';

  @override
  String get kycAbandonReasonLater => 'I\'ll do it later';

  @override
  String get kycAbandonSkip => 'Skip';

  @override
  String get kycCameraBlockedTitle => 'Camera blocked';

  @override
  String get kycCameraBlockedBody =>
      'Identity verification needs the camera to photograph your ID and your face. Allow camera access for Yadony in your phone settings, then come back here: the verification will resume.';

  @override
  String get kycVerificationTitle => 'Identity verification';

  @override
  String get kycStatusNotStartedTitle => 'Verification not started';

  @override
  String get kycStatusNotStartedBody =>
      'You need to verify your identity to use all of Yadony\'s features.';

  @override
  String get kycStatusVerifiedTitle => 'Identity verified ✓';

  @override
  String get kycStatusVerifiedBodyRedirecting =>
      'Your identity has been successfully verified. Redirecting…';

  @override
  String get kycStatusVerifiedBodyClosing =>
      'Your identity has been successfully verified. Closing…';

  @override
  String get kycStatusPendingTitle => 'Verification in progress';

  @override
  String get kycStatusPendingBody =>
      'The result usually comes right away. If a photo is unreadable, you will be asked to try again. You can close this screen, you will be notified of the result.';

  @override
  String get kycStatusTimedOutTitle =>
      'Verification is taking longer than expected';

  @override
  String get kycStatusTimedOutBody =>
      'You can close this screen and come back later. Your ✓ badge will appear automatically once the verification is complete.';

  @override
  String get kycStatusRejectedTitle => 'Verification failed';

  @override
  String get kycStatusPollingIndicator => 'Automatic verification in progress';

  @override
  String get kycStatusStartAction => 'Start verification';

  @override
  String get kycStatusRetryAction => 'Retry verification';

  @override
  String get kycStatusResumeAction => 'Resume verification';

  @override
  String get kycStatusBackToApp => 'Back to the app';

  @override
  String get kycStatusContinueLater => 'Continue later';

  @override
  String get kycWebviewLoadError => 'Unable to load the verification page';

  @override
  String get kycRequiredTitle => 'Verification required';

  @override
  String get kycRequiredMessageNotStarted =>
      'To send a parcel, your identity must be verified.';

  @override
  String get kycRequiredMessageRejected =>
      'Your verification failed. Try again so you can send a parcel.';

  @override
  String get kycRequiredMessagePending =>
      'Your verification is in progress. You\'ll be able to send once your identity is validated.';

  @override
  String get kycRequiredCallMessageNotStarted =>
      'To protect everyone, only verified accounts can call. Your number stays hidden.';

  @override
  String get kycRequiredCallMessageRejected =>
      'Your verification failed. Try again to be able to call. Your number stays hidden.';

  @override
  String get kycRequiredCallMessagePending =>
      'Your verification is in progress. You can call once your identity is validated.';

  @override
  String get kycRequiredVerifyAction => 'Verify my identity';

  @override
  String get kycInfoDuration =>
      'About 2 to 5 minutes to scan your ID and take a selfie';

  @override
  String get kycInfoSecureProcess => 'Secure verification process';

  @override
  String get kycOnboardingTitle => 'Verify your identity';

  @override
  String get kycOnboardingSubtitle => 'Required to post listings on Yadony';

  @override
  String get kycOnboardingStartAction => 'Start verification';

  @override
  String get kycOnboardingIdSelfieRequired => 'ID document + selfie required';

  @override
  String get profileSectionAccount => 'My account';

  @override
  String get profileSectionMoney => 'Money';

  @override
  String get profileMoneyReceivePayments => 'Get paid';

  @override
  String get profileMoneyVerifyIdentityToActivate =>
      'Verify your identity to activate';

  @override
  String get profileMoneyMobileMoneyPayout => 'Mobile money payout';

  @override
  String get profileMoneyMobileMoneyPayoutSubtitle =>
      'CFA zone: Orange Money, MTN, Moov';

  @override
  String get profileMoneyCashCommissionCard => 'Cash service fee card';

  @override
  String get profileMoneyPreferences => 'Preferences';

  @override
  String get profileMoneyPreferencesSubtitle => 'Currency, country, units';

  @override
  String get profileSectionReputation => 'My reputation';

  @override
  String get profileReputationPublicProfile => 'My public profile';

  @override
  String get profileReputationPublicProfileSubtitle => 'What others see';

  @override
  String get profileReputationMyReviews => 'Reviews received';

  @override
  String get profileSectionAdvantages => 'My benefits';

  @override
  String get profileAdvantagesProProfile => 'My Pro profile';

  @override
  String get profileAdvantagesUpgradeToPro => 'Upgrade to a Pro account';

  @override
  String get profileAdvantagesReferral => 'Referrals';

  @override
  String get profileReferralZeroInvited => '0 invited';

  @override
  String get profileAdvantagesHaveReferralCode => 'I have a referral code';

  @override
  String get profileSectionTracking => 'Tracking';

  @override
  String get profileTrackingDisputes => 'My disputes';

  @override
  String get profileTrackingDisputesSubtitle => 'Track your disputes';

  @override
  String get profileTrackingSubscriptions => 'Following';

  @override
  String get profileTrackingSubscriptionsSubtitle =>
      'The travelers whose trips you follow';

  @override
  String get profileSectionHelp => 'Help';

  @override
  String get profileHelpFaq => 'FAQ & help';

  @override
  String get profileHelpFaqSubtitle => 'Answers to frequently asked questions';

  @override
  String get profileHelpCommunity => 'Social media & tutorials';

  @override
  String get profileHelpCommunitySubtitle => 'Yadony videos and community';

  @override
  String get profileHelpContactSupport => 'Contact support';

  @override
  String get profileHelpContactSupportSubtitle =>
      'Response usually within 24 hours';

  @override
  String get profileHelpRateApp => 'Rate Yadony';

  @override
  String get profileHelpRateAppSubtitle => 'Your review helps others find us';

  @override
  String get profileContactTypePhone => 'Phone';

  @override
  String get profileContactTypeEmail => 'Email';

  @override
  String get profileNotAdded => 'Not added';

  @override
  String get profileAddBadge => '+ Add';

  @override
  String get profileAccountIdentityDocuments => 'ID documents';

  @override
  String get profileKycVerifiedLabel => 'Verified';

  @override
  String get profileKycInProgressLabel => 'In progress';

  @override
  String get profileKycToVerifyLabel => 'Verify';

  @override
  String get profileCompletionVerifyIdentity => 'Verify my identity';

  @override
  String get profileCompletionActivatePayments => 'Activate payments';

  @override
  String get profileFieldPhotoShort => 'Photo';

  @override
  String get profileFieldFirstName => 'First name';

  @override
  String get profileFieldLastNameShort => 'Last name';

  @override
  String get profileFieldEmailShort => 'Email';

  @override
  String get profileFieldPhone => 'Phone';

  @override
  String get profileFieldCity => 'City';

  @override
  String get profileFieldAbout => 'About';

  @override
  String profileCompletionSemantics(int percent) {
    return 'Account $percent percent complete. Complete now.';
  }

  @override
  String get profileCompletionCta => 'Complete your account';

  @override
  String profileCompletionShort(int percent) {
    return '$percent% complete · Complete now';
  }

  @override
  String profileItemToComplete(String label) {
    return '$label, to complete';
  }

  @override
  String get profileProBadge => 'Pro';

  @override
  String get profileChipPhoneVerified => 'Phone ✓';

  @override
  String get profileChipPhoneMissing => 'Phone missing';

  @override
  String get profileChipEmailVerified => 'Email ✓';

  @override
  String get profileChipEmailMissing => 'Email missing';

  @override
  String get profileChipIdentityVerified => 'Identity ✓';

  @override
  String get profileMenuEditProfile => 'Edit profile';

  @override
  String get profileMenuSettings => 'Settings';

  @override
  String get profileMenuAccountSection => 'My account';

  @override
  String get profileMenuExportData => 'Download my data';

  @override
  String get profileMenuExportDataSubtitle => 'GDPR export in JSON format';

  @override
  String get profileMenuGpPro => 'Become a GP Pro';

  @override
  String get profileLogoutAction => 'Sign out';

  @override
  String get profileMenuDeleteAccount => 'Delete my account';

  @override
  String get profileMenuDeleteAccountSubtitle => '30-day withdrawal period';

  @override
  String get profileSkeletonLoadingSemantics => 'Loading profile';

  @override
  String get profileSkeletonUnavailableTitle => 'Profile unavailable';

  @override
  String get profileSkeletonUnavailableBody =>
      'Unable to load your account. Check your connection, then try again.';

  @override
  String profileDeletionScheduled(String date) {
    return 'Deletion scheduled for $date';
  }

  @override
  String get profileDeletionCancelAction => 'Cancel deletion';

  @override
  String get profileDeletionRefundsNotice =>
      'Refunds already in progress are not canceled.';

  @override
  String get profileWalletBalanceLabel => 'Balance';

  @override
  String get profileWalletTopUpSemantics => 'Top up wallet';

  @override
  String get profileWalletUnavailable => 'Balance unavailable';

  @override
  String get contactEditPhoneTitle => 'Edit phone number';

  @override
  String get contactSendCodeAction => 'Send code';

  @override
  String get contactVerifyAction => 'Verify';

  @override
  String get contactEditEmailTitle => 'Edit email';

  @override
  String get contactAddPhoneTitle => 'Add a phone number';

  @override
  String get contactPhoneAddedSuccess => 'Number added successfully!';

  @override
  String get contactPhoneNumberLabel => 'Phone number';

  @override
  String get contactPhoneOtpNotice =>
      'A verification code will be sent by SMS.';

  @override
  String get contactDialCodeTitle => 'Country code';

  @override
  String get contactAddEmailTitle => 'Add an email';

  @override
  String get contactEmailVerifiedSuccess => 'Email verified successfully!';

  @override
  String get contactEmailAddressLabel => 'Email address';

  @override
  String get contactEmailOtpNotice =>
      'A verification code will be sent to this email.';

  @override
  String contactCodeSentTo(String destination) {
    return 'Code sent to $destination';
  }

  @override
  String get profileCommunityJoinTitle => 'Join the community';

  @override
  String get profileCommunityJoinSubtitle => 'Find Yadony\'s official spaces.';

  @override
  String get profileCommunityActionJoin => 'Join';

  @override
  String get profileCommunityActionFollow => 'Follow';

  @override
  String get profileCommunityActionSubscribe => 'Subscribe';

  @override
  String get profileLogoutConfirmTitle => 'Sign out?';

  @override
  String get profileLogoutConfirmMessage =>
      'You\'ll need to sign in again to continue.';

  @override
  String get profileMenuButtonTooltip => 'Menu';

  @override
  String get profileHeaderOpenSemantics => 'Open my profile';

  @override
  String get profileFooterVersion => 'Yadony v1.0.0 · Made with ❤️ in Paris';

  @override
  String get editProfileImageOnlyError =>
      'Only images are accepted (no video).';

  @override
  String editProfilePhotoTooLarge(int maxMb) {
    return 'Photo too large (max $maxMb MB).';
  }

  @override
  String get profileEditChangePhotoSemantics => 'Change profile photo';

  @override
  String get profileEditChangePhotoLabel => 'Change photo';

  @override
  String get profileEditSectionIdentity => 'Identity';

  @override
  String get profileEditLastNameFieldLabel => 'Last name';

  @override
  String get profileEditNoBioPlaceholder => 'No bio';

  @override
  String get profileEditBioFieldLabel => 'Bio';

  @override
  String get profileEditSectionContact => 'Contact details';

  @override
  String get profileFieldEmailAllCaps => 'Email';

  @override
  String get profileEditSectionPersonalInfo => 'Personal information';

  @override
  String get profileFieldCityAllCaps => 'City';

  @override
  String get profileEditCityPlaceholder => 'Not provided';

  @override
  String get profileEditSectionPreferences => 'Preferences';

  @override
  String get profileFieldLanguagesAllCaps => 'Languages spoken';

  @override
  String get profileEditLanguagesPlaceholder => 'Not provided';

  @override
  String get profileEditLanguagesFieldLabel => 'Languages spoken';

  @override
  String get profileEditCompletionGaugeTitle => 'Profile complete';

  @override
  String get profileEditCompletionGaugeSubtitle =>
      'Photo, identity, contact details and information complete your profile';

  @override
  String get profileEditNoNamePlaceholder => 'Add your first and last name';

  @override
  String get profileAddBadgeAction => 'Add';

  @override
  String get communityEmptyTitle => 'No content yet';

  @override
  String get communityEmptyDescription =>
      'No tutorials or community spaces to show right now.';

  @override
  String get communityDemosTitle => 'Feature demos';

  @override
  String get communityDemosSubtitle =>
      'Every Yadony feature explained on video.';

  @override
  String get communityTutorialsTitle => 'Video tutorials';

  @override
  String get communityTutorialsSubtitle =>
      'Learn the essential Yadony journeys.';

  @override
  String get profileLanguageFrench => 'French';

  @override
  String get profileLanguageWolof => 'Wolof';

  @override
  String get profileLanguageBambara => 'Bambara';

  @override
  String get profileLanguageEnglish => 'English';

  @override
  String get profileLanguageSpanish => 'Spanish';

  @override
  String get profileLanguageArabic => 'Arabic';

  @override
  String get profileLanguagePortuguese => 'Portuguese';

  @override
  String get profileLanguageGerman => 'German';

  @override
  String get profileLanguageItalian => 'Italian';

  @override
  String get profileLanguageChinese => 'Chinese';

  @override
  String get profileLanguageHindi => 'Hindi';

  @override
  String get profileLanguageRussian => 'Russian';

  @override
  String get profileLanguageTurkish => 'Turkish';

  @override
  String get profileLanguageDioula => 'Dyula';

  @override
  String get profileLanguageFula => 'Fula';

  @override
  String get profileLanguageSoninke => 'Soninke';

  @override
  String get profileLanguageMalinke => 'Malinke';

  @override
  String get profileLanguageHausa => 'Hausa';

  @override
  String get profileLanguageYoruba => 'Yoruba';

  @override
  String get profileLanguageIgbo => 'Igbo';

  @override
  String get profileLanguageLingala => 'Lingala';

  @override
  String get profileLanguageSwahili => 'Swahili';

  @override
  String get profileLanguageAmharic => 'Amharic';

  @override
  String get profileLanguageMoore => 'Mooré';

  @override
  String get profileEditLanguagesAdd => 'Add a language';

  @override
  String get profileLanguagesSheetSearchHint => 'Search a language';

  @override
  String get profileLanguagesSheetOther => 'Other language';

  @override
  String get profileLanguagesSheetOtherHint => 'Language name';

  @override
  String get profileLanguagesSheetOtherAdd => 'Add';

  @override
  String get profileLanguagesSheetValidate => 'Done';

  @override
  String get profileLanguagesSheetNoMatch =>
      'No language found. Add it with “Other language”.';

  @override
  String profileEditLanguageRemove(String language) {
    return 'Remove $language';
  }

  @override
  String get profileEditViewPhotoSemantics => 'View profile photo full size';

  @override
  String get profilePublicOwnProfileTitle => 'What others see';

  @override
  String get profilePublicTitleFallback => 'Profile';

  @override
  String get profilePublicMoreOptionsTooltip => 'More options';

  @override
  String get profilePublicReportAction => 'Report';

  @override
  String profilePublicReportUserAction(String name) {
    return 'Report $name';
  }

  @override
  String profilePublicBlockUserAction(String name) {
    return 'Block $name';
  }

  @override
  String get profilePublicLoadErrorTitle => 'Couldn\'t load profile';

  @override
  String profilePublicRatingLine(String rating, int count, String memberSince) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '$count review',
    );
    return '⭐ $rating · $_temp0 · $memberSince';
  }

  @override
  String get profilePublicVerified => '✓ Verified';

  @override
  String get profilePublicProBadge => 'Pro';

  @override
  String get profilePublicStatRatingLabel => 'Rating';

  @override
  String get profilePublicStatDeliveriesLabel => 'Deliveries';

  @override
  String get profilePublicAboutSectionLabel => 'About';

  @override
  String get profilePublicLanguagesSectionLabel => 'Languages';

  @override
  String get profilePublicBadgesSectionLabel => 'Badges';

  @override
  String get profilePublicContactCallLabel => 'Reachable by call';

  @override
  String get profilePublicContactMessageLabel => 'Reachable by message';

  @override
  String get profilePublicContactBothLabel => 'Call & message';

  @override
  String get profilePublicAvailabilitySectionLabel => 'Availability';

  @override
  String profilePublicRespondsWithin(int hours) {
    return 'Replies in < ${hours}h';
  }

  @override
  String get profilePublicRecentReviewsSectionLabel => 'Recent reviews';

  @override
  String get profilePublicNoReviewsYet => 'No reviews yet.';

  @override
  String profilePublicSeeAllReviews(int count) {
    return 'See all reviews ($count) ›';
  }

  @override
  String get gpShowcasePosterOpen => 'View the full poster';

  @override
  String get vitrineTitle => 'My storefront';

  @override
  String get vitrineRowSubtitle =>
      'Poster, tagline, prices: what customers see';

  @override
  String get vitrinePosterRow => 'Poster';

  @override
  String get vitrinePosterNone => 'None yet';

  @override
  String get vitrinePosterPending => 'New poster under review';

  @override
  String vitrinePosterRejected(String reason) {
    return 'Declined: $reason';
  }

  @override
  String get vitrinePosterOnline => 'Live on your profile';

  @override
  String get vitrinePillPending => 'Under review';

  @override
  String get vitrinePillRejected => 'To fix';

  @override
  String get vitrinePillOnline => 'Live';

  @override
  String get vitrineReasonPhone => 'shows a phone number';

  @override
  String get vitrineReasonLink => 'shows a link or a website';

  @override
  String get vitrineReasonInappropriate => 'misleading or offensive image';

  @override
  String get vitrineReasonBlurry => 'blurry or unreadable photo';

  @override
  String get vitrineReasonOther => 'doesn\'t follow the rules';

  @override
  String get vitrineTaglineRow => 'Tagline';

  @override
  String get vitrineTaglineEmpty => 'One line under your name';

  @override
  String get vitrinePricesRow => 'Prices per item';

  @override
  String get vitrinePricesSubtitle => 'The ones shown on your profile';

  @override
  String get vitrineSeeProfile => 'See my profile';

  @override
  String get vitrineSeeProfileSubtitle => 'As a customer sees it';

  @override
  String get vitrineUnavailable => 'My storefront is coming soon.';

  @override
  String get vitrinePickTitle => 'Your poster';

  @override
  String get vitrinePickBody =>
      'A photo of you, your suitcase or your store, with no website address. The Yadony team checks every poster.';

  @override
  String get vitrinePickGallery => 'Choose a photo';

  @override
  String get vitrinePickCamera => 'Take a photo';

  @override
  String get vitrinePickFailed => 'This photo can\'t be used.';

  @override
  String get vitrinePlaceTitle => 'Position the poster';

  @override
  String get vitrinePlaceHeading => 'Choose the visible part';

  @override
  String get vitrinePlaceBody =>
      'Drag the frame. It shows the banner of your profile; the full poster opens when a customer taps it.';

  @override
  String get vitrinePlacePreview => 'Preview of the top of your profile';

  @override
  String get vitrinePlaceSend => 'Send for review';

  @override
  String get vitrinePlaceFailed => 'The poster couldn\'t be sent. Try again.';

  @override
  String get vitrineSentTitle => 'Poster sent';

  @override
  String get vitrineSentBody =>
      'The Yadony team is checking it. You\'ll get a notification. Until then, your profile keeps its current poster.';

  @override
  String get vitrineSentBack => 'Back to my storefront';

  @override
  String get vitrineTaglineTitle => 'Tagline';

  @override
  String get vitrineTaglineHelp =>
      'It shows under your name. 40 characters, no phone number or link.';

  @override
  String get vitrineTaglineLabel => 'Your tagline';

  @override
  String get vitrineTaglineSave => 'Save';

  @override
  String get vitrineTaglineContact =>
      'Phone numbers and links aren\'t allowed.';

  @override
  String get vitrineTaglineTooLong => '40 characters at most.';

  @override
  String get vitrineTaglineFailed =>
      'The tagline couldn\'t be saved. Try again.';

  @override
  String get vitrineNotGpPro => 'My storefront is for GP Pros only.';

  @override
  String get vitrinePlaceHiddenNote =>
      'The shaded part is hidden by the profile card.';

  @override
  String get inquiryGpProBannerLabel => 'Question to a GP Pro';

  @override
  String get inquiryGpProBannerAction => 'See their profile and trips';

  @override
  String get inquiryGpProCardTitle => 'Ready to send a parcel?';

  @override
  String get inquiryGpProSeeTrips => 'See their trips';

  @override
  String inquiryGpProIntroNote(int limit, String name) {
    return 'You can send $limit messages. $name can reply without limits. Text only, no photos.';
  }

  @override
  String inquiryGpProLockedMessage(int limit) {
    return 'You\'ve sent your $limit messages. Send a parcel to keep chatting.';
  }

  @override
  String get parcelStatusLeadSender => 'Your parcel is';

  @override
  String get parcelStatusLeadTraveler => 'This parcel is';

  @override
  String get profileGpProActiveLabel => 'My badge';

  @override
  String get tripPublishItemPricesToggle => 'Add these prices to this trip';

  @override
  String get tripPublishItemPricesExcluded =>
      'This trip will be priced per kilo only. Your item prices stay saved.';

  @override
  String get profileUserFallback => 'User';

  @override
  String get followFollowButton => 'Follow';

  @override
  String get followFollowingButton => 'Following';

  @override
  String get followUnfollowDialogTitle => 'Unfollow?';

  @override
  String get followUnfollowButton => 'Unfollow';

  @override
  String get profilePublicUnfollowDialogMessage =>
      'You will no longer receive this traveler\'s notifications.';

  @override
  String get profilePublicEnablePushTooltip => 'Turn on notifications';

  @override
  String get profilePublicDisablePushTooltip => 'Turn off notifications';

  @override
  String get shipmentsHistoryTitle => 'Delivery history';

  @override
  String get shipmentsHistoryEmptyTitle => 'No completed deliveries';

  @override
  String get shipmentsHistoryEmptyDescription =>
      'Your completed deliveries will appear here.';

  @override
  String shipmentsHistoryDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '$count day ago',
    );
    return '$_temp0';
  }

  @override
  String get shipmentsHistoryDetailsButton => 'See details';

  @override
  String get allReviewsSheetTitle => 'Reviews';

  @override
  String get faqFindAnswerTitle => 'Find an answer';

  @override
  String get faqFindAnswerSubtitle =>
      'Search for an answer or browse categories.';

  @override
  String get faqSearchHint => 'Search help';

  @override
  String get faqEmptyResultsTitle => 'No results';

  @override
  String get faqEmptyResultsDescription =>
      'Try different keywords or contact our team.';

  @override
  String get faqContactCardTitle => 'Didn\'t find your answer?';

  @override
  String get faqContactCardSubtitle => 'Our team is here to help.';

  @override
  String get faqAccountTitle => 'Account & identity';

  @override
  String get faqAnnouncementsTitle => 'Listings & requests';

  @override
  String get faqPaymentsTitle => 'Payments & refunds';

  @override
  String get faqDeliveryTitle => 'Tracking & delivery';

  @override
  String get faqSafetyTitle => 'Security & data';

  @override
  String get faqAccountIdentityRequiredQ =>
      'Why is identity verification required?';

  @override
  String get faqAccountIdentityRequiredA =>
      'It may be required by our payment partners and by regulations that apply to certain transactions. It also helps us fight fraud and protect Yadony users.';

  @override
  String get faqAccountIdentityDelayQ => 'How long does verification take?';

  @override
  String get faqAccountIdentityDelayA =>
      'Verification is often completed within minutes. If a manual review is needed, it can take longer.';

  @override
  String get faqAccountIdentityDocumentsQ => 'Which documents are accepted?';

  @override
  String get faqAccountIdentityDocumentsA =>
      'National ID card, passport, or a valid residence permit. The document must be legible and not expired.';

  @override
  String get faqAccountWithoutIdentityQ =>
      'Can I use Yadony without verifying my identity?';

  @override
  String get faqAccountWithoutIdentityA =>
      'You can browse listings without verifying your identity. Some actions, such as sending, carrying parcels, or receiving payments, may require verification.';

  @override
  String get faqAnnouncementsPublishTripQ =>
      'How do I post a trip as a traveler?';

  @override
  String get faqAnnouncementsPublishTripA =>
      'From Home or Activity, choose \"Post a trip\". Enter the departure city, the destination, the date and the available capacity.';

  @override
  String get faqAnnouncementsPublishRequestQ =>
      'How do I post a parcel request?';

  @override
  String get faqAnnouncementsPublishRequestA =>
      'From Home or Activity, tap \"Send a parcel\". Describe the parcel, its estimated weight and the recipient. Matching travelers will then be able to make an offer.';

  @override
  String get faqAnnouncementsEditRequestQ =>
      'Can I edit my request after posting it?';

  @override
  String get faqAnnouncementsEditRequestA =>
      'You can edit a request as long as no offer has been accepted. Once one is accepted, contact support if important information needs to be corrected.';

  @override
  String get faqPaymentsPaymentTimingQ => 'When am I charged?';

  @override
  String get faqPaymentsPaymentTimingA =>
      'For a card payment, the funds are held and secured when the offer is accepted, then released as the delivery progresses. For cash and Mobile Money, follow the instructions shown when you choose your payment method.';

  @override
  String get faqPaymentsRefundQ => 'How does the refund work if I cancel?';

  @override
  String get faqPaymentsRefundA =>
      'The refund depends on the payment method and when the cancellation happens. A card payment is credited back to the original method after processing. For Mobile Money, the timing depends on the operator. In cash, Yadony doesn\'t hold the funds and can\'t process the refund automatically.';

  @override
  String get faqPaymentsRefundAWithFee =>
      'The refund depends on the payment method and when the cancellation happens. A card payment is credited back to the original method after processing. For Mobile Money, the timing depends on the operator. In cash, Yadony doesn\'t hold the funds and can\'t process the refund automatically. If you cancel a parcel that has already been accepted, a cancellation fee may be deducted depending on the time left before departure.';

  @override
  String get faqPaymentsCommissionQ => 'Why is there a service fee?';

  @override
  String get faqPaymentsCommissionA =>
      'The service fee covers payment costs, support, fraud prevention and the development of the platform.';

  @override
  String get faqPaymentsPaymentSecurityQ => 'Are payments secure?';

  @override
  String get faqPaymentsPaymentSecurityA =>
      'Online payments are processed by the providers listed in the app. Yadony doesn\'t store your full card details. A cash payment isn\'t held and secured: never pay outside the process set up in the app.';

  @override
  String get faqDeliveryHandoverQrQ => 'How does the drop-off QR code work?';

  @override
  String get faqDeliveryHandoverQrA =>
      'At drop-off, the QR code confirms the parcel was taken in charge and starts tracking. Without a connection, the scan is stored on the device and synced once you\'re back online.';

  @override
  String get faqDeliveryParcelMissingQ =>
      'What should I do if the parcel doesn\'t arrive?';

  @override
  String get faqDeliveryParcelMissingA =>
      'Open a dispute from \"My disputes\" as soon as you notice the problem. Add the photos, messages and tracking information available. The applicable deadlines are shown in the reporting flow.';

  @override
  String get faqDeliveryDeliveryDelayQ => 'What\'s the average delivery time?';

  @override
  String get faqDeliveryDeliveryDelayA =>
      'The delay depends on the chosen trip and the date announced by the traveler. Always check the trip details before accepting an offer.';

  @override
  String get faqSafetyLostParcelQ => 'What happens if my parcel is lost?';

  @override
  String faqSafetyLostParcelA(String cap) {
    return 'Yadony doesn\'t automatically cover the loss of a parcel. After investigation, a refund of up to $cap € may be granted if all conditions are met:\n\n• card payment made within Yadony;\n• no payment or agreement made outside the platform;\n• drop-off and handover QR codes used;\n• dispute opened within 15 days of the expected date;\n• content complying with allowed items.\n\nAny decision remains subject to approval by the Yadony team.';
  }

  @override
  String get faqSafetyDisputeQ =>
      'What should I do if I have a dispute with a traveler?';

  @override
  String get faqSafetyDisputeA =>
      'Open \"My disputes\" from your profile and provide the relevant details: photos, messages and tracking. Our team then reviews the case and keeps you informed in the app.';

  @override
  String get faqSafetyPersonalDataQ => 'Is my personal data protected?';

  @override
  String get faqSafetyPersonalDataA =>
      'Yadony applies security measures to protect your data and doesn\'t sell your personal information. You can review the privacy policy and manage your preferences in Settings.';

  @override
  String get faqSafetyDeleteAccountQ => 'How do I delete my account?';

  @override
  String get faqSafetyDeleteAccountA =>
      'In the Profile tab, open the ☰ menu, then “Delete my account”. You can choose a reversible 30-day pause or an immediate, permanent deletion. An ongoing transaction may temporarily block deletion.';

  @override
  String get helpTutorialScreenTitle => 'Video tutorial';

  @override
  String get helpTutorialNotFoundTitle => 'Tutorial not found';

  @override
  String get helpTutorialNotFoundDescription =>
      'This tutorial is no longer available.';

  @override
  String get helpTutorialSubscribeChannelButton => 'Subscribe to the channel';

  @override
  String helpTutorialPlayerSemanticsLabel(String title) {
    return 'Video player: $title';
  }

  @override
  String get helpTutorialPlaybackErrorTitle => 'Playback unavailable';

  @override
  String get helpTutorialPlaybackErrorDescription =>
      'Check your connection or open the video directly in YouTube.';

  @override
  String get helpTutorialOpenInYoutubeButton => 'Open in YouTube';

  @override
  String helpTutorialCardSemanticsLabel(String title) {
    return 'Watch the tutorial $title';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeSubtitle => 'Overrides the system setting';

  @override
  String get settingsFlightsVisibleLabel => 'Show flight tickets';

  @override
  String get settingsFlightsVisibleSubtitle =>
      'Deals and price alerts in Activities';

  @override
  String get settingsFlightsPauseTitle => 'Pause your price alerts too?';

  @override
  String settingsFlightsPauseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count active alerts. Hiding flight tickets does not stop their notifications. You can turn them back on from My price alerts.',
      one:
          'You have 1 active alert. Hiding flight tickets does not stop its notifications. You can turn it back on from My price alerts.',
    );
    return '$_temp0';
  }

  @override
  String get settingsFlightsPauseConfirm => 'Pause them';

  @override
  String get settingsFlightsPauseKeep => 'Keep alerts';

  @override
  String settingsFlightsPauseDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alerts paused',
      one: '1 alert paused',
    );
    return '$_temp0';
  }

  @override
  String get settingsFlightsPausePartialError =>
      'Some alerts could not be paused. Try again from My price alerts.';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeAuto => 'Auto';

  @override
  String get settingsSectionLanguage => 'Language & communication';

  @override
  String get settingsSectionSecurityData => 'Security & data';

  @override
  String get securityTitle => 'Security';

  @override
  String get settingsSecuritySubtitle => 'Biometrics, PIN, sessions';

  @override
  String get settingsPrivacyLabel => 'Privacy';

  @override
  String get settingsPrivacySubtitle => 'Profile visibility, phone number';

  @override
  String get settingsMyData => 'My data';

  @override
  String get settingsMyDataSubtitle => 'GDPR export';

  @override
  String get settingsSectionPersonalization => 'Personalization';

  @override
  String get settingsNotificationsLabel => 'Notifications';

  @override
  String get settingsNotificationsSubtitle => 'By alert type';

  @override
  String get settingsPreferencesLabel => 'Preferences';

  @override
  String get settingsPreferencesSubtitle =>
      'kg/lbs, currency, collection radius';

  @override
  String get settingsAccessibilityLabel => 'Accessibility';

  @override
  String get settingsAccessibilitySubtitle => 'Contrast, font size';

  @override
  String get settingsSectionInformation => 'Information';

  @override
  String get settingsSectionAssistant => 'Assistant';

  @override
  String get settingsAssistantBubbleLabel => 'Assistant bubble';

  @override
  String get settingsAssistantBubbleSubtitle =>
      'Shown on every screen. When off, the assistant stays available from the Messages header.';

  @override
  String get settingsAssistantBubbleReset => 'Reset bubble position';

  @override
  String get settingsTermsLabel => 'Terms of Use';

  @override
  String get settingsPrivacyPolicyLabel => 'Privacy Policy';

  @override
  String get settingsReportProblemLabel => 'Report a problem';

  @override
  String get settingsReportProblemSubtitle =>
      'Incident, bug, dispute (with screenshots)';

  @override
  String get diagnosticsTitle => 'Diagnostics';

  @override
  String get settingsDiagnosticsSubtitle => 'Version, report a bug';

  @override
  String get devicesTitle => 'Signed-in devices';

  @override
  String get devicesSubtitle => 'View and revoke active sessions';

  @override
  String get pinRemovedMessage =>
      'PIN removed, the app will open without a code';

  @override
  String get securitySectionPayments => 'Payments';

  @override
  String get securityBiometricBeforePayment => 'Biometrics before payment';

  @override
  String get securityFingerprintOrFaceId => 'Fingerprint or Face ID';

  @override
  String get securityUnavailableOnDevice => 'Not available on this device';

  @override
  String get securitySectionApplication => 'Application';

  @override
  String get securityAppLockTitle => 'App lock';

  @override
  String get securityAppLockBiometricSubtitle =>
      'Biometrics or Face ID on launch';

  @override
  String get securityAppLockNeedsPinSubtitle =>
      'Requires enabling the PIN code below';

  @override
  String get securitySectionAuthentication => 'Authentication';

  @override
  String get securityPinOnLaunchTitle => 'PIN on launch';

  @override
  String get securityPinRequestedSubtitle =>
      'Requested every time you open Yadony';

  @override
  String get securityPinDisabledSubtitle =>
      'Disabled, the app opens without a code';

  @override
  String get pinChangeTitle => 'Change PIN';

  @override
  String get securityPinCodeLength => '6-digit code';

  @override
  String get securitySectionSession => 'Session';

  @override
  String get pinCreateTitle => 'Create a PIN';

  @override
  String get pinIncorrectCode => 'Incorrect code';

  @override
  String get pinCreatedMessage => 'PIN enabled, it will be requested on launch';

  @override
  String get pinChangedMessage => 'PIN changed';

  @override
  String get pinCodesMismatch => 'The codes don\'t match';

  @override
  String get pinEnterCurrentSubtitle => 'Enter your current code';

  @override
  String get pinCreateNewSubtitle =>
      'Choose a 6-digit code, it will be requested on launch';

  @override
  String get pinEnterNewSubtitle => 'Create your new code';

  @override
  String get pinConfirmCreateSubtitle => 'Enter the same code to confirm';

  @override
  String get pinConfirmChangeSubtitle => 'Confirm the new code';

  @override
  String get devicesRevokeAllOthers => 'Sign out of all other devices';

  @override
  String get devicesActiveNow => 'Active now';

  @override
  String devicesAgoMinutes(int minutes) {
    return '$minutes min ago';
  }

  @override
  String devicesAgoHours(int hours) {
    return '$hours h ago';
  }

  @override
  String devicesAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '$count day ago',
    );
    return '$_temp0';
  }

  @override
  String get devicesAgoYesterday => 'yesterday';

  @override
  String get devicesThisDevice => 'This device';

  @override
  String get devicesRevoke => 'Revoke';

  @override
  String devicesSignedInCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You\'re signed in on $count devices',
      one: 'You\'re signed in on $count device',
    );
    return '$_temp0';
  }

  @override
  String get devicesLoadError => 'Couldn\'t load your devices';

  @override
  String get devicesRevokeError => 'Error while revoking';

  @override
  String get devicesRevokeAllError => 'Error while signing out';

  @override
  String get devicesUnknown => 'Unknown device';

  @override
  String get legalOpenInBrowser => 'Open in browser';

  @override
  String get legalPageLoadError => 'Couldn\'t load the page';

  @override
  String get legalPageLoadErrorHint => 'Check your connection and try again.';

  @override
  String get diagnosticsSectionApplication => 'Application';

  @override
  String get diagnosticsVersionLabel => 'Version';

  @override
  String get diagnosticsSectionConnectivity => 'Connectivity';

  @override
  String get diagnosticsApiStatusLabel => 'API status';

  @override
  String get diagnosticsSectionSupport => 'Support';

  @override
  String get diagnosticsReportBugLabel => 'Report a bug';

  @override
  String get diagnosticsCopyUserIdLabel => 'Copy my user ID';

  @override
  String get diagnosticsCopyUserIdSubtitle => 'Useful for support';

  @override
  String get diagnosticsOnline => 'Online';

  @override
  String get diagnosticsOffline => 'Offline';

  @override
  String get diagnosticsTest => 'Test';

  @override
  String get diagnosticsIdCopiedMessage => 'ID copied to clipboard';

  @override
  String get dataSettingsSectionYourData => 'Your data';

  @override
  String get dataSettingsDownloadLabel => 'Download my data';

  @override
  String get dataSettingsDownloadSubtitle => 'GDPR export in JSON format';

  @override
  String get dataSettingsExportStartedMessage =>
      'Export started. You\'ll receive an email with the download link within 72h.';

  @override
  String get pinConfirmSheetTitle => 'Confirm your PIN';

  @override
  String get pinConfirmSheetSubtitle => 'Enter your code to confirm';

  @override
  String pinAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attempts left',
      one: '$count attempt left',
    );
    return '$_temp0';
  }

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privacySaveFailedMessage =>
      'Setting not saved, check your connection.';

  @override
  String get privacySectionWhoCanContact => 'Who can contact me';

  @override
  String get privacyKycOnlyLabel => 'Verified profiles only';

  @override
  String get privacyKycOnlySubtitle =>
      'Only users who have verified their identity can send you an offer';

  @override
  String get privacyHidePhoneLabel => 'Hide my number';

  @override
  String get privacyHidePhoneSubtitle =>
      'Your number is never shared, even after an offer is accepted. Your exchanges go through Yadony messaging.';

  @override
  String get privacySectionBlocking => 'Blocking';

  @override
  String get privacySectionAppImprovement => 'App improvement';

  @override
  String get privacyDataFooterNote =>
      'To download your data or delete your account, go to Settings › Data.';

  @override
  String get privacyBannerPhoneHiddenTitle => 'Your number stays hidden';

  @override
  String get privacyBannerPhoneProtectedTitle => 'Your number is protected';

  @override
  String get privacyBannerPhoneHiddenBody =>
      'Your number is never shared with anyone, even once the deal is done. Your partners reach you through Yadony messaging, and you can still call theirs.';

  @override
  String get privacyBannerPhoneProtectedBody =>
      'No one sees your number until an offer is accepted. Once the deal is done, you and your partner exchange numbers to arrange the drop-off.';

  @override
  String get privacyUnverifiedExposureNotice =>
      'Unverified profiles can send you requests. Yadony is not responsible for any difficulties encountered with them.';

  @override
  String get privacyAnalyticsConsentLabel => 'Usage statistics';

  @override
  String get privacyAnalyticsConsentSubtitle =>
      'Usage statistics linked to your account to improve the app. Never your payments, your name or your number.';

  @override
  String get blockedUsersTitle => 'Blocked users';

  @override
  String get blockedUsersCardSubtitle => 'Manage the people you\'ve blocked';

  @override
  String get blockedUsersListIntro =>
      'A blocked person no longer sees your listings and can no longer send you an offer. You no longer see theirs either.';

  @override
  String get blockedUsersToday => 'Blocked today';

  @override
  String get blockedUsersYesterday => 'Blocked yesterday';

  @override
  String blockedUsersDaysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blocked $count days ago',
      one: 'Blocked $count day ago',
    );
    return '$_temp0';
  }

  @override
  String blockedUsersWeeksAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blocked $count weeks ago',
      one: 'Blocked $count week ago',
    );
    return '$_temp0';
  }

  @override
  String blockedUsersOnDate(String date) {
    return 'Blocked on $date';
  }

  @override
  String get blockedUsersUnblock => 'Unblock';

  @override
  String get blockedUsersEmptyTitle => 'You haven\'t blocked anyone';

  @override
  String get blockedUsersEmptySubtitle => 'People you block will appear here.';

  @override
  String get blockedUsersLoadError => 'Couldn\'t load blocked users';

  @override
  String get blockConfirmError => 'Something went wrong. Try again later.';

  @override
  String get settingsSyncFailed => 'Couldn\'t sync. Try again.';

  @override
  String get a11yTitle => 'Accessibility';

  @override
  String get a11ySectionText => 'Text';

  @override
  String get a11yFollowSystemLabel => 'Follow phone settings';

  @override
  String get a11yFollowSystemSubtitle =>
      'Text size follows the one set on your phone';

  @override
  String get a11yBoldTextLabel => 'Bold text';

  @override
  String get a11yBoldTextSubtitle => 'Thickens all text in the app';

  @override
  String get a11ySectionDisplay => 'Display';

  @override
  String get a11yHighContrastLabel => 'High contrast';

  @override
  String get a11yHighContrastSubtitle =>
      'Strengthens text, borders and dividers';

  @override
  String get a11yUnderlineLinksLabel => 'Underline links';

  @override
  String get a11yUnderlineLinksSubtitle =>
      'Links are no longer indicated by color alone';

  @override
  String get a11yReinforceLabelsLabel => 'Reinforce labels';

  @override
  String get a11yReinforceLabelsSubtitle =>
      'Adds an icon and a word to statuses indicated by color';

  @override
  String get a11ySectionMotion => 'Motion';

  @override
  String get a11yReduceMotionLabel => 'Reduce animations';

  @override
  String get a11yReduceMotionSubtitle =>
      'Removes transitions, fade-ins and loading effects';

  @override
  String get a11ySectionMessagesActions => 'Messages and actions';

  @override
  String get a11yPersistentMessagesLabel => 'Keep messages displayed';

  @override
  String get a11yPersistentMessagesSubtitle =>
      'Messages stay visible until you dismiss them';

  @override
  String get a11yConfirmActionsLabel => 'Confirm important actions';

  @override
  String get a11yConfirmActionsSubtitle =>
      'Asks for confirmation before a payment, a cancellation or a deletion';

  @override
  String get a11yOpenSystemSettingsLabel => 'Open phone settings';

  @override
  String get a11yOpenSystemSettingsSubtitle =>
      'System text size, contrast and animations';

  @override
  String get a11yResetAll => 'Reset all';

  @override
  String get a11yResetAllMessage =>
      'All accessibility settings will return to their original value.';

  @override
  String get a11yPreviewLabel => 'Preview';

  @override
  String get a11yPreviewUrgentLabel => 'Urgent';

  @override
  String get a11yTextSizeLabel => 'Text size';

  @override
  String a11yPercent(int percent) {
    return '$percent%';
  }

  @override
  String a11yTextSizeDisabledSemantics(String percent) {
    return 'Text size, $percent, off';
  }

  @override
  String get a11yModeSystem => 'Follow phone';

  @override
  String get a11yModeOn => 'Always on';

  @override
  String get a11yModeOff => 'Always off';

  @override
  String get a11yModeSystemShort => 'Automatic';

  @override
  String get a11yModeOnShort => 'On';

  @override
  String get a11yModeOffShort => 'Off';

  @override
  String get a11yModeSystemSubtitle => 'Uses the setting defined on your phone';

  @override
  String get a11yModeFixedSubtitle => 'Regardless of the phone setting';

  @override
  String get privacyUnverifiedWarningTitle => 'Accept unverified profiles?';

  @override
  String get privacyUnverifiedWarningSubtitle =>
      'This option is not recommended by Yadony.';

  @override
  String get privacyUnverifiedWarningAccept => 'Accept anyway';

  @override
  String get privacyUnverifiedWarningConsequence1 =>
      'All users will be able to send you a request, whether they\'ve verified their identity or not.';

  @override
  String get privacyUnverifiedWarningConsequence2 =>
      'Yadony can\'t confirm the identity, name or documents of an unverified profile.';

  @override
  String get privacyUnverifiedWarningConsequence3 =>
      'Yadony is not responsible for any difficulties you may encounter with an unverified profile.';

  @override
  String get privacyUnverifiedWarningReversible =>
      'You can turn this setting back on at any time. Requests already received are not affected.';

  @override
  String get privacyUnverifiedWarningCheckbox =>
      'I understand and accept this risk.';

  @override
  String get notificationSettingsTitle => 'Notifications';

  @override
  String get notificationSettingsSectionCritical => 'Critical protections';

  @override
  String get notificationSettingsDeliveryConfirmedLabel => 'Delivery confirmed';

  @override
  String get notificationSettingsDeliveryConfirmedSubtitle =>
      'So you know your parcel arrived safely, with an SMS if the push doesn\'t arrive';

  @override
  String get notificationSettingsPaymentReceivedSubtitle =>
      'To keep track of your parcels\' money, with an SMS if the push doesn\'t arrive';

  @override
  String get notificationSettingsDisputeOpenedSubtitle =>
      'To respond to a dispute in time, with an SMS if the push doesn\'t arrive';

  @override
  String get notificationSettingsTripRescheduledSubtitle =>
      'So you know when to hand over your parcel, with an SMS if the push doesn\'t arrive';

  @override
  String get notificationSettingsPaymentReceivedLabel => 'Payment received';

  @override
  String get notificationSettingsDisputeOpenedLabel => 'Dispute opened';

  @override
  String get notificationSettingsSectionActivity => 'Activity';

  @override
  String get notificationSettingsBidsLabel => 'My parcels';

  @override
  String get notificationSettingsBidsSubtitle =>
      'Traveler replies, drop-off, tracking of your parcels';

  @override
  String get notificationSettingsCorridorLabel => 'New trips';

  @override
  String get notificationSettingsCorridorSubtitle =>
      'Route alerts and followed travelers';

  @override
  String get notificationSettingsSearchSuggestionsLabel =>
      'Based on my searches';

  @override
  String get notificationSettingsSearchSuggestionsSubtitle =>
      'Trips posted after a search with no result';

  @override
  String get notificationSettingsNegotiationsLabel => 'Price discussions';

  @override
  String get notificationSettingsNegotiationsSubtitle =>
      'Offers, counteroffers, payments…';

  @override
  String get notificationSettingsMessagesLabel => 'Messages';

  @override
  String get notificationSettingsMessagesSubtitle => 'New messages received';

  @override
  String get notificationSettingsAlwaysOnBadge => 'Always on';

  @override
  String get notificationSettingsCriticalBannerText =>
      'These notifications protect your transactions. They cannot be turned off.';

  @override
  String get notificationSettingsPackageMatchLabel => 'New matching parcels';

  @override
  String get notificationSettingsPackageMatchSubtitle =>
      'When a parcel matches one of your trips';

  @override
  String get notificationSettingsHandoverReminderLabel => 'Handover reminder';

  @override
  String get notificationSettingsHandoverReminderSubtitle =>
      'Two hours before the parcel handover, with an SMS if the push doesn\'t arrive';

  @override
  String get notificationSettingsTripRescheduledLabel => 'Trip rescheduled';

  @override
  String get notificationSettingsAccountSafetyLabel =>
      'Money, identity, disputes and account';

  @override
  String get notificationSettingsAccountSafetySubtitle =>
      'Security of your account and your money';

  @override
  String get notificationSettingsAutomationsLabel => 'Traveler automations';

  @override
  String get notificationSettingsAutomationsSubtitle =>
      'Space freed up, regular senders, last minute';

  @override
  String get notificationSettingsRemindersTipsLabel => 'Reminders and tips';

  @override
  String get notificationSettingsRemindersTipsSubtitle =>
      'Getting started, your trip departure';

  @override
  String get notificationSettingsMyTripsLabel => 'My trips';

  @override
  String get notificationSettingsMyTripsSubtitle =>
      'Requests received, supplements, rescheduling';

  @override
  String get notificationSettingsRecipientParcelsLabel => 'Parcels for me';

  @override
  String get notificationSettingsRecipientParcelsSubtitle =>
      'Tracking of parcels sent to you';

  @override
  String get notificationSettingsSectionEmails => 'Emails';

  @override
  String get notificationSettingsEmailRecapsLabel => 'Summaries';

  @override
  String get notificationSettingsEmailRecapsSubtitle =>
      'Booking, delivery, cancellation, return';

  @override
  String get notificationSettingsEmailAlertsTipsLabel => 'Alerts and tips';

  @override
  String get notificationSettingsEmailAlertsTipsSubtitle =>
      'Summary of your alerts, flight prices, getting started';

  @override
  String get notificationSettingsEmailsAlwaysNote =>
      'Receipts and team decisions are always sent to you by email, if your account has an address.';

  @override
  String get notificationSettingsMissedCallsLabel => 'Missed calls';

  @override
  String get notificationSettingsMissedCallsSubtitle =>
      'When you miss a Yadony call';

  @override
  String get prefsTitle => 'Preferences';

  @override
  String get prefsSectionUnits => 'Units';

  @override
  String get prefsWeightUnitLabel => 'Weight unit';

  @override
  String get prefsSectionCurrency => 'Currency';

  @override
  String get prefsCountryLabel => 'Country of residence';

  @override
  String get prefsCountryLockedSubtitle =>
      'Locked: card payments are already activated in this country';

  @override
  String get prefsCountryLockedSupportCta => 'Contact support';

  @override
  String get prefsCountryChangeConfirmTitle =>
      'Change your country of residence?';

  @override
  String prefsCountryChangeConfirmBody(String oldCountry, String newCountry) {
    return 'You started activating card payments with $oldCountry as your country of residence. That setup will be cancelled and you\'ll need to start it again with $newCountry.';
  }

  @override
  String prefsCountryChangeConfirmBodyNoOrigin(String newCountry) {
    return 'The card payment setup you started will be cancelled and you\'ll need to start it again with $newCountry.';
  }

  @override
  String get prefsCountryChangeConfirmCta => 'Change country';

  @override
  String get prefsCountryPlaceholder => 'Choose my country';

  @override
  String get prefsCurrencyLabel => 'My wallet currency';

  @override
  String prefsCurrencyLockedSheetTitle(String currency) {
    return 'Your currency stays $currency for now';
  }

  @override
  String prefsCurrencyLockedSheetBody(String currency) {
    return 'Your wallet still holds money in $currency: until it is back to zero, the currency can\'t change, so your balance is never converted without you. To unlock it, use this balance to pay service fees, or request a refund from the wallet. Currency choice reopens as soon as the balance is zero.';
  }

  @override
  String get prefsCurrencyLockedSheetWalletCta => 'Open my wallet';

  @override
  String get prefsCurrencySubtitle =>
      'Used for your payments, top-ups and withdrawals';

  @override
  String get prefsCurrencyLockedSubtitle =>
      'Locked: empty your wallet to change it';

  @override
  String get prefsDisplayCurrencyLabel => 'Show prices in';

  @override
  String get prefsDisplayCurrencySubtitle =>
      'Indicative conversion, you always pay in the trip\'s currency';

  @override
  String get prefsAutoLabel => 'Automatic';

  @override
  String get prefsCountrySearchHint => 'Search for a country';

  @override
  String get prefsCountryNotFound => 'No country found';

  @override
  String get prefsAutoCurrencySubtitle => 'Follow my account\'s currency';

  @override
  String get prefsSectionMyTrips => 'My trips';

  @override
  String get prefsTravelerBadge => 'Traveler';

  @override
  String get prefsDefaultWeightLabel => 'Default weight';

  @override
  String get prefsDefaultWeightSubtitle => 'Pre-fills your listings';

  @override
  String get prefsMinPriceLabel => 'Minimum price per kg';

  @override
  String get prefsMinPriceSubtitle => 'Offers below it aren\'t sent to you';

  @override
  String get prefsMinPriceValueNone => 'None';

  @override
  String get prefsContactModeLabel => 'Contact method';

  @override
  String get prefsContactModeCall => 'Call';

  @override
  String get prefsContactModeMessage => 'Message';

  @override
  String get prefsContactModeBoth => 'Both';

  @override
  String get prefsResponseDelayLabel => 'Response time';

  @override
  String get prefsResponseDelayHint => 'e.g. 3';

  @override
  String get deletionSheetTitle => 'Delete my account';

  @override
  String get deletionSoftConfirmLabel => 'Confirm pause';

  @override
  String get deletionSoftConfirmDialogMessage =>
      'Your account will be suspended for 30 days. You can reactivate it from your profile.';

  @override
  String get deletionRequestedSnackbar =>
      'Your account will be deleted in 30 days. You can cancel from your profile. Refunds already started won\'t be canceled.';

  @override
  String get deletionModeSoftTitle => '30-day pause';

  @override
  String get deletionModeSoftBadge => 'Reversible';

  @override
  String get deletionModeSoftDescription =>
      'Your account is suspended. You can come back at any time within 30 days. After that, your personal data is pseudonymized (GDPR).';

  @override
  String get deletionModeHardTitle => 'Delete permanently';

  @override
  String get deletionModeHardBadge => 'Irreversible';

  @override
  String get deletionModeHardDescription =>
      'All your personal data is erased immediately. This action is final and cannot be undone.';

  @override
  String get deletionReasonSectionTitle => 'Reason (optional)';

  @override
  String get deletionReasonNotUsing => 'I no longer use the service';

  @override
  String get deletionReasonPrivacy => 'Privacy concern';

  @override
  String get deletionReasonTooManyNotifications => 'Too many notifications';

  @override
  String get deletionReasonOther => 'Other reason';

  @override
  String get deletionContinueArrow => 'Continue →';

  @override
  String deletionWalletRefundRequestedMessage(String amounts) {
    return 'Request sent for $amounts. A team member will contact you about the refund.';
  }

  @override
  String get deletionWalletBalanceInfo =>
      'You have an available balance. It will automatically be refunded after your account is deleted. You can also request it now.';

  @override
  String get deletionRequestRefundNowButton => 'Request refund now';

  @override
  String deletionManualRailMessage(String amount) {
    return 'Balance of $amount: a team member will contact you about the refund.';
  }

  @override
  String deletionRefundableOnCardMessage(String amount) {
    return '$amount will be refunded to your card as soon as you request deletion.';
  }

  @override
  String deletionInFlightMessage(String amount) {
    return '$amount is already being refunded.';
  }

  @override
  String deletionBonusLostLabel(String amount) {
    return 'Referral bonus lost: $amount';
  }

  @override
  String deletionBonusForfeitedMessage(String amount) {
    return '$amount in bonus will be permanently lost when the account is deleted.';
  }

  @override
  String deletionBalanceAbsorbedByFeesMessage(String amount) {
    return 'Balance of $amount not refundable: the payment provider\'s fees absorb it entirely.';
  }

  @override
  String deletionRefundableWithFeeMessage(String refundable, String fee) {
    return '$refundable refundable, $fee in fees';
  }

  @override
  String deletionFeelessDestinationMessage(String destination) {
    return 'To $destination, no fees';
  }

  @override
  String deletionSettlementRefundedOnRequest(String amounts) {
    return '$amounts will be refunded as soon as you request it.';
  }

  @override
  String deletionSettlementBonusLost(String amounts) {
    return '$amounts in bonus will be permanently lost when the account is deleted.';
  }

  @override
  String get deletionBlockedActiveTransactions =>
      'You have a shipment being delivered, with funds on hold. You can delete your account once the delivery is confirmed.';

  @override
  String get deletionBlockedGeneric => 'Deletion isn\'t possible right now.';

  @override
  String get deletionFinalStepTitle => 'Last step';

  @override
  String get deletionFinalStepWarning =>
      'All your personal data will be erased immediately and permanently. This action is irreversible.';

  @override
  String get deletionFinalStepAcknowledgement =>
      'I understand that this deletion is final and irreversible.';

  @override
  String get deletionEscrowBlockedTitle => 'Deletion isn\'t possible right now';

  @override
  String get deletionEscrowBlockedMessage =>
      'One of your shipments is being delivered and its funds are on hold. You can delete your account once the delivery has been confirmed.';

  @override
  String get deletionEscrowBlockedCta => 'View my shipments';

  @override
  String get errorEscrowBlockedTitle => 'Can\'t delete your account yet';

  @override
  String get errorEscrowBlockedMessage =>
      'You have a payment in progress. You can delete your account once the delivery is confirmed.';

  @override
  String get notificationChannelTransactionalName => 'Yadony notifications';

  @override
  String get notificationChannelTransactionalDescription =>
      'Payments, deliveries and updates on your shipments';

  @override
  String get notificationChannelGeneralName => 'Yadony news';

  @override
  String get notificationChannelGeneralDescription =>
      'Matches, invitations and general information';

  @override
  String get notificationAgeNow => 'now';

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
    return '${days}d';
  }

  @override
  String get notificationSectionNew => 'New';

  @override
  String get notificationSectionEarlier => 'Earlier';

  @override
  String get notificationSheetTitle => 'Notifications';

  @override
  String get notificationMarkAllRead => 'Read all';

  @override
  String get notificationSheetSettingsTooltip => 'Notification settings';

  @override
  String get notificationLoadErrorTitle => 'Loading error';

  @override
  String get notificationLoadErrorDescription =>
      'We couldn\'t load your notifications.';

  @override
  String get notificationEmptyTitle => 'No notifications';

  @override
  String get notificationEmptyDescription =>
      'Your notifications will appear here.';

  @override
  String get notificationRouteMissing =>
      'This notification doesn\'t lead anywhere anymore.';

  @override
  String get notificationAnnouncementsCardTitle => 'Yadony announcements';

  @override
  String get notificationAnnouncementsLoadErrorDescription =>
      'We couldn\'t load the announcements.';

  @override
  String get notificationAnnouncementsEmptyTitle => 'No announcements';

  @override
  String get notificationAnnouncementsEmptyDescription =>
      'News and information from Yadony will appear here.';

  @override
  String get notificationDetailFallbackTitle => 'Notification';

  @override
  String get notificationDetailAnnouncementTitle => 'Yadony announcement';

  @override
  String get notificationDetailNotFoundTitle => 'Notification not found';

  @override
  String get notificationDetailNotFoundDescription =>
      'It may have been deleted, or the network is unavailable.';

  @override
  String get disputeDetailTitle => 'Dispute';

  @override
  String disputeOtherParty(String role, String name) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'SENDER': 'Traveler: $name',
      'other': 'Sender: $name',
    });
    return '$_temp0';
  }

  @override
  String get disputeShipmentDeleted => 'Shipment deleted';

  @override
  String disputeParcelWeight(String kg) {
    return 'Shipment $kg kg';
  }

  @override
  String get disputeDetailFrozenNotice =>
      'Refund on hold during the review. The Yadony team decides within 72 business hours.';

  @override
  String get disputeDetailTimelineSectionTitle => 'Tracking';

  @override
  String get disputeDetailDecisionSectionTitle => 'Decision';

  @override
  String get disputeDetailResolvedInFavor => 'Resolved in your favor';

  @override
  String get disputeDetailResolved => 'Dispute resolved';

  @override
  String get disputeDetailCompensationPaid => 'Compensation paid';

  @override
  String get disputeDetailContactSupport => 'Contact support';

  @override
  String get disputeListTitle => 'My disputes';

  @override
  String get disputeListLoadErrorTitle => 'We couldn\'t load your disputes';

  @override
  String get disputeListEmptyTitle => 'No disputes';

  @override
  String get disputeListEmptyDescription =>
      'Good news! A dispute opens automatically if you contest a traveler\'s no-show at drop-off.';

  @override
  String get disputeListEmptyAction => 'A problem with a shipment?';

  @override
  String get disputeTypeContestedNoShow => 'No-show contested';

  @override
  String get disputeTypeRecipientNoShow => 'Recipient no-show';

  @override
  String get disputeTypeDeliveryFailure => 'Delivery failure';

  @override
  String get disputeStatusOpen => 'Under review';

  @override
  String get disputeStatusResolved => 'Resolved';

  @override
  String disputeOpenedOn(String date) {
    return 'Opened on $date';
  }

  @override
  String disputeOpenedAndResolved(String opened, String resolved) {
    return 'Opened on $opened · Resolved on $resolved';
  }

  @override
  String get disputeCardFrozenNotice =>
      'Refund on hold during the review. Response within 72h.';

  @override
  String get disputeTimelineOpenedTitle => 'Dispute opened';

  @override
  String disputeTimelineContestedTraveler(String date) {
    return '$date · you contested the traveler\'s no-show';
  }

  @override
  String disputeTimelineContestedSender(String date) {
    return '$date · the sender contested a no-show at drop-off';
  }

  @override
  String get disputeTimelineReviewedSubtitle => 'reviewed by the Yadony team';

  @override
  String get disputeTimelineUnderReviewSubtitle =>
      'currently under review by the Yadony team';

  @override
  String get disputeTimelineDecisionTitleDone => 'Decision made';

  @override
  String get disputeTimelineDecisionTitlePending => 'Decision';

  @override
  String get disputeTimelineDecisionEta => 'within 72h';

  @override
  String get supportCategoryAccount => 'Account';

  @override
  String get supportCategoryKyc => 'Identity verification';

  @override
  String get supportCategoryPayment => 'Payment';

  @override
  String get supportCategoryTrip => 'Trip';

  @override
  String get supportCategoryPackage => 'Parcel';

  @override
  String get supportCategoryDelivery => 'Delivery';

  @override
  String get supportCategoryOther => 'Other';

  @override
  String get supportStatusNew => 'New';

  @override
  String get supportStatusAssigned => 'In progress';

  @override
  String get supportStatusWaitingUser => 'Reply received';

  @override
  String get supportStatusWaitingSupport => 'Awaiting support';

  @override
  String get supportStatusResolved => 'Resolved';

  @override
  String get supportTicketResolvedError =>
      'This ticket is resolved. Open a new one for another issue.';

  @override
  String get supportGenericError => 'Something went wrong. Try again.';

  @override
  String get supportTicketHideTooltip => 'Delete';

  @override
  String get supportTicketHideConfirmTitle => 'Delete this ticket?';

  @override
  String get supportTicketHideConfirmMessage =>
      'This ticket will disappear from your list. The Yadony team keeps the conversation history.';

  @override
  String get supportTicketHideConfirmAction => 'Delete';

  @override
  String get supportTicketHideError =>
      'This ticket could not be deleted right now. Please try again later.';

  @override
  String get supportTicketHideNotResolvedError =>
      'Close the request first, then you can delete it.';

  @override
  String get supportTicketCloseAction => 'Close request';

  @override
  String get supportTicketCloseConfirmTitle => 'Close this request?';

  @override
  String get supportTicketCloseConfirmMessage =>
      'You won\'t be able to send messages on this request anymore. For a new problem, open a new request.';

  @override
  String get supportTicketCloseConfirmAction => 'Close';

  @override
  String get supportTicketCloseSuccess => 'Request closed.';

  @override
  String get supportTicketCloseError =>
      'The request could not be closed right now. Please try again later.';

  @override
  String get supportScreenTitle => 'Support';

  @override
  String get supportHomeLoadErrorTitle => 'We couldn\'t load support';

  @override
  String get supportHomeFaqTitle => 'Frequently asked questions';

  @override
  String get supportHomeFaqSubtitle =>
      'The answer might already be there. If not, open a ticket.';

  @override
  String get supportHomeMyTicketsTitle => 'My tickets';

  @override
  String get supportHomeNoTicketsMessage =>
      'No tickets yet. A problem the assistant couldn\'t solve? Open a ticket, the Yadony team will get back to you.';

  @override
  String get supportContactCta => 'Contact support';

  @override
  String get supportWhatsappTitle => 'Got a question? Write to us';

  @override
  String get supportWhatsappFaqTitle => 'Need a human?';

  @override
  String get supportWhatsappSubtitle =>
      'Quick answers from the Yadony team on WhatsApp';

  @override
  String get supportWhatsappCta => 'Write on WhatsApp';

  @override
  String get supportWhatsappMessage => 'Hello Yadony, I need help.';

  @override
  String get chatSupportCta => 'Message Yadony support';

  @override
  String chatSupportMessageWithTrip(String trip) {
    return 'Hello Yadony, I have a question about my chat ($trip).';
  }

  @override
  String get supportContactSheetTitle => 'Contact Yadony';

  @override
  String get supportContactSheetBody =>
      'WhatsApp isn\'t available on this phone. Call or text the number directly.';

  @override
  String get supportContactCall => 'Call';

  @override
  String get supportContactSms => 'Send an SMS';

  @override
  String get supportContactCopied => 'Number copied';

  @override
  String get supportContactOpenError =>
      'Couldn\'t open the app. Copy the number and dial it yourself.';

  @override
  String get supportNewRequestCta => 'New request';

  @override
  String get supportCreateTicketCategoryLabel => 'Category';

  @override
  String get supportCreateTicketSubjectLabel => 'Subject';

  @override
  String get supportCreateTicketSubjectHint => 'Summarize your problem';

  @override
  String get supportCreateTicketMessageLabel => 'Message';

  @override
  String get supportCreateTicketMessageHint => 'Describe what\'s happening';

  @override
  String get supportTicketFallbackTitle => 'Support ticket';

  @override
  String get supportTicketNotFoundTitle => 'Ticket not found';

  @override
  String get supportBrandName => 'Yadony Support';

  @override
  String get supportViewImageLabel => 'View image fullscreen';

  @override
  String supportPhotoIndex(int index, int count) {
    return 'Photo $index of $count';
  }

  @override
  String get supportResolvedBannerMessage =>
      'This request is resolved. Another issue? Start a new request.';

  @override
  String get supportMessageHint => 'Your message';

  @override
  String get supportRemoveAttachmentLabel => 'Remove this image';

  @override
  String get supportConversationDefaultPreview =>
      'A question? Our team will get back to you here.';

  @override
  String supportPreviewFromTeam(String preview) {
    return 'Yadony: $preview';
  }

  @override
  String supportPreviewFromUser(String preview) {
    return 'You: $preview';
  }

  @override
  String supportUnreadSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
      zero: 'no unread messages',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertNotifyInstant => 'Instant';

  @override
  String get corridorAlertNotifyDaily => 'Daily';

  @override
  String get corridorAlertNotifySilent => 'Silent';

  @override
  String get corridorAlertNotifyInstantDescription =>
      'Instant push, 9 AM digest';

  @override
  String get corridorAlertNotifyDailyDescription => 'Daily digest at 9 AM';

  @override
  String get corridorAlertNotifySilentDescription =>
      'No notifications, counter only';

  @override
  String get corridorAlertSameMonthFromPattern => 'MMM d';

  @override
  String corridorAlertDateRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String corridorAlertDateFrom(String date) {
    return 'From $date';
  }

  @override
  String corridorAlertDateUntil(String date) {
    return 'Until $date';
  }

  @override
  String get corridorAlertAnyDate => 'Any date';

  @override
  String get corridorAlertAnyWeight => 'Any weight';

  @override
  String get corridorAlertCardMenuTooltip => 'Options';

  @override
  String get corridorAlertPausedStatus => 'Paused · no notifications';

  @override
  String get corridorAlertResume => 'Resume';

  @override
  String corridorAlertExpiredOn(String date) {
    return 'Expired on $date';
  }

  @override
  String get corridorAlertExtend => 'Extend';

  @override
  String corridorAlertNewTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new trips',
      one: '$count new trip',
    );
    return '$_temp0';
  }

  @override
  String corridorAlertNewParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new parcels',
      one: '$count new parcel',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertSeeMatches => 'View';

  @override
  String get corridorAlertNoTripsYet => 'No trips yet';

  @override
  String get corridorAlertNoParcelsYet => 'No parcels yet';

  @override
  String corridorAlertNothingNewTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing new · $count trips in total',
      one: 'Nothing new · $count trip in total',
    );
    return '$_temp0';
  }

  @override
  String corridorAlertNothingNewParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing new · $count parcels in total',
      one: 'Nothing new · $count parcel in total',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertEditTitle => 'Edit alert';

  @override
  String get corridorAlertListTitleAll => 'My alerts';

  @override
  String get corridorAlertMatchesEmptyTripsDescription =>
      'No trips match this alert yet.';

  @override
  String get corridorAlertMatchesEmptyParcelsDescription =>
      'No parcels match this alert yet.';

  @override
  String get corridorAlertBannerPausedTitle => 'Alert paused';

  @override
  String get corridorAlertBannerPausedSubtitle => 'No notifications';

  @override
  String get corridorAlertBannerExpiredTitle => 'Alert expired';

  @override
  String get corridorAlertBannerExpiredSubtitle => 'The date window has passed';

  @override
  String get corridorAlertMatchesNotifyNoteTrips =>
      'Trips already published are listed here. You\'ll be notified of new ones.';

  @override
  String get corridorAlertMatchesNotifyNoteParcels =>
      'Parcels already published are listed here. You\'ll be notified of new ones.';

  @override
  String get corridorAlertBannerActiveTitle => 'Alert active';

  @override
  String corridorAlertNewSection(String count) {
    return 'New · $count';
  }

  @override
  String corridorAlertSeenSection(String count) {
    return 'Already seen · $count';
  }

  @override
  String corridorAlertTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '$count trip',
    );
    return '$_temp0';
  }

  @override
  String corridorAlertParcelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '$count parcel',
    );
    return '$_temp0';
  }

  @override
  String get corridorAlertListTitlePackages => 'My parcel alerts';

  @override
  String get corridorAlertListTitleTrips => 'My trip alerts';

  @override
  String get corridorAlertCreateFab => 'Create';

  @override
  String get corridorAlertEmptyDescriptionPackages =>
      'Create an alert to get notified as soon as a parcel appears on your route.';

  @override
  String get corridorAlertEmptyDescriptionTrips =>
      'Create an alert to get notified as soon as a trip appears on your route.';

  @override
  String get corridorAlertEmptyDescriptionAll =>
      'Create an alert to get notified as soon as a trip or parcel appears on your route.';

  @override
  String get corridorAlertEmptyTitle => 'No route alerts';

  @override
  String get corridorAlertCreateAction => 'Create an alert';

  @override
  String get corridorAlertGroupTrips => 'Watched trips';

  @override
  String get corridorAlertGroupPackages => 'Watched parcels';

  @override
  String get corridorAlertActionEditSubtitle => 'Route, dates and filters';

  @override
  String get corridorAlertDuplicate => 'Duplicate';

  @override
  String get corridorAlertDuplicateSubtitle =>
      'Start from this alert to create another one';

  @override
  String get corridorAlertPause => 'Pause';

  @override
  String get corridorAlertPauseSubtitle =>
      'No more notifications, the alert stays';

  @override
  String get corridorAlertResumeSubtitle => 'Notifications resume';

  @override
  String get corridorAlertSubmitCreate => 'Create the alert';

  @override
  String get corridorAlertNotifyTitle => 'Notifications';

  @override
  String get corridorAlertZoneToggleTitle => 'Drop-off zone on the map';

  @override
  String get corridorAlertZoneToggleSubtitle =>
      'Filter by drop-off point (optional)';

  @override
  String get corridorAlertSegmentPackages => 'Parcels';

  @override
  String get corridorAlertSegmentTrips => 'Trips';

  @override
  String get corridorAlertDateWindowLabel => 'Date window (optional)';

  @override
  String get corridorAlertClearDateRange => 'Clear the period';

  @override
  String get corridorAlertMinWeightLabel => 'Minimum weight (optional)';

  @override
  String get corridorAlertContentTypesLabel => 'Content types (optional)';

  @override
  String get corridorAlertZoneCityLabel => 'Center the zone on a city';

  @override
  String get corridorAlertUseMyLocation => 'Use my location';

  @override
  String get corridorAlertZonePlaceholder => 'Selected drop-off point';

  @override
  String get corridorAlertRadiusLabel => 'Radius';

  @override
  String get corridorAlertTripAvailable => 'Trip available';

  @override
  String corridorAlertAvailableKg(String kg) {
    return '$kg kg available';
  }

  @override
  String get corridorAlertTripFullSemantics => 'Trip full';

  @override
  String corridorAlertMatchPrice(String price) {
    return 'Price $price';
  }

  @override
  String get corridorAlertOpenPrice => 'Open price';

  @override
  String get favoritesTitle => 'Saved';

  @override
  String get favoritesTripsTab => 'Trips';

  @override
  String get favoritesRequestsTab => 'Requests';

  @override
  String get favoritesEmptyTripsMessage => 'No saved trips yet';

  @override
  String get favoritesEmptyRequestsMessage => 'No saved requests yet';

  @override
  String get favoritesEmptyTitle => 'Nothing saved yet';

  @override
  String get favoritesLoadErrorMessage => 'We couldn\'t load your saved items.';

  @override
  String get favoritesRemoveTooltip => 'Remove from saved';

  @override
  String get favoritesAddTooltip => 'Save';

  @override
  String get reportReasonHarassment => 'Harassment or abusive behavior';

  @override
  String get reportReasonFakeProfile => 'Fake profile';

  @override
  String get reportReasonScamAttempt => 'Scam attempt';

  @override
  String get reportReasonProhibitedItem => 'Prohibited item';

  @override
  String get reportReasonFalseInformation =>
      'Inaccurate or misleading information';

  @override
  String get reportReasonInappropriateContent => 'Inappropriate content';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonPaymentIssue => 'Payment issue';

  @override
  String get reportReasonAppBug => 'App bug';

  @override
  String get reportReasonOther => 'Other';

  @override
  String get reportScreenTitle => 'Report a problem';

  @override
  String get reportSentMessage => 'Report sent. Our team will review it.';

  @override
  String get reportReasonLabel => 'Reason';

  @override
  String get reportDescriptionLabel => 'Explanation (optional)';

  @override
  String get reportDescriptionHint =>
      'Briefly tell us why you are reporting this…';

  @override
  String get reportScreenshotsLabel => 'Screenshots (optional)';

  @override
  String get reportScreenshotsHint =>
      'Up to 4 images to help our team understand.';

  @override
  String get reportSendButton => 'Send report';

  @override
  String get reportAddPhotoLabel => 'Add a photo';

  @override
  String get reportRemovePhotoLabel => 'Remove this photo';

  @override
  String get reportSendFailed => 'Couldn\'t send the report. Try again.';

  @override
  String get followRecencyJustNow => 'just now';

  @override
  String followRecencyMinutes(int minutes) {
    return '$minutes min ago';
  }

  @override
  String followRecencyHours(int hours) {
    return '$hours h ago';
  }

  @override
  String get followRecencyYesterday => 'yesterday';

  @override
  String followRecencyDays(int days) {
    return '${days}d ago';
  }

  @override
  String followOngoingTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ongoing trips',
      one: '$count ongoing trip',
      zero: 'No ongoing trips',
    );
    return '$_temp0';
  }

  @override
  String followNewTripSemantics(String name) {
    return 'New trip posted by $name';
  }

  @override
  String get followNoRecentTrip => 'No trip posted yet';

  @override
  String followDepartureLabel(String date) {
    return 'Departure $date';
  }

  @override
  String get followProBadge => 'Pro';

  @override
  String followViewTripSemantics(String trip, String name) {
    return 'View $name\'s trip $trip';
  }

  @override
  String followPushSemanticsFor(String name) {
    return 'Push alerts for $name';
  }

  @override
  String get followPushOffTooltip => 'Turn off push alerts';

  @override
  String get followPushOnTooltip => 'Turn on push alerts';

  @override
  String get followSubscribeCaption =>
      'You\'ll be notified of each of their new trips.';

  @override
  String get followPushOnCaption =>
      'Push alerts on: every new trip notifies you.';

  @override
  String get followPushOffCaption =>
      'Without push alerts: their trips will only arrive in your notifications.';

  @override
  String get followUnsubscribeConfirmMessage =>
      'You won\'t be notified of their new trips anymore.';

  @override
  String get followPushToggleSemantics => 'Push alerts';

  @override
  String get followPushBadge => 'Push';

  @override
  String get followScreenTitle => 'Following';

  @override
  String get followMarkAllSeenTooltip => 'Mark all as seen';

  @override
  String get followEmptyTitle => 'Not following anyone yet';

  @override
  String get followEmptyDescription =>
      'Follow a traveler from their profile: you\'ll be notified as soon as they post a trip.';

  @override
  String get followSearchHint => 'Search for a traveler…';

  @override
  String followTravelersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Following $count travelers',
      one: 'Following $count traveler',
    );
    return '$_temp0';
  }

  @override
  String followNewSinceLastVisit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count posted since your last visit',
      one: '$count posted since your last visit',
    );
    return '$_temp0';
  }

  @override
  String get followUnsubscribeSwipeLabel => 'Unfollow';

  @override
  String followUnsubscribeConfirmTitle(String name) {
    return 'Stop following $name?';
  }

  @override
  String get followUnsubscribeFullMessage =>
      'You won\'t be notified of their new trips anymore. You can follow them again from their profile.';

  @override
  String followPushEnabledMessage(String name) {
    return 'Push alerts turned on for $name.';
  }

  @override
  String get followPushDisabledMessage =>
      'Push alerts turned off. Their new trips will still show up in your notifications.';

  @override
  String get followNoMatchMessage => 'No traveler matches this search.';

  @override
  String get proPastDueMessage =>
      'Your last payment didn\'t go through. Without payment, your Pro access will be suspended.';

  @override
  String get proPayAction => 'Pay';

  @override
  String get proSubscribeAction => 'Subscribe';

  @override
  String get proFreeAccessEndingSoon => 'Your free Pro access will end soon.';

  @override
  String get proFreeAccessEnded => 'Your free Pro access has ended.';

  @override
  String proFreeAccessEndsInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your free Pro access ends in $count days.',
      one: 'Your free Pro access ends in $count day.',
    );
    return '$_temp0';
  }

  @override
  String get proManageAction => 'Manage';

  @override
  String proSubscriptionEndsOn(String date) {
    return 'Your Pro subscription ends on $date.';
  }

  @override
  String get proStatusCancelScheduled => 'Cancellation scheduled';

  @override
  String get proStatusActive => 'Active';

  @override
  String get proStatusPastDue => 'Payment pending';

  @override
  String get proStatusLegacyGrace => 'Temporary free access';

  @override
  String get proStatusCanceled => 'Canceled';

  @override
  String get proStatusExpired => 'Expired';

  @override
  String get proStatusNone => 'No subscription';

  @override
  String get proStatusUnknown => 'Unknown status';

  @override
  String get proBillingMonthly => 'Monthly billing';

  @override
  String get proBillingYearly => 'Yearly billing';

  @override
  String get proFreeTemporaryAccess => 'Your Pro access is free and temporary.';

  @override
  String proCancellationScheduledOn(String date) {
    return 'Cancellation scheduled for $date.';
  }

  @override
  String proNextRenewalOn(String date) {
    return 'Next renewal on $date.';
  }

  @override
  String get proManageSubscriptionButton => 'Manage my subscription';

  @override
  String get proPortalOpenFailedMessage =>
      'Couldn\'t open the page. Try again, or go to the Yadony PRO site from your browser.';

  @override
  String get proLimitUnderstoodButton => 'Got it';

  @override
  String get proLimitUpgradeButton => 'Upgrade to Pro';

  @override
  String get proAccountScreenTitle => 'Pro account';

  @override
  String get proAccountLoadingMessage => 'Loading your account.';

  @override
  String get proPitchHeadline => 'Upgrade to a Pro account';

  @override
  String get proPitchDescription =>
      'A Pro account highlights your activity as a traveler and gives you access to benefits reserved for professionals.';

  @override
  String get proPitchIncludesLabel => 'What\'s included with a PRO account';

  @override
  String get proAdvantageBadge => 'Pro badge';

  @override
  String get proAdvantageUnlimitedVolume => 'Unlimited volume';

  @override
  String get proAdvantageMatchingPriority => 'Priority matching';

  @override
  String get proAdvantageDedicatedSupport => 'Dedicated support';

  @override
  String get proPitchPricingLabel => 'Pricing';

  @override
  String proPricePerMonth(String price) {
    return '$price per month';
  }

  @override
  String proPricePerYear(String price) {
    return '$price per year';
  }

  @override
  String proYearlySaving(String amount) {
    return 'That\'s $amount saved over the year.';
  }

  @override
  String get proPortalHint =>
      'You subscribe on the Yadony PRO site, in your browser.';

  @override
  String get proPortalButtonLabel => 'Subscribe on the Yadony PRO site';

  @override
  String get proManageGuidance =>
      'You manage and cancel your subscription on the Yadony PRO site, in your browser. You\'ll be asked to sign in there.';

  @override
  String proDowngradeBlockedMessage(String guidance) {
    return 'Your Pro subscription is still active. $guidance';
  }

  @override
  String get proAccessEndedMessage =>
      'Your Pro access is no longer active. You can subscribe again on the Yadony PRO site.';

  @override
  String get proNoSubscriptionMessage =>
      'You don\'t have a Pro subscription. You can subscribe on the Yadony PRO site.';

  @override
  String get proSubscriberScreenTitle => 'My Pro account';

  @override
  String get proLoadSubscriptionError =>
      'Unable to load your subscription status right now.';

  @override
  String get proSubscriptionNotLoadedYet =>
      'Your subscription status hasn\'t been loaded yet.';

  @override
  String get proDowngradeDialogTitle => 'Deactivate Pro account';

  @override
  String get proDowngradeDialogMessage =>
      'Your Pro badge and professional benefits will be removed from your profile.';

  @override
  String get proDowngradeConfirmButton => 'Deactivate';

  @override
  String get proDowngradeSuccessMessage => 'Pro account deactivated.';

  @override
  String get proDowngradeButton => 'Switch back to a standard account';

  @override
  String get addressesTitle => 'My addresses';

  @override
  String get addressesAddPickupTooltip => 'Add a drop-off address';

  @override
  String get addressesAddDeliveryTooltip => 'Add a delivery address';

  @override
  String get addressesTabPickup => '📦  Drop-off';

  @override
  String get addressesTabDelivery => '🗺️  Delivery';

  @override
  String get addressesEmptyPickupTitle => 'No drop-off address';

  @override
  String get addressesEmptyPickupDescription =>
      'Add the address where you want to receive parcels from senders.';

  @override
  String get addressesEmptyDeliveryTitle => 'No delivery address';

  @override
  String get addressesEmptyDeliveryDescription =>
      'Add the addresses where you usually drop off parcels.';

  @override
  String get addressesAddButtonLabel => 'Add an address';

  @override
  String get addressesSetDefaultLabel => 'Set as default';

  @override
  String get addressesDeleteTitle => 'Delete address';

  @override
  String addressesDeleteConfirmMessage(String label) {
    return 'Are you sure you want to delete \"$label\"? This action is irreversible.';
  }

  @override
  String get pickupAddressChipHome => 'Home';

  @override
  String get pickupAddressChipOffice => 'Office';

  @override
  String get pickupAddressChipWorkshop => 'Workshop';

  @override
  String get pickupAddressEditTitle => 'Edit address';

  @override
  String get pickupAddressCreateTitle => 'New drop-off address';

  @override
  String get pickupAddressSaveButton => 'Save address';

  @override
  String get pickupAddressUpdatedMessage => 'Address updated';

  @override
  String get pickupAddressAddedMessage => 'Address added';

  @override
  String get pickupAddressLabelSectionTitle => 'Label';

  @override
  String get pickupAddressNameFieldLabel => 'Address name';

  @override
  String get pickupAddressNameFieldHint => 'E.g. Home, Office…';

  @override
  String get pickupAddressAddressSectionTitle => 'Address';

  @override
  String get pickupAddressStreetFieldLabel => 'Search for an address';

  @override
  String get pickupAddressStreetFieldHint => 'E.g. 10 Downing Street, London';

  @override
  String get pickupAddressCountryFieldLabel => 'Country';

  @override
  String get pickupAddressCountryPickerTitle => 'Address country';

  @override
  String get pickupAddressPostalFieldLabel => 'Postal code';

  @override
  String get pickupAddressCityFieldLabel => 'City';

  @override
  String get pickupAddressFloorSectionTitle => 'Floor / Apartment';

  @override
  String get pickupAddressFloorFieldHint =>
      'Optional (e.g. Building B, 3rd floor)';

  @override
  String get pickupAddressInstructionsSectionTitle => 'Instructions';

  @override
  String get pickupAddressInstructionsHint =>
      'Optional: door code, opening hours…';

  @override
  String get pickupAddressDefaultSubtitle =>
      'Pre-filled for your next requests';

  @override
  String get deliveryAddressChipFamily => 'Family';

  @override
  String get deliveryAddressChipHome => 'Home';

  @override
  String get deliveryAddressChipShop => 'Shop';

  @override
  String get deliveryAddressEditTitle => 'Edit address';

  @override
  String get deliveryAddressCreateTitle => 'New delivery address';

  @override
  String get deliveryAddressSaveButton => 'Save address';

  @override
  String get deliveryAddressUpdatedMessage => 'Address updated';

  @override
  String get deliveryAddressAddedMessage => 'Address added';

  @override
  String get deliveryAddressLabelSectionTitle => 'Label';

  @override
  String get deliveryAddressNameFieldLabel => 'Address name';

  @override
  String get deliveryAddressNameFieldHint => 'E.g. Family Dakar, Depot…';

  @override
  String get deliveryAddressCountrySectionTitle => 'Country';

  @override
  String get deliveryAddressCountryPickerTitle => 'Destination country';

  @override
  String get deliveryAddressAddressSectionTitle => 'Address';

  @override
  String get deliveryAddressCityFieldLabel => 'City';

  @override
  String get deliveryAddressCityFieldHint => 'E.g. Dakar, Abidjan, Bamako…';

  @override
  String get deliveryAddressStreetFieldLabel => 'Search for an address';

  @override
  String get deliveryAddressStreetFieldHint =>
      'Street, area or place (e.g. Almadies, Dakar)';

  @override
  String get deliveryAddressInstructionsSectionTitle => 'Instructions';

  @override
  String get deliveryAddressInstructionsHint =>
      'Optional: call on arrival, red gate…';

  @override
  String get deliveryAddressDefaultSubtitle =>
      'Pre-filled for your next listings';

  @override
  String get countryNameGn => 'Guinea';

  @override
  String get countryNameMa => 'Morocco';

  @override
  String get countryNameBg => 'Bulgaria';

  @override
  String get countryNameCz => 'Czechia';

  @override
  String get countryNameDk => 'Denmark';

  @override
  String get countryNameHu => 'Hungary';

  @override
  String get countryNamePl => 'Poland';

  @override
  String get countryNameRo => 'Romania';

  @override
  String get countryNameSe => 'Sweden';

  @override
  String get recipientListTitle => 'My recipients';

  @override
  String get recipientEmptyTitle => 'No recipients saved';

  @override
  String get recipientEmptyDescription =>
      'Add your loved ones in Africa to send in 1 tap.';

  @override
  String get recipientNoResultsLabel => 'No results';

  @override
  String get recipientSearchNoResultsDescription =>
      'No recipient matches your search.';

  @override
  String get recipientSearchHint => 'Search for a recipient…';

  @override
  String get recipientClearSearchTooltip => 'Clear search';

  @override
  String get recipientSetDefaultLabel => 'Set as default';

  @override
  String get recipientDeleteTitle => 'Delete recipient';

  @override
  String recipientDeleteConfirmMessage(String name) {
    return 'Are you sure you want to delete \"$name\"? This action is irreversible.';
  }

  @override
  String get recipientEditTitle => 'Edit recipient';

  @override
  String get recipientCreateTitle => 'New recipient';

  @override
  String get recipientFullNameFieldLabel => 'First and last name';

  @override
  String get recipientFullNameFieldHelper => 'The traveler will see this name.';

  @override
  String get recipientPhoneFieldLabel => 'Phone (E.164)';

  @override
  String recipientPhoneInvalidFormat(String example) {
    return 'Invalid format ($example)';
  }

  @override
  String get recipientUpdatedMessage => 'Recipient updated';

  @override
  String get recipientAddedMessage => 'Recipient added';

  @override
  String get recipientDefaultToggleTitle => 'Default recipient';

  @override
  String get recipientDefaultToggleSubtitle =>
      'Preselected for your next shipments';

  @override
  String get recipientImportContactsAction => 'Choose from my contacts';

  @override
  String get recipientPickerTitle => '👤  Recipient';

  @override
  String get recipientPickerSectionHeader => 'My recipients';

  @override
  String get recipientPickerConfirmButton => 'Confirm this recipient';

  @override
  String get recipientSectionPickerButton => 'Choose a recipient';

  @override
  String get recipientSectionChangeButton => 'Change';

  @override
  String get recipientSectionSaveToggleTitle => 'Save this recipient';

  @override
  String get recipientSectionSaveToggleSubtitle =>
      'Will be added to \"My recipients\" for your next shipments';

  @override
  String get priceGridScreenTitle => 'My prices per item';

  @override
  String get priceGridCommissionNotice =>
      'Yadony adds its service fee to the price you enter. You receive your exact amount.';

  @override
  String priceGridYouReceive(String net) {
    return 'you receive $net';
  }

  @override
  String get priceGridEnterAmountMessage =>
      'Enter the amount you want to receive.';

  @override
  String priceGridSenderWillPayMessage(String paid, String fee) {
    return 'The sender will pay $paid, including $fee Yadony service fee.';
  }

  @override
  String get referralScreenTitle => 'Referral';

  @override
  String get referralStatSignedUp => 'Signed up';

  @override
  String referralVouchers(int count, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎁 You have $count $percent% vouchers on your next service fees',
      one: '🎁 You have a $percent% voucher on your next service fee',
    );
    return '$_temp0';
  }

  @override
  String referralVouchersUnknownPercent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '🎁 You have $count discount vouchers on your next service fees',
      one: '🎁 You have a discount voucher on your next service fee',
    );
    return '$_temp0';
  }

  @override
  String referralVoucherExpiresLabel(String date) {
    return 'Valid until $date';
  }

  @override
  String get referralHeroTitleDefault => 'Invite your friends and family';

  @override
  String get referralCodeCopiedMessage => 'Code copied!';

  @override
  String referralShareMessage(String code, String url) {
    return 'Join me on Yadony to send your parcels to Africa with verified travelers. My referral code: $code $url';
  }

  @override
  String get referralRedeemTitle => 'Enter a referral code';

  @override
  String get referralRedeemSubtitle =>
      'Were you invited by a friend? Enter their code so they get rewarded at your first delivery.';

  @override
  String get referralRedeemCodeFieldLabel => 'Referral code';

  @override
  String referralRedeemCodeHint(String example) {
    return 'E.g. $example';
  }

  @override
  String referralHeroRewardTitle(String amount, int percent) {
    return '$amount credit or $percent% off your next shipment';
  }

  @override
  String get referralHeroRewardBody =>
      'For every friend or relative who makes their first shipment with Yadony. You choose your reward.';

  @override
  String get referralLinkLabel => 'Your invitation link';

  @override
  String get referralCopyLinkSemantics => 'Copy invitation link';

  @override
  String get referralLinkCopiedMessage => 'Link copied';

  @override
  String get referralCodeInlineLabel => 'Code:';

  @override
  String get referralRewardAvailableTitle => 'Reward available';

  @override
  String referralRewardAvailableBody(String name) {
    return '$name made their first shipment';
  }

  @override
  String get referralRewardAvailableBodyAnonymous =>
      'One of your referrals made their first shipment';

  @override
  String get referralChooseRewardButton => 'Choose my reward';

  @override
  String get referralStatFirstDelivery => 'First shipment done';

  @override
  String get referralStatEarned => 'Earned';

  @override
  String get referralRefereesSectionTitle => 'Your referrals';

  @override
  String referralRefereeSignedUp(String date) {
    return 'Signed up on $date';
  }

  @override
  String get referralRefereeAnonymous => 'Referral';

  @override
  String referralWalletCredited(String amount) {
    return '$amount added to your balance';
  }

  @override
  String get referralRefereeCodeUsed => 'Code used';

  @override
  String get referralRefereeCodeExpired => 'Code expired';

  @override
  String get referralRefereeVoucherObtained => 'Service fee voucher received';

  @override
  String get referralCopyCodeAction => 'Copy the code';

  @override
  String get referralBadgeToChoose => 'To choose';

  @override
  String get referralBadgeObtained => 'Received';

  @override
  String get referralBadgeNoShipmentYet => 'No shipment yet';

  @override
  String get referralRefereesEmpty =>
      'Nobody has used your link yet. Share it to invite your friends and family.';

  @override
  String get referralRefereesError => 'Couldn\'t load your referrals.';

  @override
  String get referralRefereesLoadMore => 'Show more referrals';

  @override
  String get referralHowItWorksTitle => 'How it works';

  @override
  String get referralStepShareTitle => 'Share your link';

  @override
  String get referralStepShareBody =>
      'On WhatsApp or anywhere else. Your code fills in by itself at sign-up.';

  @override
  String get referralStepShipTitle => 'Your friend sends a parcel';

  @override
  String get referralStepShipBody =>
      'The reward unlocks when their first parcel is delivered.';

  @override
  String get referralStepChooseTitle => 'You choose';

  @override
  String referralStepChooseBody(String amount, int percent, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return '$amount on your Yadony balance, or a $percent% off code for your next shipment (valid for $_temp0).';
  }

  @override
  String get referralHaveCodeLink => 'Have a referral code? Enter it';

  @override
  String get referralChoiceTitle => 'Choose your reward';

  @override
  String referralChoiceSubtitle(String name) {
    return 'Thanks for inviting $name. This choice is final.';
  }

  @override
  String get referralChoiceSubtitleAnonymous =>
      'Thanks for your invitation. This choice is final.';

  @override
  String referralChoiceWalletTitle(String amount) {
    return '$amount on my balance';
  }

  @override
  String get referralChoiceWalletBody =>
      'Added right away. Usable to pay the Yadony service fee on your cash-paid requests.';

  @override
  String referralChoiceCodeTitle(int percent) {
    return '$percent% off my next shipment';
  }

  @override
  String referralChoiceCodeBody(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return 'A personal code to enter at checkout. Valid for $_temp0, single use.';
  }

  @override
  String referralPercentBadge(int percent) {
    return '-$percent%';
  }

  @override
  String get referralChoiceWalletNote =>
      'Your Yadony balance pays the Yadony service fee on cash-paid requests. It can\'t be withdrawn as cash.';

  @override
  String referralChoiceWalletCta(String amount) {
    return 'Get $amount';
  }

  @override
  String referralChoiceCodeCta(int percent) {
    return 'Get my $percent% off code';
  }

  @override
  String referralCodeReadyTitle(int percent) {
    return 'Your $percent% off code is ready';
  }

  @override
  String get referralCodeReadyBody =>
      'Enter it at checkout for your next shipment. It\'s reserved for your account.';

  @override
  String get referralCodeSingleUse => 'Single use';

  @override
  String get referralWalletCreditedBody =>
      'The amount shows in your Wallet. Use it to pay the Yadony service fee on your cash-paid requests.';

  @override
  String referralHeroFeeTitle(int percent, String amount) {
    return 'Up to $percent% off your fees or $amount balance credit';
  }

  @override
  String referralStepChooseFeeBody(String amount, int percent, int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return '$amount on your Yadony balance, or a code for up to $percent% off your fees (valid for $_temp0).';
  }

  @override
  String referralChoiceFeeCodeTitle(int percent) {
    return 'Up to $percent% off my fees';
  }

  @override
  String referralChoiceFeeCodeBody(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return 'To send a parcel. A personal code, valid for $_temp0, single use. A minimum fee applies.';
  }

  @override
  String get referralChoiceFeeWalletBody =>
      'For travelers: pays the fees on parcels paid in cash. Can\'t be withdrawn.';

  @override
  String get referralChoiceFeeCodeCta => 'Get my code';

  @override
  String referralCodeReadyFeeTitle(int percent) {
    return 'Your code is ready: up to $percent% off your fees';
  }

  @override
  String get referralCodeReadyFeeBody =>
      'Enter it when you pay for a parcel. It\'s reserved for your account. A minimum fee applies.';

  @override
  String get referralWelcomeTitle => 'Your friend gets a reward too';

  @override
  String referralWelcomeFeeOffer(int percent) {
    return 'Up to $percent% off the fees on their first shipment';
  }

  @override
  String referralWelcomePriceOffer(int percent) {
    return '$percent% off their first shipment';
  }

  @override
  String get referralWelcomeOfferBody =>
      'A personal code, as soon as your referral code is entered.';

  @override
  String get referralBadgeCapped => 'Limit reached';

  @override
  String referralRefereeCappedNote(int max) {
    return 'Limit of $max rewarded referrals reached';
  }

  @override
  String get referralRefereeCappedNoteNoMax =>
      'Maximum number of rewards reached';

  @override
  String get errorReportReasonNotApplicableTitle => 'Invalid reason';

  @override
  String get errorReportReasonNotApplicableMessage =>
      'This reason doesn\'t apply to this type of report.';

  @override
  String get errorReportCannotReportSelfTitle => 'Can\'t report yourself';

  @override
  String get errorReportCannotReportSelfMessage =>
      'You can\'t report yourself.';

  @override
  String get errorReportTooManyPhotosTitle => 'Too many screenshots';

  @override
  String get errorReportTooManyPhotosMessage =>
      'Maximum 5 screenshots per report.';

  @override
  String get errorReportPhotoNotOwnedTitle => 'Can\'t do this';

  @override
  String get errorReportPhotoNotOwnedMessage =>
      'One of the screenshots isn\'t yours.';

  @override
  String get dsDiscardTitle => 'Leave without saving?';

  @override
  String get dsDiscardMessage =>
      'The information you entered won\'t be kept. You\'ll have to start over.';

  @override
  String get dsDiscardConfirm => 'Leave';

  @override
  String get dsDiscardCancel => 'Keep editing';

  @override
  String get dsSearchHint => 'Search...';

  @override
  String get dsSelect => 'Select';

  @override
  String get dsConfirmSelection => 'Confirm selection';

  @override
  String get dsSignupProgress => 'Sign-up progress';

  @override
  String dsGaugeReachedSteps(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps of $total',
      one: '$count step of $total',
    );
    return '$_temp0';
  }

  @override
  String get dsBannerInfo => 'Info';

  @override
  String get dsBannerSuccess => 'Success';

  @override
  String get dsBannerWarning => 'Warning';

  @override
  String get dsBannerError => 'Error';

  @override
  String get dsBannerDismiss => 'Dismiss message';

  @override
  String get dsLoading => 'Loading...';

  @override
  String get dsHideKeyboard => 'Hide keyboard';

  @override
  String get dsMascotteJoyeux => 'Mascot waving hello';

  @override
  String get dsMascotteBienvenue => 'Mascot saying welcome';

  @override
  String get dsMascotteConfiant => 'Mascot ready to travel';

  @override
  String get dsMascotteSecurise => 'Smiling mascot tossing a verified coin';

  @override
  String get dsMascotteSucces => 'Mascot jumping for joy';

  @override
  String get dsMascotteEnCourse => 'Parcel in transit';

  @override
  String get dsMascotteAssis => 'Curious mascot with a magnifying glass';

  @override
  String get dsMascotteAucunResultat => 'Mascot shrugging, no results';

  @override
  String get dsMascotteAttente => 'Seated mascot waiting';

  @override
  String get dsMascotteErreur => 'Worried mascot, an error occurred';

  @override
  String get dsMascotteErreurLegere => 'Mascot flagging a minor issue';

  @override
  String get dsMascotteColisScanne => 'Mascot scanning a parcel';

  @override
  String get dsMascotteColisLivre => 'Mascot handing over a parcel';

  @override
  String get dsMascotteIdentite => 'Mascot showing its passport';

  @override
  String get dsUrgentImminent => '🔥 Imminent departure';

  @override
  String get dsUrgent => '🔥 Urgent';

  @override
  String get feedbackSheetTitle => 'A problem with this screen?';

  @override
  String get feedbackSheetSubtitle =>
      'Describe the bug. A screenshot is attached automatically, you can add more.';

  @override
  String get feedbackButtonTooltip => 'Report a problem';

  @override
  String get feedbackHint => 'E.g. the pickup code doesn\'t show…';

  @override
  String get feedbackAttachmentsLabel => 'Your screenshots (optional)';

  @override
  String get feedbackAddAttachment => 'Add a screenshot';

  @override
  String get feedbackRemoveAttachment => 'Remove screenshot';

  @override
  String get feedbackSuccessMessage =>
      'Thank you! Your report was sent successfully.';

  @override
  String get feedbackErrorMessage => 'Couldn\'t send. Try again.';

  @override
  String get feedbackSubmitButton => 'Send report';

  @override
  String get feedbackKindLabel => 'Type of feedback';

  @override
  String get feedbackKindBug => 'Bug';

  @override
  String get feedbackKindFeedback => 'Feedback';

  @override
  String get feedbackKindSuggestion => 'Suggestion';

  @override
  String get currencySelectorTitle => 'Choose a currency';

  @override
  String currencySelectorConfirm(String code) {
    return 'Confirm $code';
  }

  @override
  String get currencySelectorSubtitleCard => 'Card and cash';

  @override
  String get currencySelectorSubtitleMobileMoney => 'Mobile money and cash';

  @override
  String get currencySelectorSubtitleCashOnly => 'Cash only';

  @override
  String currencyCardAndCashAvailable(String currency) {
    return 'Card and cash available in $currency';
  }

  @override
  String get currencyCardAndCashDescription =>
      'The traveler can accept a card or cash payment in this currency.';

  @override
  String currencyMobileMoneyAndCashAvailable(String currency) {
    return 'Mobile money and cash available in $currency';
  }

  @override
  String get currencyMobileMoneyAndCashDescription =>
      'The traveler can accept mobile money or cash in this currency. Mobile money requires the traveler to have activated a payout account in this currency. Card payment isn\'t offered in CFA francs.';

  @override
  String currencyCashOnlyAvailable(String currency) {
    return 'Cash only in $currency';
  }

  @override
  String get currencyCashOnlyDescription =>
      'Card payment isn\'t offered yet: the traveler hasn\'t activated Yadony payments. Only cash payment will be possible.';

  @override
  String currencyCashOnlyUnsupportedDescription(String currency) {
    return 'Card payment isn\'t offered in $currency. Only cash payment will be possible.';
  }

  @override
  String currencyCashOnlyWithDescription(String currency, String description) {
    return 'Cash only in $currency. $description';
  }

  @override
  String currencyApprox(String amount) {
    return 'about $amount';
  }

  @override
  String get dialNoNumber => 'No number available for this contact';

  @override
  String dialNoPhoneApp(String phone) {
    return 'No phone app. Number: $phone';
  }

  @override
  String get addressDefaultLabel => 'Default address';

  @override
  String get addressLocatedStatus => 'Address located';

  @override
  String get addressNotLocatedStatus =>
      'Address not located, you can type it in manually';

  @override
  String get dsEmojiTakeoff => 'Takeoff';

  @override
  String get dsEmojiLanding => 'Landing';

  @override
  String get dsEmojiParcel => 'Parcel';

  @override
  String get appUpdatePromptTitle => 'An update is available';

  @override
  String get appUpdatePromptMessage =>
      'This version of Yadony brings more stability and new features. Update to enjoy them.';

  @override
  String get appUpdatePromptUpdate => 'Update';

  @override
  String get appUpdatePromptLater => 'Later';

  @override
  String get appUpdateTitle => 'An update is required';

  @override
  String get appUpdateMessage =>
      'This version of the app is no longer supported. Update it to keep using Yadony.';

  @override
  String get appUpdateButton => 'Update now';

  @override
  String get connectivityRestored => 'Connection restored';

  @override
  String get connectivityOffline => 'No internet connection';

  @override
  String get connectivityWeak => 'Unstable connection';

  @override
  String get suiviTitle => 'Tracking';

  @override
  String get suiviModeTabsLabel => 'What do you want to do?';

  @override
  String get suiviModeValidate => 'Validate a step';

  @override
  String get suiviModeTrack => 'Track a parcel';

  @override
  String get suiviValidateCameraHint =>
      'Scan the QR code of a parcel on your trip.\nThe next step is picked for you.';

  @override
  String get suiviTrackCameraHint =>
      'Scan a QR code to see where the parcel is.\nNothing is validated in this mode.';

  @override
  String get suiviCameraPaused => 'Camera paused';

  @override
  String get suiviResumeScan => 'Scan';

  @override
  String suiviTripSummary(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
      zero: 'no parcels',
    );
    return '$date · $_temp0';
  }

  @override
  String get suiviChangeTrip => 'Change';

  @override
  String suiviRouteSemantics(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String get suiviChangeTripSemantics => 'Change trip';

  @override
  String get suiviOnlyTrip => 'This is your only current or upcoming trip.';

  @override
  String get suiviTripsInProgress => 'In progress';

  @override
  String get suiviTripsUpcoming => 'Upcoming';

  @override
  String suiviToValidateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to validate',
      one: '1 to validate',
    );
    return '$_temp0';
  }

  @override
  String get suiviParcelsTitle => 'Parcels on this trip';

  @override
  String suiviValidateStep(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Validate collection',
      'TRANSIT': 'Validate transit',
      'other': 'Validate arrival',
    });
    return '$_temp0';
  }

  @override
  String get suiviAllValidated => 'All done';

  @override
  String suiviLastStepAt(String step, String date, String time) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Parcel collected on $date at $time',
      'TRANSIT': 'Transit on $date at $time',
      'other': 'Arrival on $date at $time',
    });
    return '$_temp0';
  }

  @override
  String get suiviNotHandedOver => 'Not handed over yet';

  @override
  String get suiviEnterNumber => 'QR unreadable? Enter the number';

  @override
  String get suiviRecentScans => 'Recent scans';

  @override
  String suiviRecentScanStepByQr(String step) {
    return '$step · QR';
  }

  @override
  String suiviRecentScanStepByNumber(String step) {
    return '$step · number';
  }

  @override
  String get suiviHelpTooltip => 'How does it work?';

  @override
  String suiviPendingScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count scans waiting. They will be sent as soon as you\'re back online.',
      one: '1 scan waiting. It will be sent as soon as you\'re back online.',
    );
    return '$_temp0';
  }

  @override
  String suiviPendingScansAwaitingDecision(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count handovers are waiting for the Yadony team\'s decision.',
      one: '1 handover is waiting for the Yadony team\'s decision.',
    );
    return '$_temp0';
  }

  @override
  String suiviBlockedScans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps not sent · View',
      one: '1 step not sent · View',
    );
    return '$_temp0';
  }

  @override
  String get suiviBatchAlreadyQueued =>
      'Already waiting to be sent. Nothing to redo.';

  @override
  String get suiviOtherTripTitle => 'This parcel isn\'t on this trip';

  @override
  String suiviOtherTripBody(String parcel, String date) {
    return 'The parcel for $parcel travels on your $date trip:';
  }

  @override
  String get suiviSwitchToTrip => 'Switch to this trip';

  @override
  String get suiviScanAnother => 'Scan another parcel';

  @override
  String get suiviUnknownParcelTitle => 'This parcel isn\'t on your trips';

  @override
  String get suiviUnknownParcelBody =>
      'Another traveler\'s parcel: you can\'t validate its steps, you can only track its journey.';

  @override
  String get suiviFollowParcel => 'Track this parcel';

  @override
  String suiviAllStepsDone(String parcel) {
    return 'All steps for $parcel are already validated.';
  }

  @override
  String suiviShoppingReceptionOnly(String parcel) {
    return 'Online purchase: $parcel is confirmed on receipt, from its parcel page.';
  }

  @override
  String get suiviShoppingNotReceived => 'Online order not received yet';

  @override
  String get suiviShoppingOnReceipt => 'Confirmed on receipt';

  @override
  String get suiviNothingToValidateTitle => 'Nothing to validate yet';

  @override
  String get suiviNothingToValidateBody =>
      'Your parcels will show up here as soon as a sender hands one over to you.';

  @override
  String get suiviTrackSubmit => 'Track';

  @override
  String get suiviScanQr => 'Scan a QR code';

  @override
  String get suiviMyShipments => 'My shipments';

  @override
  String get suiviNoShipments => 'No shipments in progress.';

  @override
  String get suiviShipmentsError => 'Couldn\'t load your shipments.';

  @override
  String suiviShipmentStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'HANDED_OVER': 'Handed over',
      'IN_TRANSIT': 'On the way',
      'ARRIVED': 'Arrived',
      'other': 'To hand over',
    });
    return '$_temp0';
  }

  @override
  String get qrCameraUnavailable =>
      'Camera unavailable. Allow camera access in your phone settings.';

  @override
  String suiviPositionSaved(String label) {
    return 'Location saved · $label';
  }

  @override
  String suiviPhotoTitle(String parcel) {
    return 'Photo of $parcel\'s parcel';
  }

  @override
  String suiviPhotoRequiredFor(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Required to validate the collection',
      'TRANSIT': 'Required to validate the transit',
      'other': 'Required to validate the arrival',
    });
    return '$_temp0';
  }

  @override
  String get suiviNumberRecapTitle => 'Validate with the number';

  @override
  String suiviPhotoAndValidate(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Photo and validate the collection',
      'TRANSIT': 'Photo and validate the transit',
      'other': 'Photo and validate the arrival',
    });
    return '$_temp0';
  }

  @override
  String negotiationLinkedTripParcelWeight(String weight) {
    return 'Parcel: $weight';
  }

  @override
  String suiviParcelOf(String parcel) {
    return '$parcel\'s parcel';
  }

  @override
  String get suiviRecapTrip => 'Trip';

  @override
  String get suiviRecapDone => 'Already validated';

  @override
  String get suiviRecapNothingDone => 'No step yet';

  @override
  String get suiviRecapToValidate => 'To validate';

  @override
  String get suiviNumberPhotoNotice =>
      'Without a QR code, a photo of the parcel is required. Your location is saved with the step.';

  @override
  String get suiviForceStep => 'Force a step';

  @override
  String get suiviStepModeHelp =>
      'Each scan validates the parcel\'s next step. Only force a step to catch up on a missed one.';

  @override
  String get suiviStepModeLabel => 'Step: ';

  @override
  String get suiviStepModeAuto => 'automatic';

  @override
  String get suiviNumberHint => 'Parcel number, DON-…';

  @override
  String get suiviNumberSubmit => 'Validate';

  @override
  String get suiviNumberNotFound => 'Number not found. Check it and try again.';

  @override
  String get trackingNotLinkedTitle =>
      'This parcel isn\'t linked to your account';

  @override
  String get trackingNotLinkedBody =>
      'Only the sender and the traveler can track it here. Ask the sender for the tracking link.';

  @override
  String suiviStepValidatedToast(String step, String parcel) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': '$parcel: collection validated',
      'other': '$parcel: transit validated',
    });
    return '$_temp0';
  }

  @override
  String suiviToastSendingIn(String photo, int seconds) {
    String _temp0 = intl.Intl.selectLogic(photo, {
      'yes': 'Photo taken · sending in $seconds s',
      'other': 'Sending in $seconds s',
    });
    return '$_temp0';
  }

  @override
  String get suiviUndo => 'Undo';

  @override
  String suiviStepAlreadyPending(String parcel) {
    return '$parcel\'s validation goes out in a few seconds.';
  }

  @override
  String suiviValidationQueued(String step, String parcel) {
    return '$step of $parcel waiting to be sent. It goes out as soon as you\'re back online.';
  }

  @override
  String suiviValidationFailed(String step, String parcel) {
    return '$step of $parcel not validated';
  }

  @override
  String get trackingStepOptional => 'Optional';

  @override
  String get suiviStepModeBackToAuto => 'Automatic';

  @override
  String suiviStepModeForced(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'collection',
      'TRANSIT': 'transit, optional',
      'other': 'arrival',
    });
    return '$_temp0';
  }

  @override
  String suiviStepModeForcedHelp(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'its collection validated, with a photo',
      'TRANSIT': 'its transit validated',
      'other':
          'its arrival validated, with the photo then the recipient\'s code',
    });
    return 'The next parcel scanned or entered gets $_temp0, then the step goes back to automatic.';
  }

  @override
  String suiviForcedCameraHint(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': 'Forced departure: scan the parcel to validate.',
      'TRANSIT': 'Optional transit: scan the parcel to validate.',
      'other': 'Forced arrival: scan the parcel to hand over.',
    });
    return '$_temp0\nThe step then goes back to automatic.';
  }

  @override
  String suiviStepNeedsDepart(String parcel) {
    return 'Validate $parcel\'s collection first.';
  }

  @override
  String suiviStepAlreadyDone(String step, String parcel) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'DEPART': '$parcel\'s collection is already validated.',
      'other': '$parcel\'s transit is already validated.',
    });
    return '$_temp0';
  }

  @override
  String suiviTransitTripArrived(String parcel) {
    return 'Trip already marked as arrived: the transit step for $parcel is no longer possible. Only the hand-over to the recipient remains.';
  }

  @override
  String get suiviForceTransitTripArrived => 'Trip already marked as arrived';

  @override
  String get trackingReadOnlyLabel => 'Read-only tracking';

  @override
  String get trackingHeadlineAwaitingHandover =>
      'Waiting to be handed to the traveler';

  @override
  String trackingHeadlineOnTheWayTo(String city) {
    return 'On the way to $city';
  }

  @override
  String get trackingStepArrivedAtDestination => 'Arrived at destination';

  @override
  String trackingHeadlineArrivedIn(String city) {
    return 'Arrived in $city';
  }

  @override
  String travelerArrivalPromptTitle(String city) {
    return 'Have you arrived in $city?';
  }

  @override
  String get travelerArrivalPromptTitleGeneric =>
      'Have you arrived at your destination?';

  @override
  String get travelerArrivalPromptMessage =>
      'The sender will be told you have arrived and can get the pickup code ready with the recipient.';

  @override
  String get travelerArrivalPromptConfirm => 'Yes, I\'ve arrived';

  @override
  String get travelerArrivalPromptSkip => 'Not yet, hand over the parcel';

  @override
  String get trackingHeadlineOnTheWay => 'On the way';

  @override
  String get trackingHeadlineDelivered => 'Parcel handed to the recipient';

  @override
  String get trackingStepHandedToTraveler => 'Handed to the traveler';

  @override
  String get trackingStepHandedToRecipient => 'Handed to the recipient';

  @override
  String get trackingStepHandoverToTraveler => 'Handover to the traveler';

  @override
  String get trackingStepHandoverToRecipient => 'Handover to the recipient';

  @override
  String get trackingPhotoPurged => 'Photo deleted after delivery';

  @override
  String get trackingStepPhotoLabel => 'Step photo';

  @override
  String get negotiationCommissionTravelDatePassed =>
      'The travel date has passed: the service fee can no longer be paid.';

  @override
  String get errorHandoverDeadlinePassedTitle => 'Parcel drop-off closed';

  @override
  String get errorHandoverDeadlinePassedMessage =>
      'The drop-off deadline for this trip has passed. The request can no longer be accepted, paid or renegotiated.';

  @override
  String get bidDetailSectionRequest => 'Request';

  @override
  String get bidDetailReferenceLabel => 'Reference';

  @override
  String get bidDetailSentAtLabel => 'Sent on';

  @override
  String get bidDetailUpdatedAtLabel => 'Last update';

  @override
  String get bidDetailPaymentMethodLabel => 'Payment';

  @override
  String bidDetailPaymentMethodValue(String method) {
    String _temp0 = intl.Intl.selectLogic(method, {
      'stripe': 'Bank card',
      'cash': 'Cash at drop-off',
      'wave': 'Wave',
      'orangeMoney': 'Orange Money',
      'mobileMoney': 'Mobile money',
      'other': '-',
    });
    return '$_temp0';
  }

  @override
  String get bidDetailPromoCodeLabel => 'Promo code';

  @override
  String get bidDetailRouteLabel => 'Route';

  @override
  String get bidDetailArrivalTimeLabel => 'Arrival time';

  @override
  String get bidDetailPickupInstructionsLabel => 'Pickup on arrival';

  @override
  String negotiationMakeOfferStepProgress(int step, String name) {
    return 'Step $step of 3 · $name';
  }

  @override
  String get negotiationMakeOfferStepTrip => 'Trip';

  @override
  String get negotiationMakeOfferStepPrice => 'Price';

  @override
  String get negotiationMakeOfferStepRecap => 'Summary and message';

  @override
  String get negotiationMakeOfferEnterValidPrice => 'Enter a valid price';

  @override
  String get negotiationMakeOfferEnterValidCapacity => 'Enter a valid capacity';

  @override
  String get negotiationMakeOfferPickDateToContinue =>
      'Pick your travel date to continue';

  @override
  String get negotiationMakeOfferRecapDeparture => 'Departure';

  @override
  String get negotiationMakeOfferRecapCapacity => 'Capacity';

  @override
  String get negotiationMakeOfferRecapPrice => 'Price';

  @override
  String get negotiationMakeOfferRecapFirm => 'firm';

  @override
  String get negotiationMakeOfferGaugeBelow => 'Below the market price';

  @override
  String get negotiationMakeOfferGaugeWithin => 'Within the market price';

  @override
  String get negotiationMakeOfferGaugeAbove => 'Above the market price';

  @override
  String get negotiationMakeOfferPriceDecrease => 'Lower the price';

  @override
  String get negotiationMakeOfferPriceIncrease => 'Raise the price';

  @override
  String get negotiationMakeOfferCapacityDecrease => 'Fewer kilos';

  @override
  String get negotiationMakeOfferCapacityIncrease => 'More kilos';

  @override
  String get negotiationMakeOfferSelectTripHint => 'Pick a trip to continue';

  @override
  String get errorPaymentMethodNoneAvailableTitle => 'No common payment method';

  @override
  String get errorPaymentMethodNoneAvailableMessage =>
      'The sender accepts several payment methods, but none is ready on your account: set up card payouts, or top up your wallet to cover the cash service fee.';

  @override
  String get errorCashFundsRequiredTitle => 'Wallet too low for cash';

  @override
  String get errorCashFundsRequiredMessage =>
      'To accept a cash payment, your wallet must cover the service fee. Top it up, then try again.';

  @override
  String suiviQrRecognized(String parcel) {
    return 'QR recognized: $parcel';
  }

  @override
  String get qrForeignCodeNotice => 'This QR isn\'t a Yadony parcel code';

  @override
  String bidDetailTravelerRequestTitle(String name) {
    return '$name wants you to carry their parcel';
  }

  @override
  String get bidDetailTravelerAwaitingPaymentAcceptedTitle =>
      'You accepted, payment in progress';

  @override
  String get bidDetailTravelerAwaitingPaymentTitle =>
      'Waiting for the sender\'s payment';

  @override
  String get bidDetailTravelerAwaitingPaymentMobileMoneySubtitle =>
      'The sender still has to pay by mobile money. Nothing to do on your side: the request becomes “Accepted” once the payment is received. Without payment by the drop-off deadline, it is cancelled.';

  @override
  String get bidDetailTravelerAwaitingPaymentSubtitle =>
      'The sender hasn\'t completed their payment yet. Nothing to do for now, you\'ll be notified when action is needed.';

  @override
  String get ticketStatusPendingTravelerLabel => 'To decide';

  @override
  String get bidDetailContactSenderAfterAcceptanceHint =>
      'You\'ll be able to contact the sender once the request is accepted.';

  @override
  String get bidDetailContactSenderAfterPaymentHint =>
      'You\'ll be able to contact the sender once their payment is confirmed.';

  @override
  String get bidDetailContactTravelerAfterAcceptanceHint =>
      'You\'ll be able to contact the traveler once the request is accepted.';

  @override
  String get bidDetailContactTravelerAfterPaymentHint =>
      'You\'ll be able to contact the traveler once your payment is confirmed.';

  @override
  String get tripPublishOtherContentPrecisionLabel =>
      'Specify what you accept under “Other”';

  @override
  String get tripPublishOtherContentPrecisionHint =>
      'E.g. car parts, small appliances';

  @override
  String get tripPublishOtherContentPrecisionRequired =>
      'You ticked “Other”: specify what you accept before publishing.';

  @override
  String get profilePublicVerificationsSectionLabel => 'Verifications';

  @override
  String get profilePublicVerificationPhone => 'Phone number';

  @override
  String get profilePublicVerificationEmail => 'Email address';

  @override
  String get profilePublicVerificationIdentity => 'ID document';

  @override
  String get profilePublicVerifiedValue => 'Verified';

  @override
  String get profilePublicNotVerifiedValue => 'Not verified';

  @override
  String profilePublicResidesIn(String country) {
    return 'Lives in $country';
  }

  @override
  String get privacyShowResidenceCountryLabel => 'Show my country of residence';

  @override
  String get privacyShowResidenceCountrySubtitle =>
      'Visible on your public profile. Change your country in Preferences.';

  @override
  String get tripPublishArrivalDayLabel => 'Arrival day';

  @override
  String tripPublishArrivalDayOption(int offset) {
    String _temp0 = intl.Intl.pluralLogic(
      offset,
      locale: localeName,
      other: 'In $offset days',
      one: 'Next day',
      zero: 'Same day',
    );
    return '$_temp0';
  }

  @override
  String tripArrivalOnDateAtTime(String date, String time) {
    return 'Arrives on $date at $time';
  }

  @override
  String tripArrivalDayOffsetSuffix(String time, int days) {
    return '$time (+${days}d)';
  }

  @override
  String get tripRescheduleTile => 'Reschedule';

  @override
  String get tripRescheduleTitle => 'Reschedule the trip';

  @override
  String get tripRescheduleSubtitle =>
      'Flight canceled or trip postponed: pick the new date.';

  @override
  String get tripRescheduleReasonLabel => 'Reason';

  @override
  String get tripRescheduleReasonFlightCancelled => 'Flight canceled';

  @override
  String get tripRescheduleReasonPostponed => 'Trip postponed';

  @override
  String get tripRescheduleReasonOther => 'Other reason';

  @override
  String get tripRescheduleNoteHint =>
      'E.g. flight canceled, new flight confirmed the next day';

  @override
  String get tripRescheduleSameDateHint =>
      'Pick a different date or time from the current one.';

  @override
  String get tripRescheduleConsequences =>
      'Senders whose parcel is accepted can keep it or cancel at no cost, and each cancellation counts against your reliability. A trip can be rescheduled twice at most.';

  @override
  String get tripRescheduleSubmit => 'Reschedule trip';

  @override
  String tripRescheduledSnackbar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trip rescheduled. $count senders will confirm their parcels.',
      one: 'Trip rescheduled. 1 sender will confirm their parcel.',
      zero: 'Trip rescheduled. Senders have been notified.',
    );
    return '$_temp0';
  }

  @override
  String get bidRescheduleTitle => 'Trip rescheduled';

  @override
  String bidRescheduleBody(String previous, String next, String reason) {
    return 'The traveler moved their trip from $previous to $next ($reason).';
  }

  @override
  String bidRescheduleNote(String note) {
    return 'Message from the traveler: $note';
  }

  @override
  String bidRescheduleDecisionHint(String deadline) {
    return 'Reply before $deadline. Without a reply, your parcel stays on the trip.';
  }

  @override
  String bidRescheduleTravelerHint(String deadline) {
    return 'The sender has until $deadline to keep or withdraw their parcel.';
  }

  @override
  String get bidRescheduleKeep => 'Keep my parcel';

  @override
  String get bidRescheduleWithdraw => 'Cancel at no cost';

  @override
  String get bidRescheduleWithdrawConfirmTitle => 'Cancel your shipment?';

  @override
  String get bidRescheduleWithdrawConfirmMessage =>
      'You get a full refund and we suggest other trips.';

  @override
  String get bidRescheduleWithdrawConfirmReturnMessage =>
      'You get a full refund. The traveler returns the parcel against your return code.';

  @override
  String get bidRescheduleKeptSnackbar =>
      'Got it: your parcel leaves on the new date.';

  @override
  String get bidRescheduleWithdrawnSnackbar =>
      'Shipment canceled. Your refund is on its way.';

  @override
  String get errorRescheduleLimitReachedTitle => 'Cannot reschedule';

  @override
  String get errorRescheduleLimitReachedMessage =>
      'This trip has already been rescheduled twice. Cancel it and post a new trip.';

  @override
  String get errorRescheduleInTransitTitle => 'Parcel already on its way';

  @override
  String get errorRescheduleInTransitMessage =>
      'A parcel is already on its way: the trip can no longer be rescheduled.';

  @override
  String get errorRescheduleInvalidStatusTitle => 'Cannot reschedule';

  @override
  String get errorRescheduleInvalidStatusMessage =>
      'Only a published trip that has not ended can be rescheduled.';

  @override
  String get errorRescheduleSameDateTitle => 'Same schedule';

  @override
  String get errorRescheduleSameDateMessage =>
      'Pick a departure date or time different from the current one.';

  @override
  String get errorHandoverDeadlinePastTitle => 'Handover date has passed';

  @override
  String get errorHandoverDeadlinePastMessage =>
      'The handover deadline must be in the future.';

  @override
  String get errorNoReschedulePendingTitle => 'Nothing to confirm';

  @override
  String get errorNoReschedulePendingMessage =>
      'No trip change is waiting for your reply.';

  @override
  String get errorRescheduleDecisionClosedTitle => 'Deadline passed';

  @override
  String get errorRescheduleDecisionClosedMessage =>
      'The time to reply has passed: your parcel stays on the trip.';

  @override
  String get tripRescheduleCurrentLabel => 'Currently';

  @override
  String get tripRescheduleSectionDeparture => 'New departure';

  @override
  String get tripRescheduleSectionArrival => 'Arrival';

  @override
  String get tripRescheduleSectionHandover => 'Parcel handover';

  @override
  String get tripRescheduleSectionMessage => 'Message to senders';

  @override
  String get tripRescheduleDateShort => 'Date';

  @override
  String get tripRescheduleTimeShort => 'Time';

  @override
  String get tripRescheduleHandoverShort => 'No later than';

  @override
  String get tripRescheduleChoose => 'Choose';

  @override
  String get tripRescheduleOptional => 'Optional';

  @override
  String get tripRescheduleHandoverHint =>
      'Senders hand you their parcel by this day at the latest. It follows the new departure date.';

  @override
  String tripRescheduleRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reschedules left for this trip.',
      one: 'Last reschedule allowed for this trip.',
    );
    return '$_temp0';
  }

  @override
  String get tripRescheduleParcelOnTheWayMessage =>
      'A parcel is already on its way, arrived or delivered: this trip can no longer be rescheduled.';

  @override
  String get tripRescheduleLimitReachedMessage =>
      'Already rescheduled twice: cancel and post a new trip';

  @override
  String get profilePublicLastSeenToday => 'Active today';

  @override
  String get profilePublicLastSeenYesterday => 'Active yesterday';

  @override
  String profilePublicLastSeenDaysAgo(int days) {
    return 'Active $days days ago';
  }

  @override
  String get profilePublicLastSeenLongAgo => 'Active over a month ago';

  @override
  String get profilePublicStatResponseLabel => 'Reply time';

  @override
  String get profilePublicResponseUnderHour => '< 1 hr';

  @override
  String profilePublicResponseHours(int hours) {
    return '$hours hr';
  }

  @override
  String profilePublicResponseDays(int days) {
    return '$days d';
  }

  @override
  String get privacyShowLastSeenLabel => 'Show when I was last active';

  @override
  String get privacyShowLastSeenSubtitle =>
      'People you chat with can see when you are online and how long ago you left. Your public profile only shows the day.';

  @override
  String receptionsPromptTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels are waiting for you',
      one: 'A parcel is waiting for you',
    );
    return '$_temp0';
  }

  @override
  String receptionsPromptFromSender(String name) {
    return '$name is sending you a parcel';
  }

  @override
  String get receptionsPromptSubtitle => 'Confirm that it\'s for you.';

  @override
  String get receptionsSectionTitle => 'Parcels coming to you';

  @override
  String receptionsRowFrom(String name) {
    return 'From $name';
  }

  @override
  String get receptionsPendingChip => 'To confirm';

  @override
  String receptionsRowStep(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'ACCEPTED': 'Pickup soon',
      'HANDED_OVER': 'On the way',
      'IN_TRANSIT': 'On the way',
      'ARRIVED': 'Arrived',
      'COMPLETED': 'Delivered',
      'other': 'In progress',
    });
    return '$_temp0';
  }

  @override
  String get receptionDetailTitle => 'Incoming parcel';

  @override
  String receptionPendingHeadline(String name) {
    return '$name is sending you a parcel';
  }

  @override
  String get receptionPendingHeadlineAnonymous =>
      'A parcel is on its way to you';

  @override
  String receptionDepartureOn(String date) {
    return 'Departs on $date';
  }

  @override
  String receptionRecipientName(String name) {
    return 'Recipient entered: $name';
  }

  @override
  String get receptionPendingQuestion => 'Is this parcel for you?';

  @override
  String get receptionPendingExplanation =>
      'Confirm to follow the parcel in Yadony and get your pickup code. The sender will be notified.';

  @override
  String get receptionConfirmButton => 'Yes, it\'s for me';

  @override
  String get receptionDeclineButton => 'It\'s not for me';

  @override
  String get receptionDeclineDialogTitle => 'Not your parcel?';

  @override
  String get receptionDeclinedSnackbar =>
      'Got it, this parcel has been removed from your list.';

  @override
  String get receptionWithdrawButton => 'Withdraw from this parcel';

  @override
  String get receptionWithdrawDialogTitle => 'Withdraw from this parcel?';

  @override
  String get receptionWithdrawConfirm => 'Withdraw';

  @override
  String get receptionWithdrawnSnackbar =>
      'Done, the sender and the traveler have been notified.';

  @override
  String get receptionConfirmedSnackbar =>
      'Done, you are now following this parcel.';

  @override
  String receptionStepHeadline(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'ACCEPTED': 'The traveler will pick up the parcel',
      'HANDED_OVER': 'On the way',
      'IN_TRANSIT': 'On the way',
      'ARRIVED': 'Arrived at destination',
      'COMPLETED': 'Delivered',
      'other': 'In progress',
    });
    return '$_temp0';
  }

  @override
  String receptionStepArrivedIn(String city) {
    return 'Arrived in $city';
  }

  @override
  String get receptionDetailsTitle => 'Details';

  @override
  String get receptionTimelineHandedOver => 'Parcel handed to the traveler';

  @override
  String get receptionTimelineInTransit => 'Traveling';

  @override
  String get receptionTimelineArrived => 'Arrived at destination';

  @override
  String get receptionTimelineDelivered => 'Delivered to the recipient';

  @override
  String get receptionStepDoneSemantics => 'done';

  @override
  String get receptionStepCurrentSemantics => 'in progress';

  @override
  String get receptionStepTodoSemantics => 'upcoming';

  @override
  String get receptionSeeTravelerProfile => 'View profile';

  @override
  String receptionViewTravelerProfile(String name) {
    return 'View $name\'s profile';
  }

  @override
  String get receptionTravelerLabel => 'Traveler';

  @override
  String get receptionDepartureLabel => 'Departure';

  @override
  String get receptionArrivalLabel => 'Arrival';

  @override
  String get receptionTrackingNumberLabel => 'Tracking number';

  @override
  String get receptionWeightLabel => 'Weight';

  @override
  String get receptionInstructionsTitle => 'Pickup instructions';

  @override
  String get receptionDetailCodeTitle => 'Your pickup code';

  @override
  String receptionCodeSemantics(String code) {
    return 'Pickup code: $code';
  }

  @override
  String get receptionCodeExplanation =>
      'Secret code: give it to the traveler only when you receive the parcel, not before.';

  @override
  String get receptionCodePending =>
      'Your pickup code will appear here as soon as the traveler has the parcel.';

  @override
  String receptionCashDueTitle(String amount) {
    return '$amount to hand over in cash';
  }

  @override
  String get receptionCashDueBody =>
      'Check the parcel, hand the money to the traveler, then give your code.';

  @override
  String get receptionViewTracking => 'View tracking';

  @override
  String get receptionNotFoundTitle => 'This parcel is no longer available';

  @override
  String get receptionNotFoundDescription =>
      'It may have been cancelled or removed from your list.';

  @override
  String get receptionNotFoundAction => 'Back to tracking';

  @override
  String get receptionErrorTitle => 'Couldn\'t load this parcel';

  @override
  String get receptionErrorDescription =>
      'Check your connection and try again.';

  @override
  String recipientAppConfirmed(String name) {
    return '$name is following the parcel in Yadony';
  }

  @override
  String get recipientAppDeclined => 'This recipient declined the parcel.';

  @override
  String get recipientAppConfirmedAnonymous =>
      'The recipient is following the parcel in Yadony';

  @override
  String get recipientChangeTitle => 'Change recipient';

  @override
  String get recipientChangeOptionSubtitle => 'Name or number, until delivery';

  @override
  String get recipientChangePickFromBook => 'Pick from my address book';

  @override
  String get recipientChangePhoneWarning =>
      'The pickup code and tracking link will be renewed. The previous recipient will lose access to them.';

  @override
  String get recipientChangeSuccess =>
      'Recipient changed. Send them the new tracking link.';

  @override
  String get recipientChangeNameUpdated => 'Recipient name updated.';

  @override
  String get recipientChangeConflict =>
      'The parcel has already been delivered, the recipient can no longer be changed.';

  @override
  String get recipientChangeEditTooltip => 'Edit recipient';

  @override
  String get travelerContactWhatsApp => 'WhatsApp';

  @override
  String get travelerContactSms => 'SMS';

  @override
  String get travelerContactCall => 'Call';

  @override
  String get travelerContactCardTitle => 'Contact the recipient';

  @override
  String get travelerContactAvailableAfterPickup =>
      'The recipient\'s contact details will be available once you\'ve picked up the parcel.';

  @override
  String get travelerContactMessageCopied =>
      'Message copied. Paste it into your messaging app.';

  @override
  String travelerContactIntro(String traveler) {
    return 'I\'m $traveler, your Yadony traveler.';
  }

  @override
  String get travelerContactIntroAnonymous => 'I\'m your Yadony traveler.';

  @override
  String travelerContactParcelFrom(String sender) {
    return 'Your parcel sent by $sender';
  }

  @override
  String get travelerContactParcel => 'Your parcel';

  @override
  String travelerContactArrived(String parcel, String city) {
    return '$parcel has arrived in $city.';
  }

  @override
  String travelerContactOnTheWay(String parcel, String city) {
    return '$parcel is on its way to $city. I\'ll get back to you when I arrive.';
  }

  @override
  String travelerContactPickup(String instructions) {
    return 'Pickup: $instructions.';
  }

  @override
  String get travelerContactCodeReminder =>
      'Remember your 6-digit pickup code.';

  @override
  String get travelerContactCityFallback => 'its destination city';

  @override
  String get notifyRecipientsTitle => 'Notify recipients';

  @override
  String get notifyRecipientsSubtitle =>
      'The message is ready, you can edit it before sending.';

  @override
  String notifyRecipientsButton(int count) {
    return 'Notify recipients ($count)';
  }

  @override
  String get notifyRecipientsInAppChip => 'On Yadony';

  @override
  String get notifyRecipientsNotifiedInApp => 'Notified in the app';

  @override
  String get notifyRecipientsNoPhone => 'No number available';

  @override
  String get notifyRecipientsFallbackName => 'Recipient';

  @override
  String get travelerContactInAppMessage => 'Message';

  @override
  String get receptionMessageTraveler => 'Message the traveler';

  @override
  String get recipientPhoneHiddenLabel => 'Hidden by the recipient';

  @override
  String get travelerContactInAppOnlyNotice =>
      'The recipient prefers to be contacted through Yadony: message them in the app.';

  @override
  String get recipientConversationOpenError =>
      'We couldn\'t open the conversation right now. Please try again later.';

  @override
  String get chatLinkedParcelLabel => 'Parcel to receive';

  @override
  String get conversationKindRecipientFallback => 'Recipient';

  @override
  String get conversationKindTravelerFallback => 'Traveler';

  @override
  String get recipientInviteAction => 'Add a Yadony recipient';

  @override
  String get recipientInviteActionSubtitle =>
      'Find them by phone number, email or username: their parcels will be linked to them.';

  @override
  String get recipientInviteSheetIntro =>
      'They will get a request in Yadony. If they accept, your parcels will be linked to them directly, with no confirmation.';

  @override
  String get recipientInviteChannelPhone => 'Phone number';

  @override
  String get recipientInviteChannelEmail => 'Email';

  @override
  String get recipientInvitePhoneLabel => 'Phone number';

  @override
  String get recipientInvitePhoneHint => 'e.g. +221 77 123 45 67';

  @override
  String get recipientInviteEmailLabel => 'Email address';

  @override
  String get recipientInviteEmailHint => 'e.g. awa@example.com';

  @override
  String get recipientInvitePhoneInvalid =>
      'Enter the number with the country code (e.g. +221).';

  @override
  String get recipientInviteEmailInvalid => 'Invalid email address.';

  @override
  String get recipientInviteSubmit => 'Send invitation';

  @override
  String get recipientInviteSent =>
      'Invitation sent. If this person has Yadony, they will be able to accept.';

  @override
  String get recipientInviteQuota =>
      'You have sent a lot of invitations today. Please try again tomorrow.';

  @override
  String get recipientLinkedOnYadonyChip => 'On Yadony';

  @override
  String get recipientSentInvitationsTitle => 'Sent invitations';

  @override
  String get recipientSentInvitationPending => 'Invitation sent';

  @override
  String get recipientSentInvitationCancelTitle => 'Cancel this invitation?';

  @override
  String get recipientSentInvitationCancelMessage =>
      'Your parcels will no longer be linked to them directly.';

  @override
  String get recipientSentInvitationCancelAction => 'Cancel invitation';

  @override
  String get recipientInvitationsTitle => 'Sender requests';

  @override
  String get recipientInvitationsPendingSection => 'Received requests';

  @override
  String get recipientInvitationsAuthorizedSection => 'Authorized senders';

  @override
  String recipientInvitationRequestTitle(String name) {
    return '$name wants to add you as a recipient';
  }

  @override
  String recipientInvitationConsent(String name) {
    return '$name will see your name and phone number, and their parcels will be linked to you directly.';
  }

  @override
  String get recipientInvitationAccept => 'Accept';

  @override
  String get recipientInvitationDecline => 'Decline';

  @override
  String get recipientInvitationAuthorizedSubtitle =>
      'Their parcels are linked to you directly.';

  @override
  String get recipientInvitationRemove => 'Remove';

  @override
  String recipientInvitationRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get recipientInvitationRemoveMessage =>
      'Their next parcels will ask you again to confirm they are for you.';

  @override
  String get recipientInvitationsEmptyTitle => 'No requests';

  @override
  String get recipientInvitationsEmptyDescription =>
      'When a sender wants to add you as a recipient, their request will show up here.';

  @override
  String get recipientInvitationPhoneRequiredTitle => 'Add your phone number';

  @override
  String get recipientInvitationPhoneRequiredMessage =>
      'To accept, your account needs a phone number: it is what links parcels to you.';

  @override
  String get recipientInvitationPhoneRequiredAction => 'Add a number';

  @override
  String recipientInvitationAcceptedMessage(String name) {
    return '$name can now link their parcels to you.';
  }

  @override
  String recipientInvitationsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sender requests',
      one: '1 sender request',
    );
    return '$_temp0';
  }

  @override
  String get recipientInvitationsBannerSubtitle =>
      'Accept to follow their parcels without confirming anything.';

  @override
  String get privacyRecipientInvitationsSubtitle =>
      'Who can link their parcels to you';

  @override
  String get bidCreateRecipientPhoneInvalidError =>
      'Invalid number: add the country code (e.g. +221 77 123 45 67).';

  @override
  String get recipientSectionLinkedOnYadony =>
      'On Yadony: they will follow the parcel in the app.';

  @override
  String get recipientSectionBook => 'My recipients';

  @override
  String get recipientSectionYadonyAccount => 'Yadony account';

  @override
  String get recipientInviteNameLabel => 'Name (optional)';

  @override
  String get recipientInviteNameHint => 'e.g. Awa Diallo';

  @override
  String get recipientInviteNameTooLong => '100 characters maximum.';

  @override
  String get recipientInviteChannelUsername => 'Username';

  @override
  String get recipientInviteUsernameLabel => 'Yadony username';

  @override
  String get recipientInviteUsernameHelper =>
      'They can find it in their profile, under their name.';

  @override
  String recipientInviteUsernameFound(String initial) {
    return 'Account found, first name starting with $initial';
  }

  @override
  String get recipientInviteUsernameFoundNoInitial => 'Account found';

  @override
  String get recipientInviteUsernameUnsupported =>
      'Search by username isn\'t available yet.';

  @override
  String get recipientInviteUsernameNotFound =>
      'This user does not exist. Check the username.';

  @override
  String get recipientInviteUsernameAddByPhone =>
      'Add them with their phone number';

  @override
  String get recipientInviteUsernameSelf => 'That is your own username.';

  @override
  String get recipientInviteUsernameQuota =>
      'Too many searches. Try again in an hour.';

  @override
  String get negotiationViewNegotiationCta => 'View negotiation';

  @override
  String negotiationOpenPartnerProfileSemantics(String name) {
    return 'View $name\'s profile';
  }

  @override
  String get negotiationCommissionSettledTitle => 'This parcel is yours!';

  @override
  String get negotiationCommissionSettledSubtitle =>
      'The Yadony service fee is paid and the agreement is sealed. Find the shipment and the next steps in the negotiation.';

  @override
  String get bidAcceptedSuccessTitle => 'Request accepted!';

  @override
  String get bidAcceptedSuccessSubtitle =>
      'The parcel is booked on your trip. Open the request to see its details and the next steps with the sender.';

  @override
  String get bidAcceptedSuccessCta => 'View request';

  @override
  String get receptionSenderLabel => 'Sender';

  @override
  String receptionViewSenderProfile(String name) {
    return 'View $name\'s profile';
  }

  @override
  String get chatCopyMessageAction => 'Copy message';

  @override
  String get requestSenderViewProfileButton => 'View profile';

  @override
  String get callNotificationTitle => 'Yadony call in progress';

  @override
  String get callStatusConnecting => 'Connecting…';

  @override
  String bidCreateGridSuggestionTitle(String item, String price) {
    return 'This traveler charges \"$item\" per item ($price)';
  }

  @override
  String get bidCreateGridSuggestionBody =>
      'If your parcel contains one, add it and remove its weight from the declared kilos. Otherwise, at handover, the traveler can refuse the parcel.';

  @override
  String bidCreateGridSuggestionAdd(String item) {
    return 'Add \"$item\"';
  }

  @override
  String get bidCreateGridSuggestionDismiss => 'My parcel has none';

  @override
  String bidCreateGridSuggestionPendingHint(String item) {
    return 'Say whether your parcel contains \"$item\".';
  }

  @override
  String get bidCreateHandoverCheckNotice =>
      'At handover, the traveler checks the parcel. If it doesn\'t match your declaration, they can refuse it: you are then refunded.';

  @override
  String get callStatusRinging => 'Ringing…';

  @override
  String get callMinimize => 'Minimize call';

  @override
  String get callBannerTitle => 'Call in progress';

  @override
  String get callBannerReturn => 'Return';

  @override
  String get callBannerReturnHint =>
      'Call in progress, tap to return to the call';

  @override
  String get callStatusEnded => 'Call ended';

  @override
  String get callStatusRejected => 'Call declined';

  @override
  String get callStatusMissed => 'No answer';

  @override
  String get callStatusFailed => 'The call could not be completed';

  @override
  String get callMute => 'Mute';

  @override
  String get callUnmute => 'Unmute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callHangUp => 'Hang up';

  @override
  String get callMicrophoneDenied =>
      'Allow the microphone in Settings to call.';

  @override
  String get callOpenSettings => 'Open Settings';

  @override
  String get chatCallInApp => 'Yadony call';

  @override
  String get chatCallInAppSubtitle => 'Free, without showing your number';

  @override
  String get chatCallByPhone => 'Phone call';

  @override
  String get chatCallByPhoneSubtitle => 'Uses your phone plan';

  @override
  String chatCallChooserTitle(String name) {
    return 'Call $name';
  }

  @override
  String get trackingTimelineOpenParcel => 'View parcel';

  @override
  String get receptionShowQrTitle => 'Show the parcel QR';

  @override
  String get receptionShowQrExplanation =>
      'The traveler scans this QR, then enters your pickup code.';

  @override
  String receptionStepCounter(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String chatBlockedContactTerm(String term) {
    return 'Your message seems to contain contact details (\"$term\"). For your safety, keep conversations and payment on Yadony.';
  }

  @override
  String get recipientSentInvitationsHelp =>
      'They will get the invitation in Yadony if they have an account. Otherwise, invite them to install the app.';

  @override
  String get recipientSentInvitationShareAction => 'Share the app link';

  @override
  String get recipientSentInvitationShareMessage =>
      'I invited you to Yadony so you can track the parcels I send you. Get the app here: https://yadony.com';

  @override
  String get trackingStepPhotoOpen => 'Enlarge photo';

  @override
  String get intentSender => 'Send parcels';

  @override
  String get intentSenderHint => 'I am looking for a traveler for my parcel';

  @override
  String get intentTraveler => 'I travel and have spare room';

  @override
  String get intentTravelerHint => 'I make the most of my spare kilos';

  @override
  String get intentBoth => 'Both';

  @override
  String get intentBothHint => 'I send and I travel';

  @override
  String get intentDestinationTitle => 'Your main destination (optional)';

  @override
  String get intentDestinationHint =>
      'Used to personalise your home screen. You can still send and travel to every country we serve.';

  @override
  String get intentDestinationOther => 'Other';

  @override
  String get intentOtherCountrySheetTitle => 'Choose your country';

  @override
  String get intentOtherCountryNotListed => 'My country isn\'t listed';

  @override
  String get intentContinue => 'Continue';

  @override
  String get intentSaveError => 'We could not save your choice right now.';

  @override
  String get intentSheetTitle => 'What do you do on Yadony?';

  @override
  String get intentSaved => 'Got it';

  @override
  String get settingsIntentLabel => 'What I do on Yadony';

  @override
  String get settingsIntentSubtitle => 'Also sets your home screen.';

  @override
  String get firstStepsVerified => 'Identity verified';

  @override
  String firstStepsSenderTripsTitle(int count, String country) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers leave for $country within 15 days',
      one: '1 traveler leaves for $country within 15 days',
    );
    return '$_temp0';
  }

  @override
  String get firstStepsSenderTripsCta => 'See trips';

  @override
  String get firstStepsSenderPublishLink => 'Post my parcel request';

  @override
  String firstStepsSenderNoTripsTitle(String country) {
    return 'No traveler to $country yet';
  }

  @override
  String get firstStepsSenderNoTripsSubtitle =>
      'Create an alert and we will tell you as soon as a traveler leaves.';

  @override
  String get firstStepsSenderAlertCta => 'Notify me when a traveler leaves';

  @override
  String firstStepsTravelerPackagesTitle(int count, String country) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels are waiting for a traveler to $country',
      one: '1 parcel is waiting for a traveler to $country',
    );
    return '$_temp0';
  }

  @override
  String get firstStepsTravelerNoPackagesTitle =>
      'Publish your trip, senders on your route will be notified';

  @override
  String get firstStepsTravelerCta => 'Publish my trip';

  @override
  String get firstStepsBothTravelLink => 'Traveling too? Publish your trip';

  @override
  String get firstStepsYourDestination => 'your destination';

  @override
  String firstStepsTripLine(String from, String to) {
    return '$from to $to';
  }

  @override
  String firstStepsKgAvailable(String kg) {
    return '$kg kg available';
  }

  @override
  String firstStepsPackageWeight(String kg) {
    return '$kg kg weight';
  }

  @override
  String firstActionCardSenderTrips(String country) {
    return 'Travelers are leaving for $country';
  }

  @override
  String get firstActionCardSenderNone => 'Get notified when a traveler leaves';

  @override
  String firstActionCardTravelerPackages(String country) {
    return 'Parcels are waiting for a traveler to $country';
  }

  @override
  String get firstActionCardTravelerNone => 'Publish your first trip';

  @override
  String get firstActionCardUnknown =>
      'Your identity is verified: take your first step';

  @override
  String get firstActionCardCta => 'See';

  @override
  String get tripPublishSuccessPayoutsCta => 'Set up my payouts';

  @override
  String get tripPublishSuccessShareHint => 'Get your trip noticed';

  @override
  String get tripPublishSuccessPayoutsHint => 'Get paid by card';

  @override
  String get successScreenNextTitle => 'What\'s next?';

  @override
  String messagesNegotiationsShortcutOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ongoing discussions',
      one: '1 ongoing discussion',
    );
    return '$_temp0';
  }

  @override
  String messagesNegotiationsShortcutAwaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers are waiting for your reply',
      one: 'An offer is waiting for your reply',
    );
    return '$_temp0';
  }

  @override
  String get callLockScreenTitle => 'Don\'t miss a call';

  @override
  String get callLockScreenBodyFullScreen =>
      'To see a Yadony call when your phone is locked, allow Yadony to show calls full screen.';

  @override
  String get callLockScreenBodyManufacturer =>
      'On your phone, Yadony calls may stay hidden on the lock screen. In Yadony’s settings, open Permissions › Other permissions and turn on “Show on Lock screen” and “Display pop-up windows while running in the background”.';

  @override
  String get callLockScreenOpenSettings => 'Open settings';

  @override
  String get callLockScreenLater => 'Later';

  @override
  String get callLockScreenSettingsLabel => 'Calls on the lock screen';

  @override
  String get callLockScreenSettingsAllowed =>
      'Yadony calls show up even when your phone is locked.';

  @override
  String get notificationSettingsSectionCalls => 'Calls';

  @override
  String get scanConfirmCodeIncomplete => 'The pickup code has 6 digits.';

  @override
  String get suiviTrackingNumberTitle => 'Parcel tracking number';

  @override
  String suiviTrackingNumberBody(String parcel) {
    return 'Ask the sender for the tracking number of parcel $parcel: only they know it. It proves you are picking up the right parcel, before the photo.';
  }

  @override
  String get suiviTrackingNumberLabel => 'Tracking number';

  @override
  String get suiviTrackingNumberContinue => 'Continue to the photo';

  @override
  String get suiviTrackingNumberRequired => 'Enter the tracking number.';

  @override
  String get suiviTrackingNumberWrong =>
      'This number does not match this parcel. Check it with the sender.';

  @override
  String get errorTrackingNumberMismatchTitle => 'Wrong tracking number';

  @override
  String get errorTrackingNumberMismatchMessage =>
      'This number does not match this parcel. Ask the sender for it.';

  @override
  String get errorTrackingNumberRequiredTitle => 'Tracking number required';

  @override
  String get errorTrackingNumberRequiredMessage =>
      'Enter the tracking number given by the sender to confirm the handover.';

  @override
  String get listingTripFullMessage =>
      'This trip is full for now: you can still send a request, the traveler can increase their capacity.';

  @override
  String get tripSpaceAlertNotifyButton => 'Notify me if space opens up';

  @override
  String get tripSpaceAlertSubscribedMessage =>
      'We\'ll let you know as soon as space opens up.';

  @override
  String get tripSpaceAlertCancelButton => 'Stop notifying me';

  @override
  String get tripSpaceAlertSubscribedSnack =>
      'Got it: you\'ll get a notification if space opens up.';

  @override
  String get tripSpaceAlertSpaceAvailable =>
      'Space just opened up: reopen the trip to send your request.';

  @override
  String get tripSpaceAlertError =>
      'Couldn\'t save the alert right now. Please try again.';

  @override
  String get reportSentTitle => 'Report sent';

  @override
  String get addressCopiedMessage => 'Address copied';

  @override
  String get parcelLocationsCurrentStep => 'Current step';

  @override
  String get parcelLocationsHandedOver => 'Handed over';

  @override
  String get parcelLocationsDelivered => 'Delivered';

  @override
  String get parcelLocationsOnArrival => 'On arrival';

  @override
  String get bidDetailSectionPickup => 'Pickup on arrival';

  @override
  String payoutContactEmailLabel(String email) {
    return 'Contact email: $email';
  }

  @override
  String walletShortfallTopupInCurrency(String currency) {
    return 'Top up in $currency';
  }

  @override
  String walletShortfallPayWithCurrency(String currency) {
    return 'Pay with my $currency balance';
  }

  @override
  String walletShortfallAlternativeApprox(String amount) {
    return '≈ $amount at today\'s rate';
  }

  @override
  String get walletShortfallRateDisclaimer =>
      'Converted at today\'s rate applied by Yadony, for information only. Yadony is not responsible for any difference with the actual rate at the time of payment.';

  @override
  String get walletTopupCustomAmountChip => 'Other amount';

  @override
  String get negotiationsActionRequired => 'Action required';

  @override
  String get receptionRateTitle => 'Rate the traveler';

  @override
  String receptionRateIntro(String name) {
    return 'Your parcel has been delivered. How did it go with $name?';
  }

  @override
  String get receptionRateIntroNoName =>
      'Your parcel has been delivered. How did it go?';

  @override
  String get receptionRatedTitle => 'You rated the traveler';

  @override
  String receptionRatedStarsSemantics(int stars) {
    return '$stars stars out of 5';
  }

  @override
  String get receptionAlreadyRatedSnackbar =>
      'You had already rated the traveler for this parcel.';

  @override
  String get errorReceptionRatingNotAllowedTitle => 'Not possible yet';

  @override
  String get errorReceptionRatingNotAllowedMessage =>
      'You can rate the traveler once the parcel has been delivered.';

  @override
  String get errorReceptionNotRecipientTitle => 'Action not allowed';

  @override
  String get errorReceptionNotRecipientMessage =>
      'Only the confirmed recipient of this parcel can rate the traveler.';

  @override
  String get recipientDeclinedTravelerTitle => 'Recipient to be replaced';

  @override
  String get recipientDeclinedTravelerBody =>
      'The recipient declined the parcel. The sender has been notified.';

  @override
  String get recipientReplacementRequestButton => 'Ask for another recipient';

  @override
  String get recipientReplacementSentButton => 'Request sent';

  @override
  String recipientReplacementNextAt(String time) {
    return 'You can ask again at $time';
  }

  @override
  String recipientReplacementNextOn(String date, String time) {
    return 'You can ask again on $date at $time';
  }

  @override
  String get recipientReplacementNextLater => 'You can ask again in 12 hours';

  @override
  String get recipientReplacementConfirmTitle => 'Ask for another recipient?';

  @override
  String get recipientReplacementConfirmBody =>
      'The sender will get a notification asking them to choose another recipient. You can ask again 12 hours later.';

  @override
  String get recipientReplacementConfirmSend => 'Send request';

  @override
  String get recipientReplacementSentSnackbar => 'Request sent to the sender.';

  @override
  String get recipientReplacementTooSoonSnackbar =>
      'You already notified the sender. You can ask again 12 hours after your last request.';

  @override
  String get recipientReplacementConflictSnackbar =>
      'The recipient has already changed or the parcel is no longer in progress. The details have been updated.';

  @override
  String get recipientDeclinedSenderTitle => 'Recipient to replace';

  @override
  String get recipientDeclinedSenderBody =>
      'Choose another recipient: they\'ll be able to track the parcel and get the pickup code.';

  @override
  String get recipientDeclinedSenderButton => 'Choose another recipient';

  @override
  String get recipientReplacementRequestedSender =>
      'The traveler is asking you to choose another one.';

  @override
  String get receptionLeaveWarning =>
      'You will no longer see this parcel or its pickup code. Confirm?';

  @override
  String get receptionDeclineSheetNote =>
      'The sender will be asked to check the recipient\'s number.';

  @override
  String get receptionWithdrawSheetNote =>
      'The sender and the traveler will be notified.';

  @override
  String deliveryLockedUntilDeparture(String date, String time) {
    return 'Available after the trip departs (on $date at $time)';
  }

  @override
  String deliveryLockedUntilDepartureDay(String date) {
    return 'Available after the trip departs (on $date)';
  }

  @override
  String get chatReplyAction => 'Reply';

  @override
  String chatReplyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get chatReplyingToSelf => 'Replying to your message';

  @override
  String get chatReplyCancelSemantics => 'Cancel reply';

  @override
  String get chatQuoteYou => 'You';

  @override
  String get chatQuotePhoto => 'Photo';

  @override
  String get chatQuoteLocation => 'Location';

  @override
  String get chatQuoteUnavailable => 'Message unavailable';

  @override
  String get chatQuoteLoading => 'Loading…';

  @override
  String get chatQuoteShowSemantics => 'Show quoted message';

  @override
  String get chatMuteNotifications => 'Mute conversation';

  @override
  String get chatUnmuteNotifications => 'Turn notifications back on';

  @override
  String get chatNotificationsMutedSnackbar =>
      'Notifications muted for this conversation';

  @override
  String get chatNotificationsUnmutedSnackbar => 'Notifications turned back on';

  @override
  String get conversationMuteAction => 'Mute';

  @override
  String get conversationUnmuteAction => 'Unmute';

  @override
  String get conversationNotificationsMutedSemantics => 'Notifications muted';

  @override
  String get negotiationFilterArchivedLabel => 'Archived';

  @override
  String get negotiationArchiveAction => 'Archive';

  @override
  String get negotiationUnarchiveAction => 'Unarchive';

  @override
  String get negotiationArchivedSnackbar => 'Discussion archived';

  @override
  String get negotiationUnarchivedSnackbar => 'Discussion unarchived';

  @override
  String get negotiationDeletedSnackbar => 'Discussion deleted';

  @override
  String get negotiationDeleteConfirmTitle => 'Delete this discussion?';

  @override
  String get negotiationDeleteConfirmMessage =>
      'This discussion will disappear from your list. The other participant keeps it.';

  @override
  String get negotiationStillOpenSnackbar =>
      'This discussion is still in progress';

  @override
  String get negotiationArchiveUnavailableSnackbar =>
      'This action isn\'t available yet. Please try again later.';

  @override
  String get negotiationEmptyArchivedFilter =>
      'Discussions you archive will appear here.';

  @override
  String get homePublishButtonSemantics =>
      'Publish: send a parcel or publish a trip';

  @override
  String get homePublishButtonTooltip => 'Publish';

  @override
  String get homePublishSheetTitle => 'What would you like to publish?';

  @override
  String get homePublishSendParcel => 'Send a parcel';

  @override
  String get homePublishSendParcelSubtitle => 'Find a traveler for your parcel';

  @override
  String get homePublishTrip => 'Publish a trip';

  @override
  String get homeEmptyPublishRequest => 'Post my request';

  @override
  String get homeEmptyPublishRequestHint =>
      'Travelers will see it and offer you their trip.';

  @override
  String get homeEmptyPublishTrip => 'Post my trip';

  @override
  String get homeEmptyPublishTripHint =>
      'Senders will see it and send you their parcels.';

  @override
  String get listingPreviewNextTitle => 'What happens next';

  @override
  String get listingPreviewNextVisible =>
      'Your trip is only visible once you tap Publish.';

  @override
  String get listingPreviewNextNotified =>
      'You are notified when a sender makes a request.';

  @override
  String get listingPreviewNextChoose => 'You choose which parcels you accept.';

  @override
  String get listingPreviewNextEdit =>
      'You can edit or cancel your trip afterwards.';

  @override
  String get homePublishTripSubtitle => 'Offer your available kilos';

  @override
  String get chatAttachPhotoTooltip => 'Send a photo';

  @override
  String get chatPhotoLockedTitle => 'Photos available after payment';

  @override
  String get chatPhotoLockedMessage =>
      'Photos will be available once the request has been accepted and paid.';

  @override
  String get chatPhotoLockedSemantics => 'Sending photos isn\'t available yet';

  @override
  String get chatPhotoPreviewTitle => 'Photo preview';

  @override
  String get chatPhotoSending => 'Sending…';

  @override
  String get chatPhotoNotSent => 'Not sent';

  @override
  String get chatPhotoExpired => 'Photo expired';

  @override
  String get chatPhotoTapToRetry => 'Tap to retry';

  @override
  String get chatPhotoOpenSemantics => 'Open photo';

  @override
  String get chatPhotoNotAllowed =>
      'Photos can no longer be sent in this conversation.';

  @override
  String get chatPhotoRateLimited =>
      'You\'ve sent a lot of photos. Please try again in a few minutes.';

  @override
  String get chatPhotoSendFailed => 'The photo couldn\'t be sent.';

  @override
  String get chatQuoteVoice => 'Voice message';

  @override
  String get chatVoiceRecordTooltip => 'Voice message';

  @override
  String get chatVoiceLockedSemantics => 'Voice messages unavailable for now';

  @override
  String get chatVoiceLockedTitle => 'Voice messages available after payment';

  @override
  String get chatVoiceLockedMessage =>
      'Voice messages will be available once the request is accepted and paid.';

  @override
  String get chatVoiceRecording => 'Recording';

  @override
  String get chatVoiceCancelTooltip => 'Delete the recording';

  @override
  String get chatVoiceSendTooltip => 'Send the voice message';

  @override
  String get chatVoiceTooShort =>
      'Voice message too short. Speak for at least 1 second.';

  @override
  String get chatVoiceUnavailable =>
      'Couldn\'t start the recording. Try again.';

  @override
  String get chatVoicePermissionDenied =>
      'Microphone denied. Allow it to send a voice message.';

  @override
  String get chatVoicePermissionTitle => 'Allow the microphone';

  @override
  String get chatVoicePermissionBody =>
      'To send a voice message, Yadony needs access to your microphone. You can turn it on in your phone\'s settings.';

  @override
  String get chatVoiceOpenSettings => 'Open settings';

  @override
  String get chatVoiceExpired => 'Voice message expired';

  @override
  String get chatVoicePlay => 'Play the voice message';

  @override
  String get chatVoicePause => 'Pause the voice message';

  @override
  String get chatVoiceLoadFailed => 'Couldn\'t play it. Tap to try again.';

  @override
  String get chatVoiceSending => 'Sending…';

  @override
  String get chatVoiceNotSent => 'Not sent';

  @override
  String get chatVoiceNotAllowed =>
      'Voice messages can no longer be sent in this conversation.';

  @override
  String get chatVoiceRateLimited =>
      'You\'ve sent many voice messages. Try again in a few minutes.';

  @override
  String get chatVoiceSendFailed => 'The voice message couldn\'t be sent.';

  @override
  String get chatVoiceInvalid =>
      'This voice message couldn\'t be sent: format or length rejected.';

  @override
  String get chatReportMessageAction => 'Report';

  @override
  String get walletActiveCurrencyChange => 'Change';

  @override
  String get walletActiveCurrencyHeldSection => 'My wallets';

  @override
  String get walletActiveCurrencyAddSection => 'Add a wallet';

  @override
  String walletActiveCurrencyAddTitle(String currency) {
    return 'New $currency wallet';
  }

  @override
  String get walletActiveCurrencyAddDetail =>
      'An empty wallet is created in this currency. Your other balances don\'t move.';

  @override
  String walletActiveCurrencySwitchedSnackbar(String currency) {
    return 'Active wallet: $currency';
  }

  @override
  String get errorCurrencyLockedTitle => 'Currency change unavailable';

  @override
  String get errorCurrencyLockedMessage =>
      'Switching the active wallet isn\'t available yet while your wallet holds money. Please try again a bit later.';

  @override
  String get dnpTravelerTitle => 'Recipient not there?';

  @override
  String get dnpStepArrivalDone => 'Arrival declared';

  @override
  String get dnpStepArrivalTodo => 'First declare your arrival at destination';

  @override
  String get dnpStepWaitDone => 'Waiting time over';

  @override
  String dnpStepWaitPending(String minutes, String time) {
    return 'Wait $minutes more min, until $time';
  }

  @override
  String get dnpStepContactDone => 'Contact attempt recorded';

  @override
  String get dnpStepContactTodo =>
      'Call or message the recipient or the sender in the app';

  @override
  String get dnpReportAction => 'Report the recipient as absent';

  @override
  String dnpSheetBody(String days) {
    return 'You keep the parcel for $days days. The sender can set a new appointment or change the recipient, and can contest within 24 h. With no delivery or contest by the end of the hold, the parcel becomes unclaimed and your payout is released.';
  }

  @override
  String get dnpConfirmCheckbox =>
      'I waited on site and tried to reach the recipient';

  @override
  String get dnpHoldTravelerTitle => 'Parcel on hold';

  @override
  String dnpHoldTraveler(String date) {
    return 'Keep the parcel until $date. With no delivery by then, your payout will be released.';
  }

  @override
  String dnpRetryAppointment(String date) {
    return 'New appointment: $date';
  }

  @override
  String get dnpUnclaimedTitle => 'Unclaimed parcel';

  @override
  String get dnpUnclaimedTraveler =>
      'The hold is over and your payout is released. Keep the parcel: someone the sender authorizes can still collect it.';

  @override
  String get dnpUnclaimedSender =>
      'The hold is over and the traveler has been paid. Someone you authorize can still collect the parcel: set them as the recipient.';

  @override
  String get dnpSenderTitle => 'Your recipient was not there';

  @override
  String dnpSenderHold(String date) {
    return 'The traveler keeps the parcel until $date. Set a new appointment or change the recipient.';
  }

  @override
  String get dnpSetAppointmentAction => 'Set a new appointment';

  @override
  String get dnpChangeRecipientAction => 'Change the recipient';

  @override
  String get dnpAppointmentSheetTitle => 'New appointment';

  @override
  String dnpAppointmentSheetSubtitle(String date) {
    return 'To set before the hold ends on $date';
  }

  @override
  String get dnpAppointmentDateLabel => 'Day';

  @override
  String get dnpAppointmentTimeLabel => 'Time';

  @override
  String get dnpAppointmentPick => 'Choose';

  @override
  String get dnpAppointmentNoteLabel => 'Details for the traveler (optional)';

  @override
  String get dnpAppointmentSubmit => 'Send the appointment';

  @override
  String get dnpAppointmentSaved => 'Appointment sent to the traveler';

  @override
  String get dnpAppointmentOutOfHold =>
      'Choose a future time, before the hold ends';

  @override
  String get dnpLoadError => 'Could not load the absence follow-up';

  @override
  String get tripLegsSectionTitle => 'Multi-stop trip';

  @override
  String get tripLegsSectionSubtitle =>
      'Travelling on to another city? Add a stop: each one is published as its own trip, with its own kilos, price and parcels.';

  @override
  String get tripLegsAddButton => 'Add a stop';

  @override
  String get tripLegsNeedFirstLeg =>
      'First enter the arrival city and the date of the first trip.';

  @override
  String tripLegsMaxReached(int max) {
    return '$max stops at most per trip.';
  }

  @override
  String tripLegsLegLabel(int index) {
    return 'Stop $index';
  }

  @override
  String tripLegsLegSummary(String date, String kg) {
    return '$date, $kg kg available';
  }

  @override
  String get tripLegsDateInvalid =>
      'This stop leaves before the previous one arrives: change its date.';

  @override
  String get tripLegsEditTooltip => 'Edit stop';

  @override
  String get tripLegsRemoveTooltip => 'Remove stop';

  @override
  String tripLegSheetSubtitle(String city) {
    return 'Leaving from $city';
  }

  @override
  String get tripLegSheetArrivalCity => 'Arrival city';

  @override
  String get tripLegSheetDate => 'Departure date';

  @override
  String get tripLegSheetTime => 'Departure time';

  @override
  String get tripLegSheetKg => 'Available kilos';

  @override
  String get tripLegSheetPrice => 'Price per kilo';

  @override
  String get tripLegSheetSubmit => 'Add stop';

  @override
  String get tripLegSheetSave => 'Save stop';

  @override
  String get tripLegSheetSameCity =>
      'Choose a city other than the departure city.';

  @override
  String tripLegSheetDateTooEarly(String date) {
    return 'The departure can\'t be before $date, the day the previous stop arrives.';
  }

  @override
  String tripLegsSuccessSubtitle(int count, String route) {
    return 'Your $count-stop trip is live: $route.';
  }

  @override
  String get tripLegsUnsupported =>
      'Multi-stop trips aren\'t available yet. Publish the first stop, then the next ones one by one.';

  @override
  String tripLegBadge(int index, int count) {
    return 'Stop $index/$count';
  }

  @override
  String tripGroupHeader(String route) {
    return 'Trip · $route';
  }

  @override
  String tripLegsDetailTitle(int index, int count) {
    return 'Stop $index/$count of the trip';
  }

  @override
  String get tripLegsDetailCurrent => 'This stop';

  @override
  String tripLegsDetailOpenSemantics(String from, String to) {
    return 'View stop $from → $to';
  }

  @override
  String get tripLegsCancelFollowingTitle => 'Also cancel the following stops?';

  @override
  String tripLegsCancelFollowingMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The next $count stops stay published unless you cancel them.',
      one: 'The next stop stays published unless you cancel it.',
    );
    return 'This trip is part of a multi-stop trip. $_temp0';
  }

  @override
  String get tripLegsCancelFollowingConfirm => 'Cancel the next ones';

  @override
  String get tripLegsCancelFollowingKeep => 'Keep them';

  @override
  String tripLegsFollowingFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count following stops couldn\'t be cancelled: open them from My trips.',
      one: 'One following stop couldn\'t be cancelled: open it from My trips.',
    );
    return '$_temp0';
  }

  @override
  String get errorTripLegCityMismatchTitle => 'Stops not linked';

  @override
  String get errorTripLegCityMismatchMessage =>
      'Each stop must leave from the arrival city of the previous one.';

  @override
  String get errorTripLegDateTitle => 'Stop date too early';

  @override
  String get errorTripLegDateMessage =>
      'A stop can\'t leave before the previous one arrives.';

  @override
  String get errorTripLegsCountTitle => 'Invalid number of stops';

  @override
  String get errorTripLegsCountMessage => 'A trip has 2 to 5 stops.';

  @override
  String get errorTripLegsDraftMismatchTitle => 'Inconsistent stops';

  @override
  String get errorTripLegsDraftMismatchMessage =>
      'A trip\'s stops are published together, or all saved as drafts.';

  @override
  String get errorOfferAcceptedAwaitingPaymentTitle => 'Payment in progress';

  @override
  String get errorOfferAcceptedAwaitingPaymentMessage =>
      'A sender has accepted your offer and is paying. During the payment window, you can\'t withdraw it, or cancel or delete this trip.';

  @override
  String get errorOfferNoLongerPayableTitle => 'Offer withdrawn';

  @override
  String get errorOfferNoLongerPayableMessage =>
      'The traveler withdrew their offer or the payment window has ended. The negotiation has been updated.';

  @override
  String get negotiationWithdrawOfferLockedButton => 'Withdraw my offer';

  @override
  String get negotiationWithdrawOfferLockedExplanation =>
      'The sender has accepted your offer: you can no longer withdraw it during their payment window.';

  @override
  String get ticketBlockedCodeTitle => 'Pickup code blocked';

  @override
  String get ticketBlockedCodeMessage =>
      'The previous code was blocked after too many wrong tries by the traveler. Generate a new one, then share it with your recipient.';

  @override
  String get ticketGenerateNewCodeButton => 'Generate a new code';

  @override
  String get bidDetailSenderCodeBlockedNote =>
      'The pickup code was blocked: generate a new one on your ticket.';

  @override
  String get recipientNotifyCodeBlockedHint =>
      'Generate a new pickup code first to add it to the message.';

  @override
  String get errorCodeBlockedTitle => 'Code blocked';

  @override
  String get errorCodeBlockedMessage =>
      'This code is no longer valid after too many tries. Ask the sender to generate a new one in the app.';

  @override
  String get tripDraftSavedTitle => 'Draft saved';

  @override
  String get tripDraftSavedSubtitle =>
      'Your trip is not online yet. Publish it from your drafts when you\'re ready.';

  @override
  String get tripDraftSavedViewDraftsCta => 'View my drafts';

  @override
  String get tripDraftSavedViewDraftCta => 'View this draft';

  @override
  String get tripStopsLabel => 'Stops (optional)';

  @override
  String get tripStopsHint =>
      'Add it if you know it: senders will see it on your trip.';

  @override
  String get tripStopsDirect => 'Direct';

  @override
  String get tripStopsOne => '1 stop';

  @override
  String get tripStopsTwoOrMore => '2+ stops';

  @override
  String get tripStopsBadgeDirect => 'Direct flight';

  @override
  String get tripStopsBadgeOne => '1 stop';

  @override
  String get tripStopsBadgeTwoOrMore => '2+ stops';

  @override
  String get tripStopsDetailLabel => 'Stops';

  @override
  String get homeComposerSectionStops => 'Stops';

  @override
  String get homeComposerStopsDirectOnly => 'Direct only';

  @override
  String get homeComposerStopsMaxOne => 'Max 1 stop';

  @override
  String get homeComposerStopsAny => 'Any';

  @override
  String get homeComposerStopsHint =>
      '“Direct only” leaves out trips whose stops are not specified.';

  @override
  String get homeComposerSectionPaymentMethods => 'Payment methods';

  @override
  String get homeComposerPaymentMethodsHint =>
      'Trips that accept at least one of the selected methods.';

  @override
  String get homeComposerPaymentCard => 'Card';

  @override
  String get homeComposerPaymentCash => 'Cash';

  @override
  String get homeComposerPaymentMobileMoney => 'Mobile money';

  @override
  String get tripPublishCardOffHelp =>
      'Without card payment, this trip has no protected online payment: the money is no longer held until delivery.';

  @override
  String get tripPublishPaymentMethodRequired =>
      'Cash is now on: at least one payment method must stay on.';

  @override
  String get pickupCodeRequestButton => 'Request a new code';

  @override
  String get pickupCodeRequestSent => 'Request sent to the sender';

  @override
  String get pickupCodeRequestSentHint =>
      'They have been notified. You will get the new code from the sender or the recipient.';

  @override
  String pickupCodeRequestTooSoon(int minutes) {
    return 'Request already sent, try again in $minutes min';
  }

  @override
  String get pickupCodeRequestTooSoonNoDelay =>
      'Request already sent, try again in a few minutes';

  @override
  String get travelerPickupCodeRenewalTitle => 'Pickup code needs renewing';

  @override
  String get travelerPickupCodeRenewalMessage =>
      'The pickup code was blocked or has expired. Only the sender can generate a new one: ask them here.';

  @override
  String get pickupCodeRenewalSheetTitle =>
      'The traveler is asking for a new code';

  @override
  String get pickupCodeRenewalSheetMessage =>
      'The pickup code is no longer valid. Generate a new one, then share it with your recipient.';

  @override
  String get errorCodeStillValidTitle => 'Code still valid';

  @override
  String get errorCodeStillValidMessage =>
      'The current pickup code is still valid. Ask the sender or the recipient for it.';

  @override
  String get errorCodeRequestNotAllowedTitle => 'Request not possible';

  @override
  String get errorCodeRequestNotAllowedMessage =>
      'This parcel is not waiting for a pickup code right now.';

  @override
  String get errorCodeRequestTooSoonTitle => 'Request already sent';

  @override
  String get errorCodeRequestTooSoonMessage =>
      'The sender has already been notified. Try again in a few minutes.';

  @override
  String get ticketExpiredCodeTitle => 'Pickup code expired';

  @override
  String get ticketExpiredCodeMessage =>
      'The pickup code has expired. Generate a new one.';

  @override
  String get bidDetailSenderCodeExpiredNote =>
      'The pickup code has expired: generate a new one on your ticket.';

  @override
  String get recipientNotifyCodeExpiredHint =>
      'The pickup code has expired: generate a new one to add it to the message.';

  @override
  String tripLegSheetPriceTooHigh(String max) {
    return 'Maximum $max per kg.';
  }

  @override
  String tripLegsLegPrice(String price) {
    return '$price per kg';
  }

  @override
  String tripLegsPriceAboveMax(String currency) {
    return 'Price above the $currency ceiling: edit this leg.';
  }

  @override
  String get tripLegsCurrencyNote =>
      'Each leg has its own currency: its departure country\'s by default, editable in the leg.';

  @override
  String get listingRowLabelCurrency => 'Currency';

  @override
  String tripSwitchCurrencyConfirmTitle(String currency) {
    return 'Publish in $currency?';
  }

  @override
  String tripSwitchCurrencyConfirmMessageNoCard(String currency) {
    return 'All prices on this trip switch to $currency and card payment will no longer be offered.';
  }

  @override
  String tripSwitchCurrencyConfirmMessage(String currency) {
    return 'All prices on this trip switch to $currency.';
  }

  @override
  String requestPublicSenderRowSemantics(String name) {
    return 'Sender: $name. View their profile';
  }

  @override
  String tripParcelsSummaryInTransit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'parcels in transit',
      one: 'parcel in transit',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSummaryToCollect(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'to pick up',
      one: 'to pick up',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSummaryArrived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'arrived',
      one: 'arrived',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSummaryDelivered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'delivered',
      one: 'delivered',
    );
    return '$_temp0';
  }

  @override
  String get suiviSegmentShipments => 'Sending';

  @override
  String get suiviSegmentReceptions => 'Receiving';

  @override
  String get suiviNoReceptions => 'No parcels to receive right now.';

  @override
  String pricePerKgTooLow(String min) {
    return 'Price too low: minimum $min/kg';
  }

  @override
  String pricePerKgTooHigh(String max) {
    return 'Price too high: maximum $max/kg';
  }

  @override
  String tripLegsPriceBelowMin(String currency) {
    return 'Price below the $currency minimum: edit this leg.';
  }

  @override
  String get errorPriceOutOfBoundsTitle => 'Price out of range';

  @override
  String get errorPriceOutOfBoundsMessage =>
      'This price per kg is outside the allowed range for the trip currency. Check the amount and the selected currency.';

  @override
  String get tripLegSheetCurrency => 'Leg currency';

  @override
  String get tripLegSheetCurrencyHint =>
      'Defaults to the departure country\'s currency. The price is not converted if you change it.';

  @override
  String tripLegSheetCurrencyOption(String name, String symbol) {
    return '$name ($symbol)';
  }

  @override
  String tripLegSheetCurrencyMenuSemantics(String currency) {
    return 'Change the leg currency, currently $currency';
  }

  @override
  String get tripLegSheetKgSuffix => 'kg';

  @override
  String tripLegSheetPriceSuffix(String currency) {
    return '$currency/kg';
  }

  @override
  String get tripStopsTwoOrMoreShort => '2+';

  @override
  String tripLegsLegCurrency(String currency) {
    return 'in $currency';
  }

  @override
  String get tripLegsPriceMissing => 'Enter the price per kg for each leg.';

  @override
  String tripSwitchCurrencyConfirmMessageLegs(
    String currency,
    String legCurrencies,
  ) {
    return 'The first trip switches to $currency. The following legs keep their currency ($legCurrencies).';
  }

  @override
  String tripSwitchCurrencyConfirmMessageLegsNoCard(
    String currency,
    String legCurrencies,
  ) {
    return 'The first trip switches to $currency and card payment will no longer be offered on it. The following legs keep their currency ($legCurrencies).';
  }

  @override
  String get tripCurrenciesConfirmTitle => 'Publish in several currencies?';

  @override
  String get tripCurrenciesConfirmMessage =>
      'Each leg is published in its own currency, with no price conversion.';

  @override
  String tripCurrenciesConfirmLeg(int index, String route) {
    return 'Leg $index · $route';
  }

  @override
  String get tripCurrenciesConfirmCta => 'Publish the trip';

  @override
  String get tripCurrenciesConfirmEdit => 'Review the legs';

  @override
  String get tripLegSheetAddressCaption => 'Delivery address';

  @override
  String get tripLegPaymentTitle => 'Accepted payment methods';

  @override
  String get tripLegPaymentHint =>
      'Ticked according to the leg currency, editable.';

  @override
  String tripLegPaymentCardCurrencyUnavailable(String currency) {
    return 'Card unavailable in $currency';
  }

  @override
  String get tripLegPaymentCardNotConfigured =>
      'Set up card payments from your profile first';

  @override
  String tripLegPaymentMobileMoneyIneligible(String currency) {
    return 'Mobile money unavailable in $currency';
  }

  @override
  String get tripLegPaymentMobileMoneyInactive =>
      'Set up your mobile money payout account to accept it';

  @override
  String tripLegPaymentMobileMoneyOtherCurrency(String currency) {
    return 'Your payout account receives $currency';
  }

  @override
  String get tripLegPaymentRequired => 'Tick at least one payment method.';

  @override
  String get tripLegsPaymentCard => 'Card';

  @override
  String get tripLegsPaymentCash => 'Cash';

  @override
  String tripLegsPaymentSummary(String methods) {
    return 'Payment: $methods';
  }

  @override
  String get moneyTitle => 'My money';

  @override
  String get moneyHeaderSemantics => 'My money';

  @override
  String moneyHeaderSemanticsUpcoming(String amount) {
    return 'My money: $amount coming';
  }

  @override
  String get moneySenderSection => 'My shipments';

  @override
  String get moneyEmptyTitle => 'Nothing pending';

  @override
  String get moneyEmptyBody =>
      'When a parcel is paid to you, you\'ll see here when the money arrives.';

  @override
  String get moneyUnavailableTitle => 'Tracking unavailable';

  @override
  String get moneyUnavailableBody =>
      'Tracking the money for your parcels isn\'t available right now. Please try again later.';

  @override
  String get moneyOpenParcelHint => 'Open the parcel';

  @override
  String get moneyCashCommissionSettled => 'service fee settled';

  @override
  String get moneyCashCommissionPending => 'service fee pending';

  @override
  String get moneyCashCommissionRefunded => 'service fee refunded';

  @override
  String get ticketTrackingNumberHelp =>
      'Public parcel ID, not a handover code.';

  @override
  String get ticketPickupCodeSecretHint =>
      'Secret, give it to the traveler only at handover.';

  @override
  String get bidDetailTrackingNumberLabel => 'Tracking number';

  @override
  String get deliveryLockedHelp =>
      'At handover, ask the recipient for their 6-digit pickup code.';

  @override
  String moneyUpcomingLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
    );
    return 'Upcoming · $_temp0';
  }

  @override
  String moneySenderHeroLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
    );
    return 'Paid, held in escrow · $_temp0';
  }

  @override
  String get moneyBucketThisWeek => 'This week';

  @override
  String get moneyBucketNextWeek => 'Next week';

  @override
  String get moneyBucketLater => 'Later';

  @override
  String get moneyBucketDispute => 'Dispute';

  @override
  String moneyAmountsSemantics(String label, String amounts) {
    return '$label: $amounts';
  }

  @override
  String get moneyNextPayoutsSection => 'Upcoming payouts';

  @override
  String get moneyGroupInProgress => 'Delivered · payout in progress';

  @override
  String moneyGroupTrip(String date, String route) {
    return 'Arrives $date · $route';
  }

  @override
  String get moneyGroupDispute => 'On hold · in dispute';

  @override
  String get moneyGroupReview => 'Under review';

  @override
  String moneyTripGroupBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels paid out once delivery is confirmed',
      one: '1 parcel paid out once delivery is confirmed',
    );
    return '$_temp0';
  }

  @override
  String moneyTripGroupDetails(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Details of the $count parcels',
      one: 'Parcel details',
    );
    return '$_temp0';
  }

  @override
  String get moneyLineAuto => 'automatic payout';

  @override
  String get moneyLineInProgress => 'payout in progress';

  @override
  String get moneyLineDispute => 'the Yadony team decides';

  @override
  String get moneyLineReview => 'checked by the Yadony team';

  @override
  String get moneyAllTripsLink => 'All my trips';

  @override
  String get moneyRecentlyPaidSection => 'Recently paid';

  @override
  String get moneyTruncatedNote =>
      'Partial list: only your most recent parcels are counted.';

  @override
  String get moneyWalletLink => 'My Yadony balance';

  @override
  String moneyShortReleased(String date) {
    return 'paid out on $date';
  }

  @override
  String get moneyShortReleasedNoDate => 'paid out';

  @override
  String get moneyShortInProgress => 'delivered · payout in progress';

  @override
  String moneyShortAuto(String date) {
    return 'automatic payout on $date';
  }

  @override
  String get moneyShortOnDelivery => 'on delivery';

  @override
  String get moneyShortDispute => 'in dispute';

  @override
  String get moneyShortReview => 'under review';

  @override
  String get moneyShortRefundPending => 'refund in progress';

  @override
  String moneyShortRefunded(String date) {
    return 'refunded on $date';
  }

  @override
  String get moneyShortRefundedNoDate => 'refunded';

  @override
  String get moneyShortCash => 'cash';

  @override
  String get moneyShortUnknown => 'updating';

  @override
  String moneyShortBankPending(String date) {
    return 'paid, available $date';
  }

  @override
  String get moneyShortBankPendingNoDate => 'paid, available soon';

  @override
  String get moneyShortBankAvailable => 'bank transfer coming';

  @override
  String moneyShortBankInTransit(String date) {
    return 'transfer on its way, arrives $date';
  }

  @override
  String get moneyShortBankInTransitNoDate => 'bank transfer on its way';

  @override
  String moneyShortBankPaid(String date) {
    return 'in your bank on $date';
  }

  @override
  String get moneyShortBankPaidNoDate => 'in your bank';

  @override
  String get moneyShortBankFailed => 'transfer failed, check your bank';

  @override
  String get moneyBankSheetTitle => 'Transfer tracking';

  @override
  String moneyBankStepPaidToStripe(String date) {
    return 'Paid to your Stripe account on $date';
  }

  @override
  String get moneyBankStepPaidToStripeNoDate => 'Paid to your Stripe account';

  @override
  String moneyBankStepAvailable(String date) {
    return 'Available on $date';
  }

  @override
  String get moneyBankStepAvailableNoDate => 'Available in your Stripe account';

  @override
  String moneyBankStepInTransit(String date) {
    return 'Transfer on its way, expected on $date';
  }

  @override
  String get moneyBankStepInTransitNoDate => 'Transfer to your bank';

  @override
  String get moneyBankStepTransferSent => 'Transfer sent by Stripe';

  @override
  String get moneyBankStepFailed => 'Transfer failed';

  @override
  String moneyBankStepArrived(String date) {
    return 'In your bank on $date';
  }

  @override
  String get moneyBankStepArrivedNoDate => 'In your bank';

  @override
  String get moneyBankHelp =>
      'Yadony first pays you into your Stripe account. Stripe makes the money available a few days later, then sends it to your bank account automatically. Allow 1 to 3 business days after that, depending on your bank.';

  @override
  String get moneyBankHelpFailed =>
      'Your bank rejected the transfer. The money stays in your Stripe account: check or change your bank account and the transfer will go out again.';

  @override
  String get moneyBankOpenParcel => 'View parcel';

  @override
  String moneyBankStepDoneSemantics(String label) {
    return '$label, done';
  }

  @override
  String moneyBankStepCurrentSemantics(String label) {
    return '$label, in progress';
  }

  @override
  String moneyBankStepFailedSemantics(String label) {
    return '$label, failed';
  }

  @override
  String moneyBankStepTodoSemantics(String label) {
    return '$label, upcoming';
  }

  @override
  String get bankAccountChangeButton => 'Change bank account';

  @override
  String get bankAccountChangeHint =>
      'You will be taken to your Stripe space to update your IBAN.';

  @override
  String get bankAccountChangeMissing =>
      'No payout account is linked yet. Set up how you receive payments first.';

  @override
  String get bankAccountChangeOnboardingIncomplete =>
      'Finish your Stripe sign-up first to change your bank account.';

  @override
  String get bankAccountChangeUnavailable =>
      'Changing your bank account will be available soon.';

  @override
  String get moneyTripsTitle => 'My trips';

  @override
  String get moneyTripsSubtitle => 'Nearest first';

  @override
  String moneyParcelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
    );
    return '$_temp0';
  }

  @override
  String moneyTripPaid(int count) {
    return '$count paid out';
  }

  @override
  String moneyTripDelivered(int count) {
    return '$count delivered';
  }

  @override
  String moneyTripEscrow(int count) {
    return '$count in escrow';
  }

  @override
  String moneyTripDispute(int count) {
    return '$count in dispute';
  }

  @override
  String moneyTripReview(int count) {
    return '$count under review';
  }

  @override
  String moneyTripCash(int count) {
    return '$count in cash';
  }

  @override
  String moneyTripRefund(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count refunds',
      one: '1 refund',
    );
    return '$_temp0';
  }

  @override
  String moneyTripSemantics(String route, String parcels, String counters) {
    return '$route, $parcels: $counters';
  }

  @override
  String get moneyTripExpandHint => 'Show parcels';

  @override
  String get moneyTripCollapseHint => 'Hide parcels';

  @override
  String get moneyTripsShowMore => 'Show more trips';

  @override
  String get moneyTripsShowAll => 'See all my trips';

  @override
  String get moneyTripsEmptyTitle => 'No paid trips';

  @override
  String get moneyTripsEmptyBody =>
      'Parcels paid on your trips will show up here.';

  @override
  String get moneyTripNotFoundTitle => 'Nothing left to track on this trip';

  @override
  String get bidCancelBeforePaymentSheetTitle => 'Cancel the request?';

  @override
  String get bidCancelBeforePaymentSheetBodyCard =>
      'Your card will not be charged. If the traveler had seen your request, they will be notified.';

  @override
  String get bidCancelBeforePaymentSheetBodyMobileMoney =>
      'No payment will be taken. The traveler will be notified and the kilos freed up.';

  @override
  String get bidCancelBeforePaymentSheetConversationNote =>
      'Your conversation with the traveler stays available.';

  @override
  String get bidCancelBeforePaymentConfirm => 'Yes, cancel the request';

  @override
  String get bidCancelBeforePaymentKeep => 'Keep the request';

  @override
  String get bidCancelBeforePaymentSuccessSnackbar =>
      'Request canceled. Nothing was charged.';

  @override
  String get billetCancelledBeforePaymentSender =>
      'You canceled this request before payment.';

  @override
  String get billetCancelledBeforePaymentTraveler =>
      'The sender canceled this request before payment.';

  @override
  String get billetTeamCancelledTitle => 'Cancelled by the Yadony team';

  @override
  String get billetTeamCancelledTravelerUnavailableSender =>
      'The traveler cannot be reached.';

  @override
  String get billetTeamCancelledTravelerUnavailableTraveler =>
      'The team could not reach you.';

  @override
  String get billetTeamCancelledRefundSender =>
      'If you paid in the app, your payment is refunded.';

  @override
  String get billetTeamCancelledContactHint =>
      'To find out more, contact support.';

  @override
  String billetTeamCancelledSupportSubject(String number) {
    return 'Parcel $number cancelled by the team';
  }

  @override
  String get billetTeamCancelledSupportMessage =>
      'Hello, my parcel was cancelled by the Yadony team. I would like to know more.';

  @override
  String get errorPaymentAlreadyAuthorizedTitle => 'Payment already confirmed';

  @override
  String get errorPaymentAlreadyAuthorizedMessage =>
      'Your payment has just been confirmed. The parcel is up to date: cancel it from its page and you will be refunded.';

  @override
  String get errorPaymentAlreadyAuthorizedMessageWithFee =>
      'Your payment has just been confirmed. The parcel is up to date: cancel it from its page and you will be refunded, minus any cancellation fee.';

  @override
  String get errorPaymentInProgressTitle => 'Payment in progress';

  @override
  String get errorPaymentInProgressMessage =>
      'A payment is being confirmed. Please try again in a few minutes.';

  @override
  String get errorCapacityInsufficientTitle => 'Not enough space left';

  @override
  String get errorCapacityInsufficientMessage =>
      'The kilos still free on this trip are not enough for this parcel. Increase your trip\'s capacity to accept it, or decline this request so the sender can find another traveller.';

  @override
  String get errorAnnouncementNotAcceptingTitle => 'Trip closed';

  @override
  String get errorAnnouncementNotAcceptingMessage =>
      'This trip no longer takes parcels: it is completed, cancelled or removed. This request can no longer be accepted.';

  @override
  String get errorAnnouncementNotActiveTitle => 'Trip no longer available';

  @override
  String get errorAnnouncementNotActiveMessage =>
      'This traveller\'s trip is completed or cancelled: this payment can no longer go through and you have not been charged. Choose another offer or wait for one from another traveller.';

  @override
  String get errorTravelerNotEligibleTitle => 'Payment not possible yet';

  @override
  String get errorTravelerNotEligibleMessage =>
      'This traveller has not finished setting up their payouts yet: card payment is not possible for now and you have not been charged. Try again later or choose another offer.';

  @override
  String get tripPosterBadge => 'Kilos available';

  @override
  String get tripPosterEyebrow => 'Trip';

  @override
  String tripPosterTravelerTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return '$_temp0';
  }

  @override
  String get tripPosterVerified => 'Verified';

  @override
  String get tripPosterTileCapacity => 'Space left';

  @override
  String get tripPosterTilePrice => 'Price';

  @override
  String get tripPosterTileDeadline => 'Drop-off by';

  @override
  String tripPosterTileDeadlineTime(String time) {
    return 'at $time';
  }

  @override
  String get tripPosterAccepts => 'I accept';

  @override
  String get tripPosterFooterTitle => 'Book your kilos in a minute';

  @override
  String get tripPosterFooterSubtitle =>
      'Scan · Secure payment · Parcel tracking';

  @override
  String get tripPosterCaptionVerified => 'Traveler\'s identity verified';

  @override
  String get tripPosterCaptionGpPro =>
      'GP Pro traveler, a regular recognised by Yadony';

  @override
  String get requestPosterBadge => 'Looking for a traveler';

  @override
  String get requestPosterEyebrow => 'Parcel to carry';

  @override
  String requestPosterDateLabel(String weekday) {
    return 'Around · $weekday';
  }

  @override
  String requestPosterToleranceShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'within $count days',
      one: 'within 1 day',
    );
    return '$_temp0';
  }

  @override
  String get requestPosterDateFlexibleValue => 'Flexible';

  @override
  String requestPosterDate(String day) {
    return 'Around $day';
  }

  @override
  String requestPosterDateTolerance(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Around $day, give or take $count days',
      one: 'Around $day, give or take 1 day',
    );
    return '$_temp0';
  }

  @override
  String get requestPosterTileWeight => 'Weight';

  @override
  String requestPosterSize(String size) {
    return 'Size $size';
  }

  @override
  String get requestPosterTileBudget => 'Budget';

  @override
  String get requestPosterBudgetNone => 'Make an offer';

  @override
  String get requestPosterNegotiable => 'negotiable';

  @override
  String get requestPosterFirmPrice => 'firm price';

  @override
  String get requestPosterTilePayment => 'Payment';

  @override
  String get requestPosterFrom => 'From';

  @override
  String get requestPosterTo => 'To';

  @override
  String get requestPosterContents => 'Contents';

  @override
  String requestPosterFooterTitle(String departure, String arrival) {
    return 'Travelling $departure → $arrival? Offer your trip';
  }

  @override
  String get requestPosterFooterSubtitle =>
      'Scan · Secure payment · Parcel tracking';

  @override
  String get requestPosterNotFoundTitle => 'Request not found';

  @override
  String get requestPosterNotFoundDescription =>
      'This request can\'t be loaded right now.';

  @override
  String requestPosterCaptionCorridor(String departure, String arrival) {
    return 'Parcel $departure → $arrival';
  }

  @override
  String requestPosterCaptionWeight(String weight, String size) {
    return '$weight kg, size $size';
  }

  @override
  String requestPosterCaptionContents(String items) {
    return 'Contents: $items';
  }

  @override
  String requestPosterCaptionBudget(String price, String terms) {
    return 'Budget $price, $terms';
  }

  @override
  String requestPosterCaptionFrom(String place) {
    return 'From: $place';
  }

  @override
  String requestPosterCaptionTo(String place) {
    return 'To: $place';
  }

  @override
  String get requestPosterCaptionCta =>
      'Travelling this route? Offer your trip here:';

  @override
  String get requestPosterCaptionFooter =>
      'Secure payment, parcel tracking by QR code.';

  @override
  String requestPosterShareSubject(String departure, String arrival) {
    return 'Parcel $departure to $arrival';
  }

  @override
  String get tripPosterPayment => 'Payment';

  @override
  String tripPosterCaptionPayment(String methods) {
    return 'Payment: $methods';
  }

  @override
  String tripPosterDateLabel(String weekday) {
    return '$weekday · departs';
  }

  @override
  String tripPosterTimeRange(String departure, String arrival) {
    return '$departure → $arrival';
  }

  @override
  String get tripPosterItemsTitle => 'Price per item';

  @override
  String tripPosterItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get tripPosterItemsMore => 'in the app';

  @override
  String tripPosterPricePerKgShort(String price) {
    return '$price/kg';
  }

  @override
  String suiviPhotoLost(String step) {
    return 'The photo for the “$step” step is no longer available on this phone: the step was recorded without a photo.';
  }

  @override
  String get suiviPhotoLostDismiss => 'Close the lost photo message';

  @override
  String get suiviScanClosedBeforeSync =>
      'This parcel was closed before your scan synced. If you have the parcel, contact support.';

  @override
  String get suiviScanClosedBeforeSyncDismiss =>
      'Close the unsynced scan message';

  @override
  String get authRequiredFlightAlertSubtitle =>
      'Get an alert when the price drops';

  @override
  String get authRequiredFlightAlertBody =>
      'Price alerts are tied to your account: create one in a minute to be notified as soon as a ticket drops below your price.';

  @override
  String get flightsTitle => 'Tickets';

  @override
  String get flightsAlertsTooltip => 'My price alerts';

  @override
  String get flightsAffiliationNotice =>
      'Yadony doesn\'t sell tickets: you book with our partner, who may pay us a commission at no cost to you. Prices are indicative.';

  @override
  String get flightsFieldDeparture => 'From';

  @override
  String get flightsFieldArrival => 'To';

  @override
  String get flightsFieldChooseCity => 'Choose a city';

  @override
  String get flightsFieldChooseDates => 'Choose dates';

  @override
  String get flightsSwapTooltip => 'Swap origin and destination';

  @override
  String get flightsOutboundLabel => 'Outbound';

  @override
  String get flightsReturnLabel => 'Return';

  @override
  String get flightsOneWay => 'One way';

  @override
  String get flightsRoundTrip => 'Round trip';

  @override
  String get flightsDirectOnly => 'Direct flights only';

  @override
  String get flightsSearchButton => 'Search flights';

  @override
  String get flightsDatesAny => 'Any date';

  @override
  String get flightsDatesTitle => 'When are you leaving?';

  @override
  String get flightsDatesPreciseDay => 'Exact day';

  @override
  String get flightsDatesWholeMonth => 'Whole month';

  @override
  String get flightsDatesValidate => 'Confirm dates';

  @override
  String get flightsDatesReturnBeforeDeparture =>
      'The return can\'t be before the outbound.';

  @override
  String get flightsCityDepartureTitle => 'Departure city';

  @override
  String get flightsCityArrivalTitle => 'Arrival city';

  @override
  String get flightsCitySearchHint => 'Type a city';

  @override
  String get flightsCitySuggestions => 'Suggested cities';

  @override
  String get flightsCityResults => 'Results';

  @override
  String get flightsCityNoResult => 'No city found';

  @override
  String get flightsDealsTitle => 'Deals for you';

  @override
  String get flightsDealVsUsual => 'vs usual price';

  @override
  String flightsDealDiscount(int percent) {
    return '−$percent%';
  }

  @override
  String flightsDealFrom(String date) {
    return 'From $date';
  }

  @override
  String flightsDealSemantics(
    String origin,
    String destination,
    String price,
    int percent,
  ) {
    return 'Deal $origin to $destination, $price, $percent% below the usual price';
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
      other: '$count tickets',
      one: '1 ticket',
      zero: 'No ticket',
    );
    return '$_temp0';
  }

  @override
  String get flightsEmptyTitle => 'No ticket found';

  @override
  String get flightsEmptyDescription =>
      'Try other dates, or create an alert: we\'ll let you know as soon as a ticket shows up at your price.';

  @override
  String get flightsStampCheapest => 'Cheapest';

  @override
  String get flightsStampFastest => 'Fastest';

  @override
  String get flightsPriceDisclaimer =>
      'Indicative price · book with our partner';

  @override
  String get flightsOpenOffer => 'View offer';

  @override
  String get flightsStopsDirect => 'Direct';

  @override
  String flightsStopsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stops',
      one: '1 stop',
    );
    return '$_temp0';
  }

  @override
  String get flightsStopsAny => 'Any';

  @override
  String get flightsStopsOneMax => '1 stop max';

  @override
  String flightsDurationHours(int hours) {
    return '${hours}h';
  }

  @override
  String flightsDurationHoursMinutes(int hours, String minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String get flightsFiltersTitle => 'Filters';

  @override
  String get flightsFiltersActive => 'Filters on';

  @override
  String get flightsFiltersReset => 'Reset';

  @override
  String flightsFiltersShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count tickets',
      one: 'Show 1 ticket',
      zero: 'No ticket',
    );
    return '$_temp0';
  }

  @override
  String get flightsFiltersSort => 'Sort by';

  @override
  String get flightsSortCheapest => 'Lowest price';

  @override
  String get flightsSortFastest => 'Fastest';

  @override
  String get flightsSortFewestStops => 'Fewest stops';

  @override
  String get flightsFiltersPrice => 'Price';

  @override
  String get flightsFiltersStops => 'Stops';

  @override
  String get flightsFiltersAirlines => 'Airlines';

  @override
  String get flightsFiltersGates => 'Booking sites';

  @override
  String get flightsFiltersGatesHint =>
      'The same flight can cost more or less depending on the site selling it.';

  @override
  String flightsFromPrice(String price) {
    return 'from $price';
  }

  @override
  String get flightsAlertsTitle => 'My price alerts';

  @override
  String flightsAlertsCount(int count, int max) {
    return '$count of $max';
  }

  @override
  String get flightsAlertsEmptyTitle => 'No price alert';

  @override
  String get flightsAlertsEmptyDescription =>
      'Choose a route, a period and your price: we check every 6 hours and let you know when a ticket drops below it.';

  @override
  String get flightsAlertsFootnote =>
      'Swipe an alert to delete it. We only notify you if the price keeps dropping. An alert stops by itself once its departure period is over.';

  @override
  String get flightsAlertsLimitReached =>
      'You have reached the limit of 10 alerts: delete one to create another.';

  @override
  String get flightsAlertNewTitle => 'New alert';

  @override
  String get flightsAlertCreated => 'Price alert created';

  @override
  String get flightsAlertCreate => 'Create alert';

  @override
  String get flightsAlertDeparturePeriod => 'Departure period';

  @override
  String get flightsAlertReturnPeriod => 'Return period';

  @override
  String get flightsAlertAnyDate => 'All upcoming dates';

  @override
  String flightsAlertPeriod(String from, String to) {
    return '$from to $to';
  }

  @override
  String get flightsAlertPeriodTooLong => '31 days at most';

  @override
  String flightsAlertDepartureLine(String period) {
    return 'Departure $period';
  }

  @override
  String flightsAlertReturnLine(String period) {
    return 'Return $period';
  }

  @override
  String flightsAlertDepartureOn(String date) {
    return 'Departure $date';
  }

  @override
  String flightsAlertReturnOn(String date) {
    return 'Return $date';
  }

  @override
  String get flightsAlertDepartureAnyDate => 'Any departure date';

  @override
  String get flightsAlertReturnAnyDate => 'Any return date';

  @override
  String get flightsAlertThreshold => 'Notify me below';

  @override
  String flightsAlertAtMost(String price) {
    return '≤ $price';
  }

  @override
  String get flightsAlertNotChecked => 'Not checked yet';

  @override
  String flightsAlertCurrentLowest(String price) {
    return 'Current lowest price: $price';
  }

  @override
  String get flightsAlertHint =>
      'Checked every 6 hours. Periods of 31 days at most, for both outbound and return.';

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
      other: '$count travellers',
      one: '1 traveller',
    );
    return '$_temp0';
  }

  @override
  String get flightsRecentTitle => 'Your searches';

  @override
  String get flightsRecentClear => 'Clear';

  @override
  String get flightsAgoNow => 'just now';

  @override
  String flightsAgoMinutes(int count) {
    return '$count min ago';
  }

  @override
  String flightsAgoHours(int count) {
    return '$count h ago';
  }

  @override
  String flightsAgoDays(int count) {
    return '$count d ago';
  }

  @override
  String flightsAgoWeeks(int count) {
    return '$count wk ago';
  }

  @override
  String get flightsRecentNoPrice => 'no price';

  @override
  String get flightsPickerTitle => 'Where are you going?';

  @override
  String get flightsPickerOriginHint => 'Choose a departure';

  @override
  String get flightsPickerDestinationHint => 'Choose a destination';

  @override
  String get flightsPickerUseLocation => 'Use my location';

  @override
  String get flightsPickerLocationFailed => 'No airport found near you.';

  @override
  String get flightsPickerRecentDestinations => 'Recent destinations';

  @override
  String get flightsPickerRecentOrigins => 'Recent departures';

  @override
  String get flightsPickerDiaspora => 'Diaspora destinations';

  @override
  String flightsLoadingKicker(String city) {
    return 'Searching flights to $city';
  }

  @override
  String get flightsLoadingTitle => 'We\'re comparing airline prices for you';

  @override
  String get flightsLoadingStepStops => 'Flights with stops';

  @override
  String get flightsLoadingStepDirect => 'Direct flights';

  @override
  String get flightsLoadingStepSort => 'Sorting by price';

  @override
  String get flightsLoadingTipTitle => 'Good to know';

  @override
  String get flightsLoadingTipBody =>
      'Prices come from recent searches on Aviasales. They may change when you book.';

  @override
  String get flightsSummaryEdit => 'Edit search';

  @override
  String get flightsResultsTitle => 'Results';

  @override
  String flightsPassengersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers',
      one: '1 passenger',
    );
    return '$_temp0';
  }

  @override
  String get flightsTabCheapest => 'Cheapest';

  @override
  String get flightsTabFastest => 'Fastest';

  @override
  String get flightsTabDirect => 'Direct';

  @override
  String get flightsTabNone => 'None';

  @override
  String flightsChipFiltersCount(int count) {
    return 'Filters · $count';
  }

  @override
  String get flightsChipTimes => 'Times';

  @override
  String flightsResultsSummaryRoundTrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flights',
      one: '1 flight',
      zero: 'No flights',
    );
    return '$_temp0 · price per person, round trip';
  }

  @override
  String flightsResultsSummaryOneWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flights',
      one: '1 flight',
      zero: 'No flights',
    );
    return '$_temp0 · price per person, one way';
  }

  @override
  String flightsVia(String gate) {
    return 'via $gate';
  }

  @override
  String get flightsPriceIndicative => 'indicative price';

  @override
  String get flightsOfferOpening => 'Opening the offer';

  @override
  String get flightsMoreTitle => 'Missing an airline?';

  @override
  String get flightsMoreBody => 'See every airline on Aviasales, same dates.';

  @override
  String get flightsFewResultsTitle => 'More flights on Aviasales';

  @override
  String get flightsFewResultsBody =>
      'We only have recent prices. Aviasales searches every airline live, for the same dates.';

  @override
  String get flightsLiveSearchCta => 'Search live on Aviasales';

  @override
  String get flightsLiveSearchHint =>
      'Every airline, current prices, same dates.';

  @override
  String get flightsAlertFab => 'Price alert';

  @override
  String get flightsNoFlightsTitle => 'No flights on these dates';

  @override
  String get flightsNoFlightsBody =>
      'No recent price for this route. Try another departure city or the whole month.';

  @override
  String flightsNearbyDatesNotice(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'No exact price for these dates. Here are flights within $_temp0.';
  }

  @override
  String flightsSimilarTitle(int min, int max) {
    return '$min to $max day trips';
  }

  @override
  String flightsSimilarTitleSingle(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days day trips',
      one: '1 day trip',
    );
    return '$_temp0';
  }

  @override
  String get flightsSimilarTitleFallback => 'Trips of a similar length';

  @override
  String get flightsSimilarSubtitle =>
      'Different dates from your search, similar trip length';

  @override
  String flightsStayDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String flightsStayDaysSemantics(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days day trips',
      one: '1 day trip',
    );
    return '$_temp0';
  }

  @override
  String get flightsTryInstead => 'Try instead';

  @override
  String get flightsSuggestSameDates => 'same dates';

  @override
  String flightsSuggestWholeMonth(String month) {
    return 'All of $month';
  }

  @override
  String flightsSuggestFlexible(String route) {
    return '$route, flexible dates';
  }

  @override
  String get flightsSuggestAviasales => 'Search on Aviasales';

  @override
  String get flightsSuggestAviasalesBody => 'every airline';

  @override
  String get flightsSuggestAlert => 'Notify me';

  @override
  String get flightsSuggestAlertBody => 'as soon as a price shows up';

  @override
  String get flightsSearchErrorTitle => 'Search failed';

  @override
  String get flightsFiltersTimes => 'Departure times';

  @override
  String get flightsSlotNight => 'Night · 12am – 5am';

  @override
  String get flightsSlotMorning => 'Morning · 5am – 12pm';

  @override
  String get flightsSlotAfternoon => 'Afternoon · 12pm – 6pm';

  @override
  String get flightsSlotEvening => 'Evening · 6pm – 12am';

  @override
  String get flightsFiltersMaxPrice => 'Maximum price';

  @override
  String get flightsPriceAny => 'Any price';

  @override
  String get flightsAlertActiveLabel => 'Alert active';

  @override
  String get errorFlightsTitle => 'Tickets unavailable';

  @override
  String get errorFlightsUnavailableMessage =>
      'Ticket search is temporarily unavailable. Please try again later.';

  @override
  String get errorFlightsProviderMessage =>
      'The price service is not responding. Try again in a moment.';

  @override
  String get errorFlightsInvalidQueryMessage =>
      'Check the route and dates: origin and destination must differ and dates must be upcoming.';

  @override
  String get errorFlightAlertDuplicateMessage =>
      'An identical alert already exists for this route.';

  @override
  String get errorFlightAlertLimitMessage =>
      'You have reached the limit of 10 price alerts.';

  @override
  String get errorFlightsPeriodMessage =>
      'The chosen period doesn\'t work: 31 days at most, both ends set and upcoming.';

  @override
  String get errorFlightsAccountRequiredMessage =>
      'Create an account to use price alerts.';

  @override
  String get errorFlightsLaunchMessage =>
      'Couldn\'t open the partner site. Please try again.';

  @override
  String get chatEditMessageAction => 'Edit';

  @override
  String get chatDeleteMessageAction => 'Delete';

  @override
  String get chatEditSheetTitle => 'Edit message';

  @override
  String get chatEditSheetSubtitle =>
      'The other person will see it marked as “edited”.';

  @override
  String get chatEditFieldLabel => 'Message';

  @override
  String get chatEditSaveButton => 'Save';

  @override
  String get chatDeleteConfirmTitle => 'Delete this message?';

  @override
  String get chatDeleteConfirmMessage =>
      'The other person will see “Message deleted” instead.';

  @override
  String get chatDeleteConfirmButton => 'Delete';

  @override
  String get chatMessageEditedLabel => 'edited';

  @override
  String get chatMessageModerated => 'Message removed by moderation';

  @override
  String get chatPreviewDeleted => 'Message deleted';

  @override
  String get chatEditWindowExpired =>
      'The 15-minute window has passed: this message can no longer be edited or deleted.';

  @override
  String get chatEditConversationLocked =>
      'This conversation is closed: its messages can no longer be edited.';

  @override
  String get chatEditConversationDisputed =>
      'A dispute is open: messages in this conversation can no longer be edited.';

  @override
  String get chatEditMuted =>
      'Your messaging is suspended: you can\'t edit your messages.';

  @override
  String get chatEditInvalidContent =>
      'This text can\'t be sent. Personal contact details aren\'t allowed.';

  @override
  String get chatEditNotEditable => 'This message can no longer be edited.';

  @override
  String get chatEditUnavailable =>
      'Editing messages isn\'t available yet. Please try again later.';

  @override
  String get chatEditFailed =>
      'The message couldn\'t be edited. Check your connection and try again.';

  @override
  String get chatDeleteFailed =>
      'The message couldn\'t be deleted. Check your connection and try again.';

  @override
  String get errorTripNoLongerAvailableTitle => 'Trip no longer available';

  @override
  String get errorTripNoLongerAvailableMessage =>
      'This trip no longer accepts requests: it has left, is full or was closed by the traveler. Look for another trip on this route.';

  @override
  String get errorSurplusNotOpenTitle => 'Space not open';

  @override
  String get errorSurplusNotOpenMessage =>
      'The traveler hasn\'t opened their remaining space to other senders.';

  @override
  String get errorReservedSenderCannotBidTitle => 'Parcel already booked';

  @override
  String get errorReservedSenderCannotBidMessage =>
      'You already have a parcel booked on this trip. Find it in your activities.';

  @override
  String get errorCannotBidOwnAnnouncementTitle => 'Your own trip';

  @override
  String get errorCannotBidOwnAnnouncementMessage =>
      'You can\'t send a parcel on your own trip.';

  @override
  String get errorDepartureTimePassedTitle => 'Departure time passed';

  @override
  String get errorDepartureTimePassedMessage =>
      'The departure time you chose has already passed. Pick a later time.';

  @override
  String get errorHandoverDeadlineInPastTitle => 'Drop-off deadline passed';

  @override
  String get errorHandoverDeadlineInPastMessage =>
      'The parcel drop-off deadline has already passed. Pick a later date.';

  @override
  String get errorInvalidDepartureDateTitle => 'Departure date passed';

  @override
  String get errorInvalidDepartureDateMessage =>
      'The departure date can\'t be in the past.';

  @override
  String get errorHandoverAfterDepartureTitle => 'Deadline after departure';

  @override
  String get errorHandoverAfterDepartureMessage =>
      'The drop-off deadline must be before the traveler\'s departure.';

  @override
  String tripEditMobileMoneyCurrencyLockedNotice(String tripCurrency) {
    return 'This trip is published in $tripCurrency and its currency can no longer change. Mobile money receives CFA francs: to accept it, publish a new trip in XOF or XAF.';
  }

  @override
  String get moneyChannelMobileMoney => 'Mobile Money';

  @override
  String get scanOfflineQueueRetryNow => 'Retry now';

  @override
  String get negotiationCashDealConfirmedTitle => 'Deal confirmed';

  @override
  String negotiationCashDealConfirmedMessage(String amount) {
    return 'You\'ll pay $amount in cash to the traveler when you hand over the parcel. They pay the Yadony fee on their side to confirm the shipment.';
  }

  @override
  String get negotiationThreadSeeParcelButton => 'View the parcel';

  @override
  String get negotiationThreadCounterSameAmountHint =>
      'Enter your new price here: this amount is what gets proposed, not the one written in the message.';

  @override
  String listingPreviewCurrencyValue(String currencyName, String currencyCode) {
    return 'Currency: $currencyName ($currencyCode)';
  }

  @override
  String get ratingPendingPillLabel => 'To rate';

  @override
  String get tripEditCurrencyLockedHint =>
      'The currency can no longer change: this trip already has requests.';

  @override
  String get errorTripCurrencyLockedTitle => 'Currency locked';

  @override
  String get errorTripCurrencyLockedMessage =>
      'This trip has just received a request: its currency can no longer change. The original currency has been restored.';

  @override
  String get errorCurrencyUnsupportedTitle => 'Currency not supported';

  @override
  String get errorCurrencyUnsupportedMessage =>
      'This currency is not available for a trip. Please choose another one.';

  @override
  String get bidDetailCancelledContactWindowHint =>
      'You can still call each other for 48 hours after the cancellation.';

  @override
  String negotiationThreadCounterNetAmountLabel(String symbol) {
    return 'What you will receive ($symbol)';
  }

  @override
  String negotiationThreadCounterSenderWillPay(String amount) {
    return 'The sender will pay $amount';
  }

  @override
  String get errorCounterAmountAmbiguousTitle => 'Amount unclear';

  @override
  String get errorCounterAmountAmbiguousMessage =>
      'Your counter-offer could not be read. Please enter the amount again.';

  @override
  String get errorCounterNetTravelerOnlyTitle => 'Amount not accepted';

  @override
  String get errorCounterNetTravelerOnlyMessage =>
      'Propose the total price you will pay, Yadony fees included.';

  @override
  String get errorMessagingMutedTitle => 'Messages suspended';

  @override
  String get errorMessagingMutedMessage =>
      'Your messages are temporarily suspended. Send your price without a message.';

  @override
  String get errorCounterSameAmountTitle => 'Same amount';

  @override
  String get errorCounterSameAmountMessage =>
      'This amount matches the last offer: accept it or change the price.';

  @override
  String get requestMyNegotiationYourTurn => 'Your turn';

  @override
  String get requestMyNegotiationPending => 'Offer pending';

  @override
  String get activityFlightAlertsTitle => 'Flight price alerts';

  @override
  String get activityFlightAlertsEmpty => 'Get notified when prices drop';

  @override
  String activityFlightAlertsActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active alerts',
      one: '1 active alert',
      zero: 'No active alerts',
    );
    return '$_temp0';
  }

  @override
  String activityFlightAlertsHitFlights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flights',
      one: '1 flight',
    );
    return '$_temp0';
  }

  @override
  String activityFlightAlertsHitMany(int count, String price) {
    return '$count alerts · from $price';
  }

  @override
  String get activityFlightAlertsBestSeen => 'best price seen';

  @override
  String get activityFlightAlertsCreate => 'Create';

  @override
  String flightsAlertBelowBy(String amount) {
    return '−$amount under your price';
  }

  @override
  String get flightsAlertAtYourPrice => 'at your price';

  @override
  String flightsAlertMaxShort(String price) {
    return 'max $price';
  }

  @override
  String flightsAlertResultHit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flights under your price',
      one: '1 flight under your price',
    );
    return '$_temp0';
  }

  @override
  String get flightsAlertResultHitNoCount => 'Under your price';

  @override
  String flightsAlertCheckedAgo(String ago) {
    return 'checked $ago';
  }

  @override
  String flightsAlertResultAbove(String price) {
    return 'Best price right now, still above $price';
  }

  @override
  String get flightsAlertResultNoFlight => 'No flights found yet';

  @override
  String get flightsAlertResultPaused => 'Paused: no more checks';

  @override
  String get flightsAlertSeeOffers => 'View';

  @override
  String get flightsAlertSeeFlights => 'View flights';

  @override
  String get flightsAlertOffersTitleAll => 'Your alert\'s flights';

  @override
  String flightsAlertOffersNoneBelow(String price) {
    return 'No flights under your price yet, the cheapest is $price';
  }

  @override
  String get flightsAlertOffersAboveTitle => 'Above your price';

  @override
  String flightsAlertAboveBy(String amount) {
    return '+$amount above';
  }

  @override
  String get flightsAlertOffersTitle => 'Flights found';

  @override
  String flightsAlertOffersBanner(int count, String price) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flights under your price, cheapest at $price',
      one: '1 flight under your price, at $price',
    );
    return '$_temp0';
  }

  @override
  String flightsAlertOffersMax(String price) {
    return 'max price $price';
  }

  @override
  String get flightsAlertOffersEmptyTitle =>
      'No flights under your price right now';

  @override
  String get flightsAlertOffersEmptyBody =>
      'Prices have moved since the last check. We keep watching and will let you know as soon as a flight drops below it again.';

  @override
  String get flightsAlertOffersNoFlightTitle => 'No flights found yet';

  @override
  String get flightsAlertOffersNoFlightBody =>
      'No prices available for this route and these dates from our partners. We keep watching and will let you know as soon as a flight drops below your price.';

  @override
  String get flightsAlertOffersMoreTitle => 'More flights on Aviasales';

  @override
  String get flightsAlertOffersMoreBody =>
      'All airlines, live prices, on the first day of your period.';

  @override
  String activityFlightAlertsBelowByTicket(String amount) {
    return '−$amount\nunder your price';
  }

  @override
  String get flightsAlertOffersMoreBodyCheapest =>
      'All airlines, live prices, on the date of the cheapest flight.';

  @override
  String get flightsAlertOffersMoreBodyTomorrow =>
      'All airlines, live prices, from tomorrow.';

  @override
  String get formDraftExitTitle => 'Keep what you entered?';

  @override
  String get formDraftExitMessage =>
      'Save it as a draft to pick it up later on this phone, at the step you reached.';

  @override
  String get formDraftExitSave => 'Save draft';

  @override
  String get formDraftExitDiscard => 'Leave without saving';

  @override
  String get formDraftExitStay => 'Keep editing';

  @override
  String get formDraftSaveTooltip => 'Save as draft';

  @override
  String get formDraftSavedMessage =>
      'Draft saved. You\'ll find it next time you publish.';

  @override
  String get formDraftSaveFailedMessage =>
      'The draft couldn\'t be saved on this phone.';

  @override
  String get formDraftNothingToSaveMessage => 'Nothing to save yet.';

  @override
  String get publishCommitmentCheckboxTrip =>
      'I have read and understood my commitments as a traveler.';

  @override
  String get publishCommitmentCheckboxParcel =>
      'I have read and understood my commitments as a sender.';

  @override
  String publishCommitmentsIntro(int count) {
    return 'By posting, you agree to follow Yadony\'s terms of use. Here are the essentials, in $count points.';
  }

  @override
  String publishCommitmentLockedHint(int count) {
    return '**Scroll to the bottom** to read the $count commitments: the checkbox unlocks afterwards.';
  }

  @override
  String publishCommitmentArticle(String refs) {
    return 'Article $refs';
  }

  @override
  String get publishCommitmentReadTerms => 'Read the full terms of use';

  @override
  String get publishIntroNoCardTrip => '**No card to save** to post.';

  @override
  String get publishIntroNoPaymentParcel => '**Nothing to pay** to post.';

  @override
  String get publishCommitmentTripGroupBefore => 'Before you leave';

  @override
  String get publishCommitmentTripGroupDuring => 'During transport';

  @override
  String get publishCommitmentTripGroupMoney => 'Payment, disputes and taxes';

  @override
  String get publishCommitmentParcelGroupParcel => 'Your parcel';

  @override
  String get publishCommitmentParcelGroupHandover => 'Drop-off and delivery';

  @override
  String get publishCommitmentParcelGroupLiability => 'Liability and disputes';

  @override
  String get publishCommitmentTrip01 =>
      'Post **accurate** information: route, date, kilos, price, drop-off places.';

  @override
  String get publishCommitmentTrip02 =>
      'Read the sender\'s **full declaration** before accepting a parcel.';

  @override
  String get publishCommitmentTrip03 =>
      'Only accept **allowed contents**: refuse any item that is forbidden or needs a permit in the departure, transit or arrival country.';

  @override
  String get publishCommitmentTrip04 =>
      'Stick to the announced **date and route**. If you cancel, give back the parcels already handed over using the return code: without it, your account stays blocked.';

  @override
  String get publishCommitmentTrip05 =>
      'Carry the parcel **yourself**, without handing it to a third party.';

  @override
  String get publishCommitmentTrip06 =>
      'At drop-off, **check the contents**, scan the QR code and take the geolocated photo. Refuse any parcel that does not match.';

  @override
  String get publishCommitmentTrip07 =>
      'Scan **every step**: departure, transit, arrival. Each scan is timestamped and geolocated.';

  @override
  String get publishCommitmentTrip08 =>
      'Be **responsible for the parcel** from the departure scan until delivery is confirmed, up to the declared value.';

  @override
  String get publishCommitmentTrip09 =>
      'Hand the parcel over **to the right recipient**, in person, who confirms with their delivery code.';

  @override
  String get publishCommitmentTrip10 =>
      '**Never** ask for or accept a payment or contact outside Yadony (except cash agreed in the app).';

  @override
  String get publishCommitmentTrip11 =>
      'Pay the **Yadony fee** when the parcel is paid in cash: it is taken from your wallet or card when you accept.';

  @override
  String get publishCommitmentTrip12 =>
      'Accept that in a dispute, Yadony **decides on evidence** (scans, photos, messages, signed declaration), within 72 hours.';

  @override
  String get publishCommitmentTrip13 =>
      'Stay **courteous**: no hateful remarks, harassment or threats. Zero tolerance.';

  @override
  String get publishCommitmentTrip14 =>
      'Declare **your income**: you remain solely responsible for your taxes.';

  @override
  String get publishCommitmentTrip15 =>
      'Know that Yadony is an **intermediary**, not a carrier: it is not responsible for parcel contents or for damage during transport.';

  @override
  String get publishCommitmentParcel01 =>
      'Only send **lawful contents**, allowed in every country involved (departure, transit, arrival).';

  @override
  String get publishCommitmentParcel02 =>
      'No **forbidden item**: drugs, weapons, power banks, cash and payment instruments, gold and valuable jewellery, counterfeits, animals, official documents.';

  @override
  String get publishCommitmentParcel03 =>
      'Describe the contents and their declared value **honestly** (500 € maximum). Declare goods meant for resale.';

  @override
  String get publishCommitmentParcel04 =>
      'Attach **faithful photos** and pack carefully.';

  @override
  String get publishCommitmentParcel05 =>
      'Sign the **warning** about forbidden products: the signature is kept as proof.';

  @override
  String get publishCommitmentParcel06 =>
      'Give the recipient\'s **exact details** and tell them the parcel is coming.';

  @override
  String get publishCommitmentParcel07 =>
      'Be **present at drop-off**. The traveler may refuse a parcel that does not match: you are then refunded.';

  @override
  String get publishCommitmentParcel08 =>
      'Ask the recipient to **confirm receipt** with their code, only once the parcel has arrived.';

  @override
  String get publishCommitmentParcel09 =>
      '**Never** pay or exchange contact details outside Yadony (except cash agreed in the app).';

  @override
  String get publishCommitmentParcel10 =>
      'Bear the **customs duties and taxes**. The traveler remains free to refuse the parcel.';

  @override
  String get publishCommitmentParcel11 =>
      'Bear **sole** responsibility for any false declaration, including customs or criminal proceedings.';

  @override
  String get publishCommitmentParcel12 =>
      'Report a problem **within 48 hours** of delivery, or a parcel never delivered within 15 days of the expected date, from the app.';

  @override
  String get publishCommitmentParcel13 =>
      'Know that the **guarantee is limited**: up to 50 € per incident, within the declared value. Excluded: undeclared or forbidden contents, missing geolocated delivery photo, late disputes.';

  @override
  String get publishCommitmentParcel14 =>
      'Provide **evidence** in a dispute: 3 disputes without evidence lead to automatic suspension.';

  @override
  String get publishCommitmentParcel15 =>
      'Know that Yadony is an **intermediary**, not a carrier. Stay courteous: zero tolerance.';

  @override
  String get publishCommitmentAcceptFailed =>
      'Your agreement couldn\'t be saved. Check your connection and try again.';

  @override
  String get publishCommitmentOutdated =>
      'Your commitments have been updated. Read them again before continuing.';

  @override
  String get publishDraftsTitleTrip => 'Finish a trip you started?';

  @override
  String get publishDraftsTitleParcel => 'Finish a request you started?';

  @override
  String get publishDraftsSubtitle =>
      'Pick up a draft where you left off, or start from scratch.';

  @override
  String get publishDraftsNewTrip => 'Create a new trip';

  @override
  String get publishDraftsNewParcel => 'Create a new request';

  @override
  String publishDraftLocalStatus(int step, int total, String savedAt) {
    return 'In progress on this phone · step $step of $total · $savedAt';
  }

  @override
  String get publishDraftServerStatus => 'Complete draft, ready to publish';

  @override
  String publishDraftRoute(String from, String to) {
    return '$from to $to';
  }

  @override
  String get publishDraftNoCity => 'City to choose';

  @override
  String get tripSeriesCardTitle => 'Do you make this trip often?';

  @override
  String get tripSeriesCardBody =>
      'Pick other dates: we set up the same trip for each one, with the same cities, kilos, price and addresses.';

  @override
  String get tripSeriesCardCta => 'Make this trip recurring';

  @override
  String get tripSeriesCardHint => 'Pick other dates';

  @override
  String tripSeriesCardDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more dates added',
      one: '1 more date added',
    );
    return '$_temp0';
  }

  @override
  String get tripSeriesSheetTitle => 'When are you making this trip again?';

  @override
  String tripSeriesSheetSubtitle(String from, String to) {
    return '$from to $to, same departure time. Tap the days to add.';
  }

  @override
  String tripSeriesSourceLegend(String date) {
    return '$date: the trip you just published.';
  }

  @override
  String get tripSeriesMaxHint => '12 dates at most.';

  @override
  String get tripSeriesPrevMonth => 'Previous month';

  @override
  String get tripSeriesNextMonth => 'Next month';

  @override
  String get tripSeriesPickDates => 'Pick at least one date';

  @override
  String tripSeriesPublishCta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Publish $count trips',
      one: 'Publish 1 trip',
    );
    return '$_temp0';
  }

  @override
  String tripSeriesDraftCta(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Create $count drafts',
      one: 'Create 1 draft',
    );
    return '$_temp0';
  }

  @override
  String get tripSeriesErrorDraftLimit =>
      'Draft limit reached. Publish or delete a draft first.';

  @override
  String get tripSeriesErrorKyc =>
      'Verify your identity to publish these trips, or create drafts.';

  @override
  String get tripSeriesErrorProLimit => 'Monthly trip limit reached.';

  @override
  String get tripSeriesErrorGpProPending =>
      'Your GP Pro request is under review. You can create drafts meanwhile.';

  @override
  String get tripSeriesErrorStripe =>
      'Set up card payments to publish these trips, or create drafts.';

  @override
  String get tripSeriesErrorGeneric =>
      'These dates couldn\'t be added right now. Try again.';

  @override
  String tripSeriesBadgePublished(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips published',
      one: '1 trip published',
    );
    return '$_temp0';
  }

  @override
  String tripSeriesBadgeDrafts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drafts created',
      one: '1 draft created',
    );
    return '$_temp0';
  }

  @override
  String tripSeriesSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dates couldn\'t be added.',
      one: '1 date couldn\'t be added.',
    );
    return '$_temp0';
  }

  @override
  String get tripTemplateOfferTitle => 'Turn it into a trip template?';

  @override
  String get tripTemplateOfferBody =>
      'Next time, tap “Publish a trip” and find it ready: you\'ll just pick the date.';

  @override
  String get tripTemplateNameLabel => 'Template name';

  @override
  String get tripTemplateSaveCta => 'Save template';

  @override
  String get tripTemplateSkip => 'No thanks';

  @override
  String get tripTemplateSaved => 'Template saved';

  @override
  String get tripTemplateSaveFailed =>
      'The template couldn\'t be saved. Try again.';

  @override
  String get publishSectionDrafts => 'To finish';

  @override
  String get publishSectionTemplates => 'My templates';

  @override
  String get publishTemplatesTitle => 'Start from a template?';

  @override
  String get publishTemplatesSubtitle =>
      'Pick a template and just choose the date. Or create a new trip.';

  @override
  String get publishTemplateUse => 'Use';

  @override
  String publishDraftSeriesTitle(String from, String to, int count) {
    return '$from to $to · $count dates';
  }

  @override
  String get publishDraftSeriesStatus => 'Drafts ready to publish';

  @override
  String get flightsPassengersLabel => 'Passengers';

  @override
  String flightsPassengersAdults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adults',
      one: '1 adult',
    );
    return '$_temp0';
  }

  @override
  String flightsPassengersChildren(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count children',
      one: '1 child',
    );
    return '$_temp0';
  }

  @override
  String flightsPassengersInfants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count infants',
      one: '1 infant',
    );
    return '$_temp0';
  }

  @override
  String get flightsPassengersSheetTitle => 'Who\'s travelling?';

  @override
  String get flightsPassengersAdultsTitle => 'Adults';

  @override
  String get flightsPassengersAdultsHint => 'Aged 12 and over';

  @override
  String get flightsPassengersChildrenTitle => 'Children';

  @override
  String get flightsPassengersChildrenHint => 'Aged 2 to 11';

  @override
  String get flightsPassengersInfantsTitle => 'Infants';

  @override
  String get flightsPassengersInfantsHint => 'Under 2';

  @override
  String get flightsPassengersRules =>
      'Up to 9 passengers, one infant per adult.';

  @override
  String get flightsPassengersPriceNote =>
      'Prices shown are per adult. The final price for all passengers is shown on Aviasales.';

  @override
  String get flightsPassengersValidate => 'Done';

  @override
  String flightsPassengersDecrease(String category) {
    return '$category, one fewer';
  }

  @override
  String flightsPassengersIncrease(String category) {
    return '$category, one more';
  }

  @override
  String get flightsPricePerAdult => 'per adult';

  @override
  String flightsPriceTotalFor(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $total for $count people',
      one: '≈ $total for 1 person',
    );
    return '$_temp0';
  }

  @override
  String get flightsPriceFinalOnPartner => 'Final price on Aviasales';

  @override
  String get parcelLinkTitle => 'Parcel';

  @override
  String get parcelLinkNotLinkedTitle =>
      'This parcel isn\'t linked to your account';

  @override
  String get parcelLinkNotLinkedBody =>
      'If you need to collect it, ask the sender to add your phone number, or contact support.';

  @override
  String get parcelLinkRetry => 'Try again';

  @override
  String get assistantTranscriptYou => 'You';

  @override
  String get assistantTranscriptAssistant => 'Assistant';

  @override
  String get assistantTranscriptHeader => 'Conversation with the assistant:';

  @override
  String get assistantEscalationDefaultSubject => 'Question from the assistant';

  @override
  String get assistantTitle => 'Yadony assistant';

  @override
  String get assistantBadge => 'AI';

  @override
  String get assistantSubtitle => 'Answers questions about the app';

  @override
  String get assistantWelcome =>
      'Hello! I\'m the Yadony assistant. Ask me anything about the app: I\'ll explain and take you to the right screen.';

  @override
  String get assistantDisclaimer =>
      'I\'m an AI and I can make mistakes. I can find your parcels; for a payment or your account, a team member will answer. Don\'t share personal data.';

  @override
  String get assistantSuggestionsTitle => 'Frequent questions';

  @override
  String get assistantSuggestion1 => 'How do I send a parcel?';

  @override
  String get assistantSuggestion2 => 'How do I offer a trip?';

  @override
  String get assistantSuggestion3 => 'When is the traveller paid?';

  @override
  String get assistantSuggestion4 => 'How do I verify my identity?';

  @override
  String get assistantSuggestion5 => 'Where is my parcel?';

  @override
  String get assistantParcelChoices => 'Your parcels';

  @override
  String get assistantParcelFallback => 'Parcel';

  @override
  String get assistantParcelRoleSender => 'Your shipment';

  @override
  String get assistantParcelRoleTraveler => 'You carry it';

  @override
  String get assistantParcelRoleRecipient => 'To receive';

  @override
  String get assistantParcelStatusPending => 'Awaiting the traveler';

  @override
  String get assistantInputHint => 'Ask your question…';

  @override
  String get assistantSend => 'Send';

  @override
  String assistantGoTo(String label) {
    return 'Go to: $label';
  }

  @override
  String get assistantThumbUp => 'Helpful answer';

  @override
  String get assistantThumbDown => 'Not helpful';

  @override
  String get assistantTalkToHuman => 'Talk to a person';

  @override
  String get assistantEscalationTitle => 'Need us to look at your account?';

  @override
  String get assistantEscalationBody =>
      'The Yadony team receives your question and this conversation. You\'ll find the answer in Messages, Yadony Support.';

  @override
  String get assistantEscalate => 'Write to the team';

  @override
  String get assistantEscalationFailed =>
      'The message wasn\'t sent. Try again.';

  @override
  String get assistantError => 'I couldn\'t answer. Check your connection.';

  @override
  String get assistantRetry => 'Try again';

  @override
  String get assistantQuota =>
      'You\'ve asked a lot of questions today. Try again tomorrow, or write to the team.';

  @override
  String get assistantTyping => 'The assistant is typing';

  @override
  String get assistantMenu => 'More options';

  @override
  String get assistantReset => 'New conversation';

  @override
  String get assistantOpen => 'Open the assistant';

  @override
  String assistantQuotaWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count questions left today. After that, the team can take over.',
      one:
          'You have 1 question left today. After that, the team can take over.',
      zero:
          'That was your last question for today. Try again tomorrow, or write to the team.',
    );
    return '$_temp0';
  }

  @override
  String assistantCharCount(int count) {
    return '$count/500';
  }

  @override
  String get assistantUnavailable =>
      'The assistant isn\'t available right now. You can write to the team.';

  @override
  String get assistantHintTitle => 'A question about the app?';

  @override
  String get assistantHintBody =>
      'I\'ll guide you to the right screen. Drag me anywhere.';

  @override
  String get assistantMascotteGreeting => 'How can I help?';

  @override
  String get maintenanceTitle => 'Yadony is under maintenance';

  @override
  String get maintenanceDefaultMessage =>
      'We\'re improving the app. Please come back a little later: your parcels, trips and payments are safe.';

  @override
  String maintenanceEstimatedEnd(String time) {
    return 'Expected back around $time';
  }

  @override
  String get maintenanceAutoReopen =>
      'This page will close on its own as soon as Yadony is available again.';

  @override
  String get maintenanceRetry => 'Try again';

  @override
  String get gpProBadgeLabel => 'GP Pro';

  @override
  String get gpProBadgeSemantics =>
      'GP Pro badge, regular traveler verified by Yadony';

  @override
  String get gpProInfoTitle => 'What is a GP Pro?';

  @override
  String get gpProInfoBody =>
      'A GP Pro is a professional traveler. Their profile, with their business name and registration number, has been reviewed by the Yadony team. This badge is different from the PRO subscription and from verified identity: it is neither paid nor automatic.';

  @override
  String get gpProScreenTitle => 'GP Pro';

  @override
  String get gpProFailureTitle => 'Couldn\'t load your GP Pro status';

  @override
  String get gpProFailureBody => 'Check your connection, then try again.';

  @override
  String get gpProUnavailableTitle => 'Unavailable for now';

  @override
  String get gpProUnavailableBody =>
      'GP Pro badge applications can\'t be reached right now. Please try again later.';

  @override
  String get gpProIntroTitle => 'Become a GP Pro';

  @override
  String get gpProIntroBody =>
      'Do you carry parcels professionally? Enter your business details and apply for the GP Pro badge. The Yadony team reviews every application.';

  @override
  String get gpProKycTitle => 'Verify your identity first';

  @override
  String get gpProKycBody =>
      'The GP Pro badge is for travelers with a verified identity. Verify yours, then come back to apply.';

  @override
  String get gpProKycCta => 'Verify my identity';

  @override
  String get gpProFrequencyLabel => 'How often do you travel?';

  @override
  String get gpProFrequencyWeekly => 'Every week';

  @override
  String get gpProFrequencyTwiceAMonth => 'Twice a month';

  @override
  String get gpProFrequencyMonthly => 'Once a month';

  @override
  String get gpProFrequencyLessOften => 'Less often';

  @override
  String get gpProPiecesTitle => 'Supporting documents (optional)';

  @override
  String get gpProPiecesHint =>
      'They help the team review your application. Images only, up to 4.';

  @override
  String get gpProPiecesPrivacy =>
      'Your documents are only used to review your application. They are deleted as soon as we have decided.';

  @override
  String get gpProAddPiece => 'Add a document';

  @override
  String get gpProPieceTypeTitle => 'Which document?';

  @override
  String get gpProPieceSourceTitle => 'Add an image';

  @override
  String get gpProDocTypeBusinessRegistration =>
      'Business registration (Kbis, SIRET, NINEA, RCCM…)';

  @override
  String get gpProDocTypeTravelProof => 'Ticket or boarding pass';

  @override
  String get gpProDocTypeSocialProfile => 'Social media screenshot';

  @override
  String get gpProDocTypeOther => 'Other document';

  @override
  String get gpProPieceUploading => 'Uploading…';

  @override
  String get gpProPieceReady => 'Added';

  @override
  String get gpProPieceFailed => 'Upload failed, remove it';

  @override
  String get gpProRemovePiece => 'Remove this document';

  @override
  String get gpProSubmit => 'Send my application';

  @override
  String get gpProCancel => 'Cancel my application';

  @override
  String get gpProCancelDialogTitle => 'Cancel your application?';

  @override
  String get gpProCancelDialogBody =>
      'Your application and documents will be deleted. You can apply again later.';

  @override
  String get gpProCancelDialogConfirm => 'Cancel application';

  @override
  String get gpProCancelDialogKeep => 'Keep my application';

  @override
  String get gpProRestart => 'Apply again';

  @override
  String get gpProPendingTitle => 'Under review';

  @override
  String get gpProPendingBody =>
      'The Yadony team is reviewing your application. You\'ll be notified as soon as they decide.';

  @override
  String get gpProAwaitingKycTitle => 'Waiting for your identity';

  @override
  String get gpProAwaitingKycBody =>
      'Your application will be sent as soon as your identity is verified.';

  @override
  String get gpProActiveTitle => 'You\'re a GP Pro';

  @override
  String get gpProActiveBody =>
      'Your badge shows next to your name on your trips, your profile and your conversations.';

  @override
  String get gpProRejectedTitle => 'Declined';

  @override
  String get gpProRejectedBody =>
      'Your application wasn\'t accepted. You can apply again.';

  @override
  String get gpProRevokedTitle => 'Removed';

  @override
  String get gpProRevokedBody =>
      'The Yadony team removed your GP Pro badge. You can apply again.';

  @override
  String gpProReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get gpProSummaryFrequency => 'Frequency';

  @override
  String get gpProSummaryCommercialName => 'Business name';

  @override
  String get gpProErrorNetwork =>
      'Can\'t connect. Check your network, then try again.';

  @override
  String get gpProErrorTooManyDocuments => 'Up to 4 documents per application.';

  @override
  String get gpProErrorDocumentInvalid =>
      'This document isn\'t accepted. Send an image of 5 MB or less.';

  @override
  String get gpProErrorStorageUnavailable =>
      'Documents are temporarily unavailable. Try again later.';

  @override
  String get gpProErrorKycRequired =>
      'Verify your identity first to send your application.';

  @override
  String get gpProErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get aiFormDraftEntryTitle => 'Say it, we fill it in for you';

  @override
  String get aiFormDraftEntryBodyTrip =>
      'Describe your trip out loud. The AI prepares the form, you check it before publishing.';

  @override
  String get aiFormDraftEntryBodyPackage =>
      'Describe your parcel out loud. The AI prepares the form, you check it before publishing.';

  @override
  String get aiFormDraftEntrySubtitle => 'The AI prepares the form.';

  @override
  String get aiFormDraftEntryCta => 'Create with AI';

  @override
  String get aiConsentTitle => 'AI assistant: your consent';

  @override
  String get aiConsentIntro =>
      'The assistant and “Create with AI” rely on an artificial intelligence provider outside Yadony. Before you use them for the first time, here is what is sent to it.';

  @override
  String get aiConsentPointSent =>
      'Your question and the current conversation, or the text you dictate or type to fill in a form.';

  @override
  String get aiConsentPointParcel =>
      'If you ask about a parcel: its trip, its step and the payment status.';

  @override
  String get aiConsentPointNotSent =>
      'Never your name, phone number, email or your parcels\' tracking numbers.';

  @override
  String get aiConsentPointProvider =>
      'Current provider: Anthropic (Claude model), in the United States. Your messages are therefore transferred outside the European Union.';

  @override
  String get aiConsentPointStorage =>
      'Yadony does not keep your conversations. Do not write personal data in them.';

  @override
  String get aiConsentRefuseNote =>
      'If you decline, nothing is sent and you can still write to the Yadony team from support.';

  @override
  String get aiConsentPrivacyLink => 'Read the privacy policy';

  @override
  String get aiConsentAccept => 'Accept and continue';

  @override
  String get aiConsentDecline => 'Decline';

  @override
  String get aiFormDraftSheetTitleTrip => 'Create a trip with AI';

  @override
  String get aiFormDraftSheetTitlePackage => 'Send with AI';

  @override
  String get aiFormDraftWelcomeTrip =>
      'Tell me about your trip: where you leave from, where you are going, when, how many kilos, your price and how you want to be paid.';

  @override
  String get aiFormDraftWelcomePackage =>
      'Tell me about your parcel: from where to where, around which date, its weight, what is inside, your budget and how you pay.';

  @override
  String get aiFormDraftListening => 'Listening… tap to send';

  @override
  String get aiFormDraftLiveTranscript => 'Live transcript';

  @override
  String get aiFormDraftInputHint => 'Your answer';

  @override
  String get aiFormDraftSend => 'Send';

  @override
  String get aiFormDraftMicStart => 'Speak';

  @override
  String get aiFormDraftMicUnavailable =>
      'Turn on the microphone in settings to speak.';

  @override
  String get aiFormDraftUnderstoodTitle => 'Understood so far';

  @override
  String get aiFormDraftChipGrid => 'My prices per item';

  @override
  String get aiFormDraftChipDirect => 'Non-stop';

  @override
  String aiFormDraftChipTolerance(int days) {
    return '± $days d';
  }

  @override
  String get aiFormDraftMissingRoute => 'Route?';

  @override
  String get aiFormDraftMissingDate => 'Date?';

  @override
  String get aiFormDraftMissingTime => 'Time?';

  @override
  String get aiFormDraftMissingTransport => 'Transport?';

  @override
  String get aiFormDraftMissingCapacity => 'Kilos?';

  @override
  String get aiFormDraftMissingPrice => 'Price?';

  @override
  String get aiFormDraftMissingPayment => 'Payment?';

  @override
  String get aiFormDraftMissingWeight => 'Weight?';

  @override
  String get aiFormDraftMissingContent => 'Contents?';

  @override
  String get aiFormDraftMissingBudget => 'Budget?';

  @override
  String get aiFormDraftCorrectPrompt => 'What would you like to correct?';

  @override
  String get aiFormDraftQuestionFallback => 'Could you tell me more?';

  @override
  String get aiFormDraftReadyTitle => 'All set';

  @override
  String get aiFormDraftReadyBodyTrip =>
      'Here is your trip. I fill in the form, you check each step before publishing.';

  @override
  String get aiFormDraftReadyBodyPackage =>
      'Here is your request. I fill in the form, you check each step before publishing.';

  @override
  String get aiFormDraftTurnLimit =>
      'I will fill in what I understood, complete the rest in the form.';

  @override
  String get aiFormDraftSummaryDeparture => 'Departure';

  @override
  String get aiFormDraftSummaryDesiredDate => 'Preferred date';

  @override
  String aiFormDraftSummaryAround(String date) {
    return 'Around $date';
  }

  @override
  String aiFormDraftSummaryTolerance(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'give or take $days days',
      one: 'give or take 1 day',
      zero: 'exact date',
    );
    return '$_temp0';
  }

  @override
  String get aiFormDraftSummaryCapacity => 'Capacity';

  @override
  String get aiFormDraftSummaryPrice => 'Price';

  @override
  String get aiFormDraftSummaryGrid => 'Items';

  @override
  String get aiFormDraftSummaryGridValue => 'My prices per item';

  @override
  String get aiFormDraftSummaryPayment => 'Payment';

  @override
  String get aiFormDraftSummaryParcel => 'Parcel';

  @override
  String get aiFormDraftSummaryContent => 'Contents';

  @override
  String get aiFormDraftSummaryBudget => 'Your budget';

  @override
  String get aiFormDraftSummaryPhotoHint =>
      'Add a photo of your parcel in step 2: travelers reply faster.';

  @override
  String get aiFormDraftCorrect => 'Correct something';

  @override
  String get aiFormDraftApply => 'Fill in the form';

  @override
  String get aiFormDraftApplyPartial => 'Fill in what was understood';

  @override
  String get aiFormDraftQuotaMessage =>
      'You have used the AI a lot today. Try again tomorrow or fill in the form.';

  @override
  String get aiFormDraftDegradedMessage =>
      'The AI is not responding right now.';

  @override
  String get aiFormDraftNetworkError =>
      'Connection failed. Check your network and try again.';

  @override
  String get aiFormDraftRetry => 'Try again';

  @override
  String get aiFormDraftWarningDepartureUnknown =>
      'I did not recognize the departure city: pick it in the form.';

  @override
  String get aiFormDraftWarningArrivalUnknown =>
      'I did not recognize the arrival city: pick it in the form.';

  @override
  String get aiFormDraftWarningNoGrid =>
      'You do not have prices per item yet: I used the price per kilo.';

  @override
  String get aiFormDraftWarningCardNotConfigured =>
      'To get paid by card, finish setting up your payments. I will remind you at the Price step.';

  @override
  String get aiFormDraftWarningCardCurrency =>
      'Card is not available in this currency: choose another payment method.';

  @override
  String get aiFormDraftWarningMobileMoney =>
      'Mobile money is only available in CFA francs: I did not select it.';

  @override
  String get aiFormDraftWarningPlaneOnly =>
      'Only plane trips are available for now: the trip will be published as a plane trip.';

  @override
  String get aiFormDraftWarningBudget =>
      'This budget is outside the accepted amounts: enter it in step 3.';

  @override
  String get aiFormDraftFilledBanner =>
      'Filled in by AI. Check each field before publishing.';

  @override
  String get aiFormDraftTalkAgain => 'Talk again';

  @override
  String get assistantMicListening => 'Listening… Tap to send';

  @override
  String get assistantMicTooltipStart => 'Ask your question out loud';

  @override
  String get assistantMicTooltipStop => 'Stop and send my question';

  @override
  String get assistantMicUnavailable =>
      'Microphone unavailable: type your question.';

  @override
  String get assistantNextQuestionsTitle => 'You could also ask';

  @override
  String assistantDiscoverySemantics(String text) {
    return 'Discover in Yadony: $text';
  }

  @override
  String get mobileMoneyPayerSectionLabel => 'Paying account';

  @override
  String get mobileMoneyCountrySearchHint => 'Search a country';

  @override
  String get mobileMoneyCountryUpcoming => 'Soon';

  @override
  String get mobileMoneyCountryUpcomingSubtitle =>
      'Mobile money not available yet';

  @override
  String get mobileMoneyCountryUnavailableNotice =>
      'Meanwhile, top up by card or with a top-up code.';

  @override
  String get mobileMoneyCountryNotSupported =>
      'Mobile money is not available for this country.';

  @override
  String get mobileMoneyOperatorLabel => 'Operator';

  @override
  String mobileMoneyOperatorNumberLabel(String operator) {
    return '$operator number';
  }

  @override
  String mobileMoneyNumberRecognized(String operator) {
    return '$operator number recognised';
  }

  @override
  String mobileMoneyOperatorSwitched(String operator) {
    return 'This is a $operator number: the operator was changed.';
  }

  @override
  String get mobileMoneyNumberUnrecognized =>
      'No operator in this country recognises this number.';

  @override
  String get mobileMoneyRecognitionFailed =>
      'We can\'t check this number right now.';

  @override
  String get mobileMoneyOperatorNotAccepted => 'Not accepted';

  @override
  String mobileMoneyNumberOperatorNotAccepted(String operator) {
    return 'This is a $operator number, which this traveler does not accept.';
  }

  @override
  String mobileMoneyCountryOtherCurrency(String currency) {
    return 'This payment is in $currency';
  }

  @override
  String get mobileMoneyPayerHelper => 'Yours or a relative\'s.';

  @override
  String get mobileMoneyPayParcelTitle => 'Pay for the parcel';

  @override
  String get mobileMoneyPaySupplementTitle => 'Pay the extra charge';

  @override
  String get mobileMoneyPayAmendmentTitle => 'Pay for the parcel edit';

  @override
  String get mobileMoneyExpiredAmendment =>
      'This edit can no longer be paid: the request expired or was closed. The parcel stays as it was.';

  @override
  String get amendmentPaidSnackbar => 'Edit paid';

  @override
  String amendmentPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String get mobileMoneyOverdueBody =>
      'If you still approve within the next few minutes, your payment will go through.';

  @override
  String get mobileMoneyPaymentFailedTitle => 'Payment not completed';

  @override
  String get mobileMoneyPaidToTravelerLabel => 'Paid to the traveler';

  @override
  String get mobileMoneyPaidToTravelerValue => 'On delivery';

  @override
  String mobileMoneyOperatorAlreadyAdded(String operator) {
    return 'You already have an account with $operator.';
  }

  @override
  String mobileMoneyPayoutNumberWrongOperator(
    String operator,
    String accountOperator,
  ) {
    return 'This number belongs to $operator. Enter your $accountOperator number.';
  }

  @override
  String mobileMoneyNumberNotOperator(String operator) {
    return 'This number does not belong to $operator.';
  }

  @override
  String get walletTopupSwitchToCard => 'Top up by card';

  @override
  String get walletTopupMmRingCaption => 'to approve';

  @override
  String walletTopupMmSmsSentTitle(String number) {
    return 'SMS sent to $number';
  }

  @override
  String get walletTopupMmSmsSentBody =>
      'Open it and tap the link to approve the payment.';

  @override
  String walletTopupMmPromptTitle(String number) {
    return 'Request sent to $number';
  }

  @override
  String get walletTopupMmPromptBody =>
      'A prompt appears on your phone: approve with your PIN.';

  @override
  String get walletTopupMmGenericBody =>
      'Approve the payment on your phone (SMS or operator prompt).';

  @override
  String get walletTopupMmOverdueTitle => 'Not approved yet';

  @override
  String get walletTopupMmOverdueBody =>
      'If you still approve within the next few minutes, your balance will be credited.';

  @override
  String get walletTopupMmResend => 'Send a new request';

  @override
  String get walletTopupMmFailedTitle => 'Top-up not completed';

  @override
  String get walletTopupMmFromLabel => 'From';

  @override
  String walletTopupMmFromValue(String operator, String last2) {
    return '$operator ••$last2';
  }

  @override
  String walletTopupFromAccount(String operator, String last2) {
    return 'From $operator ••$last2';
  }

  @override
  String get walletTopupChangeAccount => 'Change';

  @override
  String walletTopupCreditedLine(String currency) {
    return 'Credited to your $currency wallet';
  }

  @override
  String walletTopupAmountBounds(String min, String max) {
    return 'Between $min and $max';
  }

  @override
  String get walletTopupFailureInsufficientBalance =>
      'Insufficient balance on your mobile money account.';

  @override
  String get walletTopupFailureNotApproved =>
      'The payment was not approved on your phone.';

  @override
  String get walletTopupFailurePayerLimit =>
      'Your operator declined the payment: payment limit reached.';

  @override
  String get walletTopupFailureInvalidNumber =>
      'This number cannot pay with mobile money.';

  @override
  String get walletTopupFailureProviderUnavailable =>
      'Your operator is unavailable right now. Please try again later.';

  @override
  String get walletTopupFailureExpired =>
      'The request expired before it was approved.';

  @override
  String get walletTopupFailureOther =>
      'The payment was declined by the operator.';

  @override
  String walletTopupCreditedLineUnchanged(String currency, String active) {
    return 'Credited to your $currency wallet. Your $active wallet stays unchanged.';
  }

  @override
  String walletTopupAmountAtLeast(String min) {
    return 'At least $min';
  }

  @override
  String walletTopupAmountAtMost(String max) {
    return 'At most $max';
  }

  @override
  String get priceGridCommissionNoticeGrid =>
      'You collect exactly your amount: the Yadony service fee is paid by the sender. For cash, you advance it from your Yadony balance and the sender pays it back in the payment.';

  @override
  String priceGridSenderWillPayMessageGrid(String paid, String fee) {
    return 'The sender will pay $paid, including $fee Yadony service fee.';
  }

  @override
  String get promoIneffectiveCommissionMinimum =>
      'This code does not change this amount';

  @override
  String get bidCreateServiceFeeLineLabel => 'Service fee';

  @override
  String get faqPaymentsCommissionAGrid =>
      'The service fee covers payment costs, support, fraud prevention and the development of the platform. It depends on the transport price and is paid by the sender. For cash, the traveler advances it from their Yadony balance and the sender pays it back in the payment. The exact amount is shown before you confirm.';

  @override
  String bidNegotiationGridLineServiceFee(String line) {
    return '$line + service fee';
  }

  @override
  String get bidNegotiationHeroServiceFeeIncluded => 'Service fee included';

  @override
  String get bidDetailRequestSupplementLabel => 'Request an extra charge';

  @override
  String get bidDetailRequestSupplementSubtitle =>
      'The parcel is worth more than agreed: the sender pays the difference';

  @override
  String get bidDetailScanBlockedSupplement =>
      'An extra charge is awaiting the sender\'s reply: scanning is blocked.';

  @override
  String get bidDetailScanBlockedSupplementCommission =>
      'Scanning is blocked until you confirm payment of your commission.';

  @override
  String get supplementRequestTitle => 'Request an extra charge';

  @override
  String get supplementRequestIntro =>
      'Doesn\'t the parcel match what was declared? Ask the sender for the difference. They pay with the same method as the parcel, or decline.';

  @override
  String get supplementRequestSuggestionsLabel => 'Suggested amounts';

  @override
  String supplementRequestSuggestionKg(String amount) {
    return '+1 kg: $amount';
  }

  @override
  String supplementRequestSuggestionItem(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String supplementRequestAmountLabel(String currency) {
    return 'Amount for you ($currency)';
  }

  @override
  String supplementRequestAmountHint(String min, String max) {
    return 'Between $min and $max';
  }

  @override
  String supplementRequestAmountOutOfRange(String min, String max) {
    return 'The amount must be between $min and $max.';
  }

  @override
  String get supplementRequestReasonLabel => 'Reason';

  @override
  String get supplementReasonGridItem => 'Item from your price list';

  @override
  String get supplementReasonGridItemHint =>
      'For example a phone declared by the kilo';

  @override
  String get supplementReasonExtraWeight => 'Heavier than declared';

  @override
  String get supplementReasonOther => 'Other reason';

  @override
  String get supplementRequestDetailsLabel => 'Details';

  @override
  String get supplementRequestDetailsHint => 'Optional: what you noticed';

  @override
  String get supplementRequestDetailsRequiredHint =>
      'Explain the difference to the sender';

  @override
  String get supplementRequestPhotoLabel => 'Parcel photo';

  @override
  String get supplementRequestPhotoHelp =>
      'Required: the sender sees it with your request.';

  @override
  String get supplementRecapNet => 'For you';

  @override
  String get supplementRecapCommission => 'Yadony service fee';

  @override
  String get supplementRecapGross => 'Paid by the sender';

  @override
  String get supplementRequestNotice =>
      'The handover scan stays blocked until the sender replies, within 2 hours. If they decline, carry the parcel at the agreed price or refuse it, with no penalty.';

  @override
  String get supplementRequestSubmit => 'Send the request';

  @override
  String supplementRequestSubmitAmount(String amount) {
    return 'Request $amount';
  }

  @override
  String get supplementRequestLoadFailed =>
      'Couldn\'t load the possible amounts.';

  @override
  String get supplementRequestSent => 'Request sent to the sender';

  @override
  String get supplementCardTitle => 'Extra charge';

  @override
  String supplementDeadline(String time) {
    return 'Reply expected by $time';
  }

  @override
  String supplementReasonWithItem(String label) {
    return 'Item: $label';
  }

  @override
  String get supplementTravelerPending => 'Waiting for the sender';

  @override
  String get supplementTravelerPendingNotice =>
      'The handover scan is blocked until they reply.';

  @override
  String get supplementTravelerPaymentPending => 'The sender is paying';

  @override
  String get supplementWithdraw => 'Withdraw the request';

  @override
  String get supplementWithdrawConfirmTitle => 'Withdraw the request?';

  @override
  String get supplementWithdrawConfirmMessage =>
      'The sender is notified and you can scan the parcel at the agreed price.';

  @override
  String get supplementWithdrawn => 'Request withdrawn';

  @override
  String get supplementTravelerDeclined =>
      'The sender declined the extra charge';

  @override
  String get supplementTravelerExpired => 'The sender didn\'t reply in time';

  @override
  String get supplementTravelerClosedHelp =>
      'Carry the parcel at the agreed price, or refuse it with no penalty.';

  @override
  String supplementTravelerPaid(String amount) {
    return 'Extra charge paid: +$amount for you';
  }

  @override
  String get supplementTravelerPaidHelp =>
      'Paid out with the parcel payment, after delivery.';

  @override
  String supplementTravelerPaidOut(String amount) {
    return 'Extra charge paid out: +$amount';
  }

  @override
  String get supplementRefunded => 'Extra charge refunded to the sender';

  @override
  String get supplementSenderPendingTitle =>
      'The traveler requests an extra charge';

  @override
  String supplementSenderAmount(String amount) {
    return '$amount more';
  }

  @override
  String get supplementSenderPendingHelp =>
      'They noticed a difference with your declaration. If you decline, they carry the parcel at the agreed price or refuse it.';

  @override
  String get supplementDecline => 'Decline the extra charge';

  @override
  String get supplementDeclineConfirmTitle => 'Decline the extra charge?';

  @override
  String get supplementDeclineConfirmMessage =>
      'The traveler may carry the parcel at the agreed price or refuse it.';

  @override
  String get supplementDeclined => 'Extra charge declined';

  @override
  String get supplementSenderDeclined => 'You declined the extra charge';

  @override
  String get supplementSenderExpired => 'The extra charge request expired';

  @override
  String supplementSenderPaid(String amount) {
    return 'Extra charge paid: $amount';
  }

  @override
  String get supplementSenderPaymentPending =>
      'Extra charge payment in progress';

  @override
  String get supplementPhotoSemantics => 'Parcel photo taken by the traveler';

  @override
  String get errorSupplementDisabledTitle => 'Extra charge unavailable';

  @override
  String get errorSupplementDisabledMessage =>
      'Extra charge requests aren\'t open yet.';

  @override
  String get errorSupplementRailUnsupportedTitle =>
      'Payment method not supported';

  @override
  String get errorSupplementRailUnsupportedMessage =>
      'An extra charge isn\'t possible yet with this parcel\'s payment method.';

  @override
  String get errorSupplementAmountOutOfRangeTitle => 'Amount out of range';

  @override
  String get errorSupplementAmountOutOfRangeMessage =>
      'This amount isn\'t accepted for an extra charge.';

  @override
  String get errorSupplementLimitReachedTitle => 'No more requests';

  @override
  String get errorSupplementLimitReachedMessage =>
      'You\'ve already made the maximum number of extra charge requests for this parcel.';

  @override
  String get errorSupplementLockedTitle => 'Departure too close';

  @override
  String get errorSupplementLockedMessage =>
      'An extra charge can no longer be requested right before departure.';

  @override
  String get errorSupplementAlreadyActiveTitle => 'Request already pending';

  @override
  String get errorSupplementAlreadyActiveMessage =>
      'An extra charge request already exists for this parcel.';

  @override
  String get errorSupplementNotPendingTitle => 'Request already handled';

  @override
  String get errorSupplementNotPendingMessage =>
      'This extra charge request no longer awaits a reply.';

  @override
  String get errorSupplementExpiredTitle => 'Request expired';

  @override
  String get errorSupplementExpiredMessage =>
      'The time to reply to this extra charge has passed.';

  @override
  String get errorSupplementNotFoundTitle => 'Extra charge not found';

  @override
  String get errorSupplementNotFoundMessage =>
      'This extra charge request no longer exists.';

  @override
  String get errorInvalidPhotoUrlTitle => 'Photo rejected';

  @override
  String get errorInvalidPhotoUrlMessage =>
      'This photo couldn\'t be saved. Please take it again.';

  @override
  String get errorHandoverSupplementPendingTitle => 'Extra charge pending';

  @override
  String get errorHandoverSupplementPendingMessage =>
      'An extra charge is awaiting the sender\'s reply. Scan the parcel once they\'ve replied.';

  @override
  String get supplementSenderRefunded => 'The extra charge was refunded to you';

  @override
  String supplementPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String get supplementPaidSnackbar => 'Extra charge paid';

  @override
  String get supplementPaymentContextLabel => 'Parcel extra charge';

  @override
  String get supplementTravelerRefundPending =>
      'Refund to the sender in progress';

  @override
  String get supplementSenderRefundPending => 'Extra charge refund in progress';

  @override
  String get supplementSenderPayHelp =>
      'Pay with the button at the bottom of the screen, or decline here.';

  @override
  String get errorSupplementPaymentProcessingTitle => 'Payment in progress';

  @override
  String get errorSupplementPaymentProcessingMessage =>
      'The extra charge payment is being processed. Check back in a few minutes.';

  @override
  String get errorSupplementPaymentCreationFailedTitle => 'Payment unavailable';

  @override
  String get errorSupplementPaymentCreationFailedMessage =>
      'We couldn\'t prepare the extra charge payment. Please try again.';

  @override
  String get errorPaymentBusyTitle => 'Payment being confirmed';

  @override
  String get errorPaymentBusyMessage =>
      'A payment is being confirmed. Please try again in a moment.';

  @override
  String get errorStripeUnavailableTitle => 'Payment service unreachable';

  @override
  String get errorStripeUnavailableMessage =>
      'The payment service is temporarily unreachable. Please try again.';

  @override
  String get supplementPaymentConfirming =>
      'Payment received, confirmation in progress. The parcel will update in a moment.';

  @override
  String get mobileMoneyExpiredSupplement =>
      'This supplement can no longer be paid: the request expired or was closed. The parcel stays at the agreed price.';

  @override
  String get supplementMobileMoneyNotConfirmed =>
      'Supplement payment not confirmed yet.';

  @override
  String get supplementSenderMobileMoneyPending =>
      'Mobile money payment for the supplement pending';

  @override
  String get supplementCommissionSourceTitle => 'Supplement service fee';

  @override
  String get supplementCommissionSourceHelp =>
      'It is taken now and given back to you if the sender declines, does not answer in time or if the parcel is not delivered. The sender hands you the total in cash.';

  @override
  String get supplementCommissionSourceWallet => 'My Yadony balance';

  @override
  String get supplementCommissionSourceWalletHint =>
      'Taken now from your balance';

  @override
  String supplementCommissionSourceWalletCurrency(String currency) {
    return 'My $currency balance';
  }

  @override
  String get supplementCommissionSourceCard => 'My service fee card';

  @override
  String get supplementCommissionSourceCardHint =>
      'Charged now, your bank may ask you to confirm';

  @override
  String get supplementCommissionUnfundedHint =>
      'Choose your card or another balance above, or top up your balance.';

  @override
  String get supplementCommissionCardMissing =>
      'No service fee card saved. Add one, or pay with your balance.';

  @override
  String get supplementCommissionRetryNotice =>
      'Your request is saved, but the service fee has not been taken yet. Try again to send it to the sender.';

  @override
  String get supplementCommissionRetry => 'Try the payment again';

  @override
  String get supplementCommissionAuthInterrupted =>
      'Bank confirmation interrupted: nothing was taken. Please try again.';

  @override
  String get supplementCommissionProcessing =>
      'Request saved: service fee payment being confirmed';

  @override
  String get supplementRecapGrossCash => 'Handed over in cash by the sender';

  @override
  String get supplementTravelerCommissionPending => 'Service fee to confirm';

  @override
  String get supplementTravelerCommissionPendingHelp =>
      'Confirm the service fee payment to send the request to the sender. Without confirmation within 30 minutes, it is cancelled at no cost.';

  @override
  String get supplementCommissionConfirm => 'Confirm the payment';

  @override
  String get supplementCommissionConfirmedSnackbar =>
      'Service fee paid: request sent to the sender';

  @override
  String get supplementTravelerCashCommissionHelp =>
      'Service fee taken. It is given back to you if the request does not go through.';

  @override
  String supplementTravelerCashPaid(String amount) {
    return 'Supplement accepted: the sender hands you $amount in cash';
  }

  @override
  String get supplementTravelerCashPaidHelp =>
      'Receive the extra amount in person when the parcel is handed over.';

  @override
  String get supplementTravelerCommissionRefunded =>
      'The supplement service fee has been given back to you.';

  @override
  String get supplementTravelerCommissionRefundPending =>
      'The supplement service fee will be given back to you shortly.';

  @override
  String get supplementTravelerCancelled => 'Supplement request cancelled';

  @override
  String get supplementTravelerCancelledNoCharge =>
      'Nothing was taken from your balance or your card.';

  @override
  String get supplementTravelerCashRefunded =>
      'Parcel not delivered: give the extra cash back to the sender';

  @override
  String supplementCashAccept(String amount) {
    return 'Accept $amount';
  }

  @override
  String get supplementSenderCashHelp =>
      'Accept with the button at the bottom of the screen, then hand the extra amount in cash to the traveler, or decline here.';

  @override
  String get supplementCashConfirmTitle => 'Accept the supplement';

  @override
  String supplementCashConfirmMessage(String amount) {
    return 'You will hand $amount in cash to the traveler, in person, when the parcel is handed over.';
  }

  @override
  String get supplementCashConfirmHelp =>
      'The handover scan is unlocked as soon as you agree. Nothing is paid in the app.';

  @override
  String supplementCashConfirmButton(String amount) {
    return 'I will hand over $amount in cash';
  }

  @override
  String supplementCashAcceptedSnackbar(String amount) {
    return 'Supplement accepted: hand $amount in cash to the traveler';
  }

  @override
  String supplementSenderCashPaid(String amount) {
    return 'Supplement accepted: $amount to hand over in cash';
  }

  @override
  String get supplementSenderCashRefunded =>
      'Parcel not delivered: the traveler gives the extra cash back to you';

  @override
  String get walletTxTypeSupplementCommission => 'Supplement service fee';

  @override
  String get walletTxTypeSupplementCommissionRefund =>
      'Supplement service fee refunded';

  @override
  String get walletTxTypeOther => 'Balance movement';

  @override
  String get errorSupplementCommissionUnfundedTitle => 'Insufficient balance';

  @override
  String get errorSupplementCommissionUnfundedMessage =>
      'Your balance does not cover the supplement service fee. Top it up or pay by card.';

  @override
  String get errorSupplementCommissionCardDeclinedTitle => 'Card declined';

  @override
  String get errorSupplementCommissionCardDeclinedMessage =>
      'Your service fee card was declined: nothing was taken and the request is cancelled.';

  @override
  String get errorSupplementCommissionChargeFailedTitle =>
      'Service fee not taken';

  @override
  String get errorSupplementCommissionChargeFailedMessage =>
      'The service fee charge did not go through. Please try again.';

  @override
  String get errorCommissionMethodMissingTitle => 'No service fee card';

  @override
  String get errorCommissionMethodMissingMessage =>
      'Save a service fee card, or pay with your balance.';

  @override
  String get errorFundingCurrencyInvalidTitle => 'Currency not supported';

  @override
  String get errorFundingCurrencyInvalidMessage =>
      'This wallet cannot pay the service fee. Choose another one.';

  @override
  String get mobileMoneyPayoutAccountsSectionLabel => 'Your accounts';

  @override
  String get mobileMoneyPayoutAccountAdd => 'Add an account';

  @override
  String get mobileMoneyPayoutAccountChangeNumber => 'Change number';

  @override
  String get mobileMoneyPayoutAccountRemove => 'Remove';

  @override
  String mobileMoneyPayoutAccountActions(String operator) {
    return '$operator account options';
  }

  @override
  String mobileMoneyPayoutAccountsRule(String operators) {
    return 'Senders pay you with $operators. You receive the money on the account of the same network.';
  }

  @override
  String mobileMoneyPayoutAccountsSuggested(String operators) {
    return 'You also accepted $operators on the same number. Add an account for each one to get paid on the right network.';
  }

  @override
  String get mobileMoneyPayoutAccountsEmpty =>
      'Add the mobile money account that will receive your earnings. It can differ from your Yadony number.';

  @override
  String get mobileMoneyPayoutAccountGone =>
      'This account has already been removed.';

  @override
  String get mobileMoneyPayoutSectionLabel => 'Receiving account';

  @override
  String get mobileMoneyOperatorAdded => 'Added';

  @override
  String get mobileMoneyPayoutReviewTitle => 'Is this your number?';

  @override
  String get mobileMoneyPayoutReviewBody =>
      'Your earnings will be sent here. One wrong digit and the money goes to someone else.';

  @override
  String mobileMoneyPayoutReviewOperatorCountry(
    String operator,
    String country,
  ) {
    return '$operator · $country';
  }

  @override
  String get mobileMoneyPayoutReviewConfirm => 'Yes, it\'s my number';

  @override
  String get mobileMoneyPayoutReviewEdit => 'Edit';

  @override
  String mobileMoneyPayoutRemoveTitle(String operator) {
    return 'Remove $operator?';
  }

  @override
  String mobileMoneyPayoutRemoveBody(String operator) {
    return 'Senders will no longer be able to pay you with $operator.';
  }

  @override
  String get mobileMoneyPayoutRemoveConfirm => 'Remove this account';

  @override
  String mobileMoneyPayoutLockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count parcels are still waiting for their payout on this account.',
      one: '1 parcel is still waiting for its payout on this account.',
    );
    return '$_temp0';
  }

  @override
  String get mobileMoneyPayoutLockedHint =>
      'You can remove it or change its number once the payout has arrived.';

  @override
  String get mobileMoneyPayoutLockedConfirm => 'Got it';

  @override
  String demandesTripFilterLabel(String route) {
    return 'Trip: $route';
  }

  @override
  String get demandesTripFilterFallback => 'This trip';

  @override
  String get demandesTripFilterClear => 'Show all requests';

  @override
  String get demandesTripEmptyPendingTitle =>
      'No requests to review for this trip';

  @override
  String get demandesTripEmptyDescription =>
      'Requests received for this trip will show up here.';

  @override
  String tripTimeInCity(String time, String city) {
    return '$time, $city time';
  }

  @override
  String tripTimeInCityElided(String time, String city) {
    return '$time, $city time';
  }

  @override
  String get listingHandoverClosedBadge => 'Drop-off closed';

  @override
  String get listingHandoverClosedMessage =>
      'The parcel drop-off deadline has passed: this trip no longer accepts requests.';

  @override
  String get similarTripsTitle => 'Other listings on this route';

  @override
  String get similarTripsSubtitle =>
      'These trips do not exactly match your criteria.';

  @override
  String get similarTripsNoExactMatch => 'No trip exactly matches your search.';

  @override
  String unmetDate(String requested, String actual) {
    return 'Departs on $actual instead of $requested';
  }

  @override
  String unmetMinKg(String requested, String actual) {
    return '$actual kg available instead of $requested';
  }

  @override
  String unmetMaxKg(String requested, String actual) {
    return '$actual kg available, more than the $requested kg wanted';
  }

  @override
  String unmetTransport(String requested, String actual) {
    return 'Transport: $actual (requested: $requested)';
  }

  @override
  String unmetMinRating(String requested, String actual) {
    return 'Rated $actual instead of $requested minimum';
  }

  @override
  String unmetContentType(String requested) {
    return 'Does not accept: $requested';
  }

  @override
  String get unmetRadius => 'Outside the chosen pickup area';

  @override
  String unmetWeekend(String actual) {
    return 'Departs on a $actual (not a weekend)';
  }

  @override
  String get unmetUrgent => 'Departure outside the urgent window';

  @override
  String get unmetGpPro => 'Traveler is not a GP Pro';

  @override
  String get unmetGeneric => 'Does not match one of your criteria';

  @override
  String get openListingsTitle => 'Ongoing';

  @override
  String get openListingsFilterAll => 'All';

  @override
  String get openListingsFilterTrips => 'Trips';

  @override
  String get openListingsFilterRequests => 'Requests';

  @override
  String get openListingsEmpty => 'Nothing ongoing right now.';

  @override
  String openListingsPostedAgo(String when) {
    return 'Posted $when';
  }

  @override
  String get openListingsCollapseLabel => 'Collapse the section';

  @override
  String get openListingsExpandLabel => 'Expand the section';

  @override
  String get profilePublicRatingTapSemantics => 'See reviews';

  @override
  String get errorAmendmentDisabledTitle => 'Edit unavailable';

  @override
  String get errorAmendmentDisabledMessage =>
      'Editing parcels isn\'t available right now.';

  @override
  String get errorAmendmentNotEligibleTitle => 'Edit not possible';

  @override
  String get errorAmendmentNotEligibleMessage =>
      'This parcel can no longer be edited.';

  @override
  String get errorAmendmentAlreadyOpenTitle => 'Request already pending';

  @override
  String get errorAmendmentAlreadyOpenMessage =>
      'An edit to this parcel is already awaiting a reply.';

  @override
  String get errorAmendmentLimitReachedTitle => 'No more edits allowed';

  @override
  String get errorAmendmentLimitReachedMessage =>
      'This parcel has reached the maximum number of edits.';

  @override
  String get errorAmendmentRailUnavailableTitle => 'Payment method unavailable';

  @override
  String get errorAmendmentRailUnavailableMessage =>
      'This payment method is no longer offered for this edit. Please choose another one.';

  @override
  String get errorAmendmentAmountOutOfRangeTitle => 'Amount not accepted';

  @override
  String get errorAmendmentAmountOutOfRangeMessage =>
      'The amount of this edit isn\'t accepted.';

  @override
  String get errorAmendmentCapacityUnavailableTitle => 'Not enough room left';

  @override
  String get errorAmendmentCapacityUnavailableMessage =>
      'The trip no longer has enough free kilos for this edit.';

  @override
  String get errorAmendmentEmptyTitle => 'Nothing to add';

  @override
  String get errorAmendmentEmptyMessage =>
      'Add some kilos or at least one item before sending the request.';

  @override
  String get errorAmendmentItemUnknownTitle => 'Item not found';

  @override
  String get errorAmendmentItemUnknownMessage =>
      'One of the chosen items is no longer in the price grid.';

  @override
  String get errorAmendmentExpiredTitle => 'Request expired';

  @override
  String get errorAmendmentExpiredMessage =>
      'The time to reply to this edit has passed.';

  @override
  String get errorAmendmentPaymentInProgressTitle => 'Payment in progress';

  @override
  String get errorAmendmentPaymentInProgressMessage =>
      'The payment for this edit is being confirmed. Please wait a moment.';

  @override
  String get errorAmendmentCaptureFailedTitle => 'Payment not collected';

  @override
  String get errorAmendmentCaptureFailedMessage =>
      'The payment couldn\'t be collected. Nothing was charged and the request is cancelled.';

  @override
  String get errorAmendmentCommissionUnfundedTitle => 'Insufficient balance';

  @override
  String get errorAmendmentCommissionUnfundedMessage =>
      'Your balance doesn\'t cover the Yadony commission for this edit. Top it up to accept.';

  @override
  String get errorAmendmentNotFoundTitle => 'Edit not found';

  @override
  String get errorAmendmentNotFoundMessage => 'This edit no longer exists.';

  @override
  String get errorHandoverAmendmentPendingTitle => 'Edit pending';

  @override
  String get errorHandoverAmendmentPendingMessage =>
      'An edit to the parcel is awaiting the traveler\'s reply. Scan the parcel once they\'ve replied.';

  @override
  String get errorHandoverSenderNoShowPendingTitle => 'Handover blocked';

  @override
  String get errorHandoverSenderNoShowPendingMessage =>
      'Your absence report is being reviewed by the Yadony team: the handover is waiting for its decision. Contact support if the sender did show up.';

  @override
  String get bidDetailSenderHandoverBlockedByNoShow =>
      'The Yadony team is reviewing the dispute: the handover is waiting for its decision.';

  @override
  String get errorNoShowAlreadyDecidedTitle => 'Report already handled';

  @override
  String get errorNoShowAlreadyDecidedMessage =>
      'This report has already been handled.';

  @override
  String get amendmentEntryButton => 'Add kilos or items';

  @override
  String get amendmentSheetTitle => 'Edit my parcel';

  @override
  String amendmentSheetKgLabel(String price, String free) {
    return 'Extra kilos · $price/kg · $free kg free';
  }

  @override
  String amendmentSheetKgValue(String kg) {
    return '+$kg kg';
  }

  @override
  String amendmentSheetItemsLabel(String name) {
    return '$name\'s price grid items';
  }

  @override
  String get amendmentSheetPayLabel => 'Pay the difference by';

  @override
  String get amendmentRailCard => 'Card';

  @override
  String get amendmentRailMobileMoney => 'Mobile money';

  @override
  String get amendmentRailCash => 'Cash';

  @override
  String get amendmentCashNoteCardParcel =>
      'Your parcel stays paid by card. Only the difference is settled in cash, in person at handover.';

  @override
  String get amendmentTotalLabel => 'To pay in addition';

  @override
  String amendmentSubmitCard(String amount) {
    return 'Block $amount and send';
  }

  @override
  String amendmentSubmit(String name) {
    return 'Send the request to $name';
  }

  @override
  String get amendmentSenderTitle => 'Parcel edit';

  @override
  String amendmentSenderPendingStatus(String name) {
    return 'Waiting for $name';
  }

  @override
  String get amendmentSenderPendingLine => 'On top, in cash at handover';

  @override
  String amendmentSenderPendingDeadline(
    String deadline,
    String hours,
    String kg,
  ) {
    return 'Reply expected before $deadline ($hours h). With no reply, the request is cancelled and your parcel stays at $kg.';
  }

  @override
  String get amendmentCancelButton => 'Cancel my request';

  @override
  String amendmentSenderRefusedStatus(String name) {
    return '$name didn\'t accept the edit';
  }

  @override
  String amendmentSenderRefusedBody(String kg) {
    return 'Your parcel stays at $kg, at the planned price. Nothing more is asked of you.';
  }

  @override
  String amendmentSenderAcceptedStatus(String name) {
    return 'Edit accepted by $name';
  }

  @override
  String amendmentSenderAcceptedBody(String summary) {
    return 'Your parcel is now $summary.';
  }

  @override
  String get amendmentPaymentTitle => 'Payment';

  @override
  String amendmentPaymentInitial(String method) {
    return 'Original parcel · $method';
  }

  @override
  String amendmentPaymentAmendment(String method) {
    return 'Edit · $method';
  }

  @override
  String get amendmentPaymentPendingBadge => 'Pending';

  @override
  String get amendmentPaymentTotal => 'Parcel total';

  @override
  String get amendmentPaymentHeldByCard => 'Paid by card, held until delivery';

  @override
  String get amendmentPaymentHeldOnline => 'Paid online, held until delivery';

  @override
  String amendmentLineSupplement(String method) {
    return 'Price supplement · $method';
  }

  @override
  String amendmentPaymentCashToHand(String name) {
    return 'Cash to hand over to $name';
  }

  @override
  String amendmentTravelerInviteStatus(String name) {
    return '$name wants to enlarge their parcel';
  }

  @override
  String amendmentTravelerDeadline(String deadline, String hours) {
    return 'Reply before $deadline · $hours h';
  }

  @override
  String get amendmentTravelerForYou => 'For you on top';

  @override
  String amendmentTravelerCashNote(
    String name,
    String amount,
    String commission,
  ) {
    return 'Paid in cash by $name at handover: $amount. If you accept, the Yadony commission of $commission is taken from your balance.';
  }

  @override
  String amendmentAccept(String amount) {
    return 'Accept ($amount)';
  }

  @override
  String get amendmentDecline => 'Decline';

  @override
  String get amendmentNotBrought => 'The extra kilos aren\'t here';

  @override
  String get amendmentGainTitle => 'What you receive';

  @override
  String amendmentGainInitial(String method) {
    return 'Original request · $method';
  }

  @override
  String amendmentGainAmendment(String method) {
    return 'Edit · $method';
  }

  @override
  String get amendmentGainTotal => 'Total for you';

  @override
  String get amendmentGainPaidOut => 'Paid to your account after delivery';

  @override
  String amendmentGainCashDue(String elide, String name) {
    String _temp0 = intl.Intl.selectLogic(elide, {'yes': '', 'other': ''});
    return 'To collect in cash from $_temp0$name';
  }

  @override
  String get amendmentLineMethodCard => 'card';

  @override
  String get amendmentLineMethodMobileMoney => 'mobile money';

  @override
  String get amendmentLineMethodCash => 'cash';

  @override
  String get amendmentLineMethodUnknown => 'other method';

  @override
  String amendmentGainCommissionNote(String amount) {
    return 'including $amount Yadony commission, already taken from your balance';
  }

  @override
  String amendmentGainHandoverNote(String amount) {
    return 'At handover, collect $amount in cash before scanning the parcel QR code.';
  }

  @override
  String get amendmentPaymentContextLabel => 'Parcel edit';

  @override
  String amendmentSheetKgLabelOpen(String price) {
    return 'Extra kilos · $price/kg';
  }

  @override
  String get amendmentSheetLoadFailed => 'Couldn\'t load the edit options.';

  @override
  String get amendmentQuantityLess => 'Fewer';

  @override
  String get amendmentQuantityMore => 'More';

  @override
  String amendmentSentSnackbar(String name) {
    return 'Request sent to $name';
  }

  @override
  String get amendmentSenderPendingLineCard => 'Extra, held on your card';

  @override
  String get amendmentSenderPendingLineMobileMoney =>
      'Extra, to pay with mobile money';

  @override
  String get amendmentSenderPayNow =>
      'Pay now for the change to be taken into account.';

  @override
  String amendmentSenderExpiredStatus(String name) {
    return '$name didn\'t reply in time';
  }

  @override
  String get amendmentSenderCancelledStatus => 'Request cancelled';

  @override
  String get amendmentSenderCaptureFailedStatus =>
      'The payment for the change failed';

  @override
  String get amendmentCancelConfirmTitle => 'Cancel your request?';

  @override
  String get amendmentCancelConfirmMessage =>
      'Your parcel stays as it is. Any amount held on your card is released.';

  @override
  String get amendmentCancelledSnackbar => 'Request cancelled';

  @override
  String amendmentTravelerCardNote(String name, String amount) {
    return 'Paid by card by $name: $amount. Paid out to your account after delivery.';
  }

  @override
  String amendmentTravelerMobileMoneyNote(String name, String amount) {
    return '$name will pay $amount by mobile money once you accept.';
  }

  @override
  String amendmentTravelerWaitingPayment(String name) {
    return 'Waiting for $name to pay';
  }

  @override
  String get amendmentTravelerCommissionPending => 'Commission being confirmed';

  @override
  String get amendmentTravelerAcceptedStatus => 'Change accepted';

  @override
  String get amendmentTravelerAcceptedBody =>
      'Collect the extra kilos at handover. If they aren\'t there, say so before scanning the QR.';

  @override
  String get amendmentTravelerDeclinedStatus => 'You declined the change';

  @override
  String get amendmentTravelerExpiredStatus => 'Change expired';

  @override
  String amendmentTravelerCancelledStatus(String name) {
    return '$name cancelled the request';
  }

  @override
  String get amendmentTravelerClosedStatus => 'Change not secured';

  @override
  String get amendmentTravelerParcelWeight => 'Parcel weight';

  @override
  String amendmentTravelerParcelWeightValue(String from, String to) {
    return '$from → $to kg';
  }

  @override
  String get amendmentAcceptedSnackbar => 'Change accepted';

  @override
  String get amendmentDeclinedSnackbar => 'Change declined';

  @override
  String get amendmentDeclineConfirmTitle => 'Decline the change?';

  @override
  String get amendmentDeclineConfirmMessage =>
      'The parcel keeps its original kilos and price.';

  @override
  String get amendmentNotBroughtConfirmTitle => 'The extra kilos aren\'t here?';

  @override
  String get amendmentNotBroughtConfirmMessage =>
      'The change will be cancelled and the sender refunded. The parcel stays at its original weight.';

  @override
  String get amendmentNotBroughtSnackbar =>
      'Change cancelled, the sender is refunded';

  @override
  String get amendmentScanBlocked =>
      'A change is waiting for your reply: scanning is blocked.';

  @override
  String get amendmentScanBlockedSender =>
      'A change is waiting on the sender: scanning is on hold.';

  @override
  String get amendmentCommissionAuthInterrupted =>
      'Confirmation interrupted, try accepting again.';

  @override
  String amendmentSenderNotBroughtStatus(String name) {
    return '$name reported the extra kilos weren\'t there';
  }

  @override
  String amendmentSenderBodyCardReleased(String kg) {
    return 'Your parcel stays at $kg. The amount held on your card is released.';
  }

  @override
  String amendmentSenderRefundBody(String kg) {
    return 'Your parcel stays at $kg. The change is refunded to your payment method.';
  }

  @override
  String get amendmentSenderRefundPendingStatus =>
      'Refund of the change in progress';

  @override
  String get amendmentSenderRefundedStatus => 'Change refunded';

  @override
  String get amendmentTravelerCommissionPendingHelp =>
      'Your acceptance isn\'t final yet: the Yadony commission must be confirmed before the deadline.';

  @override
  String get amendmentCommissionFinalize => 'Finalize the commission';

  @override
  String get amendmentCommissionProcessingSnackbar =>
      'Commission being processed, the change will be confirmed once it clears.';

  @override
  String amendmentTravelerCashNoteNoCommission(String name, String amount) {
    return 'Paid in cash by $name at handover: $amount.';
  }

  @override
  String amendmentDeadlineFormat(String date, String time) {
    return '$date at $time';
  }

  @override
  String get walletBalancesButtonTooltip => 'My balances';

  @override
  String get walletBalancesSheetTitle => 'My balances';

  @override
  String get walletBalancesSheetHint =>
      'Each balance stays in its own currency: nothing is converted. The total\'s currency is also the one used for your card top-ups and your new listings. Your ongoing shipments do not change.';

  @override
  String get walletBalancesTotalBadge => 'total currency';

  @override
  String get walletBalancesUseForTotal => 'Use for the total';

  @override
  String walletBalancesEquivalent(String amount) {
    return '≈ $amount at today\'s rate';
  }

  @override
  String walletBalancesChangeWarning(String currency, String amount) {
    return 'The total will be calculated in $currency: about $amount at today\'s rate. Your balances do not change. Rates can vary from one day to the next.';
  }

  @override
  String walletBalancesChangeWarningNoAmount(String currency) {
    return 'The total will be calculated in $currency, at today\'s rate. Your balances do not change. Rates can vary from one day to the next.';
  }

  @override
  String walletBalancesConfirm(String currency) {
    return 'Calculate the total in $currency';
  }

  @override
  String walletHeroTotalInLabel(String code) {
    return 'Estimated total ($code)';
  }

  @override
  String walletTxSourceNote(String amount) {
    return 'for $amount';
  }

  @override
  String walletShortfallAllWallets(String amount) {
    return 'All your wallets together cover $amount';
  }

  @override
  String walletShortfallStillMissing(String missing) {
    return 'You\'re still short $missing';
  }

  @override
  String walletShortfallExcludedFrozen(String currency) {
    return 'The $currency wallet is not counted: a refund is in progress';
  }

  @override
  String walletShortfallExcludedRate(String currency) {
    return 'The $currency wallet is not counted: today\'s rate is unavailable';
  }

  @override
  String get commissionAllocationTitle => 'How your fee will be paid';

  @override
  String commissionAllocationIntro(String amount) {
    return 'Service fee: $amount. It will be taken as follows:';
  }

  @override
  String commissionAllocationLine(String wallet, String amount) {
    return '$wallet wallet: $amount';
  }

  @override
  String commissionAllocationConverted(
    String covered,
    String unit,
    String rate,
  ) {
    return 'For $covered, at today\'s rate: $unit = $rate';
  }

  @override
  String get commissionAllocationNote =>
      'Converted at today\'s rate, with no margin. Indicative: the actual charge may be lower, never higher.';

  @override
  String get commissionAllocationConfirm => 'Accept and pay';

  @override
  String get trackingConsentTitle => 'Share your trip progress?';

  @override
  String get trackingConsentIntro =>
      'When you carry a parcel, its sender can follow the progress of your journey.';

  @override
  String get trackingConsentPointApproximate =>
      'They see the nearest city and how far along the trip is, never your exact position.';

  @override
  String get trackingConsentPointOptional =>
      'It is optional: if you decline, nothing changes for your parcels.';

  @override
  String get trackingConsentPointWhileUsing =>
      'Yadony only uses your location while the app is open.';

  @override
  String get trackingConsentChangeLater =>
      'You can change your mind at any time in the privacy settings.';

  @override
  String get trackingConsentAccept => 'Allow';

  @override
  String get trackingConsentDecline => 'Not now';

  @override
  String get trackingConsentSettingsSection => 'Trip tracking';

  @override
  String get trackingConsentSettingsLabel => 'Share my trip progress';

  @override
  String get trackingConsentSettingsSubtitle =>
      'The sender sees the nearest city and the progress, never the exact position.';

  @override
  String get trackingConsentSettingsOffSnackbar =>
      'Sharing turned off. Location permission can still be changed in your phone settings.';

  @override
  String get trackingConsentSettingsOpenSystemSnackbar =>
      'Location is denied in your phone. Allow it in system settings to turn sharing on.';

  @override
  String get tripSummaryEarningsLabel => 'Estimated earnings';

  @override
  String get tripSummaryEarningsNote =>
      'Paid out after each parcel is delivered.';

  @override
  String get tripDepartButton => 'I\'m leaving';

  @override
  String get tripDepartConfirmedSnackbar => 'Noted, have a safe trip!';

  @override
  String get tripTodoRequestsTitle => 'Requests to review';

  @override
  String tripTodoRequestsSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests are waiting for your reply',
      one: 'One request is waiting for your reply',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDepartSummary => 'Confirm that your trip has started';

  @override
  String get tripTodoDepartIntro =>
      'Confirm your departure: your senders see that the trip is underway.';

  @override
  String get tripTodoCardReadySummary => 'Accept cards on this trip too';

  @override
  String get tripTodoCardActivateSummary =>
      'Get more parcels with card payments';

  @override
  String get tripStatusFullMessage =>
      'Trip full: no more requests can come in. You can reschedule the departure. To cancel, contact support.';

  @override
  String get tripStatusFullNoRescheduleMessage =>
      'Trip full: no more requests can come in. To cancel, contact support.';

  @override
  String get tripStatusArrivedMessage =>
      'Trip arrived: your parcels are waiting for their recipients.';

  @override
  String get tripStatusCancelledMessage =>
      'Trip canceled. Parcels already handed over follow the return procedure.';

  @override
  String get tripStatusRemovedMessage =>
      'This trip was removed by the Yadony team.';

  @override
  String get travelerTrackingBadgeEnRoute => 'On the way';

  @override
  String get travelerTrackingBadgeArrived => 'Arrived';

  @override
  String get travelerTrackingBadgeNotActivated =>
      'Tracking not turned on by the traveler';

  @override
  String travelerTrackingBadgeStale(String age) {
    return 'Last position $age';
  }

  @override
  String get travelerTrackingNotActivatedHint =>
      'The traveler has not turned on sharing of their approximate position.';

  @override
  String travelerTrackingNearCity(String city) {
    return 'Near $city';
  }

  @override
  String travelerTrackingUpdated(String age) {
    return 'Updated $age';
  }

  @override
  String travelerTrackingProgressPct(int pct) {
    return '$pct%';
  }

  @override
  String travelerTrackingProgressSemantics(int pct) {
    return 'Trip progress: $pct%';
  }

  @override
  String get travelerTrackingNow => 'Now';

  @override
  String travelerTrackingLastPosition(String age) {
    return 'Last position, $age';
  }

  @override
  String get travelerTrackingOpenTimeline => 'See all steps and photos';

  @override
  String travelerTrackingAgoDays(int days) {
    return '$days d ago';
  }

  @override
  String get errorWalletTopupAboveMaxTitle => 'Amount too high';

  @override
  String get errorWalletTopupAboveMaxMessage =>
      'A card top-up is limited to €1,000, or the equivalent in your wallet currency. Choose a smaller amount.';

  @override
  String get errorWalletDisputeHoldTitle => 'Balance blocked';

  @override
  String get errorWalletDisputeHoldMessage =>
      'A card top-up in this currency is being disputed with the bank. The balance stays blocked until the dispute ends. Contact support.';

  @override
  String get errorWalletExternalRefundHoldTitle => 'Balance blocked';

  @override
  String get errorWalletExternalRefundHoldMessage =>
      'A top-up in this currency was already refunded to your card. The balance stays blocked while the team settles it. Contact support.';

  @override
  String get walletTxTypeTopupDisputed => 'Disputed top-up';

  @override
  String get walletTxTypeTopupDisputeReversed =>
      'Dispute closed in your favour';

  @override
  String get tripTileItinerary => 'Route and places';

  @override
  String get tripTilePayments => 'Payments';

  @override
  String get tripTileConditions => 'Conditions';

  @override
  String get tripTilePoster => 'Poster';

  @override
  String get tripTileArrival => 'Arrival';

  @override
  String tripTileItineraryPickup(String place) {
    return 'Drop-off: $place';
  }

  @override
  String tripTileItineraryDelivery(String place) {
    return 'Pickup: $place';
  }

  @override
  String tripTileConditionsAccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count types accepted',
      one: '1 type accepted',
    );
    return '$_temp0';
  }

  @override
  String tripTileConditionsRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count types refused',
      one: '1 type refused',
    );
    return '$_temp0';
  }

  @override
  String get tripTilePosterSubtitle => 'Share the trip';

  @override
  String get tripTilePosterIntro =>
      'Your trip as an image, with a link and a caption ready to send on WhatsApp or social media.';

  @override
  String get tripTileArrivalEmpty =>
      'No pickup instructions yet. Tell recipients where and when to collect their parcel.';

  @override
  String get tripTilePaymentsNetworksTitle => 'Mobile money networks';

  @override
  String tripTilePaymentsCashOnlyNote(String section) {
    return 'This trip only accepts cash. To add card payments, see “$section”.';
  }

  @override
  String get tripTileArrivalEditButton => 'Edit instructions';

  @override
  String get tripSectionYourTrip => 'Your trip';

  @override
  String get tripOwnerMenuTooltip => 'Trip options';

  @override
  String get tripMenuEditSubtitle =>
      'Cities, dates, kilos, price and conditions';

  @override
  String get tripMenuRecurringSubtitle => 'The same trip on other dates';

  @override
  String get tripMenuSaveTemplate => 'Save as template';

  @override
  String get tripMenuSaveTemplateSubtitle =>
      'To publish it again in a few taps';

  @override
  String get tripMenuDeleteSubtitle => 'The trip disappears from your trips';

  @override
  String get tripMenuArrivalReadSubtitle => 'What recipients see';

  @override
  String tripDirectRequestLabel(int count) {
    return 'Request 1 of $count';
  }

  @override
  String tripDirectRequestSeeAll(int count) {
    return 'See all $count requests';
  }

  @override
  String get tripParcelsLineInTransit => 'in transit';

  @override
  String tripParcelsLineTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
      zero: 'No parcels',
    );
    return '$_temp0';
  }

  @override
  String get tripParcelsSearchHint => 'Search parcels, names, tracking';

  @override
  String tripParcelsSearchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels found',
      one: '1 parcel found',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsSearchEmpty(String query) {
    return 'No parcel matches “$query”';
  }

  @override
  String get tripParcelsSearchClear => 'Clear search';

  @override
  String get tripActivityRequestsEmpty => 'No requests to review for now.';

  @override
  String get tripActivityParcelsOpenList => 'Open parcel list';

  @override
  String get tripGainOnlineLabel => 'Online';

  @override
  String get tripGainCashLabel => 'In cash';

  @override
  String get tripGainCashNote => 'To receive in person.';

  @override
  String tripGainCashGrossNote(String gross, String commission) {
    return '$gross to receive in person, including $commission in service fees advanced from your Yadony balance.';
  }

  @override
  String get tripGainTotalLabel => 'Estimated total';

  @override
  String get tripOwnerParcelsFilterAll => 'All';

  @override
  String get tripTodoUrgentLabel => 'Urgent';

  @override
  String get tripTodoNextLabel => 'Next step';

  @override
  String tripTodoMoreRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count more to do',
      one: '+ 1 more to do',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoMoreRowSubtitle => 'See the full list';

  @override
  String tripTodoBadge(int count) {
    return 'To do · $count';
  }

  @override
  String tripTodoBadgeSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things to do',
      one: '1 thing to do',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDuePassed => 'Deadline passed';

  @override
  String tripTodoDueInMinutes(int minutes) {
    return 'Expires in $minutes min';
  }

  @override
  String tripTodoDueInHours(int hours) {
    return 'Expires in $hours h';
  }

  @override
  String tripTodoDueBeforeTime(String time) {
    return 'Before $time';
  }

  @override
  String tripTodoDueBeforeDate(String date, String time) {
    return 'Before $date at $time';
  }

  @override
  String tripTodoDueBanner(String due, String consequence) {
    return '$due, otherwise $consequence.';
  }

  @override
  String get tripTodoDuePassedBanner => 'Deadline passed.';

  @override
  String get tripTodoConsequencePresence =>
      'the sender doesn\'t know whether you\'ll be there';

  @override
  String get tripTodoConsequenceScan => 'you are marked as absent';

  @override
  String get tripTodoConsequenceAmendment => 'the change expires';

  @override
  String get tripTodoConsequenceSupplement => 'the supplement is lost';

  @override
  String get tripTodoConsequenceSenderAbsence =>
      'you are the one marked as absent';

  @override
  String get tripTodoConsequenceReturn => 'the Yadony team is alerted';

  @override
  String get tripTodoConsequenceCancelled => 'the parcel is cancelled';

  @override
  String get tripTodoConsequenceCancelledOrAbsent =>
      'the parcel is cancelled or you are marked as absent';

  @override
  String get tripTodoParcelConsequenceCancelled =>
      'Otherwise the parcel is cancelled';

  @override
  String get tripTodoParcelConsequenceAbsent =>
      'Otherwise you are marked as absent';

  @override
  String get tripTodoPresenceTitle => 'Presence to confirm';

  @override
  String tripTodoPresenceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels: reassure the senders',
      one: '1 parcel: reassure the sender',
    );
    return '$_temp0';
  }

  @override
  String tripTodoScanTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Collect $count parcels',
      one: 'Collect 1 parcel',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoScanSubtitle => 'Scan the parcel QR at drop-off';

  @override
  String tripTodoAmendmentTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes to review',
      one: 'Change to review',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoAmendmentSubtitle => 'The drop-off waits for your answer';

  @override
  String tripTodoAmendmentButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See the changes',
      one: 'See the change',
    );
    return '$_temp0';
  }

  @override
  String tripTodoSupplementTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count supplement fees to confirm',
      one: 'Supplement fee to confirm',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoSupplementSubtitle => 'Confirm the service fee payment';

  @override
  String get tripTodoSenderAbsenceSubtitle =>
      'The drop-off deadline has passed';

  @override
  String get tripTodoSenderAbsenceButton => 'Report no-show';

  @override
  String tripTodoReturnTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Return $count parcels',
      one: 'Return 1 parcel',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoReturnSubtitle => 'Enter the sender\'s return code';

  @override
  String get tripTodoReturnButton => 'Enter the return code';

  @override
  String get tripTodoArriveSubtitle => 'Say where to collect the parcels';

  @override
  String tripTodoDeliverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Confirm $count deliveries',
      one: 'Confirm 1 delivery',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDeliverSubtitle =>
      'Photo and the recipient\'s pickup code';

  @override
  String tripTodoNotifyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notify $count recipients',
      one: 'Notify 1 recipient',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoNotifySubtitle => 'Tell them their parcel has arrived';

  @override
  String tripTodoRecipientDeclinedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipients declined',
      one: 'The recipient declined',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoRecipientDeclinedSubtitle =>
      'Ask the sender for another recipient';

  @override
  String get tripTodoRecipientDeclinedButton => 'See the recipient';

  @override
  String get tripTodoInstructionsSubtitle =>
      'For recipients to know where to collect';

  @override
  String get tripTodoInstructionsButton => 'Add instructions';

  @override
  String tripTodoRateTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rate $count senders',
      one: 'Rate 1 sender',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoRateSubtitle => 'Your review helps other travelers';

  @override
  String tripTodoRateButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rate the senders',
      one: 'Rate the sender',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoPublishTitle => 'Post the trip';

  @override
  String get tripTodoPublishSubtitle => 'Senders can\'t see it yet';

  @override
  String tripTodoDeliveryContestTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Contest $count reports',
      one: 'Contest 1 report',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoDeliveryContestSubtitle =>
      'The sender says you are not delivering';

  @override
  String tripTodoDeliveryContestButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See the reports',
      one: 'See the report',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoConsequenceDeliveryContest =>
      'the team decides without your side of the story';

  @override
  String tripTodoPickupCodeTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pickup codes need renewing',
      one: 'Pickup code needs renewing',
    );
    return '$_temp0';
  }

  @override
  String get tripTodoPickupCodeSubtitle => 'Ask the sender for a new code';

  @override
  String tripTodoPickupCodeButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See the parcels',
      one: 'See the parcel',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsLineAwaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count need your action',
      one: '1 needs your action',
    );
    return '$_temp0';
  }

  @override
  String tripParcelsLineExternal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outside Yadony',
      one: '1 outside Yadony',
    );
    return '$_temp0';
  }

  @override
  String get tripParcelAwaitingSemantics => 'Needs your action';

  @override
  String get videoModalPrimaryFallback => 'Watch the video';

  @override
  String get videoModalSecondaryFallback => 'Get started';

  @override
  String get videoModalHighlightsTitle => 'With Yadony, you can';

  @override
  String get videoModalPlayerEndSearch => 'Find a trip';

  @override
  String get videoModalPlayerEndPublish => 'Publish my trip';

  @override
  String get videoModalPlayerError => 'The video can\'t be played right now.';

  @override
  String videoModalThumbnailSemantics(String title) {
    return 'Play the video: $title';
  }

  @override
  String get moneyKeywordWarningTitle => 'Sending money is prohibited';

  @override
  String get moneyKeywordWarningBody =>
      'Cash, cheques and bank cards cannot be handed to a traveler (Terms of use, article 4). If your parcel contains none, ignore this message.';

  @override
  String get travelerStatusChipIndividual => 'Individual';

  @override
  String get travelerStatusSheetTitle => 'You are traveling as…';

  @override
  String get travelerStatusSheetSubtitle =>
      'Senders will see it on your profile.';

  @override
  String get travelerStatusOptionIndividual => 'Individual';

  @override
  String get travelerStatusOptionIndividualBody => 'It\'s not my job';

  @override
  String get errorTravelerStatusRequiredTitle => 'Status required';

  @override
  String get errorTravelerStatusRequiredMessage =>
      'Tell us whether you travel as an individual or a GP Pro to keep publishing.';

  @override
  String get errorTravelerStatusInvalidTitle => 'GP Pro application needed';

  @override
  String get errorTravelerStatusInvalidMessage =>
      'To travel professionally, send a GP Pro application.';

  @override
  String get profileFieldTravelerStatusAllCaps => 'Traveler status';

  @override
  String get bidCreateIndividualTravelerTitle =>
      'This traveler is an individual.';

  @override
  String get bidCreateIndividualTravelerBody =>
      'Consumer law does not apply to your agreement with them.';

  @override
  String get travelerStatusRegistrationInvalid =>
      'At least 4 characters: letters, digits, space, dot, slash or hyphen.';

  @override
  String get infoModalCloseFallback => 'OK';

  @override
  String get infoModalOpenFallback => 'Open';

  @override
  String profilePublicBusinessLineNumber(String number) {
    return 'Registration no. $number';
  }

  @override
  String get profilePublicBusinessDeclared =>
      'Company declared by the traveler';

  @override
  String get gpProExplainerBody =>
      'A GP Pro is a professional traveler: they carry parcels as part of a declared business activity. Their profile has been reviewed by the Yadony team. This badge is not a guarantee by Yadony of the transport.';

  @override
  String get profileEditSectionActivity => 'Activity';

  @override
  String get profileTravelerStatusNotSet => 'Not provided';

  @override
  String get profileTravelerStatusGpPro => 'GP Pro';

  @override
  String profileTravelerStatusGpProNamed(String name) {
    return 'GP Pro · $name';
  }

  @override
  String get profileTravelerStatusChoose => 'Choose';

  @override
  String get profileTravelerStatusPending => 'Under review';

  @override
  String get profileTravelerStatusHint =>
      'Individual or GP Pro: shown to senders on your profile.';

  @override
  String get gpProManageTitle => 'Your GP Pro status';

  @override
  String get gpProManageHint =>
      'To get the GP Pro badge back, you will need to apply again.';

  @override
  String get gpProManageResign => 'Back to individual';

  @override
  String get gpProResignConfirmTitle => 'Back to individual?';

  @override
  String get gpProResignConfirmBody =>
      'You will lose the GP Pro badge and your business details. To get it back, you will need to apply again.';

  @override
  String get gpProResignDone => 'You are an individual traveler again.';

  @override
  String get gpProResignFailed =>
      'Couldn\'t switch you back to an individual right now. Try again.';

  @override
  String get travelerStatusOptionGpPro => 'GP Pro';

  @override
  String get travelerStatusOptionGpProBody => 'I carry parcels professionally';

  @override
  String get travelerStatusIndividualConfirmation =>
      'By choosing Individual, I confirm that I travel for personal reasons.';

  @override
  String get publishBlockedAppBarTitle => 'Create a trip';

  @override
  String publishBlockedStatusTitle(int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'Limit of $limit trips reached this month',
      one: 'Limit of $limit trip reached this month',
    );
    return '$_temp0';
  }

  @override
  String get publishBlockedStatusTitleNoLimit =>
      'Trip limit reached this month';

  @override
  String get publishBlockedStatusBody => 'To continue, tell us how you travel.';

  @override
  String get publishBlockedLimitTitle =>
      'You can\'t create more trips this month';

  @override
  String publishBlockedLimitBody(int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: 'An individual can publish $limit trips per month.',
      one: 'An individual can publish $limit trip per month.',
    );
    return '$_temp0';
  }

  @override
  String publishBlockedResumeOn(String date) {
    return 'You will be able to publish again from $date.';
  }

  @override
  String get publishBlockedResumeNextMonth =>
      'You will be able to publish again next month.';

  @override
  String get publishBlockedBecomeGpPro => 'To publish more, become a GP Pro.';

  @override
  String get publishBlockedBecomeGpProCta => 'Become a GP Pro';

  @override
  String get publishBlockedPendingTitle =>
      'Your GP Pro application is under review';

  @override
  String get publishBlockedPendingBody =>
      'The Yadony team will notify you. You will be able to publish as soon as it is approved.';

  @override
  String get publishBlockedPendingCta => 'View my application';

  @override
  String get gpProBusinessNameLabel => 'Business name';

  @override
  String get gpProRegistrationLabel => 'Business registration number';

  @override
  String get gpProRegistrationHint => 'SIRET, NINEA, RCCM or equivalent.';

  @override
  String get gpProRegistrationInvalid =>
      'Between 4 and 40 characters, starting with a letter or a digit (space, dot, slash and hyphen allowed after).';

  @override
  String get gpProCountryLabel => 'Country of registration';

  @override
  String get gpProErrorBusinessIncomplete =>
      'Fill in the business name, the registration number and the country.';

  @override
  String get errorMonthlyLimitReachedTitle => 'Monthly limit reached';

  @override
  String get errorMonthlyLimitReachedMessage =>
      'You have reached your trip limit for this month. You will be able to publish again next month, or become a GP Pro.';

  @override
  String get errorGpProPendingTitle => 'GP Pro application under review';

  @override
  String get errorGpProPendingMessage =>
      'You will be able to publish as soon as the Yadony team approves your GP Pro application.';

  @override
  String publishBlockedResumeOnFirst(String month) {
    return 'You will be able to publish again from $month 1st.';
  }

  @override
  String get videoModalDontShowAgain => 'Don\'t show again';

  @override
  String get profileSectionGpPro => 'GP Pro';

  @override
  String get profileGpProBecome => 'Become a GP Pro';

  @override
  String get profileGpProBecomeSubtitle =>
      'Professional profile, reviewed by the team.';

  @override
  String get profileGpProApplication => 'GP Pro application';

  @override
  String get profileGpProActivePill => 'Active';

  @override
  String get taxInfoScreenTitle => 'Tax information';

  @override
  String get taxInfoReason =>
      'Legal obligation to report to the tax authority. Your information is encrypted.';

  @override
  String get taxInfoLearnMore => 'Learn more';

  @override
  String get taxInfoNeverBlocking =>
      'Nothing is blocked in the app: you can do this later.';

  @override
  String get taxInfoNumberLabel => 'Tax identification number';

  @override
  String get taxInfoNumberHint =>
      'The tax identification number issued by your country of tax residence.';

  @override
  String get taxInfoNumberInvalid =>
      'Between 4 and 40 characters: letters and digits, with spaces, dots, hyphens or slashes in the middle.';

  @override
  String get taxInfoCountryLabel => 'Country that issued the number';

  @override
  String get taxInfoVatLabel => 'VAT number (optional)';

  @override
  String get taxInfoSummaryVatLabel => 'VAT number';

  @override
  String get taxInfoVatNone => 'Not provided';

  @override
  String get taxInfoSummaryTitle => 'Information on file';

  @override
  String get taxInfoSummaryBody =>
      'They are encrypted. For your security, the number is never shown in full.';

  @override
  String get taxInfoSave => 'Save';

  @override
  String get taxInfoLater => 'Later';

  @override
  String get taxInfoEdit => 'Edit';

  @override
  String get taxInfoCancelEdit => 'Cancel';

  @override
  String get taxInfoSaved => 'Tax information saved.';

  @override
  String get taxInfoUnavailableTitle => 'Nothing to provide';

  @override
  String get taxInfoUnavailableBody =>
      'No tax information is requested from you at the moment.';

  @override
  String get taxInfoClose => 'Close';

  @override
  String get taxInfoFailureTitle => 'Could not load';

  @override
  String get taxInfoFailureBody => 'Check your connection, then try again.';

  @override
  String get taxInfoErrorInvalid =>
      'This number was not accepted. Check it, then try again.';

  @override
  String get taxInfoErrorNetwork =>
      'Connection failed. Check your network, then try again.';

  @override
  String get taxInfoErrorUnavailable =>
      'This feature is not available at the moment.';

  @override
  String get taxInfoErrorGeneric =>
      'Could not save right now. Try again in a moment.';

  @override
  String get taxInfoBannerTitle => 'Tax information';

  @override
  String get taxInfoBannerBody =>
      'Legal obligation to report to the tax authority. It blocks nothing.';

  @override
  String get taxInfoBannerAction => 'Complete';

  @override
  String get taxInfoRowLabel => 'Tax information';

  @override
  String get taxInfoRowSubtitle => 'View or edit';

  @override
  String get taxInfoCountryHint => 'The country that issued this number.';

  @override
  String get taxInfoSaveMissingNumber =>
      'Enter your tax identification number to save.';

  @override
  String get taxInfoSaveMissingVat => 'Check the VAT number to save.';

  @override
  String get taxInfoSaveMissingCountry =>
      'Choose the country that issued the number to save.';

  @override
  String get taxInfoCollectIntro =>
      'The law requires us to report to the tax authorities, every year, the amounts received by travelers who live in the European Union (DAC7 obligation).';

  @override
  String get taxInfoCollectNoTax =>
      'This does not necessarily mean you will owe any tax.';

  @override
  String get taxInfoCollectPrefilled =>
      'We have already taken the information from your ID document.';

  @override
  String taxInfoCollectMissing(String fields) {
    return 'We only need: $fields.';
  }

  @override
  String get taxInfoMissingName => 'your first and last name';

  @override
  String get taxInfoMissingBirthDate => 'your date of birth';

  @override
  String get taxInfoMissingAddress => 'your address';

  @override
  String get taxInfoMissingTaxNumber => 'your tax identification number';

  @override
  String get taxInfoWhereToFind =>
      'Where to find your tax number? It is at the top of your French tax return or tax notice, and in your personal account on impots.gouv.fr.';

  @override
  String get taxInfoKnownTitle => 'From your ID document';

  @override
  String get taxInfoKnownProfileTitle => 'Already in your profile';

  @override
  String get taxInfoNameLabel => 'Full name';

  @override
  String get taxInfoFirstNameLabel => 'First name';

  @override
  String get taxInfoLastNameLabel => 'Last name';

  @override
  String get taxInfoBirthDateLabel => 'Date of birth';

  @override
  String get taxInfoAddressLabel => 'Address';

  @override
  String get taxInfoStreetLabel => 'Street address';

  @override
  String get taxInfoLine2Label => 'Address line 2 (optional)';

  @override
  String get taxInfoPostalCodeLabel => 'Postal code';

  @override
  String get taxInfoCityLabel => 'City';

  @override
  String taxInfoAddressCountry(String country) {
    return 'Country of residence: $country';
  }

  @override
  String get taxInfoNotMyAddress => 'This is no longer my address';

  @override
  String get taxInfoKeepAddress => 'Keep my ID address';

  @override
  String get taxInfoNoTaxNumber => 'I don\'t have a tax number';

  @override
  String get taxInfoBirthPlaceLabel => 'Place of birth (city, country)';

  @override
  String get taxInfoBirthPlaceHint =>
      'Without a tax number, enter your place of birth (city and country).';

  @override
  String get taxInfoBirthPlaceSaved =>
      'Place of birth already saved. Enter it again to change it.';

  @override
  String get taxInfoNumberFrInvalid =>
      'A French tax number has exactly 13 digits.';

  @override
  String get taxInfoFieldInvalid => 'Value rejected. Please check this field.';

  @override
  String get taxInfoSaveMissingName =>
      'Enter your first and last name to save.';

  @override
  String get taxInfoSaveMissingBirthDate =>
      'Choose your date of birth to save.';

  @override
  String get taxInfoSaveMissingAddress => 'Complete your address to save.';

  @override
  String get taxInfoSaveMissingBirthPlace =>
      'Enter your place of birth to save.';

  @override
  String get taxInfoSaveMissingResidence =>
      'Choose your country of residence to save.';

  @override
  String get taxInfoErrorReadOnly =>
      'This information comes from your ID document and can\'t be changed.';

  @override
  String get taxInfoErrorNotApplicable =>
      'This information is not required from you.';

  @override
  String get taxInfoResidenceTitle => 'Your country of residence';

  @override
  String get taxInfoResidenceBody =>
      'Tell us the country you live in. If it is in the European Union, the law requires a few tax details from you (DAC7 obligation). Otherwise, there is nothing else to provide.';

  @override
  String get taxInfoResidenceLabel => 'Country of residence';

  @override
  String get taxInfoResidenceHint => 'The country of your main address.';

  @override
  String get taxInfoResidenceSaved =>
      'Country saved. There is nothing else to provide.';

  @override
  String get taxInfoResidenceSavedMore =>
      'Country saved. We still need a few details.';

  @override
  String get taxInfoNotConcerned => 'No tax information is required from you.';

  @override
  String get taxInfoCompleteTitle => 'All up to date';

  @override
  String get taxInfoCompleteBody => 'There is nothing else to provide.';

  @override
  String get taxInfoRowSubtitleToComplete => 'To complete';

  @override
  String get taxInfoTeamWillContact =>
      'The Yadony team will contact you to complete this file.';

  @override
  String get taxInfoBannerResidenceBody =>
      'Tell us your country of residence. Nothing is blocked.';

  @override
  String get taxInfoNothingNew =>
      'We have received your information. The Yadony team will get back to you if needed.';

  @override
  String get taxInfoVatWillBeErased =>
      'Leaving this field empty deletes your saved VAT number.';

  @override
  String get inquiryAskTileTitle => 'Ask a question';

  @override
  String inquiryAskTileSubtitle(String name) {
    return 'Write to $name before booking';
  }

  @override
  String get inquiryAskUnavailable =>
      'Questions are no longer possible on this trip.';

  @override
  String get inquiryAskNotYetAvailable =>
      'Asking a question isn\'t available yet.';

  @override
  String inquiryAskTileBadge(int limit) {
    return '$limit messages';
  }

  @override
  String inquiryQuotaRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages left',
      one: '1 message left',
      zero: 'No messages left before booking',
    );
    return '$_temp0';
  }

  @override
  String inquiryIntroNote(int limit, String name) {
    return 'You can send $limit messages before booking. $name can reply without limits. Text only, no photos.';
  }

  @override
  String get inquiryLimitReachedNote =>
      'Limit reached. Book to keep the conversation going.';

  @override
  String inquiryLockedBarMessage(int limit, String name) {
    return 'You\'ve used your $limit messages. Make a request to $name to keep chatting without limits.';
  }

  @override
  String get inquiryBookingCardTitle => 'Ready to book?';

  @override
  String get inquirySendLimitError =>
      'Message limit reached. Book to continue.';

  @override
  String get tripLikeTooltip => 'Like';

  @override
  String get tripUnlikeTooltip => 'Unlike';

  @override
  String tripLikeCountSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people like this trip',
      one: '$count person likes this trip',
    );
    return '$_temp0';
  }

  @override
  String get tripLikeLoginInviteTitle => 'Sign in to like this trip.';

  @override
  String get tripLikeLoginInviteBody =>
      'A like is tied to your account: it shows the traveler their trip is getting attention.';

  @override
  String get tripShareLoginInviteTitle => 'Sign in to share this trip.';

  @override
  String get tripShareLoginInviteBody =>
      'With a Yadony account, share the trip poster: image, link and caption ready to send.';

  @override
  String get phoneVerificationNone => 'Not verified';

  @override
  String get phoneVerificationYadony => 'Verified by Yadony';

  @override
  String get phoneVerificationSms => 'Verified';

  @override
  String get contactPhoneDeclareTitle => 'No SMS in this country';

  @override
  String get contactPhoneDeclareMessage =>
      'Text messages can\'t reach this country. You can save this number without verifying it: it will be used to call you and to find you, never to sign in or to pay.';

  @override
  String get contactPhoneDeclareAction => 'Save without verifying';

  @override
  String get contactPhoneDeclaredSuccess => 'Number saved.';

  @override
  String get errorPhoneDeclareNotAllowedTitle => 'SMS code available';

  @override
  String get errorPhoneDeclareNotAllowedMessage =>
      'This number can receive an SMS code. Tap \"Send code\" to verify it.';

  @override
  String get usernameSheetTitle => 'My username';

  @override
  String get usernameSheetIntro =>
      'This is what others type to add you as a recipient. It shows neither your name nor your phone number.';

  @override
  String get usernameFieldLabel => 'Username';

  @override
  String get usernameTaken => 'This username is already taken.';

  @override
  String get usernameRecentlyReleased =>
      'This username was used recently and is not available yet.';

  @override
  String get usernameAvailable => 'Available';

  @override
  String get usernameTrySuggestions => 'Try instead';

  @override
  String get usernameInvalidFormat =>
      'Use 3 to 20 characters: lowercase letters, digits, dot and underscore.';

  @override
  String get usernameReserved =>
      'This username is reserved. Please choose another one.';

  @override
  String get usernameLooksLikePhone =>
      'A username cannot look like a phone number.';

  @override
  String usernameChangeTooSoon(String date) {
    return 'You can change it again on $date.';
  }

  @override
  String get usernameUnchanged => 'This is already your username.';

  @override
  String get usernameSaved => 'Username updated';

  @override
  String get usernameHelp =>
      '3 to 20 characters: lowercase letters, digits, dot and underscore. You can change it once every 30 days.';

  @override
  String get usernameHelpAvailable =>
      '3 to 20 characters: lowercase letters, digits, dot and underscore. Your current username stays reserved for 30 days.';

  @override
  String get usernameChangeTooSoonNoDate =>
      'You changed your username recently. Try again later.';

  @override
  String get usernameQuota =>
      'Too many checks for now. Please try again in an hour.';

  @override
  String get usernameCheckFailed =>
      'Could not check this username. Please try again.';

  @override
  String get usernameCopied => 'Username copied';

  @override
  String usernameCopySemantics(String username) {
    return 'Username $username, tap to copy';
  }

  @override
  String get profileEditUsernameLabel => 'Yadony username';

  @override
  String get usernameUnavailableNow => 'Unavailable right now';

  @override
  String get usernameGuestForbidden =>
      'Create an account to choose your username.';

  @override
  String get designateYadonyUserChoice => 'A Yadony user';

  @override
  String get designateYadonyUserTitle => 'A Yadony user';

  @override
  String get designateYadonyUserIntro =>
      'Enter their username. They will confirm they are the recipient.';

  @override
  String get designateYadonyUserChoose => 'Choose';

  @override
  String get designateYadonyUserUnavailable =>
      'This option is not available yet.';

  @override
  String get designatedUserPending => 'Awaiting confirmation';

  @override
  String get recipientNotConfirmedLabel => 'Recipient not confirmed';

  @override
  String get errorRecipientIsTravelerTitle => 'Recipient not allowed';

  @override
  String get errorRecipientIsTravelerMessage =>
      'The traveler on this trip cannot be the recipient of the parcel. Choose someone else.';

  @override
  String get errorRecipientLookupQuotaTitle => 'Too many searches';

  @override
  String get errorRecipientLookupQuotaMessage =>
      'Too many searches. Try again in an hour.';

  @override
  String get errorRecipientModeConflictTitle => 'Conflicting recipient';

  @override
  String get errorRecipientModeConflictMessage =>
      'Choose a Yadony username or enter a name and number, not both.';

  @override
  String get errorRecipientRequiredTitle => 'Recipient missing';

  @override
  String get errorRecipientRequiredMessage =>
      'Enter a recipient for this parcel.';

  @override
  String get designateYadonyUserAlreadyRecipient =>
      'This person is already the recipient of this parcel.';

  @override
  String get recipientChangeUsernameWarning =>
      'This account replaces the previous recipient: the pickup code and tracking link will be renewed, and the previous recipient will lose access to them.';

  @override
  String get cancelScaleNoticeText =>
      'Cancellation: a fee may apply once the traveler has accepted.';

  @override
  String get cancelScaleNoticeLink => 'See the fee scale';

  @override
  String get cancelScaleSheetTitle => 'Cancellation fee scale';

  @override
  String cancelScaleMoreThan(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'More than $days days before departure',
      one: 'More than 1 day before departure',
    );
    String _temp1 = intl.Intl.pluralLogic(
      percent,
      locale: localeName,
      other: '$percent%',
      zero: 'no fee',
    );
    return '$_temp0: $_temp1';
  }

  @override
  String cancelScaleBetween(int from, int to, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      from,
      locale: localeName,
      other: '$from days',
      one: '1 day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      to,
      locale: localeName,
      other: '$to days',
      one: '1 day',
    );
    return 'From $_temp0 to $_temp1: $percent%';
  }

  @override
  String cancelScaleLessThan(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Less than $_temp0, on the day of departure or after: $percent%';
  }

  @override
  String cancelScaleCap(String fee) {
    return 'Cap: $fee per parcel';
  }

  @override
  String get cancelScaleExactAmount =>
      'The exact amount is shown before you confirm a cancellation.';

  @override
  String get cancelScaleCashNote => 'Fees do not apply to cash payments.';

  @override
  String nextActionSenderAcceptedTitle(String traveler) {
    return 'Get ready to hand over to $traveler';
  }

  @override
  String nextActionSenderAcceptedBody(String recipient) {
    return 'Have the QR open before you see them. Once they scan it, you will get the pickup code to give to $recipient.';
  }

  @override
  String nextActionSenderCodeTitle(String recipient) {
    return 'Send the code to $recipient';
  }

  @override
  String nextActionSenderCodeBody(String traveler) {
    return 'Without this code, $traveler will not hand the parcel over to them.';
  }

  @override
  String nextActionSenderArrivedTitle(String city) {
    return 'Your parcel has arrived in $city';
  }

  @override
  String nextActionSenderArrivedBody(String recipient) {
    return '$recipient must show their code to collect the parcel. Remind them if needed.';
  }

  @override
  String get nextActionSelfKeepCodeTitle => 'Keep your pickup code';

  @override
  String nextActionSelfKeepCodeBody(String traveler) {
    return 'Without this code, $traveler will not hand the parcel over to you.';
  }

  @override
  String get nextActionSelfWithdrawTitle => 'Collect your parcel';

  @override
  String nextActionSelfWithdrawBody(String traveler) {
    return 'Give your code to $traveler so they hand the parcel over to you.';
  }

  @override
  String nextActionTravelerAcceptedTitle(String sender) {
    return 'At handover, scan $sender\'s QR';
  }

  @override
  String get nextActionTravelerAcceptedBody =>
      'On arrival, hand over nothing without the recipient\'s 6-digit code.';

  @override
  String get nextActionTravelerTransitTitle => 'Reminder for arrival';

  @override
  String get nextActionTravelerTransitBody =>
      'The recipient will give you a 6-digit code. It is not the DON-… number.';

  @override
  String get nextActionTravelerArrivedTitle =>
      'Hand over nothing without the code';

  @override
  String nextActionTravelerArrivedBody(String recipient, String sender) {
    return 'Ask $recipient for their 6-digit code. Without a code, call $sender.';
  }

  @override
  String get nextActionRecipientArrivedTitle => 'Collect your parcel';

  @override
  String nextActionRecipientArrivedBody(String traveler) {
    return 'Give your code to $traveler so they hand the parcel over to you.';
  }

  @override
  String get nextActionFallbackTraveler => 'your traveler';

  @override
  String get nextActionFallbackSender => 'the sender';

  @override
  String get nextActionFallbackRecipientYour => 'your recipient';

  @override
  String get nextActionFallbackCity => 'the arrival city';

  @override
  String nextActionTravelerArrivedBodyNoName(String sender) {
    return 'Ask the recipient for their 6-digit code. Without a code, call $sender.';
  }

  @override
  String get nextActionSelfWithdrawBodyNoName =>
      'Give your code to the traveler so they hand the parcel over to you.';

  @override
  String get nextActionRecipientArrivedBodyNoName =>
      'Give your code to the traveler so they hand the parcel over to you.';

  @override
  String bidDetailSendCodeTo(String name) {
    return 'Send the code to $name';
  }

  @override
  String get bidDetailSendCode => 'Send the code';

  @override
  String bidDetailResendCodeTo(String name) {
    return 'Resend the code to $name';
  }

  @override
  String get bidDetailResendCode => 'Resend the code';

  @override
  String get bidDetailSeeMyCode => 'See my code';

  @override
  String get bidDetailValidateWithCode => 'Confirm with the code';

  @override
  String parcelCallPerson(String name) {
    return 'Call $name';
  }

  @override
  String get parcelCallTraveler => 'Call the traveler';

  @override
  String get parcelCallSender => 'Call the sender';

  @override
  String get scanConfirmNoCodeTitle => 'No code, no handover';

  @override
  String get scanConfirmNoCodeQuestion =>
      'The recipient doesn\'t have the code?';

  @override
  String get parcelModalFallbackRecipient => 'your recipient';

  @override
  String get parcelModalFallbackTraveler => 'your traveler';

  @override
  String get parcelModalFallbackSender => 'the sender';

  @override
  String get parcelModalFallbackArrivalCity => 'the arrival city';

  @override
  String tripPublishKgPriceDecrease(String step) {
    return 'Lower the price by $step';
  }

  @override
  String tripPublishKgPriceIncrease(String step) {
    return 'Raise the price by $step';
  }

  @override
  String tripPublishKgPriceSemantics(String price) {
    return 'Price per kilo: $price';
  }

  @override
  String get tripPublishKgPriceMostCommon => 'Most common price on this route';

  @override
  String tripPublishKgPriceReset(String price) {
    return 'Back to suggested price ($price)';
  }

  @override
  String tripPublishKgPriceBounds(String min, String max) {
    return 'Between $min and $max per kilo';
  }

  @override
  String tripPublishEarningsIfFull(String kg) {
    return 'If you fill your $kg kg';
  }

  @override
  String get tripPublishEarningsPerKg => 'For every kilo you carry';

  @override
  String tripPublishEarningsAmount(String amount) {
    return 'You get $amount';
  }

  @override
  String get tripPublishEarningsFeesNote =>
      'Yadony fees are paid by the sender, on top of your price.';

  @override
  String get tripPublishItemPricesTitle => 'Price per item';

  @override
  String get tripPublishItemPricesOptional => 'Optional';

  @override
  String get tripPublishItemPricesPitch =>
      'A phone or a laptop weighs little but is worth more. Set them a price, senders see it right away.';

  @override
  String tripPublishItemPriceExample(String label, String price) {
    return '$label · $price';
  }

  @override
  String get tripPublishItemPricesAddCta => 'Add my prices';

  @override
  String tripPublishItemPricesRestPerKg(String price) {
    return 'Everything else is charged per kilo, at $price/kg.';
  }

  @override
  String get tripPublishPaymentMethodMissing =>
      'Choose at least one payment method';

  @override
  String get tripEditKgPriceNoneInfo => 'This trip is sold at item prices only';

  @override
  String get tripEditKgPriceAddCta => 'Add a price per kilo';

  @override
  String get tripEditKgPriceRemoveCta => 'Remove the price per kilo';

  @override
  String get tripPublishDepartureBlockLabel => 'Departure';

  @override
  String get tripPublishArrivalBlockLabel => 'Arrival';

  @override
  String get tripPublishOptionalSuffix => '(optional)';

  @override
  String get tripPublishArrivalTimeLabel => 'Arrival time';

  @override
  String get tripPublishStopsBlockLabel => 'Stopovers';

  @override
  String get tripPublishFieldPickupAddressName => 'Drop-off point';

  @override
  String get tripPublishFieldDeliveryAddressName => 'Collection point';

  @override
  String get tripPublishFieldTransportModeName => 'Transport mode';

  @override
  String tripStepMissingBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count required fields left to fill in before you continue.',
      one: '1 required field left to fill in before you continue.',
    );
    return '$_temp0';
  }

  @override
  String tripStepMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields missing:',
      one: '1 field missing:',
    );
    return '$_temp0';
  }

  @override
  String get tripRecurrenceSubtitle =>
      'Same cities, kilos, prices and addresses on every date';

  @override
  String get tripRecurrenceWeekly => 'Every week';

  @override
  String get tripRecurrenceBiweekly => 'Every 2 weeks';

  @override
  String get tripRecurrenceMonthly => 'Every month';

  @override
  String tripRecurrenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips will be published',
      one: '1 trip will be published',
    );
    return '$_temp0';
  }

  @override
  String get tripRecurrenceChooseDates => 'Choose the dates';

  @override
  String get tripRecurrencePickDateFirst =>
      'Choose the departure date first: the next dates follow from it.';

  @override
  String get tripRecurrenceMultiLegHint =>
      'Recurrence isn\'t available for a trip with several legs. Remove the added legs to use it.';

  @override
  String get tripRecurrenceDatesSheetTitle => 'Dates of your trips';

  @override
  String tripRecurrenceDatesSheetSubtitle(String date) {
    return 'The first trip leaves on $date. Tap a day to add or remove it.';
  }

  @override
  String get tripRecurrenceDatesDone => 'Done';

  @override
  String tripRecurrenceSeriesPublishing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Publishing the $count other dates…',
      one: 'Publishing the other date…',
    );
    return '$_temp0';
  }

  @override
  String get tripPublishedItemPricesProposalTitle =>
      'You haven\'t set prices per item';

  @override
  String get tripPublishedItemPricesProposalBody =>
      'Phones and laptops earn more with a fixed price. Here are the prices used on this route: keep them or change them.';

  @override
  String get tripPublishedItemPricesNextTrips =>
      'They will apply to your next trips, not this one.';

  @override
  String get tripPublishedItemPricesEmptyBody =>
      'A phone or a laptop earns more with a fixed price. Your prices will apply to your next trips.';

  @override
  String get tripPublishedItemPricesAddCta => 'Add';

  @override
  String get tripPublishedItemPricesAddedTitle =>
      'Prices added for your next trips';

  @override
  String tripPublishedItemPricesAddedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count prices per item in your profile. This trip keeps its price per kg.',
      one:
          '1 price per item in your profile. This trip keeps its price per kg.',
    );
    return '$_temp0';
  }

  @override
  String get tripPublishedItemPricesSeeCta => 'See my prices';

  @override
  String get tripPublishedItemPricesAddFailed =>
      'The prices could not be added. Please try again.';

  @override
  String get nextActionSelfAcceptedBody =>
      'Have the QR open before you meet. Once it is scanned, you will get your pickup code: keep it for arrival.';

  @override
  String nextActionTravelerArrivedBodyContact(String recipient, String sender) {
    return 'Ask $recipient for their 6-digit code. Without the code, contact $sender.';
  }

  @override
  String nextActionTravelerArrivedBodyNoNameContact(String sender) {
    return 'Ask the recipient for their 6-digit code. Without the code, contact $sender.';
  }

  @override
  String get publishIntroKycNotice =>
      'You\'ll verify your identity before posting. It takes 2 minutes.';

  @override
  String get publishKycGateTitle => 'Last step: verify your identity';

  @override
  String get publishKycGateBodyTrip =>
      'Your trip is saved. Verify your identity (about 2 minutes), then post it. Senders can see that you are verified: it is what gives them confidence.';

  @override
  String get publishKycGateBodyRequest =>
      'Your request is saved. Verify your identity (about 2 minutes), then post it. Travelers can see that you are verified: it is what gives them confidence.';

  @override
  String get publishKycGateBodyUnsaved =>
      'Verify your identity (about 2 minutes), then post. Other members can see that you are verified: it is what gives them confidence.';

  @override
  String get publishKycGateRejectedNote =>
      'Your previous verification didn\'t go through: please try again with a valid ID.';

  @override
  String get publishKycGateVerifyAction => 'Verify my identity';

  @override
  String get publishKycGatePendingTitle => 'Verification in progress';

  @override
  String get publishKycGatePendingBodyTrip =>
      'We\'re checking your identity and will let you know as soon as it\'s done. Your trip is saved and ready to post.';

  @override
  String get publishKycGatePendingBodyRequest =>
      'We\'re checking your identity and will let you know as soon as it\'s done. Your request is saved and ready to post.';

  @override
  String get publishKycGatePendingBodyUnsaved =>
      'We\'re checking your identity and will let you know as soon as it\'s done.';

  @override
  String get publishKycGatePendingStatusAction => 'View my verification';

  @override
  String get kycSessionUnavailable =>
      'Identity verification is temporarily unavailable. Please try again in a few minutes.';

  @override
  String get kycSessionUnavailableDraftSaved =>
      'Identity verification is temporarily unavailable. Your entry is saved: please try again in a few minutes.';

  @override
  String get bidKycGateBody =>
      'Your request is ready. Verify your identity (about 2 minutes), then send it.';

  @override
  String get bidKycGatePendingBody =>
      'We\'re checking your identity and will let you know as soon as it\'s done. Your request stays ready on this screen: you can send it once your identity is verified.';

  @override
  String get bidKycGateVerifiedMessage =>
      'Identity verified: sending your request.';

  @override
  String seriesDatesSheetTitle(String name) {
    return '$name\'s dates';
  }

  @override
  String seriesDatesSheetSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count departure dates',
      one: '1 departure date',
    );
    return '$_temp0';
  }

  @override
  String seriesDatesMoreSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See the other $count dates',
      one: 'See 1 other date',
    );
    return '$_temp0';
  }

  @override
  String get seriesDateOpenError => 'Can\'t open this trip right now.';

  @override
  String get errorCompanyRequiredTitle => 'For companies only';

  @override
  String get errorCompanyRequiredMessage =>
      'This feature is only available to company accounts.';

  @override
  String get errorStoreLimitReachedTitle => 'Store limit reached';

  @override
  String get errorStoreLimitReachedMessage =>
      'You cannot add another store. Archive one or contact support.';

  @override
  String get errorStoreInUseTitle => 'Store still in use';

  @override
  String get errorStoreInUseMessage =>
      'This store is the departure or arrival of an ongoing trip. Archive it once that trip is over.';

  @override
  String get errorStoreHoursInvalidTitle => 'Invalid opening hours';

  @override
  String get errorStoreHoursInvalidMessage =>
      'Check the hours: opening must be before closing, with no overlap.';

  @override
  String get errorStorePhoneInvalidTitle => 'Invalid number';

  @override
  String get errorStorePhoneInvalidMessage =>
      'Enter the number with the country code, for example +33 6 12 34 56 78.';

  @override
  String get errorStoreTimezoneInvalidTitle => 'Invalid time zone';

  @override
  String get errorStoreTimezoneInvalidMessage =>
      'Choose the store\'s country and city again.';

  @override
  String get errorStoreNotActiveTitle => 'Store archived';

  @override
  String get errorStoreNotActiveMessage =>
      'This store is no longer active. Choose another one.';

  @override
  String get errorStoreRequiredForStorekeeperTitle => 'Choose a store';

  @override
  String get errorStoreRequiredForStorekeeperMessage =>
      'A storekeeper must be assigned to a store.';

  @override
  String get errorStoreNotAllowedForTravelerTitle => 'No store here';

  @override
  String get errorStoreNotAllowedForTravelerMessage =>
      'A traveler is not assigned to a store. Remove the chosen store.';

  @override
  String get errorCompanyMemberExistsTitle => 'Already on the team';

  @override
  String get errorCompanyMemberExistsMessage =>
      'This person is already on your team or already has an invitation.';

  @override
  String get errorInviteLinkInvalidTitle => 'Link expired';

  @override
  String get errorInviteLinkInvalidMessage =>
      'This link is no longer valid. Ask the company for a new one.';

  @override
  String get errorInviteLinkLimitReachedTitle => 'Too many links';

  @override
  String get errorInviteLinkLimitReachedMessage =>
      'You already have too many active links. Cancel one before creating another.';

  @override
  String get errorInviteSelfTitle => 'That is your account';

  @override
  String get errorInviteSelfMessage => 'You cannot invite yourself.';

  @override
  String get errorKycRequiredTitle => 'Identity check needed';

  @override
  String get errorKycRequiredMessage => 'Verify your identity to continue.';

  @override
  String get errorStorekeeperKycRequiredTitle => 'Identity check needed';

  @override
  String get errorStorekeeperKycRequiredMessage =>
      'Verify your identity to receive and hand over parcels.';

  @override
  String get errorWrongStoreTitle => 'Another store';

  @override
  String get errorWrongStoreMessage => 'This parcel must go to another store.';

  @override
  String get errorRecipientNotNotifiableTitle => 'Recipient cannot be notified';

  @override
  String get errorRecipientNotNotifiableMessage =>
      'This recipient cannot be notified by WhatsApp from the store.';

  @override
  String get errorStoreSelectionConflictTitle => 'Store to review';

  @override
  String get errorStoreSelectionConflictMessage =>
      'The chosen store does not fit this trip. Choose it again.';

  @override
  String get errorDepartureStoreLockedTitle => 'Departure store locked';

  @override
  String get errorDepartureStoreLockedMessage =>
      'A parcel is already handed over: the departure store can no longer change.';

  @override
  String get errorArrivalStoreLockedTitle => 'Arrival store locked';

  @override
  String get errorArrivalStoreLockedMessage =>
      'A parcel has already arrived at this store, so you can no longer change it.';

  @override
  String get errorStoresCompanyOnlyTitle => 'For companies only';

  @override
  String get errorStoresCompanyOnlyMessage =>
      'Only companies can choose a store for their trips.';

  @override
  String get errorNoArrivalStoreTitle => 'No arrival store';

  @override
  String get errorNoArrivalStoreMessage =>
      'This trip has no arrival store. Hand the parcel to the recipient.';

  @override
  String get errorParcelIssueForbiddenTitle => 'Action not allowed';

  @override
  String get errorParcelIssueForbiddenMessage =>
      'You cannot report a problem on this parcel.';

  @override
  String get errorParcelIssueNotAvailableTitle => 'Cannot report';

  @override
  String get errorParcelIssueNotAvailableMessage =>
      'This parcel cannot be reported right now.';

  @override
  String get errorParcelIssueReasonInvalidTitle => 'Choose a reason';

  @override
  String get errorParcelIssueReasonInvalidMessage =>
      'Choose a reason from the list.';

  @override
  String errorWrongStoreNamedMessage(String store) {
    return 'This parcel must go to the store $store.';
  }

  @override
  String get companyStoresTitle => 'My stores';

  @override
  String companyStoresRowSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stores, their opening hours',
      one: '1 store, its opening hours',
      zero: 'Add your first store',
    );
    return '$_temp0';
  }

  @override
  String get companyStoresAdd => 'Add a store';

  @override
  String get companyStoresEmptyTitle => 'No stores yet';

  @override
  String get companyStoresEmptyDescription =>
      'Add the place where your customers drop off or collect their parcels.';

  @override
  String get storeStatusOpen => 'Open';

  @override
  String get storeStatusClosed => 'Closed';

  @override
  String storeStatusOpenNext(String next) {
    return 'Open · $next';
  }

  @override
  String storeStatusClosedNext(String next) {
    return 'Closed · $next';
  }

  @override
  String storeStorekeepers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count storekeepers',
      one: '1 storekeeper',
      zero: 'No storekeeper',
    );
    return '$_temp0';
  }

  @override
  String get storeOptions => 'Store options';

  @override
  String get storeArchive => 'Archive';

  @override
  String storeArchiveTitle(String name) {
    return 'Archive $name?';
  }

  @override
  String get storeArchiveMessage =>
      'It will no longer be offered for your trips, and its storekeepers will leave your team.';

  @override
  String get storeArchiveConfirm => 'Archive';

  @override
  String get storeArchived => 'Store archived';

  @override
  String get storeHoursEveryDay => 'Every day';

  @override
  String storeHoursDayRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String storeHoursLine(String days, String hours) {
    return '$days, $hours';
  }

  @override
  String storeHoursRange(String open, String close) {
    return '$open to $close';
  }

  @override
  String get storeHoursClosedAllWeek => 'Closed every day';

  @override
  String get storeTimePatternHour => 'h a';

  @override
  String get storeTimePatternHourMinutes => 'h:mm a';

  @override
  String get storeTimeMidnight => 'midnight';

  @override
  String get storeFormNewTitle => 'New store';

  @override
  String get storeFormEditTitle => 'Edit store';

  @override
  String get storeFormNameLabel => 'Store name';

  @override
  String get storeFormNameHint => 'E.g. Paris 18th store';

  @override
  String get storeFormNameMissing => 'Give the store a name.';

  @override
  String get storeFormAddressLabel => 'Store address';

  @override
  String get storeFormAddressHint => 'Type the street or area';

  @override
  String get storeFormAddressMissing => 'Enter the store\'s address.';

  @override
  String get storeFormAddressNotLocated =>
      'Pick the address from the list to place it on the map.';

  @override
  String get storeFormAddressOffline =>
      'No connection. Try picking the address again.';

  @override
  String get storeFormAddressResolveFailed =>
      'The address couldn\'t be placed on the map. Try again.';

  @override
  String get storeFormCityLabel => 'City';

  @override
  String get storeFormCityMissing => 'Enter the city.';

  @override
  String get storeFormCountryLabel => 'Country';

  @override
  String get storeFormCountryPickerTitle => 'Store country';

  @override
  String get storeFormPhoneLabel => 'Store phone (optional)';

  @override
  String get storeFormPhoneHint => 'E.g. +225 07 00 00 00 00';

  @override
  String get storeFormPhoneHelp =>
      'Senders with a parcel at your store see this number.';

  @override
  String get storeFormPhoneInvalid =>
      'This number doesn\'t look right. Write it with the country code, for example +225 07 00 00 00 00.';

  @override
  String get storeFormSave => 'Save';

  @override
  String get storeFormSaved => 'Store saved';

  @override
  String get storeFormFixErrors => 'Check the fields in red.';

  @override
  String get storeFormNotFound => 'This store no longer exists.';

  @override
  String get storeHoursDaysTitle => 'Opening days';

  @override
  String get storeHoursTimesTitle => 'Opening hours';

  @override
  String get storeHoursSameEveryDay => 'Same hours every day';

  @override
  String get storeHoursOpensAt => 'Opens at';

  @override
  String get storeHoursClosesAt => 'Closes at';

  @override
  String get storeHoursAddRange => 'Add more hours';

  @override
  String get storeHoursRemoveRange => 'Remove these hours';

  @override
  String get storeHoursNoOpenDay => 'Choose at least one opening day.';

  @override
  String get storeHoursOpenBeforeClose =>
      'The opening time must be before the closing time.';

  @override
  String get storeHoursOverlap =>
      'These hours overlap. Change one of the times.';

  @override
  String get storeHoursTooMany => 'No more than 3 time slots per day.';

  @override
  String get errorCompanyMemberSelfTitle => 'That is your account';

  @override
  String get errorCompanyMemberSelfMessage =>
      'You cannot invite yourself. Enter another person\'s username.';

  @override
  String get errorCompanyInvitationCooldownTitle => 'A little too soon';

  @override
  String get errorCompanyInvitationCooldownMessage =>
      'This person recently left the team or declined. Try again in a few days.';

  @override
  String get errorCompanyInvitationLimitTitle => 'Too many pending invitations';

  @override
  String get errorCompanyInvitationLimitMessage =>
      'Wait for answers, or cancel an invitation, before sending more.';

  @override
  String get errorCompanyMemberStateTitle => 'Already handled';

  @override
  String get errorCompanyMemberStateMessage =>
      'This request has already been answered. The list is being updated.';

  @override
  String get errorCompanyMemberNotFoundTitle => 'No longer on the team';

  @override
  String get errorCompanyMemberNotFoundMessage =>
      'This person is no longer on your team.';

  @override
  String get companyListRefreshFailed => 'The list could not be updated.';

  @override
  String get companyTeamTitle => 'My team';

  @override
  String get companyTeamAdd => 'Add a person';

  @override
  String get companyTeamRowEmpty => 'Invite your travelers and storekeepers';

  @override
  String companyTeamRowTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers',
      one: '1 traveler',
    );
    return '$_temp0';
  }

  @override
  String companyTeamRowStorekeepers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count storekeepers',
      one: '1 storekeeper',
    );
    return '$_temp0';
  }

  @override
  String companyTeamRowBoth(String travelers, String storekeepers) {
    return '$travelers and $storekeepers';
  }

  @override
  String companyTeamRowPending(int count) {
    return '$count to confirm';
  }

  @override
  String companyTeamSectionPending(int count) {
    return 'To confirm ($count)';
  }

  @override
  String companyTeamSectionTravelers(int count) {
    return 'Travelers ($count)';
  }

  @override
  String companyTeamSectionStorekeepers(int count) {
    return 'Storekeepers ($count)';
  }

  @override
  String companyTeamSectionLinks(int count) {
    return 'Links sent ($count)';
  }

  @override
  String get companyTeamFooter =>
      'Each person has their own Yadony account. You invite them on WhatsApp or with their username.';

  @override
  String get companyTeamEmptyTitle => 'Your team is empty';

  @override
  String get companyTeamEmptyDescription =>
      'Invite your travelers and storekeepers on WhatsApp: tap “Add a person”.';

  @override
  String get teamRoleTraveler => 'Traveler';

  @override
  String get teamRoleStorekeeper => 'Storekeeper';

  @override
  String teamPendingAccepted(String role) {
    return 'Accepted your link · $role';
  }

  @override
  String teamPendingAcceptedStore(String role, String store) {
    return 'Accepted your link · $role, $store';
  }

  @override
  String get teamPendingStoreInactive =>
      'Their store is no longer active. Choose another one.';

  @override
  String get teamConfirm => 'Confirm';

  @override
  String get teamReject => 'Decline';

  @override
  String get teamMemberInvited => 'Invitation sent';

  @override
  String get teamMemberPendingPill => 'Pending';

  @override
  String get teamMemberUnknown => 'Member';

  @override
  String get teamOptionActivity => 'See their activity';

  @override
  String get teamOptionChangeStore => 'Change store';

  @override
  String get teamOptionRemove => 'Remove from team';

  @override
  String get teamOptionCancelInvite => 'Cancel invitation';

  @override
  String teamRemoveTitle(String name) {
    return 'Remove $name from the team?';
  }

  @override
  String get teamRemoveMessage =>
      'This person will no longer act for your company. You can invite them again later.';

  @override
  String get teamRemoveConfirm => 'Remove';

  @override
  String teamCancelInviteTitle(String name) {
    return 'Cancel $name\'s invitation?';
  }

  @override
  String get teamCancelInviteMessage =>
      'This person will no longer be able to accept it.';

  @override
  String get teamCancelInviteConfirm => 'Yes, cancel';

  @override
  String get teamDoneConfirmed => 'Added to the team';

  @override
  String get teamDoneRejected => 'Request declined';

  @override
  String get teamDoneRemoved => 'Removed from the team';

  @override
  String get teamDoneStoreChanged => 'Store changed';

  @override
  String get teamDoneLinkRevoked => 'Link cancelled';

  @override
  String get teamStorePickerTitle => 'Choose their store';

  @override
  String get teamLinkTraveler => 'Traveler link';

  @override
  String teamLinkStorekeeper(String store) {
    return 'Storekeeper link · $store';
  }

  @override
  String teamLinkExpires(String date) {
    return 'Valid until $date';
  }

  @override
  String get teamLinkRevoke => 'Cancel';

  @override
  String get teamAddRoleTitle => 'Their role';

  @override
  String get teamAddRoleTravelerHint => 'Carries the parcels.';

  @override
  String get teamAddRoleStorekeeperHint =>
      'Receives parcels and hands them to recipients.';

  @override
  String get teamAddNoStoreHint => 'Add a store first.';

  @override
  String get teamAddStoreTitle => 'Their store';

  @override
  String get teamAddStoreMissing => 'Choose their store.';

  @override
  String get teamAddHowTitle => 'How it works';

  @override
  String get teamAddHowStep1 => 'You send a link on WhatsApp.';

  @override
  String get teamAddHowStep2 =>
      'The person installs Yadony and creates an account.';

  @override
  String get teamAddHowStep3 => 'They accept, then you confirm them here.';

  @override
  String get teamAddWhatsApp => 'Send on WhatsApp';

  @override
  String get teamAddByUsername => 'Search by username';

  @override
  String get teamAddUsernameLabel => 'Their Yadony username';

  @override
  String get teamAddUsernameHelp =>
      'With a username, the person joins as soon as they accept.';

  @override
  String get teamAddUsernameNotFound =>
      'No account with this username. Check the spelling.';

  @override
  String get teamAddInvite => 'Send invitation';

  @override
  String get teamAddBackToWhatsApp => 'Send on WhatsApp instead';

  @override
  String get teamSharedDone =>
      'Link sent. The person will appear under “To confirm”.';

  @override
  String teamInviteMessageTraveler(String company, String url) {
    return 'Hello, $company invites you to join its team on Yadony as a traveler. Open this link to accept: $url\nIt works only once: please do not forward it.';
  }

  @override
  String teamInviteMessageStorekeeper(
    String company,
    String store,
    String url,
  ) {
    return 'Hello, $company invites you to join its team on Yadony as a storekeeper at the store $store. Open this link to accept: $url\nIt works only once: please do not forward it.';
  }

  @override
  String teamInviteMessageTravelerAnon(String url) {
    return 'Hello, here is your invitation to join a team on Yadony as a traveler. Open this link to accept: $url\nIt works only once: please do not forward it.';
  }

  @override
  String teamInviteMessageStorekeeperAnon(String store, String url) {
    return 'Hello, here is your invitation to join a team on Yadony as a storekeeper at the store $store. Open this link to accept: $url\nIt works only once: please do not forward it.';
  }

  @override
  String get teamActivityTitle => 'Activity';

  @override
  String teamActivityTitleNamed(String name) {
    return '$name\'s activity';
  }

  @override
  String get teamActivityEmptyTitle => 'No activity yet';

  @override
  String get teamActivityEmptyDescription =>
      'Parcels received, handed over or delivered by this person will appear here.';

  @override
  String get teamActivityMore => 'See more';

  @override
  String get teamActivityMoreFailed => 'More activity could not be loaded.';

  @override
  String teamActivityParcel(String number) {
    return 'Parcel $number';
  }

  @override
  String get teamActivityStepFallback => 'Tracking step';

  @override
  String get tripCarrierTitle => 'Trip traveler';

  @override
  String get tripCarrierHelp =>
      'Who carries the parcels. You can choose later.';

  @override
  String get tripCarrierChoose => 'Choose a traveler';

  @override
  String get tripCarrierNone => 'No traveler';

  @override
  String get tripCarrierNoneSubtitle => 'I carry them myself';

  @override
  String get tripCarrierChangeNote =>
      'You can change until departure. Once a parcel is handed to the traveler, you can\'t.';

  @override
  String get tripCarrierPending => 'To choose';

  @override
  String get tripCarrierSelf => 'You carry the parcels';

  @override
  String get tripCarrierEmptyTeam => 'First add a traveler in My team.';

  @override
  String get tripCarrierSaved => 'Trip traveler saved.';

  @override
  String get tripCarrierMenuSubtitle => 'Who carries the parcels';

  @override
  String get tripStoreLockedDeparture =>
      'A parcel has already gone through this store: it can\'t change anymore.';

  @override
  String get tripStoreLockedArrival =>
      'A parcel has already arrived at this store: it can\'t change anymore.';

  @override
  String get errorTripAlreadyStartedTitle => 'Trip already left';

  @override
  String get errorTripAlreadyStartedMessage =>
      'The trip has left: its traveler can\'t change anymore.';

  @override
  String get errorCarrierLockedTitle => 'Traveler already on the way';

  @override
  String get errorCarrierLockedMessage =>
      'A parcel is already handed to them: the trip traveler can\'t change anymore.';

  @override
  String get errorCarrierNotMemberTitle => 'Not in your team';

  @override
  String get errorCarrierNotMemberMessage =>
      'This person is no longer in your team. Choose another traveler.';

  @override
  String get errorCarrierKycRequiredTitle => 'Identity check needed';

  @override
  String get errorCarrierKycRequiredMessage =>
      'The trip traveler must verify their identity first.';

  @override
  String get errorWeeklyLimitReachedTitle => 'Too many trips this week';

  @override
  String get errorWeeklyLimitReachedMessage => 'Weekly trip limit reached.';

  @override
  String tripCarrierWeeklyLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A traveler can have $count trips a week at most.',
      one: 'A traveler can have 1 trip a week at most.',
    );
    return '$_temp0';
  }

  @override
  String get tripCarrierLoadFailed =>
      'Your team couldn\'t be loaded. Check your connection, then try again.';

  @override
  String get tripDraftStoreMissing =>
      'The store in your draft wasn\'t found: its address is kept. Choose it again if needed.';

  @override
  String get storePlaceRoute => 'Directions';

  @override
  String get storePlaceCall => 'Call';

  @override
  String get profilePublicStoresSectionLabel => 'Stores';

  @override
  String get storePlacesPrivateNote =>
      'The store\'s hours and phone number are only shown to you, because you have a parcel with this company.';

  @override
  String get profilePublicStoresPhoneNote =>
      'A store\'s phone number appears on your parcel page, once your shipment is confirmed.';

  @override
  String workBlockTitle(String company) {
    return 'I work for $company';
  }

  @override
  String get workBlockTitleFallback => 'I work for a company';

  @override
  String get workTileToReceiveTitle => 'Parcels to receive';

  @override
  String get workTileToReceiveSubtitle => 'Expected at the store';

  @override
  String get workTileToDeliverTitle => 'Parcels to deliver';

  @override
  String get workTileToDeliverSubtitle => 'The recipient comes by';

  @override
  String get workTileScanTitle => 'Scan a parcel';

  @override
  String get workTileScanSubtitle => 'Receive or hand over';

  @override
  String workTileCountSemantics(String title, int count) {
    return '$title: $count';
  }

  @override
  String get storeParcelsTitle => 'Store parcels';

  @override
  String storeParcelsSubtitle(String store, String company) {
    return '$store · $company';
  }

  @override
  String get storeParcelsTabToReceive => 'To receive';

  @override
  String get storeParcelsTabToDeliver => 'To deliver';

  @override
  String get storeParcelsSearchHint => 'Number or first name';

  @override
  String get storeParcelsScan => 'Scan a parcel';

  @override
  String get storeParcelsEmptyToReceiveTitle => 'No parcels expected';

  @override
  String get storeParcelsEmptyToReceiveBody =>
      'Parcels from your company\'s trips will show up here.';

  @override
  String get storeParcelsEmptyToDeliverTitle => 'No parcels to deliver';

  @override
  String get storeParcelsEmptyToDeliverBody =>
      'Parcels that reach the store will show up here.';

  @override
  String get storeParcelsNoMatchTitle => 'No parcel found';

  @override
  String get storeParcelsNoMatchBody => 'Check the number or the first name.';

  @override
  String get storeParcelsMore => 'See more';

  @override
  String get storeParcelsMoreFailed => 'Couldn\'t load more. Try again.';

  @override
  String get storeParcelsWrongStore =>
      'You no longer work for this store. Ask your company.';

  @override
  String get storeParcelStatusExpected => 'Expected';

  @override
  String get storeParcelStatusOnTheWay => 'On the way';

  @override
  String get storeParcelStatusArrived => 'At the store';

  @override
  String get storeParcelStatusToHandOver => 'To hand over';

  @override
  String storeParcelWeight(String weight) {
    return '$weight kg';
  }

  @override
  String storeParcelFrom(String name) {
    return 'from $name';
  }

  @override
  String storeParcelFor(String name) {
    return 'For $name';
  }

  @override
  String storeParcelDeparture(String date, String route) {
    return 'Leaves $date, $route';
  }

  @override
  String storeParcelDepartureNoRoute(String date) {
    return 'Leaves $date';
  }

  @override
  String get storeReceivePanelTitle => 'Parcels to receive';

  @override
  String get storeReceivePanelEmptyBody =>
      'Scan the parcel\'s QR code when it arrives.';

  @override
  String get storeScanSheetTitle => 'Scanned parcel';

  @override
  String get storeStepDeparture => 'At departure';

  @override
  String get storeStepOnTheWay => 'On the way';

  @override
  String get storeStepArrived => 'Arrived';

  @override
  String get storeStepDelivered => 'Delivered';

  @override
  String storeStepperSemantics(int current, String label) {
    return 'Step $current of 4: $label';
  }

  @override
  String get storeReceiveDepartureLead =>
      'The sender is handing you this parcel. Check it, then confirm.';

  @override
  String get storeReceiveArrivalLead =>
      'The traveler is handing you this parcel. Check it, then confirm.';

  @override
  String get storeReceiveDepartureNote =>
      'The parcel stays at the store until the traveler leaves.';

  @override
  String get storeReceiveArrivalNote =>
      'When you confirm, the recipient gets the store\'s address and opening hours.';

  @override
  String get storeParcelReceived => 'Parcel received';

  @override
  String get storeHandoverLead =>
      'The traveler is collecting this parcel. Confirm you are handing it over.';

  @override
  String storeHandoverOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other parcels from this trip are at the store.',
      one: '1 other parcel from this trip is at the store.',
    );
    return '$_temp0';
  }

  @override
  String get storeHandoverOne => 'Hand over this parcel';

  @override
  String storeHandoverAll(int count) {
    return 'Hand over all $count';
  }

  @override
  String storeBatchLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
    );
    return '$_temp0';
  }

  @override
  String get storeRowRoute => 'Trip';

  @override
  String get storeRowSender => 'Sent by';

  @override
  String get storeRowRecipient => 'For';

  @override
  String get storeRowContent => 'Contents';

  @override
  String get storeRowReceivedAt => 'Received on';

  @override
  String get storeRowBy => 'By';

  @override
  String get storeRowStore => 'Store';

  @override
  String get storeRowGoesTo => 'This parcel goes to';

  @override
  String get storeRowYouAreAt => 'You are at';

  @override
  String get storeAlreadyTitle => 'Parcel already received';

  @override
  String get storeAlreadyLead =>
      'This parcel is already at the store. Nothing to do.';

  @override
  String get storeViewParcel => 'View parcel';

  @override
  String get storeWrongTitle => 'Wrong store';

  @override
  String get storeWrongLead => 'This parcel is not for your store.';

  @override
  String get storeWrongNote =>
      'Don\'t take it. Give it back to the person who handed it to you.';

  @override
  String get storeKycTitle => 'Verify your identity';

  @override
  String get storeKycBody =>
      'To receive or hand over parcels, your identity must be verified.';

  @override
  String get storeNotFoundTitle => 'Parcel not found';

  @override
  String get storeNotFoundBody =>
      'This parcel isn\'t at your store. Check the number.';

  @override
  String get storeNotFoundQrBody => 'This parcel isn\'t at your store.';

  @override
  String get storeOfflineTitle => 'No network';

  @override
  String get storeOfflineBody =>
      'You can receive the parcels in your list: they will be sent when the network is back. To hand a parcel to the traveler, you need a network.';

  @override
  String get storeOfflineUnknownBody =>
      'This parcel isn\'t in your list. Try again when you have a network.';

  @override
  String get storeFailureTitle => 'Parcel not read';

  @override
  String get storeNumberTitle => 'QR not working?';

  @override
  String get storeNumberLabel => 'Parcel number';

  @override
  String get storeNumberHint => 'DON-…';

  @override
  String get storeNumberSearch => 'Find the parcel';

  @override
  String get storeSearchByName => 'Search by name';

  @override
  String get storeDeliverTitle => 'Deliver the parcel';

  @override
  String storeDeliverFor(String name) {
    return 'For $name';
  }

  @override
  String storeDeliverAskCode(String name) {
    return 'Ask $name for their 6-digit code.';
  }

  @override
  String get storeDeliverAskCodeNoName =>
      'Ask the recipient for their 6-digit code.';

  @override
  String get storeDeliverButton => 'Parcel delivered';

  @override
  String get storeDeliverButtonHint =>
      'The button turns on once all 6 digits are in.';

  @override
  String get storeDeliverTriesRule =>
      'After 3 tries, the code is blocked. The sender must create a new one.';

  @override
  String get storeDeliverWrongTitle => 'Wrong code';

  @override
  String storeDeliverWrongBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count tries left. Ask the recipient or the sender for the code again.',
      one:
          'You have 1 try left. Ask the recipient or the sender for the code again.',
    );
    return '$_temp0';
  }

  @override
  String get storeDeliverBlockedTitle => 'Code blocked';

  @override
  String get storeDeliverBlockedBody =>
      'The sender must create a new code in the app. Then come back with the new code.';

  @override
  String get storeDeliverOfflineBody =>
      'Delivery needs a connection. Try again once you are online.';

  @override
  String get storeDeliverKeypadDelete => 'Delete';

  @override
  String storeDeliverCodeSemantics(int count) {
    return 'Code entered: $count of 6 digits';
  }

  @override
  String get storeDeliveredTitle => 'Parcel delivered';

  @override
  String storeDeliveredBody(String number) {
    return '$number is delivered. All done.';
  }

  @override
  String get storeConfirmDeliveryTitle => 'Confirm delivery';

  @override
  String storeConfirmDeliveryQuestion(String number, String name) {
    return 'Delivering $number to $name?';
  }

  @override
  String storeConfirmDeliveryQuestionNoName(String number) {
    return 'Delivering $number?';
  }

  @override
  String get storeConfirmDeliveryWarning => 'You cannot undo this.';

  @override
  String get storeConfirmDeliveryYes => 'Yes, deliver it';

  @override
  String get storeConfirmDeliveryNo => 'No, go back';

  @override
  String get storeNotifyButton => 'Notify on WhatsApp';

  @override
  String storeNotifyTitle(String name) {
    return 'Notify $name';
  }

  @override
  String get storeNotifyTitleNoName => 'Notify the recipient';

  @override
  String storeNotifyLead(String number) {
    return '$number is at the store.';
  }

  @override
  String get storeNotifyBody =>
      'The recipient does not have the Yadony app. The message tells them where and when to come, with their code.';

  @override
  String get storeNotifyLater => 'Later';

  @override
  String get storeNotifyNotOpened =>
      'WhatsApp did not open. Check that it is installed.';

  @override
  String get storeNotifyUnavailable =>
      'This recipient can no longer be notified from here.';

  @override
  String get storeNotifyOffline => 'No network. Try again once you are online.';

  @override
  String get storeNotifyFailed =>
      'The message could not be prepared. Try again.';

  @override
  String get storeIssueTitle => 'Report a problem';

  @override
  String storeIssueQuestion(String number) {
    return 'What is wrong with $number?';
  }

  @override
  String get storeIssueDamaged => 'Damaged parcel';

  @override
  String get storeIssueOpened => 'Opened parcel';

  @override
  String get storeIssueWrongParcel => 'Wrong parcel';

  @override
  String get storeIssueMissing => 'Missing parcel';

  @override
  String get storeIssuePhoto => 'Take a photo';

  @override
  String get storeIssuePhotoHint => 'Optional, but it helps.';

  @override
  String get storeIssuePhotoAdded => 'Photo added';

  @override
  String get storeIssuePhotoRemove => 'Remove photo';

  @override
  String get storeIssuePhotoFailed =>
      'The photo could not be taken. You can send without it.';

  @override
  String get storeIssueNotice => 'The company and the sender will be told.';

  @override
  String get storeIssueSent =>
      'Problem reported. The company and the sender have been told.';

  @override
  String get storeIssueAlready =>
      'This problem is already reported. Nothing more to do.';

  @override
  String get storeHandedOverTitle => 'Already handed over';

  @override
  String get storeHandedOverLead =>
      'This parcel is already with the traveler. Nothing to do.';

  @override
  String get storeRowHandedOverAt => 'Handed over on';

  @override
  String get storeDeliveredAlreadyTitle => 'Parcel already delivered';

  @override
  String get storeDeliveredAlreadyLead =>
      'This parcel is already delivered to the recipient. Nothing to do.';

  @override
  String get storeRowDeliveredAt => 'Delivered on';

  @override
  String get storeConfirmDeliveryQuestionGeneric => 'Delivering this parcel?';

  @override
  String get carrierTripsTileTitle => 'My trips to do';

  @override
  String get carrierTripsTileSubtitle => 'Given by the company';

  @override
  String get carrierTripsTitle => 'My trips to do';

  @override
  String carrierTripsForCompany(String company) {
    return 'For $company';
  }

  @override
  String get carrierTripsEmptyTitle => 'No trips yet';

  @override
  String get carrierTripsEmptyBody =>
      'When your company gives you a trip, it shows up here.';

  @override
  String carrierTripRoute(String from, String to) {
    return '$from to $to';
  }

  @override
  String carrierTripParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
      zero: 'No parcels',
    );
    return '$_temp0';
  }

  @override
  String get carrierTripDetailTitle => 'My trip';

  @override
  String get carrierTripParcelsHeader => 'The parcels';

  @override
  String get carrierTripNoParcels => 'No parcels yet.';

  @override
  String carrierTripPickUpAt(String store) {
    return 'Pick up the parcels: $store';
  }

  @override
  String carrierTripDropAt(String store) {
    return 'Drop them off: $store';
  }

  @override
  String get carrierTripNoScan =>
      'You don\'t scan anything. The store takes care of it.';

  @override
  String get carrierTripTookButton => 'I took the parcels';

  @override
  String get carrierTripArrivedButton => 'I have arrived';

  @override
  String get carrierTripButtonsNote =>
      'These buttons are optional. The first tap counts: yours or the storekeeper\'s.';

  @override
  String get carrierTripQueuedNote =>
      'No network. It will be sent once you\'re back online.';

  @override
  String get carrierTripActionSaved => 'Done.';

  @override
  String get carrierTripActionFailed => 'Not sent';

  @override
  String get carrierTripStatusExpected => 'Expected';

  @override
  String get carrierTripStatusAtStore => 'At the store';

  @override
  String get carrierTripStatusWithYou => 'With you';

  @override
  String get carrierTripStatusArrived => 'Dropped off';

  @override
  String get carrierTripStatusOther => 'In progress';

  @override
  String get carrierTripNotFoundTitle => 'This trip is no longer yours';

  @override
  String get carrierTripNotFoundBody =>
      'Your company may have removed it, or it is over.';

  @override
  String storeDeliverWrongBodyNamed(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tries left. Ask $name for the code again.',
      one: '1 try left. Ask $name for the code again.',
    );
    return '$_temp0';
  }

  @override
  String get storeDeliveredBodyGeneric => 'The parcel is delivered. All done.';

  @override
  String get storeIssueQuestionGeneric => 'What\'s wrong with this parcel?';

  @override
  String get carrierTripDetailsPending =>
      'The details of this trip are not available yet.';

  @override
  String inviteTitle(String company) {
    return '$company invites you';
  }

  @override
  String get inviteTitleAnon => 'A company invites you';

  @override
  String inviteRoleStorekeeperAt(String store) {
    return 'Storekeeper · $store';
  }

  @override
  String get inviteBodyTraveler => 'You will carry the parcels of its trips.';

  @override
  String get inviteBodyStorekeeper =>
      'You will receive and hand over parcels at the store.';

  @override
  String get inviteConfirmNote => 'The company will then confirm you.';

  @override
  String get invitationStorekeeperKycNotice =>
      'You can accept. Your ID will be needed before you scan parcels.';

  @override
  String get inviteAccept => 'Accept';

  @override
  String get inviteRefuse => 'Decline';

  @override
  String get inviteWaitingTitle => 'Waiting for the company';

  @override
  String get inviteWaitingBody =>
      'We will let you know as soon as it confirms.';

  @override
  String get inviteStepAccount => 'Account';

  @override
  String get inviteStepIdentity => 'Identity';

  @override
  String get inviteStepConfirmation => 'Approval';

  @override
  String get inviteStepDone => 'Done';

  @override
  String get inviteStepPending => 'Pending';

  @override
  String get inviteWaitingButton => 'Got it';

  @override
  String get inviteInvalidTitle => 'This link no longer works';

  @override
  String get inviteInvalidBody =>
      'An invite link works once and lasts 7 days. Ask the company for a new link.';

  @override
  String get inviteInvalidButton => 'Back to home';

  @override
  String invitationBannerMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count team invitations',
      one: '1 team invitation',
    );
    return '$_temp0';
  }

  @override
  String get invitationBannerHint => 'Tap to answer';

  @override
  String get invitationsTitle => 'Team invitations';

  @override
  String get invitationsEmpty => 'No pending invitations.';

  @override
  String get invitationAcceptedMessage => 'You are now in the team.';

  @override
  String get invitationRefusedMessage => 'Invitation declined.';

  @override
  String get inviteScreenTitle => 'Team invite';

  @override
  String get inviteKycTitle => 'Verify your identity first';

  @override
  String get inviteKycBody =>
      'After the check, you come back here and tap Accept.';

  @override
  String get inviteVerifyIdentity => 'Verify my identity';

  @override
  String get inviteLater => 'Not now';

  @override
  String get inviteUnavailableTitle => 'Invitation unavailable';

  @override
  String get inviteUnavailableBody =>
      'This invitation is not available right now.';

  @override
  String get inviteInvalidUsernameNote => 'Invited by username? Open Profile.';

  @override
  String get inviteKycWhy =>
      'Anyone who receives parcels must have a verified identity. It takes a few minutes, with an ID document and a selfie.';

  @override
  String pendingExitWrite(String name) {
    return 'Message $name';
  }

  @override
  String get pendingExitWriteFallback => 'Message';

  @override
  String get pendingExitMessages => 'Messages';

  @override
  String get pendingExitSupport => 'Support';

  @override
  String get pendingListUpdated =>
      'Something changed in the meantime: check before answering.';

  @override
  String get errorDeclarationNotOpenTitle => 'Declaration already handled';

  @override
  String get errorDeclarationNotOpenMessage =>
      'This declaration no longer expects this answer. Refresh the screen.';

  @override
  String get errorDeclarationListStaleTitle => 'Parcel list out of date';

  @override
  String get errorDeclarationListStaleMessage =>
      'A parcel in this list has changed since you last viewed it. Nothing was confirmed: refresh the screen.';

  @override
  String get errorDeclarationNotFoundTitle => 'Declaration not found';

  @override
  String get errorDeclarationNotFoundMessage =>
      'This declaration does not exist.';

  @override
  String get errorAbsenceReportOpenTitle => 'No-show report in progress';

  @override
  String get errorAbsenceReportOpenMessage =>
      'A no-show report is in progress for this parcel: it decides what happens next.';

  @override
  String get errorDeliveryDisputeOpenTitle => 'Delivery dispute in progress';

  @override
  String get errorDeliveryDisputeOpenMessage =>
      'A dispute is open on this parcel\'s delivery: the Yadony team decides before any new declaration.';

  @override
  String get errorBidNotDeliverableTitle => 'Parcel not on its way';

  @override
  String get errorBidNotDeliverableMessage =>
      'This parcel is not being delivered.';

  @override
  String get errorParcelAlreadyDeliveredTitle => 'Parcel already delivered';

  @override
  String get errorParcelAlreadyDeliveredMessage =>
      'This parcel has already been delivered. Refresh the screen.';

  @override
  String get errorInvalidDeclarationActionTitle => 'Unknown action';

  @override
  String get errorInvalidDeclarationActionMessage =>
      'This action does not exist for a parcel declaration.';

  @override
  String pendingAskHandoverTitle(String name) {
    return 'Did you hand your parcel to $name?';
  }

  @override
  String pendingAskHandoverDeadline(String when) {
    return 'Drop-off deadline: $when.';
  }

  @override
  String pendingAskHandoverBody(String name) {
    return '$name hasn\'t recorded the handover in the app yet.';
  }

  @override
  String get pendingAskHandoverYes => 'Yes, I handed it over';

  @override
  String get pendingAskHandoverNotYet => 'No, not yet';

  @override
  String pendingConfirmHandoverBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count replies needed',
      one: '1 reply needed',
    );
    return '$_temp0';
  }

  @override
  String pendingConfirmHandoverTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Did you receive these parcels?',
      one: 'Did you receive this parcel?',
    );
    return '$_temp0';
  }

  @override
  String pendingConfirmHandoverBody(int count, String trip) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'These senders say they handed you their parcels for $trip.',
      one: 'This sender says they handed you their parcel for $trip.',
    );
    return '$_temp0 Reply to keep using Yadony.';
  }

  @override
  String pendingParcelDeclaredOn(String summary, String day) {
    return '$summary · handed over on $day';
  }

  @override
  String get pendingNotReceived => 'Not received';

  @override
  String get pendingReceived => 'Received';

  @override
  String get pendingReceivedAll => 'I received them all';

  @override
  String get pendingConfirmHandoverFootnote =>
      'Made a mistake? You can correct your answer from the parcel page.';

  @override
  String pendingConfirmOneTitle(String name) {
    return 'Did you receive $name\'s parcel?';
  }

  @override
  String pendingConfirmOneTitleElided(String name) {
    return 'Did you receive $name\'s parcel?';
  }

  @override
  String get pendingConfirmOnePhotoNote =>
      'We\'ll suggest a photo of the parcel. It\'s optional, but protects you in case of disagreement.';

  @override
  String get pendingConfirmOneResponsibility =>
      'The parcel will be your responsibility until delivery.';

  @override
  String get pendingConfirmOneYes => 'Yes, I received it';

  @override
  String get pendingDenyTitle =>
      'Are you sure you didn\'t receive this parcel?';

  @override
  String get pendingDenyBody =>
      'Check carefully before confirming: your answer opens a dispute.';

  @override
  String get pendingDenySenderRole => 'Sender';

  @override
  String get pendingDenyContent => 'Contents';

  @override
  String get pendingDenyWeight => 'Weight';

  @override
  String get pendingDenyTrip => 'Trip';

  @override
  String get pendingDenyDeclaredAt => 'Handover declared';

  @override
  String get pendingDenyTrackingNumber => 'Parcel no.';

  @override
  String pendingDenyNotice(String name) {
    return 'We\'ll let $name know, and the Yadony team will review the dispute with you both.';
  }

  @override
  String get pendingDenyYes => 'Yes, I didn\'t receive it';

  @override
  String pendingCertifyTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Do you confirm you received these $count parcels?',
      one: 'Do you confirm you received this parcel?',
    );
    return '$_temp0';
  }

  @override
  String get pendingCertifyBody =>
      'Check each parcel. Once confirmed, they are your responsibility until delivery.';

  @override
  String get pendingCertifyTotal => 'Total';

  @override
  String pendingCertifyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
    );
    return '$_temp0';
  }

  @override
  String get pendingCertifyMissing =>
      'One is missing? Go back and answer parcel by parcel.';

  @override
  String get pendingCertifyYes => 'Yes, I confirm';

  @override
  String get pendingPhotoOptional => 'Optional';

  @override
  String get pendingPhotoSkip => 'Skip';

  @override
  String pendingPhotoTitle(String name) {
    return 'Take a photo of $name\'s parcel';
  }

  @override
  String pendingPhotoTitleElided(String name) {
    return 'Take a photo of $name\'s parcel';
  }

  @override
  String get pendingPhotoHelp =>
      'Fit the whole parcel in the frame, with the label visible if possible.';

  @override
  String get pendingPhotoTake => 'Take the photo';

  @override
  String get pendingPhotoTaken => 'Photo taken';

  @override
  String get pendingPhotoDone => 'Done';

  @override
  String pendingPhotosBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels confirmed',
      one: '1 parcel confirmed',
    );
    return '$_temp0';
  }

  @override
  String get pendingPhotosTitle => 'Would you like to photograph the parcels?';

  @override
  String get pendingPhotosBody =>
      'Optional. A photo protects you in case of disagreement at delivery.';

  @override
  String get pendingPhotoSlot => 'Add a photo';

  @override
  String get pendingPhotosSkipAll => 'Skip photos';

  @override
  String get pendingPhotoFailed => 'Photo not sent';

  @override
  String get parcelDeclarationHandoverTitle => 'Parcel handed over?';

  @override
  String parcelDeclarationHandoverBody(String name) {
    return 'If $name has your parcel but didn\'t scan the QR code, say so here: $name will confirm receipt.';
  }

  @override
  String get parcelDeclarationHandoverButton => 'I handed it over';

  @override
  String parcelDeclarationHandoverConfirmTitle(String name) {
    return 'Did you hand your parcel to $name?';
  }

  @override
  String parcelDeclarationSent(String name) {
    return 'Noted: $name needs to confirm receipt.';
  }

  @override
  String chatHandoverPrompt(String name) {
    return 'Handed your parcel to $name?';
  }

  @override
  String pendingAskDeliveryTitle(String name) {
    return 'Did you deliver $name\'s parcel?';
  }

  @override
  String pendingAskDeliveryTitleElided(String name) {
    return 'Did you deliver $name\'s parcel?';
  }

  @override
  String pendingAskDeliveryArrived(String city, String day) {
    return 'Your trip arrived in $city on $day.';
  }

  @override
  String get pendingAskDeliveryNoCode =>
      'No pickup code has been entered for this parcel.';

  @override
  String pendingDeliveryFor(String name) {
    return 'For $name';
  }

  @override
  String get pendingDeliveryPhotoTitle => 'Delivery photo';

  @override
  String get pendingDeliveryPhotoHelp =>
      'Optional, useful in case of a dispute';

  @override
  String get pendingAskDeliveryYes => 'Yes, I delivered it';

  @override
  String get pendingAskDeliveryNotYet => 'Not yet';

  @override
  String get pendingSendWithoutPhoto => 'Send without photo';

  @override
  String get errorDeliveryPhotoFailedTitle => 'The photo couldn\'t be sent';

  @override
  String get errorDeliveryPhotoFailedMessage =>
      'Try again, or declare the delivery without a photo.';

  @override
  String pendingConfirmDeliveryTitle(String name) {
    return '$name says they delivered your parcel';
  }

  @override
  String pendingConfirmDeliveryAsk(String recipient) {
    return 'Check with $recipient before answering.';
  }

  @override
  String get pendingConfirmDeliveryAskFallback =>
      'Check with the recipient before answering.';

  @override
  String pendingConfirmDeliveryWhen(String moment) {
    return 'Delivered on $moment';
  }

  @override
  String pendingConfirmDeliveryPhotoBy(String place, String name) {
    return '$place · photo by $name';
  }

  @override
  String pendingConfirmDeliveryAuto(int hours, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Without an answer, the delivery reported by $name will be confirmed automatically in $hours h.',
      zero:
          'Without an answer, the delivery reported by $name will be confirmed automatically in less than an hour.',
    );
    return '$_temp0';
  }

  @override
  String get parcelDeclarationReceivedTitle => 'Parcel arrived?';

  @override
  String parcelDeclarationReceivedBody(String name) {
    return 'If the recipient got the parcel, confirm it: $name will be paid.';
  }

  @override
  String get parcelDeclarationReceivedBodyCash =>
      'If the recipient got the parcel, let us know: the delivery will be confirmed.';

  @override
  String get parcelDeclarationReceivedConfirmTitle => 'Confirm receipt?';

  @override
  String parcelDeclarationReceivedConfirmBody(String name) {
    return '$name will be paid. This can\'t be undone.';
  }

  @override
  String get parcelDeclarationReceivedConfirmBodyCash =>
      'The delivery will be confirmed. This can\'t be undone.';

  @override
  String get parcelDeclarationReceivedConfirm => 'Confirm';

  @override
  String get parcelDeclarationDeliveredTitle => 'Parcel delivered?';

  @override
  String get parcelDeclarationDeliveredBody =>
      'If the recipient didn\'t give you their pickup code, declare the delivery here.';

  @override
  String get parcelDeclarationDeliveredButton => 'I delivered it';

  @override
  String get parcelDeclarationReceivedDone => 'Delivery confirmed.';

  @override
  String get pendingDeniedNoticeBadge => 'Dispute opened';

  @override
  String pendingDeniedNoticeTitle(String name) {
    return '$name says they didn\'t receive your parcel';
  }

  @override
  String pendingDeniedNoticeBody(String moment) {
    return 'You said you handed it over on $moment. A dispute is open: the Yadony team will contact you both.';
  }

  @override
  String get pendingDeniedNoticeBodyNoMoment =>
      'A dispute is open: the Yadony team will contact you both.';

  @override
  String get pendingDeniedNoticeProofTitle => 'Get your proof ready';

  @override
  String get pendingDeniedNoticeProofBody =>
      'Handover photo, messages exchanged, meeting place and time.';

  @override
  String get pendingDeniedNoticeSafeTitle => 'Your parcel stays protected';

  @override
  String get pendingDeniedNoticeSafeBody =>
      'Nothing is cancelled or paid out until the team decides.';

  @override
  String get pendingDeniedNoticeOk => 'Got it';

  @override
  String get pendingDeniedNoticeMistake => 'I haven\'t handed it over yet';

  @override
  String pendingDeliveryDeniedTitle(String name) {
    return '$name says the parcel wasn\'t received';
  }

  @override
  String pendingDeliveryDeniedBody(String recipient, String moment) {
    return 'You declared you delivered it to $recipient on $moment.';
  }

  @override
  String pendingDeliveryDeniedBodyNoRecipient(String moment) {
    return 'You declared you delivered it on $moment.';
  }

  @override
  String get pendingDeliveryDeniedBlocked =>
      'The delivery stays unconfirmed until this disagreement is settled.';

  @override
  String get pendingDeliveryDeniedContestTitle => 'Did you deliver it?';

  @override
  String get pendingDeliveryDeniedContestBody =>
      'Contest with your proof: photo, messages, handover place.';

  @override
  String get pendingDeliveryDeniedWithdrawTitle => 'Still have the parcel?';

  @override
  String get pendingDeliveryDeniedWithdrawBody =>
      'It goes back to “to deliver”. Arrange a new meeting.';

  @override
  String get pendingDeliveryDeniedContest => 'Contest';

  @override
  String get pendingDeliveryDeniedWithdraw => 'I didn\'t deliver it';

  @override
  String parcelDeclarationWaitingTraveler(String name) {
    return 'Handover declared: $name needs to confirm.';
  }

  @override
  String parcelDeclarationWaitingSender(String name, String moment) {
    return 'Delivery declared: $name needs to confirm. Automatic confirmation on $moment.';
  }

  @override
  String parcelDeclarationWaitingSenderNoAuto(String name) {
    return 'Delivery declared: $name needs to confirm.';
  }

  @override
  String get parcelDeclarationCorrectTitle => 'You answered “Not received”';

  @override
  String get parcelDeclarationCorrectBody =>
      'A dispute is open. If you do have the parcel after all, correct your answer.';

  @override
  String get parcelDeclarationCorrectButton => 'I received it';

  @override
  String get parcelDeclarationCorrected =>
      'Answer corrected: the handover is confirmed.';

  @override
  String get parcelDeclarationWithdrawn => 'Declaration withdrawn.';

  @override
  String get bidWizardTitle => 'Make a request';

  @override
  String stepProgressSemantics(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get bidWizardNext => 'Next';

  @override
  String get bidWizardPrevious => 'Previous';

  @override
  String get bidWizardMissingHint => 'Fill in what is in orange';

  @override
  String get bidWizardWeightTitle => 'How many kilos do you want to send?';

  @override
  String get bidWizardItemsTitle => 'Which items are you sending?';

  @override
  String bidWizardKgLeft(String kg) {
    return '$kg kg left in the traveler\'s suitcase.';
  }

  @override
  String get bidWizardWeightTip =>
      'Rule of thumb: a phone weighs about 0.5 kg, a pair of shoes about 1 kg.';

  @override
  String get bidWizardPriceForWeight => 'Price for this weight';

  @override
  String bidWizardPricePerKgIncl(String price) {
    return '$price / kg, service fee included';
  }

  @override
  String get bidWizardComposeTitle => 'Build your parcel';

  @override
  String get bidWizardFixedPriceItems => 'Fixed-price items';

  @override
  String get bidWizardByKilo => 'By the kilo';

  @override
  String bidWizardKgPriceAndLeft(String price, String kg) {
    return '$price / kg · $kg kg left';
  }

  @override
  String bidWizardKgPrice(String price) {
    return '$price / kg';
  }

  @override
  String bidWizardSelectionFeesIncluded(String selection) {
    return '$selection, fees included';
  }

  @override
  String get bidWizardRequired => 'Required';

  @override
  String get bidWizardPhotoTitle => 'Parcel photo';

  @override
  String get bidWizardPhotoMinimum => 'At least 1 photo';

  @override
  String get bidWizardMissingWeight => 'Choose the weight with + or a shortcut';

  @override
  String get bidWizardMissingItems => 'Choose at least one item';

  @override
  String get bidWizardMissingProposal => 'Enter the price you are offering';

  @override
  String get bidWizardWeightLess => 'Remove 0.5 kg';

  @override
  String get bidWizardWeightMore => 'Add 0.5 kg';

  @override
  String bidWizardYourPrice(String symbol) {
    return 'Your price ($symbol)';
  }

  @override
  String get bidWizardParcelTitle => 'Show us your parcel';

  @override
  String get bidWizardParcelSubtitle =>
      'The photo protects both sides if the parcel handed over does not match the description.';

  @override
  String get bidWizardContentQuestion => 'What is inside?';

  @override
  String get bidWizardOtherChip => 'Other';

  @override
  String get bidWizardOtherLabel => 'Describe the contents';

  @override
  String get bidWizardOtherHint => 'E.g. phone parts, toys';

  @override
  String get bidWizardMissingPhoto => 'Add a photo of the parcel';

  @override
  String get bidWizardPhotoUploading => 'Please wait, the photo is uploading';

  @override
  String get bidWizardMissingContent => 'Tap at least one content type';

  @override
  String get bidWizardMissingOther => 'Write what the parcel contains';

  @override
  String get bidWizardRecipientTitle => 'Who is receiving the parcel?';

  @override
  String get bidWizardYadonyAccount => 'The recipient has a Yadony account';

  @override
  String get bidWizardYadonyAccountOff =>
      'Tick to choose them by their username.';

  @override
  String get bidWizardYadonyAccountOn =>
      'They follow the parcel in their app and confirm receipt.';

  @override
  String get bidWizardNameLabel => 'First and last name';

  @override
  String get bidWizardPhoneLabel => 'Phone, they will get the pickup code';

  @override
  String get bidWizardPickSavedRecipient => 'Choose from my recipients';

  @override
  String get bidWizardValueSub => 'Purchase or replacement price';

  @override
  String get bidWizardMissingAccount => 'Choose the recipient\'s account';

  @override
  String get bidWizardMissingName => 'Enter the first and last name';

  @override
  String get bidWizardMissingPhone => 'Enter the phone number';

  @override
  String get bidWizardMissingValue => 'Enter the estimated parcel value';

  @override
  String get bidWizardSummaryTitle => 'All good?';

  @override
  String bidWizardEditTile(String label) {
    return 'Edit $label';
  }

  @override
  String get bidWizardPayQuestion => 'How do you want to pay?';

  @override
  String get bidWizardCardShort => 'Money protected by Yadony';

  @override
  String get bidWizardCardLong =>
      'Held by Yadony, paid to the traveler on delivery. Refunded if the parcel doesn\'t arrive.';

  @override
  String get bidWizardMobileMoneyShort => 'Once the traveler agrees';

  @override
  String get bidWizardMobileMoneyLong =>
      'You get the payment request on your phone when the traveler accepts.';

  @override
  String get bidWizardCashShort => 'Hand to hand, no protection';

  @override
  String get bidWizardCashLong =>
      'You pay the traveler when you hand over the parcel. Yadony can\'t refund you.';

  @override
  String get bidWizardTotalCard => 'Card total, fees included';

  @override
  String get bidWizardTotalMobileMoney => 'Mobile money total';

  @override
  String get bidWizardTotalCash => 'Cash total';

  @override
  String bidWizardPayButton(String amount) {
    return 'Pay $amount';
  }

  @override
  String get bidWizardSendButton => 'Send my request';

  @override
  String get bidPromoAppliedTitle => 'Promo code applied';

  @override
  String get bidPromoRemove => 'Remove the promo code';

  @override
  String bidPromoPriceBefore(String price) {
    return 'Price without the code: $price';
  }

  @override
  String get bidWizardPromoLink => '+ Promo code';

  @override
  String get bidWizardPriceDetail => 'See details';

  @override
  String get bidWizardApplyPromo => 'Apply';

  @override
  String get bidWizardTileWeight => 'Weight';

  @override
  String get bidWizardTileParcel => 'Parcel';

  @override
  String get bidWizardTileRecipient => 'Recipient';

  @override
  String get bidWizardTileValue => 'Value';

  @override
  String bidWizardTilePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'no photo',
    );
    return '$_temp0';
  }

  @override
  String bidWizardTileParcelValue(String contents, String photos) {
    return '$contents, with $photos';
  }

  @override
  String bidWizardTileCustomsSigned(String value) {
    return '$value, customs signed';
  }

  @override
  String pendingConfirmDeliveryAutoPaid(int hours, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Without an answer, the delivery will be confirmed automatically in $hours h and $name will be paid.',
      zero:
          'Without an answer, the delivery will be confirmed automatically in less than an hour and $name will be paid.',
    );
    return '$_temp0';
  }

  @override
  String pendingConfirmDeliveryAutoCash(int hours, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'Parcel paid in cash: without an answer, the delivery reported by $name will be confirmed automatically in $hours h.',
      zero:
          'Parcel paid in cash: without an answer, the delivery reported by $name will be confirmed automatically in less than an hour.',
    );
    return '$_temp0';
  }

  @override
  String get pendingDeliveryDeniedBlockedPaid =>
      'Your payment is on hold until this disagreement is settled.';

  @override
  String get pendingDeliveryDeniedBlockedCash =>
      'Parcel paid in cash: the delivery stays unconfirmed until this disagreement is settled.';

  @override
  String get errorDeliveryDisputeDecidedTitle => 'Delivery already decided';

  @override
  String get errorDeliveryDisputeDecidedMessage =>
      'The Yadony team has already decided a dispute on this delivery: it can no longer be declared. Use the recipient\'s pickup code or contact support.';

  @override
  String get errorDeclarationListEmptyTitle => 'No parcel to confirm';

  @override
  String get errorDeclarationListEmptyMessage =>
      'The list of parcels to confirm is empty. Nothing was confirmed: refresh the screen.';

  @override
  String get errorNoShowAlreadyReportedTitle => 'Absence already reported';

  @override
  String get errorNoShowAlreadyReportedMessage =>
      'An absence has already been reported for this parcel.';

  @override
  String get errorNoShowTooEarlyTitle => 'Too early to report an absence';

  @override
  String get errorNoShowTooEarlyMessage =>
      'You can report an absence once the scheduled handover deadline has passed.';

  @override
  String get errorNoShowContestationClosedTitle => 'Contest period over';

  @override
  String get errorNoShowContestationClosedMessage =>
      'The deadline to contest this absence report has passed.';

  @override
  String get parcelDeclarationDeliveryDecided =>
      'The Yadony team has already decided a dispute on this delivery: you can no longer declare it. Use the recipient\'s pickup code or contact support.';

  @override
  String get bidWizardMissingWeightOrItem => 'Choose a weight or an item';

  @override
  String bidWizardTileItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String bidWizardTileWeightAndItems(String weight, String items) {
    return '$weight + $items';
  }

  @override
  String get bidWizardSummaryProposal => 'Your offer';

  @override
  String bidWizardEditProposal(String amount) {
    return 'Edit your offer: $amount';
  }

  @override
  String get externalParcelBadge => 'Outside Yadony';

  @override
  String get externalParcelStepAtDeparture => 'Registered';

  @override
  String get externalParcelStepWithTraveler => 'Handed to the traveler';

  @override
  String get externalParcelStepArrived => 'Arrived';

  @override
  String get externalParcelStepDelivered => 'Delivered';

  @override
  String get externalParcelStepReturned => 'Returned to sender';

  @override
  String get externalParcelStepCancelled => 'Cancelled';

  @override
  String get externalParcelDelivered => 'I delivered it';

  @override
  String get externalParcelNotify => 'Notify';

  @override
  String externalParcelTitle(String category, String weight) {
    return '$category · $weight kg';
  }

  @override
  String externalParcelNumber(String number) {
    return 'No. $number';
  }

  @override
  String get externalParcelFilterExternal => 'Outside Yadony';

  @override
  String externalShipmentFor(String name) {
    return 'For $name';
  }

  @override
  String get externalClaimNotYours =>
      'No parcel found with this number for your account. Check the number, or ask the traveler to check your phone number.';

  @override
  String get externalClaimNotYoursLink =>
      'This parcel is not linked to your phone number. Ask the traveler to check it.';

  @override
  String get externalClaimTooMany =>
      'Too many attempts. Try again in a few minutes.';

  @override
  String get externalClaimAdded => 'Added to your parcels';

  @override
  String get externalClaimSeeParcels => 'View my parcels';

  @override
  String externalShipmentFrom(String name) {
    return 'From $name';
  }

  @override
  String externalShipmentCarriedBy(String name) {
    return 'Carried by $name';
  }

  @override
  String get externalShipmentDetailTitle => 'Outside Yadony parcel';

  @override
  String externalShipmentRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get externalShipmentStepsTitle => 'Steps';

  @override
  String get externalShipmentNoSteps => 'No step recorded yet.';

  @override
  String get externalShipmentOpenTracking => 'Open tracking';

  @override
  String get externalShipmentTrackingOpenFailed => 'Couldn\'t open tracking';

  @override
  String get externalShipmentLoadFailed =>
      'Your outside Yadony parcels couldn\'t be loaded.';

  @override
  String get errorExternalParcelTransitionTitle => 'Parcel already updated';

  @override
  String get errorExternalParcelTransitionMessage =>
      'This parcel moved to another step in the meantime. The list has just been refreshed.';

  @override
  String get externalParcelFormTitle => 'New parcel';

  @override
  String get externalParcelFormPhotoSection => 'Parcel photo';

  @override
  String get externalParcelFormParcelSection => 'Parcel';

  @override
  String get externalParcelFormSenderSection => 'Sender';

  @override
  String get externalParcelFormRecipientSection => 'Recipient';

  @override
  String get externalParcelFormPhotoAdd => 'Add a photo';

  @override
  String get externalParcelFormPhotoAddHint =>
      'Take a photo of the parcel or pick one.';

  @override
  String get externalParcelFormPhotoChange => 'Change photo';

  @override
  String get externalParcelFormPhotoUploading => 'Uploading the photo…';

  @override
  String get externalParcelFormTakePhoto => 'Take a photo';

  @override
  String get externalParcelFormPickPhoto => 'Choose from gallery';

  @override
  String get externalParcelFormWeightLabel => 'Parcel weight (kg)';

  @override
  String get externalParcelFormWeightHint => '12.5';

  @override
  String externalParcelFormWeightRemaining(String weight) {
    return '$weight left on this trip';
  }

  @override
  String get externalParcelFormCategoryLabel => 'Parcel type';

  @override
  String get externalParcelFormCategoryHint => 'What is in the parcel?';

  @override
  String get externalParcelFormSenderNameLabel => 'Sender\'s name';

  @override
  String get externalParcelFormSenderPhoneLabel => 'Sender\'s phone';

  @override
  String get externalParcelFormRecipientNameLabel => 'Recipient\'s name';

  @override
  String get externalParcelFormRecipientPhoneLabel => 'Recipient\'s phone';

  @override
  String get externalParcelFormSubmit => 'Save parcel';

  @override
  String get externalParcelFormPhotoRequired => 'Add a photo of the parcel.';

  @override
  String get externalParcelFormPhotoTooLarge =>
      'This photo is too large. Choose another one.';

  @override
  String get externalParcelFormPhotoInvalid =>
      'This file is not a usable photo. Choose another one.';

  @override
  String get externalParcelFormPhotoUploadFailed =>
      'The photo could not be uploaded. Try again.';

  @override
  String get externalParcelFormPhotoUploadingWait =>
      'The photo is still uploading. Wait a moment.';

  @override
  String get externalParcelFormWeightRequired => 'Enter the parcel weight.';

  @override
  String get externalParcelFormWeightInvalid =>
      'Enter a weight of at least 0.1 kg.';

  @override
  String get externalParcelFormWeightExceeds =>
      'This weight is more than the space left on this trip.';

  @override
  String get externalParcelFormCategoryRequired => 'Choose the parcel type.';

  @override
  String get externalParcelFormCategoryInvalid =>
      'This type is not recognized. Choose another one.';

  @override
  String get externalParcelFormNameRequired => 'Enter a name.';

  @override
  String get externalParcelFormPhoneRequired => 'Enter a phone number.';

  @override
  String get externalParcelFormPhoneInvalid => 'This number is not valid.';

  @override
  String get errorExternalParcelNotEligibleTitle => 'Trip not eligible';

  @override
  String get errorExternalParcelNotEligibleMessage =>
      'This trip cannot take parcels outside Yadony: it must be open, sold by the kilo and not dedicated to one parcel.';

  @override
  String get errorExternalParcelLimitTitle => 'Too many parcels on this trip';

  @override
  String get errorExternalParcelLimitMessage =>
      'This trip already carries the maximum number of parcels outside Yadony. You cannot add more.';

  @override
  String get errorFeatureDisabledTitle => 'Feature unavailable';

  @override
  String get errorFeatureDisabledMessage =>
      'This feature is not available right now. Try again later.';

  @override
  String get externalParcelShareTitleSender => 'Notify the sender';

  @override
  String get externalParcelShareTitleRecipient => 'Notify the recipient';

  @override
  String externalParcelShareHint(String name) {
    return 'Message ready for $name. Yadony sends nothing: it goes out from your phone.';
  }

  @override
  String get externalParcelShareWhatsApp => 'WhatsApp';

  @override
  String get externalParcelShareSms => 'SMS';

  @override
  String get externalParcelShareCopyLink => 'Copy link';

  @override
  String get externalParcelShareLinkCopied => 'Link copied';

  @override
  String get externalParcelShareOpenFailed => 'Couldn\'t open the app';

  @override
  String get externalParcelShareGoneTitle => 'Contacts erased';

  @override
  String get externalParcelShareGoneBody =>
      'This parcel was closed a while ago: the contact details have been erased, so there is nobody left to notify.';

  @override
  String get externalDeliveryTitle => 'Did you deliver this parcel?';

  @override
  String get externalDeliveryYes => 'Delivered';

  @override
  String get externalDeliveryNotYet => 'Not yet';

  @override
  String get externalDeliveryReturned => 'Returned to sender';

  @override
  String get externalParcelOwnerDetailTitle => 'Parcel details';

  @override
  String get externalParcelReturnAction => 'Returned to sender';

  @override
  String get externalParcelCancelAction => 'Cancel parcel';

  @override
  String get externalParcelReturnConfirmTitle =>
      'Return this parcel to the sender?';

  @override
  String get externalParcelReturnConfirmBody =>
      'The parcel will be marked as returned to its sender. You won\'t be able to change it afterwards.';

  @override
  String get externalParcelReturnConfirmYes => 'Yes, returned';

  @override
  String get externalParcelCancelConfirmTitle => 'Cancel this parcel?';

  @override
  String get externalParcelCancelConfirmBody =>
      'The parcel will be cancelled and its kilos will be available again on the trip. This can\'t be undone.';

  @override
  String get externalParcelCancelConfirmYes => 'Cancel parcel';

  @override
  String get externalParcelCancelUnavailable =>
      'The trip has left: this parcel can no longer be cancelled, only delivered or returned.';

  @override
  String get gpShowcaseTabTrips => 'Trips';

  @override
  String get gpShowcaseTabPrices => 'Prices';

  @override
  String get gpShowcaseTabReviews => 'Reviews';

  @override
  String get gpShowcaseTabInfo => 'Info';

  @override
  String get gpShowcaseTabStores => 'Stores';

  @override
  String gpShowcaseStatReviews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews',
      one: '1 review',
      zero: 'no reviews',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseStatTrips => 'trips done';

  @override
  String get gpShowcaseStatResponse => 'to reply';

  @override
  String gpShowcaseOpenTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open departures',
      one: '1 open departure',
      zero: 'No open departure',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseNoTripBody =>
      'Follow to hear about their next departure.';

  @override
  String get gpShowcasePricesTitle => 'Prices for your items';

  @override
  String get gpShowcasePricesBeforeFee =>
      'Traveler\'s price, before service fees. The exact total shows in the request.';

  @override
  String get gpShowcasePerKgTitle => 'Everything else, by the kilo';

  @override
  String get gpShowcasePerKgOnlyTitle => 'Everything is priced by the kilo';

  @override
  String gpShowcasePerKgFrom(String price) {
    return 'From $price per kilo';
  }

  @override
  String get gpShowcasePerKgUnknown =>
      'The price depends on the trip you choose';

  @override
  String gpShowcaseItemAdd(String label) {
    return 'Add: $label';
  }

  @override
  String gpShowcaseItemRemove(String label) {
    return 'Remove: $label';
  }

  @override
  String gpShowcaseSelection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseChooseTrip => 'Choose a trip';

  @override
  String get gpShowcaseSendParcel => 'Send a parcel';

  @override
  String get gpShowcaseMessage => 'Message';

  @override
  String gpShowcaseReviewsOutOf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'from $count reviews',
      one: 'from 1 review',
    );
    return '$_temp0';
  }

  @override
  String get gpShowcaseNoReviewsTitle => 'No reviews yet';

  @override
  String get gpShowcaseNoReviewsBody =>
      'Reviews appear after a delivery. Their identity is verified by Yadony.';

  @override
  String get gpShowcasePickTripTitle => 'Which departure?';

  @override
  String get gpShowcasePickTripAskTitle => 'About which departure?';

  @override
  String gpShowcaseTripKgFree(String kg) {
    return '$kg kg free';
  }

  @override
  String get gpShowcaseTripItemsFit => 'Your items fit';

  @override
  String get gpShowcaseTripKgOnly => 'By the kilo only';

  @override
  String gpShowcaseItemsMissing(String labels) {
    return 'This trip doesn\'t offer: $labels. Add them by weight.';
  }

  @override
  String get gpShowcaseNoTripTitle => 'No open departure';

  @override
  String gpShowcaseNoTripMessage(String name) {
    return '$name has no open departure right now. Follow to hear about the next one.';
  }

  @override
  String get gpShowcaseFollowing =>
      'You\'re following: you\'ll hear about their next departure.';

  @override
  String get gpShowcaseTripsLoadError =>
      'Couldn\'t load their departures right now.';

  @override
  String get shellTabHome => 'Home';

  @override
  String get homeHubServicesTitle => 'Our services';

  @override
  String get homeHubSeeAll => 'See all';

  @override
  String get homeHubCurrentTitle => 'Right now';

  @override
  String homeHubActionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to do',
      one: '1 to do',
    );
    return '$_temp0';
  }

  @override
  String homeHubActionRequestsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests received',
      one: '1 request received',
    );
    return '$_temp0';
  }

  @override
  String get homeHubActionRequestsSubtitle => 'Accept or decline';

  @override
  String get homeHubActionRequestsCta => 'View';

  @override
  String homeHubActionNegotiationsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count price discussions',
      one: '1 price discussion',
    );
    return '$_temp0';
  }

  @override
  String get homeHubActionNegotiationsSubtitle => 'Your turn to reply';

  @override
  String get homeHubActionNegotiationsCta => 'Reply';

  @override
  String get homeHubServiceSendParcel => 'Send a parcel';

  @override
  String get homeHubServicePublishTrip => 'Post a trip';

  @override
  String get homeHubServiceFlights => 'Flights';

  @override
  String get homeHubServiceTrack => 'Track a parcel';

  @override
  String get homeHubServiceScan => 'Scan a parcel';

  @override
  String get homeHubServiceAlerts => 'My alerts';

  @override
  String get homeHubServiceWallet => 'My wallet';

  @override
  String get homeHubServiceReferral => 'Referral';

  @override
  String get homeHubServiceShopping => 'Shopping';

  @override
  String get homeHubServiceTemplates => 'Trip templates';

  @override
  String get homeHubServiceMyParcels => 'My parcels';

  @override
  String get homeHubServiceMyTrips => 'My trips';

  @override
  String get homeHubServiceRecipients => 'My recipients';

  @override
  String get homeHubServiceAddresses => 'My addresses';

  @override
  String get homeHubServicePriceGrid => 'Price list';

  @override
  String get homeHubServiceFavorites => 'My favorites';

  @override
  String get homeHubServiceHelp => 'Help and support';

  @override
  String get homeHubServiceAssistant => 'Assistant';

  @override
  String get homeHubSoon => 'Soon';

  @override
  String get homeHubSoonMessage => 'Coming soon to Yadony';

  @override
  String get homeHubAllServicesTitle => 'All services';

  @override
  String get homeHubFamilySend => 'Send';

  @override
  String get homeHubFamilyTravel => 'Travel';

  @override
  String get homeHubFamilyFlights => 'Flights and alerts';

  @override
  String get homeHubFamilyAccount => 'My account';

  @override
  String get homeHubFamilySoon => 'Coming soon';

  @override
  String get homeHubTravelersTitle => 'Available travelers';

  @override
  String get homeHubParcelsTitle => 'Parcels to carry';

  @override
  String homeHubSeeTravelers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count travelers',
      one: 'See the traveler',
    );
    return '$_temp0';
  }

  @override
  String homeHubSeeParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count parcels',
      one: 'See the parcel',
    );
    return '$_temp0';
  }

  @override
  String get homeHubSeeAllResults => 'See all';

  @override
  String get homeHubEmptyTravelers => 'No travelers right now';

  @override
  String get homeHubEmptyParcels => 'No parcels to carry right now';

  @override
  String get homeHubOffersTitle => 'Our offers';

  @override
  String get homeHubReferralBadge => 'Referral';

  @override
  String get homeHubReferralTitle => 'Invite your friends';

  @override
  String get homeHubReferralBody =>
      'Get a reward when their first parcel is delivered';

  @override
  String get homeHubReferralCta => 'Share my link';

  @override
  String get homeHubListTrips => 'Trips';

  @override
  String get homeHubListParcels => 'Parcels';

  @override
  String homeHubSeriesAlso(String dates) {
    return 'Also on $dates';
  }

  @override
  String homeHubSeriesMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count more',
      one: '+ 1 more',
    );
    return '$_temp0';
  }

  @override
  String homeHubSeriesSheetTitle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name\'s $count departures',
      one: '$name\'s departure',
    );
    return '$_temp0';
  }

  @override
  String get homeHubSeriesSheetSubtitle =>
      'Same person, same trip. Tap a departure to open it.';

  @override
  String get homeHubSeriesThisDeparture => 'This departure';

  @override
  String get homeRouteChange => 'Change';

  @override
  String homeRouteDepartures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count departures',
      one: '1 departure',
      zero: 'No departures',
    );
    return '$_temp0';
  }

  @override
  String homeRouteParcels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
      zero: 'No parcels',
    );
    return '$_temp0';
  }

  @override
  String get homeRouteSourceRecent => 'your last search';

  @override
  String get homeRouteSourceRequest => 'your last request';

  @override
  String get homeRouteSourceAlert => 'your alert';

  @override
  String homeRouteSourceTrip(String date) {
    return 'your trip on $date';
  }

  @override
  String homeRouteSeeDepartures(int count) {
    return 'See all $count departures';
  }

  @override
  String get homeRouteAlertBody =>
      'We\'ll tell you as soon as a traveler offers this route.';

  @override
  String get homeRouteAlertBodyParcels =>
      'We\'ll tell you as soon as a parcel is requested on this route.';

  @override
  String get homeRouteEmptyBody => 'New trips are posted every day.';

  @override
  String homeRouteAlsoTo(String city) {
    return 'Also to $city';
  }

  @override
  String get homeRouteSheetTitle => 'Your routes';

  @override
  String get homeRouteSheetSubtitle => 'Choose which one to show on Home.';

  @override
  String get homeRouteOther => 'Another route';

  @override
  String get homeRouteOriginRecent => 'Recent search';

  @override
  String get homeRouteOriginRequest => 'Parcel request';

  @override
  String get homeRouteOriginAlert => 'Route alert';

  @override
  String get homeRouteOtherTravelers => 'Other travelers';

  @override
  String homeRouteRatingSemantics(String rating) {
    return 'Rated $rating out of 5';
  }

  @override
  String get composerQuickHintTrips => 'City, traveler or parcel number';

  @override
  String get composerQuickHintParcels => 'City, sender or parcel number';

  @override
  String get composerQuickTravelers => 'Travelers';

  @override
  String get composerQuickSenders => 'Senders';

  @override
  String get composerQuickCities => 'Cities';

  @override
  String composerQuickTrack(String number) {
    return 'Track parcel $number';
  }

  @override
  String composerQuickTravelerListings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open departures',
      one: '1 open departure',
    );
    return '$_temp0';
  }

  @override
  String composerQuickSenderListings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open requests',
      one: '1 open request',
    );
    return '$_temp0';
  }

  @override
  String composerQuickNoResult(String query) {
    return 'No results for “$query”';
  }

  @override
  String get composerQuickFlexibleDate => 'Flexible date';

  @override
  String get composerRecentTitle => 'Recent';

  @override
  String get composerDestinationsTitle => 'Popular destinations';

  @override
  String get composerQuickClear => 'Clear search';

  @override
  String get composerSectionWhatISend => 'What I\'m sending';

  @override
  String get ratingMeaningTraveler1Title => 'very bad';

  @override
  String get ratingMeaningTraveler1Body =>
      'Serious problem: parcel not as described, no-show at the handover, or unacceptable behaviour.';

  @override
  String get ratingMeaningTraveler2Title => 'disappointing';

  @override
  String get ratingMeaningTraveler2Body =>
      'Several issues: major delay, unreachable or badly packed parcel.';

  @override
  String get ratingMeaningTraveler3Title => 'okay';

  @override
  String get ratingMeaningTraveler3Body =>
      'The parcel left, but there was a real problem.';

  @override
  String get ratingMeaningTraveler4Title => 'good';

  @override
  String get ratingMeaningTraveler4Body =>
      'Everything went well, with one small detail to improve.';

  @override
  String get ratingMeaningTraveler5Title => 'perfect';

  @override
  String get ratingMeaningTraveler5Body =>
      'On time, parcel as announced. I recommend.';

  @override
  String get ratingMeaningSender1Title => 'very bad';

  @override
  String get ratingMeaningSender1Body =>
      'Serious problem: parcel lost, damaged or never delivered, or unacceptable behaviour.';

  @override
  String get ratingMeaningSender2Title => 'disappointing';

  @override
  String get ratingMeaningSender2Body =>
      'Several issues: major delivery delay, unreachable or parcel mishandled.';

  @override
  String get ratingMeaningSender3Title => 'okay';

  @override
  String get ratingMeaningSender3Body =>
      'The parcel arrived, but with a real problem (delay, little news).';

  @override
  String get ratingMeaningSender4Title => 'good';

  @override
  String get ratingMeaningSender4Body =>
      'Well delivered, with one small detail to improve.';

  @override
  String get ratingMeaningSender5Title => 'perfect';

  @override
  String get ratingMeaningSender5Body =>
      'Delivered on time, in good condition, always reachable. I recommend.';

  @override
  String get ratingTagTravelerOnTime => 'on time';

  @override
  String get ratingTagTravelerParcelAsDescribed => 'parcel as described';

  @override
  String get ratingTagTravelerWellPacked => 'well packed';

  @override
  String get ratingTagTravelerReachable => 'reachable';

  @override
  String get ratingTagTravelerPleasant => 'pleasant';

  @override
  String get ratingTagTravelerNoShow => 'no-show at the handover';

  @override
  String get ratingTagTravelerParcelNotAsDescribed => 'parcel not as described';

  @override
  String get ratingTagTravelerBadlyPacked => 'badly packed';

  @override
  String get ratingTagTravelerUnreachable => 'unreachable';

  @override
  String get ratingTagTravelerVeryLate => 'very late';

  @override
  String get ratingTagTravelerBehaviour => 'behaviour';

  @override
  String get ratingTagSenderOnTime => 'on time';

  @override
  String get ratingTagSenderGoodCondition => 'parcel in good condition';

  @override
  String get ratingTagSenderReachable => 'reachable';

  @override
  String get ratingTagSenderKeptInformed => 'kept me informed';

  @override
  String get ratingTagSenderPleasant => 'pleasant';

  @override
  String get ratingTagSenderParcelDamaged => 'parcel damaged';

  @override
  String get ratingTagSenderNotDelivered => 'parcel not delivered';

  @override
  String get ratingTagSenderVeryLate => 'very late';

  @override
  String get ratingTagSenderUnreachable => 'unreachable';

  @override
  String get ratingTagSenderNoNews => 'no news';

  @override
  String get ratingTagSenderBehaviour => 'behaviour';

  @override
  String get ratingQueueTitle => 'your reviews to give';

  @override
  String ratingQueueProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String ratingQueueQuestion(String name) {
    return 'how did it go with $name?';
  }

  @override
  String get ratingQueueGoodTags => 'what went well (optional)';

  @override
  String get ratingQueueBadTags => 'what went wrong? (at least one choice)';

  @override
  String get ratingQueueComment => 'a word for others (optional)';

  @override
  String ratingQueueNext(String name) {
    return 'next: $name';
  }

  @override
  String get ratingQueueSend => 'send';

  @override
  String get ratingQueueLater => 'later';

  @override
  String get ratingQueueReport => 'report';

  @override
  String ratingQueueDoneTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'your $count reviews are sent',
      one: 'your review is sent',
    );
    return 'thank you, $_temp0';
  }

  @override
  String get ratingQueueHiddenNote =>
      'your review stays hidden until the other person has rated, or for 14 days at most.';

  @override
  String get ratingQueueEmpty => 'nothing to rate for now';

  @override
  String get ratingQueueNoticeClosed => 'this review is no longer needed';

  @override
  String get ratingQueueNoticeTagsInvalid => 'check the boxes you ticked';

  @override
  String get ratingQueueNoticeSendFailed => 'couldn\'t send, try again';

  @override
  String ratingQueueTripLine(String from, String to, String date) {
    return '$from → $to · $date';
  }

  @override
  String ratingQueueParcelLine(int count, String weight, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parcels',
      one: '1 parcel',
    );
    return '$_temp0 · $weight kg · delivered $date';
  }

  @override
  String ratingQueueMeaningTitle(int stars, String title) {
    return '$stars ★  $title';
  }

  @override
  String get ratingQueueSerious => 'a serious problem with the parcel?';

  @override
  String ratingQueueVisibleWhen(String name) {
    return 'visible once $name has rated';
  }

  @override
  String get ratingQueuePublished => 'review published';

  @override
  String ratingQueueDoneStars(int stars) {
    return '★ $stars';
  }

  @override
  String get ratingQueueDoneButton => 'done';

  @override
  String get ratingQueueBack => 'back';

  @override
  String get ratingQueueLoadFailed => 'couldn\'t load your reviews';

  @override
  String get ratingQueueRetry => 'try again';

  @override
  String ratingPendingSheetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reviews to give',
      one: '1 review to give',
    );
    return '$_temp0';
  }

  @override
  String get ratingPendingSheetBody =>
      'it takes a minute and helps other members choose.';

  @override
  String get ratingPendingSheetCta => 'give my reviews';

  @override
  String ratingPendingSheetDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left to rate',
      one: '1 day left to rate',
      zero: 'last day to rate',
    );
    return '$_temp0';
  }

  @override
  String get tripWizardStepRouteTitle => 'Where are you going?';

  @override
  String get tripWizardStepWhenTitle => 'When are you leaving?';

  @override
  String get tripWizardStepPickupTitle => 'Where are parcels handed to you?';

  @override
  String get tripWizardStepDeliveryTitle => 'Where are parcels collected?';

  @override
  String get tripWizardStepKilosTitle => 'How many kilos are you taking?';

  @override
  String get tripWizardStepPriceTitle => 'What price per kilo?';

  @override
  String get tripWizardStepItemPricesTitle => 'Prices per item?';

  @override
  String get tripWizardStepContentTitle =>
      'What are you taking in your suitcase?';

  @override
  String get tripWizardStepSummaryTitle => 'All good?';

  @override
  String get tripWizardRouteSubtitle =>
      'Senders find you through these two cities.';

  @override
  String get tripWizardMissingDepartureCity => 'Choose the departure city';

  @override
  String get tripWizardMissingArrivalCity => 'Choose the arrival city';

  @override
  String get tripWizardMissingBothCities =>
      'Choose the departure and arrival cities';

  @override
  String get tripWizardCarrierTitle => 'Who is making this trip?';

  @override
  String get tripWizardCarrierHelp =>
      'The carrier receives the parcels and the trip\'s notifications.';

  @override
  String get tripWizardCarrierCompany => 'The company';

  @override
  String tripWizardCarrierTeam(int count) {
    return 'Whole team ($count)';
  }

  @override
  String get tripWizardCarrierSearchHint => 'Name or username';

  @override
  String tripWizardCarrierRecent(String route) {
    return 'Recent on $route';
  }

  @override
  String get tripWizardCarrierRecentPlain => 'Recent';

  @override
  String tripWizardCarrierTeamSection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return 'Whole team · $_temp0';
  }

  @override
  String tripWizardCarrierChoose(String name) {
    return 'Choose $name';
  }

  @override
  String tripWizardCarrierNoResult(String query) {
    return 'Nobody matches \"$query\".';
  }

  @override
  String get tripWizardMissingDate => 'Choose the departure date';

  @override
  String get tripWizardMissingTime => 'Choose the departure time';

  @override
  String get tripWizardMissingDateAndTime =>
      'Choose the departure date and time';

  @override
  String get tripWizardHandoverPrefix => 'Parcels handed over by ';

  @override
  String get tripWizardHandoverHintEve =>
      'Chosen for you: the day before departure.';

  @override
  String get tripWizardHandoverHintBefore =>
      'Chosen for you: before departure.';

  @override
  String get tripWizardHandoverHintEdited => 'Chosen by you.';

  @override
  String get tripWizardHandoverEdit => 'Edit';

  @override
  String get tripWizardMoreOptionsTitle => 'More options';

  @override
  String get tripWizardMoreOptionsSubtitle =>
      'Arrival time, stops, regular trip';

  @override
  String get tripWizardOptionalShort => 'optional';

  @override
  String get tripWizardAddStops => '+ Add';

  @override
  String get tripWizardRecurrenceNo => 'No';

  @override
  String tripWizardPickupSubtitle(String city) {
    return 'In $city, on departure day.';
  }

  @override
  String get tripWizardPickupSubtitleNoCity => 'On departure day.';

  @override
  String tripWizardDeliverySubtitle(String city) {
    return 'In $city, when you arrive.';
  }

  @override
  String get tripWizardDeliverySubtitleNoCity => 'When you arrive.';

  @override
  String get tripWizardPlacesStoresLabel => 'Your stores';

  @override
  String get tripWizardPlacesAddressesLabel => 'Your addresses';

  @override
  String get tripWizardPlacesLastUsed => 'last used';

  @override
  String get tripWizardPlacesStoreTag => 'store';

  @override
  String get tripWizardPlacesMyPosition => 'My location';

  @override
  String get tripWizardPlacesOtherAddress => 'Other address';

  @override
  String tripWizardPlacesSearchHint(String city) {
    return 'Search a neighborhood or street in $city';
  }

  @override
  String get tripWizardPlacesSearchHintNoCity =>
      'Search a neighborhood or street';

  @override
  String tripWizardMissingPlaceSearch(String city) {
    return 'Search for a neighborhood or street in $city';
  }

  @override
  String get tripWizardMissingPlaceSearchNoCity =>
      'Search for a neighborhood or street';

  @override
  String tripWizardMissingPlaceChoose(String city) {
    return 'Choose an address in $city';
  }

  @override
  String get tripWizardPlacesNotesLabel =>
      'How can senders hand you the parcel?';

  @override
  String get tripWizardPlacesNotesHint =>
      'E.g. I\'m at counter 5 from 9 am to 6 pm, call me when you arrive.';

  @override
  String get tripWizardPlacesNotesHelp =>
      'Senders read this before coming to collect their parcel.';

  @override
  String get tripWizardCapacityKgTitle => 'Available kilos';

  @override
  String tripWizardCapacityKgValue(String kg) {
    return '$kg kg';
  }

  @override
  String get tripWizardCapacityKgDecrease => 'One kilo less';

  @override
  String get tripWizardCapacityKgIncrease => 'One kilo more';

  @override
  String tripWizardCapacityKgSemantics(String kg) {
    return '$kg kilos available';
  }

  @override
  String get tripWizardCapacityPriceTitle => 'Price per kilo';

  @override
  String get tripWizardCapacityPriceSuggested => 'Suggested price';

  @override
  String tripWizardCapacityGain(String amount) {
    return 'If all your kilos go, you receive $amount';
  }

  @override
  String get tripWizardCapacityItemsOnHint =>
      'Prefilled with the prices on this route';

  @override
  String get tripWizardCapacityItemsOffHint => 'Off: per-kilo price only';

  @override
  String get tripWizardItemPricesSubtitle =>
      'For things you don\'t weigh: a suitcase, a phone, a box… Optional.';

  @override
  String get tripWizardItemPricesDecline => 'No, that\'s fine';

  @override
  String get tripWizardItemPricesDeclineHint =>
      'Moves on without item prices; the per-kilo price stays.';

  @override
  String get tripWizardCapacityItemsEdit => 'Edit my prices';

  @override
  String get tripWizardCapacityNegotiableHint =>
      'You are always free to decline.';

  @override
  String get tripWizardMissingKg => 'Say how many kilos you are carrying';

  @override
  String get tripWizardContentSubtitle =>
      'Optional. Senders see this before writing to you.';

  @override
  String get tripWizardContentSkip => 'Skip';

  @override
  String get tripWizardContentAcceptedTitle => 'I accept';

  @override
  String get tripWizardContentRefusedTitle => 'I refuse';

  @override
  String get tripWizardContentOptional => 'optional';

  @override
  String get tripWizardContentAlwaysForbidden =>
      'Weapons, drugs, flammable liquids and cash are always prohibited.';

  @override
  String get tripWizardSummaryTileRoute => 'Trip';

  @override
  String get tripWizardSummaryTileDeparture => 'Departure';

  @override
  String get tripWizardSummaryTilePlaces => 'Places';

  @override
  String get tripWizardSummaryTileKg => 'Weight and price';

  @override
  String get tripWizardSummaryTileContent => 'Contents';

  @override
  String get tripWizardSummaryTileItemPrices => 'Item prices';

  @override
  String get tripSummaryShoppingLabel => 'Online purchases';

  @override
  String get tripWizardSummaryTilePayment => 'Payment';

  @override
  String tripWizardSummaryHandover(String when) {
    return 'handover by $when';
  }

  @override
  String get tripWizardSummaryModalities => 'handover details added';

  @override
  String tripWizardSummaryPricePerKg(String price) {
    return '$price per kg';
  }

  @override
  String get tripWizardSummaryNegotiable => 'offers accepted';

  @override
  String get tripWizardSummaryItemPrices => 'item prices included';

  @override
  String get tripWizardSummaryNotSpecified => 'not specified';

  @override
  String tripWizardSummaryAccepted(String list) {
    return 'accepts: $list';
  }

  @override
  String tripWizardSummaryRefused(String list) {
    return 'refuses: $list';
  }

  @override
  String tripWizardSummaryEdit(String section) {
    return 'Edit: $section';
  }

  @override
  String get tripWizardPaymentTitle => 'How do you want to be paid?';

  @override
  String get tripWizardPaymentCashSubtitle =>
      'The sender pays you at handover. Service fees are advanced from your balance.';

  @override
  String get tripWizardPaymentCardSubtitle =>
      'Protected payment: the money is held, then paid out on delivery.';

  @override
  String get tripWizardPaymentActivate => 'Activate';

  @override
  String get tripWizardPaymentMissing => 'Keep at least one payment method';

  @override
  String tripWizardCurrencyLine(String currency, String code) {
    return 'Prices in $currency ($code)';
  }

  @override
  String tripWizardCurrencyLineDefault(String currency, String code) {
    return 'Prices in $currency ($code), the departure country\'s currency';
  }

  @override
  String get tripWizardCurrencyChange => 'Change';

  @override
  String get tripWizardLegsQuestion => 'Going on to another city?';

  @override
  String get tripWizardLegsAdd => 'Add a leg';

  @override
  String get tripWizardPublishButton => 'Post my trip';

  @override
  String get tripWizardSaveDraft => 'Save as draft';

  @override
  String get tripWizardPublishOpen => 'Post trip';

  @override
  String get tripWizardPublishSheetTitle => 'Check your trip';

  @override
  String get priceItemSuitcase23 => '23 kg suitcase';

  @override
  String get priceItemSuitcase23Hint => 'Standard checked suitcase';

  @override
  String get priceItemSuitcase32 => '32 kg suitcase';

  @override
  String get priceItemSuitcase32Hint => 'Large checked suitcase';

  @override
  String get priceItemBag10 => '10 kg bag';

  @override
  String get priceItemBag10Hint => 'Sports or cabin bag';

  @override
  String get priceItemMediumBox => 'Medium box';

  @override
  String get priceItemMediumBoxHint => 'About 50 × 40 × 40 cm, up to 15 kg';

  @override
  String get priceItemPhone => 'Phone';

  @override
  String get priceItemPhoneHint => 'In its box';

  @override
  String get priceItemLaptop => 'Laptop';

  @override
  String get priceItemLaptopHint => 'With its charger';

  @override
  String get priceItemTv => 'TV';

  @override
  String get priceItemTvHint => 'Up to 55 inches, packed';

  @override
  String get priceItemUnitSuitcase => 'per suitcase';

  @override
  String get priceItemUnitBag => 'per bag';

  @override
  String get priceItemUnitBox => 'per box';

  @override
  String get priceItemUnitPhone => 'per phone';

  @override
  String get priceItemUnitLaptop => 'per laptop';

  @override
  String get priceItemUnitTv => 'per TV';

  @override
  String get priceItemUnitOther => 'per item';

  @override
  String get priceIdeaRiceBag => '25 kg rice bag';

  @override
  String get priceIdeaTablet => 'Tablet';

  @override
  String get priceIdeaShoes => 'Pair of shoes';

  @override
  String get priceIdeaDocuments => 'Document envelope';

  @override
  String get priceIdeaSmallBox => 'Small box';

  @override
  String get priceIdeaLargeBox => 'Large box';

  @override
  String get priceIdeaConsole => 'Game console';

  @override
  String get priceIdeaFoodParcel => 'Food parcel';

  @override
  String get priceIdeaBicycle => 'Bicycle';

  @override
  String get priceIdeaTyre => 'Tyre';

  @override
  String priceGridTakeAt(String price) {
    return 'Add for $price';
  }

  @override
  String get priceGridTake => 'Add';

  @override
  String priceGridKeepAt(String price) {
    return 'Keep at $price';
  }

  @override
  String get priceGridKeep => 'Keep';

  @override
  String get priceGridRemoveItem => 'Remove this item';

  @override
  String priceGridRoutePricePill(String price) {
    return 'Usual price on this route: $price';
  }

  @override
  String get priceGridOtherTitle => 'Something else';

  @override
  String get priceGridOtherTileHint => 'Rice bag, bicycle, tablet…';

  @override
  String get priceGridOtherSubtitle => 'Write what you carry, then your price.';

  @override
  String get priceGridOtherNameLabel => 'What?';

  @override
  String get priceGridOtherNameHint => 'E.g. 25 kg rice bag';

  @override
  String get priceGridOtherIdeas => 'Ideas';

  @override
  String get priceGridOtherPriceLabel => 'Your price per item';

  @override
  String priceGridAddAt(String price) {
    return 'Add for $price';
  }

  @override
  String get priceGridVitrineAdd => 'Add';

  @override
  String get priceGridVitrineSubtitle =>
      'Tap what you carry, then set your price.';

  @override
  String priceGridVitrineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items at your price · valid on all your trips',
      one: '1 item at your price · valid on all your trips',
      zero: 'No items yet',
    );
    return '$_temp0';
  }

  @override
  String priceGridVitrineTileAddSemantics(String label) {
    return 'Add $label';
  }

  @override
  String priceGridVitrineTileEditSemantics(String label, String price) {
    return '$label, $price, edit';
  }

  @override
  String get errorShoppingTooHeavyTitle => 'Order too heavy';

  @override
  String get errorShoppingTooHeavyMessage =>
      'This traveler accepts fewer kilos per order. Lower the weight or choose another traveler.';

  @override
  String get errorShoppingOptionLockedTitle => 'Setting unavailable';

  @override
  String get errorShoppingOptionLockedMessage =>
      'This trip has left or ended: the \"I receive online purchases\" option can no longer change.';

  @override
  String get errorShoppingAirOnlyTitle => 'Flight trips only';

  @override
  String get errorShoppingAirOnlyMessage =>
      'An online purchase parcel can only travel on a flight. Please choose another trip.';

  @override
  String get errorShoppingStoreTripTitle => 'Trip not compatible';

  @override
  String get errorShoppingStoreTripMessage =>
      'This store trip cannot take online purchase parcels. Please choose another trip.';

  @override
  String get errorShoppingValueRequiredTitle => 'Purchase value required';

  @override
  String get errorShoppingValueRequiredMessage =>
      'Enter the value of your purchases to send an online purchase parcel.';

  @override
  String get errorShoppingDeliveryInPastTitle => 'Delivery date has passed';

  @override
  String get errorShoppingDeliveryInPastMessage =>
      'The estimated delivery date has passed. Look for a traveler again.';

  @override
  String get errorShoppingDeliveryTooLateTitle => 'Delivery too late';

  @override
  String get errorShoppingDeliveryTooLateMessage =>
      'The shop would deliver too close to the traveler\'s departure. Pick another trip.';

  @override
  String get errorShoppingConsentRequiredTitle =>
      'Reception agreement required';

  @override
  String get errorShoppingConsentRequiredMessage =>
      'Before replying, tell us where you will receive the parcel and confirm that you agree to receive it.';

  @override
  String get errorShoppingConsentLockedTitle => 'Agreement locked';

  @override
  String get errorShoppingConsentLockedMessage =>
      'The agreement can no longer be changed at this stage.';

  @override
  String get errorShoppingAddressRequiredTitle => 'Reception address required';

  @override
  String get errorShoppingAddressRequiredMessage =>
      'Enter the address where the merchant will deliver the parcel: street, postal code, city and country.';

  @override
  String get errorShoppingPickupAddressNotFoundTitle => 'Address not found';

  @override
  String get errorShoppingPickupAddressNotFoundMessage =>
      'This saved address could not be found. Choose another one or enter it again.';

  @override
  String get errorShoppingInvalidPhoneTitle => 'Incomplete number';

  @override
  String get errorShoppingInvalidPhoneMessage =>
      'Write the number with the country code, for example +33 6 12 34 56 78, or leave it empty.';

  @override
  String get errorShoppingCartProofRequiredTitle => 'Cart required';

  @override
  String get errorShoppingCartProofRequiredMessage =>
      'Add at least one item or a screenshot of your cart so the traveler can see what you want to buy.';

  @override
  String get errorShoppingInvalidCartUrlTitle => 'Invalid cart link';

  @override
  String get errorShoppingInvalidCartUrlMessage =>
      'This cart link is not valid. Paste the full address of the merchant\'s page.';

  @override
  String get errorShoppingInvalidPhotoKeyTitle => 'Photo not recognized';

  @override
  String get errorShoppingInvalidPhotoKeyMessage =>
      'This photo was not recognized. Add it again, then try once more.';

  @override
  String get errorShoppingOrdersLockedTitle => 'Orders locked';

  @override
  String get errorShoppingOrdersLockedMessage =>
      'You can record or edit an order once the parcel is accepted, and until the traveler has received it.';

  @override
  String get errorShoppingTooManyOrdersTitle => 'Too many orders';

  @override
  String get errorShoppingTooManyOrdersMessage =>
      'You have reached the maximum of 10 orders for this parcel.';

  @override
  String get errorShoppingInvalidTrackingUrlTitle => 'Invalid tracking link';

  @override
  String get errorShoppingInvalidTrackingUrlMessage =>
      'The tracking link must start with https://. Check it, then try again.';

  @override
  String get errorShoppingInvalidCurrencyTitle => 'Currency not recognized';

  @override
  String get errorShoppingInvalidCurrencyMessage =>
      'The currency entered is not recognized. Use a three-letter code, such as EUR or USD.';

  @override
  String get errorShoppingAlreadyReceivedTitle => 'Parcel already received';

  @override
  String get errorShoppingAlreadyReceivedMessage =>
      'The reception of this parcel is already recorded.';

  @override
  String get errorShoppingReceptionNotAllowedTitle => 'Reception not possible';

  @override
  String get errorShoppingReceptionNotAllowedMessage =>
      'This parcel is not in a state that allows its reception to be recorded. Refresh the screen, then try again.';

  @override
  String get errorShoppingProblemReasonRequiredTitle => 'Reason required';

  @override
  String get errorShoppingProblemReasonRequiredMessage =>
      'Tell us what is wrong with the parcel to report a problem.';

  @override
  String get errorShoppingStrayNotAllowedTitle => 'Cannot declare this';

  @override
  String get errorShoppingStrayNotAllowedMessage =>
      'You can only declare the arrival of a box for a parcel that was cancelled or refused.';

  @override
  String get errorShoppingStrayAlreadyDeclaredTitle => 'Already declared';

  @override
  String get errorShoppingStrayAlreadyDeclaredMessage =>
      'The arrival of this box has already been declared.';

  @override
  String get errorShoppingHandoverByReceptionTitle => 'Handover by reception';

  @override
  String get errorShoppingHandoverByReceptionMessage =>
      'For an online purchase parcel, the handover is recorded by confirming reception of the parcel, without a scan.';

  @override
  String get errorShoppingNoShowNotApplicableTitle => 'No-show not applicable';

  @override
  String get errorShoppingNoShowNotApplicableMessage =>
      'Reporting an absence does not apply to an online purchase parcel.';

  @override
  String get errorShoppingCancelAfterReceptionTitle =>
      'Cancellation not possible';

  @override
  String get errorShoppingCancelAfterReceptionMessage =>
      'The traveler has already received this parcel, so it can no longer be cancelled. Contact support if needed.';

  @override
  String get errorShoppingRefusalRequiresProblemTitle =>
      'Report the problem first';

  @override
  String get errorShoppingRefusalRequiresProblemMessage =>
      'To refuse an online purchase parcel, first report the problem found at reception.';

  @override
  String get shoppingCategoryFashion => 'Fashion';

  @override
  String get shoppingCategoryElectronics => 'Electronics';

  @override
  String get shoppingCategoryBeauty => 'Beauty';

  @override
  String get shoppingCategoryHome => 'Home';

  @override
  String get shoppingCategorySport => 'Sports';

  @override
  String get shoppingCategoryOther => 'Other';

  @override
  String get shoppingHomeIntro =>
      'Order from your favorite sites in France. A Yadony traveler receives the parcel and brings it to you.';

  @override
  String get shoppingHomeHowTitle => 'How it works';

  @override
  String get shoppingHomeStep1 => 'Pick your items on the store\'s website.';

  @override
  String get shoppingHomeStep2 => 'Find a traveler before you pay.';

  @override
  String get shoppingHomeStep3 =>
      'You pay the store, the traveler receives your order and brings you the parcel.';

  @override
  String get shoppingHomeSearchHint => 'Search for a store or paste a link';

  @override
  String get shoppingHomeCategoryAll => 'All';

  @override
  String get shoppingHomeEmpty =>
      'No store matches. Paste the site\'s link, or choose “Another site”.';

  @override
  String get shoppingOngoingTitle => 'In progress';

  @override
  String shoppingOngoingOrderTitle(String merchant) {
    return 'To order from $merchant';
  }

  @override
  String shoppingOngoingOrderLine(String traveler, String date) {
    return '$traveler leaves on $date';
  }

  @override
  String shoppingOngoingOrderLineNoDate(String traveler) {
    return 'Accepted by $traveler';
  }

  @override
  String shoppingOngoingPayTitle(String merchant) {
    return 'Transport to pay for $merchant';
  }

  @override
  String shoppingOngoingSelectionTitle(String merchant) {
    return 'Your list at $merchant';
  }

  @override
  String shoppingOngoingResume(String merchant) {
    return 'Resume at $merchant';
  }

  @override
  String shoppingOngoingTalkTitle(String traveler) {
    return 'Talking with $traveler';
  }

  @override
  String shoppingOngoingConfirming(String traveler) {
    return 'Price agreed, $traveler must confirm';
  }

  @override
  String get shoppingOngoingOrder => 'Order';

  @override
  String get shoppingOngoingPay => 'Pay';

  @override
  String shoppingParcelTitle(String merchant) {
    return '$merchant parcel';
  }

  @override
  String shoppingParcelCopyNumber(String number) {
    return 'copy tracking number $number';
  }

  @override
  String get shoppingParcelTabParcel => 'Parcel';

  @override
  String get shoppingParcelTabDiscussion => 'Discussion';

  @override
  String shoppingParcelTabUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$_temp0';
  }

  @override
  String shoppingParcelLeaves(String date) {
    return 'Leaves on $date';
  }

  @override
  String shoppingParcelYouLeave(String date) {
    return 'You leave on $date';
  }

  @override
  String shoppingParcelLeft(String date) {
    return 'Departed $date';
  }

  @override
  String shoppingMerchantDeliveryDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Delivered in France in ~$days days',
      one: 'Delivered in France in ~1 day',
    );
    return '$_temp0';
  }

  @override
  String get shoppingOtherSiteTitle => 'Another site';

  @override
  String get shoppingOtherSiteSubtitle => 'Paste a link to an item';

  @override
  String get shoppingOtherSiteSheetSubtitle =>
      'The site opens in Yadony. Then you find a traveler before you pay.';

  @override
  String get shoppingOtherSiteFieldLabel => 'Website link';

  @override
  String get shoppingOtherSiteFieldHint => 'https://www.example.com/item';

  @override
  String get shoppingOpenSite => 'Open this site';

  @override
  String get shoppingLinkNotHttps =>
      'Yadony only opens secure websites. Paste an address that starts with https://';

  @override
  String get shoppingLinkTooLong =>
      'This link is too long. Paste a shorter link.';

  @override
  String get shoppingLinkHasCredentials =>
      'This link has a username before the @ sign. Paste the site address without that part.';

  @override
  String get shoppingLinkHasFragment =>
      'Remove everything after the # sign at the end of the link, then try again.';

  @override
  String get shoppingLinkHasSpaces =>
      'This link contains spaces. Paste only the site address, with no other text.';

  @override
  String get shoppingLinkNotWebsite =>
      'This link doesn\'t look like a secure website. Check the address, for example www.zara.com/fr.';

  @override
  String get shoppingLinkPending =>
      'This link isn\'t valid yet. Tap Search to find out why.';

  @override
  String shoppingSiteHostLine(String host) {
    return '$host in Yadony';
  }

  @override
  String get shoppingSiteHelp => 'Help';

  @override
  String shoppingSiteReminder(String merchant) {
    return 'You pay $merchant directly, with your card. Your card details go to the merchant, not to Yadony.';
  }

  @override
  String get shoppingSiteReminderGeneric =>
      'You pay this merchant directly, with your card. Your card details go to the merchant, not to Yadony.';

  @override
  String get shoppingSiteReminderClose => 'Close the reminder';

  @override
  String get shoppingSiteLinkBlocked => 'This link can\'t be opened here';

  @override
  String get shoppingSiteErrorTitle => 'This site couldn\'t be loaded';

  @override
  String get shoppingSiteErrorBody =>
      'Check your connection, then try again. If the site still won\'t open, open it in your browser.';

  @override
  String get shoppingSiteOpenInBrowser => 'Open in browser';

  @override
  String get shoppingSiteBrowserFailed => 'Couldn\'t open your browser';

  @override
  String get shoppingSiteBrowserNote =>
      'Your cart doesn\'t follow you to the browser. The delivery address stays on your parcel page.';

  @override
  String shoppingDestinationLine(String city) {
    return 'Deliver to $city';
  }

  @override
  String get shoppingDestinationUnknown => 'Where should we deliver?';

  @override
  String get shoppingDestinationUnknownBody =>
      'Choose your city to see who flies there from France.';

  @override
  String get shoppingDestinationChoose => 'Choose a city';

  @override
  String get shoppingDestinationChange => 'Change';

  @override
  String get shoppingDestinationField => 'Delivery city';

  @override
  String get shoppingWhoBrings => 'Who brings it to you?';

  @override
  String shoppingDepartsOn(String date) {
    return 'Leaves $date';
  }

  @override
  String get shoppingMoreTravelers => 'See more travelers';

  @override
  String shoppingVerifiedOnly(String traveler) {
    return '$traveler only accepts verified profiles.';
  }

  @override
  String get shoppingVerify => 'Verify';

  @override
  String get shoppingWhereToBuy => 'Where do you want to shop?';

  @override
  String shoppingShopsInTime(String traveler) {
    return 'These shops deliver to $traveler before departure.';
  }

  @override
  String get shoppingShopsNoTraveler =>
      'Prepare your list. You will choose a traveler afterwards.';

  @override
  String shoppingOrderBefore(String date) {
    return 'By $date';
  }

  @override
  String get shoppingOneItem => 'One item';

  @override
  String get shoppingOneItemHint => 'Paste its link';

  @override
  String shoppingShopsTooLate(String shops, String traveler) {
    return '$shops: too late for $traveler.';
  }

  @override
  String shoppingSeeTraveler(String traveler) {
    return 'See $traveler';
  }

  @override
  String get shoppingSeeAnother => 'See another';

  @override
  String shoppingOtherDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count other dates',
      one: '+ 1 other date',
    );
    return '$_temp0';
  }

  @override
  String shoppingDateFrom(String date, String city) {
    return '$date, $city';
  }

  @override
  String shoppingShopsTooLateDate(String shops, String date) {
    return '$shops: too late for $date';
  }

  @override
  String shoppingSeeDate(String date) {
    return 'See $date';
  }

  @override
  String shoppingShopLateForOrder(
    String merchant,
    String traveler,
    String date,
  ) {
    return '$merchant delivers too late for $traveler (leaving $date). Choose another departure, your list is kept.';
  }

  @override
  String shoppingShopLateForDate(String merchant, String date) {
    return '$merchant delivers too late for $date';
  }

  @override
  String shoppingLinkOtherDate(String traveler, String departure, String date) {
    return '$traveler also leaves on $departure: order by $date.';
  }

  @override
  String shoppingLinkOpenFor(String date) {
    return 'Open for $date';
  }

  @override
  String get shoppingNotPartner => 'Yadony is not a partner of these shops.';

  @override
  String shoppingNobodyTitle(String city) {
    return 'Nobody is flying to $city right now';
  }

  @override
  String get shoppingNobodyBody =>
      'Create an alert. As soon as a traveler publishes a trip, we let you know and you can shop.';

  @override
  String get shoppingPrepareList => 'Prepare my list';

  @override
  String get shoppingTravelerGone =>
      'Your traveler is no longer available. Check who brings it to you.';

  @override
  String get shoppingDestinationConfirm => 'See who leaves';

  @override
  String shoppingTravelerGoneForOrder(String traveler) {
    return '$traveler is no longer available for this order. Choose another traveler, your list is kept.';
  }

  @override
  String shoppingWithTravelerBefore(String traveler, String date) {
    return 'With $traveler, order by $date';
  }

  @override
  String shoppingWithTraveler(String traveler) {
    return 'With $traveler';
  }

  @override
  String shoppingShopLateFor(String merchant, String traveler) {
    return '$merchant delivers too late for $traveler';
  }

  @override
  String get shoppingThisSite => 'This site';

  @override
  String get shoppingLinkSheetTitle => 'Paste the item link';

  @override
  String get shoppingLinkSheetField => 'Link';

  @override
  String shoppingLinkInTime(String traveler, String date) {
    return 'With $traveler, by $date';
  }

  @override
  String shoppingLinkUnknownShop(int days) {
    return 'We do not know this shop. We allow $days days for delivery.';
  }

  @override
  String shoppingLinkOtherTraveler(String traveler, String date) {
    return '$traveler leaves late enough: order by $date.';
  }

  @override
  String get shoppingLinkNobody => 'Nobody leaves late enough right now.';

  @override
  String get shoppingLinkOpen => 'Open the item';

  @override
  String shoppingLinkOpenWith(String traveler) {
    return 'Open with $traveler';
  }

  @override
  String get shoppingLinkOpenAnyway => 'Open anyway';

  @override
  String get shoppingFindTraveler => 'Find a traveler';

  @override
  String get shoppingTripsTitle => 'Choose a traveler';

  @override
  String shoppingTripsDeliveryDate(String date) {
    return 'At the traveler\'s around $date';
  }

  @override
  String shoppingTripsMerchantRange(String merchant, int min, int max) {
    return '$merchant says $min to $max days: we use the end of that range';
  }

  @override
  String shoppingTripsMerchantDays(String merchant, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$merchant says $_temp0';
  }

  @override
  String shoppingTripsOtherSiteRange(int min, int max) {
    return 'Other sites often deliver in $min to $max days: we use the end of that range';
  }

  @override
  String get shoppingTripsSlowBadge => 'Slow delivery';

  @override
  String get shoppingTripsSlowNote =>
      'Parcels from this shop often arrive late';

  @override
  String shoppingTripsDepartureNote(String country, String date) {
    return 'Flights departing from $country from $date';
  }

  @override
  String get shoppingTripsEmptyTitle =>
      'No traveler leaves late enough for this order';

  @override
  String get shoppingTripsEmptyBody =>
      'Create an alert: we\'ll let you know as soon as a traveler flies after this date.';

  @override
  String get shoppingTripsCreateAlert => 'Create an alert';

  @override
  String get shoppingTripsErrorTitle => 'Couldn\'t show travelers';

  @override
  String get shoppingTripsErrorBody => 'Check your connection, then try again.';

  @override
  String get shoppingTripsLoadMoreFailed => 'Couldn\'t show more travelers.';

  @override
  String get shoppingProposalWeightLabel => 'Estimated weight';

  @override
  String get shoppingCashMethodLabel => 'Cash on delivery';

  @override
  String get shoppingProposalPriceTitle => 'Your price for transport';

  @override
  String get shoppingProposalNoItems =>
      'No item from this shop in your list. Add one to book.';

  @override
  String get shoppingProposalDeliveryOutdated =>
      'The delivery date has changed. Choose your traveler again.';

  @override
  String get shoppingProposalAgreementPending =>
      'This traveler has already accepted one of your orders on this trip. Pay for it before proposing another.';

  @override
  String get shoppingProposalAlreadyBid =>
      'You already have a proposal in progress on this trip.';

  @override
  String get shoppingProposalCashNotAllowed =>
      'Cash isn\'t available for this order. Choose another method.';

  @override
  String get shoppingProposalCashNotAllowedOtherTraveler =>
      'Cash isn\'t available for this order. Choose another traveler.';

  @override
  String get shoppingCashNotAcceptedSender =>
      'The traveler no longer accepts cash: cancel your request and make it again by card or Mobile Money.';

  @override
  String get shoppingCashNotAcceptedTraveler =>
      'Your trip no longer accepts cash. Turn cash back on for your trip, or decline the proposal.';

  @override
  String shoppingCashThreadTraveler(String gross, String commission) {
    return 'Cash on delivery. The recipient hands you $gross in person: keep the parcel until you are paid. By accepting, you advance a $commission service fee, included in that amount.';
  }

  @override
  String shoppingCashThreadTravelerNoFee(String gross) {
    return 'Cash on delivery. The recipient hands you $gross in person: keep the parcel until you are paid.';
  }

  @override
  String shoppingCashThreadSender(String gross) {
    return 'Cash on delivery: the person receiving the parcel will hand $gross to the traveler. Let them know.';
  }

  @override
  String shoppingCashConsentLine(String gross) {
    return 'Paid in cash on delivery: $gross';
  }

  @override
  String shoppingCashTravelerHint(String gross) {
    return 'Price agreed. Advance the service fee to confirm the parcel: it\'s included in the $gross you\'ll get in cash on delivery.';
  }

  @override
  String shoppingCashAtDeliveryAmount(String amount) {
    return 'To pay in cash on delivery: $amount';
  }

  @override
  String get shoppingCashGainTopLabel => 'To collect on delivery';

  @override
  String shoppingCashGainNote(String net, String commission) {
    return '$net for you and $commission service fee you advanced: the person receiving the parcel hands you the total.';
  }

  @override
  String shoppingCashCollectTitle(String amount) {
    return 'Collect $amount before handing over the parcel';
  }

  @override
  String get shoppingCashCollectBody =>
      'Ask for the money, then the recipient\'s code. Without payment, keep the parcel and contact the sender.';

  @override
  String shoppingCashCollectCheck(String amount) {
    return 'I received $amount in cash';
  }

  @override
  String shoppingCashCollectHint(String amount) {
    return 'Tick “I received $amount in cash” to confirm.';
  }

  @override
  String shoppingCashCounterRecipientPays(String amount) {
    return 'The recipient will pay $amount';
  }

  @override
  String get shoppingCashRefusalNotice =>
      'Cash on delivery: you collected nothing, so nothing to give back. The Yadony service fee you paid is refunded.';

  @override
  String get shoppingRefusedReason => 'Parcel refused on receipt';

  @override
  String get shoppingRefusedReasonSender =>
      'The traveler refused the parcel on receipt';

  @override
  String get shoppingProposalRateLimited =>
      'Too many proposals in a short time. Try again in a moment.';

  @override
  String shoppingReserveTitle(String traveler) {
    return 'Book $traveler';
  }

  @override
  String get shoppingReserveTitleGeneric => 'Book this traveler';

  @override
  String shoppingReserveSend(String traveler) {
    return 'Send to $traveler';
  }

  @override
  String get shoppingReserveSendGeneric => 'Send the request';

  @override
  String shoppingReserveCount(int step, int total) {
    return '$step of $total';
  }

  @override
  String shoppingReserveTrip(String departure, String arrival, String date) {
    return '$departure to $arrival, $date';
  }

  @override
  String shoppingReserveParcelTitle(String traveler) {
    return 'What is $traveler carrying?';
  }

  @override
  String get shoppingReserveReviewTitle => 'Check and send';

  @override
  String get shoppingReserveReviewParcel => 'Parcel';

  @override
  String shoppingReserveList(String merchant) {
    return 'My list at $merchant';
  }

  @override
  String get shoppingReserveWeightAuto => 'From your items';

  @override
  String get shoppingReserveWeightByHand => 'Set by you';

  @override
  String shoppingReserveWeightMax(String traveler, String weight) {
    return '$traveler takes $weight at most';
  }

  @override
  String shoppingReserveRecipient(String city) {
    return 'Handed over in $city to';
  }

  @override
  String shoppingReserveMe(String name) {
    return 'Me, $name';
  }

  @override
  String get shoppingReserveNobody => 'Not set yet';

  @override
  String get shoppingReserveByCard => 'By card, once they accept';

  @override
  String get shoppingReserveByMobileMoney =>
      'By Mobile Money, once they accept';

  @override
  String get shoppingReserveByCash => 'In cash, on delivery';

  @override
  String shoppingReserveItemsTotal(String merchant) {
    return 'Items, paid to $merchant';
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
    return 'about $amount';
  }

  @override
  String shoppingReserveUnpriced(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items have no price, so there is no total.',
      one: 'One item has no price, so there is no total.',
      zero: 'We cannot convert the price of your items, so there is no total.',
    );
    return '$_temp0';
  }

  @override
  String get shoppingReserveOffer => 'Offer a price';

  @override
  String shoppingReserveOffered(String price) {
    return 'Your price, instead of $price';
  }

  @override
  String get shoppingReserveCustomsLine =>
      'By sending, you confirm: nothing prohibited, and customs at your own expense.';

  @override
  String shoppingReserveCashMe(String amount, String city) {
    return 'Have $amount ready: you hand it over in person when you receive the parcel, in $city. Yadony does not hold this money and cannot refund it.';
  }

  @override
  String shoppingReserveCashOther(String amount, String city) {
    return 'Plan for $amount: the person receiving the parcel hands it over in person, in $city. Yadony does not hold this money and cannot refund it.';
  }

  @override
  String get shoppingReserveNothingNow => 'You pay nothing now.';

  @override
  String get shoppingReserveMissingPrice =>
      'Offer a price for transport first.';

  @override
  String get shoppingReserveMissingValue => 'Enter the value of your order.';

  @override
  String get shoppingReserveMissingMethod =>
      'This traveler accepts none of the payment methods available here.';

  @override
  String get shoppingReserveMissingRecipient =>
      'First tell us who collects the parcel.';

  @override
  String get shoppingReserveMissingName => 'Enter their first and last name.';

  @override
  String get shoppingReserveMissingPhone => 'Enter their full phone number.';

  @override
  String get shoppingReserveMissingCustoms => 'Tick the box to continue.';

  @override
  String get shoppingReserveSent => 'Request sent.';

  @override
  String get shoppingReserveMethodTitle => 'How will you pay for transport?';

  @override
  String shoppingReserveMethodsOf(String traveler) {
    return 'The ones $traveler accepts on this trip.';
  }

  @override
  String get shoppingReserveMethodCard => 'By card';

  @override
  String get shoppingReserveMethodMobileMoney => 'Mobile Money';

  @override
  String get shoppingReserveMethodCash => 'In cash';

  @override
  String shoppingReserveMethodCardHint(String traveler) {
    return 'Once $traveler has accepted';
  }

  @override
  String get shoppingReserveMethodMobileMoneyHint =>
      'From your number, or someone else\'s';

  @override
  String shoppingReserveMethodCashHint(String city) {
    return 'On delivery, in $city';
  }

  @override
  String shoppingReserveTransportFor(String weight) {
    return 'Transport, $weight, fees included';
  }

  @override
  String get shoppingReservePriceAsked => 'Asking price';

  @override
  String shoppingReservePriceHint(String traveler) {
    return '$traveler can accept, decline or offer another price. A price that is too low is less likely to be accepted.';
  }

  @override
  String get shoppingReservePriceLess => 'Lower the price';

  @override
  String get shoppingReservePriceMore => 'Raise the price';

  @override
  String get shoppingReservePriceValidate => 'Use this price';

  @override
  String shoppingReserveWhoTitle(String city) {
    return 'Who collects the parcel in $city?';
  }

  @override
  String get shoppingReserveSomeoneElse => 'Someone else';

  @override
  String get shoppingReserveSomeoneElseHint =>
      'I\'ll give their name and number';

  @override
  String get shoppingReservePickupCode =>
      'The pickup code arrives by text on this number.';

  @override
  String get shoppingRequestScreenTitle => 'Your request';

  @override
  String shoppingRequestStepPriceAgreed(String price) {
    return 'Price agreed: $price';
  }

  @override
  String shoppingRequestOverdueTitle(String traveler) {
    return '$traveler has not accepted yet';
  }

  @override
  String get shoppingRequestOverdueBody =>
      'You can wait, or pick someone else. Your request stays open for 7 days, unless you cancel it.';

  @override
  String get shoppingRequestOfferBody => 'You pay nothing now.';

  @override
  String shoppingRequestQuote(String message) {
    return '“$message”';
  }

  @override
  String get shoppingRequestOfferTheirs => 'New price';

  @override
  String get shoppingRequestDecline => 'Decline';

  @override
  String shoppingRequestRefusedTitle(String traveler) {
    return '$traveler cannot take your parcel';
  }

  @override
  String get shoppingRequestCancelledTitle => 'You stopped this request';

  @override
  String get shoppingRequestExpiredTitle => 'This request is closed';

  @override
  String get shoppingRequestClosedBody => 'Nothing was paid or ordered.';

  @override
  String get shoppingRequestPayBody => 'Pay for transport to see the address.';

  @override
  String get shoppingRequestPayCard => 'By card';

  @override
  String get shoppingRequestPayMobileMoney => 'By Mobile Money';

  @override
  String shoppingRequestPayButton(String price) {
    return 'Pay $price';
  }

  @override
  String get shoppingRequestDoneTitle => 'Your place is booked';

  @override
  String get shoppingRequestRefundedBody =>
      'Nothing was ordered. The transport you paid for is returned to you.';

  @override
  String get shoppingRequestOverdueWaitBody =>
      'You can still wait. Your request stays open for 7 days, unless you cancel it.';

  @override
  String shoppingAddressOrderLate(String date) {
    return 'The last day to order, $date, has passed: your purchase may arrive after departure.';
  }

  @override
  String get shoppingRequestCancel => 'Cancel my request';

  @override
  String get shoppingRequestCancelTitle => 'Cancel your request?';

  @override
  String shoppingRequestCancelBody(String traveler) {
    return 'Nothing has been paid. We will let $traveler know.';
  }

  @override
  String get shoppingRequestCancelConfirm => 'Yes, cancel';

  @override
  String get shoppingRequestCancelKeep => 'Keep my request';

  @override
  String get shoppingAddressConfirmed => 'Parcel confirmed';

  @override
  String get shoppingAddressSeeParcel => 'See my parcel';

  @override
  String get shoppingAddressErrorTitle => 'Unable to show the address';

  @override
  String get shoppingReserveShop => 'the shop';

  @override
  String get shoppingSelectionDone => 'Done';

  @override
  String get shoppingThreadExpiry => 'Closes after 7 days without a new offer';

  @override
  String shoppingDealReplyBy(String day, String time, String date) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'today': 'Replies by today, $time',
      'tomorrow': 'Replies by tomorrow, $time',
      'other': 'Replies by $date, $time',
    });
    return '$_temp0';
  }

  @override
  String get shoppingDealWaiting => 'Looking at your list';

  @override
  String get shoppingDealOverdue => 'Has not accepted yet';

  @override
  String get shoppingDealOffers => 'Offers another price';

  @override
  String get shoppingDealAccepted => 'Has accepted';

  @override
  String get shoppingDealMustConfirm => 'Has to confirm the parcel';

  @override
  String get shoppingDealAwaitsAnswer => 'Waiting for your answer';

  @override
  String get shoppingDealLooksAtPrice => 'Looking at your price';

  @override
  String get shoppingDealMustPay => 'Has to pay for transport';

  @override
  String get shoppingDealAwaitsConfirm => 'Waiting for you to confirm';

  @override
  String get shoppingDealClosed => 'Request closed';

  @override
  String get shoppingDealStateToAnswer => 'To answer';

  @override
  String get shoppingDealStateToConfirm => 'To confirm';

  @override
  String get shoppingDealStateClosed => 'Closed';

  @override
  String shoppingDealDeparture(String date) {
    return 'Leaves $date';
  }

  @override
  String get shoppingDealShow => 'Show the request details';

  @override
  String get shoppingDealHide => 'Hide the request details';

  @override
  String get shoppingDealPayment => 'Payment';

  @override
  String shoppingDealRequestOf(String elide, String sender) {
    String _temp0 = intl.Intl.selectLogic(elide, {'yes': '', 'other': ''});
    return '$_temp0$sender\'s request';
  }

  @override
  String shoppingDealItemsFrom(int count, String merchant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items from $merchant',
      one: '1 item from $merchant',
    );
    return '$_temp0';
  }

  @override
  String shoppingDealTransport(String price) {
    return 'Transport: $price';
  }

  @override
  String shoppingDealForYou(String price) {
    return 'For you: $price';
  }

  @override
  String shoppingDealTheyOffer(String name) {
    return '$name offers';
  }

  @override
  String get shoppingDealYouOffer => 'You offer';

  @override
  String shoppingDealInsteadOf(String price) {
    return 'instead of $price';
  }

  @override
  String shoppingDealTheyRefused(String name) {
    return '$name declined the request';
  }

  @override
  String shoppingDealTheyStopped(String name) {
    return '$name stopped the request';
  }

  @override
  String get shoppingDealYouRefused => 'You declined this request';

  @override
  String shoppingDealPayNothing(String merchant) {
    return 'Do not pay $merchant anything before the answer.';
  }

  @override
  String get shoppingDealReplyRoom => 'Do you still have room?';

  @override
  String shoppingDealReplyDate(String date) {
    return 'The box arrives around $date, is that OK?';
  }

  @override
  String shoppingDealAcceptTitle(String price) {
    return 'Do you accept $price?';
  }

  @override
  String shoppingDealWithItems(String price) {
    return 'With your items: $price';
  }

  @override
  String get shoppingDealOtherPrice => 'Other price';

  @override
  String get shoppingDealPayCard =>
      'Card, Apple Pay or Google Pay. The money is held until delivery.';

  @override
  String get shoppingDealPayMobileMoney =>
      'By Mobile Money. The money is held until delivery.';

  @override
  String get shoppingDealPaid => 'Payment received';

  @override
  String get shoppingDealAddressSoon =>
      'The delivery address will appear here in a moment.';

  @override
  String shoppingDealConfirmTitle(String traveler) {
    return '$traveler has to confirm the parcel';
  }

  @override
  String shoppingDealCashBody(String price) {
    return 'Nothing to pay here: $price in cash, to hand over on delivery. Do not order anything before that.';
  }

  @override
  String get shoppingDealConfirmBody => 'Do not order anything before that.';

  @override
  String shoppingDealOrderBefore(String date) {
    return 'Order by $date';
  }

  @override
  String get shoppingDealOrderNow => 'You can place your order';

  @override
  String get shoppingDealAddressFollows =>
      'The address follows you on the site, ready to copy.';

  @override
  String shoppingDealDeliverTo(String traveler) {
    return 'Have it delivered to $traveler';
  }

  @override
  String shoppingDealForDriver(String phone) {
    return '$phone for the delivery driver';
  }

  @override
  String get shoppingDealCancelledTitle => 'This parcel is canceled';

  @override
  String get shoppingDealCancelledBody => 'The details are on the parcel page.';

  @override
  String shoppingDealNet(String price) {
    return '$price for you';
  }

  @override
  String shoppingDealBoxArrives(String date) {
    return 'The box reaches your place around $date';
  }

  @override
  String shoppingDealSenderAnswers(String sender) {
    return '$sender has to answer your price';
  }

  @override
  String shoppingDealSenderPays(String sender) {
    return '$sender has to pay for transport';
  }

  @override
  String get shoppingDealWeTellYou =>
      'We will let you know as soon as it is done.';

  @override
  String get shoppingDealRefuse => 'Decline the request';

  @override
  String shoppingReserveWord(String traveler) {
    return 'A word for $traveler (optional)';
  }

  @override
  String get chatVoiceNotOpenYetTitle => 'Voice messages not open yet';

  @override
  String get chatVoiceBeforePaymentMessage =>
      'Voice messages and calls open once the request is confirmed.';

  @override
  String get shoppingChatBannerTitle => 'Order under discussion';

  @override
  String get shoppingChatBannerLink => 'See offers';

  @override
  String get shoppingSiteCardFindTitle => 'Before you pay, find a traveler';

  @override
  String get shoppingSiteCardFindNote =>
      'You pay nothing until a traveler has accepted.';

  @override
  String get shoppingSiteCardChooseTitle => 'Which parcel are you ordering?';

  @override
  String shoppingSiteCardParcelLine(String merchant, String date) {
    return '$merchant, leaving $date';
  }

  @override
  String shoppingSiteCardOptionDetail(String traveler, String date) {
    return 'With $traveler, leaving $date';
  }

  @override
  String shoppingSiteCardOptionTraveler(String traveler) {
    return 'With $traveler';
  }

  @override
  String get shoppingSiteCardCollapse => 'Collapse the card';

  @override
  String get shoppingSiteCardExpand => 'Show the card';

  @override
  String get shoppingSiteCardLoading => 'Loading your parcel';

  @override
  String get shoppingSelectionAdd => 'Add';

  @override
  String shoppingSelectionOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'My list: $count items',
      one: 'My list: 1 item',
      zero: 'My list: no items',
    );
    return '$_temp0';
  }

  @override
  String get shoppingSelectionAdded => 'Added to your list';

  @override
  String get shoppingSelectionFull =>
      'Your list already has 20 items. Remove one to add another.';

  @override
  String get shoppingSelectionNotProductPage =>
      'Open an item\'s page to add it. Your cart, checkout and account are never read.';

  @override
  String get shoppingSelectionListingPage => 'Open an item\'s page to add it.';

  @override
  String get shoppingSelectionPageChanged =>
      'The page just changed. Tap the button again.';

  @override
  String get shoppingSelectionReadFailed =>
      'We couldn\'t read this page. Try again.';

  @override
  String get shoppingSelectionTitle => 'My list';

  @override
  String get shoppingSelectionEmpty =>
      'Your list is empty. Open an item\'s page and tap Add.';

  @override
  String get shoppingSelectionSwitchTitle => 'Keep shopping';

  @override
  String get shoppingSelectionSwitchHint =>
      'Switch shops without losing your list';

  @override
  String get shoppingSiteHelpTitle => 'Buy with Yadony';

  @override
  String get shoppingSiteHelpMerchantCart =>
      'The merchant\'s cart stays yours: it will be used to pay once the traveler has agreed.';

  @override
  String get shoppingSelectionRemove => 'Remove';

  @override
  String get shoppingSelectionNoPrice => 'Price not read';

  @override
  String get shoppingSelectionEditHint => 'Edit details';

  @override
  String get shoppingItemDetailsEditTitle => 'Item details';

  @override
  String get shoppingItemDetailsQuantity => 'Quantity';

  @override
  String get shoppingItemDetailsQuantityLess => 'One less';

  @override
  String get shoppingItemDetailsQuantityMore => 'One more';

  @override
  String get shoppingItemDetailsOptions => 'Size, color, details';

  @override
  String get shoppingItemDetailsOptionsHint => 'E.g. M, navy blue';

  @override
  String get shoppingItemDetailsSave => 'Save';

  @override
  String get shoppingItemDetailsSkip => 'Skip';

  @override
  String get shoppingSelectionMerged =>
      'Same item, same details: the quantity has been updated';

  @override
  String get shoppingSelectionAlready => 'Added';

  @override
  String get shoppingSelectionReserve => 'Book';

  @override
  String get shoppingPageLinesTitle => 'In your list';

  @override
  String get shoppingPageLinesAddAnother => 'Add another size';

  @override
  String get shoppingSelectionManualName => 'Item name';

  @override
  String get shoppingSelectionManualPrice => 'Price (optional)';

  @override
  String get shoppingItemPriceTooHigh => 'Enter an amount of 100,000 or less.';

  @override
  String get shoppingSelectionManualPhoto => 'Attach a photo';

  @override
  String get shoppingSelectionManualPhotoAttached => 'Photo attached';

  @override
  String shoppingSelectionItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String shoppingItemsOf(String elide, String name) {
    String _temp0 = intl.Intl.selectLogic(elide, {'yes': '', 'other': ''});
    return '$_temp0$name\'s list';
  }

  @override
  String get shoppingItemsYours => 'Your list';

  @override
  String get shoppingItemOpen => 'View the item';

  @override
  String shoppingItemOpenLabel(String name) {
    return 'View the item, $name';
  }

  @override
  String shoppingItemsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ $count more items',
      one: '+ 1 more item',
    );
    return '$_temp0';
  }

  @override
  String get shoppingItemsSheetTitle => 'Requested items';

  @override
  String get shoppingItemNoPrice => 'Price not given';

  @override
  String get shoppingItemOpenFailed => 'The item couldn\'t be opened.';

  @override
  String get shoppingCardRefusedTitle => 'Card declined by the merchant?';

  @override
  String get shoppingCardRefusedIntro =>
      'Payment happens on the merchant\'s site: Yadony never sees your card. Here\'s what usually fixes it.';

  @override
  String get shoppingCardRefusedOtherCard => 'Try another card.';

  @override
  String get shoppingCardRefusedBankApp =>
      'Turn on online and international payments in your banking app.';

  @override
  String get shoppingCardRefusedLimit => 'Check your card\'s payment limit.';

  @override
  String get shoppingCardRefusedTransport =>
      'The transport you\'ve already paid for is still refundable: cancel before the parcel is received.';

  @override
  String get shoppingCardRefusedOk => 'Got it';

  @override
  String get shoppingCaptureFailed =>
      'This image can\'t be opened. Choose another one.';

  @override
  String shoppingSummaryTitle(String merchant, String value) {
    return 'Online purchase from $merchant · $value';
  }

  @override
  String shoppingSummaryDelivery(String date) {
    return 'Estimated delivery at the traveler\'s around $date';
  }

  @override
  String shoppingPriceApprox(String converted, String original) {
    return '≈ $converted ($original)';
  }

  @override
  String shoppingItemQuantity(int count) {
    return 'Qty $count';
  }

  @override
  String shoppingItemExtras(int count, String options) {
    return 'Qty $count · $options';
  }

  @override
  String get shoppingConsentTitle => 'Where should this parcel be delivered?';

  @override
  String shoppingConsentSubtitle(String sender, String merchant) {
    return '$sender will see this after you accept and payment is made, and will put it on their order from $merchant.';
  }

  @override
  String get shoppingConsentNewAddress => 'New address';

  @override
  String get shoppingConsentStreetLabel => 'Street address';

  @override
  String get shoppingConsentStreetHint => 'E.g. 24 Baker Street';

  @override
  String get shoppingConsentExtraLabel => 'Apartment, floor (optional)';

  @override
  String get shoppingConsentExtraHint =>
      'E.g. Building B, 3rd floor, code 1234';

  @override
  String get shoppingConsentNameLabel => 'Name on the parcel';

  @override
  String get shoppingConsentNameHelp =>
      'The courier asks for this name. You can change it.';

  @override
  String get shoppingConsentPhoneLabel => 'Number to call for delivery';

  @override
  String get shoppingConsentPhoneHint => 'E.g. +33 6 12 34 56 78';

  @override
  String get shoppingConsentPhoneHelp =>
      'The courier calls you here. Use any number you like, or leave it empty.';

  @override
  String get shoppingConsentPhoneIncomplete =>
      'Incomplete number. Add the country code, or leave it empty.';

  @override
  String shoppingDecisionPhone(String phone) {
    return 'Phone: $phone';
  }

  @override
  String shoppingDecisionContactHint(String sender) {
    return '$sender will see them after you accept and payment is made';
  }

  @override
  String get shoppingConsentCheckbox =>
      'I agree to receive this parcel at my address and to check its contents on arrival.';

  @override
  String shoppingConsentAfter(String sender, String merchant) {
    return 'Once you agree, $sender orders from $merchant with their own card.';
  }

  @override
  String get shoppingConsentAddressesLoading => 'Loading your addresses';

  @override
  String get shoppingSenderFallback => 'The sender';

  @override
  String get shoppingSenderFallbackMid => 'the sender';

  @override
  String get shoppingTravelerFallback => 'The traveler';

  @override
  String get shoppingMerchantFallback => 'the store';

  @override
  String shoppingRequestTitle(String merchant) {
    return 'Online purchase from $merchant';
  }

  @override
  String get shoppingRequestTitleBare => 'Online purchase';

  @override
  String shoppingRequestDelivered(String date) {
    return 'Delivered to your address around $date';
  }

  @override
  String get shoppingRequestCheck =>
      'You open it and check the contents before taking it';

  @override
  String shoppingRequestCartOf(String elide, String sender) {
    String _temp0 = intl.Intl.selectLogic(elide, {'yes': '', 'other': ''});
    return '$_temp0$sender\'s cart';
  }

  @override
  String get shoppingRequestYourCart => 'Your cart';

  @override
  String get shoppingRequestCartPhoto => 'Enlarge the cart screenshot';

  @override
  String shoppingRefusedTitle(String traveler) {
    return '$traveler can\'t receive your parcel.';
  }

  @override
  String get shoppingRefusedNothingPaid =>
      'Nothing has been paid for or ordered.';

  @override
  String get shoppingFindAnother => 'Find another traveler';

  @override
  String get shoppingRedoSelection => 'Redo my list';

  @override
  String shoppingDeliverTo(String traveler) {
    return 'Ship to $traveler';
  }

  @override
  String get shoppingTravelerFallbackMid => 'the traveler';

  @override
  String get shoppingDeliveryStreetLabel => 'Street';

  @override
  String get shoppingDeliveryExtraLabel => 'Address line 2';

  @override
  String get shoppingDeliveryCityLabel => 'Postal code and city';

  @override
  String get shoppingCopied => 'Copied';

  @override
  String get shoppingCopyAll => 'Copy everything';

  @override
  String get shoppingCopyAllDone => 'Full address copied';

  @override
  String shoppingCopyField(String field) {
    return 'Copy: $field';
  }

  @override
  String get shoppingPhoneLabel => 'Phone';

  @override
  String get shoppingPhoneReveal => 'Show number';

  @override
  String get shoppingPhoneHidden =>
      'The traveler keeps their number private. Add your own to the order if the carrier asks for one.';

  @override
  String get shoppingCopyChipName => 'Name';

  @override
  String get shoppingCopyChipStreet => 'Street';

  @override
  String get shoppingCopyChipExtra => 'Address line 2';

  @override
  String get shoppingCopyChipPostalCode => 'Postal code';

  @override
  String get shoppingCopyChipCity => 'City';

  @override
  String get shoppingCopyChipPhone => 'Phone';

  @override
  String get shoppingCopyChipDone => 'Copied';

  @override
  String get shoppingCopyPhoneHidden => 'Number hidden';

  @override
  String shoppingOrderAt(String merchant) {
    return 'Order from $merchant';
  }

  @override
  String get shoppingOpenShop => 'Open the shop';

  @override
  String get shoppingOrderPlaced => 'I\'ve ordered';

  @override
  String get shoppingShopOpenFailed =>
      'Couldn\'t open the shop. Try from your browser.';

  @override
  String shoppingOrderSheetTitle(String merchant) {
    return 'Your $merchant order';
  }

  @override
  String get shoppingOrderSheetTitleBare => 'Your order';

  @override
  String shoppingOrderSheetSubtitle(String traveler) {
    return '$traveler will use these details to recognise your parcel when it arrives.';
  }

  @override
  String get shoppingOrderNumberLabel => 'Order number';

  @override
  String get shoppingOrderNumberHint => 'e.g. ZR48201937';

  @override
  String get shoppingOrderMoreDetails => 'More details';

  @override
  String get shoppingOrderOptional => '(optional)';

  @override
  String get shoppingOrderMoreHelp =>
      'Date given by the shop and tracking link. You can add them later.';

  @override
  String get shoppingOrderAmountLabel => 'Amount paid';

  @override
  String get shoppingOrderAmountPrefilled =>
      'Taken from your request. Change it if you paid a different amount.';

  @override
  String get shoppingOrderAmountInvalid => 'Enter an amount above 0.';

  @override
  String get shoppingOrderDateLabel => 'Date given by the shop';

  @override
  String get shoppingOrderDateUnknown => 'Not known yet';

  @override
  String get shoppingOrderDateClear => 'Clear the date';

  @override
  String get shoppingOrderTrackingLabel => 'Tracking link';

  @override
  String get shoppingOrderTrackingHint => 'Starts with https://';

  @override
  String get shoppingOrderTrackingInvalid =>
      'Paste a link starting with https://';

  @override
  String get shoppingOrderCaptureLabel => 'Confirmation screenshot';

  @override
  String get shoppingOrderCaptureAdd => 'Attach a screenshot';

  @override
  String get shoppingOrderCaptureAttached => 'Screenshot attached';

  @override
  String get shoppingOrderCaptureRemove => 'Remove the screenshot';

  @override
  String get shoppingOrderDelete => 'Delete this order';

  @override
  String get shoppingOrderDeleteTitle => 'Delete this order?';

  @override
  String shoppingOrderDeleteBody(String traveler) {
    return '$traveler won\'t see it any more.';
  }

  @override
  String get shoppingOrderSaved => 'Order saved';

  @override
  String get shoppingOrderDeleted => 'Order deleted';

  @override
  String shoppingOrdersTitle(int count, String merchant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your $merchant orders',
      one: 'Your $merchant order',
    );
    return '$_temp0';
  }

  @override
  String shoppingOrdersTitleBare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your orders',
      one: 'Your order',
    );
    return '$_temp0';
  }

  @override
  String shoppingOrderIndex(int index) {
    return 'Order $index';
  }

  @override
  String get shoppingOrderNumberRow => 'Number';

  @override
  String get shoppingOrderTrackingRow => 'Tracking';

  @override
  String get shoppingOrderOpenTracking => 'Open tracking';

  @override
  String get shoppingOrderTrackingFailed => 'Couldn\'t open the tracking page.';

  @override
  String get shoppingOrderCaptureRow => 'Screenshot';

  @override
  String get shoppingOrderSeeCapture => 'View screenshot';

  @override
  String get shoppingOrderAdd => 'Add another order';

  @override
  String get shoppingOrderConfirmTitle => 'Have you ordered?';

  @override
  String shoppingOrderConfirmSubtitle(String traveler, String merchant) {
    return 'We\'ll tell $traveler that a $merchant parcel is on its way.';
  }

  @override
  String shoppingOrderConfirmSubtitleBare(String traveler) {
    return 'We\'ll tell $traveler that a parcel is on its way.';
  }

  @override
  String get shoppingOrderConfirmYes => 'Yes, I\'ve ordered';

  @override
  String get shoppingOrderConfirmNo => 'Not yet';

  @override
  String get shoppingOrderCaptureHelp =>
      'The \"Thank you for your order\" page is enough';

  @override
  String get shoppingOrderCaptureAddShort => 'Add a screenshot';

  @override
  String get shoppingOrderNumberOr => 'Or the order number';

  @override
  String get shoppingOrderAddLater => 'Optional, you can add it later.';

  @override
  String get shoppingOrderNumberRequired => 'Enter the order number.';

  @override
  String get shoppingNextTripFull =>
      'This trip no longer has enough room for this parcel.';

  @override
  String get shoppingOrderAddNumber => 'Add the number';

  @override
  String get shoppingCartPanelTitle => 'Put these items in your cart';

  @override
  String shoppingCartPanelProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String shoppingCartPanelDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your $count items are in the cart',
      one: 'Your item is in the cart',
    );
    return '$_temp0';
  }

  @override
  String get shoppingCartPanelExpand => 'Show the list';

  @override
  String get shoppingCartPanelCollapse => 'Hide the list';

  @override
  String get shoppingCartItemOpen => 'Open';

  @override
  String get shoppingCartItemDone => 'Done';

  @override
  String shoppingCartItemInCart(String name) {
    return '$name, in the cart';
  }

  @override
  String shoppingSiteDeliverAt(String traveler, String city) {
    return 'Ship to $traveler, in $city';
  }

  @override
  String get shoppingSiteAddressButton => 'Address';

  @override
  String get shoppingCopyPhoneOnTap => 'Shown when copied';

  @override
  String get shoppingCopyComplete => 'Address complete';

  @override
  String get shoppingCopyCompleteBody => 'You can pay the shop';

  @override
  String get shoppingCopyGivePhone => 'Phone: give your own';

  @override
  String shoppingCopyChipCopied(String field) {
    return '$field, already copied';
  }

  @override
  String shoppingTrackToTraveler(String traveler) {
    return 'On its way to $traveler';
  }

  @override
  String shoppingTrackAtTraveler(String traveler) {
    return 'Safe with $traveler';
  }

  @override
  String shoppingTrackToCity(String city) {
    return 'On its way to $city';
  }

  @override
  String shoppingTrackAtCity(String city) {
    return 'In $city';
  }

  @override
  String get shoppingTrackDelivered => 'Delivered';

  @override
  String shoppingTrackLeftBehind(String city) {
    return 'Still in $city';
  }

  @override
  String shoppingTrackLeavesIn(String traveler, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$traveler leaves in $days days',
      one: '$traveler leaves tomorrow',
      zero: '$traveler leaves today',
    );
    return '$_temp0';
  }

  @override
  String get shoppingTrackNotArrived => 'Your parcel has not arrived yet';

  @override
  String get shoppingTrackLineOrdered => 'Ordered';

  @override
  String shoppingTrackLineOrderedAt(String merchant) {
    return 'Ordered from $merchant';
  }

  @override
  String shoppingTrackLineDeparture(String city) {
    return 'Leaves $city';
  }

  @override
  String shoppingTrackLinePickup(String city) {
    return 'Pick up in $city';
  }

  @override
  String shoppingTrackAround(String date) {
    return 'around $date';
  }

  @override
  String shoppingTrackFrom(String date) {
    return 'from $date';
  }

  @override
  String shoppingTrackAfter(String date) {
    return 'after $date';
  }

  @override
  String get shoppingTrackDateUnknown => 'date to come';

  @override
  String shoppingDeferredLeftBare(String traveler) {
    return 'When leaving, $traveler had not received your parcel yet.';
  }

  @override
  String shoppingNextTripFree(String date) {
    return '$date, no weight limit';
  }

  @override
  String get shoppingNextTripLoadFailed => 'Your trips could not be loaded.';

  @override
  String shoppingLateTitle(String merchant) {
    return 'What if $merchant delivers late?';
  }

  @override
  String shoppingLateBody(String traveler) {
    return 'The parcel waits for $traveler\'s next trip, at the same price, or you cancel at no cost.';
  }

  @override
  String shoppingDeferredLeft(String traveler, String date) {
    return 'When leaving on $date, $traveler had not received your parcel yet.';
  }

  @override
  String get shoppingDeferredQuestion => 'What would you like to do?';

  @override
  String get shoppingDeferredWait => 'Wait for the next trip';

  @override
  String shoppingDeferredNextDate(String date) {
    return 'Next departure on $date, same price.';
  }

  @override
  String get shoppingDeferredNoDate =>
      'No date yet. We\'ll tell you as soon as there is one.';

  @override
  String shoppingDeferredWaiting(String traveler) {
    return 'You\'re waiting for $traveler\'s next trip';
  }

  @override
  String get shoppingDeferredCancelLine =>
      'Cancel at no cost, until the parcel is added to a trip.';

  @override
  String shoppingDeferredPickup(String traveler) {
    return 'Your parcel is with $traveler. If you cancel, you have 30 days to have it picked up.';
  }

  @override
  String get shoppingDeferredLimit =>
      'With no new trip after 60 days, the request is cancelled at no cost.';

  @override
  String shoppingDeferredWaitSaved(String traveler) {
    return 'Noted, we\'re telling $traveler.';
  }

  @override
  String shoppingParcelDeparts(String traveler, String date) {
    return '$traveler leaves on $date';
  }

  @override
  String shoppingParcelExpected(String traveler, String date) {
    return '$traveler should get it around $date';
  }

  @override
  String shoppingParcelPickupFrom(String date) {
    return 'Ready to collect from $date';
  }

  @override
  String shoppingParcelPickupAfter(String date) {
    return 'Ready to collect after $date';
  }

  @override
  String shoppingParcelReady(String recipient) {
    return '$recipient can collect it with their code.';
  }

  @override
  String get shoppingParcelReadyYou => 'Collect it with your code.';

  @override
  String get shoppingParcelCopyByLine => 'Line by line';

  @override
  String get shoppingParcelCopyHelp => 'Help with copying the address';

  @override
  String shoppingParcelAddressTitle(String elide, String traveler) {
    String _temp0 = intl.Intl.selectLogic(elide, {'yes': '', 'other': ''});
    return '$_temp0$traveler\'s address';
  }

  @override
  String get shoppingParcelAddressTitleBare => 'Traveler\'s address';

  @override
  String get shoppingParcelPhoneRow => 'Phone, for the delivery driver';

  @override
  String shoppingParcelStepTraveler(String traveler) {
    return 'At $traveler\'s';
  }

  @override
  String get shoppingParcelStepDeparture => 'Departure';

  @override
  String get shoppingParcelStepPickup => 'Pickup';

  @override
  String get shoppingParcelStepPickedUp => 'Collected';

  @override
  String get shoppingParcelNumberMissing => 'Order number to add';

  @override
  String get shoppingParcelNumberAdd => 'Add';

  @override
  String shoppingParcelAtTraveler(String traveler, String city) {
    return 'At $traveler\'s, in $city';
  }

  @override
  String get shoppingParcelAddressAgain => 'Their address, for another order';

  @override
  String get shoppingParcelAddressOnly => 'Their address';

  @override
  String shoppingParcelToPay(String amount, String merchant) {
    return '$amount to pay at $merchant';
  }

  @override
  String get shoppingParcelTripTracking => 'Trip tracking';

  @override
  String get shoppingParcelCodeHint => 'Needed to collect the parcel';

  @override
  String shoppingParcelPickedBy(String recipient, String city) {
    return 'Collected by $recipient, in $city';
  }

  @override
  String shoppingParcelPickedByYou(String city) {
    return 'Collected by you, in $city';
  }

  @override
  String get shoppingParcelCodeLeaves =>
      'The code goes out when the parcel arrives';

  @override
  String get shoppingParcelYourCode => 'With your pickup code';

  @override
  String get shoppingParcelTransportPaid => 'Transport paid';

  @override
  String shoppingParcelTransportHeld(String amount) {
    return '$amount, on hold until delivery';
  }

  @override
  String shoppingParcelTransportReleased(String amount) {
    return '$amount, released at delivery';
  }

  @override
  String get shoppingParcelTransportCash => 'Transport in cash';

  @override
  String shoppingParcelTransportCashDue(String amount) {
    return '$amount to hand over at delivery';
  }

  @override
  String shoppingParcelTransportCashDone(String amount) {
    return '$amount handed over at delivery';
  }

  @override
  String get shoppingParcelTransportToPay => 'Transport to pay';

  @override
  String get shoppingParcelLateHint => 'Wait, or cancel at no cost';

  @override
  String shoppingParcelOrders(int count, String merchant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count $merchant orders',
      one: '$merchant order',
    );
    return '$_temp0';
  }

  @override
  String shoppingParcelOrdersBare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: 'Your order',
    );
    return '$_temp0';
  }

  @override
  String get shoppingParcelRecipientHint => 'Weight, contents, contact details';

  @override
  String get shoppingNextTripTitle => 'This purchase did not leave with you';

  @override
  String shoppingNextTripWaiting(String sender) {
    return '$sender is waiting for your next trip. Choose the one you\'ll take it on.';
  }

  @override
  String shoppingNextTripNotChosen(String sender) {
    return '$sender has not yet chosen to wait or cancel. You can add it after that.';
  }

  @override
  String shoppingNextTripNone(String sender, String city) {
    return '$sender is waiting for your next trip, for 60 days at most. Post a trip to $city to add this parcel to it.';
  }

  @override
  String shoppingNextTripRoute(String from, String to) {
    return '$from to $to';
  }

  @override
  String shoppingNextTripRoom(String date, String weight) {
    return '$date, you have $weight left';
  }

  @override
  String shoppingNextTripNoRoom(String date) {
    return '$date, not enough room';
  }

  @override
  String get shoppingNextTripAdd => 'Add it to this trip';

  @override
  String shoppingNextTripAdded(String date) {
    return 'Parcel added to your trip on $date';
  }

  @override
  String get errorShoppingNotDeferredTitle => 'Parcel already handled';

  @override
  String get errorShoppingNotDeferredMessage =>
      'This parcel is no longer waiting for a next trip: it has already been added, completed or cancelled.';

  @override
  String get errorShoppingMovedToNextTripTitle =>
      'Your purchase has a new trip';

  @override
  String get errorShoppingMovedToNextTripMessage =>
      'The traveler has just added your purchase to another trip: nothing has been cancelled. Check the new date before you decide.';

  @override
  String get errorShoppingNextTripClientChoiceTitle => 'No choice yet';

  @override
  String get errorShoppingNextTripClientChoiceMessage =>
      'The sender must first choose to wait for your next trip. Write to them from the parcel.';

  @override
  String get errorShoppingNextTripProblemTitle => 'Problem to solve first';

  @override
  String get errorShoppingNextTripProblemMessage =>
      'You reported a problem with this purchase: confirm you have received it before adding it to a trip.';

  @override
  String get errorShoppingNextTripNotPossibleTitle => 'Trip not suitable';

  @override
  String get errorShoppingNextTripNotPossibleMessage =>
      'Choose one of your flights to the same city, within the sender\'s 60-day wait.';

  @override
  String shoppingReceptionTitle(String traveler) {
    return 'Received by $traveler';
  }

  @override
  String shoppingReceptionDate(String date) {
    return 'On $date';
  }

  @override
  String shoppingReceptionDateWeight(String date, String weight) {
    return 'On $date · $weight';
  }

  @override
  String get shoppingReceptionConform => 'Matches your order';

  @override
  String get shoppingProblemForbiddenContent => 'Forbidden or refused item';

  @override
  String get shoppingProblemMissingOrDifferent => 'Item missing or different';

  @override
  String get shoppingProblemDamaged => 'Damaged parcel';

  @override
  String get shoppingProblemOther => 'Other problem';

  @override
  String shoppingReceptionPhoto(int index) {
    return 'Receipt photo $index';
  }

  @override
  String shoppingStepperPosition(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String shoppingStepperNext(String label) {
    return 'Next: $label';
  }

  @override
  String shoppingStepperSemantics(int step, int total, String label) {
    return 'Step $step of $total: $label';
  }

  @override
  String get shoppingStepToOrder => 'To order';

  @override
  String get shoppingStepOrdered => 'Ordered';

  @override
  String get shoppingStepReceivedByYou => 'Received by you';

  @override
  String get shoppingStampReceived => 'Received';

  @override
  String get shoppingStampDeferred => 'Postponed';

  @override
  String get shoppingStampProblem => 'Problem reported';

  @override
  String shoppingLineToOrder(String traveler, String merchant) {
    return '$traveler said yes: place your order with $merchant.';
  }

  @override
  String shoppingLineOrderedOn(String traveler, String date) {
    return 'Due at $traveler\'s around $date';
  }

  @override
  String shoppingLineOrdered(String traveler) {
    return 'Due at $traveler\'s';
  }

  @override
  String shoppingLineReceived(String traveler) {
    return '$traveler has your parcel.';
  }

  @override
  String get shoppingLineDeferred =>
      'Not received before departure: waiting for a later trip.';

  @override
  String shoppingLineReceivedDeferred(String traveler) {
    return '$traveler got it after leaving: it will travel on a later trip.';
  }

  @override
  String shoppingLineProblem(String traveler) {
    return '$traveler reported a problem on receipt.';
  }

  @override
  String shoppingLineToOrderTraveler(String sender, String merchant) {
    return '$sender is about to order from $merchant.';
  }

  @override
  String shoppingLineOrderedOnTraveler(String date) {
    return 'Due at your place around $date';
  }

  @override
  String get shoppingLineOrderedTraveler => 'Due at your place';

  @override
  String get shoppingLineReceivedTraveler => 'You\'ve received this parcel.';

  @override
  String get shoppingLineReceivedDeferredTraveler =>
      'Received after you left: it will travel on a later trip.';

  @override
  String get shoppingLineProblemTraveler =>
      'You reported a problem on receipt.';

  @override
  String get shoppingReportProblem => 'Report a problem';

  @override
  String get shoppingCancelLocked =>
      'The traveler has the parcel, so it can\'t be cancelled here any more. For any issue, use “Report a problem”.';

  @override
  String get trackingStepReceivedByTraveler => 'Received by the traveler';

  @override
  String get shoppingOptionTitle => 'I receive online purchases';

  @override
  String get shoppingOptionPitch =>
      'A customer orders from Zara or Amazon. You receive the parcel at home and carry it.';

  @override
  String shoppingOptionExample(String weight, String amount) {
    return 'Example: $weight = $amount for you';
  }

  @override
  String shoppingOptionSummary(String place, String weight) {
    return '$place, up to $weight';
  }

  @override
  String get shoppingOptionAddressTitle => 'Where should parcels arrive?';

  @override
  String get shoppingOptionAddressPrivate =>
      'Only the customer whose order you accept sees this.';

  @override
  String get shoppingOptionHomeLabel => 'Home';

  @override
  String get shoppingOptionMaxWeight => 'Maximum per order';

  @override
  String shoppingOptionRefused(String types) {
    return 'You do not take: $types. Change it in your trip\'s content.';
  }

  @override
  String get shoppingOptionEnable => 'Turn on';

  @override
  String get shoppingOptionDisable => 'Turn off';

  @override
  String get shoppingOptionAddressMissing => 'Choose a reception address';

  @override
  String get shoppingOptionSaved => 'Option saved.';

  @override
  String get shoppingOptionDisabled => 'Option turned off.';

  @override
  String get shoppingOptionNotSaved =>
      'Your trip is saved, but not the \"Online purchases\" option. Set it from your trip.';

  @override
  String shoppingDecisionMargin(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days before you leave',
      one: '1 day before you leave',
    );
    return '$_temp0';
  }

  @override
  String shoppingDecisionAddressHint(String sender) {
    return '$sender will see it after you accept and payment is made';
  }

  @override
  String get shoppingDecisionCheck => 'You open and check the parcel';

  @override
  String get shoppingDecisionCheckHint =>
      'If there is a problem, you can refuse it';

  @override
  String get shoppingDecisionCommitment =>
      'By accepting or proposing a price, you receive this parcel at home and check its content.';

  @override
  String get shoppingReceiveIntro => 'Open it and check it in three steps.';

  @override
  String get shoppingReceiveArrived => 'Has the parcel arrived?';

  @override
  String get shoppingReceiveStepItems => 'Tick what is inside';

  @override
  String get shoppingReceiveStepPhoto => 'Take a photo';

  @override
  String get shoppingReceiveStepWeight => 'Weigh the parcel';

  @override
  String get shoppingReceiveContentMatches => 'The content matches the order';

  @override
  String get shoppingReceiveWeightMissing => 'To fill in';

  @override
  String get shoppingReceiveAllGood => 'All good, I keep it';

  @override
  String get shoppingReceiveProblemCta => 'There is a problem';

  @override
  String get shoppingReceiveBackToCheck => 'Back to checking';

  @override
  String get shoppingReceiveCta => 'I\'ve received it';

  @override
  String get shoppingReceiveTitle => 'Receiving the parcel';

  @override
  String shoppingReceiveOrderLine(String merchant, String sender) {
    return '$merchant order · $sender';
  }

  @override
  String get shoppingReceivePhotosLabel => 'Photos of the contents';

  @override
  String get shoppingReceivePhotosCount => '1 to 4';

  @override
  String get shoppingReceivePhotoAdd => 'Add';

  @override
  String get shoppingReceivePhotoUploading => 'Photo uploading';

  @override
  String shoppingReceivePhoto(int index) {
    return 'Photo $index of the contents';
  }

  @override
  String get shoppingReceivePhotoUploadFailed =>
      'The photo couldn\'t be sent. Please try again.';

  @override
  String get shoppingReceiveWeightLabel => 'Actual weight';

  @override
  String shoppingReceiveWeightPlanned(String weight) {
    return 'planned: $weight';
  }

  @override
  String get shoppingReceiveReasonLabel => 'What\'s wrong?';

  @override
  String shoppingReceiveCommentLabel(String sender) {
    return 'A note for $sender';
  }

  @override
  String get shoppingReceiveCommentHint => 'Recommended: say what\'s wrong';

  @override
  String shoppingReceiveProblemPhotoTip(String sender) {
    return 'A photo of what\'s wrong helps $sender act on it.';
  }

  @override
  String get shoppingReceiveSubmitProblem => 'Report the problem';

  @override
  String shoppingReceiveNoticeConform(String sender) {
    return 'We\'ll tell $sender as soon as you confirm.';
  }

  @override
  String shoppingReceiveNoticeProblem(String sender) {
    return '$sender and the Yadony team will be told.';
  }

  @override
  String shoppingReceiveDoneSnack(String sender) {
    return 'Receipt confirmed: we\'re letting $sender know.';
  }

  @override
  String get shoppingReceiveDeferredSnack =>
      'Parcel received. It will travel on your next trip.';

  @override
  String shoppingReceiveProblemSnack(String sender) {
    return 'Problem reported. $sender and the Yadony team have been told.';
  }

  @override
  String get shoppingReceiveOfferTitle => 'Parcel received';

  @override
  String get shoppingReceiveOfferPlanned => 'Planned';

  @override
  String shoppingReceiveOfferHeavier(String weight) {
    return 'The parcel is $weight heavier than planned';
  }

  @override
  String shoppingReceiveOfferBody(String sender) {
    return 'You can ask $sender for an extra charge, which they can accept or decline.';
  }

  @override
  String get shoppingReceiveOfferDeferred =>
      'It will travel on your next trip.';

  @override
  String get shoppingReceiveGuardTitle => 'Receipt on hold';

  @override
  String shoppingReceiveGuardSupplement(String sender) {
    return 'An extra charge is waiting for $sender\'s answer. Confirm receipt as soon as they reply.';
  }

  @override
  String get shoppingReceiveGuardAmendment =>
      'A change to the parcel is waiting for your answer. Reply to it from the parcel page, then confirm receipt.';

  @override
  String get shoppingReceiveGuardSenderNoShow =>
      'A report about this parcel is being reviewed by the Yadony team. You can confirm receipt once they\'ve decided.';

  @override
  String shoppingReceiveSupplementPendingWarning(String sender) {
    return 'An extra charge is still waiting for $sender\'s answer. If receipt doesn\'t go through right away, try again once they reply.';
  }

  @override
  String shoppingTripBlockTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Parcels arriving at your place · $count',
      one: 'Parcel arriving at your place',
    );
    return '$_temp0';
  }

  @override
  String shoppingTripCardTitle(String merchant) {
    return '$merchant order';
  }

  @override
  String shoppingTripSender(String sender) {
    return 'Sender: $sender';
  }

  @override
  String shoppingTripOrderNumber(String number) {
    return 'Order no. $number';
  }

  @override
  String shoppingTripExpectedOn(String date) {
    return 'Expected around $date';
  }

  @override
  String get shoppingTripTrackingLabel => 'Courier tracking';

  @override
  String get shoppingStrayCardTitle => 'Did a box arrive?';

  @override
  String shoppingStrayCardBody(String sender) {
    return 'The order was cancelled, but the parcel still reached you? Declare it to let $sender know.';
  }

  @override
  String get shoppingStrayCta => 'I got the box';

  @override
  String get shoppingStraySheetTitle => 'I got the box';

  @override
  String shoppingStraySheetSubtitle(String sender) {
    return 'The order was cancelled, but a box has reached you. Declare it to let $sender know, so the box can be collected.';
  }

  @override
  String get shoppingStrayPhotosLabel => 'Photos';

  @override
  String get shoppingStrayPhotosHint => 'optional, up to 4';

  @override
  String get shoppingStrayCommentLabel => 'Comment';

  @override
  String get shoppingStrayCommentOptional => 'optional';

  @override
  String get shoppingStrayCommentHint =>
      'For example: the box arrived yesterday, it is sealed.';

  @override
  String shoppingStrayAddressHidden(String sender) {
    return 'Your address stays hidden from $sender.';
  }

  @override
  String get shoppingStraySubmit => 'Declare';

  @override
  String shoppingStrayDoneSnack(String sender) {
    return 'Box declared. We are letting $sender know.';
  }

  @override
  String shoppingStrayNoticeTitle(String traveler) {
    return 'The parcel reached $traveler';
  }

  @override
  String shoppingStrayNoticeDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String shoppingStrayNoticeBody(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'The traveler received the parcel despite the cancellation. You have $_temp0 left to have it collected, until $date (someone close to you in France, or a return label from the store).';
  }

  @override
  String get shoppingStrayNoticeHidden =>
      'The address stays hidden: talk to the traveler in the conversation.';

  @override
  String get shoppingStrayWriteTraveler => 'Message the traveler';

  @override
  String get shoppingStrayNoticeExpired =>
      'The traveler received the parcel despite the cancellation. The deadline has passed, and support is taking over.';

  @override
  String get shoppingJourneyChoose => 'Choose';

  @override
  String get shoppingJourneyReserve => 'Book';

  @override
  String get shoppingJourneyOrder => 'Order';

  @override
  String shoppingJourneySemantics(int step, String title) {
    return 'Step $step of 3: $title';
  }

  @override
  String get shoppingJourneyDone => 'All 3 steps are done';

  @override
  String get shoppingPayGuardTitle => 'Wait before you pay';

  @override
  String get shoppingPayGuardBody =>
      'You don\'t have a traveler\'s address yet. Without it, your order won\'t reach you.';

  @override
  String get shoppingPayGuardStep1 => 'Book a traveler, nothing to pay.';

  @override
  String get shoppingPayGuardStep2 => 'They accept and give you their address.';

  @override
  String get shoppingPayGuardStep3 => 'You come back here to pay.';

  @override
  String get shoppingPayGuardMakeList => 'Make my list';

  @override
  String get shoppingPayGuardPay => 'Pay without Yadony';

  @override
  String get shoppingProgressTravelerReplies => 'The traveler replies';

  @override
  String get shoppingProgressTravelerConfirms => 'The traveler confirms';

  @override
  String get shoppingProgressOrderAtStore => 'Order from the store';

  @override
  String get shoppingProgressOrderSaved => 'Order saved';

  @override
  String get shoppingProgressReceived => 'Received by the traveler';

  @override
  String get shoppingProgressOnTheWay => 'On its way to you';

  @override
  String get shoppingProgressOnTheWayToRecipient =>
      'On its way to your recipient';

  @override
  String get shoppingProgressPayTransport => 'Your turn to pay for transport';

  @override
  String shoppingWaitingTitle(String traveler) {
    return 'Waiting for $traveler';
  }

  @override
  String get shoppingWaitingTitleGeneric => 'Waiting for the traveler';

  @override
  String shoppingWaitingBody(String traveler) {
    return '$traveler is looking at your list. You\'ll be notified as soon as they reply. You don\'t pay for your items until then.';
  }

  @override
  String get shoppingWaitingCashTitle => 'Price agreed';

  @override
  String shoppingWaitingCashBody(String traveler) {
    return '$traveler still has to confirm the parcel. Don\'t order before that: their address will show here once confirmed.';
  }

  @override
  String get shoppingWaitingBackHome => 'Back to home';

  @override
  String get shoppingCopyHelpLine =>
      'Paste each line into the field with the same name on the store\'s site.';

  @override
  String get shoppingCopyHelpFromYadony => 'On Yadony';

  @override
  String get shoppingCopyHelpToMerchant => 'On the store\'s site';

  @override
  String get shoppingCopyFieldName => 'Name';

  @override
  String get shoppingCopyFieldAddress => 'Address';

  @override
  String get shoppingCopyFieldPostalCode => 'Postal code';

  @override
  String get shoppingCopyFieldCity => 'City';

  @override
  String get shoppingCopyHelpNeedHelp => 'Need help?';

  @override
  String get shoppingCopyHelpWhatsappMessage =>
      'Hello Yadony, I need help ordering from the store with the traveler\'s address.';

  @override
  String shoppingSenderDeliveryLine(String date) {
    return 'Delivery to the traveler\'s address around $date.';
  }

  @override
  String get shoppingSenderDeliveryLineNoDate =>
      'Delivery to the traveler\'s address.';

  @override
  String get errorTooManyRegistrationsTitle => 'Too many sign-ups';

  @override
  String get errorTooManyRegistrationsMessage =>
      'Too many accounts were created from this network. Please try again a little later, or sign in if you already have an account.';

  @override
  String errorTooManyRegistrationsRetryMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return 'Too many accounts were created from this network. Try again in $_temp0, or sign in if you already have an account.';
  }

  @override
  String get tripCapacityIncreaseTitle => 'Increase capacity';

  @override
  String tripCapacityIncreaseIntro(String requested, String remaining) {
    return 'This request weighs $requested and $remaining is left on this trip. Increase the capacity to accept it, or decline it.';
  }

  @override
  String get tripCapacityIncreaseNewTotal => 'New trip capacity';

  @override
  String get tripCapacityIncreaseHint =>
      'The kilos of parcels you already accepted stay taken: only the free kilos go up.';

  @override
  String get tripCapacityIncreaseButton => 'Increase capacity';

  @override
  String get errorCapacityNotIncreasedTitle => 'Capacity unchanged';

  @override
  String get errorCapacityNotIncreasedMessage =>
      'The new capacity must be higher than the trip\'s current one. Increase it by at least one kilo.';

  @override
  String get errorCapacityNotIncreasableTitle => 'Capacity cannot be changed';

  @override
  String get errorCapacityNotIncreasableMessage =>
      'Capacity can only be increased on an active or full trip sold by the kilo. Decline this request if it does not fit.';

  @override
  String get errorTripCapacityTooHighTitle => 'Capacity too high';

  @override
  String get errorTripCapacityTooHighMessage =>
      'This capacity is above what your trip\'s transport mode allows. Pick a lower total or decline the request.';

  @override
  String get wheelTitle => 'Rewards wheel';

  @override
  String get wheelGoldTitle => 'Golden wheel';

  @override
  String get wheelHeadline => 'Spin, it\'s free';

  @override
  String get wheelSubhead => 'Win a discount on your Yadony fees.';

  @override
  String get wheelGoldHeadline => 'The golden wheel is yours';

  @override
  String get wheelGoldSubhead =>
      'Win Yadony balance or a discount on your fees.';

  @override
  String wheelSemantics(String prizes) {
    return 'Rewards wheel. Prizes: $prizes.';
  }

  @override
  String get wheelSegmentLost => 'No win';

  @override
  String get wheelSegmentFree => 'Free';

  @override
  String wheelSegmentPercent(int percent) {
    return '-$percent%';
  }

  @override
  String wheelChancesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances',
      one: '1 chance',
      zero: 'No chances',
    );
    return '$_temp0';
  }

  @override
  String get wheelSpinAction => 'Spin the wheel';

  @override
  String get wheelRulesLink => 'Rules and odds';

  @override
  String get wheelLostTitle => 'No win this time';

  @override
  String wheelLostMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count chances left.',
      one: 'You have 1 chance left.',
      zero: 'That was your last chance in this round.',
    );
    return '$_temp0';
  }

  @override
  String get wheelSpinFailed =>
      'No answer from the server. Try again, your spin is kept.';

  @override
  String wheelWinFeePercent(int percent) {
    return 'You won: up to $percent% off your fees';
  }

  @override
  String get wheelWinFeeFree => 'You won: no fees';

  @override
  String wheelWinWallet(String amount) {
    return 'You won: $amount in your balance';
  }

  @override
  String get wheelWinCodeBody =>
      'The code is saved in My rewards. It only works with your account.';

  @override
  String wheelWinExpiry(String date) {
    return 'Use it once, before $date.';
  }

  @override
  String get wheelWinOnce => 'Can be used once.';

  @override
  String wheelMinimumFee(String amount) {
    return 'Minimum fee of $amount per shipment.';
  }

  @override
  String get wheelMinimumFeeUnknown =>
      'A minimum fee still applies to each shipment.';

  @override
  String get wheelWinWalletBody =>
      'When you travel, this balance pays the service fees of parcels paid in cash. It can\'t be withdrawn.';

  @override
  String get wheelWinSendAction => 'Send a parcel';

  @override
  String get wheelWinWalletAction => 'See my balance';

  @override
  String wheelCopyCodeSemantics(String code) {
    return 'Copy the code $code';
  }

  @override
  String get wheelCodeCopied => 'Code copied';

  @override
  String wheelNextChancesIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your next $count chances in',
      one: 'Your next chance in',
      zero: 'Your next chances in',
    );
    return '$_temp0';
  }

  @override
  String wheelCountdownDays(int days, int hours) {
    return '${days}d ${hours}h';
  }

  @override
  String wheelCountdownHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String wheelCountdownMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String wheelCountdownSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String wheelDurationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String wheelDurationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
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
  String get wheelReminderLabel => 'Tell me when the wheel is ready';

  @override
  String get wheelCapReachedLabel =>
      'Monthly wins reached. The wheel is back on';

  @override
  String get wheelReplayTitle => 'Or play again right away';

  @override
  String get wheelGoldLockedTitle => 'The golden wheel is closed';

  @override
  String get wheelGoldLockedBody =>
      'It opens with each delivered parcel, with bigger prizes.';

  @override
  String get wheelSuspendedTitle => 'The golden wheel is paused';

  @override
  String get wheelSuspendedBody =>
      'A dispute is open on the parcel that unlocked it. Your chances come back if it is settled in favour of the delivery.';

  @override
  String get wheelAgeTitle => 'For people aged 18 or over';

  @override
  String get wheelAgeBody =>
      'The wheel is reserved for people aged 18 or over.';

  @override
  String get wheelAgeConfirm => 'I\'m 18 or over';

  @override
  String get wheelAgeDecline => 'Not yet';

  @override
  String get wheelClosedTitle => 'The wheel isn\'t available';

  @override
  String get wheelClosedBody => 'It isn\'t open for your account right now.';

  @override
  String get wheelGoldCardTitle => 'The golden wheel';

  @override
  String get wheelGoldCardBody =>
      'Opens with each delivered parcel, with bigger prizes.';

  @override
  String get wheelPlayAction => 'Play';

  @override
  String wheelChancesToWin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances to win',
      one: '1 chance to win',
    );
    return '$_temp0';
  }

  @override
  String wheelBackAt(String when) {
    return 'Next chances: $when';
  }

  @override
  String wheelBackOn(String date) {
    return 'Back on $date';
  }

  @override
  String get wheelPausedShort => 'Paused';

  @override
  String get wheelObjectiveAccount => 'Finish my account';

  @override
  String get wheelObjectivePayment => 'Add a payment method';

  @override
  String get wheelObjectiveTrip => 'Create a trip';

  @override
  String wheelObjectiveOnceReward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances, one time only',
      one: '1 chance, one time only',
    );
    return '$_temp0';
  }

  @override
  String wheelObjectiveParcelReward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances once it is confirmed',
      one: '1 chance once it is confirmed',
    );
    return '$_temp0';
  }

  @override
  String wheelObjectiveTripReward(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances with the first accepted parcel',
      one: '1 chance with the first accepted parcel',
    );
    return '$_temp0';
  }

  @override
  String get wheelObjectiveDone => 'Chances already received';

  @override
  String get wheelNotificationsTitle => 'Allow notifications';

  @override
  String get wheelNotificationsBody =>
      'Yadony notifications are off in your phone settings. Allow them to know when the wheel is ready.';

  @override
  String get wheelRulesTitle => 'Wheel rules';

  @override
  String get wheelRulesGoldTitle => 'Golden wheel rules';

  @override
  String get wheelRulesOdds => 'Odds, for each spin';

  @override
  String wheelOddsPercent(String value) {
    return '$value%';
  }

  @override
  String get wheelRulesHow => 'How it works';

  @override
  String get wheelRuleFree =>
      'The wheel is free. No purchase is needed to play.';

  @override
  String get wheelRuleGoldFree =>
      'The golden wheel is free. It opens with each delivered parcel.';

  @override
  String wheelRuleChances(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A round gives $count chances. It ends as soon as you win.',
      one: 'A round gives 1 chance.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleCooldown(String duration) {
    return 'A new round comes $duration after the previous one.';
  }

  @override
  String wheelRuleExpiry(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A chance stays valid for $count days.',
      one: 'A chance stays valid for 1 day.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleCap(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wins at most per month.',
      one: '1 win at most per month.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleMinimumFee(String amount) {
    return 'Discounts apply to Yadony fees, with a minimum of $amount per shipment. Only the “No fees” prize removes them.';
  }

  @override
  String wheelRuleCodeValidity(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A code you win can be used once, within $count days.',
      one: 'A code you win can be used once, within a day.',
    );
    return '$_temp0';
  }

  @override
  String wheelRuleAge(int age) {
    return 'For people aged $age and over, in countries where it is open.';
  }

  @override
  String get wheelRulePersonal =>
      'Prizes are personal. They can\'t be transferred, sold or withdrawn as cash.';

  @override
  String get wheelRuleOneAccount =>
      'One account per person. Prizes won by fraud are cancelled.';

  @override
  String get wheelRuleServer => 'The draw is made by Yadony\'s servers.';

  @override
  String get wheelRuleStores =>
      'Apple and Google are not organisers or partners of this game.';

  @override
  String get wheelRuleOrganizer =>
      'Organiser and contact: see the Yadony terms of use.';

  @override
  String get wheelRuleTermsLink => 'Read the terms';

  @override
  String rewardFeePercent(int percent) {
    return 'Up to $percent% off your fees';
  }

  @override
  String get rewardFeeFree => 'No fees';

  @override
  String rewardPricePercent(int percent) {
    return '$percent% off your shipment';
  }

  @override
  String rewardWalletPrize(String amount) {
    return '$amount in your balance';
  }

  @override
  String get rewardWalletUse =>
      'To pay the fees of parcels paid in cash when you travel.';

  @override
  String get rewardsTitle => 'My rewards';

  @override
  String rewardsToUseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to use',
      one: '1 to use',
      zero: 'Your codes and prizes',
    );
    return '$_temp0';
  }

  @override
  String get rewardsTabToUse => 'To use';

  @override
  String get rewardsTabUsed => 'Used';

  @override
  String get rewardsTabExpired => 'Expired';

  @override
  String get rewardsEmptyToUse => 'No codes to use';

  @override
  String get rewardsEmptyToUseBody =>
      'Your wheel and referral rewards show up here.';

  @override
  String get rewardsEmptyUsed => 'No rewards used yet';

  @override
  String get rewardsEmptyExpired => 'No expired rewards';

  @override
  String get rewardOriginWheel => 'Won on the wheel';

  @override
  String get rewardOriginGold => 'Won on the golden wheel';

  @override
  String get rewardOriginReferral => 'Referral reward';

  @override
  String get rewardOriginWelcome => 'Welcome gift';

  @override
  String rewardObtainedOn(String origin, String date) {
    return '$origin, $date.';
  }

  @override
  String rewardExpiresIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Expires in $count days.',
      one: 'Expires in 1 day.',
      zero: 'Expires today.',
    );
    return '$_temp0';
  }

  @override
  String rewardValidUntil(String date) {
    return 'Valid until $date.';
  }

  @override
  String rewardUsedOn(String date) {
    return 'Used on $date.';
  }

  @override
  String rewardExpiredOn(String date) {
    return 'Expired on $date.';
  }

  @override
  String get rewardCodesTitle => 'Your codes';

  @override
  String get errorWheelNotReadyTitle => 'The wheel isn\'t ready';

  @override
  String get errorWheelNotReadyMessage =>
      'You have no chance to play right now.';

  @override
  String get errorWheelMonthlyCapTitle => 'Monthly wins reached';

  @override
  String get errorWheelMonthlyCapMessage => 'You can play again next month.';

  @override
  String get errorWheelSuspendedMessage =>
      'A dispute is open on the parcel that unlocked it.';

  @override
  String get wheelSegmentReward => 'Reward';

  @override
  String get wheelWinReward => 'You won a reward';

  @override
  String get wheelWinRewardBody => 'Your prize is saved in My rewards.';

  @override
  String get wheelWinRewardAction => 'See my rewards';

  @override
  String get wheelLateLost => 'Your last spin: no win this time.';

  @override
  String get wheelModalReadyTitle => 'Your wheel is ready';

  @override
  String wheelModalReadyBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances to win a discount on your Yadony fees.',
      one: '1 chance to win a discount on your Yadony fees.',
    );
    return '$_temp0';
  }

  @override
  String wheelModalEarnedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You earned $count chances',
      one: 'You earned 1 chance',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalSenderBody =>
      'Thank you for your shipment. Play now or later, your chances are waiting.';

  @override
  String get wheelModalTravelerBody =>
      'Your trip has its first parcel. Play now or later, your chances are waiting.';

  @override
  String get wheelModalAccountBody =>
      'Your account is complete. Play now or later, your chances are waiting.';

  @override
  String get wheelModalTripTitle => 'One parcel and the wheel opens';

  @override
  String wheelModalTripBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'As soon as this trip gets its first parcel, you earn $count chances.',
      one: 'As soon as this trip gets its first parcel, you earn 1 chance.',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalRequestTitle => 'One traveler and the wheel opens';

  @override
  String wheelModalRequestBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'As soon as your parcel is confirmed, you earn $count chances.',
      one: 'As soon as your parcel is confirmed, you earn 1 chance.',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalSearchTitle => 'Publish your request';

  @override
  String wheelModalSearchBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Travelers reply to you. Your confirmed parcel gives you $count chances on the wheel.',
      one:
          'Travelers reply to you. Your confirmed parcel gives you 1 chance on the wheel.',
    );
    return '$_temp0';
  }

  @override
  String get wheelStepTripPublished => 'Trip published';

  @override
  String get wheelStepFirstParcel => 'First parcel accepted';

  @override
  String get wheelStepRequestPublished => 'Request published';

  @override
  String get wheelStepParcelConfirmed => 'Parcel confirmed';

  @override
  String wheelStepChances(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chances on the wheel',
      one: '1 chance on the wheel',
    );
    return '$_temp0';
  }

  @override
  String get wheelModalShareTrip => 'Share my trip';

  @override
  String get wheelModalShareRequest => 'Share my request';

  @override
  String get wheelModalPublishRequest => 'Publish my request';

  @override
  String get errorWheelKeyConflictTitle => 'The spin didn\'t start';

  @override
  String get errorWheelKeyConflictMessage =>
      'Your chances are untouched. Tap the button to play again.';
}
