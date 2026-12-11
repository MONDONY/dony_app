import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 5 « Que prenez-vous dans votre valise ? » (tâche 10).
///
/// Corps provisoire : il ne montre que le titre. Le vrai contenu lit le
/// `TripWizardCubit` du contexte.
class ContentStep extends StatelessWidget {
  const ContentStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.tripWizardStepContentTitle,
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
