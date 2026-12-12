import 'package:dony/core/design/widgets/step_wizard/step_progress_bar.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:flutter/material.dart';

/// Nombre d'écrans du parcours « Faire une demande ».
const int kCreateBidStepCount = 4;

/// Barre de progression du parcours « Faire une demande » : la
/// [StepProgressBar] générique sur 4 écrans (« Étape 2 sur 4 »).
class CreateBidProgressBar extends StatelessWidget {
  const CreateBidProgressBar({super.key, required this.step});

  final CreateBidStep step;

  @override
  Widget build(BuildContext context) =>
      StepProgressBar(step: step.index, total: kCreateBidStepCount);
}
