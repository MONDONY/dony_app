import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Consigne en tête d'un passage au guichet : une phrase courte, en gras,
/// sur fond bleu clair (maquettes 14 à 17).
class StoreLeadBox extends StatelessWidget {
  const StoreLeadBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md + 2,
        vertical: DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Text(
        text,
        style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.4),
      ),
    );
  }
}

/// Icône ronde et message d'un écran d'information (déjà reçu, mauvais
/// magasin, identité).
class StoreNoticeHeader extends StatelessWidget {
  const StoreNoticeHeader({
    super.key,
    required this.icon,
    required this.text,
    this.warning = false,
  });

  final String icon;
  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warning ? cs.warningLight : cs.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: DonyIcon(
            icon,
            size: 26,
            color: warning ? cs.warning : cs.primary,
          ),
        ),
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Text(
            text,
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

/// Carte d'un colis au guichet : numéro en grand, poids, puis des lignes
/// « libellé / valeur ». Une ligne sans valeur ne s'affiche pas. Jamais de
/// téléphone ni de nom complet : les noms arrivent déjà en prénom + initiale.
class StoreParcelCard extends StatelessWidget {
  const StoreParcelCard({
    super.key,
    required this.number,
    this.weightKg,
    this.rows = const [],
  });

  final String number;
  final double? weightKg;
  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final visible = [
      for (final (label, value) in rows)
        if (value != null && value.trim().isNotEmpty) (label, value),
    ];
    final weight = weightKg;
    return DonyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  number,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (weight != null)
                Text(
                  l.storeParcelWeight(
                    NumberFormat('#,##0.#', l.localeName).format(weight),
                  ),
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
            ],
          ),
          if (visible.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.md),
            Divider(height: 1, color: cs.outlineVariant),
            for (final (label, value) in visible) ...[
              const SizedBox(height: DonySpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
