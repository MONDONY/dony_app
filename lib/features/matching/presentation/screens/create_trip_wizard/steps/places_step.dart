import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 3 « Où remettre et récupérer les colis ? » (tâche 8).
///
/// Corps provisoire : il ne montre que le titre. Le vrai contenu lit le
/// `TripWizardCubit` du contexte.
class PlacesStep extends StatelessWidget {
  const PlacesStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.tripWizardStepPlacesTitle,
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
