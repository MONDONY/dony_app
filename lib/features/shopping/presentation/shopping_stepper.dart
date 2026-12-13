import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';

/// Frise d'un colis achat en ligne : une colonne par étape (À commander,
/// Commandé, Reçu par [prénom], En route, Arrivé, Livraison), pastille et
/// libellé centré sur deux lignes au plus.
///
/// Même dessin que `ShipmentStepper` du colis ordinaire : étape faite en bleu
/// avec une coche, étape en cours en bleu cerclée, étape à venir en gris.
/// Les colonnes partagent la largeur, un prénom long passe à la ligne puis
/// s'arrête sur des points de suspension, jamais de débordement à 360 dp.
class ShoppingStepper extends StatelessWidget {
  const ShoppingStepper({
    super.key,
    required this.currentStep,
    required this.labels,
  });

  /// Étape en cours, de 1 à `labels.length`.
  final int currentStep;
  final List<String> labels;

  /// L'étape [step] (à partir de 1) est faite : cochée.
  bool isDone(int step) => step < currentStep;

  static const double _dot = 24;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final count = labels.length;
    final current = currentStep.clamp(1, count);
    return Semantics(
      label: labels[current - 1],
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 1; i <= count; i++)
            Expanded(
              child: Column(
                key: Key('shopping-step-$i'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: _dot,
                    child: Row(
                      children: [
                        Expanded(
                          child: _Connector(visible: i > 1, done: i <= current),
                        ),
                        _Dot(
                          done: isDone(i),
                          current: i == current,
                          size: _dot,
                        ),
                        Expanded(
                          child: _Connector(
                            visible: i < count,
                            done: i + 1 <= current,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Text(
                      labels[i - 1],
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.labelSmall?.copyWith(
                        color: i <= current ? cs.primary : cs.onSurfaceVariant,
                        fontWeight: i == current
                            ? FontWeight.w700
                            : FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector({required this.visible, required this.done});

  final bool visible;
  final bool done;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 2.5,
      decoration: BoxDecoration(
        color: done ? cs.primary : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.done, required this.current, required this.size});

  final bool done;
  final bool current;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final active = done || current;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: active ? cs.primary : cs.surfaceContainerHighest,
        shape: BoxShape.circle,
        border: current
            ? Border.all(color: DonyColors.blue200, width: 3)
            : null,
      ),
      alignment: Alignment.center,
      child: done
          ? DonyIcon('check', size: 12, color: cs.onPrimary)
          : current
          ? Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: cs.onPrimary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}
