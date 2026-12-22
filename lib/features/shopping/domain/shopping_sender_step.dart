import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';

/// Où en est un achat en ligne, dit sous les trois étapes de l'en-tête de la
/// fiche (`ShoppingStepsHeader`) : « Le voyageur répond », « À vous de régler
/// le transport », « Reporté », « Problème signalé »…
enum ShoppingSenderTitle {
  travelerReplies,
  travelerConfirms,
  payTransport,
  orderAtStore,
  orderSaved,
  problem,
  deferred,
  received,
  onTheWayToYou,
  onTheWayToRecipient,
}

/// Cran du colis (de 2 à 6, l'échelle ci-dessous) et titre de l'en-tête.
/// L'en-tête affiché n'a que trois étapes : `shoppingJourneyOf` les en
/// déduit.
typedef ShoppingSenderProgress = ({int step, ShoppingSenderTitle title});

/// Statuts où la demande attend encore la réponse du voyageur.
const _awaitingTraveler = {'NEGOTIATING', 'PENDING', 'PAYMENT_ESCROWED'};

/// Cran d'un achat en ligne vu par l'expéditeur, ou `null` (pas
/// d'en-tête) : colis ordinaire, statut hors du parcours (annulé, refusé,
/// expiré…), ou colis arrivé ou livré.
///
/// Le cran suit la frise du billet (`shoppingParcelStepFor`) avec deux
/// crans d'avance, le panier et la réponse du voyageur : 3 ↔ « À commander »,
/// 4 ↔ « Commandé », 5 ↔ « Reçu », 6 ↔ « En route ».
///
/// - 2 : demande envoyée, le voyageur n'a pas encore répondu ; ou il a
///   accepté et c'est à l'expéditeur de payer le transport
///   (`AWAITING_PAYMENT`, titre [ShoppingSenderTitle.payTransport]) ; ou le
///   prix est accepté en espèces à la livraison et le voyageur doit encore
///   confirmer le colis en réglant les frais de service (`PENDING`, titre
///   [ShoppingSenderTitle.travelerConfirms]) : rien à payer, rien à
///   commander ;
/// - 3 : le voyageur a accepté, aucune commande enregistrée ;
/// - 4 : commande enregistrée, colis pas encore reçu ;
/// - 5 : reçu par le voyageur (fiche `RECEIVED` / `RECEIVED_DEFERRED`, ou
///   colis remis avant le départ du trajet) ;
/// - 6 : en route (remis et trajet parti, ou en transit), « vers vous » si
///   l'expéditeur est lui-même le destinataire, sinon « vers votre
///   destinataire ».
///
/// Arrivé, livré ou clos (`ARRIVED`, `COMPLETED`, `DELIVERED`) : pas
/// d'en-tête, la frise du billet dit déjà « Arrivé » ou « Livraison » ; un
/// « en route » au-dessus la contredirait.
///
/// Colis reporté (`DEFERRED` / `RECEIVED_DEFERRED`) : même étape que la
/// frise (3 sans commande, 4 avec, 5 reçu), titre « Reporté » comme le tampon
/// du billet. Problème signalé à la réception (`PROBLEM`) : 4, titre
/// « Problème signalé », avec ou sans commande : le colis est arrivé chez le
/// voyageur et les commandes sont gelées, jamais l'ordre de commander (la
/// frise, elle, reste sur la commande, « À commander » ou « Commandé »).
ShoppingSenderProgress? shoppingSenderProgress(BidModel bid) {
  if (!bid.isShopping) return null;
  final status = bid.status;
  if (shoppingCashAgreementPending(bid)) {
    return (step: 2, title: ShoppingSenderTitle.travelerConfirms);
  }
  if (_awaitingTraveler.contains(status)) {
    return (step: 2, title: ShoppingSenderTitle.travelerReplies);
  }
  switch (status) {
    case 'AWAITING_PAYMENT':
      return (step: 2, title: ShoppingSenderTitle.payTransport);
    case 'ACCEPTED':
      final shopping = bid.shopping;
      if (shopping == null) {
        return (step: 3, title: ShoppingSenderTitle.orderAtStore);
      }
      final ordered = shopping.orders.isNotEmpty;
      return switch (shopping.state) {
        ShoppingState.received => (
          step: 5,
          title: ShoppingSenderTitle.received,
        ),
        ShoppingState.receivedDeferred => (
          step: 5,
          title: ShoppingSenderTitle.deferred,
        ),
        ShoppingState.deferred => (
          step: ordered ? 4 : 3,
          title: ShoppingSenderTitle.deferred,
        ),
        ShoppingState.problem => (step: 4, title: ShoppingSenderTitle.problem),
        _ =>
          ordered
              ? (step: 4, title: ShoppingSenderTitle.orderSaved)
              : (step: 3, title: ShoppingSenderTitle.orderAtStore),
      };
    case 'HANDED_OVER' when !bid.hasDeparted:
      return (step: 5, title: ShoppingSenderTitle.received);
    case 'HANDED_OVER' || 'IN_TRANSIT':
      return (
        step: 6,
        title: bid.recipientIsSender
            ? ShoppingSenderTitle.onTheWayToYou
            : ShoppingSenderTitle.onTheWayToRecipient,
      );
    default:
      return null;
  }
}

/// Cran du colis ([shoppingSenderProgress]), ou `0` sans en-tête.
int shoppingSenderStep(BidModel bid) => shoppingSenderProgress(bid)?.step ?? 0;

/// Achat en ligne qui attend sa commande chez le marchand : accepté par le
/// voyageur, aucune commande enregistrée, commandes encore modifiables, ni
/// reçu, ni problème signalé, ni reporté (étape « À commander »).
///
/// Règle du rappel de commande de la fiche et de la carte du bas du site
/// marchand : un colis ordinaire n'y répond jamais.
bool shoppingAwaitsOrder(BidModel bid) =>
    (bid.shopping?.orders.isEmpty ?? false) &&
    shoppingSenderProgress(bid)?.title == ShoppingSenderTitle.orderAtStore &&
    shoppingOrdersEditable(bid);
