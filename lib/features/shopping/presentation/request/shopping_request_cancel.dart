import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/presentation/request/shopping_request_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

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
        l.shoppingRequestCancelBody(requestOtherMid(l, negotiation)),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
