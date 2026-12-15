import 'package:dony/core/pricing/dony_pricing.dart' show formatPriceIn;
import 'package:dony/features/matching/data/models/bid_model.dart';

/// Espèces à la livraison : le transport d'un achat en ligne payé en espèces.
/// La personne qui reçoit le colis remet le prix au voyageur à l'arrivée.
///
/// Un colis ordinaire payé en espèces n'y répond jamais : il se règle à la
/// remise, au départ, et garde ses textes.
bool shoppingCashOnDelivery(BidModel bid) =>
    bid.isShopping && bid.paymentMethod == BidPaymentMethod.cash;

/// Prix accepté en espèces, voyageur pas encore engagé : il doit avancer les
/// frais de service pour confirmer le colis. D'ici là, l'expéditeur ne
/// commande rien.
///
/// `PENDING` ne vient que d'un accord de prix pour ces colis : le back refuse
/// l'offre ferme en espèces d'un achat en ligne.
bool shoppingCashAgreementPending(BidModel bid) =>
    shoppingCashOnDelivery(bid) && bid.status == 'PENDING';

/// Montant à remettre au voyageur à la livraison : le prix accordé, frais de
/// service compris, dans la devise du trajet, jamais converti. Nul hors
/// espèces à la livraison, ou si le serveur ne sert pas ce montant (jamais le
/// net ni un total recalculé à la place).
///
/// Montant : ni mesure, ni journal.
String? shoppingCashToCollectLabel(BidModel bid) {
  final gross = bid.totalSenderAmountEur;
  if (gross == null || !shoppingCashOnDelivery(bid)) return null;
  return formatPriceIn(gross, bid.currency);
}
