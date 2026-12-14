import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:flutter/foundation.dart';

/// Pourquoi un trajet ne peut pas recevoir un achat en ligne, dans l'ordre où
/// la règle les vérifie.
enum ShoppingIneligibleReason {
  /// Fonction éteinte côté back (`GET /config/shopping-enabled`).
  flagOff,

  /// Le trajet n'est pas en avion (le back refuse : 422 `shopping-air-only`).
  notPlane,

  /// Le trajet ne propose ni la carte ni le Mobile Money : au lot 1, l'app ne
  /// propose pas les espèces pour un achat en ligne (pas de remise en main
  /// propre au départ, donc aucun moment pour régler).
  cardUnavailable,

  /// Le départ est trop proche : aucune date de livraison ne tient dans la
  /// fenêtre `[aujourd'hui, départ - minDaysBeforeDeparture]`.
  tooLate,
}

/// Le trajet peut-il recevoir un achat en ligne, et sinon pourquoi.
@immutable
class ShoppingEligibility {
  const ShoppingEligibility.eligible() : eligible = true, reason = null;

  const ShoppingEligibility.ineligible(ShoppingIneligibleReason this.reason)
    : eligible = false;

  final bool eligible;

  /// Nul quand [eligible] est vrai.
  final ShoppingIneligibleReason? reason;

  @override
  bool operator ==(Object other) =>
      other is ShoppingEligibility &&
      other.eligible == eligible &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(eligible, reason);

  @override
  String toString() => 'ShoppingEligibility($eligible, $reason)';
}

/// Plafond du délai minimal lu dans la configuration. Au-delà, aucun trajet
/// réel n'est éligible de toute façon ; la borne évite seulement de calculer
/// une date hors des limites de `DateTime`.
const int kShoppingMinDaysCap = 3650;

/// Délai minimal entre la livraison du marchand et le départ, borné à l'usage
/// : une valeur négative servie par le back (ou un réglage erroné) vaut 0,
/// jamais un départ passé accepté. La configuration elle-même reste telle
/// que lue ([ShoppingConfig]).
int shoppingMinDaysBeforeDeparture(ShoppingConfig cfg) =>
    cfg.minDaysBeforeDeparture.clamp(0, kShoppingMinDaysCap);

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Dernière date de livraison acceptable : jour du départ moins le délai
/// minimal. Le jour du départ est celui que sert le back (date seule, ou
/// instant UTC lu dans ses champs UTC), l'heure ne compte pas.
DateTime shoppingLatestDeliveryDate(
  AnnouncementModel trip,
  ShoppingConfig cfg,
) {
  final departure = trip.departureDate;
  return DateTime(
    departure.year,
    departure.month,
    departure.day - shoppingMinDaysBeforeDeparture(cfg),
  );
}

/// Fenêtre du sélecteur de date de livraison : d'aujourd'hui à
/// [shoppingLatestDeliveryDate]. Vide (`last` avant `first`) quand le trajet
/// est trop proche, ce que [shoppingEligibilityFor] signale par
/// [ShoppingIneligibleReason.tooLate].
({DateTime first, DateTime last}) shoppingDeliveryWindow(
  AnnouncementModel trip,
  ShoppingConfig cfg, {
  DateTime? today,
}) => (
  first: _day(today ?? DateTime.now()),
  last: shoppingLatestDeliveryDate(trip, cfg),
);

/// Moyens de paiement du transport proposés pour un achat en ligne : ceux du
/// parcours habituel (carte hors zone CFA, Mobile Money en zone CFA, comme le
/// récapitulatif), sans les espèces. Ordre du récapitulatif.
List<BidPaymentMethod> shoppingTransportMethods(AnnouncementModel trip) {
  final accepted = trip.acceptedPaymentMethods;
  return [
    for (final m in const [
      BidPaymentMethod.stripe,
      BidPaymentMethod.mobileMoney,
    ])
      if (accepted.contains(m) && m.isAllowedIn(trip.currency)) m,
  ];
}

/// Règle du contrat (déduite côté app, aucun champ back) : drapeau allumé,
/// trajet en avion, un moyen de paiement en ligne, et une date de livraison
/// possible entre aujourd'hui et le départ moins le délai minimal. Le back
/// reste juge (magasin de départ, date réelle) ; [today] sert aux tests.
ShoppingEligibility shoppingEligibilityFor(
  AnnouncementModel trip,
  ShoppingConfig cfg, {
  DateTime? today,
}) {
  if (!cfg.enabled) {
    return const ShoppingEligibility.ineligible(
      ShoppingIneligibleReason.flagOff,
    );
  }
  if (trip.transportMode != TransportMode.plane) {
    return const ShoppingEligibility.ineligible(
      ShoppingIneligibleReason.notPlane,
    );
  }
  if (shoppingTransportMethods(trip).isEmpty) {
    return const ShoppingEligibility.ineligible(
      ShoppingIneligibleReason.cardUnavailable,
    );
  }
  final window = shoppingDeliveryWindow(trip, cfg, today: today);
  if (window.last.isBefore(window.first)) {
    return const ShoppingEligibility.ineligible(
      ShoppingIneligibleReason.tooLate,
    );
  }
  return const ShoppingEligibility.eligible();
}

/// Longueur maximale d'un lien de panier acceptée par le back.
const int kShoppingCartUrlMaxLength = 500;

/// Lien de panier recevable : `https`, hôte non vide, sans espace, sans
/// identifiant avant l'hôte (`user:pass@`, ou un `@` seul), 500 caractères
/// au plus (règle du back : 422 `shopping-invalid-cart-url`).
///
/// Sert aussi à l'affichage des liens d'un colis (panier côté voyageur,
/// suivi des commandes) : un lien à identifiants peut faire lire un autre
/// site que celui affiché, il n'est jamais montré.
bool isValidShoppingCartUrl(String raw) {
  final url = raw.trim();
  if (url.isEmpty || url.length > kShoppingCartUrlMaxLength) return false;
  if (RegExp(r'\s').hasMatch(url)) return false;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
  return uri.userInfo.isEmpty && !_authorityHasAt(url);
}

/// Un `@` dans l'autorité du lien brut : `Uri` oublie un identifiant vide
/// (`https://@zara.com` n'a pas de `userInfo`).
bool _authorityHasAt(String url) {
  final rest = url.substring(url.indexOf('//') + 2);
  final end = rest.indexOf(RegExp('[/?#]'));
  return (end < 0 ? rest : rest.substring(0, end)).contains('@');
}
