import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:dony/app/app.dart';
import 'package:dony/app/initial_location.dart';
import 'package:dony/app/router.dart';
import 'package:dony/core/config/api_config.dart';
import 'package:dony/core/config/app_orientations.dart';
import 'package:dony/core/config/environment.dart';
import 'package:dony/core/config/flights_flag.dart';
import 'package:dony/core/config/payment_methods_flag.dart';
import 'package:dony/core/config/pro_flag.dart';
import 'package:dony/core/config/sms_auth_flag.dart';
import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/firebase/firebase_options.dart';
import 'package:dony/core/pricing/commission_grid_store.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_bloc_observer.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/error_reporting_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/services/stripe_reattach_listener.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/urgency/dony_urgency.dart';
import 'package:dony/features/app_update/data/services/app_update_service.dart';
import 'package:dony/features/config/data/config_repository.dart';
import 'package:dony/features/maintenance/bloc/maintenance_cubit.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/shopping/data/shopping_selection_vault.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

const _sentryDsn = String.fromEnvironment('SENTRY_DSN');

const _stripePublishableKey = String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');

const _posthogApiKey = String.fromEnvironment('POSTHOG_API_KEY');

const _posthogHost = String.fromEnvironment(
  'POSTHOG_HOST',
  defaultValue: 'https://eu.i.posthog.com',
);

/// Point d'accroche des outils de développement, appelé juste après
/// `WidgetsFlutterBinding.ensureInitialized()`.
///
/// Reste `null` en production : rien dans `lib/` ne le renseigne. Seul
/// `test_driver/main_dev.dart` y branche le pont de télécommande pour agent
/// IA (dépendance de développement, donc pas visible d'ici).
void Function()? devBindingHook;

Future<void> _bootstrap() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  devBindingHook?.call();
  // Edge-to-edge : l'app dessine derrière la barre nav Android.
  // systemNavigationBarColor transparent supprime le scrim noir par défaut.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations(appOrientations);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  // Maintient la native splash visible jusqu'à ce que Flutter soit prêt
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  // Symboles de date de toutes les locales : les formats suivent la langue
  // de l'app (AppL10n.localeName).
  await initializeDateFormatting();

  // Fail-fast on misconfigured release builds (a release shipped without
  // --dart-define-from-file would silently call http://localhost and use
  // an empty Stripe key).
  // E2E_ALLOW_HTTP (dart-define, jamais en release) : autorise un API_BASE_URL
  // http en build profile pour les tests perf locaux (flutter drive --profile
  // contre le backend dev). Faux par défaut → garde-fou release intact ; un
  // flag compile-time explicite ne peut pas survenir dans un vrai build store.
  const allowHttp = bool.fromEnvironment('E2E_ALLOW_HTTP');
  if (!kDebugMode) {
    if (!allowHttp && !kApiBaseUrl.startsWith('https://')) {
      throw StateError(
        'API_BASE_URL must use https in release builds (got "$kApiBaseUrl")', // i18n-ignore
      );
    }
    if (!_stripePublishableKey.startsWith('pk_')) {
      throw StateError(
        'STRIPE_PUBLISHABLE_KEY missing or malformed in release build', // i18n-ignore
      );
    }
  }

  // L'auto-init native Android (plugin google-services) peut avoir déjà créé
  // l'app [DEFAULT] avant ce point ; sur certains appareils (vu sur
  // Xiaomi/Unisoc, Android 15) re-passer les options lève alors
  // [core/duplicate-app] et plantait le démarrage. L'app existante est la
  // bonne : on ignore uniquement ce code, tout autre échec reste fatal.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }

  // Stripe doit être initialisé avant runApp
  Stripe.publishableKey = _stripePublishableKey;
  // Apple Pay : merchant ID Apple (effectif une fois le certificat Apple créé).
  Stripe.merchantIdentifier = 'merchant.app.yadony';
  // Retour de redirection PayPal vers l'app (scheme déjà déclaré natif).
  Stripe.urlScheme = 'yadony';
  await Stripe.instance.applySettings();
  // Android : réinitialise Stripe à chaque activité recréée sur le moteur en
  // cache (FLUTTER-CJ). Voir StripeReattachListener.
  StripeReattachListener(
    onError: (error, stackTrace) =>
        Sentry.captureException(error, stackTrace: stackTrace),
  ).start();

  await setupDependencies(apiBaseUrl: kApiBaseUrl);
  // Hive doit être ouvert avant runApp : AppPreferencesBloc accède à
  // userPrefs dès le premier build() de DonyApp.
  await getIt<HiveService>().init();

  // PostHog : init manuelle (clé via --dart-define-from-file).
  // Clé absente (ex: build dev sans variable) → service reste no-op, pas de crash.
  if (_posthogApiKey.isNotEmpty) {
    final config = PostHogConfig(_posthogApiKey)
      ..host = _posthogHost
      ..debug = kDebugMode
      // Opt-out par défaut : on bascule en opt-in uniquement après consentement.
      ..optOut = true
      ..sessionReplay = true
      // Textes et images visibles : les champs de saisie personnels, les
      // avatars, les photos plein écran et les feuilles de paiement sont
      // masqués un à un (`DonyReplayMask`), les écrans sensibles mis en pause
      // (`ReplayPrivacyObserver`). La carte reste noire : limite du SDK.
      ..sessionReplayConfig.maskAllTexts = false
      ..sessionReplayConfig.maskAllImages = false
      // Flags rechargés (démarrage, puis après chaque identification) : le
      // groupe du test A/B de l'accueil, lu peut-être avant la connexion, est
      // relu (`HomeExperienceCubit`).
      ..onFeatureFlags = getIt<FeatureFlagsService>().notifyReloaded;
    await Posthog().setup(config);
    // Rétablit l'état opt-in/out selon le consentement déjà stocké dans Hive.
    await getIt<AnalyticsService>().onConfigured();
  }
  // Sentry error reporting remains active when PostHog is disabled.
  Bloc.observer = AnalyticsBlocObserver(
    getIt<AnalyticsService>(),
    getIt<ErrorReportingService>(),
  );

  // NB : on ne déconnecte plus au démarrage sur un « appareil non enregistré ».
  // Ce contrôle était fail-dangerous : l'enregistrement d'appareil dépend d'un
  // token FCM (cf. NotificationService.uploadCurrentToken), or sur iOS sans APNs
  // ce token est null → l'appareil n'est jamais enregistré → « non enregistré »
  // était interprété à tort comme « révoqué » → signOut() à chaque ouverture →
  // OTP redemandé en boucle. La révocation cross-device doit être ré-appliquée
  // côté backend (rejet du token → 401), pas par une heuristique cliente.

  // Verrou de version minimale (min_supported_build, Firebase Remote Config) :
  // lecture instantanée de la dernière valeur connue (0 par défaut, jamais de
  // réseau ici) pour décider si TOUTES les routes doivent rediriger vers
  // /force-update dès ce lancement — voir le redirect de `appRouter`. Le
  // rafraîchissement réseau est lancé plus bas, non bloquant : une valeur
  // plus récente ne sera prise en compte qu'au prochain lancement.
  appUpdateRequired = await getIt<AppUpdateService>().isUpdateRequired();

  // Route d'entrée résolue à partir du seul état local (session Firebase, code
  // local, onboarding) : pas de health check bloquant, donc pas de second
  // splash. Le splash natif reste affiché jusqu'au premier frame de DonyApp,
  // qui appelle FlutterNativeSplash.remove().
  initialAppLocation = await resolveInitialLocation();

  // Mode maintenance (back-office) : écoute Firestore + relecture de
  // `/config/maintenance`, non bloquant. L'écran recouvre l'app dès la
  // première réponse.
  getIt<MaintenanceCubit>().start();

  // PostHogWidget capture les écrans du replay de session : sans lui,
  // `sessionReplay = true` n'enregistre rien. Inerte sans clé PostHog ou sans
  // consentement (opt-out par défaut, textes et images masqués).
  // Un changement d'onglet ne passe pas par les observateurs du navigateur
  // racine : le replay écoute donc le routeur lui-même.
  appRouter.routerDelegate.addListener(replayPrivacyObserver.evaluate);

  runApp(const PostHogWidget(child: DonyApp()));

  // Heavy async init runs after UI is displayed (no ANR risk)
  getIt<OfflineSyncService>().startListening();
  await getIt<NotificationService>().initialize();

  // Rafraîchit min_supported_build en arrière-plan (appel réseau Remote
  // Config) : non bloquant, la valeur mise à jour ne sera lue qu'au prochain
  // lancement (voir plus haut).
  unawaited(getIt<AppUpdateService>().refresh());

  // Mises à jour Remote Config en temps réel (app ouverte) : le modal de mise
  // à jour recommandée réagit dès que `recommended_build` change dans l'admin.
  // Une seule souscription pour toute la vie du processus ; une app en
  // arrière-plan relit à son prochain lancement.
  getIt<AppUpdateService>().startRealtimeUpdates();

  // Taux de commission Yadony (SOURCE UNIQUE : dony.commission.rate côté backend) :
  // chargé une fois pour que les prix calculés côté app (aperçu checkout, repli des
  // surfaces sans champ *Display) suivent automatiquement. Non bloquant.
  unawaited(_loadDonyCommissionRate());

  // Grilles de commission par paliers (GET /config/commission-grid) : la grille
  // en vigueur et la suivante pilotent les aperçus de prix. Sans grille (back
  // non déployé, hors ligne), le taux unique ci-dessus reste appliqué. Non
  // bloquant.
  unawaited(_loadCommissionGrid());

  // Seuil d'urgence Yadony (SOURCE UNIQUE : dony.urgency.threshold-days côté backend) :
  // chargé une fois pour que le badge « urgent » suive automatiquement. Non bloquant.
  unawaited(_loadUrgencyThreshold());

  // Plafond de remboursement Yadony (SOURCE UNIQUE : dony.reimbursement.max-amount-eur
  // côté backend) : chargé une fois pour que le banner + la FAQ suivent
  // automatiquement. Non bloquant.
  unawaited(_loadReimbursementCap());

  // Taux de change courants (bornes de saisie et de filtre) : le serveur les
  // pilote (back-office + sync BCE), les constantes du catalogue restent le
  // repli hors ligne. Non bloquant, comme ses voisins.
  unawaited(_loadExchangeRates());

  // Flag SMS OTP (SOURCE UNIQUE : app.sms.enabled côté backend) : chargé une
  // fois pour que le bouton téléphone (auth) et la ligne téléphone (profil)
  // suivent automatiquement. Repli sûr sur false (masqué) si le flag n'a pas
  // encore été chargé ou en cas d'erreur — voir kSmsAuthEnabledDefault.
  unawaited(_loadSmsEnabled());

  // Feature flag PRO (SOURCE UNIQUE : réglage plateforme pro_enabled côté
  // backend, piloté depuis le back-office) : chargé une fois pour que la tuile
  // « Passer en compte PRO », le bandeau d'abonnement et les invitations
  // « Passer en PRO » suivent automatiquement. Repli sûr sur false (masqué)
  // tant que le flag n'a pas été chargé ou en cas d'erreur.
  unawaited(_loadProEnabled());

  // Feature flag des billets d'avion (réglage plateforme flights_enabled) :
  // éteint, le bloc « Billets d'avion » d'Activités est masqué et l'écran
  // Billets inaccessible. Repli sûr sur false tant que le flag n'est pas chargé.
  unawaited(_loadFlightsEnabled());

  // Colis « achat en ligne » (GET /config/shopping-enabled) : invisible tant
  // que le back ne renvoie pas enabled:true. Repli sûr : éteint.
  unawaited(_loadShoppingConfig());

  // Moyens de paiement (réglages plateforme payments_*_enabled) : dernière
  // valeur connue pour les annonces de moyens ; la feuille de paiement les
  // relit elle-même à chaque ouverture. Repli sûr : tout éteint.
  unawaited(_loadPaymentMethods());
}

Future<void> _loadPaymentMethods() async {
  try {
    setPaymentMethodFlags(await getIt<IConfigRepository>().getPaymentMethods());
  } catch (_) {
    // Repli sur PaymentMethodFlags.none (carte seule) conservé — non bloquant.
  }
}

// Liste d'articles gardée sur le téléphone : relue, et les photos que plus
// aucun article n'utilise effacées, pendant la lecture du drapeau. Le drapeau
// n'est allumé qu'après (attente bornée à 2 s), donc avant tout ajout
// d'article de cette session.
// Repli sur ShoppingConfig.off() en cas d'échec — non bloquant.
Future<void> _loadShoppingConfig() => loadShoppingConfigAtLaunch(
  () => getIt<IConfigRepository>().getShoppingConfig(),
  vault: getIt<ShoppingSelectionVault>(),
);

Future<void> _loadFlightsEnabled() async {
  try {
    setFlightsEnabled(await getIt<IConfigRepository>().getFlightsEnabled());
  } catch (_) {
    // Repli sur kFlightsEnabledDefault (masqué) conservé — non bloquant.
  } finally {
    markFlightsFlagLoaded();
  }
}

Future<void> _loadProEnabled() async {
  try {
    setProEnabled(await getIt<IConfigRepository>().getProEnabled());
  } catch (_) {
    // Repli sur kProEnabledDefault (masqué) conservé — non bloquant.
  }
}

Future<void> _loadDonyCommissionRate() async {
  try {
    setDonyCommissionRate(await getIt<IConfigRepository>().getCommissionRate());
  } catch (_) {
    // Repli sur kDonyCommissionRateDefault conservé — non bloquant.
  }
}

Future<void> _loadCommissionGrid() async {
  try {
    applyCommissionGridConfig(
      await getIt<IConfigRepository>().getCommissionGrid(),
    );
  } catch (_) {
    // Aucune grille : repli sur le taux unique — non bloquant.
  }
}

Future<void> _loadUrgencyThreshold() async {
  try {
    setUrgencyThresholdDays(
      await getIt<IConfigRepository>().getUrgencyThresholdDays(),
    );
  } catch (_) {
    // Repli sur kUrgencyThresholdDaysDefault conservé — non bloquant.
  }
}

Future<void> _loadExchangeRates() async {
  try {
    ActiveRates.setServerRates(
      await getIt<IConfigRepository>().getExchangeRates(),
    );
  } catch (_) {
    // Repli sur les constantes du catalogue conservé — non bloquant.
  }
}

Future<void> _loadReimbursementCap() async {
  try {
    setDonyReimbursementCap(
      await getIt<IConfigRepository>().getReimbursementCap(),
    );
  } catch (_) {
    // Repli sur kDonyReimbursementCapDefault conservé — non bloquant.
  }
}

Future<void> _loadSmsEnabled() async {
  try {
    setSmsAuthEnabled(await getIt<IConfigRepository>().getSmsEnabled());
  } catch (_) {
    // Repli sur kSmsAuthEnabledDefault (masqué) conservé — non bloquant.
  }
}

Future<void> main() async {
  if (_sentryDsn.isEmpty) {
    await _bootstrap();
    return;
  }

  await SentryFlutter.init((options) {
    options.dsn = _sentryDsn;
    options.tracesSampleRate = 0.1;
    options.environment = kEnvironment;
    options.sendDefaultPii = false;
    // Logs structurés Sentry : alimentés par AppLog (cf. core/services/app_log.dart).
    // Sans ce flag, tout appel Sentry.logger.* est ignoré côté SDK.
    options.enableLogs = true;
    // Le SDK natif iOS remontait TOUTE réponse HTTP en erreur de l'appareil,
    // y compris celles des SDK tiers (Firebase, Google, Stripe) sur lesquelles
    // l'app n'a aucune prise : un 500 de googleapis.com faisait une issue
    // « fatale ». Les échecs de notre API passent déjà par
    // ErrorReportingService, avec filtrage des données personnelles ; le
    // natif n'a pas de ciblage par hôte, on le coupe.
    options.captureNativeFailedRequests = false;
    // Erreurs non rattrapées de type coupure réseau : jamais rapportées,
    // comme celles qui passent par ErrorReportingService (FLUTTER-KW).
    options.beforeSend = dropTransportFailureEvent;
  }, appRunner: _bootstrap);
}
