import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Nombre d'écrans du parcours « Faire une demande ».
const int kCreateBidStepCount = 4;

/// Barre de progression du parcours « Faire une demande » : une piste de 6 px
/// remplie aux `(étape + 1) / 4`, en couleur unie. Le lecteur d'écran lit
/// « Étape 2 sur 4 ».
class CreateBidProgressBar extends StatelessWidget {
  const CreateBidProgressBar({super.key, required this.step});

  final CreateBidStep step;

  static const double _height = 6;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = step.index + 1;

    return Semantics(
      container: true,
      label: context.l10n.bidWizardProgressLabel(current, kCreateBidStepCount),
      excludeSemantics: true,
      child: SizedBox(
        height: _height,
        child: ColoredBox(
          key: const Key('bid-progress-track'),
          color: DonyColors.neutral200,
          child: AnimatedFractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: current / kCreateBidStepCount,
            heightFactor: 1,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            child: ColoredBox(
              key: const Key('bid-progress-fill'),
              color: cs.primary,
            ),
          ),
        ),
      ),
    );
  }
}
