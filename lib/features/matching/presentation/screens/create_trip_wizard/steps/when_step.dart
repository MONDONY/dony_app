import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 2 « Quand partez-vous ? » (tâche 7).
///
/// Corps provisoire : il ne montre que le titre. Le vrai contenu lit le
/// `TripWizardCubit` du contexte.
class WhenStep extends StatelessWidget {
  const WhenStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.tripWizardStepWhenTitle,
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
