import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 4 « Combien de kilos, à quel prix ? » (tâche 9).
///
/// Corps provisoire : il ne montre que le titre. Le vrai contenu lit le
/// `TripWizardCubit` du contexte.
class CapacityStep extends StatelessWidget {
  const CapacityStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.tripWizardStepCapacityTitle,
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
