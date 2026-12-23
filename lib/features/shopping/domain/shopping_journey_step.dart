import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';

/// Les trois étapes d'un achat en ligne, les mêmes sur tous les écrans du
/// Shopping : choisir ses articles, réserver un voyageur, commander chez le
/// marchand.
enum ShoppingJourneyStep { choose, reserve, order }

/// Étape d'un colis achat en ligne, vue par l'expéditeur : l'étape en cours,
/// si tout est fait ([done] : le voyageur a le colis, il ne reste qu'à
/// attendre), et le titre qui dit où l'on en est (« À vous de régler le
/// transport », « Reporté »…).
typedef ShoppingJourney = ({
  ShoppingJourneyStep step,
  bool done,
  ShoppingSenderTitle title,
});

/// Étape de [bid], ou `null` quand aucun en-tête ne s'affiche : mêmes règles
/// que [shoppingSenderProgress] (colis ordinaire, annulé, arrivé…).
///
/// Un colis reporté n'est jamais « fait », même déjà reçu par le voyageur :
/// il n'est pas parti.
ShoppingJourney? shoppingJourneyOf(BidModel bid) {
  final progress = shoppingSenderProgress(bid);
  if (progress == null) return null;
  final (:step, :title) = progress;
  return (
    step: step <= 2 ? ShoppingJourneyStep.reserve : ShoppingJourneyStep.order,
    done: step >= 5 && title != ShoppingSenderTitle.deferred,
    title: title,
  );
}
