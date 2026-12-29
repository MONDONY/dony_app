import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/home/bloc/home_hub_cubit.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/home_screen.dart';
import 'package:dony/features/home/presentation/widgets/equal_height_row.dart';
import 'package:dony/features/home/presentation/widgets/home_corridor_bar.dart';
import 'package:dony/features/home/presentation/widgets/home_favorites_button.dart';
import 'package:dony/features/home/presentation/widgets/home_hub_services.dart';
import 'package:dony/features/home/presentation/widgets/home_notification_bell.dart';
import 'package:dony/features/home/presentation/widgets/home_publish_button.dart';
import 'package:dony/features/home/presentation/widgets/search_mode_selector.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_event.dart';
import 'package:dony/features/matching/bloc/traveler_bids_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/trip_domain_labels.dart';
import 'package:dony/features/matching/presentation/widgets/activites_flights_section.dart';
import 'package:dony/features/matching/presentation/widgets/series_departures.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_announcement_bottom_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/messaging/presentation/widgets/negotiations_shortcut_tile.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_search_bloc.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_list_card.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_preview_bottom_sheet.dart';
import 'package:dony/features/settings/presentation/widgets/flights_visible_builder.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Recherche complète ouverte depuis le nouvel accueil (liste et carte de
/// l'accueil actuel), sous l'onglet Accueil : la barre du bas reste visible.
const kHomeHubSearchRoute = '/home/recherche';

/// Route de la recherche complète dans le mode donné.
String homeHubSearchLocation(SearchMode mode) =>
    mode.isParcels ? '$kHomeHubSearchRoute?mode=parcels' : kHomeHubSearchRoute;

/// Nombre de cartes du carrousel de résultats.
const kHomeHubCarouselSize = 5;

/// Nouvel accueil, montré au groupe `test` du test A/B de l'accueil
/// (`HomeExperienceCubit`). Le groupe `control` garde [HomeScreen].
///
/// De haut en bas : l'en-tête actuel (favoris, recherche, « + », cloche), le
/// sélecteur « J'envoie / Je voyage », « En ce moment » seulement s'il y a
/// une action à faire, « Nos services » sur une ligne qui défile, les
/// voyageurs disponibles ou les colis à transporter, les offres et les
/// billets d'avion.
class HomeHubScreen extends StatelessWidget {
  const HomeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<HomeHubCubit>(
          create: (_) => HomeHubCubit(getIt<AnalyticsService>()),
        ),
        BlocProvider<PackageRequestSearchBloc>(
          create: (_) => getIt<PackageRequestSearchBloc>(),
        ),
      ],
      child: const _HomeHubView(),
    );
  }
}

class _HomeHubView extends StatefulWidget {
  const _HomeHubView();

  @override
  State<_HomeHubView> createState() => _HomeHubViewState();
}

class _HomeHubViewState extends State<_HomeHubView> {
  bool get _signedIn => getIt<FirebaseSessionProbe>().hasRealSession;

  @override
  void initState() {
    super.initState();
    _loadResults(SearchMode.trips);
    if (_signedIn) {
      getIt<TravelerBidsBloc>().add(const TravelerBidsRequested(force: true));
      getIt<NegotiationListBloc>().add(const NegotiationListFetchRequested());
      getIt<BidNegotiationListBloc>().add(
        const BidNegotiationListFetchRequested(),
      );
    }
  }

  /// Premiers résultats du mode, sans filtre : les mêmes que la recherche
  /// complète à son ouverture.
  void _loadResults(SearchMode mode) {
    if (mode.isTrips) {
      context.read<AnnouncementBloc>().add(AnnouncementSearchRequested());
    } else {
      context.read<PackageRequestSearchBloc>().add(
        const SearchFiltersChanged(),
      );
    }
  }

  void _onModeChanged(SearchMode mode) {
    context.read<HomeHubCubit>().setMode(mode);
    _loadResults(mode);
  }

  /// « Voir tout » : la liste complète du mode, sans filtre.
  void _openSearch(SearchMode mode) {
    unawaited(context.push<Object?>(homeHubSearchLocation(mode)));
  }

  /// Barre de recherche : l'écran de recherche s'ouvre tout de suite ; la
  /// recherche validée ouvre la liste déjà filtrée. Fermé sans rechercher,
  /// on reste sur l'accueil.
  Future<void> _openComposer(SearchMode mode) async {
    final hub = context.read<HomeHubCubit>();
    final result = await context.push<HomeSearchFilters>(
      '/recherche/composer',
      extra: {
        'mode': mode,
        'filters': const HomeSearchFilters(),
        'hubStyle': true,
      },
    );
    if (result == null || !mounted) return;
    hub.searchSubmitted(filterCount: result.activeCount);
    unawaited(
      context.push<Object?>(homeHubSearchLocation(mode), extra: result),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.select((HomeHubCubit c) => c.state.mode);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FlightsVisibleBuilder(
          builder: (context, flights) => ListView(
            key: const Key('home-hub-list'),
            // La marge basse compte déjà la barre d'onglets (extendBody).
            padding: EdgeInsets.only(
              top: DonySpacing.base,
              bottom: MediaQuery.paddingOf(context).bottom + DonySpacing.base,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                ),
                child: _HubTopRow(onSearch: () => _openComposer(mode)),
              ),
              const SizedBox(height: DonySpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.base,
                ),
                child: SearchModeSelector(
                  key: const Key('home-hub-mode-selector'),
                  mode: mode,
                  onChanged: _onModeChanged,
                ),
              ),
              if (_signedIn) const _HubActionsSection(),
              // La tuile Shopping s'ouvre ou redevient « Bientôt » dès que
              // l'interrupteur du back ou le drapeau PostHog du compte
              // change, sans redémarrage.
              ListenableBuilder(
                listenable: shoppingVisibilityListenable,
                builder: (context, _) => _HubServicesSection(
                  mode: mode,
                  flights: flights,
                  shopping: shoppingVisible(),
                ),
              ),
              _HubResultsSection(mode: mode, onSeeAll: _openSearch),
              const _HubOffersSection(),
              const SizedBox(height: DonySpacing.xl),
              const ActivitesFlightsSection(),
              const SizedBox(height: DonySpacing.base),
              const Center(child: DonyFeedbackButton()),
            ],
          ),
        ),
      ),
    );
  }
}

// ── En-tête ───────────────────────────────────────────────────────────────────

/// En-tête de l'accueil actuel, inchangé : favoris, barre de recherche, « + »
/// et cloche. La barre ouvre la recherche complète.
class _HubTopRow extends StatelessWidget {
  const _HubTopRow({required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < kHomeTopRowCompactWidth;
        final size = compact ? 44.0 : 48.0;
        final gap = compact ? DonySpacing.xs : DonySpacing.sm;
        return Row(
          children: [
            HomeFavoritesButton(size: size),
            SizedBox(width: gap),
            Expanded(
              child: HomeCorridorBar(
                key: const Key('home-hub-search'),
                label: homeCorridorLabel(
                  context.l10n,
                  const HomeSearchFilters(),
                ),
                activeFilterCount: 0,
                onTap: onSearch,
                compact: compact,
                showSearchIcon: width >= kHomeTopRowTinyWidth,
              ),
            ),
            SizedBox(width: gap),
            HomePublishButton(size: size),
            SizedBox(width: gap),
            HomeNotificationBell(size: size),
          ],
        );
      },
    );
  }
}

// ── Titre de section ──────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.action,
    this.onAction,
    this.top = DonySpacing.xl,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  /// Marge au-dessus du titre : plus courte pour les sections collées au
  /// sélecteur « J'envoie / Je voyage ».
  final double top;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        DonySpacing.lg,
        top,
        DonySpacing.sm,
        DonySpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: tt.headlineMedium?.copyWith(color: cs.onSurface),
            ),
          ),
          if (action != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!, maxLines: 1, softWrap: false),
            ),
        ],
      ),
    );
  }
}

// ── En ce moment ──────────────────────────────────────────────────────────────

/// Actions qui attendent la personne : demandes reçues à traiter et
/// discussions de prix où c'est à elle de répondre. Absent sans action :
/// le suivi de ce qui est simplement en cours reste dans Activités.
class _HubActionsSection extends StatelessWidget {
  const _HubActionsSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TravelerBidsBloc, TravelerBidsState>(
      bloc: getIt<TravelerBidsBloc>(),
      builder: (context, bidsState) =>
          BlocBuilder<NegotiationListBloc, NegotiationListState>(
            bloc: getIt<NegotiationListBloc>(),
            builder: (context, requestsState) =>
                BlocBuilder<BidNegotiationListBloc, BidNegotiationListState>(
                  bloc: getIt<BidNegotiationListBloc>(),
                  builder: (context, tripsState) {
                    final requests = bidsState is TravelerBidsLoaded
                        ? bidsState.pendingCount
                        : 0;
                    final negotiations = negotiationsShortcutCounts(
                      requestsState,
                      tripsState,
                    ).awaitingMe;
                    if (requests + negotiations == 0) {
                      return const SizedBox.shrink();
                    }
                    context.read<HomeHubCubit>().actionsShown(
                      requests: requests,
                      negotiations: negotiations,
                    );
                    return _ActionsCard(
                      requests: requests,
                      negotiations: negotiations,
                    );
                  },
                ),
          ),
    );
  }
}

class _ActionsCard extends StatelessWidget {
  const _ActionsCard({required this.requests, required this.negotiations});

  final int requests;
  final int negotiations;

  void _open(BuildContext context, String action, int count, String route) {
    context.read<HomeHubCubit>().actionTapped(action, count);
    unawaited(context.push<Object?>(route));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rows = <Widget>[
      if (requests > 0)
        _ActionRow(
          key: const Key('home-hub-action-requests'),
          icon: 'bell',
          tint: cs.primary,
          background: cs.primaryContainer,
          title: l.homeHubActionRequestsTitle(requests),
          subtitle: l.homeHubActionRequestsSubtitle,
          cta: l.homeHubActionRequestsCta,
          onTap: () => _open(context, 'requests', requests, '/demandes'),
        ),
      if (negotiations > 0)
        _ActionRow(
          key: const Key('home-hub-action-negotiations'),
          icon: 'handshake',
          tint: cs.secondary,
          background: cs.secondaryContainer,
          title: l.homeHubActionNegotiationsTitle(negotiations),
          subtitle: l.homeHubActionNegotiationsSubtitle,
          cta: l.homeHubActionNegotiationsCta,
          onTap: () =>
              _open(context, 'negotiations', negotiations, '/negotiations'),
        ),
    ];
    return Column(
      key: const Key('home-hub-actions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: l.homeHubCurrentTitle, top: DonySpacing.base),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
          child: DonyCard(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.base,
              DonySpacing.md,
              DonySpacing.base,
              DonySpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DonySpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: cs.secondary,
                    borderRadius: BorderRadius.circular(DonyRadius.full),
                  ),
                  child: Text(
                    l.homeHubActionsCount(
                      requests > 0 && negotiations > 0 ? 2 : 1,
                    ),
                    style: tt.labelMedium?.copyWith(color: cs.onSecondary),
                  ),
                ),
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: cs.outline),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.icon,
    required this.tint,
    required this.background,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });

  final String icon;
  final Color tint;
  final Color background;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: DonyIcon(icon, size: 20, color: tint),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: tt.titleLarge?.copyWith(color: cs.onSurface),
                ),
                Text(
                  subtitle,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          // Bouton compact : le thème étire les boutons pleine largeur.
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
            ),
            child: Text(cta, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
  }
}

// ── Nos services ──────────────────────────────────────────────────────────────

class _HubServicesSection extends StatelessWidget {
  const _HubServicesSection({
    required this.mode,
    required this.flights,
    required this.shopping,
  });

  final SearchMode mode;
  final bool flights;

  /// Shopping visible pour ce compte (`shoppingVisible`) : place et
  /// ouverture de la tuile Shopping.
  final bool shopping;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final services = hubRowServices(mode, flights: flights, shopping: shopping);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: l.homeHubServicesTitle,
          top: DonySpacing.sm,
          action: l.homeHubSeeAll,
          onAction: () => unawaited(
            showHubAllServices(context, flights: flights, shopping: shopping),
          ),
        ),
        SingleChildScrollView(
          key: const Key('home-hub-services'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in services)
                HubServiceTile(
                  service: s,
                  onTap: () => openHubService(context, s, source: 'row'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Voyageurs disponibles / Colis à transporter ───────────────────────────────

/// Largeur d'une carte du carrousel : la suivante dépasse à droite, pour
/// montrer que la rangée défile.
const double _kCarouselCardWidth = 300;

class _HubResultsSection extends StatelessWidget {
  const _HubResultsSection({required this.mode, required this.onSeeAll});

  final SearchMode mode;
  final ValueChanged<SearchMode> onSeeAll;

  @override
  Widget build(BuildContext context) {
    // Suivi, pas seulement lu : au démarrage, le compte peut arriver après les
    // résultats, et la carte doit alors annoncer « Votre trajet ».
    final me = context.select<AuthBloc, String?>(
      (auth) => auth.state.currentUserId,
    );
    return mode.isTrips
        ? BlocBuilder<AnnouncementBloc, AnnouncementState>(
            builder: (context, state) {
              final loaded = state is AnnouncementSearchLoaded ? state : null;
              return _ResultsBlock(
                mode: mode,
                loading: loaded == null && state is! AnnouncementError,
                total: loaded?.totalElements ?? loaded?.results.length ?? 0,
                cards: [
                  for (final (i, a)
                      in (loaded?.results ?? const [])
                          .take(kHomeHubCarouselSize)
                          .indexed)
                    TravelerCard(
                      announcement: a,
                      index: i,
                      compact: true,
                      hubStyle: true,
                      fillHeight: true,
                      showActions: true,
                      onSeriesMoreTap: () =>
                          unawaited(_openDepartures(context, a)),
                      isOwnAnnouncement: me != null && a.travelerId == me,
                      onTap: () {
                        context.read<HomeHubCubit>().cardOpened(i);
                        _openTrip(context, a);
                      },
                    ),
                ],
                onSeeAll: onSeeAll,
              );
            },
          )
        : BlocBuilder<PackageRequestSearchBloc, PackageRequestSearchState>(
            builder: (context, state) {
              return _ResultsBlock(
                mode: mode,
                loading:
                    state.status == SearchStatus.initial ||
                    (state.status == SearchStatus.loading &&
                        state.results.isEmpty),
                total: state.totalElements ?? state.results.length,
                cards: [
                  for (final (i, pr)
                      in state.results.take(kHomeHubCarouselSize).indexed)
                    PackageRequestListCard(
                      item: pr,
                      index: i,
                      compact: true,
                      isOwnRequest: me != null && pr.sender.id == me,
                      onTap: () {
                        context.read<HomeHubCubit>().cardOpened(i);
                        unawaited(
                          PackageRequestPreviewBottomSheet.show(
                            context,
                            item: pr,
                            isOwnRequest: me != null && pr.sender.id == me,
                          ),
                        );
                      },
                    ),
                ],
                onSeeAll: onSeeAll,
              );
            },
          );
  }

  /// Trajet à plusieurs départs : la feuille des départs d'abord, puis le
  /// départ choisi (celui de la carte, ou un autre, chargé au toucher).
  Future<void> _openDepartures(
    BuildContext context,
    AnnouncementModel a,
  ) async {
    context.read<HomeHubCubit>().seriesDatesOpened(a.otherDates.length);
    final picked = await showSeriesDeparturesSheet(
      context,
      announcement: a,
      travelerName:
          a.traveler?.travelerName(context.l10n) ??
          context.l10n.tripTravelerFallbackName,
    );
    if (picked == null || !context.mounted) return;
    if (picked == a.id) {
      _openTrip(context, a, direct: true);
      return;
    }
    try {
      final detail = await getIt<AnnouncementRepository>()
          .getAnnouncementDetail(picked);
      if (context.mounted) _openTrip(context, detail, direct: true);
    } on Object {
      if (context.mounted) {
        DonySnackbar.show(context, message: context.l10n.seriesDateOpenError);
      }
    }
  }

  void _openTrip(
    BuildContext context,
    AnnouncementModel a, {
    bool direct = false,
  }) {
    if (!direct && a.hasOtherDates) {
      unawaited(_openDepartures(context, a));
      return;
    }
    final me = context.read<AuthBloc>().state.currentUserId;
    if (me != null && a.travelerId == me) {
      unawaited(context.push<Object?>('/announcements/${a.id}/trip', extra: a));
      return;
    }
    unawaited(showTravelerAnnouncementSheet(context, announcement: a));
  }
}

class _ResultsBlock extends StatelessWidget {
  const _ResultsBlock({
    required this.mode,
    required this.loading,
    required this.total,
    required this.cards,
    required this.onSeeAll,
  });

  final SearchMode mode;
  final bool loading;
  final int total;
  final List<Widget> cards;
  final ValueChanged<SearchMode> onSeeAll;

  void _seeAll(BuildContext context, String source) {
    context.read<HomeHubCubit>().resultsSeeAll(count: total, source: source);
    onSeeAll(mode);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      key: const Key('home-hub-results'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: mode.isTrips ? l.homeHubTravelersTitle : l.homeHubParcelsTitle,
          action: cards.isEmpty ? null : l.homeHubSeeAllResults,
          onAction: () => _seeAll(context, 'header'),
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(DonySpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (cards.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.lg,
              vertical: DonySpacing.base,
            ),
            child: Text(
              mode.isTrips ? l.homeHubEmptyTravelers : l.homeHubEmptyParcels,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          )
        else ...[
          // Hauteur commune : la carte la plus haute donne la hauteur de la
          // rangée, les autres s'étirent jusqu'à elle.
          NotificationListener<ScrollUpdateNotification>(
            onNotification: (n) {
              // `dragDetails` : le doigt de la personne, pas un défilement
              // lancé par le code. `outOfRange` : le rebond iOS en butée ne
              // fait défiler aucune carte.
              if (n.depth == 0 &&
                  n.metrics.axis == Axis.horizontal &&
                  n.dragDetails != null &&
                  !n.metrics.outOfRange) {
                context.read<HomeHubCubit>().carouselSwiped();
              }
              return false;
            },
            child: SingleChildScrollView(
              key: const Key('home-hub-carousel'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
              child: EqualHeightRow(
                itemWidth: _kCarouselCardWidth,
                gap: DonySpacing.md,
                children: cards,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DonySpacing.base,
              DonySpacing.md,
              DonySpacing.base,
              0,
            ),
            child: DonyButton(
              key: const Key('home-hub-see-all'),
              label: mode.isTrips
                  ? l.homeHubSeeTravelers(total)
                  : l.homeHubSeeParcels(total),
              variant: DonyButtonVariant.secondary,
              onPressed: () => _seeAll(context, 'button'),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Nos offres ────────────────────────────────────────────────────────────────

class _HubOffersSection extends StatelessWidget {
  const _HubOffersSection();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: l.homeHubOffersTitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
          child: Material(
            color: cs.primary,
            borderRadius: BorderRadius.circular(DonyRadius.card),
            child: InkWell(
              key: const Key('home-hub-offer-referral'),
              borderRadius: BorderRadius.circular(DonyRadius.card),
              onTap: () {
                context.read<HomeHubCubit>().offerTapped('referral');
                unawaited(context.push<Object?>('/profile/referral'));
              },
              child: Padding(
                padding: const EdgeInsets.all(DonySpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DonyIcon('gift', size: 16, color: cs.onPrimary),
                        const SizedBox(width: DonySpacing.xs),
                        Text(
                          l.homeHubReferralBadge,
                          style: tt.labelLarge?.copyWith(color: cs.onPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: DonySpacing.sm),
                    Text(
                      l.homeHubReferralTitle,
                      style: tt.headlineLarge?.copyWith(color: cs.onPrimary),
                    ),
                    const SizedBox(height: DonySpacing.xs),
                    Text(
                      l.homeHubReferralBody,
                      style: tt.bodyMedium?.copyWith(color: cs.onPrimary),
                    ),
                    const SizedBox(height: DonySpacing.md),
                    Text(
                      l.homeHubReferralCta,
                      style: tt.labelLarge?.copyWith(
                        color: cs.onPrimary,
                        decoration: TextDecoration.underline,
                        decorationColor: cs.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
