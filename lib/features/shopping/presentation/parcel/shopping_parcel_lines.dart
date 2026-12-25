import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_locations_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/prevenir_destinataire_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/retrait_code_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_hero_card.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tile_sheets.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/sender_tiles.dart';
import 'package:dony/features/payments/data/models/payment_model.dart';
import 'package:dony/features/payments/data/models/payment_status.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_address_sheet.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_line_tile.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_log.dart';
import 'package:dony/features/shopping/presentation/parcel/shopping_parcel_sheets.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_orders_list.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/features/shopping/presentation/shopping_reception_card.dart';
import 'package:dony/features/shopping/presentation/track/shopping_parcel_track_view.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Le reste du colis, une ligne par sujet dans une seule carte : la commande,
/// l'adresse du voyageur, les articles, le suivi, le code, qui le retire, le
/// transport, le retard. Toucher une ligne ouvre son détail dans une feuille.
///
/// Masquée du replay : numéro, articles et prix y sont écrits. Chaque toucher
/// se mesure par le nom technique de la ligne (`shopping_parcel_line_opened`).
class ShoppingParcelLines extends StatelessWidget {
  const ShoppingParcelLines({
    super.key,
    required this.bid,
    required this.track,
    required this.showAddress,
    this.existingPayment,
    this.paymentLoaded = false,
  });

  final BidModel bid;

  /// Suivi en quatre dates, nul avant la commande.
  final ShoppingTrack? track;

  /// L'adresse du voyageur n'est pas déjà affichée en entier au-dessus.
  final bool showAddress;

  /// Paiement lu par l'écran, nul tant qu'il ne l'est pas ou s'il est
  /// introuvable ([paymentLoaded]).
  final PaymentModel? existingPayment;
  final bool paymentLoaded;

  static const _delivered = {'COMPLETED', 'DELIVERED'};

  @override
  Widget build(BuildContext context) {
    final tiles = senderTilesFor(bid);
    final lines = <(ShoppingParcelLine, Widget)>[
      ?_order(context),
      ?_address(context),
      ?_reception(context),
      _items(context),
      if (tiles.contains(SenderTile.suivi)) _tracking(context),
      if (tiles.contains(SenderTile.lieux)) _places(context),
      if (PrevenirDestinataire.withCode(bid)) _code(context),
      _recipient(context, canNotify: tiles.contains(SenderTile.prevenir)),
      _payment(context),
      if (_mayBeLate) _late(context),
    ];
    return DonyReplayMask(
      child: DonyCard(
        padding: EdgeInsets.zero,
        // Le toucher se dessine dans les coins arrondis de la carte.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DonyRadius.card),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, (id, line)) in lines.indexed) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        indent: DonySpacing.base,
                        endIndent: DonySpacing.base,
                      ),
                    KeyedSubtree(key: ValueKey(id), child: line),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Une ligne : son toucher la mesure, puis l'ouvre.
  (ShoppingParcelLine, Widget) _line(
    ShoppingParcelLine line, {
    required String icon,
    required String title,
    String? subtitle,
    int? subtitleMaxLines,
    VoidCallback? onTap,
    ShoppingParcelLineAction? action,
  }) => (
    line,
    ShoppingParcelLineTile(
      key: Key('shopping-parcel-${line.name}'),
      icon: icon,
      title: title,
      subtitle: subtitle,
      subtitleMaxLines: subtitleMaxLines,
      action: action,
      onTap: onTap == null
          ? null
          : () {
              logShoppingParcelLineOpened(bid, line);
              onTap();
            },
    ),
  );

  String get _merchant => bid.shopping?.merchantName.trim() ?? '';

  // ── Commande ──────────────────────────────────────────────────────────────

  (ShoppingParcelLine, Widget)? _order(BuildContext context) {
    if (!ShoppingOrdersList.shows(bid)) return null;
    final l = context.l10n;
    final orders = bid.shopping!.orders;
    final label = _merchant.isEmpty
        ? l.shoppingParcelOrdersBare(orders.length)
        : l.shoppingParcelOrders(orders.length, _merchant);
    final total = _ordersTotal(orders);
    final missing = shoppingOrdersEditable(bid)
        ? orders.where((order) => !order.hasNumber).firstOrNull
        : null;
    final numbers = [
      for (final order in orders)
        if (order.hasNumber) order.orderNumber.trim(),
    ].join(', ');
    return _line(
      ShoppingParcelLine.order,
      icon: 'package',
      title: total == null ? label : '$label, $total',
      subtitle: missing != null
          ? l.shoppingParcelNumberMissing
          : numbers.isEmpty
          ? null
          : numbers,
      onTap: () => unawaited(showShoppingParcelOrders(context, bid)),
      action: missing == null
          ? null
          : (
              key: const Key('shopping-parcel-number-add'),
              label: l.shoppingParcelNumberAdd,
              semantics: l.shoppingOrderAddNumber,
              onTap: () {
                logShoppingParcelLineOpened(
                  bid,
                  ShoppingParcelLine.orderNumber,
                );
                unawaited(
                  openShoppingOrderSheet(context, bid, editing: missing),
                );
              },
            ),
    );
  }

  /// Total payé à la boutique, nul sans montant ou en devises différentes :
  /// jamais un total faux.
  static String? _ordersTotal(List<ShoppingOrder> orders) {
    final currency = orders.first.currency;
    var cents = 0;
    for (final order in orders) {
      if (order.currency != currency || order.amount <= 0) return null;
      cents += (order.amount * 100).round();
    }
    return formatPriceIn(cents / 100, currency);
  }

  // ── Chez le voyageur ──────────────────────────────────────────────────────

  /// Tant que l'achat est attendu ou retenu chez le voyageur : pour une autre
  /// commande, ou pour le faire reprendre.
  (ShoppingParcelLine, Widget)? _address(BuildContext context) {
    final address = bid.shopping?.receptionAddress;
    if (!showAddress || address == null || bid.status != 'ACCEPTED') {
      return null;
    }
    final l = context.l10n;
    final traveler = shoppingTravelerMid(l, bid);
    final city = address.city.trim();
    return _line(
      ShoppingParcelLine.address,
      icon: 'house',
      title: city.isEmpty
          ? l.shoppingParcelStepTraveler(traveler)
          : l.shoppingParcelAtTraveler(traveler, city),
      subtitle: shoppingOrdersEditable(bid)
          ? l.shoppingParcelAddressAgain
          : l.shoppingParcelAddressOnly,
      onTap: () =>
          unawaited(ShoppingParcelAddressSheet.show(context, bid: bid)),
    );
  }

  /// Réception conforme : date, poids et photos restent à un toucher. Un
  /// problème, lui, a sa carte en haut de la fiche.
  (ShoppingParcelLine, Widget)? _reception(BuildContext context) {
    if (!ShoppingReceptionCard.shows(bid) ||
        bid.shopping?.reception?.conform == false) {
      return null;
    }
    final l = context.l10n;
    return _line(
      ShoppingParcelLine.reception,
      icon: 'circle-check',
      title: l.shoppingReceptionTitle(shoppingTravelerMid(l, bid)),
      subtitle: bid.shopping?.reception?.conform == null
          ? null
          : l.shoppingReceptionConform,
      onTap: () => unawaited(showShoppingParcelReception(context, bid)),
    );
  }

  // ── Articles ──────────────────────────────────────────────────────────────

  (ShoppingParcelLine, Widget) _items(BuildContext context) {
    final l = context.l10n;
    final items = bid.shopping?.items ?? const <ShoppingItem>[];
    final weight = bid.displayWeightKg;
    final label = items.isEmpty
        ? l.shoppingRequestYourCart
        : l.shoppingSelectionItems(items.length);
    final names = items.map((item) => item.name).join(', ');
    final value = bid.parcelValue;
    final toPay = shoppingAwaitsOrder(bid) && value != null && value > 0;
    return _line(
      ShoppingParcelLine.items,
      icon: 'shopping-bag',
      title: weight == null ? label : '$label, ${formatWeightKg(l, weight)}',
      subtitle: toPay
          ? l.shoppingParcelToPay(
              formatPriceIn(value, bid.parcelValueCurrency ?? bid.currency),
              _merchant.isEmpty ? l.shoppingReserveShop : _merchant,
            )
          : names.isEmpty
          ? null
          : names,
      subtitleMaxLines: toPay ? null : 2,
      onTap: items.isEmpty
          ? null
          : () => unawaited(showShoppingParcelItems(context, bid)),
    );
  }

  // ── Voyage et code ────────────────────────────────────────────────────────

  (ShoppingParcelLine, Widget) _tracking(BuildContext context) => _line(
    ShoppingParcelLine.tracking,
    icon: 'route',
    title: context.l10n.shoppingParcelTripTracking,
    subtitle: SenderHeroCard.statusLine(context, bid),
    onTap: () => _openTile(context, SenderTile.suivi),
  );

  (ShoppingParcelLine, Widget) _places(BuildContext context) => _line(
    ShoppingParcelLine.places,
    icon: 'map-pin',
    title: context.l10n.senderTileLieux,
    subtitle:
        ParcelLocationsCard.storeNames(bid) ??
        SenderHeroCard.statusLine(context, bid),
    onTap: () => _openTile(context, SenderTile.lieux),
  );

  (ShoppingParcelLine, Widget) _code(BuildContext context) => _line(
    ShoppingParcelLine.code,
    icon: 'key-round',
    title: context.l10n.ticketPickupCode,
    subtitle: context.l10n.shoppingParcelCodeHint,
    onTap: () => unawaited(RetraitCodeSheet.show(context, bid: bid)),
  );

  void _openTile(BuildContext context, SenderTile tile) =>
      unawaited(openSenderTileSheet(context, bid, tile, source: 'line'));

  // ── Destinataire ──────────────────────────────────────────────────────────

  /// [canNotify] : le message au destinataire peut partir, la ligne l'ouvre ;
  /// sinon « Colis et destinataire ».
  (ShoppingParcelLine, Widget) _recipient(
    BuildContext context, {
    required bool canNotify,
  }) {
    final l = context.l10n;
    final city = bid.arrivalCity ?? '';
    final first = firstNameOf(bid.recipientName);
    final name = first.isEmpty ? l.recipientNotifyFallbackName : first;
    final pending =
        bid.recipientDesignatedByUsername &&
        bid.recipientAppStatus != 'CONFIRMED';
    return _line(
      ShoppingParcelLine.recipient,
      icon: 'user',
      title: bid.recipientIsSender
          ? l.shoppingParcelPickedByYou(city)
          : l.shoppingParcelPickedBy(name, city),
      subtitle: _delivered.contains(bid.status)
          ? l.senderTileColis
          : bid.recipientIsSender
          ? l.shoppingParcelYourCode
          : bid.isRecipientDeclinedForSender
          ? l.recipientAppDeclined
          : canNotify
          ? l.recipientNotifyTitle(name)
          : pending
          ? l.designatedUserPending
          : bid.status == 'ACCEPTED'
          ? l.shoppingParcelCodeLeaves
          : l.senderTileColis,
      onTap: () => _openTile(
        context,
        canNotify ? SenderTile.prevenir : SenderTile.colis,
      ),
    );
  }

  // ── Transport ─────────────────────────────────────────────────────────────

  (ShoppingParcelLine, Widget) _payment(BuildContext context) {
    final l = context.l10n;
    final delivered = _delivered.contains(bid.status);
    final cash = shoppingCashOnDelivery(bid);
    // Ce que paie l'expéditeur, supplément compris : jamais le net.
    final gross =
        bid.totalSenderAmountWithSupplementEur ??
        bid.totalSenderAmountEur ??
        bid.totalAmountEur;
    final amount = gross == null ? null : formatPriceIn(gross, bid.currency);
    final failed = existingPayment?.status == PaymentStatus.failed;
    // Carte introuvable : le pied propose de payer, la ligne ne dit pas
    // « payé ».
    final unpaid =
        !delivered &&
        bid.paymentMethod == BidPaymentMethod.stripe &&
        (failed ||
            (bid.status == 'ACCEPTED' &&
                paymentLoaded &&
                existingPayment == null));
    final (String title, String? subtitle) = switch ((cash, unpaid)) {
      (true, _) => (
        l.shoppingParcelTransportCash,
        amount == null
            ? null
            : delivered
            ? l.shoppingParcelTransportCashDone(amount)
            : l.shoppingParcelTransportCashDue(amount),
      ),
      (_, true) => (
        l.shoppingParcelTransportToPay,
        failed
            ? l.bidDetailPaymentFailedLabel
            : amount == null
            ? null
            : l.bidDetailPaymentToPayLabel(amount),
      ),
      _ => (
        l.shoppingParcelTransportPaid,
        amount == null
            ? null
            : delivered
            ? l.shoppingParcelTransportReleased(amount)
            : l.shoppingParcelTransportHeld(amount),
      ),
    };
    return _line(
      ShoppingParcelLine.payment,
      icon: cash ? 'banknote' : 'credit-card',
      title: title,
      subtitle: subtitle,
      onTap: () =>
          unawaited(showShoppingParcelPayment(context, bid, existingPayment)),
    );
  }

  // ── Retard ────────────────────────────────────────────────────────────────

  /// Tant que l'achat n'est pas reçu. Une fois commandé, seulement avec un back
  /// qui connaît l'attente et l'annulation sans frais.
  bool get _mayBeLate =>
      shoppingAwaitsOrder(bid) || ShoppingLateCard.shows(bid, track);

  (ShoppingParcelLine, Widget) _late(BuildContext context) => _line(
    ShoppingParcelLine.late,
    icon: 'circle-help',
    title: shoppingLateQuestion(context.l10n, bid),
    subtitle: context.l10n.shoppingParcelLateHint,
    onTap: () => unawaited(showShoppingParcelLate(context, bid)),
  );
}
