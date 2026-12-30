import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/bloc/home_route_cubit.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/presentation/widgets/home_route_row.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/utils/city_flags.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Section « route » de l'accueil : la route de la personne, puis ses départs
/// (mode trajets) ou les colis demandés (mode colis), ou une carte pour créer
/// une alerte et publier quand il n'y en a aucun.
///
/// Sans logique : tout vient de [state], chaque geste part dans un rappel.
class HomeRouteSection extends StatelessWidget {
  const HomeRouteSection({
    super.key,
    required this.state,
    required this.onChange,
    required this.onTripTap,
    required this.onParcelTap,
    required this.onExpand,
    required this.onSeeAll,
    required this.onCreateAlert,
    required this.onPublish,
  });

  final HomeRouteState state;
  final VoidCallback onChange;
  final ValueChanged<AnnouncementModel> onTripTap;
  final ValueChanged<PackageRequestSearchItem> onParcelTap;
  final VoidCallback onExpand;
  final VoidCallback onSeeAll;
  final VoidCallback onCreateAlert;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    final route = state.route;
    if (state.status == HomeRouteStatus.hidden || route == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RouteTitle(state: state, route: route, onChange: onChange),
        const SizedBox(height: DonySpacing.md),
        ..._content(context, route),
      ],
    );
  }

  List<Widget> _content(BuildContext context, HomeRoute route) {
    if (state.status == HomeRouteStatus.loading) {
      return [
        DonyShimmer(
          child: _RowsCard(
            minTextWidth: state.mode.isTrips
                ? kHomeRouteTripMinText
                : kHomeRouteParcelMinText,
            priceWidths: (context) => [
              HomeRouteRowSkeleton.priceWidthOf(context),
            ],
            rows: (priceBelow) => List.filled(
              kHomeRouteCollapsed,
              HomeRouteRowSkeleton(priceBelow: priceBelow),
            ),
          ),
        ),
      ];
    }
    final isTrips = state.mode.isTrips;
    if (isTrips ? state.trips.isEmpty : state.parcels.isEmpty) {
      return [
        _EmptyCard(
          isTrips: isTrips,
          alertActive: state.alertActive,
          onCreateAlert: onCreateAlert,
          onPublish: onPublish,
        ),
        if (isTrips && state.alternatives.isNotEmpty) ...[
          _AlternativesTitle(city: route.arrivalCity),
          _tripsCard(state.alternatives, showRoute: true),
        ],
      ];
    }
    return [
      isTrips
          ? _tripsCard(
              state.expanded
                  ? state.trips
                  : state.trips.take(kHomeRouteCollapsed),
            )
          : _parcelsCard(state.parcels.take(kHomeRouteCollapsed)),
      ?_moreButton(context.l10n),
    ];
  }

  Widget _tripsCard(
    Iterable<AnnouncementModel> trips, {
    bool showRoute = false,
  }) => _RowsCard(
    minTextWidth: kHomeRouteTripMinText,
    priceWidths: (context) => [
      for (final trip in trips)
        HomeRoutePrice.trip(context.l10n, trip).widthIn(context),
    ],
    rows: (priceBelow) => [
      for (final trip in trips)
        HomeRouteTripRow(
          trip: trip,
          showRoute: showRoute,
          priceBelow: priceBelow,
          onTap: () => onTripTap(trip),
        ),
    ],
  );

  Widget _parcelsCard(Iterable<PackageRequestSearchItem> parcels) => _RowsCard(
    minTextWidth: kHomeRouteParcelMinText,
    priceWidths: (context) => [
      for (final parcel in parcels)
        HomeRoutePrice.parcel(context.l10n, parcel).widthIn(context),
    ],
    rows: (priceBelow) => [
      for (final parcel in parcels)
        HomeRouteParcelRow(
          parcel: parcel,
          priceBelow: priceBelow,
          onTap: () => onParcelTap(parcel),
        ),
    ],
  );

  /// Déplie les départs chargés, puis ouvre la liste complète s'il en reste au
  /// serveur. Les colis ne se déplient pas.
  Widget? _moreButton(AppLocalizations l) {
    final (String, VoidCallback)? action;
    if (state.mode.isParcels) {
      action = state.total > kHomeRouteCollapsed
          ? (l.homeHubSeeParcels(state.total), onSeeAll)
          : null;
    } else if (!state.expanded && state.trips.length > kHomeRouteCollapsed) {
      action = (l.homeRouteSeeDepartures(state.total), onExpand);
    } else {
      action = state.total > state.trips.length
          ? (l.homeHubSeeAllResults, onSeeAll)
          : null;
    }
    if (action == null) return null;
    final (label, onPressed) = action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.md,
        DonySpacing.base,
        0,
      ),
      child: DonyButton(
        key: const Key('home-route-more'),
        label: label,
        variant: DonyButtonVariant.secondary,
        onPressed: onPressed,
      ),
    );
  }
}

/// « 🇫🇷 Paris → Abidjan 🇨🇮 », le nombre de résultats et l'origine de la route,
/// puis « Changer ».
class _RouteTitle extends StatelessWidget {
  const _RouteTitle({
    required this.state,
    required this.route,
    required this.onChange,
  });

  final HomeRouteState state;
  final HomeRoute route;
  final VoidCallback onChange;

  String _subtitle(AppLocalizations l) {
    final date = route.departureDate;
    final source = switch (route.source) {
      HomeRouteSource.recent => l.homeRouteSourceRecent,
      HomeRouteSource.request => l.homeRouteSourceRequest,
      HomeRouteSource.alert => l.homeRouteSourceAlert,
      HomeRouteSource.trip =>
        date == null
            ? null
            : l.homeRouteSourceTrip(
                DateFormat.MMMEd(l.localeName).format(date),
              ),
    };
    if (state.status != HomeRouteStatus.ready) {
      return toBeginningOfSentenceCase(source ?? '');
    }
    final count = state.mode.isTrips
        ? l.homeRouteDepartures(state.total)
        : l.homeRouteParcels(state.total);
    return [count, ?source].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final trip = state.trips.firstOrNull;
    final departureFlag = trip?.departureFlag ?? cityFlag(route.departureCity);
    final arrivalFlag = trip?.arrivalFlag ?? cityFlag(route.arrivalCity);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    // Espaces insécables : un titre long se coupe après la
                    // flèche, jamais entre une ville et son drapeau.
                    '${departureFlag == null ? '' : '$departureFlag\u00A0'}'
                    '${route.departureCity}\u00A0→ ${route.arrivalCity}'
                    '${arrivalFlag == null ? '' : '\u00A0$arrivalFlag'}',
                    semanticsLabel: l.tripPosterCaptionCorridor(
                      route.departureCity,
                      route.arrivalCity,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.headlineMedium?.copyWith(
                      color: cs.onSurface,
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(height: DonySpacing.xxs),
                Text(
                  _subtitle(l),
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          TextButton(
            key: const Key('home-route-change'),
            onPressed: onChange,
            style: TextButton.styleFrom(
              minimumSize: const Size.square(kDonyMinTapTarget),
            ),
            child: Text(l.homeRouteChange, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
  }
}

/// Lignes réunies dans une seule carte, séparées par un filet. La place du prix
/// est décidée ici, une fois pour toutes les lignes.
class _RowsCard extends StatelessWidget {
  const _RowsCard({
    required this.minTextWidth,
    required this.priceWidths,
    required this.rows,
  });

  /// Place gardée au texte, voir [homeRoutePriceBelow].
  final double minTextWidth;

  /// Largeur du prix de chaque ligne.
  final List<double> Function(BuildContext context) priceWidths;
  final List<Widget> Function(bool priceBelow) rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
      child: DonyCard(
        padding: EdgeInsets.zero,
        // Le retour au toucher suit l'arrondi de la carte.
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(DonyRadius.card),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final priceBelow = homeRoutePriceBelow(
                context,
                rowWidth: constraints.maxWidth,
                minTextWidth: minTextWidth,
                priceWidths: priceWidths(context),
              );
              return Column(
                children: [
                  for (final (i, row) in rows(priceBelow).indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    row,
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Aucun départ ou aucun colis : créer une alerte (ou l'alerte déjà active) et
/// publier.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.isTrips,
    required this.alertActive,
    required this.onCreateAlert,
    required this.onPublish,
  });

  final bool isTrips;
  final bool alertActive;
  final VoidCallback onCreateAlert;
  final VoidCallback onPublish;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (title, body) = switch ((alertActive, isTrips)) {
      (true, true) => (l.corridorAlertBannerActiveTitle, l.homeRouteAlertBody),
      (true, false) => (
        l.corridorAlertBannerActiveTitle,
        l.homeRouteAlertBodyParcels,
      ),
      (false, true) => (l.homeEmptyTravelersRoute, l.homeRouteEmptyBody),
      (false, false) => (l.homeEmptyParcelsSoon, l.homeEmptyParcelsSoonHint),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
      child: DonyCard(
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: alertActive ? cs.successLight : cs.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: DonyIcon(
                    alertActive ? 'check' : 'bell',
                    size: 22,
                    color: alertActive ? cs.success : cs.primary,
                  ),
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
                      const SizedBox(height: DonySpacing.xxs),
                      Text(
                        body,
                        style: tt.titleSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: DonySpacing.base),
            if (!alertActive) ...[
              DonyButton(
                key: const Key('home-route-create-alert'),
                label: l.corridorAlertCreateAction,
                flat: true,
                onPressed: onCreateAlert,
              ),
              const SizedBox(height: DonySpacing.sm),
            ],
            DonyButton(
              key: const Key('home-route-publish'),
              label: isTrips
                  ? l.homeEmptyPublishRequest
                  : l.homeEmptyPublishTrip,
              variant: DonyButtonVariant.secondary,
              onPressed: onPublish,
            ),
            const SizedBox(height: DonySpacing.sm),
            Text(
              isTrips
                  ? l.homeEmptyPublishRequestHint
                  : l.homeEmptyPublishTripHint,
              textAlign: TextAlign.center,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlternativesTitle extends StatelessWidget {
  const _AlternativesTitle({required this.city});

  final String city;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.md,
      ),
      child: Semantics(
        container: true,
        header: true,
        child: Text(
          context.l10n.homeRouteAlsoTo(city),
          style: tt.headlineMedium?.copyWith(color: cs.onSurface),
        ),
      ),
    );
  }
}
