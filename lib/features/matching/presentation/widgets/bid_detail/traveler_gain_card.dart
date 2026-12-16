import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/money_breakdown_card.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Net reçu par le voyageur, supplément payé compris
/// ([BidModel.totalNetAmountWithSupplementEur]), sinon
/// [BidModel.totalAmountEur], repli `pricePerKg × weightKg`. `null` si
/// indéterminable.
double? travelerNetAmount(BidModel bid) {
  if (bid.totalNetAmountWithSupplementEur != null) {
    return bid.totalNetAmountWithSupplementEur;
  }
  if (bid.totalAmountEur != null) {
    return bid.totalAmountEur;
  }
  if (bid.pricePerKg != null && bid.weightKg != null) {
    return bid.pricePerKg! * bid.weightKg!;
  }
  return null;
}

/// Brut remis en main propre au voyageur pour un colis payé en espèces : la
/// part de l'expéditeur ([BidModel.totalSenderAmountEur], commission comprise).
/// En espèces, la commission n'est pas déduite de l'argent remis : elle est
/// prélevée à part sur le solde ou la carte du voyageur (FLUTTER-R8). Repli sur
/// le net pour un ancien back qui n'envoie pas ce champ. Supplément payé
/// compris.
double? travelerCashGrossAmount(BidModel bid) =>
    bid.totalSenderAmountWithSupplementEur ??
    bid.totalSenderAmountEur ??
    travelerNetAmount(bid);

/// Montant net formaté dans la devise du bid, ou `—`.
String travelerAmountLabel(BidModel bid) {
  final a = travelerNetAmount(bid);
  return a != null ? formatPriceIn(a, bid.currency) : '-';
}

/// Carte gain voyageur — montant reçu + état séquestre.
class TravelerGainCard extends StatelessWidget {
  final BidModel bid;
  const TravelerGainCard({super.key, required this.bid});

  static const _terminal = {'COMPLETED', 'DELIVERED'};
  // PARCEL_REFUSED : le voyageur a refusé le colis, l'expéditeur est remboursé,
  // rien ne sera versé au voyageur (jamais « séquestré, libéré à la livraison »).
  static const _cancelled = {
    'CANCELLED',
    'REJECTED',
    'NO_SHOW',
    'EXPIRED',
    'PARCEL_REFUSED',
  };

  @override
  Widget build(BuildContext context) {
    // Colis modifié : le serveur additionne les transactions.
    if (bid.moneyBreakdown != null) {
      return MoneyBreakdownCard(bid: bid, isSender: false);
    }
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final amount = travelerAmountLabel(bid);
    final isCash = bid.paymentMethod == BidPaymentMethod.cash;
    // Commande en ligne payée en espèces à la livraison : c'est la personne
    // qui reçoit le colis qui paie, jamais l'expéditeur.
    final cashOnDelivery = shoppingCashOnDelivery(bid);
    final isMobileMoney = bid.paymentMethod == BidPaymentMethod.mobileMoney;

    late final String topLabel;
    late final Color amountColor;
    // Seul l'encaissement en espèces reformule le montant ; les autres états
    // ne diffèrent que par le libellé, la couleur et la pastille.
    var amountText = amount;
    String? note;
    _Pill? pill;

    // Le statut du colis prime sur l'espèces pour un colis clos sans livraison
    // (refusé, annulé, absent, expiré, colis refusé) : rien ne sera encaissé.
    // COMPLETED / DELIVERED restent « VOUS ENCAISSEZ ».
    if (isCash && !_cancelled.contains(bid.status)) {
      // « À encaisser à la livraison » tant que l'argent n'est pas remis ;
      // livré, « Vous encaissez » comme un colis ordinaire.
      topLabel = cashOnDelivery && !_terminal.contains(bid.status)
          ? l.shoppingCashGainTopLabel
          : l.bidDetailGainCashTopLabel;
      final net = travelerNetAmount(bid);
      final gross = travelerCashGrossAmount(bid);
      final commission = (net != null && gross != null) ? gross - net : null;
      // L'expéditeur remet le brut ; la commission part à part. Sans brut
      // distinct du net (ancien back), on garde l'affichage historique.
      if (gross != null && commission != null && commission > 0.004) {
        amountText = l.bidDetailGainCashAmount(
          formatPriceIn(gross, bid.currency),
        );
        // Prix accepté, frais pas encore avancés (`PENDING`) : jamais « que
        // vous avez avancés ».
        note = cashOnDelivery && bid.status == 'PENDING'
            ? l.tripGainCashNote
            : cashOnDelivery
            ? l.shoppingCashGainNote(
                formatPriceIn(net!, bid.currency),
                formatPriceIn(commission, bid.currency),
              )
            : l.bidDetailGainCashGrossDetail(
                formatPriceIn(commission, bid.currency),
                formatPriceIn(net!, bid.currency),
              );
      } else {
        amountText = l.bidDetailGainCashAmount(amount);
        note = cashOnDelivery ? l.tripGainCashNote : l.bidDetailGainCashNote;
      }
      amountColor = cs.onSurface;
      pill = _Pill(
        label: l.bidDetailGainCashPill,
        fg: cs.onSurface,
        bg: cs.surfaceContainerHighest,
      );
    } else if (isMobileMoney && _terminal.contains(bid.status)) {
      // Un paiement mobile money était présenté comme un encaissement en
      // espèces : le voyageur est versé sur son compte mobile money, la
      // commission déjà déduite.
      topLabel = l.bidDetailGainReceivedTopLabel;
      amountColor = cs.success;
      note = l.bidDetailGainMobileMoneyPaidNote;
      pill = _Pill(
        label: l.bidDetailGainPaidPill,
        fg: cs.success,
        bg: cs.success.withValues(alpha: 0.12),
      );
    } else if (isMobileMoney && !_cancelled.contains(bid.status)) {
      topLabel = l.bidDetailGainReceivingTopLabel;
      amountColor = cs.onSurface;
      note = l.bidDetailGainMobileMoneyPendingNote;
      pill = _Pill(
        label: l.bidDetailGainMobileMoneyPill,
        fg: cs.primary,
        bg: cs.primary.withValues(alpha: 0.10),
      );
    } else if (_terminal.contains(bid.status)) {
      topLabel = l.bidDetailGainReceivedTopLabel;
      amountColor = cs.success;
      pill = _Pill(
        label: l.bidDetailGainReceivedPill,
        fg: cs.success,
        bg: cs.success.withValues(alpha: 0.12),
      );
    } else if (_cancelled.contains(bid.status)) {
      topLabel = l.bidDetailGainCancelledTopLabel;
      amountColor = cs.onSurfaceVariant;
      note = l.bidDetailGainCancelledNote;
    } else {
      topLabel = l.bidDetailGainReceivingTopLabel;
      amountColor = cs.onSurface;
      note = l.bidDetailGainEscrowedNote;
      pill = _Pill(
        label: l.bidDetailGainEscrowedPill,
        fg: cs.primary,
        bg: cs.primary.withValues(alpha: 0.10),
      );
    }

    return Container(
      padding: const EdgeInsets.all(DonySpacing.base),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topLabel,
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: DonySpacing.xs),
                // FittedBox scaleDown : le montant (ex. « 1250.00 € en
                // espèces ») reste sur une ligne et rétrécit au lieu de
                // wrapper quand le _Pill comprime la colonne ou à textScale
                // élevé — préserve la hiérarchie visuelle de la carte.
                // Montant à encaisser à la livraison : masqué du replay.
                DonyReplayMask(
                  enabled: cashOnDelivery,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amountText,
                      maxLines: 1,
                      style: tt.titleLarge?.copyWith(
                        color: amountColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: DonySpacing.xs),
                  DonyReplayMask(
                    enabled: cashOnDelivery,
                    child: Text(
                      note,
                      key: const Key('traveler-gain-note'),
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (pill != null) ...[const SizedBox(width: DonySpacing.sm), pill],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  const _Pill({required this.label, required this.fg, required this.bg});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        style: tt.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}
