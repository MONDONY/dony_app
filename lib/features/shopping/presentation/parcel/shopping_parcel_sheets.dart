import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/close_sheet_when_resolved.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/live_bid.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/paiement_card.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/shopping/presentation/shopping_items_list.dart';
import 'package:dony/features/shopping/presentation/shopping_orders_list.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_card.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Feuille d'une ligne de la fiche d'un achat : son contenu suit le colis relu
/// par l'écran ([LiveBid]). Elle vit sur le navigateur racine, le `BidBloc` de
/// l'écran y est donc reposé. Masquée du replay.
Future<void> _show(
  BuildContext context,
  BidModel bid, {
  required String Function(AppLocalizations l, BidModel bid) title,
  required Widget Function(BuildContext context, BidModel bid) builder,

  /// Ferme la feuille dès que le colis n'a plus rien à y montrer.
  bool Function(BidModel bid)? stillNeeded,
}) {
  final bids = maybeRead<BidBloc>(context);
  final live = bids != null;
  Widget content = LiveBid(bid: bid, live: live, builder: builder);
  if (live && stillNeeded != null) {
    content = CloseSheetWhenResolved(
      bidId: bid.id,
      stillNeeded: stillNeeded,
      child: content,
    );
  }
  return DonyBottomSheet.show<void>(
    context,
    maskReplay: true,
    titleWidget: LiveBid(
      bid: bid,
      live: live,
      builder: (context, current) => Text(title(context.l10n, current)),
    ),
    wrapper: bids == null
        ? null
        : (sheet) => BlocProvider<BidBloc>.value(value: bids, child: sheet),
    child: content,
  );
}

/// Commandes passées chez la boutique : numéro, montant, suivi, capture,
/// « Modifier » et « Ajouter une commande ».
Future<void> showShoppingParcelOrders(BuildContext context, BidModel bid) =>
    _show(
      context,
      bid,
      title: (l, bid) {
        final count = bid.shopping?.orders.length ?? 1;
        final merchant = bid.shopping?.merchantName.trim() ?? '';
        return merchant.isEmpty
            ? l.shoppingOrdersTitleBare(count)
            : l.shoppingOrdersTitle(count, merchant);
      },
      stillNeeded: ShoppingOrdersList.shows,
      builder: (_, bid) => ShoppingOrdersList(bid: bid, framed: false),
    );

/// Articles choisis, en entier : chacun ouvre sa page chez le marchand.
Future<void> showShoppingParcelItems(BuildContext context, BidModel bid) =>
    _show(
      context,
      bid,
      title: (l, _) => l.shoppingItemsYours,
      builder: (_, bid) {
        final items = bid.shopping?.items ?? const [];
        return ShoppingItemsList(
          items: items,
          maxRows: items.length,
          forTraveler: false,
          merchantCode: bid.shopping?.merchantCode,
          merchantName: bid.shopping?.merchantName,
        );
      },
    );

/// Réception par le voyageur : date, poids, conformité et photos.
Future<void> showShoppingParcelReception(BuildContext context, BidModel bid) =>
    _show(
      context,
      bid,
      title: (l, bid) => l.shoppingReceptionTitle(shoppingTravelerMid(l, bid)),
      builder: (_, bid) => ShoppingReceptionCard(
        bid: bid,
        travelerFirstName: firstNameOf(bid.travelerName),
        framed: false,
      ),
    );

/// Où en est l'argent du transport.
Future<void> showShoppingParcelPayment(
  BuildContext context,
  BidModel bid,
  PaymentModel? payment,
) => _show(
  context,
  bid,
  title: (l, _) => l.bidDetailPaymentCardTitle,
  builder: (_, bid) =>
      PaiementCard(bid: bid, existingPayment: payment, framed: false),
);

/// « Et si Zara livre en retard ? », et sa réponse.
Future<void> showShoppingParcelLate(BuildContext context, BidModel bid) =>
    _show(
      context,
      bid,
      title: shoppingLateQuestion,
      builder: (context, bid) => Text(
        context.l10n.shoppingLateBody(shoppingTravelerMid(context.l10n, bid)),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
    );
