import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show shoppingUrlAuthorityHasAt;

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
/// est trop proche.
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

/// Longueur maximale d'un lien de panier acceptée par le back.
const int kShoppingCartUrlMaxLength = 500;

/// Lien de panier recevable : `https`, hôte non vide, sans espace, sans
/// identifiant avant l'hôte (`user:pass@`, ou un `@` seul), 500 caractères
/// au plus (règle du back : 422 `shopping-invalid-cart-url`).
///
/// Sert aussi à l'affichage des liens d'un colis (suivi des commandes, lien
/// d'un article saisi à la main) : un lien à identifiants peut faire lire un autre
/// site que celui affiché, il n'est jamais montré.
bool isValidShoppingCartUrl(String raw) {
  final url = raw.trim();
  if (url.isEmpty || url.length > kShoppingCartUrlMaxLength) return false;
  if (RegExp(r'\s').hasMatch(url)) return false;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
  return uri.userInfo.isEmpty && !shoppingUrlAuthorityHasAt(url);
}
