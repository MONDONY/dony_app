import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/matching/presentation/utils/trip_capacity.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Jauge des valises d'un trajet : une barre par valise, remplie des kilos
/// encore libres, avec ce qui reste en dessous de chaque ligne.
class TripSuitcaseGauge extends StatelessWidget {
  const TripSuitcaseGauge({super.key, required this.capacity});

  final TripCapacity capacity;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final remaining = capacity.remainingPerSuitcase;
    final external = capacity.externalPerSuitcase;
    final hasExternal = capacity.externalKg > 0;
    final labelStyle = tt.labelMedium?.copyWith(
      color: cs.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Column(
      key: const Key('trip-suitcase-gauge'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < remaining.length; i++) ...[
          if (i > 0) const SizedBox(height: DonySpacing.sm),
          _SuitcaseRow(
            index: i + 1,
            freeKg: remaining[i],
            externalKg: external[i],
            sizeKg: capacity.unitKg,
          ),
        ],
        const SizedBox(height: DonySpacing.sm),
        // Wrap : en anglais (« Outside Yadony »), à 360 dp et à grande échelle
        // de texte, trois légendes ne tiennent pas sur une ligne.
        Wrap(
          spacing: DonySpacing.base,
          runSpacing: DonySpacing.xs,
          children: [
            _LegendItem(
              color: cs.primary,
              label: l.listingSuitcaseGaugeRemaining,
              style: labelStyle,
            ),
            if (hasExternal)
              _LegendItem(
                color: _externalColor(cs),
                label: l.listingSuitcaseGaugeExternal,
                style: labelStyle,
              ),
            _LegendItem(
              color: cs.outline,
              label: l.listingSuitcaseGaugeReserved,
              style: labelStyle,
            ),
          ],
        ),
      ],
    );
  }
}

/// Orange uni des kilos hors Yadony, distinct du bleu des kilos libres et du
/// gris du réservé. `terra600` (et non l'accent `terra500`, 2,75:1 sur la
/// piste grise) pour atteindre les 3:1 d'un élément graphique (WCAG 1.4.11) ;
/// `terraDark500` en thème sombre.
Color _externalColor(ColorScheme cs) => cs.brightness == Brightness.light
    ? DonyColors.terra600
    : DonyColors.terraDark500;

class _SuitcaseRow extends StatelessWidget {
  const _SuitcaseRow({
    required this.index,
    required this.freeKg,
    required this.externalKg,
    required this.sizeKg,
  });

  final int index;
  final double freeKg;

  /// Kilos hors Yadony de la valise, à la suite des kilos libres.
  final double externalKg;
  final int sizeKg;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final isFull = freeKg <= 0;
    final fraction = (freeKg / sizeKg).clamp(0.0, 1.0);
    final externalFraction = ((freeKg + externalKg) / sizeKg).clamp(0.0, 1.0);

    return Row(
      children: [
        SizedBox(
          width: 28,
          child: Text(
            l.listingSuitcaseShort(index),
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: Semantics(
            label: [
              l.listingSuitcaseRemaining(freeKg.toStringAsFixed(0), sizeKg),
              if (externalKg > 0)
                l.listingSuitcaseExternalSemantics(
                  formatWeightKg(l, externalKg),
                ),
            ].join('. '),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(DonyRadius.full),
              child: SizedBox(
                key: Key('trip-suitcase-track-$index'),
                height: 12,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: cs.outline)),
                    // Kilos hors Yadony en orange, à la suite du bleu : la
                    // bande va du bord gauche à la fin de la part orange et
                    // le bleu la recouvre (pas de décalage à calculer).
                    if (externalKg > 0)
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: externalFraction,
                          heightFactor: 1,
                          child: ColoredBox(
                            key: Key('trip-suitcase-external-$index'),
                            color: _externalColor(cs),
                          ),
                        ),
                      ),
                    // Kilos libres en bleu, calés à gauche sur toute la
                    // hauteur de la piste. Sans `heightFactor`, le Stack
                    // passait des contraintes lâches et la barre, sans
                    // enfant, prenait 0 de haut : jauge toute grise.
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: fraction,
                        heightFactor: 1,
                        child: ColoredBox(
                          key: Key('trip-suitcase-free-$index'),
                          color: cs.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: DonySpacing.md),
        SizedBox(
          width: 84,
          child: Text(
            isFull
                ? l.listingSuitcaseFull
                : l.listingSuitcaseRemaining(freeKg.toStringAsFixed(0), sizeKg),
            textAlign: TextAlign.right,
            style: tt.labelMedium?.copyWith(
              color: isFull ? cs.warning : cs.onSurface,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pastille de couleur et son libellé : un bloc que le `Wrap` ne coupe pas.
class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.style,
  });

  final Color color;
  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _LegendDot(color: color),
      const SizedBox(width: DonySpacing.xs),
      Flexible(child: Text(label, style: style)),
    ],
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
