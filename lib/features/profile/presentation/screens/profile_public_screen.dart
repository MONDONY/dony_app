import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_emoji.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/presentation/widgets/auth_required_sheet.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_place_card.dart';
import 'package:dony/features/incident_report/data/repositories/incident_report_repository.dart';
import 'package:dony/features/matching/data/grid_prefill.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/block_user_action.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_announcement_bottom_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/messaging/bloc/ask_question/ask_question_cubit.dart';
import 'package:dony/features/messaging/presentation/widgets/ask_question_tile.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_photo_viewer.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';
import 'package:dony/features/profile/bloc/gp_pro_showcase_cubit.dart';
import 'package:dony/features/profile/bloc/open_listings_cubit.dart';
import 'package:dony/features/profile/bloc/profile_public_bloc.dart';
import 'package:dony/features/profile/bloc/profile_public_event.dart';
import 'package:dony/features/profile/bloc/profile_public_state.dart';
import 'package:dony/features/profile/data/models/open_listing.dart';
import 'package:dony/features/profile/data/models/profile_public_model.dart';
import 'package:dony/features/profile/presentation/profile_labels.dart';
import 'package:dony/features/profile/presentation/widgets/all_reviews_bottom_sheet.dart';
import 'package:dony/features/profile/presentation/widgets/open_listings_section.dart';
import 'package:dony/features/ratings/data/models/rating_summary.dart';
import 'package:dony/features/ratings/presentation/widgets/report_rating_button.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_bloc.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_event.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_state.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/features/vitrine/data/poster_band.dart';
import 'package:dony/l10n/country_names.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

part 'gp_pro_showcase_view.dart';

// ─── Route args ───────────────────────────────────────────────────────────────

class ProfilePublicArgs {
  final String? userId;

  const ProfilePublicArgs({this.userId});
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class ProfilePublicScreen extends StatefulWidget {
  const ProfilePublicScreen({super.key, this.userId});

  final String? userId;

  @override
  State<ProfilePublicScreen> createState() => _ProfilePublicScreenState();
}

class _ProfilePublicScreenState extends State<ProfilePublicScreen> {
  String get _effectiveUserId => widget.userId?.isNotEmpty == true
      ? widget.userId!
      : FirebaseAuth.instance.currentUser?.uid ?? '';

  /// Sans identifiant explicite, l'écran affiche le profil de l'utilisateur
  /// courant (repli sur l'uid Firebase, qui n'est pas l'id métier : on ne peut
  /// donc pas le comparer à celui d'AuthBloc).
  bool get _opensOwnProfileByDefault => widget.userId?.isNotEmpty != true;

  /// Garde : le statut d'abonnement n'est chargé qu'une fois par écran, que
  /// la décision soit prise à l'init ou au chargement du profil.
  bool _subscribeStatusRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<ProfilePublicBloc>();
      if (bloc.state is ProfilePublicInitial) {
        bloc.add(ProfilePublicRequested(_effectiveUserId));
      }
      // Si l'on sait déjà qu'il s'agit du profil d'un autre, le statut
      // d'abonnement part tout de suite ; sinon on attend le profil chargé
      // (BlocListener du build).
      final loaded = bloc.state is ProfilePublicLoaded
          ? (bloc.state as ProfilePublicLoaded).profile
          : null;
      _maybeLoadSubscribeStatus(context, loadedProfile: loaded);
    });
  }

  /// Le bouton « S'abonner » vaut pour tout profil qui n'est pas le mien :
  /// tout compte peut être voyageur (Sentry FLUTTER-DB). Ce n'est donc pas
  /// l'écran appelant qui décide.
  bool _isOwnProfile(
    BuildContext context, {
    ProfilePublicModel? loadedProfile,
  }) {
    if (_opensOwnProfileByDefault) return true;
    final currentUserId = _currentUserId(context);
    if (currentUserId == null) return false;
    if (currentUserId == widget.userId) return true;
    return loadedProfile != null && loadedProfile.userId == currentUserId;
  }

  /// Faute d'utilisateur courant connu, on ne peut écarter le cas « mon
  /// profil » qu'avec le profil chargé : on attend alors celui-ci.
  bool _canDecideOwnership(
    BuildContext context, {
    ProfilePublicModel? loadedProfile,
  }) =>
      _opensOwnProfileByDefault ||
      _currentUserId(context) != null ||
      loadedProfile != null;

  void _maybeLoadSubscribeStatus(
    BuildContext context, {
    ProfilePublicModel? loadedProfile,
  }) {
    if (_subscribeStatusRequested) return;
    if (!_canDecideOwnership(context, loadedProfile: loadedProfile)) return;
    if (_isOwnProfile(context, loadedProfile: loadedProfile)) return;
    _subscribeStatusRequested = true;
    context.read<TravelerSubscribeBloc>().add(
      LoadSubscribeStatus(_effectiveUserId),
    );
  }

  /// Returns the current user's id from AuthBloc, or null.
  /// Returns null gracefully if AuthBloc is not in scope.
  String? _currentUserId(BuildContext context) {
    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        return authState.user.id;
      }
      if (authState is AuthProfileUpdated) {
        return authState.user.id;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;

    return BlocConsumer<ProfilePublicBloc, ProfilePublicState>(
      listenWhen: (_, current) => current is ProfilePublicLoaded,
      listener: (context, state) {
        if (state is ProfilePublicLoaded) {
          _maybeLoadSubscribeStatus(context, loadedProfile: state.profile);
          final showcase = _showcaseCubitOrNull(context);
          if (state.profile.gpPro &&
              showcase != null &&
              showcase.state.gridStatus == GpProGridStatus.idle) {
            unawaited(
              showcase.load(
                state.profile.userId.isNotEmpty
                    ? state.profile.userId
                    : _effectiveUserId,
              ),
            );
          }
        }
      },
      builder: (context, state) {
        final isOwnProfile = _isOwnProfile(
          context,
          loadedProfile: state is ProfilePublicLoaded ? state.profile : null,
        );
        final showButton = !isOwnProfile;
        // Nom affiché de la personne consultée, connu seulement une fois le
        // profil chargé. Il nomme les entrées du menu ⋯ (« Signaler X »,
        // « Bloquer X ») ; tant qu'il manque, l'entrée « Bloquer » reste
        // masquée plutôt que d'annoncer un blocage anonyme.
        final String? viewedName =
            state is ProfilePublicLoaded &&
                state.profile.displayName.trim().isNotEmpty
            ? state.profile.displayName
            : null;

        // ── Contextual app bar title ──────────────────────────────────────────
        // Own profile → "Ce que les autres voient"
        // Other user, loaded → their displayName (or "Profil" as fallback)
        // Other user, loading/error → "Profil"
        final String appBarTitle;
        if (isOwnProfile) {
          appBarTitle = l.profilePublicOwnProfileTitle;
        } else if (viewedName != null) {
          appBarTitle = viewedName;
        } else {
          appBarTitle = l.profilePublicTitleFallback;
        }

        Widget body;
        if (state is ProfilePublicLoading || state is ProfilePublicInitial) {
          body = const DonyDetailSkeleton();
        } else if (state is ProfilePublicError) {
          body = _ErrorView(
            title: l.profilePublicLoadErrorTitle,
            error: state.error,
            retryLabel: l.commonRetry,
            onRetry: () => context.read<ProfilePublicBloc>().add(
              ProfilePublicRequested(_effectiveUserId),
            ),
          );
        } else if (state is ProfilePublicLoaded) {
          body = _LoadedView(
            // Mon profil ouvert sans id : l'id métier vient du profil chargé,
            // le repli Firebase n'est lu qu'en dernier recours.
            userId: !_opensOwnProfileByDefault
                ? widget.userId!
                : state.profile.userId.isNotEmpty
                ? state.profile.userId
                : _effectiveUserId,
            profile: state.profile,
            recentRatings: state.recentRatings,
            showSubscribeButton: showButton,
          );
        } else {
          body = const SizedBox.shrink();
        }

        final cs = Theme.of(context).colorScheme;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: DonyAppBar(
            title: appBarTitle,
            actions: isOwnProfile
                ? null
                : [
                    // Signaler et Bloquer partagent un seul menu ⋯ : deux
                    // icônes alignées dans l'app bar transformeraient deux
                    // actions rares en bruit permanent.
                    PopupMenuButton<String>(
                      tooltip: l.profilePublicMoreOptionsTooltip,
                      icon: DonyIcon('ellipsis', color: cs.onSurfaceVariant),
                      onSelected: (value) {
                        switch (value) {
                          case 'report':
                            context.push(
                              '/settings/report-incident',
                              extra: {
                                'targetType': IncidentTargetType.user,
                                'targetId': _effectiveUserId,
                              },
                            );
                          case 'block':
                            // Cet écran a déjà son menu contextuel :
                            // showBlockMenu en rouvrirait un second avec le
                            // même libellé. On va droit à la confirmation.
                            if (viewedName != null) {
                              showBlockConfirmDialog(
                                context,
                                userId: _effectiveUserId,
                                displayName: viewedName,
                                // Un compte bloqué disparaît : on quitte sa
                                // page, où « S'abonner » resterait à portée.
                                onBlocked: () {
                                  if (!context.mounted) return;
                                  if (context.canPop()) {
                                    context.pop();
                                  } else {
                                    context.go('/home');
                                  }
                                },
                              );
                            }
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'report',
                          child: _MenuRow(
                            iconAsset: 'flag',
                            label: viewedName == null
                                ? l.profilePublicReportAction
                                : l.profilePublicReportUserAction(viewedName),
                          ),
                        ),
                        if (viewedName != null)
                          PopupMenuItem(
                            value: 'block',
                            child: _MenuRow(
                              iconAsset: 'ban',
                              label: l.profilePublicBlockUserAction(viewedName),
                            ),
                          ),
                      ],
                    ),
                  ],
          ),
          body: body,
          bottomNavigationBar:
              state is ProfilePublicLoaded &&
                  state.profile.gpPro &&
                  showButton &&
                  _showcaseCubitOrNull(context) != null
              ? _GpProActionBar(profile: state.profile)
              : null,
        );
      },
    );
  }
}

// ─── App bar menu row ─────────────────────────────────────────────────────────

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.iconAsset, required this.label});

  final String iconAsset;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        DonyIcon(iconAsset, size: 20, color: cs.onSurfaceVariant),
        const SizedBox(width: DonySpacing.sm),
        Flexible(
          child: Text(
            label,
            style: tt.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─── Error state ─────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.title,
    required this.error,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final Object error;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DonyEmptyState(
      type: DonyEmptyStateType.error,
      mascotte: DonyMascotteType.erreurLegere,
      iconAsset: 'circle-alert',
      title: title,
      description: ErrorPresenter.resolve(error, l10n: context.l10n).message,
      actionLabel: retryLabel,
      onAction: onRetry,
    );
  }
}

// ─── Loaded view (flat / editorial layout) ────────────────────────────────────

class _LoadedView extends StatelessWidget {
  const _LoadedView({
    required this.userId,
    required this.profile,
    required this.recentRatings,
    required this.showSubscribeButton,
  });

  final String userId;
  final ProfilePublicModel profile;
  final RatingSummary recentRatings;
  final bool showSubscribeButton;

  @override
  Widget build(BuildContext context) {
    if (profile.gpPro && _showcaseCubitOrNull(context) != null) {
      return _GpProShowcaseView(
        userId: userId,
        profile: profile,
        recentRatings: recentRatings,
        showSubscribeButton: showSubscribeButton,
      );
    }
    return CustomScrollView(
      slivers: [
        // ── Hero — bandeau bleu + carte de chiffres à cheval ────────────────────
        SliverToBoxAdapter(
          child:
              _ProfileHero(
                    profile: profile,
                    stats: _StatsRow(profile: profile),
                    subscribeAction: showSubscribeButton
                        ? const _SubscribeAction()
                        : null,
                    // La note ouvre la feuille des avis : sur un profil long,
                    // les avis sont tout en bas (retour de testeur FLUTTER-RY).
                    onRatingTap: profile.ratingCount > 0
                        ? () => AllReviewsBottomSheet.show(
                            context,
                            userId: userId,
                            initialSummary: recentRatings,
                          )
                        : null,
                  )
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: 0.04, curve: Curves.easeOutCubic),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: DonySpacing.md)),

        // ── Vérifications (FLUTTER-4H) ────────────────────────────────────────
        SliverToBoxAdapter(
          child: _FlatSection(
            child: _VerificationsSection(profile: profile),
          ).animate().fadeIn(delay: 70.ms, duration: 300.ms),
        ),

        // ── GP Pro : entreprise déclarée et explication du badge ──────────────
        if (profile.gpPro)
          SliverToBoxAdapter(
            child: _FlatSection(
              child: _GpProSection(profile: profile),
            ).animate().fadeIn(delay: 75.ms, duration: 300.ms),
          ),

        // ── Magasins d'une société : adresse, horaires, ouvert ou fermé ───────
        if (profile.stores.isNotEmpty)
          SliverToBoxAdapter(
            child: _FlatSection(
              child: _StoresSection(stores: profile.stores),
            ).animate().fadeIn(delay: 78.ms, duration: 300.ms),
          ),

        // ── À propos section ──────────────────────────────────────────────────
        if (profile.bio != null && profile.bio!.trim().isNotEmpty)
          SliverToBoxAdapter(
            child: _FlatSection(
              child: _AboutSection(bio: profile.bio!),
            ).animate().fadeIn(delay: 80.ms, duration: 300.ms),
          ),

        // ── En cours : trajets et demandes ouverts de ce membre ───────────────
        // Seulement sur le profil d'un autre : le sien, on le voit déjà dans
        // « Mes trajets » et « Mes colis ». Se masque seul sans cubit fourni.
        if (showSubscribeButton)
          const SliverToBoxAdapter(child: OpenListingsSection()),

        // ── Langues section ───────────────────────────────────────────────────
        if (profile.languages.isNotEmpty)
          SliverToBoxAdapter(
            child: _FlatSection(
              child: _TravelerInfoSection(languages: profile.languages),
            ).animate().fadeIn(delay: 120.ms, duration: 300.ms),
          ),

        // ── Badges section ────────────────────────────────────────────────────
        if (profile.badges.isNotEmpty)
          SliverToBoxAdapter(
            child: _FlatSection(
              child: _BadgesSection(badges: profile.badges),
            ).animate().fadeIn(delay: 160.ms, duration: 300.ms),
          ),

        // ── Contact / Availability section ────────────────────────────────────
        if (profile.contactMode != null || profile.responseDelayHours != null)
          SliverToBoxAdapter(
            child: _FlatSection(
              child: _ContactInfoSection(profile: profile),
            ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
          ),

        // ── Avis récents section ──────────────────────────────────────────────
        SliverToBoxAdapter(
          child: _FlatSection(
            child: _RecentReviewsSection(
              summary: recentRatings,
              userId: userId,
            ),
          ).animate().fadeIn(delay: 240.ms, duration: 300.ms),
        ),

        // Bottom safe-area padding
        const SliverToBoxAdapter(child: SizedBox(height: DonySpacing.xxl)),
      ],
    );
  }
}

// ─── Flat section wrapper — hairline top border, horizontal padding ───────────

class _FlatSection extends StatelessWidget {
  const _FlatSection({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: cs.outline.withValues(alpha: 0.6)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.lg,
          vertical: DonySpacing.lg,
        ),
        child: child,
      ),
    );
  }
}

// ─── Profile hero — fond de header standard, identité + abonnement ────────────

/// En-tête d'identité : même fond (`cs.surface`) que la barre du haut et que
/// les headers des autres écrans (voir `ProfileHeader`). Avatar à gauche, badges
/// sous le nom, abonnement et chiffres dans le même bloc.
class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.profile,
    required this.stats,
    this.subscribeAction,
    this.onRatingTap,
  });

  final ProfilePublicModel profile;
  final Widget stats;
  final Widget? subscribeAction;

  /// Ouvre la feuille des avis ; `null` sans avis (rien à ouvrir, ligne inerte).
  final VoidCallback? onRatingTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    final ratingStr = profile.averageRating > 0
        ? formatOneDecimal(l, profile.averageRating)
        : '-';
    final metaLine = l.profilePublicRatingLine(
      ratingStr,
      profile.ratingCount,
      profile.memberSince,
    );
    // Deux lignes au plus : « Membre depuis … » restait coupé par des points de
    // suspension sur un écran étroit (retour de testeur FLUTTER-S2).
    final metaText = Text(
      metaLine,
      key: const Key('profile-public-meta-line'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: tt.bodySmall?.copyWith(
        color: cs.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return Container(
      key: const Key('profile-public-header'),
      width: double.infinity,
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.base,
        DonySpacing.lg,
        DonySpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _HeroAvatar(
                name: profile.displayName,
                imageUrl: profile.avatarUrl,
                verified: profile.kycVerified,
                pro: profile.isProAccount,
                gpPro: profile.gpPro,
              ),
              const SizedBox(width: DonySpacing.base),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (onRatingTap == null)
                      metaText
                    else
                      Semantics(
                        button: true,
                        hint: l.profilePublicRatingTapSemantics,
                        child: GestureDetector(
                          key: const Key('profile-public-rating-tap'),
                          behavior: HitTestBehavior.opaque,
                          onTap: onRatingTap,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: kDonyMinTapTarget,
                            ),
                            child: Row(
                              children: [
                                Expanded(child: metaText),
                                const SizedBox(width: DonySpacing.xs),
                                DonyIcon(
                                  'chevron-right',
                                  size: 16,
                                  color: cs.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (profile.lastSeenDaysAgo != null)
                      Text(
                        lastSeenLabel(l, profile.lastSeenDaysAgo!),
                        key: const Key('profile-last-seen'),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    if (_showsIndividualPill(profile) ||
                        profile.kycVerified ||
                        profile.isProAccount ||
                        profile.gpPro) ...[
                      const SizedBox(height: DonySpacing.sm),
                      Wrap(
                        spacing: DonySpacing.xs,
                        runSpacing: DonySpacing.xs,
                        children: [
                          if (_showsIndividualPill(profile))
                            _HeroPill(
                              label: l.travelerStatusChipIndividual,
                              background: cs.surfaceContainerHighest,
                              foreground: cs.onSurfaceVariant,
                            ),
                          if (profile.kycVerified)
                            _HeroPill(
                              label: l.profilePublicVerified,
                              background: cs.primary,
                              foreground: cs.onPrimary,
                            ),
                          if (profile.isProAccount)
                            _HeroPill(
                              label: l.profilePublicProBadge,
                              background: DonyColors.kycBadgeGold,
                              foreground: _kProPillText,
                            ),
                          if (profile.gpPro)
                            const GpProBadge(surface: 'public_profile'),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (subscribeAction != null) ...[
            const SizedBox(height: DonySpacing.base),
            subscribeAction!,
          ],
          const SizedBox(height: DonySpacing.sm),
          stats,
        ],
      ),
    );
  }
}

/// Initiales du profil en thème sombre (aplat brun, texte terre cuite clair).
const Color _kInitialsBgDark = Color(0xFF3A2218);
const Color _kInitialsFgDark = Color(0xFFE98A62);

/// Texte très foncé sur la pastille dorée PRO (≥ 8:1).
const Color _kProPillText = Color(0xFF2B1B00);

class _HeroAvatar extends StatelessWidget {
  const _HeroAvatar({
    required this.name,
    required this.verified,
    required this.pro,
    required this.gpPro,
    this.imageUrl,
  });

  final String name;
  final bool verified;
  final bool pro;
  final bool gpPro;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const size = 76.0;
    final initials = _initials(name);

    Widget avatar;
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      avatar = ClipOval(
        child: DonyImage(
          url: imageUrl!,
          width: size,
          height: size,
          placeholder: (_) => _initialsCircle(context, initials, size),
          errorWidget: (_) => _initialsCircle(context, initials, size),
        ),
      );
    } else {
      avatar = _initialsCircle(context, initials, size);
    }

    final hasPhoto = imageUrl != null && imageUrl!.isNotEmpty;
    final avatarStack = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size + 6,
          height: size + 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: cs.primary.withValues(alpha: 0.35),
              width: 2,
            ),
          ),
          child: ClipOval(child: avatar),
        ),
        if (verified)
          Positioned(
            right: -4,
            bottom: -4,
            child: DonyVerifiedBadge(
              key: const Key('profile-public-verified-badge'),
              size: 28,
              pro: pro,
              gpPro: gpPro,
            ),
          ),
      ],
    );
    if (!hasPhoto) return avatarStack;
    // Toucher la photo l'ouvre en grand, zoomable : la vignette ne laisse pas
    // voir le visage (Sentry FLUTTER-8D).
    return Semantics(
      button: true,
      label: context.l10n.profilePhotoViewAction,
      child: GestureDetector(
        key: const Key('profile-public-avatar'),
        behavior: HitTestBehavior.opaque,
        onTap: () => RequestPhotoViewer.show(context, urls: [imageUrl!]),
        child: avatarStack,
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts[0][0].toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _initialsCircle(BuildContext context, String initials, double size) {
    // Terre cuite pâle et texte terre cuite foncé (≥ 4.5:1), versions sombres
    // en thème sombre.
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dark ? _kInitialsBgDark : DonyColors.terra50,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: dark ? _kInitialsFgDark : DonyColors.terra700,
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        style: tt.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// « Actif aujourd'hui / hier / il y a 3 jours / il y a plus d'un mois » :
/// au jour près, pas plus précis (FLUTTER-4H partie 2 ; « Actif » plutôt que
/// « Vu », FLUTTER-EV).
@visibleForTesting
String lastSeenLabel(AppLocalizations l, int daysAgo) {
  if (daysAgo <= 0) return l.profilePublicLastSeenToday;
  if (daysAgo == 1) return l.profilePublicLastSeenYesterday;
  if (daysAgo <= 30) return l.profilePublicLastSeenDaysAgo(daysAgo);
  return l.profilePublicLastSeenLongAgo;
}

/// Temps de réponse arrondi à une unité lisible : « < 1 h », « 3 h », « 2 j ».
@visibleForTesting
String responseTimeLabel(AppLocalizations l, int minutes) {
  if (minutes < 60) return l.profilePublicResponseUnderHour;
  final hours = (minutes / 60).ceil();
  if (hours < 24) return l.profilePublicResponseHours(hours);
  return l.profilePublicResponseDays((hours / 24).ceil());
}

// ─── Stats row — 2 equal columns, no box ─────────────────────────────────────

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    return IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              value: profile.averageRating > 0
                  ? formatOneDecimal(l, profile.averageRating)
                  : '-',
              label: l.profilePublicStatRatingLabel,
              iconAsset: 'star',
              iconColor: DonyColors.warning500,
            ),
          ),
          VerticalDivider(
            color: cs.outline.withValues(alpha: 0.6),
            width: 1,
            thickness: 1,
          ),
          Expanded(
            child: _StatItem(
              value: '${profile.completedBidsCount}',
              label: l.profilePublicStatDeliveriesLabel,
              iconAsset: 'package',
              iconColor: cs.primary,
            ),
          ),
          // Mesuré sur ses réponses aux demandes (FLUTTER-4H partie 2) ;
          // absent tant qu'il n'y a pas assez de décisions pour être juste.
          if (profile.measuredResponseMinutes != null) ...[
            VerticalDivider(
              color: cs.outline.withValues(alpha: 0.6),
              width: 1,
              thickness: 1,
            ),
            Expanded(
              child: _StatItem(
                key: const Key('profile-response-time'),
                value: responseTimeLabel(l, profile.measuredResponseMinutes!),
                label: l.profilePublicStatResponseLabel,
                iconAsset: 'timer',
                iconColor: cs.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    super.key,
    required this.value,
    required this.label,
    required this.iconAsset,
    required this.iconColor,
  });

  final String value;
  final String label;
  final String iconAsset;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconAsset == 'package'
              ? const DonyEmoji.parcel(size: 18)
              : DonyIcon(iconAsset, size: 18, color: iconColor),
          const SizedBox(height: DonySpacing.xs),
          Text(
            value,
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 19,
              color: cs.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            label,
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Section label helper ─────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Text(
      text,
      style: tt.labelSmall?.copyWith(
        color: cs.onSurfaceVariant,
        letterSpacing: 0.7,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

// ─── À propos section ─────────────────────────────────────────────────────────

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.bio});
  final String bio;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(context.l10n.profilePublicAboutSectionLabel),
        const SizedBox(height: DonySpacing.sm),
        Text(
          bio,
          style: tt.bodyMedium?.copyWith(color: cs.onSurface, height: 1.55),
        ),
      ],
    );
  }
}

// ─── Magasins d'une société ───────────────────────────────────────────────────

/// Les magasins d'une société, du plus ancien au plus récent comme les sert le
/// back : une carte par magasin avec « Itinéraire ». Jamais d'appel : le profil
/// public ne porte pas de téléphone.
class _StoresSection extends StatelessWidget {
  const _StoresSection({required this.stores});
  final List<StoreModel> stores;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      key: const Key('profile-stores'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(context.l10n.profilePublicStoresSectionLabel),
        const SizedBox(height: DonySpacing.xs),
        for (var i = 0; i < stores.length; i++) ...[
          if (i > 0) Divider(height: 1, color: cs.surfaceContainerHighest),
          StorePlaceCard(
            store: stores[i],
            showCall: false,
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
          ),
        ],
        const SizedBox(height: DonySpacing.xs),
        // Encart gris de la maquette 9 : où trouver le téléphone d'un magasin.
        Container(
          key: const Key('profile-stores-phone-note'),
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.md,
            vertical: DonySpacing.sm + DonySpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(DonyRadius.sm),
          ),
          child: Text(
            context.l10n.profilePublicStoresPhoneNote,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── GP Pro : entreprise déclarée et explication du badge ───────────────────

/// Pastille « Particulier » : seulement un voyageur qui a répondu « particulier »
/// et qui n'a pas le badge GP Pro (le badge dit déjà tout).
bool _showsIndividualPill(ProfilePublicModel profile) =>
    !profile.gpPro && profile.travelerStatus == TravelerStatus.individual;

/// Section d'un GP Pro : la ligne de l'entreprise déclarée (raison sociale,
/// immatriculation, pays) avec sa mention, puis l'accordéon « Qu'est-ce qu'un
/// GP Pro ? », replié par défaut. Yadony ne vérifie pas l'entreprise auprès des
/// registres : la mention le dit. Sans information d'entreprise (badge accordé
/// avant la déclaration), seul l'accordéon s'affiche.
class _GpProSection extends StatelessWidget {
  const _GpProSection({required this.profile});
  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final country = profile.businessCountry;
    final parts = <String>[
      if (_filled(profile.businessName)) profile.businessName!.trim(),
      if (_filled(profile.businessRegistrationNumber))
        l.profilePublicBusinessLineNumber(
          profile.businessRegistrationNumber!.trim(),
        ),
      if (_filled(country)) countryName(l, country!),
    ];
    return Column(
      key: const Key('profile-gp-pro'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (parts.isNotEmpty) ...[
          Text(
            parts.join(' · '),
            style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: DonySpacing.xxs),
          Text(
            l.profilePublicBusinessDeclared,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.md),
        ],
        const _GpProExplainer(),
      ],
    );
  }

  static bool _filled(String? value) =>
      value != null && value.trim().isNotEmpty;
}

/// Accordéon replié « Qu'est-ce qu'un GP Pro ? ». L'ouverture est l'état interne
/// de `ExpansionTile`, sans `setState` ni état d'écran.
class _GpProExplainer extends StatelessWidget {
  const _GpProExplainer();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(DonyRadius.md),
      child: Material(
        color: cs.surfaceContainerHighest,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: const Key('profile-gp-pro-explainer'),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.base,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(
              DonySpacing.base,
              0,
              DonySpacing.base,
              DonySpacing.base,
            ),
            expandedAlignment: Alignment.centerLeft,
            title: Text(
              l.gpProInfoTitle,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            children: [Text(l.gpProExplainerBody, style: tt.bodyMedium)],
          ),
        ),
      ),
    );
  }
}

// ─── Vérifications section (FLUTTER-4H) ─────────────────────────────────────

/// Ce que la personne a vérifié (téléphone, e-mail, pièce d'identité) et, si
/// elle l'a choisi, son pays de résidence : rassure les deux parties.
class _VerificationsSection extends StatelessWidget {
  const _VerificationsSection({required this.profile});
  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final country = profile.residenceCountry;
    return Column(
      key: const Key('profile-verifications'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(l.profilePublicVerificationsSectionLabel),
        const SizedBox(height: DonySpacing.sm),
        _VerificationRow(
          label: l.profilePublicVerificationPhone,
          // SMS d'abord ; sinon un numéro déclaré puis vérifié par l'équipe.
          verified: profile.phoneVerified || profile.phoneYadonyVerified,
          yadonyVerified: !profile.phoneVerified && profile.phoneYadonyVerified,
        ),
        _VerificationRow(
          label: l.profilePublicVerificationEmail,
          verified: profile.emailVerified,
        ),
        _VerificationRow(
          label: l.profilePublicVerificationIdentity,
          verified: profile.kycVerified,
        ),
        if (country != null && country.isNotEmpty) ...[
          const SizedBox(height: DonySpacing.sm),
          Row(
            key: const Key('profile-residence-country'),
            children: [
              DonyIcon(
                'map-pin',
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  l.profilePublicResidesIn(countryName(l, country)),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _VerificationRow extends StatelessWidget {
  const _VerificationRow({
    required this.label,
    required this.verified,
    this.yadonyVerified = false,
  });
  final String label;
  final bool verified;

  /// Vérifié par l'équipe Yadony et non par SMS : autre libellé, autre icône
  /// (`shield-check`) et autre teinte (info), comme [PhoneVerificationBadge].
  final bool yadonyVerified;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    return Semantics(
      label:
          '$label, ${verified ? (yadonyVerified ? l.phoneVerificationYadony : l.profilePublicVerifiedValue) : l.profilePublicNotVerifiedValue}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
        child: Row(
          children: [
            DonyIcon(
              !verified
                  ? 'circle-x'
                  : (yadonyVerified ? 'shield-check' : 'circle-check'),
              size: 18,
              color: !verified
                  ? cs.onSurfaceVariant
                  : (yadonyVerified ? cs.info : cs.success),
            ),
            const SizedBox(width: DonySpacing.sm),
            Expanded(child: Text(label, style: tt.bodyMedium)),
            Text(
              verified
                  ? (yadonyVerified
                        ? l.phoneVerificationYadony
                        : l.profilePublicVerifiedValue)
                  : l.profilePublicNotVerifiedValue,
              style: tt.bodySmall?.copyWith(
                color: !verified
                    ? cs.onSurfaceVariant
                    : (yadonyVerified ? cs.info : cs.success),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Langues section ──────────────────────────────────────────────────────────

class _TravelerInfoSection extends StatelessWidget {
  const _TravelerInfoSection({required this.languages});

  final List<String> languages;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (languages.isNotEmpty)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionLabel(context.l10n.profilePublicLanguagesSectionLabel),
                const SizedBox(height: DonySpacing.sm),
                Wrap(
                  spacing: DonySpacing.xs,
                  runSpacing: DonySpacing.xs,
                  children: languages
                      .map(
                        (lang) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DonySpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(
                              DonyRadius.full,
                            ),
                          ),
                          child: Text(
                            spokenLanguageLabel(context.l10n, lang),
                            style: tt.labelMedium?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── Badges section ───────────────────────────────────────────────────────────

class _BadgesSection extends StatelessWidget {
  const _BadgesSection({required this.badges});

  final List<String> badges;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(context.l10n.profilePublicBadgesSectionLabel),
        const SizedBox(height: DonySpacing.sm),
        Wrap(
          spacing: DonySpacing.sm,
          runSpacing: DonySpacing.sm,
          children: badges
              .map(
                (b) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.sm,
                    vertical: DonySpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(DonyRadius.full),
                  ),
                  child: Text(
                    b,
                    style: tt.labelMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

// ─── Contact / availability section ──────────────────────────────────────────

class _ContactInfoSection extends StatelessWidget {
  const _ContactInfoSection({required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    String? contactLabel;
    String? contactIcon;
    switch (profile.contactMode) {
      case 'call':
        contactLabel = l.profilePublicContactCallLabel;
        contactIcon = 'phone';
      case 'message':
        contactLabel = l.profilePublicContactMessageLabel;
        contactIcon = 'message-circle';
      case 'both':
        contactLabel = l.profilePublicContactBothLabel;
        contactIcon = 'messages-square';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(l.profilePublicAvailabilitySectionLabel),
        const SizedBox(height: DonySpacing.sm),
        Wrap(
          spacing: DonySpacing.sm,
          runSpacing: DonySpacing.sm,
          children: [
            if (contactLabel != null)
              _InfoChip(iconAsset: contactIcon!, label: contactLabel, cs: cs),
            if (profile.responseDelayHours != null)
              _InfoChip(
                iconAsset: 'timer',
                label: l.profilePublicRespondsWithin(
                  profile.responseDelayHours!,
                ),
                cs: cs,
              ),
          ],
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.iconAsset,
    required this.label,
    required this.cs,
  });

  final String iconAsset;
  final String label;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon(iconAsset, size: 14, color: cs.primary),
          const SizedBox(width: DonySpacing.xs),
          Text(
            label,
            style: tt.labelMedium?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Avis récents section — flat rows with hairline dividers ─────────────────

class _RecentReviewsSection extends StatelessWidget {
  const _RecentReviewsSection({required this.summary, required this.userId});

  final RatingSummary summary;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    final recentItems = summary.ratings.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(l.profilePublicRecentReviewsSectionLabel),
        const SizedBox(height: DonySpacing.sm),
        if (recentItems.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DonySpacing.base),
            child: Text(
              l.profilePublicNoReviewsYet,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          )
        else
          ...List.generate(recentItems.length, (i) {
            final item = recentItems[i];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: cs.outline.withValues(alpha: 0.5),
                  ),
                _FlatReviewRow(item: item),
              ],
            );
          }),

        // "Voir tous les avis" — inline text link, not a boxed button
        if (summary.ratingCount > 0) ...[
          const SizedBox(height: DonySpacing.base),
          GestureDetector(
            onTap: () => AllReviewsBottomSheet.show(
              context,
              userId: userId,
              initialSummary: summary,
            ),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              // Ensure min 44pt touch area
              padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
              child: Text(
                l.profilePublicSeeAllReviews(summary.ratingCount),
                style: tt.bodyMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FlatReviewRow extends StatelessWidget {
  const _FlatReviewRow({required this.item});

  final RatingItem item;

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts[0][0].toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;

    final authorName = item.authorName?.isNotEmpty == true
        ? item.authorName!
        : l.profileUserFallback;
    final hasCorridor = item.departureCity != null && item.arrivalCity != null;
    final initials = _initials(authorName);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.base),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author avatar
          _ReviewAvatar(
            name: authorName,
            imageUrl: item.authorAvatarUrl,
            initials: initials,
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Author + date row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        authorName,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: DonySpacing.xs),
                    Text(
                      DateFormat.yMd(l.localeName).format(item.createdAt),
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                // Stars
                Row(
                  children: List.generate(5, (i) {
                    return DonyIcon(
                      i < item.stars ? 'star-fill' : 'star',
                      size: 13,
                      color: i < item.stars
                          ? DonyColors.warning500
                          : cs.onSurfaceVariant,
                    );
                  }),
                ),
                // Comment
                if (item.comment != null && item.comment!.isNotEmpty) ...[
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    item.comment!,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
                // Corridor
                if (hasCorridor) ...[
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    '${item.departureCity} → ${item.arrivalCity}',
                    style: tt.labelSmall?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ReportRatingButton(item: item),
        ],
      ),
    );
  }
}

class _ReviewAvatar extends StatelessWidget {
  const _ReviewAvatar({
    required this.name,
    required this.initials,
    this.imageUrl,
  });

  final String name;
  final String initials;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const size = 36.0;

    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return ClipOval(
        child: DonyImage(
          url: imageUrl!,
          width: size,
          height: size,
          placeholder: (_) =>
              _InitialsCircle(initials: initials, size: size, cs: cs),
          errorWidget: (_) =>
              _InitialsCircle(initials: initials, size: size, cs: cs),
        ),
      );
    }

    return _InitialsCircle(initials: initials, size: size, cs: cs);
  }
}

class _InitialsCircle extends StatelessWidget {
  const _InitialsCircle({
    required this.initials,
    required this.size,
    required this.cs,
  });

  final String initials;
  final double size;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: cs.primary,
        ),
      ),
    );
  }
}

// ─── Subscribe action — compact button + interactive bell (in-hero) ──────────

class _SubscribeAction extends StatelessWidget {
  const _SubscribeAction({this.neutral = false});

  /// Vitrine d'un GP Pro : contour neutre au lieu de l'aplat bleu, pour
  /// laisser « Envoyer un colis » seule action en bleu.
  final bool neutral;

  Future<void> _confirmUnsubscribe(BuildContext context) async {
    final l = context.l10n;
    final confirmed = await DonyDialog.show(
      context,
      title: l.followUnfollowDialogTitle,
      message: l.profilePublicUnfollowDialogMessage,
      confirmLabel: l.followUnfollowButton,
      variant: DonyDialogVariant.destructive,
      iconAsset: 'bell-off',
    );
    if ((confirmed ?? false) && context.mounted) {
      context.read<TravelerSubscribeBloc>().add(const UnsubscribePressed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;

    // Pleine largeur du header, 44 pt de haut (zone tactile minimale).
    const size = Size.fromHeight(kDonyMinTapTarget);

    return BlocBuilder<TravelerSubscribeBloc, TravelerSubscribeState>(
      builder: (context, state) {
        final isLoading =
            state.status == TravelerSubscribeStatus.loading ||
            state.status == TravelerSubscribeStatus.initial;

        if (state.subscribed) {
          return Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isLoading
                      ? null
                      : () => _confirmUnsubscribe(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: size,
                    side: BorderSide(color: cs.primary, width: 1.5),
                  ),
                  child: Text(l.followFollowingButton),
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              IconButton(
                tooltip: state.pushEnabled
                    ? l.profilePublicDisablePushTooltip
                    : l.profilePublicEnablePushTooltip,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(kDonyMinTapTarget),
                  side: BorderSide(color: cs.primary, width: 1.5),
                ),
                icon: DonyIcon(
                  state.pushEnabled ? 'bell' : 'bell-off',
                  color: cs.primary,
                ),
                onPressed: isLoading
                    ? null
                    : () => context.read<TravelerSubscribeBloc>().add(
                        TogglePushPressed(!state.pushEnabled),
                      ),
              ),
            ],
          );
        }

        if (neutral) {
          return SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isLoading
                  ? null
                  : () => context.read<TravelerSubscribeBloc>().add(
                      const SubscribePressed(),
                    ),
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                foregroundColor: cs.onSurface,
                side: BorderSide(color: cs.outline),
              ),
              icon: DonyIcon('plus', size: 18, color: cs.onSurface),
              label: Text(l.followFollowButton),
            ),
          );
        }
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isLoading
                ? null
                : () => context.read<TravelerSubscribeBloc>().add(
                    const SubscribePressed(),
                  ),
            style: FilledButton.styleFrom(minimumSize: size),
            icon: DonyIcon('plus', size: 18, color: cs.onPrimary),
            label: Text(l.followFollowButton),
          ),
        );
      },
    );
  }
}
