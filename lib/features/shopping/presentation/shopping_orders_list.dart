import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/package_request/presentation/widgets/request_detail/request_photo_viewer.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/features/shopping/presentation/shopping_parcel_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Commandes enregistrées par l'expéditeur sur un achat en ligne (écran
/// 19) : une carte par commande (numéro, montant payé, date annoncée,
/// lien de suivi, capture), « Modifier » sur chacune et « Ajouter une
/// commande » (10 au plus) tant que le voyageur n'a pas reçu le colis.
///
/// Rien quand le colis n'a aucune commande. Le lien de suivi n'est proposé
/// qu'en `https`, la capture s'ouvre en grand ([RequestPhotoViewer]) avec une
/// clé de cache stable : le lien signé change à chaque relevé de la fiche,
/// l'image ne se recharge pas.
class ShoppingOrdersList extends StatelessWidget {
  const ShoppingOrdersList({
    super.key,
    required this.bid,
    this.launcher,
    this.framed = true,
  });

  final BidModel bid;

  /// Faux : le contenu seul, dans une feuille qui porte déjà le titre.
  final bool framed;

  /// Ouverture du lien de suivi (tests).
  final ExternalUrlLauncher? launcher;

  static bool shows(BidModel bid) =>
      bid.isShopping && (bid.shopping?.orders.isNotEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    final shopping = bid.shopping;
    if (!bid.isShopping || shopping == null || shopping.orders.isEmpty) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final orders = shopping.orders;
    final editable = shoppingOrdersEditable(bid);
    final merchant = shopping.merchantName.trim();
    final title = merchant.isEmpty
        ? l.shoppingOrdersTitleBare(orders.length)
        : l.shoppingOrdersTitle(orders.length, merchant);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (framed)
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: DonyIcon('package', size: 20, color: cs.secondary),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        for (var i = 0; i < orders.length; i++) ...[
          const SizedBox(height: DonySpacing.sm),
          if (i > 0) Divider(height: DonySpacing.base, color: cs.outline),
          _OrderBlock(
            bid: bid,
            order: orders[i],
            index: orders.length > 1 ? i + 1 : null,
            editable: editable,
            launcher: launcher,
          ),
        ],
        if (editable && orders.length < kShoppingMaxOrders) ...[
          const SizedBox(height: DonySpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('shopping-order-add'),
              onPressed: () => unawaited(openShoppingOrderSheet(context, bid)),
              icon: DonyIcon('plus', size: 16, color: cs.primary),
              label: Text(l.shoppingOrderAdd, maxLines: 1, softWrap: false),
            ),
          ),
        ],
      ],
    );
    if (!framed) return content;
    return DonyCard(
      key: const Key('shopping-orders'),
      padding: const EdgeInsets.all(DonySpacing.base),
      child: content,
    );
  }
}

class _OrderBlock extends StatelessWidget {
  const _OrderBlock({
    required this.bid,
    required this.order,
    required this.index,
    required this.editable,
    required this.launcher,
  });

  final BidModel bid;
  final ShoppingOrder order;

  /// Rang de la commande quand il y en a plusieurs, sinon `null`.
  final int? index;
  final bool editable;
  final ExternalUrlLauncher? launcher;

  Future<void> _openTracking(BuildContext context, Uri uri) async {
    final opener =
        launcher ?? getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await opener.open(uri);
    if (opened || !context.mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingOrderTrackingFailed,
      type: DonySnackbarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final tracking = shoppingOrderTrackingUri(order);
    final capture = order.captureUrl?.trim() ?? '';
    final date = order.expectedDeliveryDate;
    return Column(
      key: Key('shopping-order-${order.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (index != null || editable)
          Row(
            children: [
              Expanded(
                child: index == null
                    ? const SizedBox.shrink()
                    : Text(
                        l.shoppingOrderIndex(index!),
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              if (editable)
                TextButton.icon(
                  key: Key('shopping-order-edit-${order.id}'),
                  onPressed: () => unawaited(
                    openShoppingOrderSheet(context, bid, editing: order),
                  ),
                  icon: DonyIcon('pencil', size: 16, color: cs.primary),
                  label: Text(l.commonEdit, maxLines: 1, softWrap: false),
                ),
            ],
          ),
        // Sans numéro, jamais une ligne vide : le geste qui l'ajoute, tant que
        // la commande peut encore changer.
        if (order.hasNumber)
          _Row(label: l.shoppingOrderNumberRow, value: order.orderNumber)
        else if (editable)
          _Row(
            label: l.shoppingOrderNumberRow,
            trailing: _Link(
              key: Key('shopping-order-add-number-${order.id}'),
              iconAsset: 'plus',
              label: l.shoppingOrderAddNumber,
              wraps: true,
              onTap: () => unawaited(
                openShoppingOrderSheet(context, bid, editing: order),
              ),
            ),
          ),
        if (order.amount > 0)
          _Row(
            label: l.shoppingOrderAmountLabel,
            value: formatPriceIn(order.amount, order.currency),
          ),
        if (date != null)
          _Row(
            label: l.shoppingOrderDateLabel,
            value: shoppingDayLabel(l, date),
          ),
        if (tracking != null)
          _Row(
            label: l.shoppingOrderTrackingRow,
            trailing: _Link(
              key: Key('shopping-order-tracking-${order.id}'),
              iconAsset: 'external-link',
              label: l.shoppingOrderOpenTracking,
              onTap: () => unawaited(_openTracking(context, tracking)),
            ),
          ),
        if (capture.isNotEmpty)
          _Row(
            label: l.shoppingOrderCaptureRow,
            trailing: Semantics(
              button: true,
              label: l.shoppingOrderSeeCapture,
              excludeSemantics: true,
              child: GestureDetector(
                key: Key('shopping-order-capture-${order.id}'),
                onTap: () => RequestPhotoViewer.show(context, urls: [capture]),
                child: DonyImage(
                  key: ValueKey(DonyImage.stableCacheKey(capture)),
                  url: capture,
                  width: 44,
                  height: 44,
                  borderRadius: BorderRadius.circular(DonyRadius.md),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Ligne « libellé ……… valeur » d'une commande.
class _Row extends StatelessWidget {
  const _Row({required this.label, this.value, this.trailing});

  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs + 2),
      child: Row(
        children: [
          Text(
            label,
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child:
                  trailing ??
                  Text(
                    value ?? '',
                    textAlign: TextAlign.right,
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lien texte avec icône, sur une ligne.
class _Link extends StatelessWidget {
  const _Link({
    super.key,
    required this.iconAsset,
    required this.label,
    required this.onTap,
    this.wraps = false,
  });

  final String iconAsset;
  final String label;

  /// Texte agrandi : le libellé passe à la ligne plutôt que d'être coupé.
  final bool wraps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DonyRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon(iconAsset, size: 16, color: cs.primary),
            const SizedBox(width: DonySpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: wraps ? 2 : 1,
                softWrap: wraps,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
