import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart'
    show firstNameOf;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_view.dart';
import 'package:dony/features/shopping/presentation/shopping_entry_gate.dart';
import 'package:dony/features/shopping/presentation/shopping_find_another_button.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Construit un bouton « Écrire à… » : l'ouverture de la conversation vit
/// avec l'écran de la discussion.
typedef ShoppingWriteBuilder =
    Widget Function(
      Widget Function(BuildContext context, VoidCallback? onPressed) button,
    );

/// Bas fixe de « Votre demande » : les gestes du client à ce moment. Le
/// paiement, l'accord et l'annulation restent ceux de l'écran de la
/// discussion, passés ici.
class ShoppingRequestActions extends StatelessWidget {
  const ShoppingRequestActions({
    super.key,
    required this.negotiation,
    required this.stage,
    required this.onPay,
    required this.onAccept,
    required this.onCounter,
    required this.onReject,
    required this.onCancel,
    required this.write,
  });

  final BidNegotiation negotiation;
  final ShoppingRequestStage stage;
  final VoidCallback onPay;
  final VoidCallback onAccept;
  final VoidCallback onCounter;
  final VoidCallback onReject;
  final VoidCallback onCancel;
  final ShoppingWriteBuilder write;

  /// Au-delà, « Écrire à {prénom} » laisse la place à « Écrire au voyageur ».
  static const _maxNameLength = 16;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final n = negotiation;
    final price = formatPriceIn(n.proposedGrossEur, n.currency);
    final cancel = DonyButton(
      key: const Key('nego-cancel-btn'),
      label: l.shoppingRequestCancel,
      variant: DonyButtonVariant.ghost,
      onPressed: onCancel,
    );
    final buttons = switch (stage) {
      ShoppingRequestStage.waiting => [_write(l), cancel],
      ShoppingRequestStage.overdue => [
        _findAnother(DonyButtonVariant.primary),
        _write(l),
        cancel,
      ],
      ShoppingRequestStage.counterOffer => [
        DonyButton(
          key: const Key('nego-accept-btn'),
          label: l.shoppingRequestAcceptPrice(price),
          onPressed: onAccept,
        ),
        // Au plafond de contre-offres, le serveur refuserait : le bouton
        // s'efface au lieu de rester gris.
        if (n.canCounter)
          DonyButton(
            key: const Key('nego-counter-btn'),
            label: l.shoppingRequestOfferAnother,
            variant: DonyButtonVariant.secondary,
            onPressed: onCounter,
          ),
        DonyButton(
          key: const Key('nego-reject-btn'),
          label: l.shoppingRequestDecline,
          variant: DonyButtonVariant.ghost,
          onPressed: onReject,
        ),
      ],
      ShoppingRequestStage.closed => [_findAnother(DonyButtonVariant.primary)],
      ShoppingRequestStage.toPay => [
        DonyButton(
          key: const Key('nego-pay-btn'),
          label: l.shoppingRequestPayButton(price),
          onPressed: onPay,
        ),
      ],
      ShoppingRequestStage.cashToConfirm ||
      ShoppingRequestStage.paidToConfirm => [_write(l)],
      ShoppingRequestStage.booked => [
        DonyButton(
          key: const Key('shopping-request-address'),
          label: l.shoppingRequestSeeAddress,
          iconAsset: 'map-pin',
          onPressed: () =>
              unawaited(context.push<void>(shoppingAddressLocation(n.bidId))),
        ),
      ],
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DonySpacing.sm,
      children: buttons,
    );
  }

  Widget _write(AppLocalizations l) {
    final first = firstNameOf(negotiation.counterpartyName);
    return write(
      (context, onPressed) => DonyReplayMask(
        child: DonyButton(
          key: const Key('shopping-request-write'),
          label: first.isEmpty || first.length > _maxNameLength
              ? l.shoppingRequestWriteGeneric
              : l.shoppingRequestWrite(first),
          iconAsset: 'message-circle',
          variant: DonyButtonVariant.secondary,
          onPressed: onPressed,
        ),
      ),
    );
  }

  /// Rien quand le Shopping n'est pas visible pour ce compte.
  Widget _findAnother(DonyButtonVariant variant) => ShoppingEntryGate(
    child: ShoppingFindAnotherButton(
      parcelId: negotiation.bidId,
      items: negotiation.shoppingItems,
      merchantName: negotiation.shoppingMerchantName,
      variant: variant,
    ),
  );
}

/// « Annuler votre demande ? » : avant l'accord, tout s'arrête sans frais.
/// Vrai quand le client confirme.
Future<bool> confirmShoppingRequestCancel(
  BuildContext context,
  BidNegotiation negotiation,
) async {
  final l = context.l10n;
  final confirmed = await DonyBottomSheet.show<bool>(
    context,
    analyticsName: 'shopping/request-cancel',
    maskReplay: true,
    title: l.shoppingRequestCancelTitle,
    isDanger: true,
    stickyBottom: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DonySpacing.sm,
        children: [
          DonyButton(
            key: const Key('nego-cancel-confirm'),
            label: l.shoppingRequestCancelConfirm,
            variant: DonyButtonVariant.destructive,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          DonyButton(
            key: const Key('nego-cancel-keep'),
            label: l.shoppingRequestCancelKeep,
            variant: DonyButtonVariant.ghost,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ),
    child: Builder(
      builder: (context) => Text(
        l.shoppingRequestCancelBody(requestTravelerMid(l, negotiation)),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
