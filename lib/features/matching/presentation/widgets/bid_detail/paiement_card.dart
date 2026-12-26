import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/money_breakdown_card.dart';
import 'package:dony/features/matching/presentation/widgets/detail_card.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/models/payment_status.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Carte « Paiement » (vue expéditeur).
///
/// Affiche l'état du paiement selon la méthode ([BidPaymentMethod]) et le
/// statut du bid.
///
/// — Stripe (le statut du colis prime sur celui du paiement) :
///   • COMPLETED / DELIVERED → montant libéré au voyageur (check vert)
///   • CANCELLED / REJECTED / NO_SHOW / EXPIRED / PARCEL_REFUSED → remboursé
///     (montant réellement remboursé du paiement s'il est connu, frais
///     d'annulation déduits ; sinon le total payé)
///   • paiement [PaymentStatus.failed] → « Paiement échoué » (rouge)
///   • AWAITING_PAYMENT → montant à régler (rien n'est encore payé)
///   • sinon → séquestré, libéré à la livraison (lock)
///
/// — Mobile Money (pawaPay) : séquestré par Yadony jusqu'à la livraison,
///   comme Stripe, mais avec un badge dédié (pas de détail par statut) ;
///   « à régler » tant que le colis est en AWAITING_PAYMENT.
///
/// [existingPayment] : paiement lu par l'écran (null tant qu'il n'est pas lu
/// ou absent) ; sans lui, la carte se fonde sur le seul statut du colis.
///
/// — Cash / Wave / Orange Money : paiement en personne à la remise ; une
///   commande en ligne en espèces se paie à la livraison, par la personne
///   qui reçoit le colis (montant masqué du replay).
class PaiementCard extends StatelessWidget {
  final BidModel bid;
  final PaymentModel? existingPayment;

  /// Faux : le contenu seul, dans une feuille qui porte déjà le titre.
  final bool framed;

  const PaiementCard({
    super.key,
    required this.bid,
    this.existingPayment,
    this.framed = true,
  });

  static const _terminalStatuses = {'COMPLETED', 'DELIVERED'};

  /// Statuts où le paiement carte de l'expéditeur lui est rendu (en entier,
  /// ou moins des frais d'annulation retenus).
  static const cancelledStatuses = {
    'CANCELLED',
    'REJECTED',
    'NO_SHOW',
    'EXPIRED',
    'PARCEL_REFUSED',
  };

  static const _awaitingPaymentStatus = 'AWAITING_PAYMENT';

  @override
  Widget build(BuildContext context) {
    // Colis modifié : le serveur additionne les transactions.
    if (bid.moneyBreakdown != null) {
      return MoneyBreakdownCard(bid: bid, isSender: true, framed: framed);
    }
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    // senderLabel : ce que paie l'expéditeur (brut séquestré/remboursé, ou net
    // en cash), supplément payé compris. On n'affiche jamais le net du
    // voyageur à l'expéditeur.
    final senderLabel = _fmt(
      bid.totalSenderAmountWithSupplementEur ??
          bid.totalSenderAmountEur ??
          bid.totalAmountEur,
      bid.currency,
    );

    Widget body;

    if (bid.paymentMethod == BidPaymentMethod.stripe) {
      body = _stripeBody(context, cs, tt, senderLabel);
    } else if (bid.paymentMethod == BidPaymentMethod.mobileMoney) {
      final retained = _mobileMoneyRetainedRefund();
      if (retained != null) {
        // Colis annulé avec des frais d'annulation retenus : le dépôt n'est
        // pas rendu en entier, on dit ce qui l'est vraiment.
        body = _refundedRow(
          cs,
          tt,
          l.bidDetailAmountRefundedLabel(
            _fmt(retained, existingPayment!.currency),
          ),
        );
      } else {
        // Mobile money (pawaPay) — séquestré par Yadony comme Stripe, mais
        // sans le détail par statut (pas de distinction libéré/remboursé).
        body = Row(
          children: [
            DonyIcon('smartphone', color: cs.primary, size: 20),
            const SizedBox(width: DonySpacing.sm),
            Expanded(
              child: Text(
                bid.status == _awaitingPaymentStatus
                    ? l.bidDetailPaymentToPayLabel(senderLabel)
                    : l.bidDetailMobileMoneySecuredLabel(senderLabel),
                style: tt.bodySmall?.copyWith(color: cs.onSurface),
              ),
            ),
            const SizedBox(width: DonySpacing.sm),
            DonyBadge(label: l.bidDetailMobileMoneyBadge),
          ],
        );
      }
    } else {
      // Cash / Wave / Orange Money — règlement en personne (net voyageur)
      final cashOnDelivery = shoppingCashOnDelivery(bid);
      body = Row(
        children: [
          DonyIcon('banknote', color: cs.warning, size: 20),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: DonyReplayMask(
              enabled: cashOnDelivery,
              child: Text(
                cashOnDelivery
                    ? l.shoppingCashAtDeliveryAmount(senderLabel)
                    : l.bidDetailCashAtDropoffAmountLabel(senderLabel),
                style: tt.bodySmall?.copyWith(color: cs.onSurface),
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          DonyBadge(label: l.bidDetailCashBadge, type: DonyBadgeType.warning),
        ],
      );
    }

    if (!framed) return body;
    return DetailCard(title: l.bidDetailPaymentCardTitle, child: body);
  }

  /// Montant réellement remboursé d'un colis mobile money annulé dont une
  /// partie du dépôt a été retenue (`refundedAmount` strictement sous le
  /// total payé, même lecture `GET /payments/bid/{bidId}` que la carte).
  /// `null` : affichage d'avant (autre statut, champ absent, rendu en entier).
  double? _mobileMoneyRetainedRefund() {
    final payment = existingPayment;
    final refunded = payment?.refundedAmount;
    if (payment == null || refunded == null) return null;
    if (!cancelledStatuses.contains(bid.status)) return null;
    return refunded < payment.amount ? refunded : null;
  }

  Widget _refundedRow(ColorScheme cs, TextTheme tt, String text) => Row(
    children: [
      DonyIcon('refresh-cw', color: cs.onSurfaceVariant, size: 20),
      const SizedBox(width: DonySpacing.sm),
      Expanded(
        child: Text(
          text,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ),
    ],
  );

  Widget _stripeBody(
    BuildContext context,
    ColorScheme cs,
    TextTheme tt,
    String senderLabel,
  ) {
    final status = bid.status;
    final l = context.l10n;

    if (_terminalStatuses.contains(status)) {
      // Affiché à l'expéditeur : son paiement (brut) a été libéré. On ne
      // montre jamais le net que touche le voyageur.
      return Row(
        children: [
          DonyIcon('circle-check', color: cs.success, size: 20),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              l.bidDetailPaymentReleasedLabel,
              style: tt.bodySmall?.copyWith(color: cs.success),
            ),
          ),
        ],
      );
    }

    if (cancelledStatuses.contains(status)) {
      // L'expéditeur récupère ce qu'il a payé = net + commission, moins les
      // frais d'annulation retenus : le montant réellement remboursé du
      // paiement (`refundedAmount`, dans sa devise) quand le serveur le
      // donne ; sinon (back antérieur, rien encore remboursé) le total payé.
      final refunded = existingPayment?.refundedAmount;
      final refundedLabel = refunded != null
          ? _fmt(refunded, existingPayment!.currency)
          : senderLabel;
      return _refundedRow(
        cs,
        tt,
        l.bidDetailAmountRefundedLabel(refundedLabel),
      );
    }

    // Colis encore en cours mais paiement refusé : on ne rassure pas à tort.
    if (existingPayment?.status == PaymentStatus.failed) {
      return Row(
        children: [
          DonyIcon('circle-alert', color: cs.error, size: 20),
          const SizedBox(width: DonySpacing.sm),
          Expanded(
            child: Text(
              l.bidDetailPaymentFailedLabel,
              style: tt.bodySmall?.copyWith(color: cs.error),
            ),
          ),
        ],
      );
    }

    // Rien n'est payé : le montant est à régler, pas séquestré.
    // Sinon — en séquestre : montant payé par l'expéditeur (net + commission).
    return Row(
      children: [
        DonyIcon('lock', color: cs.primary, size: 20),
        const SizedBox(width: DonySpacing.sm),
        Expanded(
          child: Text(
            status == _awaitingPaymentStatus
                ? l.bidDetailPaymentToPayLabel(senderLabel)
                : l.bidDetailEscrowedUntilDeliveryLabel(senderLabel),
            style: tt.bodySmall?.copyWith(color: cs.onSurface),
          ),
        ),
      ],
    );
  }

  static String _fmt(double? v, String currency) =>
      v != null ? formatPriceIn(v, currency) : '-';
}
