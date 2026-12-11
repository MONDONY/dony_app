import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/rating_meaning.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_queue_colors.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Ce que veut dire la note choisie : fond bleu doux à partir de 3 étoiles,
/// terre cuite douce à 1 ou 2. Le fond change par une transition de couleur
/// (interruptible), coupée quand le téléphone demande moins de mouvement.
class RatingMeaningBox extends StatelessWidget {
  const RatingMeaningBox({super.key, required this.role, required this.stars});

  final RaterRole role;

  /// De 1 à 5.
  final int stars;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = RatingQueueColors.of(context);
    final low = stars <= 2;
    final meaning = ratingMeaning(l, role, stars);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedContainer(
      duration: reduceMotion ? Duration.zero : DonyDuration.base,
      curve: DonyCurve.easeOut,
      width: double.infinity,
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: low ? colors.terraSoft : colors.blueSoft,
        borderRadius: BorderRadius.circular(DonyRadius.xl - 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.ratingQueueMeaningTitle(stars, meaning.title),
            style: text.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: low ? colors.terraStrong : colors.blueStrong,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: DonySpacing.xs),
          Text(
            meaning.body,
            style: text.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
