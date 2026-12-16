import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Bandeau « Paiement en espèces à la livraison » du fil d'une commande en
/// ligne ([BidNegotiation.isCashOnDelivery]), entre le trajet et le colis,
/// donc lu avant « Accepter » et « Contre-offre ».
///
/// Voyageur : le montant qu'il encaissera, le BRUT frais de service compris
/// (celui de la proposition en cours), « gardez le colis tant que vous
/// n'êtes pas payé » et les frais qu'il avance, compris dans ce montant
/// (brut moins net servi par le back ; sans net, la phrase sans frais).
/// Expéditeur : qui paie, combien, et de prévenir la personne qui reçoit le
/// colis.
///
/// Seulement pendant la discussion (`NEGOTIATING`) et l'accord que le
/// voyageur doit confirmer (`PENDING`) ; rien pour un fil ordinaire, payé
/// en ligne, ou sans montant. Montants sous [DonyReplayMask].
class ShoppingCashNotice extends StatelessWidget {
  const ShoppingCashNotice({super.key, required this.negotiation});

  final BidNegotiation negotiation;

  static const _statuses = {'NEGOTIATING', 'PENDING'};

  static bool shows(BidNegotiation n) =>
      n.isCashOnDelivery &&
      _statuses.contains(n.status) &&
      n.proposedGrossEur > 0;

  @override
  Widget build(BuildContext context) {
    if (!shows(negotiation)) return const SizedBox.shrink();
    final l = context.l10n;
    final currency = negotiation.currency;
    final gross = formatPriceIn(negotiation.proposedGrossEur, currency);
    final String message;
    if (negotiation.isTravelerView) {
      final commission = negotiation.travelerCommission;
      message = commission == null
          ? l.shoppingCashThreadTravelerNoFee(gross)
          : l.shoppingCashThreadTraveler(
              gross,
              formatPriceIn(commission, currency),
            );
    } else {
      message = l.shoppingCashThreadSender(gross);
    }
    return DonyReplayMask(
      child: DonyStatusBanner(
        key: const Key('shopping-cash-notice'),
        type: DonyStatusBannerType.warning,
        iconAsset: 'banknote',
        message: message,
      ),
    );
  }
}
