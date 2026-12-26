import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

class HiveService {
  static const String offlineQueueBox = 'offline_queue';
  static const String userPrefsBox = 'user_prefs';

  // Feuille « Ne manquez aucun appel » (appels Yadony sur l'écran verrouillé,
  // FLUTTER-92), montrée une seule fois par installation.
  static const String kCallLockScreenPromptShown =
      'call_lock_screen_prompt_shown';

  // Carte d'introduction du hub Activités, fermée manuellement (X).

  /// Relance du consentement de mesure d'usage (feuille de l'accueil) pour un
  /// compte qui n'a pas répondu : nombre d'affichages et date du dernier
  /// (3 affichages max, 3 jours d'écart).
  static const String kConsentReminderCount = 'consent_reminder_count';
  static const String kConsentReminderLastAt = 'consent_reminder_last_at';

  /// Colis à recevoir dont le bandeau « Un colis vous attend » de l'accueil a
  /// été fermé (liste d'identifiants de colis, YADONY-FLUTTER-PROD-12).
  static const String kReceptionsPromptDismissed =
      'receptions_prompt_dismissed';

  // ── Préférences app ──────────────────────────────────────────────────────
  static const String kThemeMode = 'theme_mode'; // 'system' | 'light' | 'dark'
  static const String kLanguageCode = 'language_code'; // 'system' | 'fr' | 'en'
  // Billets d'avion visibles dans Activités (bloc + alertes prix), propre à
  // l'appareil. Absente = visibles.
  static const String kFlightsVisible = 'flights_visible'; // bool
  // L'utilisateur a retiré lui-même le filtre « Pour mes trajets » du mode
  // Colis de l'accueil : on ne le réactive plus à sa place. Absente = pas de
  // refus (le filtre s'active seul pour un voyageur qui a un trajet actif).
  static const String kHomeMatchingTripsOptedOut =
      'home_matching_trips_opted_out'; // bool
  // 'fav_destinations' (destinations favorites) n'est plus lue ni écrite
  // (FLUTTER-H5) : la clé peut subsister sur d'anciens appareils, sans effet.

  // Trajets épinglés en tête de « Mes trajets » (FLUTTER-FS), propres à
  // l'appareil. List<String> d'identifiants d'annonce.
  static const String kPinnedTripIds = 'pinned_trip_ids';

  // 3 dernières villes sélectionnées par champ, affichées au focus avant
  // frappe (voir RecentCityStore). List<Map> sérialisation CityModel.toJson().
  static const String kRecentDepartureCities = 'recent_departure_cities';
  static const String kRecentArrivalCities = 'recent_arrival_cities';

  // 5 dernières recherches de billets (onglet Billets, « Vos recherches »),
  // propres à l'appareil. List<Map> sérialisation FlightRecentSearch.toJson().
  static const String kFlightRecentSearches = 'flight_recent_searches';

  // ── Préférences métier ───────────────────────────────────────────────────
  static const String kWeightUnit = 'weight_unit'; // 'kg' | 'lbs'
  // Devise active, telle que renvoyée par le serveur (dérivée du pays) : une
  // des 7 devises de SupportedCurrency, jamais devinée côté client.
  static const String kCurrencyCode = 'currency_code';
  // Devise d'affichage (presentment, lot 8) : 'AUTO' = suivre la devise active,
  // sinon une des 7 devises. Purement visuelle, jamais verrouillee par le solde.
  static const String kDisplayCurrencyCode = 'display_currency_code';
  static const String kCountryCode =
      'country_code'; // ISO 3166-1 alpha-2, ou absent
  static const String kTravelerCountryUnsupported =
      'traveler_country_unsupported';
  static const String kDefaultPackageWeight = 'default_package_weight'; // int
  static const String kMinBidPrice = 'min_bid_price'; // int
  static const String kContactMode = 'contact_mode'; // String?
  static const String kResponseDelay = 'response_delay'; // int?

  // ── Accessibilité ────────────────────────────────────────────────────────
  // Clés héritées, lues une seule fois pour la migration puis supprimées.
  static const String kTextScale =
      'text_scale'; // 'small'|'normal'|'large'|'xlarge'
  static const String kHighContrast = 'high_contrast'; // bool
  static const String kReduceAnimations = 'reduce_animations'; // bool

  static const String kA11yFollowSystemTextScale =
      'a11y_follow_system_text_scale'; // bool
  static const String kA11yTextScaleFactor = 'a11y_text_scale_factor'; // double
  static const String kA11yHighContrast =
      'a11y_high_contrast'; // 'system'|'on'|'off'
  static const String kA11yReduceMotion =
      'a11y_reduce_motion'; // 'system'|'on'|'off'
  static const String kA11yBoldText = 'a11y_bold_text'; // bool
  static const String kA11yUnderlineLinks = 'a11y_underline_links'; // bool
  static const String kA11yReinforceLabels = 'a11y_reinforce_labels'; // bool
  static const String kA11yPersistentMessages =
      'a11y_persistent_messages'; // bool
  static const String kA11yConfirmImportant = 'a11y_confirm_important'; // bool

  // ── Confidentialité ──────────────────────────────────────────────────────
  static const String kProfileVisibility =
      'profile_visibility'; // 'public' | 'limited'
  static const String kHidePhoneNumber = 'hide_phone_number'; // bool
  static const String kShowResidenceCountry = 'show_residence_country'; // bool
  static const String kShowLastSeen = 'show_last_seen'; // bool
  static const String kContactKycOnly = 'contact_kyc_only'; // bool

  // ── Sécurité ─────────────────────────────────────────────────────────────
  static const String kBiometricEnabled = 'biometric_enabled'; // bool
  static const String kAppLockBiometric = 'app_lock_biometric'; // bool

  // ── Assistant IA : bulle flottante ───────────────────────────────────────
  // Clé « v2 » depuis le 10/12/2026 : la bulle est désormais éteinte par
  // défaut. L'ancienne clé `assistant_bubble_enabled` valait `true` chez
  // presque tout le monde (les préférences sont réécrites en bloc à chaque
  // réglage) ; une nouvelle clé l'éteint aussi chez les comptes existants.
  static const String kAssistantBubbleEnabled =
      'assistant_bubble_enabled_v2'; // bool
  static const String kAssistantBubbleSide =
      'assistant_bubble_side'; // 'left' | 'right'
  // Hauteur relative de la bulle, de 0 à 1. Lue bornée, voir UserPreferencesModel.
  static const String kAssistantBubbleY = 'assistant_bubble_y'; // double
  static const String kAssistantHintSeen = 'assistant_hint_seen'; // bool
  // Première question posée à l'assistant : la mascotte de la bulle cesse de
  // saluer pour de bon (voir `AssistantMascottePeek`).
  static const String kAssistantQuestionAsked =
      'assistant_question_asked'; // bool
  // Passages terminés de la mascotte : au bout de cinq, elle ne sort plus.
  static const String kAssistantMascottePasses =
      'assistant_mascotte_passes'; // int
  // Accord pour l'envoi de questions et de textes dictés à un fournisseur d'IA
  // tiers (Apple 5.1.2(i)). Vidé avec la box à la déconnexion : chaque compte
  // donne le sien.
  static const String kAiConsentGranted = 'ai_consent_granted'; // bool

  // Réponse au partage de l'avancée du trajet avec l'expéditeur : 'granted' ou
  // 'declined', absente tant que la feuille n'a pas été montrée. Vidée avec la
  // box à la déconnexion.
  static const String kTrackingConsent = 'tracking_consent'; // String?

  // « Je pars » confirmé depuis cet appareil, par trajet : préfixe + id du
  // trajet. Le back n'expose pas departedAt. Vidé avec la box à la déconnexion.
  static const String kTripDepartedPrefix = 'trip_departed_'; // bool

  // ── Analytics (consentement RGPD opt-in) ─────────────────────────────────
  // null = pas encore demandé · true = accepté · false = refusé.
  static const String kAnalyticsConsent = 'analytics_consent'; // bool?
  // true une fois le SDK PostHog vérifié/réparé (identify parti en opt-out).
  static const String kPosthogIdentityRepaired =
      'posthog_identity_repaired_v1'; // bool
  // Groupe du test A/B de l'accueil (`control` / `test`), gardé dès qu'il est
  // reçu du flag PostHog pour ne pas changer d'un lancement à l'autre.
  static const String kHomeExperience = 'home_experience_v1'; // String?
  // Groupe du test A/B de la création de trajet en étapes (`control` / `test`),
  // gardé dès qu'il est reçu du flag `creation-trajet-etapes`.
  static const String kTripWizardExperiment =
      'trip_wizard_experiment_v1'; // String?

  /// Raccourcis « Récemment » de l'écran de recherche du nouvel accueil :
  /// dernières recherches (villes) et personnes ouvertes, par mode
  /// (`SearchRecentsStore`). Vidé avec `user_prefs` à la déconnexion.
  static const String kSearchRecents = 'search_recents_v1'; // List<Map>

  /// Rappel de paiement du site d'un marchand déjà montré sur ce téléphone
  /// (`ShoppingSiteBannerMemory`) : montré à la première visite seulement,
  /// ensuite dans l'aide « ? ». Effacé à la déconnexion.
  static const String kShoppingPaymentReminderSeen =
      'shopping_payment_reminder_seen'; // bool

  /// Dernière étape d'achat déjà mesurée de chaque colis (`ShoppingReachedLog`) :
  /// identifiant du colis → rang de l'étape. Effacé à la déconnexion.
  static const String kShoppingReachedSteps =
      'shopping_reached_steps'; // Map<String, int>

  /// Dernière ville de livraison choisie en tête du Shopping
  /// (`ShoppingDestinationMemory`). Effacée à la déconnexion.
  static const String kShoppingDestination = 'shopping_destination'; // Map
  // Code ISO-3166-1 alpha-2 détecté par GPS (ex: 'FR', 'SN'). Absent = non détecté.
  static const String kDetectedCountryCode = 'detected_country_code'; // String?

  Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(offlineQueueBox);
    await Hive.openBox(userPrefsBox);
  }

  Box<Map> get offlineQueue => Hive.box<Map>(offlineQueueBox);

  Box get userPrefs => Hive.box(userPrefsBox);

  ValueListenable<Box> listenUserPrefs({required List<String> keys}) =>
      userPrefs.listenable(keys: keys);
}
