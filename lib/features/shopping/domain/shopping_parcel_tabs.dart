import 'package:dony/features/matching/data/models/bid_model.dart';

/// Onglet du colis d'un achat en ligne ; le nom est la valeur de la propriété
/// `tab` de `shopping_parcel_tab_opened` et celle de `?tab=`.
enum ShoppingParcelTab { parcel, discussion }

const _tabbed = {
  'ACCEPTED',
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
};

/// Le colis s'affiche en deux onglets, « Colis » et « Discussion » : achat en
/// ligne accepté, jusqu'à la livraison comprise. Une demande, un colis arrêté
/// et tout colis ordinaire gardent leur fiche.
bool shoppingParcelHasTabs(BidModel bid) =>
    bid.isShopping && _tabbed.contains(bid.status);

/// Onglet demandé par un lien (`/bids/:id?tab=discussion`).
ShoppingParcelTab shoppingParcelTabOf(String? query) =>
    query == ShoppingParcelTab.discussion.name
    ? ShoppingParcelTab.discussion
    : ShoppingParcelTab.parcel;
