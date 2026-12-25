import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Prénom de l'autre partie en début de phrase, « Le voyageur » ou
/// « L'expéditeur » sans prénom.
String requestOtherStart(AppLocalizations l, BidNegotiation n) {
  final first = firstNameOf(n.counterpartyName);
  if (first.isNotEmpty) return first;
  return n.isTravelerView
      ? l.shoppingSenderFallback
      : l.shoppingTravelerFallback;
}

/// Prénom de l'autre partie en milieu de phrase.
String requestOtherMid(AppLocalizations l, BidNegotiation n) {
  final first = firstNameOf(n.counterpartyName);
  if (first.isNotEmpty) return first;
  return n.isTravelerView
      ? l.shoppingSenderFallbackMid
      : l.shoppingTravelerFallbackMid;
}

/// Boutique de la demande en milieu de phrase.
String requestMerchant(AppLocalizations l, BidNegotiation n) {
  final name = n.shoppingMerchantName?.trim() ?? '';
  return name.isEmpty ? l.shoppingReserveShop : name;
}

/// Montant dans la devise de la demande.
String requestPrice(BidNegotiation n, double amount) =>
    formatPriceIn(amount, n.currency);

/// Sous le nom de l'autre partie : ce qu'elle fait, ou ce qu'on attend d'elle.
String shoppingRequestSubtitle(
  AppLocalizations l,
  BidNegotiation n,
  ShoppingRequestStage stage, {
  required DateTime now,
}) => switch (stage) {
  ShoppingRequestStage.waiting => _replyBy(l, n, now) ?? l.shoppingDealWaiting,
  ShoppingRequestStage.overdue => l.shoppingDealOverdue,
  ShoppingRequestStage.counterOffer => l.shoppingDealOffers,
  ShoppingRequestStage.toPay => l.shoppingDealAccepted,
  ShoppingRequestStage.cashToConfirm ||
  ShoppingRequestStage.paidToConfirm => l.shoppingDealMustConfirm,
  ShoppingRequestStage.booked => l.shoppingRequestDoneTitle,
  ShoppingRequestStage.toAnswer => l.shoppingDealAwaitsAnswer,
  ShoppingRequestStage.awaitingSender => l.shoppingDealLooksAtPrice,
  ShoppingRequestStage.awaitingPayment => l.shoppingDealMustPay,
  ShoppingRequestStage.commissionToSettle ||
  ShoppingRequestStage.paidToAnswer => l.shoppingDealAwaitsConfirm,
  ShoppingRequestStage.confirmed => l.shoppingAddressConfirmed,
  ShoppingRequestStage.closed => l.shoppingDealClosed,
  ShoppingRequestStage.underway ||
  ShoppingRequestStage.ended => shoppingRequestStateLabel(l, n, stage),
};

/// « Répond avant demain, 18:05 », nul sans l'heure du back.
String? _replyBy(AppLocalizations l, BidNegotiation n, DateTime now) {
  final due = n.shoppingReplyDueAt?.toLocal();
  if (due == null) return null;
  final today = now.toLocal();
  final days = DateTime.utc(
    due.year,
    due.month,
    due.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  return l.shoppingDealReplyBy(
    switch (days) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'other',
    },
    DateFormat.jm(l.localeName).format(due),
    shoppingEstimatedDayLabel(l, due),
  );
}

/// État court, sous le prix du résumé.
String shoppingRequestStateLabel(
  AppLocalizations l,
  BidNegotiation n,
  ShoppingRequestStage stage,
) => switch (stage) {
  ShoppingRequestStage.waiting ||
  ShoppingRequestStage.overdue ||
  ShoppingRequestStage.awaitingSender => l.shipmentBadgeWaiting,
  ShoppingRequestStage.counterOffer => l.shoppingRequestOfferTheirs,
  ShoppingRequestStage.toPay ||
  ShoppingRequestStage.cashToConfirm ||
  ShoppingRequestStage.awaitingPayment => l.bidListStatusAccepted,
  ShoppingRequestStage.paidToConfirm => l.shipmentStatusPaidOption,
  ShoppingRequestStage.booked || ShoppingRequestStage.confirmed =>
    n.paymentMethod == BidPaymentMethod.cash
        ? l.ticketStatusAcceptedLabel
        : l.shipmentStatusPaidOption,
  ShoppingRequestStage.toAnswer => l.shoppingDealStateToAnswer,
  ShoppingRequestStage.commissionToSettle ||
  ShoppingRequestStage.paidToAnswer => l.shoppingDealStateToConfirm,
  ShoppingRequestStage.closed => l.shoppingDealStateClosed,
  ShoppingRequestStage.underway => switch (n.status) {
    'HANDED_OVER' => l.shipmentBadgeHandedOver,
    'IN_TRANSIT' => l.ticketStatusHandedOverLabel,
    'ARRIVED' => l.shipmentBadgeArrived,
    _ => l.shipmentBadgeDelivered,
  },
  ShoppingRequestStage.ended => switch (n.status) {
    'CANCELLED' || 'EXPIRED' => l.shipmentBadgeCancelled,
    'PARCEL_REFUSED' => l.shipmentBadgeParcelRefused,
    _ => l.shoppingDealStateClosed,
  },
};

/// Orange tant que quelque chose est attendu, vert une fois d'accord, neutre
/// une fois terminé.
Color shoppingRequestStateColor(ColorScheme cs, ShoppingRequestStage stage) =>
    switch (stage) {
      ShoppingRequestStage.waiting ||
      ShoppingRequestStage.overdue ||
      ShoppingRequestStage.counterOffer ||
      ShoppingRequestStage.toAnswer ||
      ShoppingRequestStage.awaitingSender ||
      ShoppingRequestStage.commissionToSettle ||
      ShoppingRequestStage.paidToAnswer => cs.warning,
      ShoppingRequestStage.toPay ||
      ShoppingRequestStage.cashToConfirm ||
      ShoppingRequestStage.paidToConfirm ||
      ShoppingRequestStage.booked ||
      ShoppingRequestStage.awaitingPayment ||
      ShoppingRequestStage.confirmed ||
      ShoppingRequestStage.underway => cs.success,
      ShoppingRequestStage.closed ||
      ShoppingRequestStage.ended => cs.onSurfaceVariant,
    };

/// Le résumé s'ouvre déplié quand le voyageur doit répondre : il lit d'abord ce
/// qu'on lui confie.
bool shoppingRequestOpensExpanded(ShoppingRequestStage stage) =>
    stage == ShoppingRequestStage.toAnswer;

/// Le colis a une fiche à lui, et plus rien ne se décide ici.
bool shoppingRequestLeadsToParcel(ShoppingRequestStage stage) =>
    switch (stage) {
      ShoppingRequestStage.booked ||
      ShoppingRequestStage.paidToConfirm ||
      ShoppingRequestStage.confirmed ||
      ShoppingRequestStage.underway ||
      ShoppingRequestStage.ended => true,
      _ => false,
    };
