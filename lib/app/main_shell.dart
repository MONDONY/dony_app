import 'dart:async';

import 'package:dony/app/activity_indicators.dart';
import 'package:dony/app/notification_badge_sync.dart';
import 'package:dony/app/rating_prompt_guard.dart';
import 'package:dony/app/resume_refresh_policy.dart';
import 'package:dony/app/wheel_moment_guard.dart';
import 'package:dony/app/widgets/consent_prompt_host.dart';
import 'package:dony/app/widgets/dony_nav_item.dart';
import 'package:dony/app/widgets/dony_nav_orb.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/di/rewards_injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/app_badge_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/app_update/presentation/widgets/app_update_prompt_gate.dart';
import 'package:dony/features/auth/bloc/active_role_cubit.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/auth/guest_access_guard.dart';
import 'package:dony/features/auth/presentation/widgets/auth_required_sheet.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_state.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_bloc.dart';
import 'package:dony/features/messaging/bloc/conversation_list/conversation_list_event.dart';
import 'package:dony/features/messaging/data/firestore_chat_repository.dart';
import 'package:dony/features/messaging/presentation/widgets/negotiations_shortcut_tile.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_event.dart';
import 'package:dony/features/notifications/data/notification_repository.dart';
import 'package:dony/features/notifications/data/notification_service.dart';
import 'package:dony/features/notifications/foreground_push_refresh.dart';
import 'package:dony/features/notifications/presentation/widgets/notification_badge_listener.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_bloc.dart';
import 'package:dony/features/ratings/bloc/rating_event.dart';
import 'package:dony/features/ratings/bloc/rating_prompt_cubit.dart';
import 'package:dony/features/ratings/bloc/rating_state.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_bottom_sheet.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_prompt_host.dart';
import 'package:dony/features/referral/bloc/referral_bloc.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/datasources/wheel_moment_memory.dart';
import 'package:dony/features/rewards/presentation/wheel_moment_host.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/stripe_account/presentation/widgets/account_rejected_banner.dart';
import 'package:dony/features/support/bloc/support_unread_cubit.dart';
import 'package:dony/features/tax_info/bloc/tax_info_signal.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_moment.dart';
import 'package:dony/features/video_modal/data/video_modal_moments.dart';
import 'package:dony/features/video_modal/presentation/video_modal_host.dart';
import 'package:dony/features/vitrine/data/vitrine_refresh_notifier.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Colis livré, côté expéditeur : l'invite de note n'existe qu'une fois la
/// livraison confirmée, c'est donc le moment d'action « livraison confirmée »
/// des modals, ouvert après la feuille de note. Côté voyageur (la note est
/// celle de l'expéditeur), l'écran de succès de la livraison l'a déjà émis.
@visibleForTesting
void notifyDeliveryMomentForRatingPrompt(PendingRatingFound state) {
  if (state.isTravelerRating) return;
  VideoModalMoments.notify(
    VideoModalMoment.action(VideoModalTrigger.deliveryConfirmed),
  );
}

/// Même moment après la feuille « N avis à donner » (file d'avis) : la file
/// contient un avis d'expéditeur, donc une livraison confirmée de son côté.
@visibleForTesting
void notifyDeliveryMomentForRatingQueue(List<RatingRequest> requests) {
  if (!requests.any((r) => r.raterRole == RaterRole.sender)) return;
  VideoModalMoments.notify(
    VideoModalMoment.action(VideoModalTrigger.deliveryConfirmed),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  /// Hauteur du contenu de la barre d'onglets, hors safe area.
  ///
  /// Le shell monte ses écrans avec `extendBody: true` : leur contenu passe
  /// donc *sous* la barre. Un écran scrollable doit réserver
  /// `navBarContentHeight + MediaQuery.paddingOf(context).bottom` en bas,
  /// sinon ses derniers éléments sont masqués par la barre.
  static const double navBarContentHeight = 66;

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  StreamSubscription<String?>? _fcmSub;
  StreamSubscription<int>? _badgeMessagesSub;
  StreamSubscription<int>? _badgeSupportSub;
  bool _ratingPromptShown = false;

  /// Invite « N avis à donner » (file d'avis), au montage et à chaque retour
  /// au premier plan, au plus une fois par 24 h. Sur un back sans la file,
  /// elle rend la main à l'ancien chemin (`PendingRatingChecked`).
  late final RatingPromptCubit _ratingPrompt = getIt<RatingPromptCubit>();
  DateTime? _lastHomeRefreshAt;
  DateTime? _lastMessagesRefreshAt;
  DateTime? _lastProfileRefreshAt;

  /// Dernier passage en arrière-plan, remis à `null` au retour (voir
  /// [isResumeRefreshDue]).
  DateTime? _hiddenAt;

  /// Plancher des relectures silencieuses du profil (reprise, onglet Profil).
  final _profileRefreshThrottle = ProfileRefreshThrottle();

  /// Relecture du compteur de notifications pour l'icône : au seul retour au
  /// premier plan, une à la fois, silencieuse en cas d'échec.
  late final NotificationBadgeSync _badgeSync = NotificationBadgeSync(
    fetchUnreadCount: () => getIt<NotificationRepository>().getUnreadCount(),
    applyBadge: (unread) => getIt<AppBadgeService>().setNotifications(unread),
  );

  // En dessous de ce délai, retaper un onglet ne redéclenche pas son refresh
  // réseau : un va-et-vient rapide entre Accueil/Activités/Messages tirait
  // sans throttle une salve par onglet (BidBloc, EnvoisRefreshNotifier,
  // ConversationListBloc), ce qui épuisait le rate-limit nginx en quelques
  // allers-retours et faisait échouer les chargements en cours partout à la
  // fois. Même principe que le throttle de ActivitesHubScreen._loadAll.
  static const _minTabReloadInterval = Duration(seconds: 3);

  bool _shouldThrottle(DateTime? lastRefreshAt) =>
      lastRefreshAt != null &&
      DateTime.now().difference(lastRefreshAt) < _minTabReloadInterval;

  /// Nom d'écran PostHog par onglet du shell. Les branches du
  /// StatefulShellRoute tournent sur leur propre Navigator que le
  /// PosthogObserver racine ne voit pas : sans ce log manuel, changer d'onglet
  /// n'émettait aucun $screen. On aligne les noms sur les chemins de route.
  static const List<String> _tabScreenNames = [
    '/home',
    '/announcements',
    '/tracking',
    '/messages',
    '/profile',
  ];

  void _logTabScreen(int index) {
    if (index < 0 || index >= _tabScreenNames.length) return;
    unawaited(getIt<AnalyticsService>().logScreen(_tabScreenNames[index]));
  }

  /// Relit en silence les compteurs du point d'attention de l'onglet
  /// Activités et de ses tuiles ([loadActivityIndicators]). Appelé au
  /// démarrage et à chaque push reçue application ouverte ; le vrai retour
  /// d'arrière-plan passe par [ActivityIndicatorsResumeReload] (recette du
  /// 15/12, E2).
  void _loadActivityIndicators() {
    if (!mounted) {
      return;
    }
    loadActivityIndicators(context);
  }

  void _onTap(int index) {
    HapticFeedback.selectionClick();
    // Un visiteur porte désormais une session anonyme : c'est `hasRealSession`,
    // pas la présence d'une session, qui distingue un inscrit d'un invité.
    final isGuest = !getIt<FirebaseSessionProbe>().hasRealSession;
    if (isGuest && !GuestAccessGuard.isAllowedShellTab(index)) {
      unawaited(AuthRequiredSheet.show(context));
      return;
    }
    _logTabScreen(index);
    if (index == 1) {
      getIt<EnvoisRefreshNotifier>().requestRefresh();
    }
    if (index == 0 && !_shouldThrottle(_lastHomeRefreshAt)) {
      // Accueil : la liste des bids de l'expéditeur est mise en cache au premier
      // montage (home reste vivant dans le nav shell). Si un voyageur refuse une
      // demande à distance, le cache reste sur « en attente ». Force un refresh à
      // chaque (ré)sélection de l'onglet pour refléter le vrai statut.
      _lastHomeRefreshAt = DateTime.now();
      context.read<BidBloc>().add(
        const BidMyListAutoRefreshRequested(force: true),
      );
    }
    if (index == 4 && !_shouldThrottle(_lastProfileRefreshAt)) {
      // Profil : l'onglet reste vivant (IndexedStack). Le statut fiscal (DAC7)
      // se relit à l'ouverture pour que la bannière apparaisse même sans la
      // notification. Lecture asynchrone, échec avalé : jamais bloquant.
      _lastProfileRefreshAt = DateTime.now();
      requestTaxInfoRefresh();
    }
    if (index == 4 && getIt<FirebaseSessionProbe>().hasRealSession) {
      _refreshProfileSilently();
    }
    if (index == 3 && !_shouldThrottle(_lastMessagesRefreshAt)) {
      // Messages : ConversationListScreen ne charge qu'au premier montage
      // (StatefulNavigationShell garde l'écran vivant en IndexedStack) — sans
      // ce refresh, les nouveaux messages/conversations reçus pendant qu'on
      // était sur un autre onglet restent invisibles tant qu'on ne fait pas
      // un pull-to-refresh manuel.
      _lastMessagesRefreshAt = DateTime.now();
      getIt<ConversationListBloc>().add(const ConversationsLoadRequested());
      // Rafraîchir aussi le compteur de non-lus support (même onglet).
      unawaited(getIt<SupportUnreadCubit>().refresh());
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      // Notifications, note en attente, compte Stripe, compteurs d'activité :
      // tout cela suppose un compte serveur. Un visiteur n'en a pas.
      if (!getIt<FirebaseSessionProbe>().hasRealSession) {
        _logTabScreen(widget.navigationShell.currentIndex);
        return;
      }
      context.read<NotificationBloc>().add(const NotificationsLoadRequested());
      // Note en attente : `RatingPromptHost` lit la file des avis au montage
      // et ne repasse par `PendingRatingChecked` que sur un back sans file.
      context.read<StripeAccountBloc>().add(const StripeAccountStatusLoaded());
      // Initialise le compteur de non-lus support au démarrage du shell.
      unawaited(getIt<SupportUnreadCubit>().refresh());
      _startBadgeSync();
      // Alimente le point d'attention de l'onglet Activités dès le démarrage,
      // sans attendre que l'utilisateur ouvre le hub.
      _loadActivityIndicators();
      // Onglet affiché au montage du shell (aucun tap ne l'a déclenché) : on
      // émet son $screen manuellement pour ne pas perdre la 1re vue.
      _logTabScreen(widget.navigationShell.currentIndex);
      _fcmSub = getIt<NotificationService>().newNotificationStream.listen((
        type,
      ) {
        if (!mounted) return;
        final refresh = ForegroundPushRefresh.forType(type);
        if (refresh.notificationFeed) {
          // Relit aussi le compteur, que NotificationBadgeListener reporte
          // sur l'icône : pas de relecture séparée pour la pastille.
          context.read<NotificationBloc>().add(
            const NotificationsLoadRequested(),
          );
        }
        if (refresh.activityIndicators) {
          // Une push peut être une nouvelle demande reçue ou une offre de
          // négociation : rafraîchir les compteurs de l'onglet aussi.
          _loadActivityIndicators();
        }
        if (refresh.vitrine && getIt.isRegistered<VitrineRefreshNotifier>()) {
          getIt<VitrineRefreshNotifier>().requestRefresh();
        }
        if (refresh.envois) {
          // Mes colis : un colis hors Yadony vient de changer d'étape.
          getIt<EnvoisRefreshNotifier>().requestRefresh();
        }
        if (refresh.profile) {
          final authBloc = context.read<AuthBloc>();
          if (!authBloc.isClosed) {
            authBloc.add(const AuthProfileRefreshRequested());
          }
        }
        if (refresh.referral) {
          // Bloc partagé avec l'écran Parrainage : la carte « Récompense
          // disponible » y apparaît, qu'il soit ouvert ou non.
          final referralBloc = getIt<ReferralBloc>();
          if (!referralBloc.isClosed) {
            referralBloc.add(
              const ReferralLoadRequested(includeReferees: true),
            );
          }
        }
      });
    });
  }

  /// Alimente la pastille de l'icône depuis les trois sources de non-lus.
  ///
  /// Le backend ne connaît que le fil de notifications : la messagerie vit dans Firestore
  /// et le support a son propre compteur. Une push pose donc une valeur incomplète, que
  /// l'application corrige ici dès qu'elle tourne.
  void _startBadgeSync() {
    final badge = getIt<AppBadgeService>();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      _badgeMessagesSub = getIt<FirestoreChatRepository>()
          .totalUnreadStream(uid)
          .listen(badge.setMessages);
    }
    final support = getIt<SupportUnreadCubit>();
    unawaited(badge.setSupport(support.state));
    _badgeSupportSub = support.stream.listen(badge.setSupport);
    // Le compteur de notifications arrive par NotificationsLoadRequested,
    // lancé juste avant, et NotificationBadgeListener le reporte sur l'icône.
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    // Un visiteur n'a pas de compte Stripe à rafraîchir.
    if (!getIt<FirebaseSessionProbe>().hasRealSession) return;
    if (state == AppLifecycleState.hidden) {
      // Aucune relecture du badge en partant : Android coupe les sockets de
      // l'application en arrière-plan et la requête échouait (FLUTTER-JQ).
      _hiddenAt = DateTime.now();
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    // Retour au premier plan : c'est le seul moment où l'application peut
    // corriger une pastille laissée par une push reçue écran éteint.
    unawaited(_badgeSync.onLifecycleChanged(state));
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    // Support et compte Stripe ne bougent pas en quelques secondes : on ne les
    // relit qu'après une vraie absence, pas après Face ID ou un coup d'œil au
    // centre de notifications.
    if (isResumeRefreshDue(hiddenAt: hiddenAt, now: DateTime.now())) {
      unawaited(getIt<SupportUnreadCubit>().refresh());
      // Le bloc est un singleton DI : il peut être fermé (ex. logout) alors
      // que ce shell est encore mounted — mounted seul ne protège pas contre
      // ce cas, d'où le check isClosed avant le add().
      final stripeBloc = context.read<StripeAccountBloc>();
      if (!stripeBloc.isClosed && stripeBloc.state.shouldResyncOnResume) {
        stripeBloc.add(const StripeAccountStatusRefreshed());
      }
    }
    // Profil jamais chargé alors que la session Firebase est réelle (ex. /auth/me
    // échoué au démarrage, réseau pas prêt au déverrouillage) : AuthBloc ne se
    // relance pas seul et l'app prenait l'utilisateur pour un invité pendant des
    // heures (FLUTTER-7X). Rafraîchissement silencieux : il n'émet pas
    // AuthLoading et n'ouvre donc pas de nouvelle fenêtre « invité ».
    final authBloc = context.read<AuthBloc>();
    if (!authBloc.isClosed &&
        authBloc.state.currentUser == null &&
        authBloc.state is! AuthLoading) {
      authBloc.add(const AuthProfileRefreshRequested());
    } else {
      _refreshProfileSilently();
    }
  }

  /// Relit le profil sans bruit (pas d'état de chargement), au plus une fois
  /// par fenêtre : l'identité peut avoir été validée hors de l'app (admin,
  /// webhook) sans qu'aucune push n'ait corrigé le profil en cache.
  void _refreshProfileSilently() {
    if (!mounted) return;
    final authBloc = context.read<AuthBloc>();
    if (authBloc.isClosed || authBloc.state is AuthLoading) return;
    if (!_profileRefreshThrottle.shouldRefresh(DateTime.now())) return;
    authBloc.add(const AuthProfileRefreshRequested());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fcmSub?.cancel();
    _badgeMessagesSub?.cancel();
    _badgeSupportSub?.cancel();
    unawaited(_ratingPrompt.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Vrai retour d'arrière-plan : les compteurs d'Activités se relisent en
    // silence, quel que soit l'onglet (le toucher de l'onglet garde sa
    // relecture complète du hub).
    return ActivityIndicatorsResumeReload(
      child: ConsentPromptHost(
        // Modals vidéo de l'admin : APP_OPEN puis le déclencheur de l'onglet
        // affiché, jamais par-dessus une autre feuille.
        child: VideoModalHost(
          tabIndex: widget.navigationShell.currentIndex,
          // La roue passe après les campagnes, les confirmations et les avis.
          child: WheelMomentHost(
            cubit: getItSafe<WheelsCubit>(),
            memory: getItSafe<WheelMomentMemory>(),
            accountId: currentAccountUid,
            canPresent: shellCanPresentWheel,
            isBusy: () =>
                VideoModalHost.hasWaitingModal || _ratingPrompt.isBusy,
            child: RatingPromptHost(
              cubit: _ratingPrompt,
              enabled: () => getIt<FirebaseSessionProbe>().hasRealSession,
              canPresent: shellCanPresentRatingSheet,
              onLegacy: () {
                final ratingBloc = context.read<RatingBloc>();
                if (!ratingBloc.isClosed) {
                  ratingBloc.add(const PendingRatingChecked());
                }
              },
              onSheetClosed: notifyDeliveryMomentForRatingQueue,
              child: MultiBlocListener(
                listeners: [
                  NotificationBadgeListener(badge: getIt<AppBadgeService>()),
                  BlocListener<RatingBloc, RatingState>(
                    listener: (context, state) {
                      if (state is PendingRatingFound && !_ratingPromptShown) {
                        _ratingPromptShown = true;
                        notifyDeliveryMomentForRatingPrompt(state);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted) return;
                          RatingBottomSheet.show(
                            context,
                            bidId: state.bidId,
                            travelerName: state.otherPartyName,
                            isTravelerRating: state.isTravelerRating,
                          );
                        });
                      }
                    },
                  ),
                ],
                child: BlocBuilder<StripeAccountBloc, StripeAccountState>(
                  buildWhen: (prev, curr) {
                    if (prev is StripeAccountReady &&
                        curr is StripeAccountReady) {
                      return prev.accountStatus.isRejected !=
                          curr.accountStatus.isRejected;
                    }
                    return prev.runtimeType != curr.runtimeType;
                  },
                  builder: (context, accountState) {
                    Widget? banner;
                    // Seul un compte REJETÉ garde un bandeau permanent : c'est un état
                    // terminal qui exige de contacter le support, l'utilisateur doit le
                    // voir sans le chercher.
                    //
                    // Un compte simplement désactivé n'en a plus : le bandeau squattait
                    // le haut de toutes les pages avec l'allure d'une erreur réseau,
                    // pour un état qui se règle en reprenant l'onboarding Stripe. Le
                    // gating de `/trips/create` (voir router.dart) suffit à l'annoncer
                    // au moment où il gêne vraiment.
                    if (accountState is StripeAccountReady) {
                      if (accountState.accountStatus.isRejected) {
                        banner = const AccountRejectedBanner();
                      }
                    }
                    return Scaffold(
                      // Le contenu passe DERRIÈRE la bottom nav (bar ancrée dont le
                      // fond s'étend sous le home indicator). Scaffold injecte la
                      // hauteur de la nav dans MediaQuery.padding.bottom du body,
                      // donc les écrans en SafeArea réservent l'espace.
                      extendBody: true,
                      body: Column(
                        children: [
                          ?banner,
                          const AppUpdatePromptGate(
                            key: ValueKey('app-update-prompt'),
                          ),
                          Expanded(child: widget.navigationShell),
                        ],
                      ),
                      bottomNavigationBar: MainShellBottomNav(
                        currentIndex: widget.navigationShell.currentIndex,
                        onTap: _onTap,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom nav « barre ancrée » : barre pleine opaque flush avec le bord de
/// l'écran (pas de marge, pas de glass) — plus lisible qu'une île translucide
/// sur les fonds chargés (carte, listes colorées) derrière. Une pastille
/// pleine glisse sous l'onglet actif ; l'orb glossy (onglet Suivi / scan QR)
/// est au même niveau que les 4 autres items, pas surélevé. Theme-aware :
/// couleurs dérivées du [ColorScheme] / brightness courants.
///
/// Cinq onglets avec libellés, que le flag des billets d'avion soit allumé ou
/// non : les billets vivent dans Activités (`/announcements/flights`), plus
/// dans la barre. Publique pour être testée sans monter tout le shell.
@visibleForTesting
class MainShellBottomNav extends StatelessWidget {
  const MainShellBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Diamètre de l'orb inline — plus petit que [DonyNavOrb.defaultSize]
  /// pour tenir au même niveau que les icônes des autres items dans
  /// [MainShell.navBarContentHeight].
  static const double _orbInlineSize = 40;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (p, c) =>
          (p is AuthAuthenticated) != (c is AuthAuthenticated) ||
          (c is AuthAuthenticated &&
              (p as AuthAuthenticated?)?.user.isProAccount !=
                  c.user.isProAccount) ||
          (c is AuthProfileUpdated),
      builder: (context, authState) {
        UserModel? authUser;
        if (authState is AuthAuthenticated) authUser = authState.user;
        if (authState is AuthProfileUpdated) authUser = authState.user;
        final isProAccount = authUser?.isProAccount ?? false;

        return BlocBuilder<ActiveRoleCubit, ActiveRole>(
          builder: (context, activeRole) {
            // Tab 1 — Activités (hub unique : depuis la Phase 2, le contenu ne
            // dépend plus du profil — cf. ActivitesHubScreen)
            // 'zap' remplacé par 'layout-grid' : l'éclair se lisait
            // « action rapide/boost », pas « mes trajets » — cf. audit UX bottom nav.
            final tab1Label = context.l10n.shellTabActivity;
            const tab1IconAsset = 'layout-grid';

            return DecoratedBox(
              // Coins du haut arrondis comme les feuilles (nouveau style,
              // lot 2) : la barre se pose sur l'écran au lieu de le couper.
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(DonyRadius.sheet),
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.45)
                        : DonyColors.ink800.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Padding(
                // Le fond coloré s'étend sous le home indicator ; seul le
                // contenu (icônes/libellés) respecte la safe area, comme
                // une tab bar iOS/Android native.
                padding: EdgeInsets.only(bottom: bottomPadding),
                child: SizedBox(
                  height: MainShell.navBarContentHeight,
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: [
                        _SlidingNavIndicator(
                          currentIndex: currentIndex,
                          barWidth: constraints.maxWidth,
                          color: cs.primary,
                        ),
                        Row(
                          children: [
                            // 0 — Accueil
                            Expanded(
                              child: _HomeTabItem(
                                currentIndex: currentIndex,
                                onTap: () => onTap(0),
                              ),
                            ),
                            // 1 — Activités (point d'attention = demandes reçues
                            // + négociations actives, les deux signaux que les
                            // cartes du hub portent aussi)
                            //
                            // Les notifications non lues sont volontairement
                            // exclues : la boîte de réception s'ouvre depuis la
                            // cloche de l'Accueil, pas depuis cet onglet. Les
                            // compter ici allumait un point qu'aucune action de
                            // l'onglet ne pouvait éteindre — on traitait toutes
                            // ses demandes, les pastilles des cartes tombaient,
                            // et le point restait jusqu'à un « Tout lire » sur
                            // un autre onglet. La cloche porte déjà son propre
                            // badge chiffré pour ce compteur.
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final pendingRequests = context
                                      .select<TravelerBidsBloc, int>(
                                        (b) => b.state is TravelerBidsLoaded
                                            ? (b.state as TravelerBidsLoaded)
                                                  .pendingCount
                                            : 0,
                                      );
                                  // Onglet : seulement quand c'est à
                                  // l'utilisateur de répondre (pas quand on
                                  // attend la partie adverse). La carte, elle,
                                  // reste allumée via activeCount.
                                  final activeNegos = context
                                      .select<NegotiationListBloc, int>(
                                        (b) => b.state.actionableCount,
                                      );
                                  Widget item(int tripNegos) => DonyNavItem(
                                    iconAsset: tab1IconAsset,
                                    label: tab1Label,
                                    index: 1,
                                    currentIndex: currentIndex,
                                    onTap: () => onTap(1),
                                    showDot:
                                        pendingRequests > 0 ||
                                        activeNegos > 0 ||
                                        tripNegos > 0,
                                  );
                                  // Discussions sur le prix d'un trajet
                                  // (commandes en ligne comprises), comme la
                                  // tuile « Discussions de prix ».
                                  if (!getIt
                                      .isRegistered<BidNegotiationListBloc>()) {
                                    return item(0);
                                  }
                                  return BlocSelector<
                                    BidNegotiationListBloc,
                                    BidNegotiationListState,
                                    int
                                  >(
                                    bloc: getIt<BidNegotiationListBloc>(),
                                    selector: tripNegotiationsAwaitingMe,
                                    builder: (_, tripNegos) => item(tripNegos),
                                  );
                                },
                              ),
                            ),
                            // 2 — Suivi / scan QR : orb au même niveau que
                            // les autres items, pas surélevé.
                            Expanded(
                              child: Center(
                                child: DonyNavOrb(
                                  size: _orbInlineSize,
                                  active: currentIndex == 2,
                                  onTap: () => onTap(2),
                                ),
                              ),
                            ),
                            // 3 — Messages
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  // `hasRealSession` : un visiteur a un uid
                                  // anonyme parfaitement valide, mais aucune
                                  // conversation. Ouvrir le stream sur cet uid
                                  // n'apporterait qu'une écoute Firestore
                                  // inutile, refusée par les règles d'accès.
                                  final uid =
                                      getIt<FirebaseSessionProbe>()
                                          .hasRealSession
                                      ? FirebaseAuth.instance.currentUser?.uid
                                      : null;
                                  if (uid == null || uid.isEmpty) {
                                    // Pendant le sign-out, ou pour un
                                    // visiteur : pas de stream Firestore
                                    // (path vide invalide).
                                    return DonyNavItem(
                                      iconAsset: 'message-circle',
                                      label: context.l10n.shellTabMessages,
                                      index: 3,
                                      currentIndex: currentIndex,
                                      onTap: () => onTap(3),
                                    );
                                  }
                                  return StreamBuilder<int>(
                                    stream: getIt<FirestoreChatRepository>()
                                        .totalUnreadStream(uid),
                                    builder: (context, snapshot) {
                                      return BlocBuilder<
                                        SupportUnreadCubit,
                                        int
                                      >(
                                        bloc: getIt<SupportUnreadCubit>(),
                                        builder: (context, supportUnread) {
                                          return DonyNavItem(
                                            iconAsset: 'message-circle',
                                            label:
                                                context.l10n.shellTabMessages,
                                            index: 3,
                                            currentIndex: currentIndex,
                                            onTap: () => onTap(3),
                                            badgeCount:
                                                (snapshot.data ?? 0) +
                                                supportUnread,
                                          );
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            // 4 — Moi (photo de profil style Facebook)
                            Expanded(
                              child: DonyNavItem(
                                iconAsset: 'user',
                                label: context.l10n.shellTabProfile,
                                index: 4,
                                currentIndex: currentIndex,
                                onTap: () => onTap(4),
                                isPro: isProAccount,
                                avatarUrl: authUser?.avatarUrl,
                                avatarName: authUser?.displayName,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Pastille bleue partagée, glissante, peinte derrière la [Row] d'items de
/// [MainShellBottomNav] — remplace le fondu indépendant par item pour une
/// transition de focus continue d'un onglet à l'autre (audit UX bottom nav).
/// Masquée sur les slots 2 (orb) et 4 (avatar) : ces deux-là ont déjà leur
/// propre traitement d'état actif (halo / anneau) qui ne se marie pas avec
/// une pilule pleine.
class _SlidingNavIndicator extends StatelessWidget {
  const _SlidingNavIndicator({
    required this.currentIndex,
    required this.barWidth,
    required this.color,
  });

  final int currentIndex;
  final double barWidth;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final itemWidth = barWidth / 5;
    final left =
        itemWidth * currentIndex + (itemWidth - DonyNavItem.pillWidth) / 2;
    final visible = currentIndex != 2 && currentIndex != 4;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      left: left,
      top: DonyNavItem.pillTopInset,
      width: DonyNavItem.pillWidth,
      height: DonyNavItem.pillHeight,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 320),
        opacity: visible ? 1 : 0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(DonyRadius.full),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.32),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Premier onglet : « Rechercher » pour l'accueil actuel, « Accueil » (icône
/// maison) pour le groupe `test` du test A/B, qui voit le nouvel accueil.
class _HomeTabItem extends StatelessWidget {
  const _HomeTabItem({required this.currentIndex, required this.onTap});

  final int currentIndex;
  final VoidCallback onTap;

  Widget _item(BuildContext context, HomeExperience group) {
    final hub = group == HomeExperience.test;
    return DonyNavItem(
      iconAsset: hub ? 'house' : 'search',
      label: hub ? context.l10n.shellTabHome : context.l10n.shellTabSearch,
      index: 0,
      currentIndex: currentIndex,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<HomeExperienceCubit>()) {
      return _item(context, HomeExperience.control);
    }
    return BlocBuilder<HomeExperienceCubit, HomeExperience>(
      bloc: getIt<HomeExperienceCubit>(),
      builder: _item,
    );
  }
}
