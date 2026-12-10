part of 'profile_public_screen.dart';

// ─── Vitrine d'un GP Pro ──────────────────────────────────────────────────────
//
// Profil public d'un GP Pro présenté comme une page de vente : bandeau, carte
// d'identité, quatre onglets (Trajets, Prix, Avis, Infos ou Magasins) et, sur
// le profil d'un autre, une barre « Écrire » + « Envoyer un colis ».
// Maquettes : https://claude.ai/artifact/LRbM63HvowJ9CtFNNwfpVy (lot A).

/// Cubit de la vitrine s'il est fourni (routes du profil public) ; sans lui,
/// l'écran garde sa présentation classique (tests, aperçus).
GpProShowcaseCubit? _showcaseCubitOrNull(BuildContext context) {
  try {
    return context.read<GpProShowcaseCubit>();
  } catch (_) {
    return null;
  }
}

/// Trajets ouverts du membre, du départ le plus proche au plus lointain.
List<AnnouncementModel> _openTrips(OpenListingsState state) =>
    state is OpenListingsLoaded
    ? ([
        for (final listing in state.items.whereType<OpenTripListing>())
          if (listing.announcement.status == 'ACTIVE') listing.announcement,
      ]..sort((a, b) => a.departureDate.compareTo(b.departureDate)))
    : const [];

OpenListingsCubit? _openListingsCubitOrNull(BuildContext context) {
  try {
    return context.read<OpenListingsCubit>();
  } catch (_) {
    return null;
  }
}

class _GpProShowcaseView extends StatelessWidget {
  const _GpProShowcaseView({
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
    final listings = _openListingsCubitOrNull(context);
    return BlocBuilder<GpProShowcaseCubit, GpProShowcaseState>(
      builder: (context, showcase) {
        Widget withTrips(Widget Function(OpenListingsState) build) =>
            listings == null
            ? build(const OpenListingsInitial())
            : BlocBuilder<OpenListingsCubit, OpenListingsState>(
                bloc: listings,
                builder: (_, s) => build(s),
              );

        return withTrips(
          (tripsState) => CustomScrollView(
            key: const Key('gp-showcase'),
            slivers: [
              SliverToBoxAdapter(
                child: _ShowcaseHeader(
                  profile: profile,
                  nextTrip: _openTrips(tripsState).firstOrNull,
                ),
              ),
              if (showSubscribeButton)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      DonySpacing.base,
                      DonySpacing.md,
                      DonySpacing.base,
                      0,
                    ),
                    child: _SubscribeAction(neutral: true),
                  ),
                ),
              SliverToBoxAdapter(
                child: _ShowcaseTabs(
                  current: showcase.tab,
                  infoIsStores: profile.stores.isNotEmpty,
                ),
              ),
              ...switch (showcase.tab) {
                GpProShowcaseTab.trips => [
                  SliverToBoxAdapter(
                    child: _TripsTab(
                      state: tripsState,
                      userId: userId,
                      own: !showSubscribeButton,
                    ),
                  ),
                ],
                GpProShowcaseTab.prices => [
                  SliverToBoxAdapter(
                    child: _PricesTab(
                      showcase: showcase,
                      trips: _openTrips(tripsState),
                      selectable: showSubscribeButton,
                    ),
                  ),
                ],
                GpProShowcaseTab.reviews => [
                  SliverToBoxAdapter(
                    child: _ReviewsTab(summary: recentRatings, userId: userId),
                  ),
                ],
                GpProShowcaseTab.info => [
                  SliverToBoxAdapter(child: _InfoTab(profile: profile)),
                ],
              },
              const SliverToBoxAdapter(
                child: SizedBox(height: DonySpacing.xxl),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── En-tête : bandeau bas et carte d'identité bleue ─────────────────────────

/// Haut de la vitrine (bandeau et carte d'identité), tel qu'un client le
/// voit : l'aperçu de « Ma vitrine ».
class GpProShowcasePreview extends StatelessWidget {
  const GpProShowcasePreview({super.key, required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) => _ShowcaseHeader(profile: profile);
}

class _ShowcaseHeader extends StatelessWidget {
  const _ShowcaseHeader({required this.profile, this.nextTrip});

  final ProfilePublicModel profile;
  final AnnouncementModel? nextTrip;

  static const double _bandHeight = 112;
  static const double _posterHeight = PosterBand.height;
  static const double _overlap = PosterBand.cardOverlap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final trip = nextTrip;
    final poster = profile.posterUrl;
    final height = poster == null ? _bandHeight : _posterHeight;
    final Widget band;
    if (poster != null) {
      // Affiche validée par l'équipe : cadrée sur la partie choisie par le
      // pro (focalY), ouverte en entier au toucher.
      band = Semantics(
        button: true,
        label: context.l10n.gpShowcasePosterOpen,
        excludeSemantics: true,
        child: GestureDetector(
          key: const Key('gp-showcase-poster'),
          behavior: HitTestBehavior.opaque,
          onTap: () => RequestPhotoViewer.show(context, urls: [poster]),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: DonyImage(
              url: poster,
              height: height,
              width: double.infinity,
              alignment: Alignment(0, profile.posterFocalY * 2 - 1),
            ),
          ),
        ),
      );
    } else {
      // Sans affiche : aplat gris clair qui porte le prochain trajet.
      band = Container(
        key: const Key('gp-showcase-band'),
        height: height,
        width: double.infinity,
        color: cs.surfaceContainerHighest,
        padding: const EdgeInsets.fromLTRB(
          DonySpacing.lg,
          DonySpacing.base,
          DonySpacing.lg,
          0,
        ),
        alignment: Alignment.topLeft,
        child: trip == null
            ? null
            : _RouteLine(
                from: trip.departureCity,
                to: trip.arrivalCity,
                style: tt.headlineLarge?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
      );
    }
    return Stack(
      children: [
        band,
        Padding(
          padding: EdgeInsets.fromLTRB(
            DonySpacing.base,
            height - _overlap,
            DonySpacing.base,
            0,
          ),
          child: _IdentityCard(profile: profile),
        ),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final on = cs.onSurface;
    final muted = cs.onSurfaceVariant;

    final stats = <Widget>[
      // Sans avis : « Nouveau », comme sur les cartes de trajet, plutôt
      // qu'un tiret suivi de « aucun avis ».
      if (profile.ratingCount > 0 && profile.averageRating > 0)
        _CardStat(
          key: const Key('gp-stat-rating'),
          value: formatOneDecimal(l, profile.averageRating),
          label: l.gpShowcaseStatReviews(profile.ratingCount),
        )
      else
        _CardStat(
          key: const Key('gp-stat-rating'),
          value: l.listingNewRatingLabel,
        ),
      if (profile.completedTripsCount != null)
        _CardStat(
          key: const Key('gp-stat-trips'),
          value: '${profile.completedTripsCount}',
          label: l.gpShowcaseStatTrips,
        ),
      if (profile.measuredResponseMinutes != null)
        _CardStat(
          key: const Key('gp-stat-response'),
          value: responseTimeLabel(l, profile.measuredResponseMinutes!),
          label: l.gpShowcaseStatResponse,
        ),
    ];

    return DecoratedBox(
      key: const Key('gp-showcase-identity'),
      // Carte neutre : le bleu reste aux badges et à l'action principale
      // (retour du propriétaire, 09/12 : « trop de bleu »).
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(
          color: context.a11y.highContrast
              ? cs.outline
              : cs.outline.withValues(alpha: 0.6),
        ),
        boxShadow: DonyShadow.sm,
      ),
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.base),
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
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.headlineSmall?.copyWith(
                          color: on,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: DonySpacing.xs),
                      Wrap(
                        spacing: DonySpacing.xs,
                        runSpacing: DonySpacing.xs,
                        children: [
                          const GpProBadge(surface: 'public_profile'),
                          if (profile.kycVerified)
                            _HeroPill(
                              label: l.profilePublicVerified,
                              background: cs.primary,
                              foreground: cs.onPrimary,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (profile.tagline != null) ...[
              const SizedBox(height: DonySpacing.sm),
              Text(
                profile.tagline!,
                key: const Key('gp-showcase-tagline'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyLarge?.copyWith(
                  color: on,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (profile.businessName != null &&
                profile.businessName!.trim().isNotEmpty) ...[
              const SizedBox(height: DonySpacing.sm),
              Text(
                profile.businessName!.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(
                  color: muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: DonySpacing.md),
            Divider(
              height: 1,
              thickness: 1,
              color: cs.outline.withValues(alpha: 0.6),
            ),
            const SizedBox(height: DonySpacing.md),
            Row(children: [for (final s in stats) Expanded(child: s)]),
          ],
        ),
      ),
    );
  }
}

class _CardStat extends StatelessWidget {
  const _CardStat({super.key, required this.value, this.label});

  final String value;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          style: tt.titleLarge?.copyWith(
            color: cs.onSurface,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (label != null)
          Text(
            label!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
      ],
    );
  }
}

// ─── Onglets ──────────────────────────────────────────────────────────────────

class _ShowcaseTabs extends StatelessWidget {
  const _ShowcaseTabs({required this.current, required this.infoIsStores});

  final GpProShowcaseTab current;
  final bool infoIsStores;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = {
      GpProShowcaseTab.trips: l.gpShowcaseTabTrips,
      GpProShowcaseTab.prices: l.gpShowcaseTabPrices,
      GpProShowcaseTab.reviews: l.gpShowcaseTabReviews,
      GpProShowcaseTab.info: infoIsStores
          ? l.gpShowcaseTabStores
          : l.gpShowcaseTabInfo,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.sm,
      ),
      child: Row(
        children: [
          for (final entry in labels.entries)
            Expanded(
              child: _TabPill(
                label: entry.value,
                selected: entry.key == current,
                onTap: () =>
                    context.read<GpProShowcaseCubit>().selectTab(entry.key),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        key: Key('gp-tab-$label'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.full),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          height: kDonyMinTapTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? cs.inverseSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(DonyRadius.full),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.labelLarge?.copyWith(
              color: selected ? cs.onInverseSurface : cs.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _TabTitle extends StatelessWidget {
  const _TabTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        DonySpacing.md,
      ),
      child: Text(
        text,
        style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

// ─── Onglet Trajets ───────────────────────────────────────────────────────────

class _TripsTab extends StatelessWidget {
  const _TripsTab({
    required this.state,
    required this.userId,
    required this.own,
  });

  final OpenListingsState state;
  final String userId;

  /// Son propre profil : ses trajets s'ouvrent comme les siens.
  final bool own;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (state is OpenListingsInitial || state is OpenListingsLoading) {
      return const Padding(
        padding: EdgeInsets.all(DonySpacing.xl),
        child: Center(
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (state is OpenListingsFailed) {
      final cs = Theme.of(context).colorScheme;
      final tt = Theme.of(context).textTheme;
      return Padding(
        key: const Key('gp-trips-error'),
        padding: const EdgeInsets.all(DonySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.gpShowcaseTripsLoadError,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            TextButton(
              onPressed: () => _openListingsCubitOrNull(context)?.load(userId),
              child: Text(l.commonRetry),
            ),
          ],
        ),
      );
    }
    final trips = _openTrips(state);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TabTitle(l.gpShowcaseOpenTrips(trips.length)),
        if (trips.isEmpty)
          _EmptyNote(text: l.gpShowcaseNoTripBody)
        else
          for (var i = 0; i < trips.length; i++)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.base,
                0,
                DonySpacing.base,
                DonySpacing.md,
              ),
              child: TravelerCard(
                announcement: trips[i],
                index: i,
                compact: true,
                isOwnAnnouncement: own,
                onTap: () => showTravelerAnnouncementSheet(
                  context,
                  announcement: trips[i],
                ),
              ),
            ),
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.lg),
      child: Text(
        text,
        style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      ),
    );
  }
}

// ─── Onglet Prix ──────────────────────────────────────────────────────────────

/// Icône d'un article d'après son libellé ; colis par défaut.
String _itemIcon(String label) {
  final l = normalizeGridLabel(label);
  // « phone » couvre aussi « téléphone » et « telephone ».
  if (l.contains('phone')) return 'smartphone';
  if (l.contains('document') || l.contains('papier') || l.contains('lettre')) {
    return 'file-text';
  }
  // « cam » couvre « camera » et « caméra ».
  if (l.contains('photo') || l.contains('cam')) return 'camera';
  return 'package';
}

/// Prix au kilo le plus bas parmi les trajets ouverts, dans la devise du
/// premier ; `null` sans trajet ni prix au kilo.
String? _perKgFrom(List<AnnouncementModel> trips) {
  if (trips.isEmpty) return null;
  final currency = trips.first.currency;
  double? min;
  for (final t in trips) {
    final p = t.pricePerKgDisplay;
    if (p == null || t.currency != currency) continue;
    if (min == null || p < min) min = p;
  }
  return min == null ? null : formatPriceIn(min, currency);
}

class _PricesTab extends StatelessWidget {
  const _PricesTab({
    required this.showcase,
    required this.trips,
    required this.selectable,
  });

  final GpProShowcaseState showcase;
  final List<AnnouncementModel> trips;

  /// Faux sur son propre profil : rien à choisir.
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    if (showcase.gridStatus == GpProGridStatus.loading ||
        showcase.gridStatus == GpProGridStatus.idle) {
      return const Padding(
        padding: EdgeInsets.all(DonySpacing.xl),
        child: Center(
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final grid = showcase.grid;
    final items = grid?.items ?? const <PublicPriceGridItem>[];
    final perKg = _perKgFrom(trips);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TabTitle(
          items.isEmpty ? l.gpShowcasePerKgOnlyTitle : l.gpShowcasePricesTitle,
        ),
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            child: LayoutBuilder(
              builder: (context, c) {
                final w = (c.maxWidth - DonySpacing.md) / 2;
                return Wrap(
                  spacing: DonySpacing.md,
                  runSpacing: DonySpacing.md,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      SizedBox(
                        width: w,
                        child: _PriceTag(
                          item: items[i],
                          currency: grid!.currency,
                          quantity: showcase.quantities[items[i].label] ?? 0,
                          selectable: selectable,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        if (grid != null && items.isNotEmpty && grid.priceBeforeServiceFee)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.lg,
              DonySpacing.sm,
              DonySpacing.lg,
              0,
            ),
            child: Text(
              l.gpShowcasePricesBeforeFee,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.base,
            DonySpacing.md,
            DonySpacing.base,
            0,
          ),
          child: DonyCard(
            key: const Key('gp-prices-per-kg'),
            child: Row(
              children: [
                const DonyEmoji.parcel(size: 28),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (items.isNotEmpty)
                        Text(
                          l.gpShowcasePerKgTitle,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      Text(
                        perKg == null
                            ? l.gpShowcasePerKgUnknown
                            : l.gpShowcasePerKgFrom(perKg),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceTag extends StatelessWidget {
  const _PriceTag({
    required this.item,
    required this.currency,
    required this.quantity,
    required this.selectable,
  });

  final PublicPriceGridItem item;
  final String currency;
  final int quantity;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final bg = cs.surface;
    final fg = cs.onSurface;
    final cubit = context.read<GpProShowcaseCubit>();
    return Container(
      key: Key('gp-price-${item.label}'),
      padding: const EdgeInsets.all(DonySpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: Border.all(
          color: context.a11y.highContrast
              ? cs.outline
              : cs.outline.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon(_itemIcon(item.label), size: 32, color: cs.primary),
          const SizedBox(height: DonySpacing.sm),
          Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            formatPriceIn(item.unitPriceDisplay, currency),
            style: tt.titleLarge?.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (selectable) ...[
            const SizedBox(height: DonySpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StepButton(
                  icon: 'minus',
                  semantics: l.gpShowcaseItemRemove(item.label),
                  filled: false,
                  onTap: quantity == 0
                      ? null
                      : () => cubit.decrement(item.label),
                ),
                Text(
                  '$quantity',
                  style: tt.titleMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                _StepButton(
                  icon: 'plus',
                  semantics: l.gpShowcaseItemAdd(item.label),
                  filled: true,
                  onTap: () => cubit.increment(item.label),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.semantics,
    required this.filled,
    required this.onTap,
  });

  final String icon;
  final String semantics;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final bg = filled ? cs.inverseSurface : cs.surface;
    final fg = filled ? cs.onInverseSurface : cs.onSurface;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semantics,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: kDonyMinTapTarget / 2,
        child: Container(
          width: kDonyMinTapTarget,
          height: kDonyMinTapTarget,
          decoration: BoxDecoration(
            color: enabled ? bg : bg.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            // Bouton « − » blanc sur une étiquette blanche : la bordure le
            // rend visible (maquette du 09/12).
            border: filled ? null : Border.all(color: cs.outline),
          ),
          alignment: Alignment.center,
          child: DonyIcon(
            icon,
            size: 20,
            color: enabled ? fg : fg.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

// ─── Onglet Avis ──────────────────────────────────────────────────────────────

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab({required this.summary, required this.userId});

  final RatingSummary summary;
  final String userId;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    if (summary.ratingCount == 0) {
      return Padding(
        padding: const EdgeInsets.all(DonySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.gpShowcaseNoReviewsTitle,
              style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              l.gpShowcaseNoReviewsBody,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
    final maxCount = summary.distribution.values.fold<int>(
      0,
      (a, b) => b > a ? b : a,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.sm,
        DonySpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatOneDecimal(l, summary.averageRating),
                    key: const Key('gp-reviews-average'),
                    style: tt.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    l.gpShowcaseReviewsOutOf(summary.ratingCount),
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(width: DonySpacing.lg),
              Expanded(
                child: Column(
                  children: [
                    for (var star = 5; star >= 1; star--)
                      _DistributionBar(
                        star: star,
                        count: summary.distribution[star] ?? 0,
                        max: maxCount,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.base),
          _RecentReviewsSection(summary: summary, userId: userId),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({
    required this.star,
    required this.count,
    required this.max,
  });

  final int star;
  final int count;
  final int max;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final small = tt.labelSmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 12, child: Text('$star', style: small)),
          const SizedBox(width: DonySpacing.xs),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(DonyRadius.full),
              child: LinearProgressIndicator(
                value: max == 0 ? 0 : count / max,
                minHeight: 6,
                backgroundColor: cs.surfaceContainerHighest,
                color: cs.primary,
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.xs),
          SizedBox(
            width: 28,
            child: Text('$count', textAlign: TextAlign.end, style: small),
          ),
        ],
      ),
    );
  }
}

// ─── Onglet Infos / Magasins ──────────────────────────────────────────────────

class _InfoTab extends StatelessWidget {
  const _InfoTab({required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (profile.stores.isNotEmpty)
          _FlatSection(child: _StoresSection(stores: profile.stores)),
        _FlatSection(child: _VerificationsSection(profile: profile)),
        _FlatSection(child: _GpProSection(profile: profile)),
        if (profile.bio != null && profile.bio!.trim().isNotEmpty)
          _FlatSection(child: _AboutSection(bio: profile.bio!)),
        if (profile.languages.isNotEmpty)
          _FlatSection(
            child: _TravelerInfoSection(languages: profile.languages),
          ),
        if (profile.contactMode != null || profile.responseDelayHours != null)
          _FlatSection(child: _ContactInfoSection(profile: profile)),
      ],
    );
  }
}

// ─── Barre du bas : Écrire, Envoyer un colis, Choisir un trajet ──────────────

class _GpProActionBar extends StatelessWidget {
  const _GpProActionBar({required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final showcase = context.watch<GpProShowcaseCubit>().state;
    final choosing =
        showcase.tab == GpProShowcaseTab.prices && showcase.selectedCount > 0;

    final Widget row;
    if (choosing) {
      final currency = showcase.grid?.currency;
      row = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatPriceIn(showcase.total, currency),
                key: const Key('gp-selection-total'),
                style: tt.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text(
                  l.gpShowcaseSelection(showcase.selectedCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('gp-choose-trip'),
            label: l.gpShowcaseChooseTrip,
            onPressed: () => _sendParcel(context),
          ),
        ],
      );
    } else {
      row = Row(
        children: [
          _MessageButton(profile: profile),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: DonyButton(
              key: const Key('gp-send-parcel'),
              label: l.gpShowcaseSendParcel,
              iconAsset: 'send',
              onPressed: () => _sendParcel(context),
            ),
          ),
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          top: BorderSide(color: cs.outline.withValues(alpha: 0.6)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.base,
            DonySpacing.md,
            DonySpacing.base,
            DonySpacing.md,
          ),
          child: row,
        ),
      ),
    );
  }

  Future<void> _sendParcel(BuildContext context) async {
    final showcase = context.read<GpProShowcaseCubit>();
    final quantities = showcase.state.quantities;
    final listings = _openListingsCubitOrNull(context);
    showcase.trackAction(
      quantities.isEmpty
          ? GpProShowcaseAction.sendParcel
          : GpProShowcaseAction.chooseTrip,
      tripCount: listings == null ? 0 : _openTrips(listings.state).length,
    );
    final trip = await _pickTrip(context, profile: profile, chosen: quantities);
    if (trip == null || !context.mounted) return;
    if (await _leadsToExistingRequest(context, trip)) return;
    if (!context.mounted) return;
    final prefill = GridPrefill.of(trip, quantities);
    if (!prefill.allAccepted) {
      DonySnackbar.show(
        context,
        message: context.l10n.gpShowcaseItemsMissing(
          prefill.missing.join(', '),
        ),
        type: DonySnackbarType.warning,
      );
    }
    await CreateBidBottomSheet.show(
      context,
      announcement: trip,
      initialGridQuantities: prefill.quantities,
    );
    // Demande envoyée ou abandonnée : le choix d'articles est consommé.
    if (!showcase.isClosed) showcase.clearSelection();
  }
}

/// Session réelle exigée, et demande déjà en cours sur ce départ : comme la
/// feuille d'un trajet, on renvoie vers la connexion ou vers ce colis plutôt
/// que vers un formulaire (refus 409 `already-bid`) ou une seconde question.
/// Vrai quand la suite a été prise en charge ici.
Future<bool> _leadsToExistingRequest(
  BuildContext context,
  AnnouncementModel trip,
) async {
  if (getIt.isRegistered<FirebaseSessionProbe>() &&
      !getIt<FirebaseSessionProbe>().hasRealSession) {
    await AuthRequiredSheet.show(context, reason: AuthRequiredReason.offer);
    return true;
  }
  final existing = await findExistingTripRequest(trip.id);
  if (existing == null || !context.mounted) return existing != null;
  openExistingTripRequest(context, existing);
  return true;
}

/// Trajet sur lequel agir : le seul ouvert, ou celui choisi dans la feuille
/// « Quel départ ? ». Sans trajet ouvert, propose de s'abonner et rend `null`.
Future<AnnouncementModel?> _pickTrip(
  BuildContext context, {
  required ProfilePublicModel profile,
  Map<String, int> chosen = const {},
  bool forQuestion = false,
}) async {
  final listings = _openListingsCubitOrNull(context);
  final state = listings?.state;
  // Départs pas encore lus : ne rien affirmer, l'onglet montre le chargement.
  if (state is OpenListingsInitial || state is OpenListingsLoading) {
    return null;
  }
  // Lecture en échec : on le dit et on relit, sans prétendre qu'il n'y a
  // aucun départ.
  if (state is OpenListingsFailed) {
    DonySnackbar.show(
      context,
      message: context.l10n.gpShowcaseTripsLoadError,
      type: DonySnackbarType.warning,
    );
    unawaited(listings!.load(profile.userId));
    return null;
  }
  final trips = state == null ? const <AnnouncementModel>[] : _openTrips(state);
  if (trips.isEmpty) {
    await _showNoTripSheet(context, profile: profile);
    return null;
  }
  if (trips.length == 1) return trips.single;
  final l = context.l10n;
  return DonyBottomSheet.show<AnnouncementModel>(
    context,
    analyticsName: 'gp-showcase/pick-trip',
    title: forQuestion
        ? l.gpShowcasePickTripAskTitle
        : l.gpShowcasePickTripTitle,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final trip in trips)
          _TripChoiceRow(trip: trip, chosen: forQuestion ? const {} : chosen),
      ],
    ),
  );
}

Future<void> _showNoTripSheet(
  BuildContext context, {
  required ProfilePublicModel profile,
}) {
  final l = context.l10n;
  TravelerSubscribeBloc? subscribe;
  try {
    subscribe = context.read<TravelerSubscribeBloc>();
  } catch (_) {
    subscribe = null;
  }
  final subscribed = subscribe?.state.subscribed ?? false;
  return DonyBottomSheet.show<void>(
    context,
    analyticsName: 'gp-showcase/no-trip',
    title: l.gpShowcaseNoTripTitle,
    stickyBottom: subscribe == null || subscribed
        ? null
        : Builder(
            builder: (sheetContext) => DonyButton(
              key: const Key('gp-no-trip-follow'),
              label: l.followFollowButton,
              iconAsset: 'bell',
              onPressed: () {
                subscribe!.add(const SubscribePressed());
                Navigator.of(sheetContext).pop();
              },
            ),
          ),
    child: Text(
      subscribed
          ? l.gpShowcaseFollowing
          : l.gpShowcaseNoTripMessage(profile.displayName),
    ),
  );
}

class _TripChoiceRow extends StatelessWidget {
  const _TripChoiceRow({required this.trip, required this.chosen});

  final AnnouncementModel trip;
  final Map<String, int> chosen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final day = DateFormat('EEE', l.localeName).format(trip.departureDate);
    final month = DateFormat('MMM', l.localeName).format(trip.departureDate);
    String? fit;
    Color? fitColor;
    if (chosen.isNotEmpty) {
      final ok = GridPrefill.of(trip, chosen).allAccepted;
      fit = ok ? l.gpShowcaseTripItemsFit : l.gpShowcaseTripKgOnly;
      fitColor = ok ? cs.success : cs.error;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
      child: Material(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        child: InkWell(
          key: Key('gp-trip-choice-${trip.id}'),
          borderRadius: BorderRadius.circular(DonyRadius.card),
          onTap: () => Navigator.of(context).pop(trip),
          child: Padding(
            padding: const EdgeInsets.all(DonySpacing.md),
            child: Row(
              children: [
                Container(
                  width: 60,
                  padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
                  decoration: BoxDecoration(
                    color: cs.inverseSurface,
                    borderRadius: BorderRadius.circular(DonyRadius.md),
                  ),
                  child: Column(
                    children: [
                      Text(
                        day,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onInverseSurface,
                        ),
                      ),
                      Text(
                        '${trip.departureDate.day}',
                        style: tt.headlineSmall?.copyWith(
                          color: cs.onInverseSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        month,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onInverseSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RouteLine(
                        from: trip.departureCity,
                        to: trip.arrivalCity,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l.gpShowcaseTripKgFree(
                          formatWeightValue(l.localeName, trip.availableKg),
                        ),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      if (fit != null)
                        Text(
                          fit,
                          style: tt.bodySmall?.copyWith(
                            color: fitColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                DonyIcon('chevron-right', color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Écrire » : question sur un trajet ouvert du GP Pro, ou au GP Pro
/// lui-même quand il n'a aucun départ ouvert (lot C).
class _MessageButton extends StatelessWidget {
  const _MessageButton({required this.profile});

  final ProfilePublicModel profile;

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<AskQuestionCubit>()) {
      return const SizedBox.shrink();
    }
    return BlocProvider<AskQuestionCubit>(
      create: (_) => getIt<AskQuestionCubit>(),
      child: BlocConsumer<AskQuestionCubit, AskQuestionState>(
        listener: (context, state) {
          if (state is AskQuestionNoTripFallback) {
            unawaited(_showNoTripSheet(context, profile: profile));
            return;
          }
          AskQuestionTile.handleOutcome(
            context,
            state,
            onOpenChat: (conversation) => context.push(
              '/conversations/${conversation.id}',
              extra: conversation,
            ),
            onFollowUp: (run) => run(context),
          );
        },
        builder: (context, state) {
          final cs = Theme.of(context).colorScheme;
          return Semantics(
            button: true,
            label: context.l10n.gpShowcaseMessage,
            excludeSemantics: true,
            child: Material(
              color: cs.primaryContainer,
              shape: const CircleBorder(),
              child: InkWell(
                key: const Key('gp-message'),
                customBorder: const CircleBorder(),
                onTap: state.loading ? null : () => _ask(context),
                child: SizedBox.square(
                  dimension: 52,
                  child: Center(
                    child: state.loading
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : DonyIcon(
                            'message-circle',
                            color: cs.onPrimaryContainer,
                          ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _ask(BuildContext context) async {
    final cubit = context.read<AskQuestionCubit>();
    final listings = _openListingsCubitOrNull(context);
    _showcaseCubitOrNull(context)?.trackAction(
      GpProShowcaseAction.message,
      tripCount: listings == null ? 0 : _openTrips(listings.state).length,
    );
    String? kycStatus;
    try {
      kycStatus = context.read<AuthBloc>().state.currentUser?.kycStatus;
    } catch (_) {
      kycStatus = null;
    }
    // Aucun départ ouvert : la question va au GP Pro lui-même, hors trajet.
    // Questions déjà constatées absentes du back : feuille « pas de départ ».
    final listingsState = listings?.state;
    final noOpenTrip =
        listingsState == null ||
        (listingsState is! OpenListingsInitial &&
            listingsState is! OpenListingsLoading &&
            listingsState is! OpenListingsFailed &&
            _openTrips(listingsState).isEmpty);
    if (noOpenTrip) {
      if (cubit.state is AskQuestionIdle) {
        await cubit.askTraveler(profile.userId, knownKycStatus: kycStatus);
      } else if (!cubit.state.loading) {
        await _showNoTripSheet(context, profile: profile);
      }
      return;
    }
    final trip = await _pickTrip(context, profile: profile, forQuestion: true);
    if (trip == null || !context.mounted) return;
    // Un colis en cours sur ce départ : sa conversation de réservation existe,
    // une question ouvrirait un second fil plafonné (AskQuestionTile).
    final existing = await findExistingTripRequest(trip.id);
    if (!context.mounted) return;
    if (existing != null) {
      openExistingTripRequest(context, existing);
      return;
    }
    await cubit.ask(trip.id, knownKycStatus: kycStatus);
  }
}

/// « Départ ✈ Arrivée » sur une ligne, l'avion à la couleur du texte.
class _RouteLine extends StatelessWidget {
  const _RouteLine({required this.from, required this.to, this.style});

  final String from;
  final String to;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final size = (style?.fontSize ?? 16) * 0.8;
    return Row(
      children: [
        Flexible(
          child: Text(
            from,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.sm),
          child: DonyIcon('plane', size: size, color: style?.color),
        ),
        Flexible(
          child: Text(
            to,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}
