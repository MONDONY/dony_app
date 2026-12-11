import 'package:dony/core/design/widgets/step_wizard/step_wizard_scaffold.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/create_bid_progress_bar.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Cadre commun des quatre écrans du parcours « Faire une demande » : le
/// [StepWizardScaffold] générique, avec le titre « Faire une demande » et le
/// trajet de l'annonce en sous-titre.
class CreateBidWizardScaffold extends StatelessWidget {
  const CreateBidWizardScaffold({
    super.key,
    required this.step,
    required this.routeLabel,
    required this.body,
    required this.bottom,
    required this.onClose,
    required this.onBack,
    this.scrollController,
  });

  final CreateBidStep step;

  /// Trajet de l'annonce, sous le titre (« Paris → Dakar »).
  final String routeLabel;

  final Widget body;
  final Widget bottom;
  final VoidCallback onClose;
  final VoidCallback onBack;

  /// Défilement du corps. L'écran le possède pour remonter en haut à chaque
  /// changement d'écran : sans lui, l'écran suivant s'ouvrait au milieu.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return StepWizardScaffold(
      title: context.l10n.bidWizardTitle,
      subtitle: routeLabel,
      step: step.index,
      total: kCreateBidStepCount,
      body: body,
      bottom: bottom,
      onClose: onClose,
      onBack: onBack,
      scrollController: scrollController,
    );
  }
}
