import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/presentation/widgets/rating_queue_colors.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Carte de contexte d'un avis : qui, quel trajet, ce qui a été livré, et la
/// photo du colis (ou un pictogramme sans photo).
class RatingContextCard extends StatelessWidget {
  const RatingContextCard({super.key, required this.request});

  final RatingRequest request;

  /// Taille de la photo du colis et son arrondi (maquette : 56, rayon 14).
  static const double _photoSize = 56;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final colors = RatingQueueColors.of(context);
    final day = DateFormat.MMMd(l.localeName);
    final weight = NumberFormat.decimalPattern(l.localeName)
      ..maximumFractionDigits = 1;
    const numbers = [FontFeature.tabularFigures()];

    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyAvatar(
            name: request.otherPartyName,
            imageUrl: request.otherPartyAvatarUrl,
            size: DonyAvatarSize.lg,
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: DonySpacing.sm,
                  runSpacing: DonySpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      request.otherPartyName,
                      style: text.titleLarge?.copyWith(
                        fontSize: 17,
                        color: cs.onSurface,
                      ),
                    ),
                    if (request.identityVerified)
                      _IdentityChip(
                        colors: colors,
                        label: l.listingIdentityBadge,
                      ),
                  ],
                ),
                const SizedBox(height: DonySpacing.xs),
                Text(
                  l.ratingQueueTripLine(
                    request.departureCity,
                    request.arrivalCity,
                    day.format(request.departureDate),
                  ),
                  style: text.titleMedium?.copyWith(
                    color: cs.onSurface,
                    fontFeatures: numbers,
                  ),
                ),
                const SizedBox(height: DonySpacing.xxs),
                Text(
                  l.ratingQueueParcelLine(
                    request.parcelCount,
                    weight.format(request.totalWeightKg),
                    day.format(request.lastDeliveredAt.toLocal()),
                  ),
                  style: text.bodyMedium?.copyWith(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                    fontFeatures: numbers,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          _ParcelThumb(photoUrl: request.photoUrl, size: _photoSize),
        ],
      ),
    );
  }
}

class _IdentityChip extends StatelessWidget {
  const _IdentityChip({required this.colors, required this.label});

  final RatingQueueColors colors;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.blueSoft,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon('shield-check', size: 12, color: colors.blueStrong),
          const SizedBox(width: DonySpacing.xxs),
          // La colonne du nom est étroite (photo à droite) : la pastille ne
          // déborde jamais, au pire elle coupe son texte.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.blueStrong,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo du colis, ou pictogramme sur fond sable quand il n'y en a pas. La
/// photo porte un liseré à 10 % pour garder son bord sur tous les fonds.
class _ParcelThumb extends StatelessWidget {
  const _ParcelThumb({required this.photoUrl, required this.size});

  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(DonyRadius.lg);
    final url = photoUrl;
    if (url == null || url.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: cs.surfaceWarm, borderRadius: radius),
        alignment: Alignment.center,
        child: DonyIcon('package', color: cs.onSurfaceVariant),
      );
    }
    final outline = Theme.of(context).brightness == Brightness.light
        ? Colors.black.withValues(alpha: 0.1)
        : Colors.white.withValues(alpha: 0.1);
    return Container(
      width: size,
      height: size,
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: outline),
      ),
      child: DonyImage(
        url: url,
        width: size,
        height: size,
        borderRadius: radius,
      ),
    );
  }
}
