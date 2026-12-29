import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Choix fait dans la feuille « Vos trajets ».
sealed class HomeRoutePick {
  const HomeRoutePick();
}

/// Une autre route connue.
class HomeRoutePicked extends HomeRoutePick {
  const HomeRoutePicked(this.route);

  final HomeRoute route;
}

/// « Autre trajet » : une route à saisir.
class HomeRouteOther extends HomeRoutePick {
  const HomeRouteOther();
}

/// Feuille « Vos trajets » : la route affichée, les autres routes connues et
/// « Autre trajet ». `null` : feuille fermée ou route déjà affichée touchée.
///
/// La route affichée et « Autre trajet » servent sans attendre [routes] ; une
/// lecture en échec les laisse seuls, sans message.
Future<HomeRoutePick?> showHomeRouteSheet(
  BuildContext context, {
  required Future<List<HomeRoute>> routes,
  required HomeRoute current,
}) {
  // Branché avant l'ouverture : un échec immédiat ne doit pas rester sans
  // écouteur.
  final known = routes.then(
    (list) => list,
    onError: (Object _) => <HomeRoute>[],
  );
  final l = context.l10n;
  return DonyBottomSheet.show<HomeRoutePick>(
    context,
    analyticsName: 'home/route',
    title: l.homeRouteSheetTitle,
    subtitle: l.homeRouteSheetSubtitle,
    child: _RouteChoices(routes: known, current: current),
  );
}

class _RouteChoices extends StatelessWidget {
  const _RouteChoices({required this.routes, required this.current});

  final Future<List<HomeRoute>> routes;
  final HomeRoute current;

  /// La route affichée d'abord, pour qu'elle ne bouge pas à l'arrivée des
  /// autres, puis les autres sans doublon.
  List<HomeRoute> _choices(List<HomeRoute> known) {
    final choices = [current];
    for (final route in known) {
      if (!choices.any(
        (c) => c.sameCorridor(route.departureCity, route.arrivalCity),
      )) {
        choices.add(route);
      }
    }
    return choices;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<HomeRoute>>(
      future: routes,
      builder: (context, snapshot) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, route) in _choices(snapshot.data ?? const []).indexed)
            _RouteChoice(
              key: Key(
                'home-route-pick-'
                '${route.departureCity}-${route.arrivalCity}',
              ),
              route: route,
              selected: i == 0,
              onTap: () => context.pop<HomeRoutePick>(
                i == 0 ? null : HomeRoutePicked(route),
              ),
            ),
          const Divider(height: DonySpacing.base),
          const _OtherRoute(key: Key('home-route-other')),
        ],
      ),
    );
  }
}

/// « Paris → Abidjan », son origine dessous et le rond de choix.
class _RouteChoice extends StatelessWidget {
  const _RouteChoice({
    super.key,
    required this.route,
    required this.selected,
    required this.onTap,
  });

  final HomeRoute route;
  final bool selected;
  final VoidCallback onTap;

  String? _origin(AppLocalizations l) {
    final date = route.departureDate;
    return switch (route.source) {
      HomeRouteSource.recent => l.homeRouteOriginRecent,
      HomeRouteSource.request => l.homeRouteOriginRequest,
      HomeRouteSource.alert => l.homeRouteOriginAlert,
      HomeRouteSource.trip =>
        date == null
            ? null
            : toBeginningOfSentenceCase(
                l.homeRouteSourceTrip(
                  DateFormat.MMMEd(l.localeName).format(date),
                ),
              ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final origin = _origin(l);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DonyRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DonySpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${route.departureCity}\u00A0→ ${route.arrivalCity}',
                          semanticsLabel: l.tripPosterCaptionCorridor(
                            route.departureCity,
                            route.arrivalCity,
                          ),
                          style: tt.titleMedium?.copyWith(color: cs.onSurface),
                        ),
                        if (origin != null) ...[
                          const SizedBox(height: DonySpacing.xxs),
                          Text(
                            origin,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: DonySpacing.md),
                  _ChoiceDot(selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rond de choix, muet : l'état est annoncé par la ligne.
class _ChoiceDot extends StatelessWidget {
  const _ChoiceDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 22,
      height: 22,
      padding: const EdgeInsets.all(DonySpacing.xs),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? cs.primary : cs.onSurfaceVariant,
          width: 2,
        ),
      ),
      child: selected
          ? DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.primary,
              ),
            )
          : null,
    );
  }
}

class _OtherRoute extends StatelessWidget {
  const _OtherRoute({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.pop<HomeRoutePick>(const HomeRouteOther()),
          borderRadius: BorderRadius.circular(DonyRadius.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
            child: Row(
              children: [
                DonyIcon('search', size: 20, color: cs.primary),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Text(
                    context.l10n.homeRouteOther,
                    style: tt.labelLarge?.copyWith(color: cs.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
