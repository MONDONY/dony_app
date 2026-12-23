import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Prénom du voyageur en début de phrase, « Le voyageur » sans prénom.
String shoppingTravelerStart(AppLocalizations l, BidModel bid) {
  final first = firstNameOf(bid.travelerName);
  return first.isEmpty ? l.shoppingTravelerFallback : first;
}

/// Prénom du voyageur en milieu de phrase, « le voyageur » sans prénom.
String shoppingTravelerMid(AppLocalizations l, BidModel bid) {
  final first = firstNameOf(bid.travelerName);
  return first.isEmpty ? l.shoppingTravelerFallbackMid : first;
}

/// Prénom de l'expéditeur en début de phrase, « L'expéditeur » sans prénom.
String shoppingSenderStart(AppLocalizations l, BidModel bid) {
  final first = firstNameOf(bid.senderName);
  return first.isEmpty ? l.shoppingSenderFallback : first;
}

/// Prénom de l'expéditeur en milieu de phrase, « l'expéditeur » sans prénom.
String shoppingSenderMid(AppLocalizations l, BidModel bid) {
  final first = firstNameOf(bid.senderName);
  return first.isEmpty ? l.shoppingSenderFallbackMid : first;
}

/// Poids au dixième, sans unité, à la langue de [l] : « 2,0 », « 0,5 ».
/// Le compteur de la réception avance par 0,5 kg : une décimale toujours.
String shoppingKgValue(AppLocalizations l, double kg) =>
    NumberFormat('0.0', l.localeName).format(kg);

/// Poids au dixième avec son unité : « 2,0 kg ».
String shoppingKg(AppLocalizations l, double kg) =>
    '${shoppingKgValue(l, kg)} kg';

/// Date courte d'un achat en ligne : « mar. 15 déc. ».
String shoppingDayLabel(AppLocalizations l, DateTime date) =>
    DateFormat('EEE d MMM', l.localeName).format(date);

/// Jour d'une livraison attendue, partout où le texte dit « vers le »
/// (« 22 déc. », « Dec 22 ») : sans jour de la semaine, la date n'est qu'une
/// estimation, et mois abrégé pour que la ligne tienne à 360 dp. Aussi le
/// départ posé à côté d'elle (voyageurs, proposition).
String shoppingEstimatedDayLabel(AppLocalizations l, DateTime date) =>
    DateFormat.MMMd(l.localeName).format(date);

/// Bouton qui envoie une liste vers un voyageur : « Réserver » quand il est
/// déjà choisi sur l'accueil Shopping, « Trouver un voyageur » sinon.
String shoppingReserveLabel(AppLocalizations l) =>
    ShoppingTripChoiceStore.value == null
    ? l.shoppingFindTraveler
    : l.shoppingSelectionReserve;

/// Libellé du tampon d'un achat en ligne.
String shoppingStampLabel(AppLocalizations l, ShoppingStamp stamp) =>
    switch (stamp) {
      ShoppingStamp.toOrder => l.shoppingStepToOrder,
      ShoppingStamp.ordered => l.shoppingStepOrdered,
      ShoppingStamp.received => l.shoppingStampReceived,
      ShoppingStamp.deferred => l.shoppingStampDeferred,
      ShoppingStamp.problem => l.shoppingStampProblem,
    };

/// Couleur du tampon : bleu tant que tout suit son cours, orange pour un
/// report, rouge pour un problème.
Color shoppingStampColor(ColorScheme cs, ShoppingStamp stamp) =>
    switch (stamp) {
      ShoppingStamp.toOrder ||
      ShoppingStamp.ordered ||
      ShoppingStamp.received => cs.primary,
      ShoppingStamp.deferred => cs.warning,
      ShoppingStamp.problem => cs.error,
    };

/// Libellés des six étapes de la frise d'un achat en ligne. La troisième
/// nomme le voyageur côté expéditeur (« Reçu par Moussa »), le lecteur côté
/// voyageur (« Reçu par vous »).
List<String> shoppingStepperLabels(
  AppLocalizations l,
  BidModel bid, {
  required bool isSender,
}) => [
  l.shoppingStepToOrder,
  l.shoppingStepOrdered,
  isSender
      ? l.shoppingReceptionTitle(shoppingTravelerMid(l, bid))
      : l.shoppingStepReceivedByYou,
  l.shipmentStepperOnTheWayLabel,
  l.shipmentStepperArrivedLabel,
  l.shipmentStepperDeliveryLabel,
];

/// Phrase sous le tampon d'un achat en ligne, ou `null` quand celle du colis
/// ordinaire convient (en route, arrivé, livré).
String? shoppingStepLine(
  AppLocalizations l,
  BidModel bid, {
  required bool isSender,
}) {
  final stamp = shoppingStampFor(bid);
  if (stamp == null) return null;
  final shopping = bid.shopping;
  final merchant = (shopping?.merchantName.trim().isNotEmpty ?? false)
      ? shopping!.merchantName.trim()
      : l.shoppingMerchantFallback;
  final traveler = shoppingTravelerStart(l, bid);
  final travelerMid = shoppingTravelerMid(l, bid);
  final arrival = shopping == null ? null : shoppingExpectedArrival(shopping);
  final day = arrival == null ? null : shoppingEstimatedDayLabel(l, arrival);
  final deferredReceived = shopping?.state == ShoppingState.receivedDeferred;
  if (isSender) {
    return switch (stamp) {
      ShoppingStamp.toOrder => l.shoppingLineToOrder(traveler, merchant),
      ShoppingStamp.ordered =>
        day == null
            ? l.shoppingLineOrdered(travelerMid)
            : l.shoppingLineOrderedOn(travelerMid, day),
      ShoppingStamp.received => l.shoppingLineReceived(traveler),
      ShoppingStamp.deferred =>
        deferredReceived
            ? l.shoppingLineReceivedDeferred(travelerMid)
            : l.shoppingLineDeferred,
      ShoppingStamp.problem => l.shoppingLineProblem(traveler),
    };
  }
  final first = firstNameOf(bid.senderName);
  final sender = first.isEmpty ? l.shoppingSenderFallback : first;
  return switch (stamp) {
    ShoppingStamp.toOrder => l.shoppingLineToOrderTraveler(sender, merchant),
    ShoppingStamp.ordered =>
      day == null
          ? l.shoppingLineOrderedTraveler
          : l.shoppingLineOrderedOnTraveler(day),
    ShoppingStamp.received => l.shoppingLineReceivedTraveler,
    ShoppingStamp.deferred =>
      deferredReceived
          ? l.shoppingLineReceivedDeferredTraveler
          : l.shoppingLineDeferred,
    ShoppingStamp.problem => l.shoppingLineProblemTraveler,
  };
}

/// Motif d'un problème signalé à la réception.
String shoppingProblemReasonLabel(
  AppLocalizations l,
  ShoppingProblemReason reason,
) => switch (reason) {
  ShoppingProblemReason.forbiddenContent => l.shoppingProblemForbiddenContent,
  ShoppingProblemReason.missingOrDifferent =>
    l.shoppingProblemMissingOrDifferent,
  ShoppingProblemReason.damaged => l.shoppingProblemDamaged,
  ShoppingProblemReason.other => l.shoppingProblemOther,
};
