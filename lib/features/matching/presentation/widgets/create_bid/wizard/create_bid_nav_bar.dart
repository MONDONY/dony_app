import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Barre du bas des écrans 1 à 3 du parcours « Faire une demande ».
///
/// - Écran 1 : « Suivant » seul, en pleine largeur.
/// - Écrans 2 et 3 : « Précédent » (contour, flex 1) puis « Suivant » (plein,
///   flex 1,4), côte à côte parce que leurs deux libellés sont courts.
/// - Écran 4 : rien. Le récapitulatif porte sa propre barre (paiement).
///
/// [showMissingHint] ajoute au-dessus la ligne « Complétez ce qui est en
/// orange », quand un « Suivant » vient d'être refusé.
class CreateBidNavBar extends StatelessWidget {
  const CreateBidNavBar({
    super.key,
    required this.step,
    required this.onNext,
    required this.onPrevious,
    required this.showMissingHint,
  });

  final CreateBidStep step;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final bool showMissingHint;

  @override
  Widget build(BuildContext context) {
    if (step == CreateBidStep.summary) return const SizedBox.shrink();
    final l10n = context.l10n;

    // `flat` : pas de halo sous le bouton plein, il déborderait sur le contenu
    // qui défile derrière la barre.
    final next = DonyButton(
      label: l10n.bidWizardNext,
      onPressed: onNext,
      flat: true,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showMissingHint) ...[
          const _MissingHint(),
          const SizedBox(height: 10),
        ],
        if (step == CreateBidStep.weight)
          next
        else
          Row(
            children: [
              Expanded(
                flex: 10,
                child: DonyButton(
                  label: l10n.bidWizardPrevious,
                  onPressed: onPrevious,
                  variant: DonyButtonVariant.secondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(flex: 14, child: next),
            ],
          ),
      ],
    );
  }
}

class _MissingHint extends StatelessWidget {
  const _MissingHint();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const DonyIcon('info', size: 16, color: DonyColors.terra700),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.l10n.bidWizardMissingHint,
              style: const TextStyle(
                color: DonyColors.terra700,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
