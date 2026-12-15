import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/commission_calculator.dart';
import 'package:dony/core/pricing/commission_pricing.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';

/// Prix payé par l'expéditeur au tarif du voyageur pour [weightKg] kilos,
/// FRAIS DE SERVICE INCLUS, arrondi à l'unité mineure de la devise du trajet :
/// ce que le back lit dans `proposedTotalEur` (le brut). Même calcul que le
/// formulaire « Faire une demande » (`_localSenderTotal`) :
/// - grille de commission en vigueur : net = `pricePerKg × poids` en décimal
///   exact, arrondi HALF_UP comme le back, puis frais de la grille sur ce net
///   (palier, minimum de la devise), `senderPriceForNet(net).gross` ;
/// - sans grille : taux unique historique sur le net (`flatRateGross`).
///
/// Nul sans prix au kilo du voyageur (net masqué, trajet sans tarif au kilo)
/// ou sans poids.
double? shoppingProposalSuggestedTotal(
  AnnouncementModel trip,
  double weightKg,
) {
  final price = trip.pricePerKg;
  if (price == null || price <= 0 || weightKg <= 0) return null;
  final currency = SupportedCurrency.fromCodeOrDefault(trip.currency);
  final double gross;
  if (commissionGridActive) {
    final net = exactProductHalfUp(weightKg, price, currency.minorUnit);
    gross = senderPriceForNet(net, trip.currency).gross;
  } else {
    gross = flatRateGross(weightKg * price);
  }
  return _roundToMinor(gross, currency.minorUnit);
}

/// Tarif au kilo du voyageur affiché à l'expéditeur pour [weightKg] kilos,
/// frais de service inclus : le total de [shoppingProposalSuggestedTotal]
/// divisé par le poids, comme le prix au kilo de l'écran 1 du formulaire
/// classique (`_perKgLabel`). Sous grille, le minimum de frais pèse plus sur
/// un petit poids : le tarif au kilo suit donc le poids choisi.
double? shoppingProposalPricePerKg(AnnouncementModel trip, double weightKg) {
  final total = shoppingProposalSuggestedTotal(trip, weightKg);
  return total == null ? null : total / weightKg;
}

double _roundToMinor(double value, int minorUnit) {
  var factor = 1;
  for (var i = 0; i < minorUnit; i++) {
    factor *= 10;
  }
  return (value * factor).round() / factor;
}
