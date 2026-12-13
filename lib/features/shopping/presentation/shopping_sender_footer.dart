import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/presentation/shopping_order_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Longueur maximale, points de suspension compris, du nom de la boutique
/// dans « Commander chez [boutique] » : le libellé tient sur une ligne à
/// 360 dp, en français et en anglais, sans rapetisser.
const int kShoppingButtonMerchantMax = 12;

/// Nom de la boutique à poser dans un libellé de bouton, coupé à [maxChars]
/// caractères visibles. On coupe le nom, jamais la police.
String shoppingButtonMerchant(
  String name, {
  int maxChars = kShoppingButtonMerchantMax,
}) {
  final chars = name.trim().characters;
  if (chars.length <= maxChars) return chars.string;
  return '${chars.take(maxChars - 1).string.trimRight()}…';
}

/// Pied de la fiche d'un achat en ligne accepté, tant qu'aucune commande
/// n'est enregistrée (écran 14) : « Commander chez [marchand] » ouvre le
/// site du marchand hors de l'app (lien du panier `https`, sinon site connu
/// de la boutique, sinon pas de bouton), puis « J'ai passé commande » ouvre
/// la feuille de commande. Deux libellés longs : empilés en pleine largeur,
/// le principal en haut. Sans site à ouvrir, « J'ai passé commande » seul,
/// en bouton principal.
class ShoppingSenderFooter extends StatelessWidget {
  const ShoppingSenderFooter({super.key, required this.bid, this.launcher});

  final BidModel bid;

  /// Ouverture du site du marchand (tests).
  final ExternalUrlLauncher? launcher;

  /// Le pied a quelque chose à proposer : colis accepté, commandes encore
  /// modifiables, aucune enregistrée.
  static bool shows(BidModel bid) =>
      shoppingOrdersEditable(bid) && (bid.shopping?.orders.isEmpty ?? false);

  Future<void> _openShop(BuildContext context, Uri uri) async {
    unawaited(HapticFeedback.lightImpact());
    final opener =
        launcher ?? getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await opener.open(uri);
    if (opened || !context.mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingShopOpenFailed,
      type: DonySnackbarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shopping = bid.shopping;
    final uri = shopping == null ? null : shoppingMerchantUri(shopping);
    final merchant = shopping?.merchantName.trim() ?? '';
    final ordered = DonyButton(
      key: const Key('shopping-footer-ordered'),
      label: l.shoppingOrderPlaced,
      iconAsset: uri == null ? 'clipboard-check' : null,
      variant: uri == null
          ? DonyButtonVariant.primary
          : DonyButtonVariant.secondary,
      onPressed: () => unawaited(openShoppingOrderSheet(context, bid)),
    );
    if (uri == null) return ordered;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonyButton(
          key: const Key('shopping-footer-shop'),
          label: merchant.isEmpty
              ? l.shoppingOpenShop
              : l.shoppingOrderAt(shoppingButtonMerchant(merchant)),
          iconAsset: 'external-link',
          onPressed: () => unawaited(_openShop(context, uri)),
        ),
        const SizedBox(height: DonySpacing.sm),
        ordered,
      ],
    );
  }
}
