import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Pastille « HORS YADONY » d'un colis confié en main propre, enregistré par
/// le voyageur hors du paiement Yadony. Aplat uni ambre sur fond ambre clair.
class ExternalBadge extends StatelessWidget {
  const ExternalBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: cs.warningLight,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        context.l10n.externalParcelBadge,
        maxLines: 1,
        softWrap: false,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: cs.warning,
        ),
      ),
    );
  }
}
