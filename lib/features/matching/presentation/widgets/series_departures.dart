import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Nombre d'autres départs écrits en toutes lettres dans le bandeau ; les
/// suivants sont comptés (« + 5 autres »).
const kSeriesBannerDates = 3;

/// Dates d'autres départs en une phrase : le mois n'est écrit qu'après le
/// dernier jour de chaque mois (« 16, 18 et 21 déc. », « 28 déc. et 4 janv. »).
String seriesDatesPhrase(AppLocalizations l, List<DateTime> dates) {
  final month = DateFormat.MMM(l.localeName);
  final items = <String>[
    for (var i = 0; i < dates.length; i++)
      i + 1 < dates.length &&
              dates[i + 1].month == dates[i].month &&
              dates[i + 1].year == dates[i].year
          ? '${dates[i].day}'
          : '${dates[i].day} ${month.format(dates[i])}',
  ];
  return joinList(l, items);
}

/// Bandeau « Aussi les 16, 18 et 21 déc. + 5 autres › » de la carte d'un
/// trajet qui a d'autres départs (nouvel accueil, groupe `test`). Remplace
/// les pastilles de dates de l'accueil actuel : la phrase dit qu'il s'agit
/// d'autres jours du même voyageur. Un toucher ouvre la feuille des départs.
class SeriesBanner extends StatelessWidget {
  const SeriesBanner({super.key, required this.announcement, this.onTap});

  final AnnouncementModel announcement;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final others = [...announcement.otherDates]
      ..sort((a, b) => a.departureDate.compareTo(b.departureDate));
    final shown = others
        .take(kSeriesBannerDates)
        .map((d) => d.departureDate)
        .toList();
    final hidden = others.length - shown.length;
    return Material(
      color: cs.primaryContainer,
      borderRadius: BorderRadius.circular(DonyRadius.md),
      child: InkWell(
        key: const Key('series-banner'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.md,
            vertical: DonySpacing.sm + 1,
          ),
          child: Row(
            children: [
              DonyIcon('calendar', size: 16, color: cs.primary),
              const SizedBox(width: DonySpacing.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: l.homeHubSeriesAlso(seriesDatesPhrase(l, shown)),
                        style: tt.labelLarge?.copyWith(color: cs.primary),
                      ),
                      if (hidden > 0)
                        TextSpan(
                          text: ' ${l.homeHubSeriesMore(hidden)}',
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DonyIcon('chevron-right', size: 16, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une ligne de la feuille des départs.
typedef _Departure = ({
  String id,
  DateTime date,
  double? kg,
  bool full,
  bool current,
});

/// Feuille « Les N départs de … » (nouvel accueil, groupe `test`) : une
/// carte par départ du même voyageur sur le même trajet, rangées par mois.
/// Renvoie l'identifiant du départ touché (celui de [announcement] pour le
/// départ de la carte), `null` si la feuille est fermée sans choix. Même
/// contrat que `showSeriesDatesSheet` de l'accueil actuel.
Future<String?> showSeriesDeparturesSheet(
  BuildContext context, {
  required AnnouncementModel announcement,
  required String travelerName,
}) {
  final l = context.l10n;
  final total = announcement.otherDates.length + 1;
  return DonyBottomSheet.show<String>(
    context,
    title: l.homeHubSeriesSheetTitle(total, travelerName),
    subtitle: l.homeHubSeriesSheetSubtitle,
    analyticsName: 'home/series-departures',
    child: SeriesDeparturesList(announcement: announcement),
  );
}

class SeriesDeparturesList extends StatelessWidget {
  const SeriesDeparturesList({super.key, required this.announcement});

  final AnnouncementModel announcement;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rows = <_Departure>[
      (
        id: announcement.id,
        date: announcement.departureDate,
        kg: announcement.availableKg,
        full: announcement.isFull,
        current: true,
      ),
      for (final d in announcement.otherDates)
        (
          id: d.announcementId,
          date: d.departureDate,
          kg: d.availableKg,
          full: d.isFull,
          current: false,
        ),
    ]..sort((a, b) => a.date.compareTo(b.date));
    final monthTitle = DateFormat.yMMMM(l.localeName);
    final children = <Widget>[];
    String? lastMonth;
    for (final r in rows) {
      final month = monthTitle.format(r.date);
      final title = month.isEmpty
          ? month
          : '${month[0].toUpperCase()}${month.substring(1)}';
      if (title != lastMonth) {
        lastMonth = title;
        children.add(
          Padding(
            padding: const EdgeInsets.only(
              top: DonySpacing.md,
              bottom: DonySpacing.sm,
            ),
            child: Text(
              title,
              style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        );
      } else {
        children.add(const SizedBox(height: DonySpacing.sm));
      }
      children.add(_DepartureCard(departure: r));
    }
    children.add(const SizedBox(height: DonySpacing.xl));
    return Column(
      key: const Key('series-departures-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _DepartureCard extends StatelessWidget {
  const _DepartureCard({required this.departure});

  final _Departure departure;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final d = departure;
    final kg = d.kg;
    final Widget trailing = d.current
        ? _Badge(
            label: l.homeHubSeriesThisDeparture,
            fg: cs.primary,
            bg: cs.primaryContainer,
          )
        : d.full
        ? _Badge(
            label: l.listingStatusFull,
            fg: cs.onSecondaryContainer,
            bg: cs.secondaryContainer,
          )
        : DonyIcon('chevron-right', size: 18, color: cs.onSurfaceVariant);
    return Opacity(
      opacity: d.full && !d.current ? 0.6 : 1,
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        child: InkWell(
          key: Key('series-departure-${d.id}'),
          borderRadius: BorderRadius.circular(DonyRadius.card),
          onTap: () => context.pop(d.id),
          child: Container(
            padding: const EdgeInsets.all(DonySpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DonyRadius.card),
              border: Border.all(
                color: d.current ? cs.primary : cs.outline,
                width: d.current ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
                  decoration: BoxDecoration(
                    color: d.current
                        ? cs.primaryContainer
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(DonyRadius.md),
                  ),
                  child: Column(
                    children: [
                      Text(
                        DateFormat.E(l.localeName).format(d.date),
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${d.date.day}',
                        style: tt.headlineMedium?.copyWith(
                          color: cs.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Text(
                    kg == null
                        ? l.tripKgFree
                        : l.listingKgAvailableLabel(kg.toStringAsFixed(0)),
                    style: tt.titleMedium?.copyWith(color: cs.onSurface),
                  ),
                ),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.fg, required this.bg});

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
      ),
    );
  }
}
