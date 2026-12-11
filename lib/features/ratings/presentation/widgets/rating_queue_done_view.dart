import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ratings/bloc/rating_queue_state.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_queue_colors.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Fin de la file (planche 3) : coche verte, remerciement, avis envoyés et
/// rappel qu'un avis reste caché tant que l'autre n'a pas noté. Le bouton
/// « terminé » est dans la barre basse de l'écran.
class RatingQueueDoneView extends StatelessWidget {
  const RatingQueueDoneView({
    super.key,
    required this.submitted,
    required this.rated,
  });

  final int submitted;
  final List<RatingQueueRated> rated;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final colors = RatingQueueColors.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.xxl,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: cs.successLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: DonyIcon('check', size: 40, color: cs.success),
          ),
          const SizedBox(height: DonySpacing.xl),
          Text(
            l.ratingQueueDoneTitle(submitted),
            textAlign: TextAlign.center,
            style: text.displayMedium?.copyWith(color: cs.onSurface),
          ),
          if (rated.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.xl),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.base,
                vertical: DonySpacing.xs,
              ),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(DonyRadius.card),
                border: donyCardBorder(context),
                boxShadow: DonyShadow.sm,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < rated.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: cs.outline),
                    _RatedRow(entry: rated[i]),
                  ],
                ],
              ),
            ),
          ],
          // Rappel du double aveugle : inutile quand tout est déjà publié.
          if (rated.isEmpty || rated.any((r) => !r.published)) ...[
            const SizedBox(height: DonySpacing.base),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(DonySpacing.base),
              decoration: BoxDecoration(
                color: colors.blueSoft,
                borderRadius: BorderRadius.circular(DonyRadius.xl - 2),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DonyIcon('info', size: 18, color: colors.blueStrong),
                  const SizedBox(width: DonySpacing.sm),
                  Expanded(
                    child: Text(
                      l.ratingQueueHiddenNote,
                      style: text.bodyMedium?.copyWith(color: cs.onSurface),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RatedRow extends StatelessWidget {
  const _RatedRow({required this.entry});

  final RatingQueueRated entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final colors = RatingQueueColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.md),
      child: Row(
        children: [
          DonyAvatar(name: entry.name, size: DonyAvatarSize.sm),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: text.titleLarge?.copyWith(color: cs.onSurface),
                ),
                Text(
                  entry.published
                      ? l.ratingQueuePublished
                      : l.ratingQueueVisibleWhen(firstName(entry.name)),
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          Text(
            l.ratingQueueDoneStars(entry.stars),
            style: text.labelLarge?.copyWith(
              // Texte : terra500 sur blanc ne donne que 3.46:1.
              color: colors.terraStrong,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Prénom affiché dans la file : le premier mot du nom.
String firstName(String name) {
  final trimmed = name.trim();
  final space = trimmed.indexOf(' ');
  return space < 0 ? trimmed : trimmed.substring(0, space);
}
