import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_photo_viewer.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Réception de l'achat en ligne par le voyageur, vue de l'expéditeur :
/// « Reçu par [prénom] », date et poids réel (la date seule après un problème),
/// conformité (« Conforme à
/// votre commande » ou « Problème signalé » avec le motif et le mot du
/// voyageur), puis les photos, qui s'ouvrent en grand
/// ([RequestPhotoViewer]).
///
/// Les liens des photos sont signés pour une heure et changent à chaque
/// relevé de la fiche (toutes les 30 s), ou quand `BidDetailReplaced` la
/// remplace après un geste : chaque vignette garde une clé de cache stable
/// (lien sans sa signature), l'image ne se recharge ni ne clignote.
class ShoppingReceptionCard extends StatelessWidget {
  const ShoppingReceptionCard({
    super.key,
    required this.bid,
    required this.travelerFirstName,
  });

  final BidModel bid;
  final String travelerFirstName;

  static const double _thumb = 64;

  /// Le voyageur a déclaré une réception (conforme ou non).
  static bool shows(BidModel bid) {
    final reception = bid.isShopping ? bid.shopping?.reception : null;
    if (reception == null) return false;
    return reception.receivedAt != null ||
        reception.conform != null ||
        reception.photoUrls.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final reception = bid.isShopping ? bid.shopping?.reception : null;
    if (reception == null || !shows(bid)) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final first = travelerFirstName.trim();
    final at = reception.receivedAt;
    // Un problème se signale sans peser : le poids transmis est le poids prévu.
    final weight = reception.conform == false ? null : reception.weightKg;
    final date = at == null ? null : shoppingDayLabel(l, at);
    final meta = date == null
        ? null
        : weight == null
        ? l.shoppingReceptionDate(date)
        : l.shoppingReceptionDateWeight(date, formatWeightKg(l, weight));
    final photos = [
      for (final url in reception.photoUrls)
        if (url.trim().isNotEmpty) url.trim(),
    ];
    final problem = reception.conform == false;
    final reason = reception.problemReason;
    final comment = reception.problemComment?.trim() ?? '';
    return DonyCard(
      key: const Key('shopping-reception'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.shoppingReceptionTitle(
              first.isEmpty ? l.shoppingTravelerFallbackMid : first,
            ),
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (meta != null)
            Text(
              meta,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          if (reception.conform != null) ...[
            const SizedBox(height: DonySpacing.sm),
            Row(
              children: [
                DonyIcon(
                  problem ? 'triangle-alert' : 'circle-check',
                  size: 18,
                  color: problem ? cs.error : cs.success,
                ),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    problem
                        ? l.shoppingStampProblem
                        : l.shoppingReceptionConform,
                    style: tt.titleSmall?.copyWith(
                      color: problem ? cs.error : cs.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (problem && reason != null) ...[
            const SizedBox(height: DonySpacing.xs),
            Text(
              shoppingProblemReasonLabel(l, reason),
              style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          if (problem && comment.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.xxs),
            Text(
              comment,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          if (photos.isNotEmpty) ...[
            const SizedBox(height: DonySpacing.md),
            Wrap(
              spacing: DonySpacing.sm,
              runSpacing: DonySpacing.sm,
              children: [
                for (var i = 0; i < photos.length; i++)
                  Semantics(
                    button: true,
                    label: l.shoppingReceptionPhoto(i + 1),
                    excludeSemantics: true,
                    child: GestureDetector(
                      // Clé stable : un lien re-signé au relevé suivant garde
                      // le même élément et la même image en cache.
                      key: ValueKey(
                        'shopping-reception-photo-'
                        '${DonyImage.stableCacheKey(photos[i])}',
                      ),
                      onTap: () => RequestPhotoViewer.show(
                        context,
                        urls: photos,
                        initialIndex: i,
                      ),
                      child: DonyImage(
                        url: photos[i],
                        width: _thumb,
                        height: _thumb,
                        borderRadius: BorderRadius.circular(DonyRadius.md),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
