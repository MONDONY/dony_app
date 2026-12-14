import 'dart:io';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Ligne d'un article de la sélection Yadony : vignette de l'image gardée
/// sur le téléphone, nom sur deux lignes, prix (ou « Prix non lu ») et
/// « Retirer ». Sert à « Ma sélection » et aux articles de l'écran 2 de
/// « Faire une demande ».
///
/// Clés : `[keyPrefix]-item-<localId>` pour la ligne,
/// `[keyPrefix]-remove-<localId>` pour « Retirer ». À poser sous
/// `DonyReplayMask` : le nom d'un article ne part jamais dans le replay.
class ShoppingItemRow extends StatelessWidget {
  const ShoppingItemRow({
    super.key,
    required this.item,
    required this.onRemove,
    required this.keyPrefix,
  });

  final ShoppingSelectionItem item;
  final VoidCallback onRemove;
  final String keyPrefix;

  static const double _thumb = 56;

  /// Prix dans sa devise ; une devise hors du catalogue de l'app garde son
  /// code (jamais affichée en euros par erreur).
  static String formatPrice(double amount, String currency) =>
      SupportedCurrency.fromCode(currency) != null
      ? formatPriceIn(amount, currency)
      : '${formatKgPrice(amount)} $currency';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final amount = item.priceAmount;
    final currency = item.priceCurrency;
    final priced = amount != null && currency != null;
    return Padding(
      key: Key('$keyPrefix-item-${item.localId}'),
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
      child: Row(
        children: [
          _Thumbnail(path: item.localImagePath, size: _thumb),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  priced
                      ? formatPrice(amount, currency)
                      : l.shoppingSelectionNoPrice,
                  style: tt.bodySmall?.copyWith(
                    color: priced ? cs.onSurface : cs.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DonySpacing.xs),
          TextButton(
            key: Key('$keyPrefix-remove-${item.localId}'),
            onPressed: onRemove,
            style: TextButton.styleFrom(
              foregroundColor: cs.error,
              minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
            ),
            child: Text(
              l.shoppingSelectionRemove,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vignette de l'image gardée sur le téléphone, ou une icône sans image
/// (jamais téléchargée, ou déjà effacée).
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.path, required this.size});

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: donyInsetCardColor(context),
      child: Center(
        child: DonyIcon('image', size: 22, color: cs.onSurfaceVariant),
      ),
    );
    final local = path;
    final cache = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: SizedBox.square(
          dimension: size,
          child: local == null
              ? placeholder
              : Image.file(
                  File(local),
                  fit: BoxFit.cover,
                  cacheWidth: cache,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}
