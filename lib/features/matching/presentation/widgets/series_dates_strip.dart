import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Nombre de pastilles de date montrées avant la pastille « +N » (la date de la
/// carte comprise).
const int kSeriesStripVisible = 4;

/// Une date de la série dans le bandeau : sa date et, pour les autres dates,
/// l'identifiant de l'annonce à ouvrir.
class SeriesStripEntry {
  const SeriesStripEntry({
    required this.date,
    required this.isFull,
    required this.isCurrent,
    this.announcementId,
  });

  final DateTime date;
  final bool isFull;

  /// La date de la carte elle-même : sélectionnée, ouvre la carte.
  final bool isCurrent;
  final String? announcementId;
}

/// Entrées visibles du bandeau et nombre de dates cachées derrière « +N ».
({List<SeriesStripEntry> visible, int hidden}) seriesStripEntries(
  AnnouncementModel announcement, {
  int maxVisible = kSeriesStripVisible,
}) {
  final all = <SeriesStripEntry>[
    SeriesStripEntry(
      date: announcement.departureDate,
      isFull: announcement.isFull,
      isCurrent: true,
    ),
    for (final SeriesDateModel d in announcement.otherDates)
      SeriesStripEntry(
        date: d.departureDate,
        isFull: d.isFull,
        isCurrent: false,
        announcementId: d.announcementId,
      ),
  ];
  if (all.length <= maxVisible) {
    return (visible: all, hidden: 0);
  }
  // Une place est réservée à « +N » : N compte les dates qui n'ont plus la leur.
  final shown = maxVisible - 1;
  return (visible: all.sublist(0, shown), hidden: all.length - shown);
}

/// Bandeau des prochaines dates d'une série de trajets récurrents, sous la date
/// et les kilos de la carte compacte de la recherche. Un toucher sur une date
/// ouvre ce trajet ; « +N » ouvre la liste de toutes les dates.
class SeriesDatesStrip extends StatelessWidget {
  const SeriesDatesStrip({
    super.key,
    required this.announcement,
    required this.onOwnDateTap,
    required this.onDateTap,
    required this.onMoreTap,
  });

  final AnnouncementModel announcement;
  final VoidCallback? onOwnDateTap;
  final void Function(String announcementId)? onDateTap;
  final VoidCallback? onMoreTap;

  @override
  Widget build(BuildContext context) {
    final entries = seriesStripEntries(announcement);
    final l = context.l10n;
    // Le mois n'est écrit que sur la première date et à chaque changement de mois :
    // les autres pastilles restent étroites, « +N » tient toujours dans la carte.
    int? previousMonth;
    final chips = <Widget>[];
    for (final e in entries.visible) {
      final showMonth = previousMonth != e.date.month;
      previousMonth = e.date.month;
      chips
        ..add(
          _DateChip(
            entry: e,
            showMonth: showMonth,
            onTap: e.isCurrent
                ? onOwnDateTap
                : (onDateTap == null
                      ? null
                      : () => onDateTap!(e.announcementId!)),
          ),
        )
        ..add(const SizedBox(width: DonySpacing.xs));
    }
    // « +N » reste hors du défilement : toujours visible, même à texte agrandi.
    return Row(
      key: const Key('series-dates-strip'),
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: chips),
          ),
        ),
        if (entries.hidden > 0)
          Semantics(
            button: true,
            label: l.seriesDatesMoreSemantics(entries.hidden),
            child: _MoreChip(count: entries.hidden, onTap: onMoreTap),
          ),
      ],
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.entry,
    required this.showMonth,
    required this.onTap,
  });

  final SeriesStripEntry entry;

  /// Écrit « 5 déc. » plutôt que « 5 ».
  final bool showMonth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final locale = context.l10n.localeName;
    final selected = entry.isCurrent;
    final fg = selected ? cs.onInverseSurface : cs.onSurface;
    // Forme du filtre commun (nouveau style lot 3b) : choisie en bleu nuit,
    // sinon gris clair, sans contour sauf en contraste élevé.
    return Opacity(
      opacity: entry.isFull && !selected ? 0.55 : 1,
      child: Material(
        color: selected ? cs.inverseSurface : cs.surfaceContainerHighest,
        shape: StadiumBorder(
          side: context.a11y.highContrast && !selected
              ? BorderSide(color: cs.outline, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DonySpacing.md,
              vertical: DonySpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat.E(locale).format(entry.date),
                  maxLines: 1,
                  softWrap: false,
                  style: tt.labelSmall?.copyWith(
                    color: selected ? cs.onInverseSurface : cs.onSurfaceVariant,
                  ),
                ),
                Text(
                  (showMonth ? DateFormat.MMMd(locale) : DateFormat.d(locale))
                      .format(entry.date),
                  maxLines: 1,
                  softWrap: false,
                  style: tt.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class _MoreChip extends StatelessWidget {
  const _MoreChip({required this.count, required this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DonyRadius.md),
        side: BorderSide(color: cs.primary),
      ),
      child: InkWell(
        key: const Key('series-dates-more'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DonySpacing.md,
            vertical: DonySpacing.md,
          ),
          child: Text(
            '+$count',
            maxLines: 1,
            softWrap: false,
            style: tt.labelLarge?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
