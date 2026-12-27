import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:dony/app/announcement_deep_link.dart';
import 'package:dony/app/bid_detail_deep_link.dart';
import 'package:dony/app/deep_link_gate.dart';
import 'package:dony/app/external_parcel_deep_link.dart';
import 'package:dony/app/flight_alert_offers_deep_link.dart';
import 'package:dony/app/invite_deep_link.dart';
import 'package:dony/app/language_change_guard.dart';
import 'package:dony/app/mobile_money_deep_link.dart';
import 'package:dony/app/open_deep_link.dart';
import 'package:dony/app/package_request_deep_link.dart';
import 'package:dony/app/parcel_deep_link.dart';
import 'package:dony/app/reduced_motion_priming.dart';
import 'package:dony/app/referral_deep_link.dart';
import 'package:dony/app/router.dart';
import 'package:dony/app/system_back_dispatcher.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/error_reporting_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/core/utils/app_visibility.dart';
import 'package:dony/core/widgets/analytics_consent_gate.dart';
import 'package:dony/features/activation/bloc/activation_cubit.dart';
import 'package:dony/features/assistant/presentation/widgets/assistant_bubble_overlay.dart';
import 'package:dony/features/auth/account_reset_guard.dart';
import 'package:dony/features/auth/bloc/active_role_cubit.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/bloc/local_auth_bloc.dart';
import 'package:dony/features/auth/guest_access_guard.dart';
import 'package:dony/features/calls/bloc/active_call_holder.dart';
import 'package:dony/features/calls/data/call_gateway.dart';
import 'package:dony/features/calls/data/call_session_service.dart';
import 'package:dony/features/calls/presentation/call_screen.dart';
import 'package:dony/features/calls/presentation/widgets/active_call_banner.dart';
import 'package:dony/features/company_stores/data/pending_invite_token_store.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/presentation/widgets/connectivity_banner.dart';
import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';
import 'package:dony/features/favorites/bloc/favorite_ids_cubit.dart';
import 'package:dony/features/favorites/data/favorites_migration.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_gate.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/kyc/bloc/kyc_bloc.dart';
import 'package:dony/features/likes/bloc/trip_likes_cubit.dart';
import 'package:dony/features/maintenance/bloc/maintenance_cubit.dart';
import 'package:dony/features/maintenance/presentation/maintenance_gate.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/trip_wizard_experiment_cubit.dart';
import 'package:dony/features/messaging/data/presence_signal_service.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/data/fcm_token_retry.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/payments/bloc/payment_bloc.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/referral/data/pending_referral_code_store.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/settings/bloc/accessibility_bloc.dart';
import 'package:dony/features/settings/bloc/app_preferences_bloc.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:dony/features/settings/bloc/language_sync_cubit.dart';
import 'package:dony/features/settings/data/models/user_preferences_model.dart';
import 'package:dony/features/settings/data/repositories/privacy_settings_repository.dart';
import 'package:dony/features/settings/presentation/widgets/language_sync_gate.dart';
import 'package:dony/features/shopping/bloc/shopping_account_flag/shopping_account_flag_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_selection_vault.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/tracking/bloc/position_reporter_cubit.dart';
import 'package:dony/features/tracking/bloc/tracking_consent_cubit.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

/// Seuls le thème et la langue changent `MaterialApp.router` : le reste des
/// préférences (position de la bulle de l'assistant écrite à chaque glissement,
/// aide vue, unités…) ne doit pas reconstruire l'app entière.
@visibleForTesting
bool appPreferencesNeedAppRebuild(
  AppPreferencesState previous,
  AppPreferencesState next,
) =>
    previous.preferences.themeMode != next.preferences.themeMode ||
    previous.preferences.languageCode != next.preferences.languageCode;

// Allowlist par égalité stricte des chemins FIXES atteignables via yadony://.
// Empêche un lien forgé (ex. yadony://admin/…) d'atteindre un écran non prévu.
//
// Ce n'est plus la seule porte du schéma : les chemins paramétrés
// ([resolveParameterizedDeepLink], ci-dessous) sont résolus avant elle. Auditer la surface deep-link demande donc de
// lire les deux.
const kAllowedDeepLinkPaths = {
  '/stripe/onboarding/complete',
  '/stripe/onboarding/refresh',
  '/tracking/scan',
  // Alertes prix des billets (notification FLIGHT_PRICE_ALERT).
  '/flights/alerts',
  // Récompense de parrainage à choisir (REFERRAL_REWARD_AVAILABLE).
  '/profile/referral',
  // Décision sur la demande GP Pro (GP_PRO_APPROVED/REJECTED/REVOKED).
  '/profile/gp-pro',
  // Informations fiscales DAC7 (TAX_INFO_REQUEST/TAX_STATEMENT).
  '/profile/tax-info',
};

// Chemins PARAMÉTRÉS : une table d'égalité ne peut pas décrire un identifiant
// variable, donc résolus dans l'ordre AVANT la liste blanche ci-dessus —
// premier résultat non nul gagnant. Chaque résolveur valide strictement son
// propre segment (UUID) ; voir resolveAnnouncementDeepLink et
// resolveMobileMoneyAwaitingDeepLink. Un nouveau chemin paramétré s'ajoute à
// cette liste, jamais comme un bras séparé dans `_handleDeepLink`.
//
// `yadony://bids/…` a deux résolveurs aux formes disjointes : l'attente d'un
// paiement mobile money (segments après l'identifiant) et la fiche du colis
// (identifiant seul, lien des notifications d'un colis).
final List<String? Function(Uri)> _parameterizedDeepLinkResolvers = [
  resolveAnnouncementDeepLink,
  resolvePackageRequestDeepLink,
  resolveMobileMoneyAwaitingDeepLink,
  resolveBidDetailDeepLink,
  resolveFlightAlertOffersDeepLink,
  resolveParcelDeepLink,
  resolveCompanyInvitationDeepLink,
];

/// Route applicative d'un lien `yadony://` paramétré (identifiant dans le
/// chemin), ou `null` si aucun résolveur ne le reconnaît. Le lien est alors
/// confronté à [kAllowedDeepLinkPaths].
String? resolveParameterizedDeepLink(Uri uri) {
  for (final resolver in _parameterizedDeepLinkResolvers) {
    final route = resolver(uri);
    if (route != null) return route;
  }
  return null;
}

class DonyApp extends StatefulWidget {
  const DonyApp({super.key});

  @override
  State<DonyApp> createState() => _DonyAppState();
}

class _DonyAppState extends State<DonyApp> {
  StreamSubscription<String>? _navSub;
  StreamSubscription<IncomingCall>? _incomingCallsSub;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<Uri>? _deepLinkSub;
  AppLifecycleListener? _lifecycleListener;
  final _appLinks = AppLinks();

  /// Porte des liens profonds : retient un lien arrivé sur le verrou PIN, la
  /// connexion ou l'onboarding, et le rejoue une fois cet écran quitté (voir
  /// `deep_link_gate.dart`). Rejoué après la frame : `go()`/`push()` depuis
  /// le listener du `routerDelegate` re-notifierait en pleine notification.
  late final DeepLinkGate _deepLinkGate = DeepLinkGate(
    currentLocation: () =>
        appRouter.routerDelegate.currentConfiguration.uri.path,
    topLocation: () => topRouteLocation(appRouter),
    navigate: _navigateToRoute,
  );

  void _onRouterChanged() {
    if (_deepLinkGate.pendingRoute == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _deepLinkGate.onLocationChanged();
      }
    });
  }

  /// Le premier verdict de `AuthCheckRequested` a été traité. Le garde-fou
  /// « compte absent côté backend » ne doit jouer qu'à ce moment-là, pas sur
  /// les `AuthInitial` ultérieurs (déconnexion volontaire, changement de
  /// compte) qui ont déjà leur propre navigation.
  bool _startupAuthResolved = false;

  /// Ne rappelle [NotificationService.refreshChannelNames] que lors d'un vrai
  /// changement de langue effective, pas à chaque reconstruction du `builder`
  /// de `MaterialApp` (rebâti à chaque frame).
  final _channelLanguageGuard = LanguageChangeGuard();

  /// Retour Android : même repli que le bouton des écrans au lieu de fermer
  /// l'application quand la pile est vide.
  final _backButtonDispatcher = SystemBackDispatcher.forRouter(
    appRouter,
    // Maintenance ou fenêtre des confirmations : le retour ne dépile rien
    // sous l'écran qui recouvre l'app.
    isLocked: () =>
        getIt<MaintenanceCubit>().state.active ||
        shouldShowPendingGate(
          getIt<PendingConfirmationBloc>().state,
          topRouteLocation(appRouter),
        ),
  );

  /// Ce que la fenêtre des confirmations lit et fait du routeur.
  late final _pendingGateRouting = GateRouting.forRouter(appRouter);

  // go() est nécessaire pour activer le bon onglet du shell principal.
  // Toutes les autres routes utilisent push() pour empiler par-dessus l'état
  // courant et permettre au bouton retour de revenir à l'écran précédent.
  void _navigateToRoute(String route) =>
      navigateToDeepLinkRoute(appRouter, route);

  /// Jeton d'invitation d'équipe et session : effacé à la déconnexion,
  /// aperçu rouvert après une connexion (la porte des liens retient la
  /// route jusqu'à la sortie des écrans de connexion).
  late final InviteSessionWatcher _inviteSession = InviteSessionWatcher(
    store: getIt<PendingInviteTokenStore>(),
    pendingRoute: () => _deepLinkGate.pendingRoute,
    topLocation: () => topRouteLocation(appRouter),
    dispatch: _deepLinkGate.dispatch,
  );

  /// Jeton d'un lien de suivi de colis hors Yadony : effacé à la déconnexion,
  /// Suivre rouvert après une connexion.
  late final ExternalClaimSessionWatcher _externalClaimSession =
      ExternalClaimSessionWatcher(
        getIt<PendingExternalClaimStore>(),
        pendingRoute: () => _deepLinkGate.pendingRoute,
        dispatch: _deepLinkGate.dispatch,
      );

  @override
  void initState() {
    super.initState();
    // Le service tait le bandeau d'un message support quand sa conversation
    // est déjà à l'écran : il lui faut la route courante.
    getIt<NotificationService>().currentLocationProvider = () =>
        appRouter.routerDelegate.currentConfiguration.uri.path;
    // Appel audio décroché depuis CallKit / la notification Android : on
    // ouvre l'écran d'appel, qui rejoint l'appel. Même porte que les liens
    // profonds : poussé sur le verrou PIN, il serait détruit par le `go()` du
    // déverrouillage et l'appel raccroché.
    _incomingCallsSub = getIt<CallGateway>().incomingCalls.listen(
      (call) => _deepLinkGate.dispatch(CallScreenArgs.incomingLocation(call)),
    );
    // Même porte que les liens profonds : une notification touchée sur le
    // verrou PIN s'empilait par-dessus, puis le déverrouillage (`go('/home')`)
    // effaçait la pile et la cible était perdue au premier essai (FLUTTER-4B).
    _navSub = getIt<NotificationService>().navigationStream.listen(
      _deepLinkGate.dispatch,
    );
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      // `!user.isAnonymous` : l'ouverture d'une session visiteur déclenche
      // aussi cet événement, et un visiteur n'a pas de compte serveur où
      // enregistrer un jeton FCM.
      final signedIn = user != null && !user.isAnonymous;
      if (signedIn) {
        unawaited(getIt<NotificationService>().requestPermission());
        getIt<NotificationService>().uploadCurrentToken();
      }
      _inviteSession.onAuthChanged(signedIn: signedIn);
      _externalClaimSession.onAuthChanged(signedIn: signedIn);
      getIt<PresenceSignalService>().update(signedIn: signedIn);
    });
    // Un appel entrant peut lancer l'app sans l'afficher : l'utilisateur n'est
    // alors pas là. État encore inconnu : on attend `onResume`.
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    getIt<PresenceSignalService>().update(
      foreground: lifecycleState != null && isAppVisible(lifecycleState),
    );
    _lifecycleListener = AppLifecycleListener(
      onShow: () => getIt<PresenceSignalService>().update(foreground: true),
      onHide: () => getIt<PresenceSignalService>().update(foreground: false),
      onResume: () {
        getIt<PresenceSignalService>().update(foreground: true);
        // Jeton FCM resté indisponible (FLUTTER-N1) : nouvel essai.
        getIt<FcmTokenRetry>().notifyRetryOpportunity();
        unawaited(getIt<NotificationService>().onAppResumed());
        // Maintenance ouverte ou refermée pendant que l'app dormait.
        unawaited(getIt<MaintenanceCubit>().check());
        // Confirmations de remise et de livraison : relues à CHAQUE reprise,
        // sans plancher. Chaque lecture compte pour la validation d'office
        // d'une livraison à 48 h (yadony-back #809).
        getIt<PendingConfirmationBloc>().add(
          const PendingConfirmationsRefreshRequested(
            PendingRefreshTrigger.resume,
          ),
        );
        // Suivi approximatif : position envoyée en silence si un trajet est
        // en cours de suivi (jamais de demande de permission).
        unawaited(getIt<PositionReporterCubit>().onResume());
      },
    );
    appRouter.routerDelegate.addListener(_onRouterChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Le splash natif était maintenu depuis `_bootstrap` : on le retire dès
      // que le premier écran réel est peint. C'est le seul splash de l'app.
      FlutterNativeSplash.remove();
      _initDeepLinks();
      // `onResume` ne se déclenche pas au premier lancement.
      unawaited(getIt<PositionReporterCubit>().onResume());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // À froid, avant le premier `build` : voir la doc de
    // [primeReducedMotionDuration]. `MediaQuery` n'est pas encore fiable
    // dans `initState`, mais l'est ici — c'est ce que `build` exploite déjà
    // plus bas via `MediaQuery.disableAnimationsOf(context)`. Peut être
    // rappelée à chaque nouvelle dépendance héritée (ex. clavier), sans
    // conséquence : voir la doc de la fonction.
    primeReducedMotionDuration(
      getIt<AccessibilityBloc>().state,
      systemReducesMotion: MediaQuery.disableAnimationsOf(context),
    );
  }

  void _initDeepLinks() {
    // Lit tout de suite le code parrain gardé d'un précédent lancement :
    // l'étape « Parrainage » de l'inscription le lit sans attendre.
    getIt<PendingReferralCodeStore>();
    // Idem pour le jeton d'une invitation d'équipe (reprise après connexion).
    getIt<PendingInviteTokenStore>();
    // Idem pour le jeton d'un lien de suivi de colis hors Yadony : lu au
    // démarrage, consommé par Suivi une fois connecté.
    getIt<PendingExternalClaimStore>();
    // Notification touchée avant que l'app n'écoute (lancement à froid).
    final pendingRoute = getIt<NotificationService>().takePendingRoute();
    if (pendingRoute != null) {
      _deepLinkGate.dispatch(pendingRoute);
    }
    // app_links 6 : le flux émet aussi le lien de lancement à froid. Le lire
    // en plus par getInitialLink() le traitait deux fois (deux push).
    _deepLinkSub = _appLinks.uriLinkStream.listen(
      _handleDeepLink,
      onError: (Object error, StackTrace stack) {
        // On log dans Sentry sans laisser l'erreur tuer l'abonnement (sinon
        // les deep links suivants ne seraient plus reçus).
        unawaited(
          getIt<ErrorReportingService>().report(
            error,
            operation: 'navigation.deep_link_stream',
            stackTrace: stack,
            context: {'feature': 'navigation'},
          ),
        );
      },
    );
  }

  static const _allowedDeepLinkPaths = kAllowedDeepLinkPaths;

  void _dispatchPosterLink(Uri uri) {
    final route =
        resolveAnnouncementDeepLink(uri) ?? resolvePackageRequestDeepLink(uri);
    if (route == null) {
      return;
    }
    try {
      _deepLinkGate.dispatch(route);
    } catch (_) {
      // Route indisponible — no-op, comme pour les autres liens profonds.
    }
  }

  void _handleDeepLink(Uri uri) {
    // https : le lien universel des e-mails (`https://yadony.com/ouvrir`, par
    // handleOpenDeepLink) et ceux des affiches ; tout autre lien https sort ici.
    if (uri.scheme != 'yadony' && uri.scheme != 'https') {
      return;
    }

    // Lien d'invitation d'équipe (`https://yadony.com/i/{jeton}` ou
    // `yadony://invite?token=`) : le jeton est gardé dans son store, jamais
    // dans la route ; sans compte, la porte retient l'aperçu jusqu'à la
    // connexion.
    final inviteUser = FirebaseAuth.instance.currentUser;
    if (handleInviteDeepLink(
      uri,
      store: getIt<PendingInviteTokenStore>(),
      analytics: getIt<AnalyticsService>(),
      signedIn: inviteUser != null && !inviteUser.isAnonymous,
      dispatch: _deepLinkGate.dispatch,
    )) {
      return;
    }

    // Lien de suivi d'un colis hors Yadony (`https://yadony.com/c/{jeton}` ou
    // `yadony://external-parcel?token=`) : jeton gardé dans son store, jamais
    // dans la route ; Suivi › Suivre le consomme une fois, sans compte la
    // porte retient la route jusqu'à la connexion.
    if (handleExternalParcelDeepLink(
      uri,
      store: getIt<PendingExternalClaimStore>(),
      analytics: getIt<AnalyticsService>(),
      signedIn: inviteUser != null && !inviteUser.isAnonymous,
      dispatch: _deepLinkGate.dispatch,
    )) {
      return;
    }

    // Bouton « Ouvrir Yadony » d'un e-mail de notification : même écran que le
    // toucher du push de la même notification.
    if (handleOpenDeepLink(
      uri,
      analytics: getIt<AnalyticsService>(),
      dispatch: _deepLinkGate.dispatch,
    )) {
      return;
    }
    if (uri.scheme != 'yadony') {
      // Lien web de l'affiche (`https://yadony.com/annonce/{uuid}` ou
      // `/demande/{uuid}`), ouvert dans l'app par le système.
      _dispatchPosterLink(uri);
      return;
    }

    // Lien d'invitation : le code est gardé même sans compte (inscription à
    // venir), il ne passe donc pas par la seule porte de navigation.
    final user = FirebaseAuth.instance.currentUser;
    if (handleReferralDeepLink(
      uri,
      store: getIt<PendingReferralCodeStore>(),
      analytics: getIt<AnalyticsService>(),
      signedIn: user != null && !user.isAnonymous,
      dispatch: _deepLinkGate.dispatch,
    )) {
      return;
    }

    final route = resolveParameterizedDeepLink(uri);
    if (route != null) {
      try {
        _deepLinkGate.dispatch(route);
      } catch (_) {
        // Route indisponible — no-op, comme pour les autres liens profonds.
      }
      return;
    }

    final routePath = '/${uri.host}${uri.path}';
    if (!_allowedDeepLinkPaths.contains(routePath)) {
      return;
    }
    try {
      _deepLinkGate.dispatch(routePath);
    } catch (_) {
      // Unknown deep link path — no-op
    }
  }

  @override
  void dispose() {
    _navSub?.cancel();
    _incomingCallsSub?.cancel();
    _authSub?.cancel();
    _deepLinkSub?.cancel();
    appRouter.routerDelegate.removeListener(_onRouterChanged);
    _lifecycleListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<AppPreferencesBloc>.value(
        value: getIt<AppPreferencesBloc>(),
      ),
      BlocProvider<AccessibilityBloc>.value(value: getIt<AccessibilityBloc>()),
      BlocProvider<ConnectivityCubit>.value(value: getIt<ConnectivityCubit>()),
    ],
    child: BlocBuilder<AppPreferencesBloc, AppPreferencesState>(
      buildWhen: appPreferencesNeedAppRebuild,
      builder: (context, prefsState) {
        final themeMode = switch (prefsState.preferences.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        return BlocConsumer<AccessibilityBloc, AccessibilityState>(
          listenWhen: (a, b) => a.reduceMotion != b.reduceMotion,
          listener: (context, a11y) {
            // Statique global de flutter_animate : il ne peut pas être posé
            // dans un build, et doit être remis à sa valeur d'origine dans
            // le tearDown des tests, sinon un test qui active la réduction
            // contamine tous les suivants.
            final reduce = _resolveMotion(context, a11y);
            Animate.defaultDuration = reduce
                ? Duration.zero
                : const Duration(milliseconds: 300);
          },
          builder: (context, a11y) {
            final reduceMotion = _resolveMotion(context, a11y);
            final highContrast = _resolveContrast(context, a11y);
            final themeOptions = A11yThemeOptions(
              highContrast: highContrast,
              reduceMotion: reduceMotion,
              underlineLinks: a11y.underlineLinks,
            );
            // Le `MultiBlocProvider` existant (ActiveRoleCubit, AuthBloc,
            // KycBloc, etc.), son `BlocListener<AuthBloc>` et son
            // `AnnotatedRegion` sont imbriqués ici tels quels, sans aucune
            // modification. Seul le `MaterialApp.router` qu'ils
            // contiennent change, à l'étape suivante.
            return MultiBlocProvider(
              providers: [
                BlocProvider<ActiveRoleCubit>(
                  create: (_) => getIt<ActiveRoleCubit>(),
                ),
                BlocProvider<ActivationCubit>.value(
                  value: getIt<ActivationCubit>(),
                ),
                // lazy: false + AuthCheckRequested : le profil serveur est
                // chargé dès le démarrage, EN ARRIÈRE-PLAN. La navigation
                // initiale, elle, ne l'attend pas (cf. resolveInitialLocation)
                // — c'est ce qui supprime l'écran d'attente bloquant qui
                // apparaissait quand le backend mettait du temps à répondre.
                BlocProvider<AuthBloc>(
                  lazy: false,
                  create: (_) {
                    final bloc = getIt<AuthBloc>();
                    final probe = getIt<FirebaseSessionProbe>();
                    // `hasRealSession` : un visiteur porte une session anonyme
                    // sans compte serveur. `GET /auth/me` lui répondrait 404 à
                    // chaque démarrage, pour rien.
                    if (probe.hasRealSession) {
                      bloc.add(const AuthCheckRequested());
                    }
                    // Décision extraite et testée isolément
                    // (`GuestAccessGuard.shouldLoadGuestFavorites`) plutôt
                    // qu'un `else if` inline : c'est le seul endroit qui
                    // décide si un visiteur qui rouvre l'app doit voir ses
                    // favoris rechargés, un `!` inversé ici passerait
                    // silencieusement au vert sans test dédié. Ce provider
                    // n'a pas accès à `FavoriteIdsCubit` via `context`
                    // (déclaré plus loin dans ce même `MultiBlocProvider`) :
                    // on passe par `getIt`, comme pour `AuthBloc` lui-même.
                    if (GuestAccessGuard.shouldLoadGuestFavorites(probe)) {
                      getIt<FavoriteIdsCubit>().load();
                    }
                    return bloc;
                  },
                ),
                BlocProvider<LocalAuthBloc>(
                  create: (_) => getIt<LocalAuthBloc>(),
                ),
                // Synchronise la langue effective avec `preferredLanguage`
                // du compte (voir `LanguageSyncGate`, sous `Localizations`
                // dans le `builder` de `MaterialApp.router`).
                BlocProvider<LanguageSyncCubit>(
                  create: (_) => getIt<LanguageSyncCubit>(),
                ),
                BlocProvider<KycBloc>(create: (_) => getIt<KycBloc>()),
                BlocProvider<AnnouncementBloc>(
                  create: (_) => getIt<AnnouncementBloc>(),
                ),
                // Instance globale : l'accueil et les feuilles de trajet ne
                // cherchent qu'un colis en cours par trajet, pas l'historique,
                // et l'offre de prix déjà envoyée (« Offre envoyée »).
                BlocProvider<BidBloc>(
                  create: (_) => getIt<BidBloc>()
                    ..myListStatuses = MyActiveBidsLookup.ongoingBidStatuses
                    ..includeOpenNegotiations = true,
                ),
                BlocProvider<PaymentBloc>(create: (_) => getIt<PaymentBloc>()),
                BlocProvider<NotificationBloc>(
                  create: (_) => getIt<NotificationBloc>(),
                ),
                BlocProvider<RatingBloc>(create: (_) => getIt<RatingBloc>()),
                BlocProvider<StripeAccountBloc>(
                  create: (_) => getIt<StripeAccountBloc>(),
                ),
                BlocProvider<HelpCenterBloc>(
                  lazy: false,
                  create: (_) =>
                      getIt<HelpCenterBloc>()
                        ..add(const HelpCenterLoadRequested()),
                ),
                // Singletons partagés — alimentent le point d'attention de
                // l'onglet Activités (bottom nav) même hors du hub.
                BlocProvider<TravelerBidsBloc>.value(
                  value: getIt<TravelerBidsBloc>(),
                ),
                BlocProvider<NegotiationListBloc>.value(
                  value: getIt<NegotiationListBloc>(),
                ),
                // Préférences métier (dont la devise active) : singleton exposé
                // une fois ici, pour que toute surface offrant un changement de
                // devise puisse le lire sans re-déclarer un provider.
                BlocProvider<BusinessPrefsBloc>.value(
                  value: getIt<BusinessPrefsBloc>(),
                ),
                // Global FavoriteIdsCubit — provides heart buttons across all screens.
                // load() is triggered after AuthAuthenticated so it only hits the API
                // when the user is logged in. The cubit swallows errors silently.
                BlocProvider<FavoriteIdsCubit>.value(
                  value: getIt<FavoriteIdsCubit>(),
                ),
                // « J'aime » des cartes de trajet, vidé avec le compte.
                BlocProvider<TripLikesCubit>.value(
                  value: getIt<TripLikesCubit>(),
                ),
                // Confirmations de remise et de livraison : la fiche du colis
                // et la conversation lisent sa disponibilité.
                BlocProvider<PendingConfirmationBloc>.value(
                  value: getIt<PendingConfirmationBloc>(),
                ),
              ],
              child: BlocListener<AuthBloc, AuthState>(
                listener: (context, state) {
                  // Rôles connus pour l'envoi de position : sans appel réseau.
                  final knownRoles = switch (state) {
                    AuthAuthenticated(:final user) => user.roles,
                    AuthProfileUpdated(:final user) => user.roles,
                    _ => null,
                  };
                  getIt<PositionReporterCubit>().updateRoles(knownRoles);
                  getIt<TrackingConsentCubit>().updateRoles(knownRoles);
                  // Appels audio : client Stream connecté pour le compte
                  // courant, déconnecté à la sortie.
                  unawaited(
                    syncCallSession(state, getIt<CallSessionService>()),
                  );
                  if (AccountResetGuard.shouldResetAccountScopedBlocs(state)) {
                    // Groupe du test A/B de l'accueil : le compte suivant
                    // relit le sien à sa connexion.
                    if (getIt.isRegistered<HomeExperienceCubit>()) {
                      getIt<HomeExperienceCubit>().reset();
                    }
                    // Idem pour le test A/B de la création de trajet en étapes.
                    if (getIt.isRegistered<TripWizardExperimentCubit>()) {
                      unawaited(getIt<TripWizardExperimentCubit>().reset());
                    }
                    // Drapeau PostHog du Shopping : le compte suivant ne
                    // garde jamais celui du précédent, il relit le sien à
                    // sa connexion.
                    if (getIt.isRegistered<ShoppingAccountFlagCubit>()) {
                      getIt<ShoppingAccountFlagCubit>().reset();
                    }
                    getIt<TrackingConsentCubit>().onLoggedOut();
                    getIt<PositionReporterCubit>().onLoggedOut();
                    // Achats en ligne : accords de réception retenus, panier
                    // gardé par « Trouver un voyageur », articles de la
                    // liste (en mémoire et sur le téléphone), mémoire du rappel
                    // de paiement et cookies des sites marchands (le compte
                    // suivant n'ouvre pas Amazon connecté comme celui qui
                    // part, ni ne voit sa sélection). Le vidage des cookies
                    // ne bloque rien.
                    resetShoppingSessionMemory(
                      bannerMemory:
                          getIt.isRegistered<ShoppingSiteBannerMemory>()
                          ? getIt<ShoppingSiteBannerMemory>()
                          : null,
                      selectionVault:
                          getIt.isRegistered<ShoppingSelectionVault>()
                          ? getIt<ShoppingSelectionVault>()
                          : null,
                      cartChecks: getIt.isRegistered<ShoppingCartChecksVault>()
                          ? getIt<ShoppingCartChecksVault>()
                          : null,
                      destinationMemory:
                          getIt.isRegistered<ShoppingDestinationMemory>()
                          ? getIt<ShoppingDestinationMemory>()
                          : null,
                    );
                    // `BusinessPrefsBloc`/`StripeAccountBloc` sont des
                    // `lazySingleton` GetIt jamais recréés par `AuthBloc` —
                    // sans ce reset, ils continueraient de porter le pays /
                    // le statut Stripe du compte précédent après une
                    // déconnexion, un changement de compte ou une nouvelle
                    // inscription (régression trouvée en revue finale du lot
                    // 2, voir `AccountResetGuard`).
                    context.read<BusinessPrefsBloc>().add(
                      const BusinessPrefsReset(),
                    );
                    context.read<StripeAccountBloc>().add(
                      const StripeAccountReset(),
                    );
                    context.read<ActivationCubit>().reset();
                    // Roue et récompenses : ni l'état ni la clé d'un tour
                    // resté sans réponse ne passent au compte suivant.
                    if (getIt.isRegistered<WheelsCubit>()) {
                      getIt<WheelsCubit>().reset();
                    }
                    // Les j'aime du compte précédent ne doivent pas fuiter.
                    context.read<TripLikesCubit>().reset();
                    // « Mes colis » de l'instance globale : sans ce reset, le
                    // compte suivant voyait le colis du précédent sur la carte
                    // d'un trajet, ouvert en vue voyageur (FLUTTER-XF).
                    context.read<BidBloc>().add(const BidSessionReset());
                    // Confirmations du compte précédent oubliées.
                    context.read<PendingConfirmationBloc>().add(
                      const PendingConfirmationsResetRequested(),
                    );
                  }
                  // Garde-fou de démarrage : session Firebase valide mais
                  // compte absent côté backend (404 → AuthInitial). On ne peut
                  // pas rester sur /home avec un compte inexistant. Une erreur
                  // réseau, elle, émet AuthError : on ne déconnecte pas et
                  // l'écran affiche son état d'erreur avec réessai.
                  if (!_startupAuthResolved && state is! AuthLoading) {
                    _startupAuthResolved = true;
                    // Un visiteur reste légitimement en AuthInitial : sa
                    // session anonyme n'a pas de compte serveur, et le
                    // renvoyer sur /auth/method interdirait la navigation
                    // publique que le mode visiteur est censé ouvrir.
                    if (state is AuthInitial &&
                        getIt<FirebaseSessionProbe>().hasRealSession) {
                      appRouter.go('/auth/method');
                      return;
                    }
                  }
                  if (state is AuthAuthenticated) {
                    // Groupe du test A/B « Publier un trajet en étapes » : lu
                    // dès la connexion, le routeur le lit de façon synchrone à
                    // la première ouverture de `/trips/create`, qui le gèle
                    // pour la session. Sans effet une fois gelé ; relu après
                    // l'identification (rechargement des flags) d'ici là.
                    if (getIt.isRegistered<TripWizardExperimentCubit>()) {
                      unawaited(getIt<TripWizardExperimentCubit>().load());
                    }
                    // Shopping visible pour ce compte (drapeau PostHog
                    // `shopping-achat-en-ligne`, en plus du back) : lu dès
                    // la connexion, puis relu à chaque rechargement des
                    // flags (identification comprise).
                    if (getIt.isRegistered<ShoppingAccountFlagCubit>()) {
                      unawaited(getIt<ShoppingAccountFlagCubit>().load());
                    }
                    context.read<ActiveRoleCubit>().syncWithRoles(
                      state.user.roles,
                    );
                    // Confirmations de remise et de livraison en attente.
                    context.read<PendingConfirmationBloc>().add(
                      const PendingConfirmationsSessionStarted(),
                    );
                    // Statut d'activation (intention, première action) : chargé à
                    // la connexion seulement, un visiteur n'y a pas accès.
                    unawaited(context.read<ActivationCubit>().load());
                    // Pays et préférences du compte : après une réinstallation
                    // Hive est vide, la garde pays du trajet lit ces valeurs.
                    context.read<BusinessPrefsBloc>().add(
                      const BusinessPrefsSyncRequested(),
                    );
                    // One-shot migration: push legacy Hive-saved trips to server,
                    // then reload favorites so migrated items appear immediately.
                    // Capture cubit ref before the async gap to avoid
                    // use_build_context_synchronously lint.
                    final favCubit = context.read<FavoriteIdsCubit>();
                    unawaited(
                      getIt<FavoritesMigration>().run().then(
                        (_) => favCubit.load(),
                      ),
                    );
                    // Réconciliation des préférences de confidentialité depuis le
                    // backend vers le cache Hive local (utile après un changement
                    // fait sur un autre appareil).
                    unawaited(
                      getIt<PrivacySettingsRepository>()
                          .fetch()
                          .then((s) {
                            final prefs = getIt<HiveService>().userPrefs;
                            prefs.put(
                              HiveService.kContactKycOnly,
                              s.contactKycOnly,
                            );
                            prefs.put(
                              HiveService.kHidePhoneNumber,
                              s.hidePhoneNumber,
                            );
                            prefs.put(
                              HiveService.kShowResidenceCountry,
                              s.showResidenceCountry,
                            );
                            prefs.put(
                              HiveService.kShowLastSeen,
                              s.showLastSeen,
                            );
                          })
                          .catchError((_) {}),
                    );
                  } else if (state is AuthProfileUpdated) {
                    context.read<ActiveRoleCubit>().syncWithRoles(
                      state.user.roles,
                    );
                  } else if (GuestAccessGuard.isFreshGuestSession(state)) {
                    // Session anonyme fraîchement ouverte ("Parcourir sans
                    // compte") : les favoris sont le seul contenu qu'un
                    // visiteur peut conserver, autant les charger tout de
                    // suite (idempotent, erreurs avalées silencieusement).
                    // Prédicat extrait et testé isolément
                    // (`GuestAccessGuard.isFreshGuestSession`) : un mauvais
                    // état dans cette chaîne de `else if` ne doit pas pouvoir
                    // passer inaperçu.
                    context.read<FavoriteIdsCubit>().load();
                  }
                },
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: const SystemUiOverlayStyle(
                    systemNavigationBarColor: Colors.transparent,
                    systemNavigationBarDividerColor: Colors.transparent,
                    systemNavigationBarContrastEnforced: false,
                    statusBarColor: Colors.transparent,
                  ),
                  child: MaterialApp.router(
                    title: 'Yadony', // i18n-ignore
                    theme: AppTheme.light(a11y: themeOptions),
                    darkTheme: AppTheme.dark(a11y: themeOptions),
                    themeMode: themeMode,
                    // 'system' → null : la langue vient du téléphone, via
                    // localeListResolutionCallback. Un choix manuel passe
                    // par le même callback, qui applique l'interrupteur.
                    // Intl.defaultLocale est synchronisé dans le builder.
                    locale:
                        prefsState.preferences.languageCode ==
                            UserPreferencesModel.kLanguageSystem
                        ? null
                        : Locale(prefsState.preferences.languageCode),
                    localeListResolutionCallback: AppL10n.localeListResolution,
                    // Pas `routerConfig` : il interdit un `backButtonDispatcher`
                    // propre, seul moyen de donner au retour Android le même
                    // repli que le bouton des écrans (`backFallbackFor`).
                    routerDelegate: appRouter.routerDelegate,
                    routeInformationParser: appRouter.routeInformationParser,
                    routeInformationProvider:
                        appRouter.routeInformationProvider,
                    backButtonDispatcher: _backButtonDispatcher,
                    debugShowCheckedModeBanner: false,
                    builder: (context, child) {
                      // Sous Localizations, rebâti à chaque langue effective ;
                      // le callback, lui, voit parfois une langue périmée.
                      AppL10n.syncIntl(Localizations.localeOf(context));
                      final l = context.l10n;
                      _channelLanguageGuard.notify(l.localeName, (_) {
                        unawaited(
                          getIt<NotificationService>().refreshChannelNames(l),
                        );
                      });
                      final mq = MediaQuery.of(context);
                      return MediaQuery(
                        data: mq.copyWith(
                          textScaler: a11y.followSystemTextScale
                              ? mq.textScaler.clamp(
                                  maxScaleFactor: kA11yMaxTextScale,
                                )
                              : TextScaler.linear(a11y.textScaleFactor),
                          boldText: a11y.boldText,
                          disableAnimations: reduceMotion,
                        ),
                        child: AccessibilityScope(
                          underlineLinks: a11y.underlineLinks,
                          reinforceLabels: a11y.reinforceLabels,
                          persistentMessages: a11y.persistentMessages,
                          confirmImportantActions: a11y.confirmImportantActions,
                          highContrast: highContrast,
                          // Monté sous le Navigator de MaterialApp → peut
                          // présenter le bottom sheet de consentement
                          // analytics + brancher identify/reset sur le
                          // cycle d'authentification.
                          // Tap hors champ = clavier fermé, et barre
                          // « Terminé » au-dessus des claviers sans touche de
                          // validation (pavé numérique, champs multilignes).
                          child: DonyKeyboardScope(
                            // Mode maintenance : recouvre toute l'app,
                            // bandeaux compris, sans la démonter.
                            child: MaintenanceGate(
                              cubit: getIt<MaintenanceCubit>(),
                              // Capture d'écran du scarabée de signalement
                              // ([DonyFeedbackButton]) : une seule frontière
                              // de rendu pour toute l'app, quel que soit
                              // l'écran affiché.
                              child: RepaintBoundary(
                                key: DonyFeedbackButton.appBoundaryKey,
                                child: Column(
                                  children: [
                                    // Bandeau réseau global : au-dessus de
                                    // TOUTE route (shell ou pushée), jamais
                                    // seulement les onglets du shell.
                                    const ConnectivityBanner(),
                                    // Appel en cours écran réduit : toucher
                                    // la barre rouvre l'appel (FLUTTER-DG).
                                    ActiveCallBanner(
                                      holder: getIt<ActiveCallHolder>(),
                                      onReturnToCall: () => unawaited(
                                        appRouter.push(activeCallLocation),
                                      ),
                                    ),
                                    // Bulle de l'assistant : au-dessus de
                                    // toutes les routes, sous les bandeaux
                                    // (connexion, appel en cours).
                                    // Fenêtre des confirmations : sous les
                                    // bandeaux, au-dessus de la bulle.
                                    Expanded(
                                      child: PendingConfirmationGate(
                                        bloc: getIt<PendingConfirmationBloc>(),
                                        routing: _pendingGateRouting,
                                        child: Stack(
                                          children: [
                                            Positioned.fill(
                                              child: LanguageSyncGate(
                                                child: AnalyticsConsentGate(
                                                  child:
                                                      child ??
                                                      const SizedBox.shrink(),
                                                ),
                                              ),
                                            ),
                                            const AssistantBubbleOverlay(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );

  /// Résout le mode tri-état du mouvement contre le réglage système.
  static bool _resolveMotion(BuildContext context, AccessibilityState s) =>
      switch (s.reduceMotion) {
        AccessibilityMode.on => true,
        AccessibilityMode.off => false,
        _ => MediaQuery.disableAnimationsOf(context),
      };

  /// Résout le mode tri-état du contraste contre le réglage système.
  static bool _resolveContrast(BuildContext context, AccessibilityState s) =>
      switch (s.highContrast) {
        AccessibilityMode.on => true,
        AccessibilityMode.off => false,
        _ => MediaQuery.highContrastOf(context),
      };
}
