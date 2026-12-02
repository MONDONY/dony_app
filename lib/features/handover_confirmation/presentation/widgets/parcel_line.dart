import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Résumé d'un colis : contenu, trajet, numéro de suivi.
class ParcelLine extends StatelessWidget {
  const ParcelLine({
    super.key,
    required this.tripLabel,
    required this.summary,
    this.trackingNumber,
  });

  final String tripLabel;

  /// `parcelSummary` du back, traduit ici ([localizedParcelSummary]).
  final String summary;
  final String? trackingNumber;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: cs.onSurfaceVariant,
    );
    final summary = localizedParcelSummary(context.l10n, this.summary);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(DonyRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.md),
        child: Row(
          children: [
            Icon(Icons.inventory_2_outlined, color: cs.primary),
            const SizedBox(width: DonySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (summary.isNotEmpty)
                    Text(summary, style: theme.textTheme.titleSmall),
                  if (tripLabel.isNotEmpty) Text(tripLabel, style: muted),
                  if (trackingNumber != null)
                    Text(
                      trackingNumber!,
                      style: muted?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
