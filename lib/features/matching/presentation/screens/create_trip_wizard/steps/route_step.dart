import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Écran 1 « Où allez-vous ? » (tâche 6).
///
/// Corps provisoire : il ne montre que le titre. Le vrai contenu lit le
/// `TripWizardCubit` du contexte.
class RouteStep extends StatelessWidget {
  const RouteStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.tripWizardStepRouteTitle,
      style: Theme.of(context).textTheme.headlineLarge,
    );
  }
}
