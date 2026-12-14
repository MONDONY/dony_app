import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_merchant_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Lignes sous le nom d'une boutique : ses catégories traduites, puis son
/// délai indicatif de livraison en France, seulement s'il est connu. `null`
/// quand il n'y a ni l'un ni l'autre.
String? shoppingMerchantSubtitle(
  AppLocalizations l,
  ShoppingMerchant merchant,
) {
  final lines = [
    if (merchant.categories.isNotEmpty)
      merchant.categories.map((c) => shoppingCategoryLabel(l, c)).join(', '),
    if (merchant.deliveryDays case final days?)
      l.shoppingMerchantDeliveryDays(days),
  ];
  return lines.isEmpty ? null : lines.join('\n');
}

/// Tuile d'une boutique de la vitrine Shopping : son nom écrit en texte (pas
/// de logo de marque), ses catégories et son délai indicatif. Un tap ouvre
/// le site du marchand dans l'app.
class ShoppingMerchantTile extends StatelessWidget {
  const ShoppingMerchantTile({
    super.key,
    required this.merchant,
    required this.onTap,
  });

  final ShoppingMerchant merchant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DonyActionTile(
      iconName: 'store',
      label: merchant.name,
      color: Theme.of(context).colorScheme.secondary,
      subtitle: shoppingMerchantSubtitle(context.l10n, merchant),
      subtitleMaxLines: 4,
      onTap: onTap,
    );
  }
}

/// Tuile « Autre site », toujours en fin de grille : ouvre la feuille où
/// coller le lien d'un site qui n'est pas dans la liste.
class ShoppingOtherSiteTile extends StatelessWidget {
  const ShoppingOtherSiteTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyActionTile(
      iconName: 'link',
      label: l.shoppingOtherSiteTitle,
      color: Theme.of(context).colorScheme.primary,
      subtitle: l.shoppingOtherSiteSubtitle,
      onTap: onTap,
    );
  }
}
