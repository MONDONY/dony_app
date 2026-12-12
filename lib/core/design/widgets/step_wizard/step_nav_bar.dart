import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Barre du bas d'un parcours en étapes.
///
/// - [isFirst] : « Suivant » seul, en pleine largeur.
/// - Sinon : « Précédent » (contour, flex 10) puis « Suivant » (plein,
///   flex 14), côte à côte parce que leurs libellés sont courts.
///
/// [nextLabel] remplace « Suivant » (ex. « Publier »), il doit rester court :
/// une ligne, à la taille du thème. [showMissingHint] ajoute au-dessus la
/// ligne « Complétez ce qui est en orange », quand un « Suivant » vient d'être
/// refusé.
class StepNavBar extends StatelessWidget {
  const StepNavBar({
    super.key,
    required this.isFirst,
    required this.onNext,
    this.onPrevious,
    required this.showMissingHint,
    this.nextLabel,
  });

  final bool isFirst;
  final VoidCallback onNext;
  final VoidCallback? onPrevious;
  final bool showMissingHint;
  final String? nextLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    // `flat` : pas de halo sous le bouton plein, il déborderait sur le contenu
    // qui défile derrière la barre.
    final next = DonyButton(
      label: nextLabel ?? l10n.bidWizardNext,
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
        if (isFirst)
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
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DonyIcon('info', size: 16, color: cs.onSecondaryContainer),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              context.l10n.bidWizardMissingHint,
              style: TextStyle(
                color: cs.onSecondaryContainer,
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
