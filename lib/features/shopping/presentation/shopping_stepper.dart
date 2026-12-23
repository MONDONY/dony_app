import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Frise d'un colis achat en ligne : une pastille par étape (À commander,
/// Commandé, Reçu par [prénom], En route, Arrivé, Livraison), puis une ligne
/// « Étape 1 sur 6 » et « Ensuite : Commandé ».
///
/// Mêmes pastilles que `ShipmentStepper` du colis ordinaire : étape faite en
/// bleu avec une coche, étape en cours en bleu cerclée, étape à venir en gris.
/// Les libellés ne vont pas sous les pastilles : à 360 dp, une colonne fait
/// 48 dp et « À commander » ou « Commandé » s'y coupaient en plein mot.
/// L'étape en cours est déjà nommée au-dessus (tampon de la fiche, badge de
/// « Mes colis »).
class ShoppingStepper extends StatelessWidget {
  const ShoppingStepper({
    super.key,
    required this.currentStep,
    required this.labels,
    this.showNext = true,
  });

  /// Étape en cours, de 1 à `labels.length`.
  final int currentStep;
  final List<String> labels;

  /// Annonce l'étape suivante. Faux quand rien ne la garantit : un problème
  /// signalé peut aussi bien finir en retour.
  final bool showNext;

  /// L'étape [step] (à partir de 1) est faite : cochée.
  bool isDone(int step) => step < currentStep;

  static const double _dot = 24;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final count = labels.length;
    final current = currentStep.clamp(1, count);
    final next = showNext && current < count
        ? l.shoppingStepperNext(labels[current])
        : null;
    final semantics = l.shoppingStepperSemantics(
      current,
      count,
      labels[current - 1],
    );
    return Semantics(
      label: next == null ? semantics : '$semantics. $next',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: _dot,
            child: Row(
              children: [
                for (var i = 1; i <= count; i++) ...[
                  if (i > 1) Expanded(child: _Connector(done: i <= current)),
                  _Dot(
                    key: Key('shopping-step-$i'),
                    done: isDone(i),
                    current: i == current,
                    size: _dot,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.sm),
          // Un prénom long ou un grand texte passe la suite à la ligne, en
          // entier.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: DonySpacing.md,
            runSpacing: DonySpacing.xxs,
            children: [
              Text(
                l.shoppingStepperPosition(current, count),
                key: const Key('shopping-stepper-position'),
                style: tt.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (next != null)
                Text(
                  next,
                  key: const Key('shopping-stepper-next'),
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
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
  const _Dot({
    super.key,
    required this.done,
    required this.current,
    required this.size,
  });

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
