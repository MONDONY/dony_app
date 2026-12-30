abstract final class AnalyticsEvents {
  // Auth
  static const signupStarted = 'signup_started';
  static const otpSubmitted = 'otp_submitted';
  static const signupCompleted = 'signup_completed';
  static const analyticsConsentAnswered = 'analytics_consent_answered';
  static const countryOnboardingSelected = 'country_onboarding_selected';
  static const countryOnboardingSkipped = 'country_onboarding_skipped';
  static const loginSuccess = 'login_success';
  static const loginFailed = 'login_failed';

  /// Session Firebase anonyme ouverte avec succès depuis le CTA "Parcourir
  /// sans compte". Mesure l'entrée de l'entonnoir invité → inscription.
  static const guestSessionStarted = 'guest_session_started';

  /// Échec de l'ouverture de la session anonyme (hors ligne, Firebase
  /// indisponible). Propriété `reason` : code d'erreur Firebase le cas
  /// échéant, `unknown` sinon.
  static const guestSessionFailed = 'guest_session_failed';

  /// Données posées en session visiteur (favoris, alertes) rattachées avec
  /// succès au compte créé à l'inscription. Mesure la sortie de l'entonnoir
  /// invité → inscription, c'est-à-dire la promesse tenue du mode visiteur.
  static const guestDataClaimed = 'guest_data_claimed';

  /// Échec du rattachement : le compte est bien créé, mais le visiteur perd
  /// ses favoris. Propriété `reason` : code métier du backend
  /// (`guest-claim-invalid-token`, `guest-claim-self`, …) ou `unknown`.
  static const guestDataClaimFailed = 'guest_data_claim_failed';

  /// Échec du rattachement d'un numéro depuis Profil › Modifier le profil ›
  /// Téléphone (`POST /auth/sms-otp/attach`). Propriété `error_code` : code
  /// métier du backend (`phone-already-exists`, `phone-pending-deletion`,
  /// `phone-otp-invalid`, …) ou `unknown`. Jamais le numéro.
  static const phoneAttachFailed = 'phone_attach_failed';

  /// Numéro enregistré sans code SMS (`POST /auth/sms-otp/declare`, pays où le
  /// SMS n'arrive pas). Aucune propriété : jamais le numéro.
  static const phoneDeclared = 'phone_declared';

  /// Enregistrement sans SMS refusé ou impossible. Propriété `error_code` :
  /// code métier du back (`phone-declare-not-allowed`, `phone-already-set`,
  /// `declared-phone-unavailable`, …) ou `unknown`. Jamais le numéro.
  static const phoneDeclareFailed = 'phone_declare_failed';

  // KYC
  static const kycStarted = 'kyc_started';
  static const kycCompleted = 'kyc_completed';
  static const kycFailed = 'kyc_failed';

  /// Nom d'écran de la WebView du fournisseur (Didit, Stripe en repli).
  /// `/kyc/verify` sert aussi à l'écran de statut : sans ce nom distinct,
  /// PostHog ne permettait pas de savoir si l'on quittait le statut ou le
  /// parcours du fournisseur.
  static const kycProviderWebviewScreen = '/kyc/verify/webview';

  /// Première fin de chargement de la page du fournisseur. Propriétés
  /// `provider`, `duration_ms` (ouverture de l'écran → page affichée).
  static const kycWebviewPageLoaded = 'kyc_webview_page_loaded';

  /// La page principale du fournisseur n'a pas pu se charger. Propriétés
  /// `provider`, `error_code` (code de la plateforme), `description`
  /// (message technique, tronqué), `duration_ms`.
  static const kycWebviewError = 'kyc_webview_error';

  /// Caméra refusée pendant le parcours. Propriétés `provider`, `source` :
  /// `system` (permission système refusée) / `page` (la page signale un
  /// `NotAllowedError`).
  static const kycWebviewCameraBlocked = 'kyc_webview_camera_blocked';

  /// L'utilisateur quitte la webview sans l'avoir terminée (croix ou retour
  /// Android). Propriétés `provider`, `via` (`button`/`system_back`),
  /// `duration_ms`, `page_loaded`, `camera_blocked`. C'est la seule trace d'un
  /// abandon : `kyc_failed` ne part que si la création de session échoue.
  static const kycWebviewClosed = 'kyc_webview_closed';

  /// Raison donnée en quittant la vérification (feuille posée à la fermeture).
  /// Propriétés `reason` : `NO_DOCUMENT` / `PRIVACY` / `TOO_LONG` /
  /// `TECHNICAL` / `LATER`, `provider`, `duration_ms`.
  static const kycAbandonReason = 'kyc_abandon_reason';

  /// « Importer une photo » de la page du fournisseur (Android seulement : la
  /// WebView n'ouvrait aucun sélecteur). Propriétés `provider`, `source`
  /// (`gallery`/`camera`), `outcome` (`selected`/`cancelled`/`rejected` : ni
  /// image ni lisible, `error`), `duration_ms`.
  static const kycWebviewFileSelected = 'kyc_webview_file_selected';

  // Announcements
  /// Trajet créé. Propriétés : `corridor`, `available_kg`, `price_per_kg`,
  /// `is_draft`, `from_ai`, `currency`, `transport_mode`, `negotiable`,
  /// `payment_methods`, `pricing_mode`, `stops` (avion seulement).
  static const announcementCreated = 'announcement_created';

  /// Brouillon de trajet publié. Propriétés `announcement_id`, `currency`.
  static const announcementPublished = 'announcement_published';

  /// Trajet modifié. Propriétés `announcement_id`, `currency`.
  static const announcementUpdated = 'announcement_updated';

  /// Création, publication ou modification de trajet refusée. Propriétés
  /// `action`, `error_code` (`draft-limit-reached`, `pro-limit-reached`,
  /// `kyc-not-verified`, `unsupported`…), `is_draft`.
  static const announcementSubmitFailed = 'announcement_submit_failed';

  /// Modèle de trajet créé, modifié ou supprimé. Propriété `action`.
  static const tripTemplateSaved = 'trip_template_saved';

  /// Trajet récurrent créé, modifié ou supprimé. Propriété `action`.
  static const tripRecurrenceSaved = 'trip_recurrence_saved';
  static const announcementViewed = 'announcement_viewed';
  static const tripCreateStarted = 'trip_create_started';

  /// Parcours « Publier un trajet » en neuf écrans (1 trajet, 2 départ,
  /// 3 adresse de départ, 4 adresse d'arrivée, 5 kilos, 6 prix au kilo,
  /// 7 prix par article, 8 contenu, 9 récapitulatif) : écran affiché (`step`
  /// 1 à 9, `company`, `gp_pro`, `flow: wizard`), écran facultatif passé
  /// (`step` 7 « Non, c'est bon comme ça » ou 8 « Passer », `flow: wizard`)
  /// et choix d'une adresse de remise ou de retrait (`side`, `source`).
  static const tripCreateStepViewed = 'trip_create_step_viewed';
  static const tripCreateStepSkipped = 'trip_create_step_skipped';
  static const tripAddressOptionChosen = 'trip_address_option_chosen';

  /// Groupe du test A/B du parcours de création de trajet, émis une fois par
  /// session quand le flag `creation-trajet-etapes` répond. Propriété
  /// `variant` (`control` / `test`).
  static const tripWizardVariantAssigned = 'trip_wizard_variant_assigned';

  /// Brouillon local d'un formulaire de publication (trajet ou demande
  /// d'envoi), à n'importe quelle étape : enregistré, supprimé. La reprise
  /// se mesure par `publish_draft_chosen` (`choice: local`).
  static const formDraftSaved = 'form_draft_saved';
  static const formDraftDiscarded = 'form_draft_discarded';

  /// Aiguillage avant le formulaire de publication : engagements acceptés,
  /// feuille des brouillons montrée, choix fait dans cette feuille.
  static const publishCommitmentAccepted = 'publish_commitment_accepted';

  /// Liste des engagements lue jusqu'en bas : la case « J'ai lu… » se
  /// débloque. Mesure combien de personnes vont au bout avant de cocher.
  static const publishCommitmentsListRead = 'publish_commitments_list_read';
  static const publishDraftsSheetShown = 'publish_drafts_sheet_shown';
  static const publishDraftChosen = 'publish_draft_chosen';

  /// Vérification d'identité demandée au clic sur « Publier » (et non plus
  /// avant le formulaire) : feuille « Dernière étape » montrée (`role`,
  /// `kyc_status`), « Vérifier mon identité » touché (`role`), puis
  /// publication réussie après la vérification (`role`).
  static const publishKycGateShown = 'publish_kyc_gate_shown';
  static const publishKycGateVerifyTapped = 'publish_kyc_gate_verify_tapped';
  static const publishKycGateResumed = 'publish_kyc_gate_resumed';

  /// Trajet récurrent par dates précises : calendrier ouvert depuis l'écran
  /// de succès, série créée, modèle enregistré depuis le trajet.
  /// Bandeau de mise à jour douce (`recommended_build` de Remote Config) :
  /// affiché, lien vers le store touché, fermé.
  static const appUpdateBannerShown = 'app_update_banner_shown';
  static const appUpdateBannerTapped = 'app_update_banner_tapped';
  static const appUpdateBannerDismissed = 'app_update_banner_dismissed';

  static const tripSeriesOpened = 'trip_series_opened';
  static const tripSeriesCreated = 'trip_series_created';
  static const tripSeriesTemplateSaved = 'trip_series_template_saved';

  /// Récurrence choisie à l'étape 1 de la création d'un trajet.
  static const tripRecurrenceToggled = 'trip_recurrence_toggled';
  static const tripRecurrenceFrequencyChosen =
      'trip_recurrence_frequency_chosen';
  static const tripRecurrenceDatesCustomized =
      'trip_recurrence_dates_customized';

  /// « Continuer » touché avec des champs obligatoires vides (étapes 1 et 2
  /// de la création d'un trajet ; écrans 1 à 9 du parcours en étapes, avec
  /// `flow: wizard`), et pastille d'un champ manquant touchée.
  static const tripStepBlockedMissingFields =
      'trip_step_blocked_missing_fields';
  static const tripMissingFieldChipTapped = 'trip_missing_field_chip_tapped';

  /// Voyage à plusieurs étapes (FLUTTER-4D) : étape ajoutée au formulaire.
  static const tripLegAdded = 'trip_leg_added';
  static const tripHidden = 'trip_hidden';
  static const tripShown = 'trip_shown';
  static const tripCapacityIncreaseShown = 'trip_capacity_increase_shown';
  static const tripCapacityIncreased = 'trip_capacity_increased';
  static const tripCapacityIncreaseFailed = 'trip_capacity_increase_failed';

  /// Voyage à plusieurs étapes publié (toutes les étapes en une fois).
  static const tripGroupCreated = 'trip_group_created';

  // Bids
  static const bidSubmitted = 'bid_submitted';
  static const bidAccepted = 'bid_accepted';
  static const bidRejected = 'bid_rejected';
  static const bidPhotoAdded = 'bid_photo_added';
  static const bidPhotoRemoved = 'bid_photo_removed';
  static const bidPhotosViewed = 'bid_photos_viewed';
  static const reimbursementConditionsOpened =
      'reimbursement_conditions_opened';

  // Demande de kilos en quatre écrans (`CreateBidWizardCubit`)
  /// Écran du parcours affiché. Propriété `step` : 1 à 4.
  static const bidCreateStepViewed = 'bid_create_step_viewed';

  /// « Continuer » refusé faute d'un champ obligatoire, un événement par
  /// champ. Propriétés `step` (1 à 4) et `field` (nom de `CreateBidField`).
  /// Jamais de valeur saisie.
  static const bidCreateMissingField = 'bid_create_missing_field';

  // Signalements d'incident
  static const incidentPhotoAdded = 'incident_photo_added';
  static const incidentReported = 'incident_reported';

  // Payments
  //
  // Émis par `PaymentSheetBloc`, seul point de passage des paiements Stripe
  // (carte, Apple Pay / Google Pay, PayPal) : avant, `payment_succeeded`
  // partait de trois appelants avec `method: 'card'` écrit en dur, deux fois
  // pour `/payments/pay`, et `payment_failed` ne partait jamais. Propriétés
  // communes : `context` (`bid`, `trip_negotiation`, `negotiation`, `escrow`,
  // `wallet_topup`), `currency`, `amount_bracket` (voir
  // `analyticsAmountBracket`), et `method` (`wallet`/`paypal`/`card`) dès
  // qu'un moyen est choisi (`AnalyticsPaymentMethod` : `platform_pay` pour
  // Apple Pay / Google Pay). Jamais de montant exact.
  //
  // `payment_succeeded` / `payment_failed` couvrent TOUS les mouvements
  // d'argent lancés depuis l'app, pas seulement Stripe : mobile money d'un
  // colis, recharges (carte, mobile money, code), commission d'un accord en
  // espèces. Se lisent par `method` × `context`.

  /// Feuille de paiement ouverte et moyens résolus. Propriétés en plus :
  /// `wallet_available`, `paypal_available`.
  static const paymentSheetOpened = 'payment_sheet_opened';

  /// Tap sur un moyen de paiement, avant la confirmation Stripe.
  static const paymentInitiated = 'payment_initiated';

  /// Paiement autorisé par Stripe.
  static const paymentSucceeded = 'payment_succeeded';

  /// Annulation par l'utilisateur (feuille native fermée, 3DS abandonné).
  static const paymentCancelled = 'payment_cancelled';

  /// Échec. Propriété `reason` : `declined`, `authentication_failed` (3-D
  /// Secure), `sheet_unavailable`, `card_unavailable`, `generic`.
  static const paymentFailed = 'payment_failed';

  /// Biométrie ou PIN refusé avant un paiement (`requirePaymentAuth`).
  static const paymentAuthDenied = 'payment_auth_denied';

  /// Paiement mobile money en attente arrivé à expiration sans validation.
  /// Propriété `scope`.
  static const mobileMoneyExpired = 'mobile_money_expired';
  static const mobileMoneyAwaiting = 'mobile_money_awaiting';

  // Activation des versements (Stripe Connect). Sans eux, l'étape paiements de
  // l'inscription était une boîte noire : on voyait l'écran, jamais l'issue.
  static const connectOnboardingLinkOpened = 'connect_onboarding_link_opened';
  static const connectOnboardingCompleted = 'connect_onboarding_completed';
  static const connectOnboardingStillPending =
      'connect_onboarding_still_pending';
  static const connectOnboardingFailed = 'connect_onboarding_failed';

  /// Lien vers l'espace Stripe Express obtenu (« Changer de compte
  /// bancaire »). Propriété `source` (`payouts_screen`/`bank_payout_sheet`).
  static const bankAccountChangeLinkOpened = 'bank_account_change_link_opened';

  /// Lien vers l'espace Stripe Express refusé ou navigateur non ouvert.
  /// Propriétés `source`, `reason`, `error_code`.
  static const bankAccountChangeLinkFailed = 'bank_account_change_link_failed';

  /// Comptes de versement mobile money du voyageur : ajout, changement de
  /// numéro, retrait (propriétés `provider` = code opérateur, `accounts_count`
  /// = comptes restants après relecture). Jamais le numéro, même masqué.
  static const mobileMoneyPayoutAccountAdded =
      'mobile_money_payout_account_added';
  static const mobileMoneyPayoutAccountNumberChanged =
      'mobile_money_payout_account_number_changed';
  static const mobileMoneyPayoutAccountRemoved =
      'mobile_money_payout_account_removed';

  /// Écriture sur un compte de versement refusée par le back. Propriétés
  /// `action` (`added`/`number_changed`/`removed`) et `error_code`
  /// (`AppException.code`, `unknown` sinon).
  static const mobileMoneyPayoutAccountActionFailed =
      'mobile_money_payout_account_action_failed';

  /// Paiement mobile money d'un bid (pawaPay) : initiation d'un dépôt,
  /// séquestre atteint, dépôt refusé.
  static const mobileMoneyInitiated = 'mobile_money_initiated';
  static const mobileMoneyConfirmed = 'mobile_money_confirmed';
  static const mobileMoneyFailed = 'mobile_money_failed';

  /// Composant partagé « compte qui paie » (recharge, paiement d'un colis,
  /// versement). Toutes portent la propriété `flow` (`topup`...) et ne
  /// contiennent jamais de numéro.
  ///
  /// Pays choisi. Propriétés `country`, `available` (servi ou « Bientôt »).
  static const mobileMoneyCountrySelected = 'mobile_money_country_selected';

  /// Pays « Bientôt » affiché. Propriété `country`.
  static const mobileMoneyCountryUnavailableViewed =
      'mobile_money_country_unavailable_viewed';

  /// Opérateur remplacé par celui que pawaPay reconnaît sur le numéro.
  /// Propriétés `from`, `to` (codes opérateur).
  static const mobileMoneyOperatorAutoSwitched =
      'mobile_money_operator_auto_switched';

  /// Numéro reconnu sur un opérateur que ce paiement n'accepte pas.
  /// Propriété `operator` (code de l'opérateur détecté).
  static const mobileMoneyOperatorNotAllowed =
      'mobile_money_operator_not_allowed';

  /// Numéro refusé ou inconnu des opérateurs du pays.
  static const mobileMoneyNumberUnrecognized =
      'mobile_money_number_unrecognized';

  /// Bouton « Recharger par carte » touché depuis un pays « Bientôt ».
  /// Propriété `country`.
  static const mobileMoneySwitchToCardTapped =
      'mobile_money_switch_to_card_tapped';

  /// Fiche d'un trajet : l'opérateur mobile money habituel de l'expéditeur
  /// (dernier paiement ou dernière recharge réussis, gardé sur l'appareil)
  /// n'est pas accepté par le voyageur, l'encart « Vous payez d'habitude avec
  /// … » est affiché. Propriété `operator` (code opérateur pawaPay). Jamais le
  /// numéro.
  static const mobileMoneyHabitualOperatorNotAcceptedViewed =
      'mobile_money_habitual_operator_not_accepted_viewed';

  // Tracking / QR
  static const qrScanSuccess = 'qr_scan_success';

  /// Étape du parcours photo gardée dans la file hors ligne au lieu d'être
  /// envoyée : `reason` `no_network` (aucun réseau) ou `network_failure`
  /// (réseau affiché, envoi échoué faute de connexion), `scan_type`.
  static const qrScanQueued = 'qr_scan_queued';
  static const deliveryConfirmed = 'delivery_confirmed';

  // Onglet Suivi unifié (« Valider une étape » | « Suivre un colis »)
  /// Mode choisi par l'utilisateur (propriété `mode` : `valider`/`suivre`).
  static const suiviModeChanged = 'suivi_mode_changed';

  /// Segment « Envois / Réceptions » choisi en mode Suivre (FLUTTER-GQ).
  static const suiviSegmentChanged = 'suivi_segment_changed';

  /// Trajet affiché changé (propriété `source` : `picker`/`other_trip`).
  static const suiviTripChanged = 'suivi_trip_changed';

  /// QR Yadony lu depuis l'onglet (propriétés `mode`, `outcome` :
  /// `own_trip`/`other_trip`/`unknown`).
  static const suiviQrScanned = 'suivi_qr_scanned';

  /// Parcours d'un colis demandé en lecture seule (propriété `source` :
  /// `number`/`qr`/`my_shipments`).
  static const suiviTrackSubmitted = 'suivi_track_submitted';

  /// Étape envoyée (ou mise en file hors ligne) après le délai d'annulation
  /// (propriétés `step` : `DEPART`/`TRANSIT`, `method` : `qr`/`number`).
  static const suiviStepValidated = 'suivi_step_validated';

  /// Validation annulée pendant le délai, rien n'est envoyé (propriété
  /// `step`).
  static const suiviStepUndone = 'suivi_step_undone';

  /// Geste de la file hors ligne refusé pour de bon au rejeu (403
  /// `wrong-store`, `storekeeper-kyc-required`, 404) : retiré, signalé dans
  /// l'écran de la file. Propriétés `kind`, `error_code`.
  static const trackingQueueEntryBlocked = 'tracking_queue_entry_blocked';

  // Package Request
  /// Formulaire de demande d'envoi ouvert (création). Propriété `source` :
  /// `new`, `duplicate`, `draft`.
  static const packageRequestCreateStarted = 'package_request_create_started';

  /// Étape 1 ou 2 du formulaire validée. Propriétés `step`, `editing`, et
  /// `transport_mode`/`has_date` (étape 1) ou `parcel_size`/`categories_count`
  /// (étape 2). L'étape 3 se lit dans `package_request_created`.
  static const packageRequestStepCompleted = 'package_request_step_completed';

  /// Soumission refusée. Propriétés `error_code`, `is_draft`, `editing`.
  static const packageRequestSubmitFailed = 'package_request_submit_failed';

  /// Propriétés : `corridor`, `negotiable`, `payment_methods`, `from_ai`,
  /// `is_draft`, `currency`, `budget_bracket`, `transport_mode`,
  /// `parcel_size`, `has_photos`, `has_promo_code`.
  static const packageRequestCreated = 'package_request_created';
  static const packageRequestUpdated = 'package_request_updated';

  /// Brouillon publié (DRAFT → OPEN) depuis le bouton « Publier » de la
  /// barre fixe de « Ma demande » (écran ou sheet).
  static const packageRequestPublished = 'package_request_published';

  /// Demande retirée de la circulation sans l'annuler (OPEN → DRAFT), avant
  /// la première offre, depuis l'entrée « Dépublier » du menu « … » de « Ma
  /// demande ».
  static const packageRequestUnpublished = 'package_request_unpublished';

  /// Partage texte de la demande depuis la barre fixe de « Ma demande ».
  static const packageRequestShared = 'package_request_shared';

  /// Annulation confirmée par le serveur depuis le menu « … » de « Ma demande ».
  static const packageRequestCancelled = 'package_request_cancelled';

  /// Invitation d'un voyageur sur l'axe (propriété `outcome` : sent / already_sent).
  static const packageRequestTravelerInvited =
      'package_request_traveler_invited';

  /// Ouverture du menu « … » de « Ma demande ».
  static const packageRequestMenuOpened = 'package_request_menu_opened';

  /// Ouverture du formulaire pré-rempli depuis une demande existante
  /// (propriété `source` : duplicate / similar / republish).
  static const packageRequestDuplicateStarted =
      'package_request_duplicate_started';
  static const packageRequestPhotoAdded = 'package_request_photo_added';
  static const packageRequestPhotoRemoved = 'package_request_photo_removed';
  static const packageRequestDetailOpened = 'package_request_detail_opened';
  static const packageRequestReported = 'package_request_reported';

  /// Ligne expéditeur de la fiche publique d'une demande tapée (FLUTTER-GF).
  static const packageRequestSenderOpened = 'package_request_sender_opened';

  /// Photo du carrousel d'une demande touchée : galerie plein écran ouverte.
  static const packageRequestPhotosViewed = 'package_request_photos_viewed';
  static const packageRequestSearched = 'package_request_searched';
  static const negotiationOfferMade = 'negotiation_offer_made';

  /// Étape de la feuille « Faire une offre » affichée (`trip` / `price` /
  /// `recap`) : mesure où le voyageur abandonne le parcours en trois étapes.
  static const makeOfferStepViewed = 'make_offer_step_viewed';
  static const negotiationOfferAccepted = 'negotiation_offer_accepted';

  /// Négociation terminée par l'une des parties ("end negotiation").
  /// Terminal, comme un rejet. Pas de propriétés (aucune PII).
  static const negotiationCancelled = 'negotiation_cancelled';

  /// Relance (nudge) envoyée par une partie à l'autre sur un thread de
  /// négociation. Pas de propriétés (aucune PII).
  static const negotiationNudgeSent = 'negotiation_nudge_sent';

  /// Le voyageur a réglé la commission Yadony d'un accord conclu en espèces
  /// (directement ou après authentification 3DS), scellant l'accord.
  /// Propriété `thread_id` (identifiant technique, pas de PII).
  static const negotiationCommissionSettled = 'negotiation_commission_settled';

  /// Le voyageur a explicitement renoncé à régler la commission : la
  /// demande est libérée immédiatement pour un autre voyageur. Pas de
  /// propriétés (aucune PII).
  static const negotiationCommissionDeclined =
      'negotiation_commission_declined';

  /// Commission d'un accord en espèces (offre ou fil de négociation) : le
  /// voyageur choisit de payer le complément depuis un autre portefeuille,
  /// converti au taux du jour (FLUTTER-CG). Propriétés `currency` (code ISO
  /// du portefeuille choisi) et `context` (`bid`/`negotiation`/
  /// `bid_supplement`). Jamais de
  /// montant ni de solde.
  static const commissionFundingCurrencyChosen =
      'commission_funding_currency_chosen';
  static const firmPriceTaken = 'firm_price_taken';
  static const paymentMethodSelected = 'payment_method_selected';

  /// `/checkout` d'un fil de négociation colis accepté par le serveur : la
  /// mise en relation est payée (carte) ou réglée en espèces. Propriétés
  /// `thread_id`, `payment_method` (`card`/`cash`), `currency`. Le paiement
  /// Stripe lui-même est compté par `payment_succeeded`.
  static const negotiationCheckoutCompleted = 'negotiation_checkout_completed';

  /// `/checkout` refusé par le serveur alors que le paiement Stripe a pu
  /// aboutir : sans cet événement, l'utilisateur payé mais non confirmé
  /// disparaissait du tunnel. Propriétés `thread_id`, `error_code`.
  static const negotiationCheckoutFailed = 'negotiation_checkout_failed';

  // Négociation colis ↔ voyageur. Tous les événements du fil portent
  // `thread_id`, `request_id`, `round` (tours déjà joués) et `currency` (devise
  // du fil) pour relier offre → acceptation → trajet → paiement.

  /// Offre refusée (côté colis). Propriété `has_reason`, jamais le motif.
  static const negotiationOfferRejected = 'negotiation_offer_rejected';

  /// Trajet lié au fil. Propriété `mode` : `existing`, `changed`,
  /// `dedicated` ; `payment_method` quand il est choisi à cette étape.
  static const negotiationTripLinked = 'negotiation_trip_linked';

  /// L'expéditeur refuse le trajet proposé par le voyageur.
  static const negotiationTripRefused = 'negotiation_trip_refused';

  /// Dépôt mobile money en vol annulé par l'expéditeur.
  static const negotiationDepositCancelled = 'negotiation_deposit_cancelled';

  /// Action de négociation en échec. Propriétés `action` (`start`,
  /// `counter`, `accept`, `reject`, `refuse_trip`, `trip_link_<mode>`),
  /// `error_code`, `thread_id`.
  static const negotiationActionFailed = 'negotiation_action_failed';

  /// Règlement de la commission d'un accord en espèces en échec. Propriétés
  /// `thread_id`, `method` (`wallet_balance`/`card`), `reason`
  /// (`server_refused`, `authentication_failed`, `insufficient_balance`,
  /// `declined`), `error_code`. Doublé d'un `payment_failed`
  /// (`context: commission`).
  static const negotiationCommissionFailed = 'negotiation_commission_failed';

  /// Traveler blocked at trip-linking because no payment method they can
  /// honor overlaps the sender's accepted set (422 `payment-method/*`).
  /// Property `reason`: `no_card` / `no_cash_funds` / `none`.
  static const tripLinkPaymentBlocked = 'trip_link_payment_blocked';

  // Messaging
  static const conversationOpened = 'conversation_opened';
  static const messageSent = 'message_sent';

  /// Photo envoyée dans le chat, acceptée par le back (FLUTTER-B4).
  static const chatPhotoSent = 'chat_photo_sent';

  /// Envoi de photo refusé ou échoué (propriété `reason` : `notAllowed` /
  /// `rateLimited` / `invalid` / `other`).
  static const chatPhotoFailed = 'chat_photo_failed';

  /// Message vocal envoyé dans le chat, accepté par le back (YADO-2249).
  /// Propriété `duration_s` (secondes, entier).
  static const chatVoiceSent = 'chat_voice_sent';

  /// Envoi de vocal refusé ou échoué (propriété `reason` : `notAllowed` /
  /// `rateLimited` / `invalid` / `other`).
  static const chatVoiceFailed = 'chat_voice_failed';

  /// Enregistrement d'un vocal lancé (micro autorisé, enregistrement démarré).
  static const chatVoiceRecordStarted = 'chat_voice_record_started';

  /// Enregistrement abandonné sans envoi (propriété `reason` : `user`
  /// corbeille / `too_short` moins d'une seconde / `background` app passée en
  /// arrière-plan / `interrupted` micro repris par le système).
  static const chatVoiceRecordCancelled = 'chat_voice_record_cancelled';

  /// Micro refusé au lancement d'un enregistrement (propriété `permanent` :
  /// refus définitif, seul le réglage du téléphone le rend).
  static const chatVoicePermissionDenied = 'chat_voice_permission_denied';

  /// Lecture d'un vocal reçu ou envoyé lancée.
  static const chatVoicePlayed = 'chat_voice_played';

  /// Message texte modifié / supprimé par son auteur, confirmé par le serveur
  /// (FLUTTER-MG). Aucune propriété : jamais le contenu.
  static const messageEdited = 'message_edited';
  static const messageDeleted = 'message_deleted';

  /// Modification ou suppression refusée ou échouée. Propriétés `action`
  /// (`edit` / `delete`) et `reason` (`MessageEditFailure.name`).
  static const messageEditFailed = 'message_edit_failed';

  /// Question avant réservation : conversation ouverte (ou rouverte) depuis
  /// la tuile « Poser une question » de la feuille d'un trajet
  /// (`AskQuestionCubit`).
  static const inquiryOpened = 'inquiry_opened';

  /// Ouverture d'une question impossible (`AskQuestionCubit`). Propriété
  /// `error_code` : `auth-required` (visiteur), `kyc-required`,
  /// `announcement-not-found`, `inquiry-announcement-closed`,
  /// `inquiry-unsupported` (back pas encore déployé : 405, ou 404 sans code),
  /// code métier du back, ou `unknown`.
  static const inquiryOpenFailed = 'inquiry_open_failed';

  /// Le demandeur vient d'envoyer son dernier message autorisé avant
  /// réservation : le composeur se verrouille (`ChatBloc`). Propriété
  /// `limit`. Une fois par message, jamais au refus local qui suit.
  static const inquiryLimitReached = 'inquiry_limit_reached';

  /// « Faire une demande » touché dans un fil de questions (`ChatBloc`, la
  /// fiche du trajet s'ouvre). Propriété `source` : `card` (carte « Prêt à
  /// réserver ? ») / `lock` (barre du plafond atteint).
  static const inquiryBookingTapped = 'inquiry_booking_tapped';
  static const conversationCallInitiated = 'conversation_call_initiated';
  // Appels audio Yadony (Stream Video).
  static const callModeChosen = 'call_mode_chosen';

  /// Icône d'appel touchée par un compte non vérifié : la feuille de
  /// vérification d'identité s'ouvre (`ChatScreen._onCallTapped`). Propriété
  /// `kyc_status` : `NOT_STARTED` / `PENDING` / `REJECTED`.
  static const callKycPromptShown = 'call_kyc_prompt_shown';
  static const callStarted = 'call_started';
  static const callConnected = 'call_connected';
  static const callEnded = 'call_ended';
  static const callFailed = 'call_failed';
  static const callIncomingAccepted = 'call_incoming_accepted';

  /// Feuille « Ne manquez aucun appel » montrée (une fois) à l'ouverture d'une
  /// conversation avec appel Yadony. Propriété `kind` :
  /// `full_screen_intent` / `manufacturer`.
  static const callLockScreenPromptShown = 'call_lock_screen_prompt_shown';

  /// Réglage système ouvert pour afficher les appels écran verrouillé.
  /// Propriétés `kind` et `source` (`prompt` / `settings`).
  static const callLockScreenSettingsOpened =
      'call_lock_screen_settings_opened';
  static const messageBlocked = 'message_blocked';

  /// Notifications d'une conversation coupées / réactivées, confirmé par le
  /// serveur. Propriété `source` : `chat` (menu ⋯) / `list` (volet glissant).
  static const conversationNotificationsMuted =
      'conversation_notifications_muted';
  static const conversationNotificationsUnmuted =
      'conversation_notifications_unmuted';

  /// Mode sélection ouvert par un appui long (FLUTTER-M4). Propriété
  /// `source` : `list` / `archives`.
  static const conversationSelectionStarted = 'conversation_selection_started';

  /// Actions groupées confirmées par le serveur. Propriétés `count` (fils
  /// traités) et `failed` (refusés) ; `undo` (bool) pour le désarchivage.
  static const conversationsBatchArchived = 'conversations_batch_archived';
  static const conversationsBatchUnarchived = 'conversations_batch_unarchived';
  static const conversationsBatchDeleted = 'conversations_batch_deleted';

  // Wallet
  // Recharges du solde. Propriété `method` : `card`, `mobile_money`,
  // `voucher` (code). Chaque issue est doublée d'un `payment_succeeded` /
  // `payment_failed` (`context: wallet_topup`) ; la carte l'a via la feuille
  // de paiement.

  /// Écran de montant ouvert. Propriété `method`.
  static const walletTopupStarted = 'wallet_topup_started';

  /// Recharge payée. Propriétés `method`, `currency`, `amount_bracket`,
  /// `provider` (mobile money). Partait avant à la création du PaymentIntent.
  static const walletTopupCompleted = 'wallet_topup_completed';

  /// Recharge en échec. Propriétés `method`, `reason` (`intent_failed`,
  /// `initiate_failed`, `declined`, `code_rejected`), `error_code` (pour un
  /// refus mobile money : code Yadony du back, ex. `insufficient-balance`),
  /// `currency`, `provider`.
  static const walletTopupFailed = 'wallet_topup_failed';

  /// Recharge mobile money encore ouverte abandonnée par « Payer avec un
  /// autre numéro » (proposé après l'échéance), jamais en quittant
  /// l'attente (voir [walletTopupAwaitingClosed]).
  static const walletTopupCancelled = 'wallet_topup_cancelled';

  /// Recharge mobile money initiée (dépôt pawaPay lancé, avant confirmation).
  /// Propriétés `provider` et `currency` uniquement : jamais le montant, ni
  /// le numéro de téléphone (même masqué).
  static const walletTopupMobileMoneyInitiated =
      'wallet_topup_mobile_money_initiated';

  /// Recharge mobile money confirmée (portefeuille crédité), une seule fois
  /// par recharge. Mêmes propriétés que [walletTopupMobileMoneyInitiated].
  static const walletTopupMobileMoneyConfirmed =
      'wallet_topup_mobile_money_confirmed';

  /// Écran d'attente mobile money quitté (✕, retour système) sans abandonner
  /// la recharge. Propriété `remaining_s` : secondes restantes avant
  /// l'échéance (0 une fois passée).
  static const walletTopupAwaitingClosed = 'wallet_topup_awaiting_closed';

  /// Recharge mobile money encore ouverte reprise à l'ouverture de l'écran
  /// Recharger. Propriétés `provider` et `currency`.
  static const walletTopupResumed = 'wallet_topup_resumed';

  // Ratings
  static const ratingSubmitted = 'rating_submitted';

  /// File d'avis après livraison ouverte avec au moins un avis à donner
  /// (`RatingQueueBloc`). Propriétés `source`, `count`.
  static const ratingQueueShown = 'rating_queue_shown';

  /// « Plus tard » touché dans la file d'avis. Propriété `remaining` (avis
  /// restant à donner, celui en cours compris).
  static const ratingSnoozed = 'rating_snoozed';

  /// Fenêtre native d'avis Store demandée après une note de 4 ou 5 étoiles
  /// donnée à l'autre partie (`StoreReviewService.requestAfterRating`).
  /// Propriétés `stars`, `role_rated`. Le système peut ne rien afficher.
  static const storeReviewRequested = 'store_review_requested';

  /// Fiche Google Play / App Store ouverte pour laisser un avis
  /// (`StoreReviewService.openStoreListing`). Propriété `source`.
  static const storeListingOpened = 'store_listing_opened';

  // Cancellations
  static const cancellationInitiated = 'cancellation_initiated';
  static const bidCancelled = 'bid_cancelled';
  static const bidCancelledBeforePayment = 'bid_cancelled_before_payment';

  /// Colis non conforme refusé par le voyageur à la remise
  /// (`POST /bids/{id}/refuse-parcel`), confirmé par le serveur. Propriétés
  /// `reason` (code fermé de [ParcelRefusalReason]), `status` (statut avant
  /// le refus), `payment_method`. Jamais le détail saisi.
  static const parcelRefused = 'parcel_refused';

  /// Refus du colis impossible (photo non envoyée, statut changé, trajet
  /// parti). Propriétés `reason`, `error_code`.
  static const parcelRefusalFailed = 'parcel_refusal_failed';

  // Supplément de prix à la remise (`/bids/{bidId}/supplements`). Jamais le
  // montant exact (tranche `amount_bracket` + `currency`), jamais le texte du
  // motif.

  /// Feuille « Demander un supplément » ouverte et ses options chargées.
  /// Propriétés `payment_method` (moyen de paiement du colis), `status`.
  static const bidSupplementSheetOpened = 'bid_supplement_sheet_opened';

  /// Demande de supplément créée par le serveur. Propriétés `reason`
  /// (`grid_item`/`extra_weight`/`other`), `suggestion`
  /// (`grid_item`/`kg`/`custom`), `amount_bracket`, `currency`,
  /// `payment_method`, et en espèces `commission_source` (`wallet`/`card`).
  static const bidSupplementRequested = 'bid_supplement_requested';

  /// Demande impossible (photo non envoyée, montant hors bornes, départ trop
  /// proche…). Propriétés `reason`, `error_code`.
  static const bidSupplementRequestFailed = 'bid_supplement_request_failed';

  /// Le voyageur retire sa demande, confirmé par le serveur.
  static const bidSupplementWithdrawn = 'bid_supplement_withdrawn';

  /// Encart du supplément affiché dans le détail d'envoi, une fois par
  /// écran. Propriétés `role` (`sender`/`traveler`), `status`. Côté voyageur,
  /// des frais à valider sont la tuile « Supplément de prix » de « À traiter » :
  /// l'événement part à l'affichage de la tuile, avec `surface: tile`, une
  /// fois par demande et statut de la demande (jamais à l'ouverture du sheet).
  static const bidSupplementViewed = 'bid_supplement_viewed';

  /// L'expéditeur refuse le supplément, confirmé par le serveur. Propriété
  /// `payment_method`.
  static const bidSupplementDeclined = 'bid_supplement_declined';

  /// Retrait ou refus impossible. Propriétés `action`
  /// (`withdraw`/`decline`/`pay`/`confirm_payment`), `error_code`.
  static const bidSupplementActionFailed = 'bid_supplement_action_failed';

  /// L'expéditeur lance le paiement du supplément : le serveur a accepté et
  /// rendu un PaymentIntent. Propriétés `method` (`card`), `currency`,
  /// `amount_bracket`. Le paiement lui-même est tracé par la feuille
  /// (`payment_*`, `context: bid_supplement`).
  static const bidSupplementPaymentStarted = 'bid_supplement_payment_started';

  /// Colis payé en espèces : l'expéditeur accepte le supplément et s'engage à
  /// remettre le complément en main propre (`POST …/accept`, rail `CASH`).
  /// Propriétés `amount_bracket`, `currency`. Aucun argent ne passe par
  /// l'app : pas de `payment_succeeded`.
  static const bidSupplementCashAccepted = 'bid_supplement_cash_accepted';

  /// Colis payé en espèces : le voyageur relance depuis l'encart la
  /// validation de la commission d'une demande en attente (3DS abandonnée,
  /// débit sans réponse). Propriété `outcome` : `proposed` (demande partie à
  /// l'expéditeur), `pending` (encore en attente), `failed`.
  static const bidSupplementCommissionResumed =
      'bid_supplement_commission_resumed';

  /// Scan de remise refusé par le serveur (409
  /// `handover-supplement-pending`) : un supplément attend la réponse de
  /// l'expéditeur. Propriété `channel` (`direct`/`offline`).
  static const handoverBlockedSupplement = 'handover_blocked_supplement';

  // Modification d'un colis accepté (`/bids/{bidId}/amendments`). Jamais le
  // montant exact (tranche `amount_bracket` + `currency`).

  /// Feuille « Modifier mon colis » ouverte.
  /// Propriété `rails_count` (moyens de paiement proposés).
  static const bidAmendmentSheetOpened = 'bid_amendment_sheet_opened';

  /// Demande de modification créée par le serveur.
  /// Propriétés `method` (`card`/`mobile_money`/`cash`), `added_kg`, `items_count`, `amount_bracket`, `currency`.
  static const bidAmendmentRequested = 'bid_amendment_requested';

  /// Demande impossible.
  /// Propriété `error_code`.
  static const bidAmendmentRequestFailed = 'bid_amendment_request_failed';

  /// Encart de la modification affiché dans le détail d'envoi, une fois par écran.
  /// Propriétés `role` (`sender`/`traveler`), `status`. Côté expéditeur, une
  /// demande où il a un geste à faire est la tuile « Modification du colis »
  /// de « À traiter » : l'événement part à l'affichage de la tuile, avec
  /// `surface: tile`, une fois par demande et statut de la demande (jamais à
  /// l'ouverture du sheet).
  static const bidAmendmentViewed = 'bid_amendment_viewed';

  /// L'expéditeur annule sa demande, confirmé par le serveur.
  /// Aucune propriété.
  static const bidAmendmentCancelled = 'bid_amendment_cancelled';

  /// Le voyageur accepte la modification, confirmé par le serveur.
  /// Propriétés `method`, et en espèces `commission_source` (`wallet`/`card`).
  static const bidAmendmentAccepted = 'bid_amendment_accepted';

  /// Le voyageur refuse la modification.
  /// Propriété `method`.
  static const bidAmendmentDeclined = 'bid_amendment_declined';

  /// Le voyageur déclare ne pas avoir apporté le complément d'une modification acceptée.
  /// Propriété `method`.
  static const bidAmendmentNotBrought = 'bid_amendment_not_brought';

  /// Action impossible.
  /// Propriétés `action` (`cancel`/`accept`/`decline`/`not_brought`/`confirm_authorization`/`confirm_commission`), `error_code`.
  static const bidAmendmentActionFailed = 'bid_amendment_action_failed';

  /// Le paiement de la modification démarre (autorisation carte ou dépôt mobile money).
  /// Propriété `method`.
  /// Le paiement lui-même est tracé en `payment_*` (`context: bid_amendment`).
  static const bidAmendmentPaymentStarted = 'bid_amendment_payment_started';

  /// Scan de remise refusé par le serveur (409 `handover-amendment-pending`) : une modification attend le voyageur.
  /// Propriété `channel` (`direct`/`offline`).
  static const handoverBlockedAmendment = 'handover_blocked_amendment';

  /// Scan de remise refusé par le serveur (409
  /// `handover-sender-noshow-pending`) : la déclaration d'absence de
  /// l'expéditeur est contestée ou confirmée, l'équipe tranche.
  /// Propriété `channel` (`direct`/`offline`).
  static const handoverBlockedSenderNoShow = 'handover_blocked_sender_noshow';
  static const rematchAccepted = 'rematch_accepted';
  static const rematchAlternativesOpened = 'rematch_alternatives_opened';
  static const noShowReportedBySender = 'no_show_reported_by_sender';
  static const noShowReportedByTraveler = 'no_show_reported_by_traveler';
  static const deliveryNoShowReportedByTraveler =
      'delivery_no_show_reported_by_traveler';
  static const deliveryNoShowReportedBySender =
      'delivery_no_show_reported_by_sender';
  static const deliveryNoShowContested = 'delivery_no_show_contested';

  /// FLUTTER-E2 : l'expéditeur fixe un nouveau rendez-vous pendant la garde.
  static const deliveryRetryAppointmentSet = 'delivery_retry_appointment_set';
  // Annulation après remise (D5/D6/D7)
  static const cancelAfterHandoverInitiated = 'cancel_after_handover_initiated';
  static const returnCodeViewed = 'return_code_viewed';
  static const returnCodeEntryOpened = 'return_code_entry_opened';
  static const returnConfirmed = 'return_confirmed';

  /// Aperçu des frais d'annulation de l'expéditeur illisible à l'ouverture du
  /// dialogue d'annulation ou de la feuille « Confirmer votre absence »
  /// (`stage: load`) ou à sa relecture avant de confirmer (`stage: refresh`).
  /// Propriété `error_code` (`AppException.code`, `TIMEOUT`, `invalid_payload`
  /// pour un corps illisible ou incohérent, `unknown`). Jamais sur un 404
  /// (back antérieur à la route).
  static const cancellationFeePreviewFailed = 'cancellation_fee_preview_failed';

  /// État public des frais d'annulation (`GET /config/cancellation-fee`)
  /// illisible : les textes restent ceux d'avant la fonction. Propriété
  /// `error_code` (`AppException.code`, `TIMEOUT`, `invalid_payload`,
  /// `unknown`). Jamais sur un 404 (back antérieur à la route).
  static const cancellationFeeConfigFailed = 'cancellation_fee_config_failed';

  /// Feuille « Barème des frais d'annulation » ouverte depuis la ligne
  /// d'information au-dessus du bouton de paiement (propriété `source` :
  /// `bid_checkout`). Jamais de montant.
  static const cancellationFeeScaleOpened = 'cancellation_fee_scale_opened';

  // Profile
  static const upgradeToProStarted = 'upgrade_to_pro_started';
  static const profilePhotoUpdated = 'profile_photo_updated';
  static const profileAboutUpdated = 'profile_about_updated';
  static const publicReviewsOpened = 'public_reviews_opened';
  static const reviewsFiltered = 'reviews_filtered';
  static const faqQuestionOpened = 'faq_question_opened';
  static const faqContactRequested = 'faq_contact_requested';

  /// Ticket support créé avec succès (propriété `category` : énumération
  /// fermée backend, jamais le sujet ni le message).
  static const supportTicketCreated = 'support_ticket_created';

  /// Écran support ouvert avec une demande préremplie (`SupportTicketDraft`),
  /// avant toute saisie. Propriété `origin` : écran d'où vient la demande
  /// (`team_cancelled_parcel`, `phone_already_used`, `email_change`). Jamais
  /// le sujet ni le message.
  static const supportDraftOpened = 'support_draft_opened';
  static const supportWhatsappCardShown = 'support_whatsapp_card_shown';
  static const supportWhatsappOpened = 'support_whatsapp_opened';
  static const supportContactFallbackAction = 'support_contact_fallback_action';

  /// Message utilisateur envoyé dans un ticket support existant. Aucune
  /// propriété : le contenu ne part jamais dans l'analytics.
  static const supportTicketMessageSent = 'support_ticket_message_sent';
  static const supportTicketHidden = 'support_ticket_hidden';

  /// Demande fermée par l'utilisateur, confirmée par le serveur. Aucune
  /// propriété.
  static const supportTicketClosed = 'support_ticket_closed';

  /// Image jointe à un message support uploadée avec succès. Aucune propriété
  /// (ni chemin, ni taille, ni contenu — PII).
  static const supportAttachmentAdded = 'support_attachment_added';

  // Assistant IA (bulle in-app). Aucun texte de question ou de réponse ne
  // part jamais dans les properties.
  /// Bulle de l'assistant ouverte.
  static const assistantOpened = 'assistant_opened';

  /// Question envoyée au back.
  static const assistantQuestionAsked = 'assistant_question_asked';

  /// Réponse reçue du back.
  static const assistantAnswerReceived = 'assistant_answer_received';

  /// Bouton d'action d'une réponse touché.
  static const assistantActionTapped = 'assistant_action_tapped';

  /// Action proposée sans écran correspondant dans l'app.
  static const assistantActionUnmatched = 'assistant_action_unmatched';

  /// Retour donné sur une réponse.
  static const assistantFeedback = 'assistant_feedback';

  /// Demande de transfert vers le support humain.
  static const assistantEscalated = 'assistant_escalated';

  /// Quota quotidien atteint.
  static const assistantQuotaReached = 'assistant_quota_reached';

  /// Explication de l'écran d'origine affichée à l'ouverture de l'assistant.
  static const assistantScreenExplained = 'assistant_screen_explained';

  /// Assistant ouvert depuis un écran qu'aucune fiche n'explique encore.
  static const assistantScreenUnexplained = 'assistant_screen_unexplained';

  /// Avertissement d'approche de la limite quotidienne affiché sous une réponse.
  static const assistantQuotaWarningShown = 'assistant_quota_warning_shown';

  /// Colis proposés au choix sous une réponse (question sur l'un des siens).
  static const assistantParcelChoicesShown = 'assistant_parcel_choices_shown';

  /// Colis touché parmi ceux proposés : la question est reposée pour lui.
  static const assistantParcelChosen = 'assistant_parcel_chosen';

  /// Bulle de l'assistant allumée ou éteinte dans Réglages (propriété
  /// `enabled`).
  static const assistantBubbleToggled = 'assistant_bubble_toggled';

  /// Mascotte sortie de la bulle pour saluer (propriété `count` : numéro du
  /// passage depuis le début, de 1 à 5).
  static const assistantMascotteShown = 'assistant_mascotte_shown';

  /// Mascotte ou sa phrase touchée : l'assistant s'ouvre.
  static const assistantMascotteTapped = 'assistant_mascotte_tapped';

  // ── Formulaires remplis par l'IA (trajet, demande d'envoi) ─────────────────
  // Propriété `kind` sur chacun : `trip` ou `package_request`. Jamais le texte
  // saisi ou dicté.

  /// Feuille « Créer avec l'IA » ouverte.
  static const aiFormDraftOpened = 'ai_form_draft_opened';

  /// Un tour a été envoyé depuis la dictée (et non le clavier).
  static const aiFormDraftVoiceUsed = 'ai_form_draft_voice_used';

  /// Réponse reçue pour un tour. Propriétés `turns`, `missing_count`.
  static const aiFormDraftTurn = 'ai_form_draft_turn';

  /// Tout est compris (ou limite de tours). Propriétés `turns`, `turn_limit`.
  static const aiFormDraftReady = 'ai_form_draft_ready';

  /// « Remplir le formulaire » touché. Propriété `fields_count`.
  static const aiFormDraftApplied = 'ai_form_draft_applied';

  /// Aucun fournisseur n'a répondu, ou l'assistant est éteint en cours de route.
  static const aiFormDraftDegraded = 'ai_form_draft_degraded';

  /// Quota quotidien des formulaires atteint (HTTP 429).
  static const aiFormDraftQuotaExceeded = 'ai_form_draft_quota_exceeded';

  // ── Accord avant l'envoi à une IA tierce (Apple 5.1.2(i)) ──────────────────
  // Propriété `entry` : `assistant`, `form_trip` ou `form_package_request`.

  /// Feuille d'accord affichée avant le premier usage de l'IA.
  static const aiConsentShown = 'ai_consent_shown';

  /// Réponse à cette feuille. Propriété `granted` (fermer la feuille = refus).
  static const aiConsentAnswered = 'ai_consent_answered';

  static const helpCenterOpened = 'help_center_opened';
  static const helpTutorialOpened = 'help_tutorial_opened';
  static const helpTutorialPlayStarted = 'help_tutorial_play_started';
  static const helpTutorialCompleted = 'help_tutorial_completed';
  static const helpTutorialExternalOpened = 'help_tutorial_external_opened';
  static const helpSocialLinkOpened = 'help_social_link_opened';
  static const helpYoutubeSubscribeTapped = 'help_youtube_subscribe_tapped';
  static const helpConfigLoadFailed = 'help_config_load_failed';

  // Billing (abonnement PRO)
  static const proSubscriptionViewed = 'pro_subscription_viewed';
  static const proPortalOpened = 'pro_portal_opened';
  static const proPortalOpenFailed = 'pro_portal_open_failed';

  /// `DELETE /auth/me/upgrade-to-pro` refusé en `409`
  /// `active-stripe-subscription` : l'abonnement Stripe est encore actif, la
  /// résiliation passe par le portail web. Câblé dans
  /// `UpgradeToProBloc._onDowngrade`, aucune propriété (ni identifiant, ni
  /// message serveur).
  static const proDowngradeBlocked = 'pro_downgrade_blocked';

  // Referral
  static const referralShared = 'referral_shared';

  /// Récompense de parrainage choisie (propriété `choice` :
  /// `WALLET_CREDIT` / `DISCOUNT_CODE`).
  static const referralRewardChosen = 'referral_reward_chosen';

  /// Lien d'invitation `yadony://referral?code=…` ouvert dans l'app.
  static const referralLinkOpened = 'referral_link_opened';

  /// Code du lien d'invitation appliqué tout seul après une inscription
  /// (propriété `outcome` : `applied` / `rejected`, jamais le code).
  static const referralAutoApplied = 'referral_auto_applied';

  // Écran « Parrainage » de l'inscription (après « Faisons connaissance »).
  // Aucune propriété ne porte le code saisi.

  /// Écran Parrainage affiché à l'inscription.
  static const referralSignupViewed = 'referral_signup_viewed';

  /// Code saisi à l'inscription accepté par le serveur.
  static const referralSignupApplied = 'referral_signup_applied';

  /// Code saisi à l'inscription refusé (propriété `error_code` : code
  /// d'erreur du serveur, ou `unknown`).
  static const referralSignupRejected = 'referral_signup_rejected';

  /// « Passer » touché sur l'écran Parrainage de l'inscription.
  static const referralSignupSkipped = 'referral_signup_skipped';

  /// Bouton « Ouvrir Yadony » d'un e-mail de notification ouvert dans l'app
  /// (lien universel `https://yadony.com/ouvrir?type=…` ou
  /// `yadony://open?type=…`). Propriétés `type` (type de notification) et
  /// `resolved` (un écran correspond).
  static const emailLinkOpened = 'email_link_opened';

  // Settings
  static const analyticsConsentChanged = 'analytics_consent_changed';
  static const accountDeletionRequested = 'account_deletion_requested';
  static const walletRefundRequested = 'wallet_refund_requested';

  /// Demande de remboursement du solde refusée. Propriétés `source`,
  /// `currency` (depuis le portefeuille), `error_code`.
  static const walletRefundFailed = 'wallet_refund_failed';

  /// Devise choisie dans la sheet « Quelle devise rembourser ? » quand
  /// plusieurs devises sont remboursables. Propriété `currency` uniquement.
  static const walletRefundCurrencyChosen = 'wallet_refund_currency_chosen';

  /// Ligne de l'historique du solde liée à un colis touchée (FLUTTER-QP) :
  /// la fiche du colis s'ouvre. Propriété `type` : code serveur de la ligne
  /// (`COMMISSION_DEDUCTED`, `REFUND`, `BID_PAYMENT`...). Ni montant ni
  /// identifiant.
  static const walletTxParcelOpened = 'wallet_tx_parcel_opened';

  /// Changement de portefeuille actif depuis l'écran Portefeuille
  /// (FLUTTER-8F). Propriétés `from` et `to` : codes devise, aucun montant.
  static const walletActiveCurrencySwitched = 'wallet_active_currency_switched';

  /// Écran « Mon argent » chargé (FLUTTER-HV), une fois par ouverture.
  /// Propriétés `traveler_items`, `sender_items` (nombres de colis listés) et
  /// `legacy_backend` (back sans l'aperçu : soldes seuls). Aucun montant.
  static const moneyOverviewViewed = 'money_overview_viewed';
  static const moneyTripsViewed = 'money_trips_viewed';
  static const phoneVisibilityToggled = 'phone_visibility_toggled';
  static const userBlocked = 'user_blocked';
  static const userUnblocked = 'user_unblocked';

  // Envois
  static const shipmentFilterApplied = 'shipment_filter_applied';
  static const shipmentNewRequestOpened = 'shipment_new_request_opened';

  // Trajets (Mes trajets)
  static const tripFilterApplied = 'trip_filter_applied';

  /// Bouton « Modifier mon pays de résidence » de `ConnectUnavailableView`
  /// (onboarding Connect et « Recevoir mes paiements ») : mène à Réglages ›
  /// Préférences quand le pays de résidence déclaré n'est pas couvert par
  /// Stripe ou n'est pas renseigné. Propriété `country_set` (bool).
  static const connectUnavailableChangeCountryTapped =
      'connect_unavailable_change_country_tapped';

  /// Pays de résidence changé et enregistré par le serveur depuis Réglages ›
  /// Préférences (`BusinessPrefsBloc._onCountry`). Propriété
  /// `reset_payout_setup` (bool) : le changement a annulé une activation des
  /// paiements par carte commencée (yadony-back #530). Jamais le pays.
  static const residenceCountryChanged = 'residence_country_changed';

  // Détail trajet (propriétaire)
  static const tripOwnerDetailOpened = 'trip_owner_detail_opened';
  static const tripAudienceLoaded = 'trip_audience_loaded';
  static const tripParcelsViewed = 'trip_parcels_viewed';
  static const tripParcelsFiltered = 'trip_parcels_filtered';

  /// Recherche d'un colis dans le sheet « Colis » de l'écran du trajet, après
  /// une pause de saisie (`kTripParcelsSearchLogDelay`), une fois par terme
  /// stabilisé. Propriétés `matches` (colis trouvés) et `total` (colis
  /// embarqués). Jamais le texte saisi, un nom ni un numéro.
  static const tripParcelsSearched = 'trip_parcels_searched';

  /// Bascule du sélecteur de mode de la recherche. Propriété `mode` : trips / parcels.
  static const homeSearchModeChanged = 'home_search_mode_changed';

  /// Tap sur un point de la carte de l'accueil. Propriétés `mode`
  /// (trips / parcels) et `kind` : `trip` (marqueur d'un trajet),
  /// `package_request` (marqueur d'une demande) ou `cluster` (groupe de
  /// points, dont `cluster_size`). Jamais la ville ni l'identifiant.
  static const homeMapMarkerTapped = 'home_map_marker_tapped';

  /// Glissement de l'utilisateur dans le carrousel « Près de moi ». Propriétés
  /// `mode` et `position` (rang de la carte atteinte, à partir de 0). Un
  /// défilement déclenché par un tap sur la carte n'est pas compté.
  static const homeCarouselSwiped = 'home_carousel_swiped';

  /// Fiche ouverte depuis l'accueil. Propriétés `source` (`map` marqueur,
  /// `carousel` carrousel « Près de moi », `list` liste de la feuille), `mode`
  /// et `kind` (`trip` / `package_request`). Sert à comparer les trois chemins.
  static const homeCardOpened = 'home_card_opened';

  /// Feuille de résultats de l'accueil posée sur un nouveau cran. Propriétés
  /// `size` (`peek` repliée, `raised` mi-hauteur, `full` plein écran), `from`
  /// (cran précédent, absent au premier) et `auto` (montée d'elle-même à
  /// l'ouverture, FLUTTER-CD, plutôt que geste de l'utilisateur).
  static const homeSheetSnapped = 'home_sheet_snapped';

  /// Carte de trajet affichée dans la liste de l'accueil avec d'autres
  /// départs du même voyageur sur le même trajet (`otherDates`). Une fois par
  /// trajet et par écran. Propriétés `count` (autres départs), `mode`,
  /// `experience` (groupe du test A/B de l'accueil). Jamais l'identifiant.
  static const homeSeriesCardShown = 'home_series_card_shown';

  /// Liste des autres départs d'une carte ouverte (feuille des dates).
  /// Propriétés `count`, `source` (`more_chip` : pastille « +N » de l'accueil
  /// actuel), `mode`, `experience`. Le choix d'une date reste mesuré par
  /// `home_card_opened` (`kind: trip_series_date`).
  static const homeSeriesDatesOpened = 'home_series_dates_opened';

  /// Nouvel accueil (groupe `test` du test A/B) : service touché dans la
  /// rangée « Nos services » ou la feuille « Tous les services ». Propriétés
  /// `service` (`send_parcel`, `publish_trip`, `flights`, `track`, `scan`,
  /// `alerts`, `wallet`, `referral`, `shopping`, `templates`, `my_parcels`,
  /// `my_trips`, `recipients`, `addresses`, `price_grid`, `favorites`,
  /// `help`, `assistant`), `source` (`row` / `sheet`), `soon` (service pas
  /// encore ouvert : rien ne s'ouvre), `mode`, `experience`.
  static const homeHubServiceTapped = 'home_hub_service_tapped';

  /// Feuille « Tous les services » ouverte par « Tout voir ». Propriétés
  /// `mode`, `experience`.
  static const homeHubAllServicesOpened = 'home_hub_all_services_opened';

  /// Bloc « En ce moment » du nouvel accueil affiché (au moins une action
  /// attend la personne), une fois par écran. Propriétés `count` (actions),
  /// `requests` (demandes reçues à traiter), `negotiations` (discussions de
  /// prix où c'est à la personne de répondre), `experience`.
  static const homeHubActionsShown = 'home_hub_actions_shown';

  /// Bouton d'une ligne de « En ce moment » touché. Propriétés `action`
  /// (`requests` / `negotiations`), `count`, `experience`.
  static const homeHubActionTapped = 'home_hub_action_tapped';

  /// « Voir les N voyageurs » / « Voir les N colis » ou « Voir tout » du
  /// carrousel de résultats : la recherche complète s'ouvre. Propriétés
  /// `mode`, `count`, `source` (`button` / `header`), `experience`.
  static const homeHubResultsSeeAll = 'home_hub_results_see_all';

  /// Carte d'offre du nouvel accueil touchée. Propriétés `offer`
  /// (`referral`), `experience`.
  static const homeHubOfferTapped = 'home_hub_offer_tapped';

  /// Carte du carrousel de résultats touchée (fiche, ou feuille des départs
  /// d'un trajet à plusieurs dates). Le bandeau « Aussi les… » reste mesuré
  /// par `home_series_dates_opened`. Propriétés `mode`, `position` (rang de la
  /// carte, à partir de 0), `experience`.
  static const homeHubCardOpened = 'home_hub_card_opened';

  /// Carrousel de résultats défilé par la personne, une fois par mode et par
  /// écran. Propriétés `mode`, `experience`.
  static const homeHubCarouselSwiped = 'home_hub_carousel_swiped';

  /// Section « route » du nouvel accueil prête, une fois par mode et par route.
  /// Propriétés `mode`, `source` (`recent` / `request` / `alert` / `trip`),
  /// `count` (départs ou colis de la route), `alert_active` (seulement quand
  /// `count` vaut 0), `experience`. Jamais les villes.
  static const homeRouteShown = 'home_route_shown';

  /// Ligne de cette section touchée. Propriétés `mode`, `position` (à partir de
  /// 0), `kind` (`route` / `alternative` : départ d'une autre ville vers la même
  /// arrivée), `experience`.
  static const homeRouteRowOpened = 'home_route_row_opened';

  /// Liste complète de la route ouverte depuis la section. Propriétés `mode`,
  /// `count` (total de la route), `experience`.
  static const homeRouteSeeAll = 'home_route_see_all';

  /// Autre route choisie dans la feuille « Vos trajets ». Propriétés `mode`,
  /// `source` (origine de la route choisie), `experience`.
  static const homeRouteChanged = 'home_route_changed';

  /// Alerte enregistrée depuis la section vide. Propriétés `mode`,
  /// `experience`.
  static const homeRouteAlertCreated = 'home_route_alert_created';

  /// Tap sur la ligne de bascule de l'état vide. Propriétés `from_mode`, `count`.
  static const homeCrossDiscoveryTapped = 'home_cross_discovery_tapped';

  /// Tap sur « M'alerter dès que… » sous l'état vide. Propriété `mode`.
  static const homeAlertForSearchTapped = 'home_alert_for_search_tapped';

  /// Bouton « Publier ma demande » / « Publier mon trajet » de l'état vide de
  /// la recherche touché.
  static const homeEmptyPublishTapped = 'home_empty_publish_tapped';

  /// Bascule de la pastille « Pour mes trajets » de la feuille de filtres colis.
  /// Propriétés `active` (bool) et `active_trips` (nombre de trajets actifs).
  static const homeMatchingTripsFilterToggled =
      'home_matching_trips_filter_toggled';

  /// Bouton rond « + Publier » de la rangée du haut de l'accueil (FLUTTER-B8),
  /// utilisateur connecté : ouvre la feuille de choix. Propriété
  /// `active_role` : `sender` / `traveler`.
  static const homePublishSheetOpened = 'home_publish_sheet_opened';

  /// Choix retenu dans la feuille « + Publier » de l'accueil. Propriétés
  /// `choice` : `parcel` / `trip`, et `active_role`.
  static const homePublishTapped = 'home_publish_tapped';

  static const settingsFlightsVisibilityChanged =
      'settings_flights_visibility_changed';

  /// FlightAlertsPauseCubit — réponse à la feuille « Mettre aussi vos alertes
  /// prix en pause ? » ouverte quand l'utilisateur masque les billets avec des
  /// alertes actives. Propriétés `active_count`, `choice` :
  /// `pause` / `keep` / `dismiss`.
  static const settingsFlightsAlertsPausePrompt =
      'settings_flights_alerts_pause_prompt';

  /// FlightAlertsPauseCubit.pause — alertes mises en pause depuis cette
  /// feuille. Propriétés `count` (réussies), `failed` (refusées).
  static const settingsFlightsAlertsPaused = 'settings_flights_alerts_paused';
  // Filtre urgent (chip 🔥 Urgent — Accueil)
  static const urgentFilterToggled = 'urgent_filter_toggled';

  // Annonces tab navigation (Phase 1 — modèle additif)
  static const annoncesTripsOpened = 'annonces_trips_opened';
  static const annoncesSendOpened = 'annonces_send_opened';

  // Hub Activités (Phase 2 — double rôle permanent)
  static const activitesHubTripsOpened = 'activites_hub_trips_opened';
  static const activitesHubEnvoisOpened = 'activites_hub_envois_opened';
  static const activitesHubDemandesOpened = 'activites_hub_demandes_opened';
  static const activitesHubNegotiationsOpened =
      'activites_hub_negotiations_opened';

  /// Ligne « Discussions de prix » épinglée en tête de Messages (FLUTTER-44),
  /// raccourci vers `/negotiations`. Propriétés `open_count`,
  /// `awaiting_me_count`.
  static const messagesNegotiationsShortcutOpened =
      'messages_negotiations_shortcut_opened';
  static const activitesHubTripCreateOpened =
      'activites_hub_trip_create_opened';
  static const activitesHubRequestCreateOpened =
      'activites_hub_request_create_opened';
  static const activitesHubStatsPeriodChanged =
      'activites_hub_stats_period_changed';
  static const activitesHubStatsRevenuesOpened =
      'activites_hub_stats_revenues_opened';
  static const activitesHubStatsKgSoldOpened =
      'activites_hub_stats_kg_sold_opened';
  static const activitesHubStatsTripsOpened =
      'activites_hub_stats_trips_opened';
  static const activitesHubStatsParcelsOpened =
      'activites_hub_stats_parcels_opened';

  /// Entrée « Mes statistiques » du menu ☰ d'Activités.
  static const activitesHubStatsMenuOpened = 'activites_hub_stats_menu_opened';

  /// Bloc « Billets d'avion » du hub Activités.
  static const activitesHubFlightsSearchTapped =
      'activites_hub_flights_search_tapped';
  static const activitesHubFlightsSeeAllTapped =
      'activites_hub_flights_see_all_tapped';

  /// Bon plan touché dans le bloc (propriété `discount_percent`).
  static const activitesHubFlightsDealOpened =
      'activites_hub_flights_deal_opened';

  /// Ligne « Alertes prix vols » des Outils (propriété `state`).
  static const activitesHubFlightAlertsOpened =
      'activites_hub_flight_alerts_opened';
  static const activitesHubSearchOpened = 'activites_hub_search_opened';
  static const activitesHubMenuOpened = 'activites_hub_menu_opened';
  static const activitesHubScanOpened = 'activites_hub_scan_opened';
  static const activitesHubSettingsOpened = 'activites_hub_settings_opened';
  static const activitesHubWalletOpened = 'activites_hub_wallet_opened';
  static const activitesHubHistoryOpened = 'activites_hub_history_opened';
  static const activitesHubHelpOpened = 'activites_hub_help_opened';

  // ── Onglet Moi : feuille de menu du burger ─────────────────────────────────
  static const profileMenuOpened = 'profile_menu_opened';
  static const profileMenuEditOpened = 'profile_menu_edit_opened';
  static const profileHeaderTapped = 'profile_header_tapped';
  static const profilePhotoViewed = 'profile_photo_viewed';
  static const profileLanguagesPicked = 'profile_languages_picked';
  static const profileMenuSettingsOpened = 'profile_menu_settings_opened';
  static const profileMenuExportOpened = 'profile_menu_export_opened';
  static const profileMenuLogoutTapped = 'profile_menu_logout_tapped';
  static const profileMenuDeleteOpened = 'profile_menu_delete_opened';
  static const activitesHubAlertsOpened = 'activites_hub_alerts_opened';
  static const activitesHubTemplatesOpened = 'activites_hub_templates_opened';
  static const activitesHubAddressesOpened = 'activites_hub_addresses_opened';
  static const activitesHubRecipientsOpened = 'activites_hub_recipients_opened';
  static const activitesHubPriceGridOpened = 'activites_hub_price_grid_opened';
  static const activitesHubToolsCompletionLoaded =
      'activites_hub_tools_completion_loaded';
  static const activitesHubToolsCtaTapped = 'activites_hub_tools_cta_tapped';
  static const toolConfigured = 'tool_configured';
  static const toolsSetupCompleted = 'tools_setup_completed';
  static const paymentCardSaved = 'payment_card_saved';
  static const priceGridItemAdded = 'price_grid_item_added';
  static const priceGridCreated = 'price_grid_created';

  // Écran Demandes — filtre appliqué (tiré dans TravelerBidsBloc)
  static const travelerBidsFilterApplied = 'traveler_bids_filter_applied';

  // Demandes voyageur
  static const pendingRequestsOpened = 'pending_requests_opened';

  // Détail d'envoi (vue expéditeur)
  static const bidQrSheetOpened = 'bid_qr_sheet_opened';
  static const bidQrDownloaded = 'bid_qr_downloaded';
  static const bidRetraitCodeOpened = 'bid_retrait_code_opened';

  /// Code de retrait régénéré par l'expéditeur (propriété `after_block` :
  /// depuis le talon « Code de retrait bloqué », FLUTTER-G1).
  static const pickupCodeRegenerated = 'pickup_code_regenerated';

  /// Le voyageur demande un nouveau code de retrait à l'expéditeur
  /// (FLUTTER-G2). Propriétés : `source` (écran) et `outcome` seulement.
  static const pickupCodeRequested = 'pickup_code_requested';
  static const trackingLinkShared = 'tracking_link_shared';
  static const recipientNotified = 'recipient_notified';

  /// Bouton ou lien « Appeler {prénom} » d'un colis touché (rappels à chaque
  /// étape) : barre du bas de l'expéditeur qui est son propre destinataire
  /// (`source: sender_footer`), lien « Le destinataire n'a pas le code ? » de
  /// la saisie du code (`source: scan_confirm`). Propriétés `source` et
  /// `status` (statut du colis quand il est connu) ; jamais le numéro.
  static const parcelCallTapped = 'parcel_call_tapped';
  static const bidRecipientChanged = 'bid_recipient_changed';

  // Le destinataire a refusé le colis : le voyageur demande à l'expéditeur
  // d'en désigner un autre (FLUTTER-E8). Statut du colis et issue seulement.
  static const recipientReplacementRequested =
      'recipient_replacement_requested';

  // Le voyageur prévient les destinataires de ses colis (lot 3B). Jamais le
  // nom ni le numéro : canal, statut, compteurs.
  static const recipientsNotifyOpened = 'recipients_notify_opened';
  static const recipientContacted = 'recipient_contacted';

  // Conversation séparée voyageur ↔ destinataire (lot 3C). Seulement le côté
  // qui l'ouvre (`role` : traveler/recipient), jamais d'identité.
  static const recipientConversationOpened = 'recipient_conversation_opened';
  static const recipientMessageTapped = 'recipient_message_tapped';
  static const askQuestionBeforeAccept = 'ask_question_before_accept';

  // Colis à recevoir (lot 2 destinataire). Jamais le nom, le numéro ni le
  // code : seulement des statuts et des comptes.
  static const receptionsSectionViewed = 'receptions_section_viewed';
  // Bandeau « Un colis vous attend » de l'accueil (YADONY-FLUTTER-PROD-12),
  // propriété `count` seulement.
  static const receptionsPromptShown = 'receptions_prompt_shown';
  static const receptionsPromptTapped = 'receptions_prompt_tapped';
  static const receptionOpened = 'reception_opened';
  static const receptionConfirmed = 'reception_confirmed';
  static const receptionDeclined = 'reception_declined';
  static const receptionWithdrawn = 'reception_withdrawn';
  static const receptionTravelerRated = 'reception_traveler_rated';

  // Lien yadony://colis/{id} de la page publique du QR colis : rôle résolu
  // (`role` : sender/traveler/recipient/none). Jamais l'identifiant du colis.
  static const parcelDeepLinkResolved = 'parcel_deep_link_resolved';
  static const screenFeedbackSubmitted = 'screen_feedback_submitted';

  // Trip matching (Colis sur mes trajets)
  static const tripMatchingViewed = 'trip_matching_viewed';
  static const packageMatchAlertToggled = 'package_match_alert_toggled';

  /// Boîte « Annonces Yadony » ouverte et chargée depuis le sheet de
  /// notifications (propriétés `count`, `unread`), sans aucun texte d'annonce.
  static const announcementsInboxOpened = 'announcements_inbox_opened';

  /// Écran de détail générique d'une notification chargé (propriétés `type`,
  /// `category`), jamais son texte.
  static const notificationDetailOpened = 'notification_detail_opened';

  // Préférences de notification (Réglages › Notifications)
  static const notificationPrefToggled = 'notification_pref_toggled';

  // Corridor alerts
  /// Bascule de la cloche d'un voyageur suivi (propriété `enabled`). Ne mesure
  /// que le push : la notification reste inscrite au centre de notifications
  /// dans les deux cas.
  static const subscriptionPushToggled = 'subscription_push_toggled';

  /// Désabonnement confirmé depuis « Mes abonnements ».
  static const subscriptionRemoved = 'subscription_removed';

  /// « Tout marquer comme vu » de l'en-tête (propriété `count`).
  static const subscriptionsMarkedAllSeen = 'subscriptions_marked_all_seen';

  /// Tap sur la ligne du dernier trajet d'une carte d'abonnement : raccourci
  /// vers l'annonce, distinct du tap sur la carte qui mène au profil.
  static const subscriptionLastTripOpened = 'subscription_last_trip_opened';

  /// Section « En cours » d'un profil chargée (trajets et demandes ouverts de
  /// ce membre, `GET /users/{id}/open-listings`). Propriétés `trip_count` et
  /// `request_count`. Non émis en cas d'échec ni sur un back sans la route.
  /// « Ma vitrine » : affiche envoyée à la vérification (`POST /me/vitrine/poster`).
  static const vitrinePosterSubmitted = 'vitrine_poster_submitted';

  /// « Ma vitrine » : envoi de l'affiche refusé ou impossible (`error_code`).
  static const vitrinePosterSubmitFailed = 'vitrine_poster_submit_failed';

  /// « Ma vitrine » : phrase d'accroche enregistrée (jamais le texte).
  static const vitrineTaglineSaved = 'vitrine_tagline_saved';

  /// « Ma vitrine » : phrase refusée par le serveur ou envoi impossible
  /// (`error_code`, ex. `vitrine-tagline-contact`).
  static const vitrineTaglineSaveFailed = 'vitrine_tagline_save_failed';

  /// Vitrine d'un GP Pro : onglet touché (propriété `tab` : `trips`, `prices`,
  /// `reviews`, `info`). Une fois par changement d'onglet.
  static const gpShowcaseTabSelected = 'gp_showcase_tab_selected';

  /// Vitrine d'un GP Pro : « Envoyer un colis », « Choisir un trajet » ou
  /// « Écrire » touché. Propriétés `action` (`send_parcel`/`choose_trip`/
  /// `message`), `items` (articles choisis), `trips` (départs ouverts).
  static const gpShowcaseActionTapped = 'gp_showcase_action_tapped';

  static const openListingsViewed = 'open_listings_viewed';

  /// Filtre « Tout / Trajets / Demandes » de la section « En cours » touché
  /// (propriété `filter` : `all`/`trips`/`requests`).
  static const openListingsFilterChanged = 'open_listings_filter_changed';

  /// Section « En cours » repliée ou dépliée depuis son en-tête (propriété
  /// `expanded`, état après le geste), pour atteindre les avis plus bas dans la page.
  static const openListingsToggled = 'open_listings_toggled';

  /// Carte de la section « En cours » ouverte (propriété `kind` : `trip` ou
  /// `request`). Jamais l'identifiant ni le profil consulté.
  static const openListingOpened = 'open_listing_opened';

  static const corridorAlertToggled = 'corridor_alert_toggled';
  static const corridorAlertDeleted = 'corridor_alert_deleted';
  static const corridorAlertCreated = 'corridor_alert_created';
  static const corridorAlertUpdated = 'corridor_alert_updated';

  /// « Me prévenir si de la place se libère » sur un trajet complet, accepté
  /// par le serveur (FLUTTER-JH).
  static const tripSpaceAlertSubscribed = 'trip_space_alert_subscribed';

  /// Alerte de place retirée depuis la feuille du trajet complet (FLUTTER-JH).
  static const tripSpaceAlertUnsubscribed = 'trip_space_alert_unsubscribed';
  static const corridorAlertMatchesViewed = 'corridor_alert_matches_viewed';

  // Favorites
  static const favoritesOpened = 'favorites_opened';

  // Recipients (carnet d'adresses)
  static const recipientCreated = 'recipient_created';
  static const recipientDefaultSet = 'recipient_default_set';
  static const recipientSelected = 'recipient_selected';
  static const recipientPickerOpened = 'recipient_picker_opened';
  // Destinataire Yadony par invitation (lot 4). Jamais le numéro ni l'email.
  static const recipientInvitationSent = 'recipient_invitation_sent';
  static const recipientInvitationAnswered = 'recipient_invitation_answered';
  static const recipientInvitationRevoked = 'recipient_invitation_revoked';
  static const recipientInvitationAppLinkShared =
      'recipient_invitation_app_link_shared';
  // Destinataire d'un colis désigné par identifiant. Jamais l'identifiant.
  static const recipientDesignatedByUsername =
      'recipient_designated_by_username';
  static const recipientDesignationByUsernameFailed =
      'recipient_designation_by_username_failed';

  // Identifiant Yadony (feuille « Mon identifiant »). Jamais la valeur.
  static const usernameChanged = 'username_changed';
  static const usernameChangeFailed = 'username_change_failed';

  // Errors (BlocObserver)
  static const blocError = 'bloc_error';

  // Success screen (écran de succès générique — DonySuccessScreen)
  static const successScreenViewed = 'success_screen_viewed';
  static const successScreenCtaTapped = 'success_screen_cta_tapped';
  static const successScreenClosed = 'success_screen_closed';
  static const successScreenSecondaryTapped = 'success_screen_secondary_tapped';

  // Litiges
  static const disputesOpened = 'disputes_opened';
  static const disputeDetailOpened = 'dispute_detail_opened';

  // Accessibilité
  static const accessibilitySettingChanged = 'accessibility_setting_changed';

  // Arrivée à destination (trajet)
  static const tripMarkedArrived = 'trip_marked_arrived';
  static const tripRescheduled = 'trip_rescheduled';
  static const tripRescheduleDecided = 'trip_reschedule_decided';
  static const arrivalInstructionsUpdated = 'arrival_instructions_updated';

  // Étape « Prix & conditions » de la création d'un trajet.
  /// Prix conseillés de la route chargés (`TripPriceSuggestionCubit`).
  /// Propriétés `has_kg_price` (médiane du back présente), `sample_size_bracket`
  /// (`0`/`1-2`/`3-9`/`10-49`/`50+`), `items_count`, `source`
  /// (`backend`/`fallback`), `currency`.
  static const tripPriceSuggestionLoaded = 'trip_price_suggestion_loaded';

  /// Prix au kilo monté ou baissé d'un pas. Propriétés `direction`
  /// (`up`/`down`), `from_suggested` (le prix valait le prix conseillé).
  static const tripPriceAdjusted = 'trip_price_adjusted';

  /// « Revenir au prix conseillé ». Propriété `source` (`backend`/`fallback`).
  static const tripPriceResetToSuggested = 'trip_price_reset_to_suggested';

  /// Éditeur des prix par article ouvert. Propriétés `source`
  /// (`step`/`card_edit`), `suggested_items_count`.
  static const tripItemPricesOpened = 'trip_item_prices_opened';

  /// Carte « Prix par article » de l'écran de succès d'un trajet publié
  /// affichée. Propriétés `variant` (`proposal` : grille vide, prix de la
  /// route proposés / `filled` : le trajet porte des prix par article /
  /// `none` : grille vide sans prix de route), `suggestions_count`.
  static const tripPublishedItemPricesShown =
      'trip_published_item_prices_shown';

  /// « Ajouter » de cette carte : prix de la route ajoutés à la grille du
  /// profil. Propriété `count` (articles dans la grille ensuite).
  static const tripPublishedItemPricesAdded =
      'trip_published_item_prices_added';

  /// … ajout refusé ou impossible. Propriété `error_code`.
  static const tripPublishedItemPricesAddFailed =
      'trip_published_item_prices_add_failed';

  /// Éditeur des prix par article ouvert depuis cette carte. Aucune
  /// propriété.
  static const tripPublishedItemPricesEditOpened =
      'trip_published_item_prices_edit_opened';

  /// Modification d'un trajet vendu aux seuls prix par article : « Ajouter un
  /// prix au kilo » / « Retirer le prix au kilo ». Aucune propriété.
  static const tripKgPriceAddedOnEdit = 'trip_kg_price_added_on_edit';
  static const tripKgPriceRemovedOnEdit = 'trip_kg_price_removed_on_edit';

  /// Publication (ou enregistrement) d'un trajet arrêtée : aucun moyen de
  /// paiement coché. Propriété `action` (`publish`/`save`/`draft`).
  static const tripPublishBlockedPayment = 'trip_publish_blocked_payment';

  // Négociation du prix d'un trajet. L'entonnoir se lit dans cet ordre :
  // ouverture du mode → première proposition → contre-offres → issue.
  // Bascule « J'accepte les propositions de prix » à la création du trajet.
  static const tripItemPricesToggled = 'trip_item_prices_toggled';
  static const tripNegotiableToggled = 'trip_negotiable_toggled';
  static const tripNegotiationOpened = 'trip_negotiation_opened';
  static const tripNegotiationProposed = 'trip_negotiation_proposed';
  static const tripNegotiationCountered = 'trip_negotiation_countered';
  static const tripNegotiationAccepted = 'trip_negotiation_accepted';
  static const tripNegotiationRejected = 'trip_negotiation_rejected';

  /// Offre retirée sur le fil de négociation d'un trajet. Propriétés
  /// `bid_id`, `round`, `actor`.
  static const tripNegotiationCancelled = 'trip_negotiation_cancelled';

  /// Offre carte créée, en attente de paiement (`/bids/checkout`).
  /// Propriétés `announcement_id`, `bid_id`, `weight_kg`, `currency`,
  /// `payment_method`.
  static const bidCheckoutStarted = 'bid_checkout_started';

  /// Création d'offre refusée. Propriétés `payment_method`, `error_code`.
  static const bidSubmitFailed = 'bid_submit_failed';

  /// Acceptation d'une offre en espèces refusée (commission). Propriétés
  /// `bid_id`, `method` (`wallet_balance`/`card`), `reason`, `error_code`.
  static const bidAcceptFailed = 'bid_accept_failed';
  static const tripNegotiationPaymentStarted =
      'trip_negotiation_payment_started';

  // Affiche de trajet — le voyageur la génère puis la poste sur ses propres
  // canaux. Ces trois events mesurent le seul entonnoir qui compte ici :
  // combien d'affiches ouvertes finissent réellement publiées.
  static const tripPosterOpened = 'trip_poster_opened';
  static const tripPosterShared = 'trip_poster_shared';
  static const tripPosterLinkCopied = 'trip_poster_link_copied';

  /// Échec d'un enregistrement dans la galerie (affiche de trajet ou de
  /// demande, QR code du colis), YADONY-FLUTTER-PROD-T. Propriétés `context`,
  /// `stage` (`request_access`/`write`) et `error_code`.
  static const gallerySaveFailed = 'gallery_save_failed';

  // Affiche de demande d'envoi — jumelle de l'affiche de trajet, côté
  // expéditeur : il la poste pour trouver un voyageur sur son axe.
  static const packageRequestPosterOpened = 'package_request_poster_opened';
  static const packageRequestPosterShared = 'package_request_poster_shared';
  static const packageRequestPosterLinkCopied =
      'package_request_poster_link_copied';

  // Écran de composition de la recherche (« Filtrer »)
  static const searchComposerOpened = 'search_composer_opened';
  static const searchFilterApplied = 'search_filter_applied';
  static const searchFilterCleared = 'search_filter_cleared';
  static const searchSubmitted = 'search_submitted';

  /// Écran de recherche du nouvel accueil (groupe `test`) : suggestion du
  /// champ unique touchée (`kind` : `city`/`person`/`listing`/`tracking`).
  static const searchQuickResultTapped = 'search_quick_result_tapped';

  /// Raccourci « Récemment » touché (`kind` : `corridor`/`person`).
  static const searchRecentTapped = 'search_recent_tapped';

  /// Destination du moment touchée (Dakar, Abidjan…).
  static const searchDestinationTapped = 'search_destination_tapped';
  static const searchSimilarShown = 'search_similar_shown';

  // Étape pays (`CountryOnboardingCubit`) : choisie ou passée, propriété
  // `step: 'country'`.
  static const onboardingStepSkipped = 'onboarding_step_skipped';
  static const onboardingStepCompleted = 'onboarding_step_completed';

  /// Choix de l'écran de fin d'inscription : trip, parcel ou later.
  static const firstStepsChoice = 'first_steps_choice';

  /// Écran facultatif « Faisons connaissance » (prénom, nom, pays), juste
  /// après le code : ouvert, validé (`has_name`, `has_country`), passé, ou
  /// en échec (`step` : `name`/`country`, `error_code`). Jamais le nom ni le
  /// pays.
  static const profileBasicsViewed = 'profile_basics_viewed';
  static const profileBasicsCompleted = 'profile_basics_completed';
  static const profileBasicsSkipped = 'profile_basics_skipped';
  static const profileBasicsFailed = 'profile_basics_failed';
  static const intentDeclared = 'intent_declared';
  static const firstActionCardTapped = 'first_action_card_tapped';
  static const successScreenTertiaryTapped = 'success_screen_tertiary_tapped';

  // Langue serveur — synchronisation de la langue effective de l'app avec
  // `preferredLanguage` du compte (`LanguageSyncCubit`).
  static const preferredLanguageSynced = 'preferred_language_synced';

  // Billets d'avion en affiliation (onglet Billets, `features/flights`).
  // Aucune ville saisie, aucun prix exact ni numéro ne part dans l'analytics.
  static const flightsSearchSubmitted = 'flights_search_submitted';
  static const flightsSearchFailed = 'flights_search_failed';
  static const flightsPrefillApplied = 'flights_prefill_applied';
  static const flightsDealOpened = 'flights_deal_opened';
  static const flightsFilterApplied = 'flights_filter_applied';
  static const flightsOfferClicked = 'flights_offer_clicked';
  static const flightsOfferOpenFailed = 'flights_offer_open_failed';
  static const flightsAlertCreated = 'flights_alert_created';
  static const flightsAlertToggled = 'flights_alert_toggled';
  static const flightsAlertDeleted = 'flights_alert_deleted';
  static const flightsSortTabChanged = 'flights_sort_tab_changed';
  static const flightsRecentSearchOpened = 'flights_recent_search_opened';
  static const flightsRecentSearchesCleared = 'flights_recent_searches_cleared';
  static const flightsAllAirlinesOpened = 'flights_all_airlines_opened';
  static const flightsSimilarOffersShown = 'flights_similar_offers_shown';
  static const flightsEmptySuggestionTapped = 'flights_empty_suggestion_tapped';
  static const flightsLocationUsed = 'flights_location_used';
  static const flightsAlertOffersViewed = 'flights_alert_offers_viewed';

  // ── Mode maintenance ───────────────────────────────────────────────────
  /// L'écran de maintenance recouvre l'app (propriété `source` : `status`
  /// relecture de `/config/maintenance`, `api` 503 d'une requête).
  static const maintenanceScreenShown = 'maintenance_screen_shown';

  /// L'écran de maintenance se referme à la réouverture (propriété
  /// `duration_s` : secondes passées dessus).
  static const maintenanceEnded = 'maintenance_ended';

  /// « Réessayer » touché sur l'écran de maintenance.
  static const maintenanceRetryTapped = 'maintenance_retry_tapped';

  // ── Statut du voyageur (particulier / GP Pro) ──────────────────────────
  /// « Particulier » déclaré depuis la feuille « Vous voyagez en tant que ? ».
  /// Propriété `status` (`INDIVIDUAL`), rien d'autre.
  static const travelerStatusDeclared = 'traveler_status_declared';

  /// Déclaration « particulier » refusée ou impossible. Propriétés `status`
  /// (`INDIVIDUAL`) et `error_code` (`unknown` sans code métier).
  static const travelerStatusDeclareFailed = 'traveler_status_declare_failed';

  /// Écran de blocage d'une création de trajet vu (limite mensuelle).
  /// Propriétés `reason` (`STATUS_REQUIRED`, `LIMIT_REACHED`,
  /// `GP_PRO_PENDING`) et `source` (`gate` : point d'entrée « Créer un
  /// trajet », `publish_error` : publication refusée par le back).
  static const publishBlockedShown = 'publish_blocked_shown';

  /// Lecture du droit de publier en échec (réseau, serveur) : la publication
  /// n'est jamais bloquée pour autant. Propriété `error_code` seule. Un 404
  /// (ancien back) n'est pas tracé.
  static const publishEligibilityFailed = 'publish_eligibility_failed';

  // ── GP Pro (badge de voyageur régulier accordé par l'admin) ────────────
  /// Écran de candidature GP Pro ouvert.
  static const gpProApplicationOpened = 'gp_pro_application_opened';

  /// Candidature GP Pro envoyée.
  static const gpProApplicationSubmitted = 'gp_pro_application_submitted';

  /// Candidature GP Pro refusée ou impossible. Propriété `error_code` seule :
  /// jamais la raison sociale, le numéro ni le pays saisis.
  static const gpProApplicationFailed = 'gp_pro_application_failed';

  /// Candidature GP Pro en attente annulée par le voyageur.
  static const gpProApplicationCancelled = 'gp_pro_application_cancelled';

  /// « Redevenir particulier » : le voyageur a quitté le statut GP Pro.
  static const gpProResigned = 'gp_pro_resigned';

  /// « Redevenir particulier » refusé ou impossible. Propriété `error_code`
  /// (`network`, `gp-pro-unavailable`, `unknown`…), rien d'autre.
  static const gpProResignFailed = 'gp_pro_resign_failed';

  /// Pièce jointe ajoutée à la candidature.
  static const gpProDocumentAdded = 'gp_pro_document_added';

  /// Pièce jointe retirée de la candidature.
  static const gpProDocumentRemoved = 'gp_pro_document_removed';

  /// Badge GP Pro touché (propriété `surface` : écran d'origine).
  static const gpProBadgeTapped = 'gp_pro_badge_tapped';

  /// Entrée GP Pro du menu de l'onglet Moi.
  static const profileMenuGpProOpened = 'profile_menu_gp_pro_opened';

  /// Ligne « GP Pro » de l'écran Profil (entre Argent et Ma réputation) touchée.
  /// Propriété `state` : `none` (Devenir GP Pro), `open` (demande en cours),
  /// `active` (badge accordé). Jamais d'information d'entreprise.
  static const profileGpProRowTapped = 'profile_gp_pro_row_tapped';

  // ── Magasins d'une société (Moi › GP Pro › Mes magasins) ──────────────
  /// Écran « Mes magasins » chargé (propriété `count` : magasins actifs).
  /// Jamais le nom, l'adresse ni le téléphone d'un magasin.
  static const companyStoresViewed = 'company_stores_viewed';

  /// Lecture des magasins en échec sur l'écran (propriété `error_code`). Un
  /// back sans la fonction (404) n'est pas tracé : l'écran se referme.
  static const companyStoresLoadFailed = 'company_stores_load_failed';

  /// Magasin archivé, confirmé par le serveur. Aucune propriété.
  static const companyStoreArchived = 'company_store_archived';

  /// Archivage refusé ou impossible (propriété `error_code`, dont
  /// `store-in-use` quand un trajet en cours l'utilise).
  static const companyStoreArchiveFailed = 'company_store_archive_failed';

  /// Magasin créé ou modifié, confirmé par le serveur. Propriétés `mode`
  /// (`create`/`edit`), `has_phone`, `open_days` (0 à 7), `max_ranges`
  /// (plages du jour qui en a le plus). Ni nom, ni adresse, ni téléphone.
  static const companyStoreSaved = 'company_store_saved';

  /// Création ou modification refusée ou impossible. Propriétés `mode` et
  /// `error_code` (`store-limit-reached`, `store-hours-invalid`…).
  static const companyStoreSaveFailed = 'company_store_save_failed';

  /// « Enregistrer » touché avec des champs à corriger : rien n'est envoyé.
  /// Propriété `fields` : liste des champs en cause, séparés par des virgules
  /// (`name`, `address`, `city`, `phone`, `hours`), jamais leur valeur.
  static const companyStoreFormInvalid = 'company_store_form_invalid';

  // ── Équipe d'une société (Moi › GP Pro › Mon équipe) ──────────────────
  // Jamais de prénom, de pseudo, de téléphone, d'URL ni de jeton.

  /// Écran « Mon équipe » chargé. Propriétés `count` (membres, demandes à
  /// confirmer comprises) et `pending` (demandes à confirmer).
  static const companyTeamViewed = 'company_team_viewed';

  /// Lecture de l'équipe en échec sur l'écran (propriété `error_code`). Un
  /// back sans la fonction (404) n'est pas tracé : l'écran se referme.
  static const companyTeamLoadFailed = 'company_team_load_failed';

  /// Personne confirmée (a accepté un lien). Propriété `role`
  /// (`traveler`/`storekeeper`).
  static const companyTeamMemberConfirmed = 'company_team_member_confirmed';

  /// Demande refusée. Propriété `role`.
  static const companyTeamMemberRejected = 'company_team_member_rejected';

  /// Membre retiré, ou invitation par pseudo annulée. Propriétés `role` et
  /// `status` (`accepted`/`invited`).
  static const companyTeamMemberRemoved = 'company_team_member_removed';

  /// Magasin d'un magasinier changé. Aucune propriété.
  static const companyTeamStoreChanged = 'company_team_store_changed';

  /// Lien d'invitation annulé depuis « Liens envoyés ». Aucune propriété.
  static const companyTeamInviteLinkRevoked =
      'company_team_invite_link_revoked';

  /// Confirmation, refus, retrait, changement de magasin ou annulation de
  /// lien impossible. Propriétés `action` (`confirm`/`reject`/`remove`/
  /// `change_store`/`revoke_link`) et `error_code` (`store-not-active`…).
  static const companyTeamActionFailed = 'company_team_action_failed';

  /// Invitation par pseudo acceptée par le serveur. Propriété `role`.
  static const companyTeamMemberInvited = 'company_team_member_invited';

  /// Invitation par pseudo refusée (`user-not-found`,
  /// `company-invitation-cooldown`…). Propriété `error_code`.
  static const companyTeamInviteFailed = 'company_team_invite_failed';

  /// Activités d'un membre chargées (première page). Propriétés `count`
  /// (étapes de la page) et `has_more`.
  static const companyTeamActivityViewed = 'company_team_activity_viewed';

  /// Activités d'un membre illisibles. Propriété `error_code`.
  static const companyTeamActivityLoadFailed =
      'company_team_activity_load_failed';

  // Invitation à rejoindre une équipe (T11). Jamais de jeton, de nom de
  // société ni de magasin.
  /// Lien d'invitation ouvert dans l'app (`signed_in`, `valid`).
  static const companyInviteLinkOpened = 'company_invite_link_opened';

  /// Aperçu d'un lien valide affiché (`role`).
  static const companyInvitePreviewViewed = 'company_invite_preview_viewed';

  /// Lien expiré, utilisé, annulé ou absent (`reason`).
  static const companyInviteInvalid = 'company_invite_invalid';

  /// Lien accepté (`role`).
  static const companyInviteAccepted = 'company_invite_accepted';

  /// Acceptation arrêtée par la vérification d'identité (`role`).
  static const companyInviteKycRequired = 'company_invite_kyc_required';

  /// « Vérifier mon identité » touché sur l'aperçu d'un lien (`role`).
  static const companyInviteVerifyTapped = 'company_invite_verify_tapped';

  /// Lien refusé par la personne invitée (`role`, `outcome` de l'envoi au
  /// back : `sent`/`unavailable`/`invalid`/`error`, `local` sans jeton lu).
  static const companyInviteRefused = 'company_invite_refused';

  /// Aperçu ou acceptation en échec (`stage`, `error_code`).
  static const companyInviteFailed = 'company_invite_failed';

  /// Bannière « invitation d'équipe » de Moi affichée (`count`).
  static const companyInvitationBannerShown = 'company_invitation_banner_shown';

  /// Invitation par pseudo acceptée ou refusée (`answer`, `role`).
  static const companyInvitationAnswered = 'company_invitation_answered';

  /// Réponse à une invitation par pseudo en échec (`action`, `error_code`).
  static const companyInvitationAnswerFailed =
      'company_invitation_answer_failed';

  /// Bloc « Je travaille pour {société} » affiché dans Activités (magasinier
  /// d'au moins un magasin, ou voyageur d'équipe avec sa ligne « Mes
  /// trajets à faire »), une fois par écran. Propriété `stores` (0 pour un
  /// bloc de voyageur seul).
  static const storeWorkBlockShown = 'store_work_block_shown';

  /// Tuile « Colis à recevoir » / « Colis à livrer » du bloc touchée.
  /// Propriété `tab` (`to_receive`/`to_deliver`).
  static const storeWorkParcelsOpened = 'store_work_parcels_opened';

  /// « Scanner un colis » touché (bloc d'Activités ou « Colis du magasin ») :
  /// l'onglet Suivi s'ouvre sur le magasin. Propriété `source`
  /// (`activities`/`store_parcels`).
  static const storeWorkScanOpened = 'store_work_scan_opened';

  /// Ligne « Mes trajets à faire » du bloc touchée (voyageur d'équipe).
  /// Propriété `count` (trajets confiés par cette société).
  static const carrierTripsOpened = 'carrier_trips_opened';

  /// « Mes trajets à faire » chargé. Propriété `count`.
  static const carrierTripsViewed = 'carrier_trips_viewed';

  /// « Mes trajets à faire » ou « Mon trajet » illisible. Propriétés
  /// `screen` (`list`/`detail`), `error_code`.
  static const carrierTripsLoadFailed = 'carrier_trips_load_failed';

  /// « Mon trajet » chargé, une fois par écran. Propriétés `parcels`,
  /// `departure_store`, `arrival_store` (booléens).
  static const carrierTripOpened = 'carrier_trip_opened';

  /// « J'ai pris les colis » / « Je suis arrivé » touché, lot programmé
  /// (10 s pour « Annuler »). Propriété `action` (`took`/`arrived`).
  static const carrierTripActionTapped = 'carrier_trip_action_tapped';

  /// Lot du voyageur refusé à l'envoi. Propriétés `action`, `error_code`.
  static const carrierTripActionFailed = 'carrier_trip_action_failed';

  /// « Colis du magasin » chargé. Propriétés `tab`, `count`, `has_more`.
  static const storeParcelsViewed = 'store_parcels_viewed';

  /// Onglet de « Colis du magasin » changé. Propriété `tab`.
  static const storeParcelsTabChanged = 'store_parcels_tab_changed';

  /// Recherche de « Colis du magasin » faite (400 ms après la dernière
  /// touche). Propriété `matches`. Jamais le texte saisi.
  static const storeParcelsSearched = 'store_parcels_searched';

  /// « Colis du magasin » illisible (liste ou page suivante). Propriété
  /// `error_code`.
  static const storeParcelsLoadFailed = 'store_parcels_load_failed';

  /// Colis scanné ou saisi par un magasinier, passage trouvé (maquettes 14 à
  /// 18). Propriétés `method` (`qr`/`manual`), `passage`
  /// (`departure_receive`/`handover`/`arrival_receive`/`already_received`),
  /// `source` (`list` : liste du magasin, `steps` : étapes du colis). Jamais
  /// le numéro ni l'identifiant.
  static const storeParcelIdentified = 'store_parcel_identified';

  /// Colis scanné ou saisi sans passage possible. Propriétés `method`,
  /// `reason` (`not_found`/`offline`/`wrong_store`/`kyc_required`/`error`),
  /// `error_code`.
  static const storeParcelIdentifyFailed = 'store_parcel_identify_failed';

  /// « Colis reçu », « Remettre ce colis » ou « Remettre les {n} colis »
  /// touché (l'envoi part après 10 s d'annulation possible et se mesure en
  /// `suivi_step_validated`). Propriétés `passage`, `batch`.
  static const storePassageConfirmed = 'store_passage_confirmed';

  /// Rejeu 200 d'un passage déjà fait : écran « Colis déjà reçu »
  /// (maquette 28). Propriété `passage`.
  static const storePassageAlreadyDone = 'store_passage_already_done';

  /// Passage refusé par le back : `wrong-store` (écran « Mauvais magasin »,
  /// maquette 29) ou `storekeeper-kyc-required`. Propriété `error_code`.
  static const storePassageRefused = 'store_passage_refused';

  /// « Chercher par nom » touché sous la saisie du numéro : « Colis du
  /// magasin » s'ouvre sur la recherche. Aucune propriété.
  static const storeScanNameSearchOpened = 'store_scan_name_search_opened';

  /// Colis livré au destinataire par un magasinier (passage 4,
  /// `confirm-delivery` accepté après la feuille « Vous livrez … ? »).
  /// Propriété `attempt` (essai, 1 à 3). Ni numéro, ni code, ni nom.
  static const storeParcelDelivered = 'store_parcel_delivered';

  /// Livraison au magasin refusée ou impossible. Propriétés `error_code`
  /// (`code-incorrect`, `code-blocked`, `OFFLINE`…) et, pour un code faux ou
  /// bloqué, `remaining` (essais restants, 0 une fois bloqué).
  static const storeDeliveryFailed = 'store_delivery_failed';

  /// « Prévenir par WhatsApp » touché sans que WhatsApp s'ouvre. Propriétés
  /// `reason` (`not_opened`, `not_notifiable`, `offline`, `error`) et
  /// `error_code` (`none` sans erreur serveur). Jamais l'URL ni le numéro.
  /// La réussite part en `recipient_notified` (`source: store`).
  static const storeRecipientNotifyFailed = 'store_recipient_notify_failed';

  /// Problème au guichet signalé (`POST /reports/parcel-issue`). Propriétés
  /// `reason` (`PARCEL_DAMAGED`…), `side` (`DEPARTURE`/`ARRIVAL`),
  /// `has_photo`, `already_reported` (200 : le même était déjà ouvert).
  static const storeParcelIssueReported = 'store_parcel_issue_reported';

  /// Signalement au guichet refusé ou impossible. Propriétés `reason`,
  /// `error_code`.
  static const storeParcelIssueFailed = 'store_parcel_issue_failed';

  /// Lien d'invitation créé puis partagé. Propriétés `role`
  /// (`traveler`/`storekeeper`) et `channel` (`whatsapp`, ou `share_sheet`
  /// quand WhatsApp ne s'ouvre pas). Jamais l'URL ni le jeton.
  static const companyTeamInviteLinkShared = 'company_team_invite_link_shared';

  /// Lien d'invitation non créé (`invite-link-limit-reached`…). Propriété
  /// `error_code`.
  static const companyTeamInviteLinkFailed = 'company_team_invite_link_failed';

  /// Magasin choisi dans « Mes magasins » d'une feuille d'adresse du
  /// formulaire d'un trajet. Propriétés `side` (`departure`/`arrival`) et
  /// `mode` (`create`/`edit`). Ni nom ni adresse.
  static const tripStoreChosen = 'trip_store_chosen';

  /// « Voyageur du trajet » enregistré depuis « Gérer mon trajet »
  /// (`PUT /announcements/{id}/carrier`). Propriété `has_carrier` (faux pour
  /// « Aucun voyageur »). Ni nom ni identifiant.
  static const tripCarrierSaved = 'trip_carrier_saved';

  /// Voyageur du trajet refusé par le serveur. Propriété `error_code`
  /// (`trip-already-started`, `carrier-locked-parcel-remitted`,
  /// `carrier-kyc-required`, `weekly-limit-reached`…).
  static const tripCarrierSaveFailed = 'trip_carrier_save_failed';

  // ── Suivi approximatif du voyageur ─────────────────────────────────────
  /// « Je pars » confirmé depuis l'écran du trajet (propriété `has_position`).
  /// Jamais de coordonnées.
  static const tripDepartureConfirmed = 'trip_departure_confirmed';

  /// Position envoyée en silence à la reprise de l'app (propriété `source` :
  /// `resume`). Jamais de coordonnées.
  static const tripPositionSent = 'trip_position_sent';

  /// Carte « Suivi du voyageur » affichée à l'expéditeur, une fois par
  /// instance de carte (propriétés `status` : `not_activated` / `en_route` /
  /// `arrived` / `stale`, et `has_history` bool). Jamais de ville ni de
  /// coordonnées.
  static const travelerTrackingCardViewed = 'traveler_tracking_card_viewed';

  /// Lien « Voir toutes les étapes et photos » de la carte ouvert (propriété
  /// `status`, mêmes valeurs).
  static const travelerTrackingTimelineOpened =
      'traveler_tracking_timeline_opened';

  /// Tuile de la fiche colis touchée : son bottom sheet s'ouvre. Propriétés :
  /// - `tile` : grille « Votre envoi » (expéditeur) `prevenir` / `suivi` /
  ///   `lieux` / `colis` / `details` ; grille « Votre transport » (voyageur)
  ///   `lieux` / `colis` / `details` ; section « À traiter » `amendment` /
  ///   `reschedule` / `recipient` (expéditeur, `openSenderTodoSheet`) et
  ///   `supplement` (voyageur, `openTravelerTodoSheet`) ;
  /// - `role` : `sender` / `traveler` ;
  /// - `source` : `tile` (tuile touchée), `menu` (entrée « Détails du colis »
  ///   du menu Options du voyageur, même feuille que la tuile `colis`) ou
  ///   `link` (notification `?action=amendment` côté expéditeur,
  ///   `?action=supplement` côté voyageur : le sheet « À traiter » s'ouvre de
  ///   lui-même, une fois).
  /// Ni identifiant ni nom.
  static const bidDetailTileOpened = 'bid_detail_tile_opened';

  /// Tuile de la section « À traiter » de la fiche colis affichée (une
  /// demande attend une réponse), une fois par colis, tuile et statut du colis
  /// pour une même instance d'écran (`TodoTileViewLog`). Propriétés `tile`
  /// (`amendment` / `reschedule` / `recipient` côté expéditeur, `supplement`
  /// côté voyageur), `role` (`sender` / `traveler`), `status` (statut du
  /// colis). Ni identifiant ni nom.
  static const bidDetailTodoTileShown = 'bid_detail_todo_tile_shown';

  /// Envoi silencieux de la position non fait (propriété `reason` :
  /// `no_permission` ou `no_position` seulement).
  static const tripPositionSkipped = 'trip_position_skipped';

  /// Feuille de consentement au suivi du trajet affichée (propriété `source` :
  /// `accepted_parcel` / `trip_screen` / `depart` / `settings`).
  static const trackingConsentSheetShown = 'tracking_consent_sheet_shown';

  /// Réponse au partage de l'avancée du trajet (propriétés `granted` : bool,
  /// vrai seulement si la position du système est accordée, et `source`).
  static const trackingConsentAnswered = 'tracking_consent_answered';

  /// Modal vidéo affiché (feuille du bas d'une campagne de l'admin › Modals
  /// vidéo). Propriétés `campaign_id`, `version`, `trigger`, `guest`.
  static const videoModalShown = 'video_modal_shown';

  /// Bouton vidéo du modal touché, lecteur ouvert (mêmes propriétés).
  static const videoModalVideoOpened = 'video_modal_video_opened';

  /// Vidéo du modal vue jusqu'au bout (mêmes propriétés).
  static const videoModalVideoCompleted = 'video_modal_video_completed';

  /// Bouton secondaire du modal (« Commencer », « Plus tard ») touché
  /// (mêmes propriétés).
  static const videoModalDismissed = 'video_modal_dismissed';

  /// Case « Ne plus afficher » cochée puis modal fermé ou bouton touché
  /// (mêmes propriétés) : réponse définitive pour la version.
  static const videoModalDontShowAgain = 'video_modal_dont_show_again';

  // ── Informations fiscales (déclaration DAC7, jamais bloquante) ─────────
  /// Écran « Informations fiscales » ouvert (propriétés `solicitation` :
  /// `SOLLICITER` / `DEJA_FOURNI` / `NE_PAS_SOLLICITER`, et `provided` : bool).
  /// Jamais le numéro fiscal, la TVA ni leur longueur.
  static const taxInfoOpened = 'tax_info_opened';

  /// Informations fiscales enregistrées (propriété `edit` : bool, vrai si le
  /// voyageur modifiait des informations déjà fournies). Aucune valeur saisie.
  static const taxInfoSaved = 'tax_info_saved';

  /// Enregistrement refusé ou impossible. Propriété `error_code` seule
  /// (`tax-info-invalid`, `network`, `unknown`…).
  static const taxInfoSaveFailed = 'tax_info_save_failed';

  /// « Plus tard » touché, sur l'écran ou sur la bannière du Profil : rien
  /// n'est enregistré, aucune conséquence (propriété `source` : `screen` /
  /// `banner`).
  static const taxInfoLater = 'tax_info_later';

  /// Bannière ou ligne « Informations fiscales » du Profil touchée (propriété
  /// `variant` : `banner` / `row`).
  static const profileTaxInfoTapped = 'profile_tax_info_tapped';

  /// « J'aime » posé sur une carte de trajet, confirmé par le serveur.
  static const tripLiked = 'trip_liked';

  /// « J'aime » retiré, confirmé par le serveur.
  static const tripUnliked = 'trip_unliked';

  /// « J'aime » refusé ou impossible. Propriété `error_code` seule
  /// (`trip-like-own-trip`, `network`, `unknown`…).
  static const tripLikeFailed = 'trip_like_failed';

  /// Visiteur sans compte qui touche le cœur ou l'icône de partage d'une
  /// carte de trajet : feuille de connexion ouverte. Le motif (j'aime ou
  /// partage) n'est pas mesuré.
  static const tripLikeLoginPrompted = 'trip_like_login_prompted';

  /// Bouton de partage d'une carte de trajet touché.
  static const tripCardShareTapped = 'trip_card_share_tapped';

  // Confirmations de remise et de livraison (yadony-back #809)

  /// Fenêtre bloquante affichée sur un nouvel écran. Propriétés `kind`
  /// (`ask_sender_handover`…) et `count` (colis concernés).
  static const pendingConfirmationShown = 'pending_confirmation_shown';

  /// Réponse acceptée par le serveur. Propriétés `kind`, `answer`
  /// (`handed_over`, `not_yet`…) et `count`.
  static const pendingConfirmationAnswered = 'pending_confirmation_answered';

  /// Réponse refusée ou impossible. Propriétés `kind`, `answer`,
  /// `error_code`.
  static const pendingConfirmationFailed = 'pending_confirmation_failed';

  /// Sortie de la fenêtre touchée. Propriétés `kind`, `exit`
  /// (`conversation`/`messages`/`support`).
  static const pendingConfirmationExitTapped =
      'pending_confirmation_exit_tapped';

  /// Photo d'une remise ou d'une livraison envoyée. Propriétés `stage`
  /// (`handover`/`delivery`), `surface`.
  static const declarationPhotoAdded = 'declaration_photo_added';

  /// Photo non envoyée. Propriétés `stage`, `error_code`.
  static const declarationPhotoFailed = 'declaration_photo_failed';

  /// Déclaration faite depuis la fiche du colis ou la conversation.
  /// Propriétés `action`, `surface` (`parcel`/`chat`), `with_photo`.
  static const parcelDeclarationSubmitted = 'parcel_declaration_submitted';

  /// Déclaration refusée ou impossible. Propriétés `action`, `surface`,
  /// `error_code`.
  static const parcelDeclarationFailed = 'parcel_declaration_failed';

  // Colis hors Yadony (colis confié en main propre, suivi par le voyageur)

  /// Geste du voyageur sur un colis hors Yadony, accepté par le serveur.
  /// Propriété `action` : `handover`/`arrive`/`deliver`/`return`/`cancel`.
  /// Jamais le nom, le téléphone ni le numéro du colis.
  static const externalParcelAction = 'external_parcel_action';

  /// Geste refusé ou impossible. Propriétés `action`, `error_code`
  /// (`AppException.code`, `unknown` sans code).
  static const externalParcelActionFailed = 'external_parcel_action_failed';

  /// Colis hors Yadony enregistré par le voyageur (formulaire « Nouveau
  /// colis »). Propriété `weight_bucket` : tranche de poids (`<5`, `5-10`,
  /// `10-20`, `20+`), jamais le poids exact, ni nom ni téléphone.
  static const externalParcelCreated = 'external_parcel_created';

  /// Enregistrement impossible. Propriétés `error_code` (`AppException.code`,
  /// `unknown` sans code) et `stage` : `photo` (envoi de la photo) ou `create`
  /// (création du colis).
  static const externalParcelCreateFailed = 'external_parcel_create_failed';

  /// Geste de partage d'un colis hors Yadony (feuille « Prévenir »).
  /// Propriétés `channel` : `whatsapp` (conversation avec le numéro),
  /// `whatsapp_share` (WhatsApp sans numéro exploitable), `sms` (application
  /// SMS du téléphone), `copy` (lien copié) ; `moment` : `creation` (après
  /// l'enregistrement) ou `arrival` (colis arrivé). Jamais le numéro ni le
  /// texte du message.
  static const externalParcelShared = 'external_parcel_shared';

  /// Lecture de « Mes colis hors Yadony » (`GET /me/external-parcels`) en
  /// échec, pour l'expéditeur ou le destinataire rattaché. Propriété
  /// `error_code` (`AppException.code`, `unknown` sans code). Jamais émis sur
  /// un 404 (fonction éteinte ou back sans le lot : état « indisponible »,
  /// silencieux).
  static const externalParcelListFailed = 'external_parcel_list_failed';

  /// Feuille de détail d'un colis hors Yadony ouverte depuis Mes colis.
  /// Propriétés `role` (`sender`/`recipient`) et `status` (statut du colis).
  /// Jamais le nom, le numéro DON ni les villes.
  static const externalParcelDetailOpened = 'external_parcel_detail_opened';

  /// « Ouvrir le suivi » touché dans cette feuille. Propriétés `role` et
  /// `opened` : le navigateur s'est ouvert sur le lien de suivi (faux : lien
  /// absent ou refusé par le système).
  static const externalParcelTrackingOpened = 'external_parcel_tracking_opened';

  /// Colis hors Yadony rattaché au compte (`POST /me/external-parcels/claim`
  /// accepté), depuis le numéro saisi dans Suivi ou depuis un lien de suivi.
  /// Propriété `via` : `number` / `link`. Jamais le numéro DON ni le jeton.
  static const externalParcelClaimed = 'external_parcel_claimed';

  /// Rattachement refusé ou impossible. Propriétés `error_code`
  /// (`external-parcel-not-yours` pour tous les refus du serveur, `RATE_LIMITED`
  /// pour 429, `feature-disabled` pour 404, `AppException.code` sinon,
  /// `unknown` sans code) et `via`. Jamais le numéro DON ni le jeton.
  static const externalParcelClaimFailed = 'external_parcel_claim_failed';

  /// Lien de suivi d'un colis hors Yadony ouvert dans l'app
  /// (`https://yadony.com/c/{jeton}` ou `yadony://external-parcel?token=`).
  /// Propriétés `signed_in` et `valid` (jeton au bon format). Jamais le jeton.
  static const externalParcelLinkOpened = 'external_parcel_link_opened';

  // Colis achat en ligne (shopping). Aucune de ces mesures ne porte d'adresse,
  // de nom, de téléphone, de numéro de commande, de lien ni de montant :
  // seulement `merchant` (code d'une boutique connue, absent pour « Autre »),
  // `weight` (kg), `conform`, `reason` (motif de problème) et `error_code`
  // (`shoppingEventProperties`, `features/shopping/domain/shopping_analytics.dart`).

  /// Demande de colis achat en ligne créée avec succès : « Réserver »
  /// (`ShoppingProposalCubit.submit`), seul chemin depuis le
  /// lot 3 (le formulaire « Faire une demande » n'achète plus en ligne).
  /// Propriétés `merchant`, `weight`, `items` (articles de la sélection
  /// envoyés, 0 possible) et `proof` (`items`, `capture` ou `both` : ce qui
  /// prouve le panier), `shoppingParcelCreatedProperties`. Doublée de
  /// `trip_negotiation_proposed`, qui porte alors `parcel_kind: shopping`.
  static const shoppingParcelCreated = 'shopping_parcel_created';

  /// Accord de réception donné par le voyageur (`PUT …/reception-consent`
  /// accepté). Propriété `merchant`. Jamais l'adresse ni le nom sur le colis.
  static const shoppingConsentGiven = 'shopping_consent_given';

  /// Option « Je reçois des achats en ligne » enregistrée sur un trajet.
  static const shoppingTripOptionSaved = 'shopping_trip_option_saved';

  /// Option refusée par le back, ou adresse impossible à enregistrer.
  static const shoppingTripOptionFailed = 'shopping_trip_option_failed';

  /// Accord de réception refusé par le back ou impossible
  /// (`shopping-consent-locked`, adresse incomplète, réseau…). Propriétés
  /// `merchant`, `error_code` (`unknown` sans code). Jamais l'adresse, le nom
  /// sur le colis ni le message d'erreur.
  static const shoppingConsentFailed = 'shopping_consent_failed';

  /// Adresse de réception du voyageur copiée par l'expéditeur (« Tout
  /// copier », « Copier » d'une ligne ou du téléphone, ou une puce de la
  /// barre de copie au-dessus du clavier). Propriétés `merchant` (code de la
  /// boutique de la vitrine, `shoppingVitrineAnalyticsCode`, comme les
  /// mesures de sélection et de colis ; à défaut le code d'une boutique
  /// embarquée reconnue par son nom ; absent sinon), `field`
  /// (`all`, `name`, `street`, `extra`, `postal_code` (barre seulement),
  /// `city`, `phone` : le champ, jamais sa valeur), `surface` (`card` :
  /// carte « Livrer chez » ; `sheet` : feuille « Adresse de … » de la fiche du
  /// colis ; `keyboard_bar` : barre de copie du site marchand, clavier ouvert).
  static const shoppingAddressCopied = 'shopping_address_copied';

  /// Ligne touchée dans la fiche d'un achat en ligne, côté client
  /// (`ShoppingParcelLines`). Propriétés `line` (nom technique de la ligne :
  /// `order`, `order_number`, `address`, `reception`, `items`, `tracking`,
  /// `places`, `pickup_code`, `recipient`, `transport`, `late`) et `merchant`.
  /// Jamais un nom, une adresse, un numéro, un article ni un montant.
  static const shoppingParcelLineOpened = 'shopping_parcel_line_opened';

  /// Article coché ou décoché dans « Mettez ces articles dans le panier », sur
  /// le site ouvert pour commander un colis (`ShoppingCartChecksCubit`).
  /// Propriétés `merchant`, `checked`, `done`, `total` (des nombres). Jamais un
  /// nom ni un lien d'article.
  static const shoppingCartItemChecked = 'shopping_cart_item_checked';

  /// « Ouvrir » d'un article de cette liste : sa page se charge dans le même
  /// écran. Propriété `merchant`.
  static const shoppingCartItemOpened = 'shopping_cart_item_opened';

  /// Colis resté à quai : le client attend le prochain voyage
  /// (`ShoppingNextTripCubit`). Propriétés `merchant`, `has_date` (un prochain
  /// voyage est déjà publié).
  static const shoppingWaitChosen = 'shopping_wait_chosen';

  /// Colis resté à quai : le voyageur l'a ajouté à l'un de ses trajets
  /// (`ShoppingNextTripCubit`). Propriétés `merchant`, `trips` (trajets
  /// proposés).
  static const shoppingNextTripAdded = 'shopping_next_trip_added';

  /// Colis resté à quai : geste refusé par le back ou impossible. Propriétés
  /// `merchant`, `action` (`wait` / `read` / `add`), `error_code`.
  static const shoppingNextTripFailed = 'shopping_next_trip_failed';

  /// Étape d'un achat en ligne franchie sans geste du client, mesurée quand
  /// son écran la montre (`ShoppingReachedLog`). Propriétés `step` (`agreed` /
  /// `booked` / `received` / `delivered`), `merchant`. Une fois par colis et
  /// par étape sur le téléphone, les étapes sautées comprises.
  static const shoppingStepReached = 'shopping_step_reached';

  /// Commande enregistrée par l'expéditeur (`POST …/shopping/orders`).
  /// Propriété `merchant`. Jamais le numéro, le montant ni le lien de suivi.
  static const shoppingOrderRecorded = 'shopping_order_recorded';

  /// Ajout, modification ou suppression d'une commande refusé par le back ou
  /// impossible (une saisie refusée sans appel réseau n'est pas mesurée).
  /// Propriétés `merchant`, `action` (`add`/`update`/`delete`), `error_code`.
  static const shoppingOrderFailed = 'shopping_order_failed';

  /// Réception conforme enregistrée par le voyageur. Propriétés `merchant`,
  /// `weight` (poids réel), `conform` (`true`).
  static const shoppingReceptionConfirmed = 'shopping_reception_confirmed';

  /// Réception avec un problème enregistrée. Propriétés `merchant`, `weight`,
  /// `conform` (`false`), `reason` (`forbidden_content`, `missing_or_different`,
  /// `damaged`, `other`). Jamais le mot laissé à l'expéditeur.
  static const shoppingReceptionProblem = 'shopping_reception_problem';

  /// Réception refusée par le back ou impossible. Propriétés `merchant`,
  /// `conform`, `error_code`.
  static const shoppingReceptionFailed = 'shopping_reception_failed';

  /// Carton arrivé après l'annulation déclaré par le voyageur
  /// (`POST …/shopping/stray-arrival` accepté). Propriété `merchant`. Jamais
  /// le commentaire ni les photos.
  static const shoppingStrayDeclared = 'shopping_stray_declared';

  /// Déclaration du carton refusée par le back ou impossible (409
  /// `shopping-stray-already-declared`, `shopping-stray-not-allowed`,
  /// réseau…). Propriétés `merchant`, `error_code` (`unknown` sans code).
  /// Jamais le commentaire, les photos ni le message d'erreur.
  static const shoppingStrayFailed = 'shopping_stray_failed';

  /// Vitrine Shopping (`/shopping`) ouverte depuis la tuile du nouvel
  /// accueil (`ShoppingHomeCubit.opened`, une fois par écran). Aucune
  /// propriété.
  static const shoppingOpened = 'shopping_opened';

  /// Site d'un marchand ouvert depuis la vitrine (`ShoppingHomeCubit.siteOpened`).
  /// Propriétés `source` (`merchant` : boutique touchée, `search_link` : lien
  /// collé dans la recherche, `other_site` : « Autre site ») et `merchant`
  /// (code d'une boutique de la vitrine, absent pour un site inconnu). Jamais
  /// l'adresse, l'hôte ni un nom saisi.
  static const shoppingMerchantOpened = 'shopping_merchant_opened';

  /// Section « En cours » de la vitrine affichée avec au moins un élément
  /// (`ShoppingOngoingCubit.shown`, une fois par écran, les colis lus).
  /// Propriétés, des nombres seulement : `selection_items` (articles de la
  /// sélection), `to_order` (colis acceptés à commander), `to_pay`
  /// (transports à payer), `in_discussion`. Jamais un nom, un identifiant, une
  /// boutique ni un montant.
  static const shoppingOngoingShown = 'shopping_ongoing_shown';

  /// Geste dans « En cours » (`ShoppingOngoingCubit.tapped`). Propriétés
  /// `action` (`order` / `parcel` / `pay` / `thread` / `resume` / `edit`) et
  /// `merchant` (code d'une boutique de la vitrine,
  /// `shoppingVitrineAnalyticsCode`, absent sinon). « Réserver » reste
  /// `shopping_find_traveler_tapped`. Jamais l'adresse du site, un nom ni un
  /// identifiant.
  static const shoppingOngoingTapped = 'shopping_ongoing_tapped';

  /// Lecture de « En cours » en échec, sans message : la dernière liste reste
  /// (`ShoppingOngoingCubit`, une mesure par lecture, liste ou fiche d'un
  /// colis). Propriété `error_code` (`AppException.code`, `unknown` sans
  /// code). Jamais sur la fiche en 404 (colis disparu), ni pour un visiteur
  /// ou fonction éteinte (rien n'est lu).
  static const shoppingOngoingFailed = 'shopping_ongoing_failed';

  /// Site d'un marchand affiché dans l'app (`/shopping/site`,
  /// `ShoppingSiteCubit.opened`, une fois par écran), quelle que soit
  /// l'entrée (vitrine, ou « Commander chez » d'un colis). Propriétés
  /// `merchant` (code d'une boutique connue ou servie par le back, de la
  /// forme `[a-z0-9_-]{1,40}` ; absent pour un autre site) et `with_parcel`
  /// (ouvert pour un colis déjà demandé). Jamais l'adresse ni l'hôte.
  static const shoppingSiteOpened = 'shopping_site_opened';

  /// « Aide » touché sur le site du marchand : feuille « carte refusée »
  /// ouverte (`ShoppingSiteCubit.helpOpened`). Propriété `merchant` (même
  /// règle que `shopping_site_opened`).
  static const shoppingSiteHelpOpened = 'shopping_site_help_opened';

  /// « Ouvrir dans le navigateur » : la page du site du marchand s'est
  /// ouverte dans le navigateur du téléphone
  /// (`ShoppingSiteCubit.browserOpened`). Propriétés `merchant` (même règle
  /// que `shopping_site_opened`) et `surface` : `help` (feuille d'aide, carte
  /// refusée ou banque qui ne s'affiche pas) ou `error` (vue d'erreur de la
  /// page). Rien si le navigateur ne s'ouvre pas. Jamais l'adresse ni l'hôte.
  static const shoppingSiteBrowserOpened = 'shopping_site_browser_opened';

  /// La page principale du site du marchand ne se charge pas (les
  /// sous-ressources sont ignorées) : vue d'erreur avec « Réessayer »
  /// (`ShoppingSiteCubit.mainFrameFailed`). Propriétés `merchant`,
  /// `error_code` (code de la WebView), `error_type` (type d'erreur de la
  /// WebView, absent s'il est inconnu). Jamais l'adresse ni la description
  /// de l'erreur, qui peut la contenir.
  static const shoppingSiteLoadFailed = 'shopping_site_load_failed';

  /// Page de paiement d'un marchand affichée sans l'adresse d'un voyageur :
  /// feuille « Attendez avant de payer » ouverte, une fois par ouverture du
  /// site (`ShoppingSiteCubit.takePayGuard`). Propriété `merchant` (même
  /// règle que `shopping_site_opened`). Jamais l'adresse de la page.
  static const shoppingPayGuardShown = 'shopping_pay_guard_shown';

  /// Réponse à cette feuille (`ShoppingSiteCubit.payGuardAnswered`).
  /// Propriétés `merchant` et `choice` : `find_traveler`, `make_list`,
  /// `pay_anyway` ou `dismissed` (fermée au geste).
  static const shoppingPayGuardChoice = 'shopping_pay_guard_choice';

  /// « Trouver un voyageur » touché dans « Ma liste » ou dans « En
  /// cours » de la vitrine (`ShoppingSelectionCubit.findTraveler`) : l'achat est gardé en
  /// brouillon (boutique et articles de cette boutique dans la sélection,
  /// jamais de lien de panier) et « Choisir un voyageur »
  /// (`/shopping/voyageurs`) s'ouvre.
  /// Propriétés `merchant` (même code que `shopping_site_opened`, absent
  /// pour un autre site), `items` (articles de la boutique dans le
  /// brouillon, 0 possible pour la boutique du site) et `surface` (`sheet` :
  /// « Ma liste », `home` : « En cours », `pay_guard` : feuille « Attendez
  /// avant de payer », `site_bar` : « Réserver » sous le site). Jamais l'adresse de la page ni l'hôte.
  static const shoppingFindTravelerTapped = 'shopping_find_traveler_tapped';

  /// Accueil Shopping : au moins un voyageur part vers la ville choisie
  /// (`ShoppingDeparturesCubit`, à l'ouverture et à chaque changement de
  /// ville ; jamais sur la relecture silencieuse du retour). Propriété `count`
  /// (départs lus). Jamais la ville, un trajet ni un nom.
  static const shoppingDeparturesViewed = 'shopping_departures_viewed';

  /// Même lecture sans aucun départ : « Personne ne part vers… ». Aucune
  /// propriété, jamais la ville.
  static const shoppingDeparturesEmpty = 'shopping_departures_empty';

  /// Prochains départs illisibles : à la première lecture, l'accueil d'avant
  /// s'affiche sans message ; ensuite, la liste reste. Propriété `error_code`
  /// (`AppException.code`, `unknown` sans code).
  static const shoppingDeparturesFailed = 'shopping_departures_failed';

  /// Voyageur choisi sur l'accueil Shopping (jamais le premier, choisi
  /// d'office). Propriétés `rank` (place dans la liste, à partir de 1) et
  /// `source` : `list` (touché), `late_shop` (raccourci d'une boutique en
  /// retard), `link` (feuille du lien d'un article).
  static const shoppingDepartureChosen = 'shopping_departure_chosen';

  /// Autre ville de livraison choisie sur l'accueil Shopping. Aucune
  /// propriété, jamais la ville.
  static const shoppingDestinationChanged = 'shopping_destination_changed';

  /// Voyageur choisi revérifié à « Réserver » (`ShoppingTripCheckCubit`).
  /// Propriétés `outcome` : `ready` (la proposition s'ouvre), `gone` (complet,
  /// parti ou trop proche : les autres voyageurs), `error` (illisible : la
  /// liste), et `error_code` pour `error`.
  static const shoppingTripChecked = 'shopping_trip_checked';

  /// « Choisir un voyageur » (`/shopping/voyageurs`) affiché avec
  /// au moins un trajet compatible, à l'ouverture et à chaque relecture
  /// (`ShoppingTripsCubit`). Propriétés `merchants` (boutiques de la
  /// proposition, nombre), `slow` (boutique à livraison lente) et `count`
  /// (trajets de la première page). Jamais de date, de boutique ni de trajet.
  static const shoppingTripsViewed = 'shopping_trips_viewed';

  /// Même vue sans aucun trajet compatible : « Aucun voyageur ne part assez
  /// tard pour cette commande » (`ShoppingTripsCubit`). Propriété `slow`.
  static const shoppingTripsEmpty = 'shopping_trips_empty';

  /// Même vue illisible (`ShoppingTripsCubit`). Propriétés `error_code`
  /// (`AppException.code`, `unknown` sans code) et `stage` : `load` (vue
  /// entière : ouverture, relance) ou `load_more` (page suivante, la liste
  /// reste). Jamais de date, de boutique ni de trajet.
  static const shoppingTripsFailed = 'shopping_trips_failed';

  /// « Créer une alerte » de l'état vide touché : le formulaire d'alerte
  /// s'ouvre prérempli (`ShoppingTripsCubit.alertTapped`). Propriété `slow`.
  static const shoppingTripsAlertTapped = 'shopping_trips_alert_tapped';

  /// Trajet touché dans « Choisir un voyageur » : la proposition
  /// s'ouvre (`ShoppingTripsCubit.chooseTrip`). Propriété `rank` (place du
  /// trajet dans la liste, à partir de 1). Jamais l'identifiant du trajet.
  static const shoppingTripChosen = 'shopping_trip_chosen';

  /// Étape de « Réserver » affichée (`ShoppingReserveCubit`,
  /// `/shopping/proposer`), à l'ouverture puis à chaque changement. Propriétés
  /// `step` (1 colis, 2 personne, 3 paiement, 4 relecture) et `merchant` (code
  /// d'une boutique de la vitrine, `shoppingVitrineAnalyticsCode`, absent
  /// sinon). Jamais un article, un prix ni la personne.
  static const shoppingReserveStepViewed = 'shopping_reserve_step_viewed';

  /// Demande d'un achat en ligne envoyée au voyageur, SANS AUCUN paiement
  /// (`ShoppingProposalCubit.submit`, écran « Réserver »
  /// `/shopping/proposer`, `POST
  /// /announcements/{id}/bids/negotiation` avec le bloc `shopping`). Le
  /// transport se paie après l'accord du voyageur. Propriétés `items`
  /// (articles envoyés), `merchants` (boutiques, 1), `method` (`card` /
  /// `mobile_money` / `cash`), `weight_by_hand` (le client a changé le poids
  /// proposé), `price_offered` (il a proposé son prix) et `bid_id`
  /// (identifiant technique du fil, le même que
  /// `trip_negotiation_accepted.bid_id` : relie l'accord, souvent donné par
  /// le voyageur). Jamais un nom d'article, un lien, un
  /// prix ni un destinataire.
  static const shoppingProposalSent = 'shopping_proposal_sent';

  /// Proposition d'une commande en ligne refusée par le back ou impossible
  /// (`ShoppingProposalCubit.submit`). Propriété `code` (`AppException.code`,
  /// `unknown` sans code : `shopping-delivery-too-early`,
  /// `shopping-delivery-fixed`, `shopping-agreement-pending`,
  /// `negotiation-rate-limited`, `contact-kyc-required`…).
  static const shoppingProposalFailed = 'shopping_proposal_failed';

  /// Demande d'un achat en ligne ouverte (`/bids/{id}/negotiation`) : la
  /// conversation du colis, qui en est l'écran, vient d'être lue
  /// (`GET /conversations/bid/{bidId}`). Pas depuis Messages, où elle est déjà
  /// là. Propriété `role` (`sender` / `traveler`, rôle du lecteur). Jamais de
  /// nom.
  static const shoppingThreadChatOpened = 'shopping_thread_chat_opened';

  /// Résumé épinglé d'une demande d'achat déplié ou replié par le lecteur.
  /// Propriétés `expanded` (booléen) et `role` (`sender` / `traveler`).
  static const shoppingRequestSummaryToggled =
      'shopping_request_summary_toggled';

  /// Phrase toute prête touchée par le client, sa demande envoyée : elle
  /// remplit la saisie. Propriété `position` (1 ou 2), jamais le texte.
  static const shoppingQuickReplyUsed = 'shopping_quick_reply_used';

  /// Onglet touché dans le colis d'un achat en ligne. Propriétés `tab`
  /// (`parcel` / `discussion`) et `role` (`sender` / `traveler`, rôle du
  /// lecteur).
  static const shoppingParcelTabOpened = 'shopping_parcel_tab_opened';

  /// Carte du bas du site marchand affichée dans un nouvel état
  /// (`ShoppingSiteCardCubit`, une mesure par changement d'état, jamais deux
  /// fois de suite le même) : 1 « Avant de payer, trouvez un voyageur »,
  /// 2 « Livrer chez [prénom] », 3 choix du colis. Propriétés `state`
  /// (1, 2 ou 3) et `count` (colis qui attendent leur commande). Jamais
  /// d'adresse, de nom ni d'identifiant.
  static const shoppingSiteCardState = 'shopping_site_card_state';

  /// « C'est commandé » touché dans la carte du bas du site marchand :
  /// la feuille de commande s'ouvre (`ShoppingSiteCardCubit.beginOrder`, une
  /// fois par feuille). Propriétés `merchant` (boutique connue seulement,
  /// comme `shopping_order_recorded`) et `state` (2 ou 3). L'enregistrement
  /// lui-même reste `shopping_order_recorded`.
  static const shoppingOrderTappedFromSite = 'shopping_order_tapped_from_site';

  /// Carte du bas du site marchand : une lecture a échoué, la carte retombe
  /// sur l'état 1 sans message (`ShoppingSiteCardCubit`). Propriétés `stage`
  /// (`list` : colis acceptés, `GET /bids/me` ; `detail` : fiche du colis
  /// choisi, `GET /bids/{id}`) et `error_code` (`AppException.code`,
  /// `unknown` sans code). Jamais sur la fiche en 404 (colis disparu), ni
  /// pour un colis écarté parce qu'il n'attend plus sa commande ou n'a pas
  /// d'adresse. Jamais d'adresse, de nom, d'identifiant ni de message.
  static const shoppingSiteCardFailed = 'shopping_site_card_failed';

  /// « Ajouter » sur le site d'un marchand : une nouvelle
  /// ligne entre dans la sélection (`ShoppingSelectionCubit.addFromRead`,
  /// rien pour une page déjà dans la sélection, simplement mise à jour).
  /// L'ajout réussit toujours sur une page d'article (lot 2c). Propriétés
  /// `merchant` (code d'une boutique de la vitrine, absent pour un autre
  /// site), `source` (`page` : lu sur la fiche, `title` : au titre de la
  /// page), `read` (seulement pour `title` : `no_metadata`,
  /// `sensitivePage` ou `invalidResult`), `variant` (vrai : « Ajouter une
  /// autre taille »), `with_price`, `with_image` et `count` (articles de la
  /// sélection après l'ajout). Jamais le nom de l'article, son lien ni
  /// l'hôte.
  static const shoppingSelectionItemAdded = 'shopping_selection_item_added';

  /// « Ajouter » sans ajout (`ShoppingSelectionCubit`).
  /// Propriétés `merchant` et `reason` : `blockedPage` (panier, caisse,
  /// paiement, connexion ou compte, aucun script lancé), `listingPage`
  /// (résultats de recherche, liste, catégorie ou accueil du site, aucun
  /// script, rien d'ajouté au titre de la page), `pageChanged`,
  /// `invalidResult` (adresse de la page illisible : rien à ajouter) ou
  /// `full` (20 articles déjà). Jamais le nom, le lien ni l'hôte.
  static const shoppingSelectionReadFailed = 'shopping_selection_read_failed';

  /// « Valider » de la feuille de précisions d'un article de la sélection
  /// (`ShoppingSelectionCubit.updateDetails`). Propriétés `merchant` (même
  /// règle), `quantity` (quantité de la ligne gardée), `with_options`,
  /// `with_price` et `merged` (la ligne a fondu dans une ligne identique).
  /// Jamais les précisions, le nom, le prix ni le lien.
  static const shoppingSelectionDetailsSaved =
      'shopping_selection_details_saved';

  /// Feuille de précisions fermée sans « Valider » (« Passer », glissement,
  /// retour ; `ShoppingSelectionCubit.detailsSkipped`). Propriétés
  /// `merchant` (même règle) et `merged`.
  static const shoppingSelectionDetailsSkipped =
      'shopping_selection_details_skipped';

  /// Image d'un article lu sur sa fiche non gardée : l'article reste dans la
  /// sélection, sans image (`ShoppingImageFetcher` borné : `https`, 3
  /// redirections, 5 Mo, JPEG, PNG ou WebP reconnu aux octets, dimensions
  /// lues dans l'en-tête, 10 s). Propriétés `merchant` (code d'une boutique
  /// de la vitrine, absent pour un autre site) et `reason` (`notHttps`,
  /// `redirectNotHttps`, `tooManyRedirects`, `httpError`, `notImage` (y
  /// compris un en-tête aux dimensions illisibles ou nulles), `tooLarge`,
  /// `tooManyPixels` (plus de 8000 px de côté ou de 40 mégapixels),
  /// `timeout`, `network`). Émise aussi par
  /// `ShoppingProposalCubit` avec `reason: upload` quand le
  /// téléversement de l'image d'un article de la proposition échoue (quota
  /// `photo-upload-quota-exceeded`, réseau) : l'article part sans image.
  /// Jamais l'adresse de l'image ni l'hôte.
  static const shoppingSelectionImageFailed = 'shopping_selection_image_failed';

  /// « Ma liste » ouverte par le sac de la barre du site marchand
  /// (`ShoppingSelectionCubit.selectionOpened`). Propriétés `count`
  /// (articles de la sélection) et `merchants` (nombre de boutiques).
  /// Jamais un nom de boutique, d'article ni un hôte.
  static const shoppingSelectionOpened = 'shopping_selection_opened';

  /// « Retirer » touché sur un article de « Ma liste »
  /// (`ShoppingSelectionCubit.remove`, image supprimée du téléphone).
  /// Propriétés `merchant` (même règle) et `count` (articles restants dans
  /// la sélection). Jamais le nom de l'article ni son lien.
  static const shoppingSelectionItemRemoved = 'shopping_selection_item_removed';

  /// Boutique touchée dans « Continuer vos achats » de « Ma liste »
  /// (`ShoppingSelectionCubit.merchantSwitched`) : le site de cette boutique
  /// remplace celui d'où la feuille a été ouverte, la sélection reste.
  /// Propriétés `merchant` (code de la boutique de la vitrine touchée,
  /// `shoppingVitrineAnalyticsCode`) et `count` (articles de la sélection).
  /// Jamais le nom de la boutique, l'adresse ni l'hôte.
  static const shoppingSelectionMerchantSwitched =
      'shopping_selection_merchant_switched';

  /// « Voir l'article » touché sur un article de la sélection d'une demande
  /// achat en ligne (`ShoppingItemsList`, vue du voyageur ou de
  /// l'expéditeur) et la page ouverte dans le navigateur du téléphone.
  /// Propriétés `merchant` (code de la boutique de la vitrine,
  /// `shoppingVitrineAnalyticsCode`, comme `shopping_parcel_created` ; à
  /// défaut le code d'une boutique embarquée reconnue par son nom,
  /// `shoppingMerchantAnalyticsCode` ; absent sinon) et `role`
  /// (`traveler`/`sender`). Jamais le nom de l'article, son lien, son prix,
  /// l'hôte ni l'image. Émis depuis le widget (geste d'intention sans état
  /// métier).
  static const shoppingItemLinkOpened = 'shopping_item_link_opened';

  /// Roue des récompenses ouverte (`WheelScreen`), une fois par écran, état
  /// lu. Propriétés `kind` (`normal` / `gold`), `status` (statut de la roue).
  static const wheelOpened = 'wheel_opened';

  /// Résultat d'un tour montré (`WheelSpinCubit`). Propriétés `kind`,
  /// `source` (`screen` / `modal`), `won`, `prize` (`none` / `feeCode` /
  /// `wallet` / `unknown`), `percent` (réduction des frais seulement), `late`
  /// (tour précédent resté sans résultat). Jamais le code ni le montant.
  static const wheelSpun = 'wheel_spun';

  /// Tour sans réponse ou refusé. Propriétés `kind`, `source`, `error_code`.
  static const wheelSpinFailed = 'wheel_spin_failed';

  /// « J'ai 18 ans ou plus » enregistré par le serveur. Aucune propriété.
  static const wheelAgeConfirmed = 'wheel_age_confirmed';

  /// Objectif touché. Propriétés `objective` (type du serveur), `source`
  /// (`screen` / `modal`).
  static const wheelObjectiveTapped = 'wheel_objective_tapped';

  /// Code gagné copié. Propriété `source` (`win_sheet` / `rewards`). Jamais
  /// le code.
  static const rewardCodeCopied = 'reward_code_copied';

  /// Fenêtre de la roue ouverte à un moment clé (`WheelMomentHost`).
  /// Propriétés `moment`, `content` (`NORMAL` / `GOLD` / `OBJECTIVE`).
  static const wheelModalShown = 'wheel_modal_shown';

  /// Fenêtre de la roue refermée sans jouer ni suivre l'objectif. Propriétés
  /// `moment`, `content`, `action` (`later` / `closed`).
  static const wheelModalDismissed = 'wheel_modal_dismissed';
}
