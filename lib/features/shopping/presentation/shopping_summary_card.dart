import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Libellé du total du récapitulatif pour un achat en ligne : seul le
/// transport se paie ici, jamais les articles. Pas d'espèces au lot 1.
String shoppingSummaryTotalLabel(AppLocalizations l, BidPaymentMethod m) =>
    m == BidPaymentMethod.mobileMoney
    ? l.shoppingSummaryTotalMobileMoney
    : l.shoppingSummaryTotalCard;

/// Carte du récapitulatif d'un achat en ligne, entre le titre et les tuiles :
/// « Achat en ligne Zara · 79,90 € », la date de livraison prévue chez le
/// voyageur et ce qui prouve le panier : articles de la sélection, capture,
/// ou les deux.
class ShoppingSummaryCard extends StatelessWidget {
  const ShoppingSummaryCard({
    super.key,
    required this.merchantName,
    required this.valueLabel,
    required this.deliveryDate,
    required this.itemCount,
    int? unitCount,
    required this.withCapture,
  }) : unitCount = unitCount ?? itemCount;

  /// Carte tirée de ce qui part avec la demande (`details()`).
  factory ShoppingSummaryCard.of(
    ShoppingPurchaseController controller, {
    required String valueLabel,
  }) {
    final details = controller.details();
    return ShoppingSummaryCard(
      merchantName: controller.merchantName,
      valueLabel: valueLabel,
      deliveryDate: controller.deliveryDate.value,
      itemCount: details?.items.length ?? 0,
      unitCount: details?.items.fold<int>(0, (sum, i) => sum + i.quantity),
      withCapture: details?.cartCaptureKey != null,
    );
  }

  final String merchantName;

  /// Valeur de la commande, déjà formatée pour le lecteur
  /// (`shoppingPriceLabel` sur la valeur dans la devise du trajet).
  final String valueLabel;
  final DateTime? deliveryDate;

  /// Articles de la sélection qui partent avec la demande.
  final int itemCount;

  /// Pièces qui partent (somme des quantités) ; « · 5 pièces » juste après
  /// les articles (avant la capture du panier) quand il y en a plus que
  /// d'articles.
  final int unitCount;

  /// La capture du panier part avec la demande.
  final bool withCapture;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final date = deliveryDate;
    final pieces = unitCount > itemCount
        ? l.shoppingSummaryPieces(unitCount)
        : null;
    final String? proof;
    if (itemCount <= 0) {
      proof = withCapture ? l.shoppingSummaryCartCapture : null;
    } else if (withCapture) {
      // Les pièces suivent les articles, avant la capture du panier.
      proof = pieces == null
          ? l.shoppingSummaryItemsAndCapture(itemCount)
          : l.shoppingSummaryItemsPiecesAndCapture(itemCount, pieces);
    } else {
      final items = l.shoppingSummaryItems(itemCount);
      proof = pieces == null ? items : '$items · $pieces';
    }
    return Container(
      key: const Key('shopping-summary-card'),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(DonyRadius.iconBtn),
            ),
            child: DonyIcon('store', size: 22, color: cs.primary),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.shoppingSummaryTitle(merchantName, valueLabel),
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (date != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    l.shoppingSummaryDelivery(
                      DateFormat('EEE d MMM', l.localeName).format(date),
                    ),
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
                if (proof != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      DonyIcon('circle-check', size: 14, color: cs.success),
                      const SizedBox(width: DonySpacing.xs),
                      Flexible(
                        child: Text(
                          proof,
                          key: const Key('shopping-summary-proof'),
                          style: tt.bodySmall?.copyWith(
                            color: cs.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
