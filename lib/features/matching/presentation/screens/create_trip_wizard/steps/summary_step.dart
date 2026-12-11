import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 6 « Tout est bon ? » (tâche 11).
///
/// Corps provisoire : il ne montre que le titre. Le vrai contenu lit le
/// `TripWizardCubit` du contexte.
class SummaryStep extends StatelessWidget {
  const SummaryStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.tripWizardStepSummaryTitle,
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
