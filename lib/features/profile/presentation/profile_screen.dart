import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/billing/presentation/widgets/subscription_banner_host.dart';
import 'package:dony/features/company_stores/presentation/widgets/company_invitation_banner.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_status_signal.dart';
import 'package:dony/features/profile/bloc/profile_refresh_signal.dart';
import 'package:dony/features/profile/presentation/widgets/pending_deletion_banner.dart';
import 'package:dony/features/profile/presentation/widgets/profile_gp_pro_section.dart';
import 'package:dony/features/profile/presentation/widgets/profile_header.dart';
import 'package:dony/features/profile/presentation/widgets/profile_menu_sheet.dart';
import 'package:dony/features/profile/presentation/widgets/profile_sections.dart';
import 'package:dony/features/profile/presentation/widgets/profile_skeleton.dart';
import 'package:dony/features/profile/presentation/widgets/profile_tax_info_entry.dart';
import 'package:dony/features/settings/bloc/account_deletion_bloc.dart';
import 'package:dony/features/settings/presentation/widgets/delete_account_bottom_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Écran « Moi ».
///
/// Page unique : les trois onglets (Activité / Compte / Réglages) ont été
/// retirés. Une fois « Mes trajets et colis » parti vers le hub Activités,
/// chaque onglet ne portait plus que trois ou quatre lignes — la navigation
/// coûtait plus cher que le contenu qu'elle séparait.
/// Largeur des actions de la SliverAppBar de l'onglet Moi (scarabée de
/// signalement + burger + espaceur), moins la marge droite déjà prise par
/// [ProfileHeader] : c'est ce que la ligne nom + badge doit laisser libre
/// pour ne pas passer sous les boutons. À tenir alignée sur `actions` de
/// `_appBar`.
const double _kHeaderActionsInset =
    kMinInteractiveDimension +
    kDonyMinTapTarget +
    DonySpacing.sm -
    DonySpacing.lg;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _scroll = ScrollController();

  final GlobalKey _headerKey = GlobalKey();
  double? _measuredHeaderHeight;

  /// Dernier profil réellement reçu. `null` tant qu'aucun état porteur d'un
  /// utilisateur n'est passé, et c'est ce vide, lui seul, qui vaut squelette.
  /// Une fois connu, `AuthLoading` et `AuthError` ne le retirent pas : ce
  /// sont aussi les états d'une action annexe (mise à jour du profil, ajout
  /// d'e-mail qui échoue…) pendant laquelle l'utilisateur reste connecté.
  /// Même distinction que `_informsAboutSession` dans `upgrade_to_pro_screen`.
  UserModel? _lastUser;

  /// Estimation de repli — utilisée uniquement à la 1re frame, avant la
  /// mesure réelle du header (puis remplacée par la hauteur exacte).
  static const double _kContentHeight = 124.0;
  static const double _kProgressBarSectionHeight = 38.0;

  /// Hauteur de la nav flottante + marge, pour que le bas de la page passe
  /// au-dessus de l'île de navigation.
  static const double _kNavBarClearance = 100.0;

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(const AuthProfileRefreshRequested());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _logEvent(String event) {
    unawaited(getIt<AnalyticsService>().logEvent(event));
  }

  /// Feuille de menu du bouton burger. Elle est montée sur le navigateur
  /// racine, sans GoRouter ni blocs dans son contexte : elle rend une action,
  /// c'est l'écran qui trace et qui agit.
  Future<void> _openMenu(UserModel user) async {
    _logEvent(AnalyticsEvents.profileMenuOpened);
    final action = await ProfileMenuSheet.show(
      context,
      canDeleteAccount: !user.isPendingDeletion,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case ProfileMenuAction.editProfile:
        _logEvent(AnalyticsEvents.profileMenuEditOpened);
        unawaited(context.push('/profile/edit'));
      case ProfileMenuAction.settings:
        _logEvent(AnalyticsEvents.profileMenuSettingsOpened);
        unawaited(context.push('/settings'));
      case ProfileMenuAction.exportData:
        _logEvent(AnalyticsEvents.profileMenuExportOpened);
        unawaited(context.push('/settings/data'));
      case ProfileMenuAction.gpPro:
        _logEvent(AnalyticsEvents.profileMenuGpProOpened);
        await context.push<void>('/profile/gp-pro');
        // Au retour du menu : une demande a pu partir ou être décidée, la ligne
        // « GP Pro » du Profil se relit.
        notifyGpProStatusChanged();
      case ProfileMenuAction.logout:
        _logEvent(AnalyticsEvents.profileMenuLogoutTapped);
        await _confirmLogout();
      case ProfileMenuAction.deleteAccount:
        _logEvent(AnalyticsEvents.profileMenuDeleteOpened);
        await DeleteAccountBottomSheet.show(context);
    }
  }

  Future<void> _confirmLogout() async {
    final authBloc = context.read<AuthBloc>();
    final l = context.l10n;
    final confirmed = await DonyDialog.show(
      context,
      title: l.profileLogoutConfirmTitle,
      message: l.profileLogoutConfirmMessage,
      confirmLabel: l.profileLogoutAction,
      variant: DonyDialogVariant.destructive,
      iconAsset: 'circle-alert',
    );
    if (confirmed ?? false) {
      authBloc.add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthInitial || state is AuthAccountDeleted) {
              context.go('/auth/method');
            }
          },
        ),
        BlocListener<AccountDeletionBloc, AccountDeletionState>(
          listener: (context, state) {
            if (state is AccountReactivated) {
              context.read<AuthBloc>().add(const AuthCheckRequested());
            } else if (state is AccountDeletionError) {
              ErrorPresenter.show(context, state.error);
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: BlocBuilder<AuthBloc, AuthState>(
          // Reconstruit sur tout état porteur d'un profil (chargé, rafraîchi)
          // et, tant qu'aucun profil n'est connu, sur le va-et-vient
          // chargement ↔ erreur qui pilote le squelette. Une fois le profil
          // connu, l'`AuthLoading`/`AuthError` d'une action annexe ne doit
          // pas remplacer la page par le squelette (voir `_lastUser`).
          buildWhen: (_, curr) =>
              curr.currentUser != null ||
              (_lastUser == null && (curr is AuthLoading || curr is AuthError)),
          builder: (context, authState) {
            final user = authState.currentUser ?? _lastUser;
            // Profil jamais reçu : contrôle de démarrage encore en cours, ou
            // échoué hors ligne. Un squelette, jamais la page construite sur
            // des valeurs de repli (« Utilisateur », « Email manquant »…).
            // `AuthCheckRequested` pour réessayer, et non le rafraîchissement
            // silencieux : il émet `AuthLoading`, donc redonne le reflet, et
            // dit son échec.
            if (user == null) {
              return ProfileScreenSkeleton(
                hasError: authState is AuthError,
                onRetry: () =>
                    context.read<AuthBloc>().add(const AuthCheckRequested()),
              );
            }
            _lastUser = user;

            final isTraveler = user.isTraveler;
            final isSender = user.isSender;
            final isKycVerified = user.isKycVerified;
            final isProAccount = user.isProAccount;
            final isGpPro = user.gpPro;
            final displayName = user.displayName;

            return Builder(
              builder: (context) {
                final cs = Theme.of(context).colorScheme;
                final topPad = MediaQuery.of(context).padding.top;

                // La jauge de complétion a quitté ce header pour l'écran
                // « Modifier le profil » — la hauteur de repli n'a donc plus
                // jamais à compter avec sa section (toujours absente ici).
                final fallbackHeight =
                    topPad +
                    56.0 +
                    _kContentHeight -
                    _kProgressBarSectionHeight;
                // La hauteur mesurée inclut topPad (ProfileHeader le pose
                // en padding). Or SliverAppBar ré-ajoute topPad par-dessus
                // expandedHeight → l'extent vaudrait header+topPad et
                // laisserait ~topPad de vide sous le header. On le retranche.
                final rawHeaderHeight = _measuredHeaderHeight ?? fallbackHeight;
                final expandedHeight = (rawHeaderHeight - topPad).clamp(
                  kToolbarHeight,
                  double.infinity,
                );

                final profileHeader = ProfileHeader(
                  displayName: displayName,
                  isTraveler: isTraveler,
                  isSender: isSender,
                  isKycVerified: isKycVerified,
                  isProAccount: isProAccount,
                  gpPro: isGpPro,
                  avatarUrl: user.avatarUrl,
                  phoneNumber: user.phoneNumber,
                  declaredPhoneLevel: user.declaredPhoneVerification,
                  email: user.email,
                  city: user.city,
                  username: user.username,
                  topPadding: topPad,
                  trailingInset: _kHeaderActionsInset,
                  onTap: () {
                    _logEvent(AnalyticsEvents.profileHeaderTapped);
                    unawaited(context.push('/profile/edit'));
                  },
                );

                // Mesure la hauteur réelle du header (sonde hors-écran) pour
                // dimensionner l'AppBar exactement : zéro overflow, zéro gap,
                // quel que soit le wrap des chips ou la barre de progression.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final box =
                      _headerKey.currentContext?.findRenderObject()
                          as RenderBox?;
                  final h = box?.size.height;
                  if (h != null &&
                      (_measuredHeaderHeight == null ||
                          (_measuredHeaderHeight! - h).abs() > 0.5)) {
                    setState(() => _measuredHeaderHeight = h);
                  }
                });

                return Stack(
                  children: [
                    // Sonde de mesure invisible (même config que l'en-tête
                    // visible) — ne peint rien, ne prend pas de place.
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Offstage(
                        child: KeyedSubtree(
                          key: _headerKey,
                          child: profileHeader,
                        ),
                      ),
                    ),
                    RefreshIndicator(
                      color: cs.primary,
                      onRefresh: () async {
                        context.read<AuthBloc>().add(
                          const AuthProfileRefreshRequested(),
                        );
                        // Sections qui lisent leurs propres données
                        // (magasins, équipe d'une société).
                        notifyProfileRefreshRequested();
                      },
                      child: CustomScrollView(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          _appBar(
                            context: context,
                            expandedHeight: expandedHeight,
                            displayName: displayName,
                            avatarUrl: user.avatarUrl,
                            isKycVerified: isKycVerified,
                            isProAccount: isProAccount,
                            gpPro: isGpPro,
                            header: profileHeader,
                            onMenu: () => _openMenu(user),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              DonySpacing.lg,
                              DonySpacing.lg,
                              DonySpacing.lg,
                              _kNavBarClearance +
                                  MediaQuery.paddingOf(context).bottom,
                            ),
                            sliver: SliverList.list(
                              children: _sections(
                                context: context,
                                user: user,
                                isProAccount: isProAccount,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  SliverAppBar _appBar({
    required BuildContext context,
    required double expandedHeight,
    required String displayName,
    required String? avatarUrl,
    required bool isKycVerified,
    required bool isProAccount,
    required bool gpPro,
    required Widget header,
    required VoidCallback onMenu,
  }) {
    final cs = Theme.of(context).colorScheme;

    return SliverAppBar(
      expandedHeight: expandedHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      centerTitle: false,
      backgroundColor: cs.surface,
      surfaceTintColor: Colors.transparent,
      // Le titre replié s'abonne seul au scroll : sans ça, un setState par
      // pixel scrollé reconstruirait toute la page — et relancerait ses
      // animations d'entrée.
      title: AnimatedBuilder(
        animation: _scroll,
        builder: (context, _) {
          final offset = _scroll.hasClients
              ? _scroll.offset.clamp(0.0, double.infinity)
              : 0.0;
          final progress = (offset / _kContentHeight).clamp(0.0, 1.0);

          return Opacity(
            opacity: progress,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DonyAvatar(
                  name: displayName,
                  imageUrl: avatarUrl,
                  size: DonyAvatarSize.xs,
                  verified: isKycVerified,
                  pro: isProAccount,
                  gpPro: gpPro,
                ),
                const SizedBox(width: DonySpacing.sm),
                Flexible(
                  child: Text(
                    displayName,
                    style: Theme.of(context).textTheme.titleSmall!.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isKycVerified) ...[
                  const SizedBox(width: DonySpacing.xs),
                  DonyIcon(
                    'badge-check',
                    size: 13,
                    color: DonyVerifiedBadge.colorFor(
                      pro: isProAccount,
                      gpPro: gpPro,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      // Le burger remplace le crayon du header : dans la barre épinglée, il
      // reste sous le doigt une fois le header replié, là où le crayon
      // disparaissait au défilement. Même icône, même feuille qu'Activités.
      actions: [
        const DonyFeedbackButton(),
        SizedBox(
          width: kDonyMinTapTarget,
          height: kDonyMinTapTarget,
          child: IconButton(
            key: const Key('profile-menu-button'),
            padding: EdgeInsets.zero,
            onPressed: onMenu,
            tooltip: context.l10n.profileMenuButtonTooltip,
            icon: DonyIcon(
              'menu',
              color: cs.onSurface,
              semanticLabel: context.l10n.profileMenuButtonTooltip,
            ),
          ),
        ),
        const SizedBox(width: DonySpacing.sm),
      ],
      flexibleSpace: FlexibleSpaceBar(
        // none : pas de parallax/étirement du background (sinon il est
        // agrandi puis décalé → vide sous le header).
        collapseMode: CollapseMode.none,
        // Le background est forcé à la taille de l'extent du sliver. Au 1er
        // frame (avant mesure de la sonde) `expandedHeight` peut sous-estimer
        // la hauteur réelle du header (nom 2 lignes, chips qui wrap…) → la
        // Column déborderait. Le ScrollView non scrollable laisse le header
        // prendre sa hauteur naturelle : box trop courte = clip silencieux
        // (zéro overflow), box correcte = rendu identique (top-aligné).
        background: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: header,
        ),
      ),
    );
  }

  /// Contenu de la page, dans l'ordre : ce qu'on vient vérifier souvent
  /// (compte, argent) avant ce qu'on consulte rarement (suivi, réglages).
  ///
  /// Aucune section n'est conditionnée au rôle — modèle double rôle : tout
  /// utilisateur est voyageur et expéditeur dès l'inscription, et peut donc
  /// activer les paiements par carte comme passer en compte PRO.
  List<Widget> _sections({
    required BuildContext context,
    required UserModel user,
    required bool isProAccount,
  }) {
    const gap = SizedBox(height: DonySpacing.lg);
    var delay = 80;
    Widget animated(Widget child) {
      final w = child
          .animate()
          .fadeIn(delay: Duration(milliseconds: delay))
          .slideY(begin: 0.04, curve: Curves.easeOutCubic);
      delay += 40;
      return w;
    }

    final showAccountSection = ProfileAccountSection.isVisible(user);

    return [
      // Porte lui-même son espacement de section (voir
      // `SubscriptionBannerHost`) : aucun `gap` ne doit suivre cette ligne,
      // il s'additionnerait au padding déjà posé par le `SliverPadding` de
      // cet écran quand rien n'est affiché.
      SubscriptionBannerHost(isProAccount: isProAccount),
      // Invitation d'équipe par pseudo en attente (écran 10) : porte son
      // propre espacement bas, rien du tout sans invitation.
      CompanyInvitationBannerHost(kycVerified: user.isKycVerified),
      if (user.isPendingDeletion && user.deletionRequestedAt != null) ...[
        PendingDeletionBanner(
          deletionRequestedAt: user.deletionRequestedAt!,
          onReactivate: () => context.read<AccountDeletionBloc>().add(
            const ReactivateAccount(),
          ),
        ),
        const SizedBox(height: DonySpacing.lg),
      ],
      // La bannière porte désormais aussi l'identité et les paiements : une
      // seule question posée à l'utilisateur (« qu'est-ce qui manque ? »),
      // une seule carte pour y répondre. Elle décide seule de s'afficher —
      // `isProfileComplete` ne connaît pas ces deux étapes-là — et porte son
      // propre écart bas pour ne rien occuper une fois tout complété.
      ProfileCompletionBanner(
        user: user,
        onTap: () => context.push('/profile/edit'),
      ).animate().fadeIn(delay: 40.ms),

      animated(ProfileAccountSection(user: user)),
      // Compte entièrement vérifié → la section se réduit à SizedBox.shrink :
      // sans cette condition, l'espacement d'avant et celui d'après
      // s'empilaient en un vide de ~2× la hauteur voulue.
      if (showAccountSection) gap,
      animated(ProfileMoneySection(user: user)),
      gap,
      // Bannière ou ligne « Informations fiscales » (DAC7) : porte son propre
      // espacement bas, et ne laisse aucun vide quand elle est absente.
      ProfileTaxInfoEntry(user: user),
      animated(ProfileGpProSection(user: user)),
      gap,
      animated(ProfileReputationSection(user: user)),
      gap,
      animated(
        ProfileAdvantagesSection(user: user, isProAccount: isProAccount),
      ),
      gap,
      animated(const ProfileFollowUpSection()),
      gap,
      animated(const ProfileHelpSection()),

      // « Se déconnecter » a quitté le bas de page pour la feuille de menu :
      // il fallait défiler six sections pour l'atteindre.
      const SizedBox(height: DonySpacing.xxl),
      Text(
        context.l10n.profileFooterVersion,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.outline,
        ),
        textAlign: TextAlign.center,
      ),
    ];
  }
}
