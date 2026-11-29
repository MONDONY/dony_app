import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Toutes les dates d'une série de trajets récurrents, ouvertes depuis la
/// pastille « +N » du bandeau. Un toucher sur une date ferme la feuille et
/// renvoie l'identifiant de l'annonce à ouvrir (celui de [announcement] pour la
/// date de la carte elle-même) ; `null` si la feuille est fermée sans choix.
///
/// Aucun bouton : choisir une date suffit, il n'y a rien à confirmer, donc pas
/// de `stickyBottom`.
Future<String?> showSeriesDatesSheet(
  BuildContext context, {
  required AnnouncementModel announcement,
  required String travelerName,
}) {
  final l = context.l10n;
  final total = announcement.otherDates.length + 1;
  return DonyBottomSheet.show<String>(
    context,
    title: l.seriesDatesSheetTitle(travelerName),
    subtitle: l.seriesDatesSheetSubtitle(total),
    child: SeriesDatesList(announcement: announcement),
  );
}

class SeriesDatesList extends StatelessWidget {
  const SeriesDatesList({super.key, required this.announcement});

  final AnnouncementModel announcement;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final locale = l.localeName;
    final rows =
        <({String id, DateTime date, double? kg, bool full, bool own})>[
          (
            id: announcement.id,
            date: announcement.departureDate,
            kg: announcement.availableKg,
            full: announcement.isFull,
            own: true,
          ),
          for (final d in announcement.otherDates)
            (
              id: d.announcementId,
              date: d.departureDate,
              kg: d.availableKg,
              full: d.isFull,
              own: false,
            ),
        ];
    return Column(
      key: const Key('series-dates-list'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in rows) ...[
          Material(
            color: r.own ? cs.primaryContainer : cs.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DonyRadius.md),
              side: BorderSide(color: r.own ? cs.primary : cs.outline),
            ),
            child: InkWell(
              key: Key('series-date-${r.id}'),
              borderRadius: BorderRadius.circular(DonyRadius.md),
              onTap: () => Navigator.of(context).pop(r.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.md,
                  vertical: DonySpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat.MMMEd(locale).format(r.date),
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (r.full || r.kg != null)
                            Text(
                              r.full
                                  ? l.listingStatusFull
                                  : l.listingKgAvailableLabel(
                                      r.kg!.toStringAsFixed(0),
                                    ),
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    DonyIcon('chevron-right', size: 18, color: cs.primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
        ],
      ],
    );
  }
}
