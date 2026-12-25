import 'dart:async';

import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/messaging/presentation/chat_deal.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_bar.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_labels.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_summary.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_thread.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// La demande d'un achat en ligne, posée sur la conversation du colis : résumé
/// épinglé, étapes du fil, barre de décision, menu.
ChatDeal shoppingRequestDeal(
  BuildContext context, {
  required BidNegotiation negotiation,
  required ShoppingRequestStage stage,
  required DateTime now,
  required ShoppingRequestGestures gestures,
  required ValueListenable<bool?> summaryOpen,
  required ValueChanged<bool> onSummaryToggled,
  required ValueChanged<int> onQuickReply,
  required ValueChanged<BidModel> onOrdered,
  required VoidCallback onRetryAddress,
  bool busy = false,
  bool settling = false,
  ShoppingAddressState? address,
}) {
  final l = context.l10n;
  final n = negotiation;
  final parcel = switch (address) {
    ShoppingAddressReady(:final bid) || ShoppingAddressMoved(:final bid) => bid,
    _ => null,
  };
  // À commander, la barre a mieux à proposer : le colis reste au menu.
  final ordering = parcel != null && address is ShoppingAddressReady;
  final leadsToParcel = shoppingRequestLeadsToParcel(stage);
  return ChatDeal(
    subtitle: shoppingRequestSubtitle(l, n, stage, now: now),
    parcelStatus: n.status,
    header: (context, {required compact, required notices}) =>
        ShoppingRequestSummary(
          negotiation: n,
          stage: stage,
          compact: compact,
          notices: notices,
          open: summaryOpen,
          onToggle: onSummaryToggled,
          recipientName: parcel?.recipientName,
          showParcelLink: leadsToParcel && !ordering,
          ordered: parcel?.shopping?.orders.isNotEmpty ?? false,
        ),
    items: shoppingRequestItems(l, n, stage, parcel: parcel),
    bar: shoppingRequestBar(
      negotiation: n,
      stage: stage,
      gestures: gestures,
      busy: busy,
      settling: settling,
      address: address,
      onOrdered: onOrdered,
      onRetryAddress: onRetryAddress,
    ),
    quickReplies: stage == ShoppingRequestStage.waiting
        ? [
            l.shoppingDealReplyRoom,
            if (n.shoppingExpectedDeliveryDate case final DateTime date)
              l.shoppingDealReplyDate(shoppingEstimatedDayLabel(l, date)),
          ]
        : const [],
    onQuickReply: onQuickReply,
    menu: [
      if (ordering)
        ChatDealAction(
          id: 'deal-parcel',
          label: l.shoppingAddressSeeParcel,
          icon: 'package',
          onSelected: () => unawaited(context.push<void>('/bids/${n.bidId}')),
        ),
      if (stage == ShoppingRequestStage.waiting ||
          stage == ShoppingRequestStage.overdue)
        ChatDealAction(
          id: 'deal-cancel',
          label: l.shoppingRequestCancel,
          icon: 'circle-x',
          onSelected: gestures.onCancel,
        ),
      if (stage == ShoppingRequestStage.awaitingSender)
        ChatDealAction(
          id: 'deal-cancel',
          label: l.shoppingDealRefuse,
          icon: 'circle-x',
          onSelected: gestures.onCancel,
        ),
    ],
  );
}
