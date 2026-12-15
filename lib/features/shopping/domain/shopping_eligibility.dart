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

/// Les espèces à la livraison sont-elles proposées par l'app ? Branché en B5
/// (lot 4), avec l'écran qui dit qui paie et quand : d'ici là, un back qui
/// envoie [ShoppingConfig.cashAllowed] à vrai ne change rien (ni espèces
/// proposées, ni trajets en espèces seules demandés). À remplacer alors par la
/// configuration courante dans `ShoppingProposalCubit.methodsFor` et dans
/// `ShoppingRepository.shoppingTrips` (`includeCash` et repli local).
const bool kShoppingCashOffered = false;

/// Moyens de paiement du transport proposés pour un achat en ligne, parmi ceux
/// du trajet : carte hors zone CFA, Mobile Money en zone CFA (comme le
/// récapitulatif), puis les espèces à la livraison, toujours en dernier et
/// seulement si [cashAllowed] (voir [kShoppingCashOffered]).
List<BidPaymentMethod> shoppingTransportMethods(
  AnnouncementModel trip, {
  required bool cashAllowed,
}) {
  final accepted = trip.acceptedPaymentMethods;
  return [
    for (final m in [
      BidPaymentMethod.stripe,
      BidPaymentMethod.mobileMoney,
      if (cashAllowed) BidPaymentMethod.cash,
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
