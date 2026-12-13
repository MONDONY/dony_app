import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';

/// Nombre d'étapes du parcours d'un achat en ligne vu par l'expéditeur :
/// Votre panier, Le voyageur répond, Commandez chez le marchand, Commande
/// enregistrée, Reçu par le voyageur, En route vers vous.
const int kShoppingSenderSteps = 6;

/// Étape « Votre panier » : la demande est encore en cours de création, il
/// n'y a pas de colis (écran de création).
const int kShoppingSenderStepCart = 1;

/// Statuts où la demande attend encore l'accord du voyageur.
const _awaitingTraveler = {
  'NEGOTIATING',
  'PENDING',
  'AWAITING_PAYMENT',
  'PAYMENT_ESCROWED',
};

/// Étape du parcours d'un achat en ligne vu par l'expéditeur, de 2 à
/// [kShoppingSenderSteps] (l'étape 1, le panier, n'existe qu'à la création),
/// ou `0` : colis ordinaire, ou statut hors du parcours (annulé, refusé,
/// expiré…), donc pas d'en-tête.
///
/// - 2 : demande envoyée, le voyageur n'a pas encore accepté ;
/// - 3 : le voyageur a accepté, aucune commande enregistrée (fiche « [Prénom]
///   a accepté », caisse du marchand, rappel de commande) ;
/// - 4 : commande enregistrée, colis pas encore reçu ;
/// - 5 : reçu par le voyageur (fiche `RECEIVED` / `RECEIVED_DEFERRED`, ou
///   colis remis avant le départ du trajet) ;
/// - 6 : en route, arrivé ou livré.
///
/// Un colis reporté reste à l'étape 4 (pas encore reçu) ou 5 (reçu), avec le
/// libellé « Reporté » ([shoppingSenderDeferred]). Un colis remis dont le
/// trajet est parti est déjà « en route » (6), comme la frise de la fiche.
int shoppingSenderStep(BidModel bid) {
  if (!bid.isShopping) return 0;
  final status = bid.status;
  if (_awaitingTraveler.contains(status)) return 2;
  switch (status) {
    case 'ACCEPTED':
      final shopping = bid.shopping;
      if (shopping == null) return 3;
      return switch (shopping.state) {
        ShoppingState.received || ShoppingState.receivedDeferred => 5,
        ShoppingState.deferred => 4,
        _ => shopping.orders.isEmpty ? 3 : 4,
      };
    case 'HANDED_OVER' when !bid.hasDeparted:
      return 5;
    case 'HANDED_OVER' ||
        'IN_TRANSIT' ||
        'ARRIVED' ||
        'COMPLETED' ||
        'DELIVERED':
      return 6;
    default:
      return 0;
  }
}

/// Achat en ligne reporté à un prochain trajet (reçu ou non avant le départ) :
/// l'en-tête d'étapes dit « Reporté » au lieu du titre de l'étape.
bool shoppingSenderDeferred(BidModel bid) {
  final state = bid.shopping?.state;
  return bid.isShopping &&
      bid.status == 'ACCEPTED' &&
      (state == ShoppingState.deferred ||
          state == ShoppingState.receivedDeferred);
}
