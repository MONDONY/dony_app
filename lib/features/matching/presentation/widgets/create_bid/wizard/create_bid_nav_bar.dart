import 'package:dony/core/design/widgets/step_wizard/step_nav_bar.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:flutter/material.dart';

/// Barre du bas des écrans 1 à 3 du parcours « Faire une demande ».
///
/// - Écran 1 : « Suivant » seul, en pleine largeur.
/// - Écrans 2 et 3 : « Précédent » puis « Suivant » (voir [StepNavBar]).
/// - Écran 4 : rien. Le récapitulatif porte sa propre barre (paiement).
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
    return StepNavBar(
      isFirst: step == CreateBidStep.weight,
      onNext: onNext,
      onPrevious: onPrevious,
      showMissingHint: showMissingHint,
    );
  }
}
