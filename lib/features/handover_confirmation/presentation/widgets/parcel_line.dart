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
    this.badge,
    this.recipient,
  });

  final String tripLabel;

  /// `parcelSummary` du back, traduit ici ([localizedParcelSummary]).
  final String summary;
  final String? trackingNumber;

  /// Pastille au-dessus du résumé (« HORS YADONY »).
  final Widget? badge;

  /// Destinataire (« Prénom N. »), affiché « Pour … » sous le résumé.
  final String? recipient;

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
                  if (badge != null) ...[
                    Align(alignment: Alignment.centerLeft, child: badge),
                    const SizedBox(height: DonySpacing.xs),
                  ],
                  if (summary.isNotEmpty)
                    Text(summary, style: theme.textTheme.titleSmall),
                  if (recipient != null)
                    Text(
                      context.l10n.pendingDeliveryFor(recipient!),
                      style: muted,
                    ),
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
