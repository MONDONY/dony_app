import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Barre de progression d'un parcours en étapes : une piste de 6 px remplie
/// aux `(step + 1) / total`, en couleur unie. Le lecteur d'écran lit
/// « Étape 3 sur 6 ».
///
/// [step] part de 0 (première étape).
class StepProgressBar extends StatelessWidget {
  const StepProgressBar({super.key, required this.step, required this.total});

  final int step;
  final int total;

  static const double _height = 6;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = step + 1;

    return Semantics(
      container: true,
      label: context.l10n.stepProgressSemantics(current, total),
      excludeSemantics: true,
      // Pleine largeur : sans elle, dans une colonne centrée, la piste se
      // réduirait à la largeur du remplissage.
      child: SizedBox(
        width: double.infinity,
        height: _height,
        child: ColoredBox(
          key: const Key('step-progress-track'),
          color: cs.outline,
          child: AnimatedFractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: current / total,
            heightFactor: 1,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            child: ColoredBox(
              key: const Key('step-progress-fill'),
              color: cs.primary,
            ),
          ),
        ),
      ),
    );
  }
}
