import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Ligne d'un article de la sélection Yadony : vignette de l'image gardée
/// sur le téléphone, nom sur deux lignes, quantité et précisions (une ligne,
/// absente pour 1 sans précisions), prix dans la devise du lecteur
/// (`shoppingPriceLabel`, deux lignes au plus ; « Prix non lu » sans prix),
/// « Voir l'article » avec [onOpen] et « Retirer » avec [onRemove]. Sert à
/// « Ma liste », à « Dans votre liste » (on y retire) et à « En
/// cours » de la vitrine (on y ouvre l'article).
///
/// Avec [onEdit], toute la ligne hors « Retirer » est touchable (feuille de
/// précisions de « Ma liste »), annoncée comme un bouton « Modifier les
/// précisions » au lecteur d'écran.
///
/// Clés : `[keyPrefix]-item-<localId>` pour la ligne,
/// `[keyPrefix]-edit-<localId>` pour la zone touchable,
/// `[keyPrefix]-extras-<localId>`, `[keyPrefix]-price-<localId>`,
/// `[keyPrefix]-open-<localId>` pour « Voir l'article »,
/// `[keyPrefix]-remove-<localId>` pour « Retirer ». À poser sous
/// `DonyReplayMask` : le nom d'un article ne part jamais dans le replay.
class ShoppingItemRow extends StatelessWidget {
  const ShoppingItemRow({
    super.key,
    required this.item,
    required this.keyPrefix,
    this.onRemove,
    this.onEdit,
    this.onOpen,
  });

  final ShoppingSelectionItem item;
  final String keyPrefix;

  /// Retire l'article ; nul : pas de « Retirer ».
  final VoidCallback? onRemove;

  /// Ouvre les précisions de l'article ; nul : ligne non touchable.
  final VoidCallback? onEdit;

  /// Ouvre la page de l'article ; nul : pas de « Voir l'article ».
  final VoidCallback? onOpen;

  static const double _thumb = 56;

  /// Relais de [shoppingFormatPrice] (domaine).
  static String formatPrice(double amount, String currency) =>
      shoppingFormatPrice(amount, currency);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final amount = item.priceAmount;
    final currency = item.priceCurrency;
    final priced = amount != null && currency != null;
    final extras = shoppingItemExtrasLabel(
      l,
      quantity: item.quantity,
      options: item.options,
    );
    final open = onOpen;
    final details = Row(
      // Avec un lien sous le prix, la vignette reste en face du nom.
      crossAxisAlignment: open == null
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        ShoppingLocalThumbnail(path: item.localImagePath, size: _thumb),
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
              if (extras != null) ...[
                const SizedBox(height: 2),
                Text(
                  extras,
                  key: Key('$keyPrefix-extras-${item.localId}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                priced
                    ? shoppingPriceLabel(
                        l,
                        amount,
                        currency,
                        reader: shoppingReaderCurrency(),
                      )
                    : l.shoppingSelectionNoPrice,
                key: Key('$keyPrefix-price-${item.localId}'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(
                  color: priced ? cs.onSurface : cs.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (open != null)
                ShoppingItemOpenLink(
                  buttonKey: Key('$keyPrefix-open-${item.localId}'),
                  name: item.name,
                  onOpen: open,
                ),
            ],
          ),
        ),
      ],
    );
    final edit = onEdit;
    final remove = onRemove;
    return Padding(
      key: Key('$keyPrefix-item-${item.localId}'),
      padding: const EdgeInsets.symmetric(vertical: DonySpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: edit == null
                ? details
                : Semantics(
                    button: true,
                    hint: l.shoppingSelectionEditHint,
                    child: InkWell(
                      key: Key('$keyPrefix-edit-${item.localId}'),
                      onTap: edit,
                      borderRadius: BorderRadius.circular(DonyRadius.md),
                      child: details,
                    ),
                  ),
          ),
          if (remove != null) ...[
            const SizedBox(width: DonySpacing.xs),
            TextButton(
              key: Key('$keyPrefix-remove-${item.localId}'),
              onPressed: remove,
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
        ],
      ),
    );
  }
}

/// « Voir l'article », sous le prix d'un article (sélection du téléphone ou
/// articles servis par le back). Annoncé avec le nom de l'article : plusieurs
/// liens identiques se suivent dans une liste.
class ShoppingItemOpenLink extends StatelessWidget {
  const ShoppingItemOpenLink({
    super.key,
    required this.name,
    required this.onOpen,
    this.buttonKey,
  });

  final String name;
  final VoidCallback onOpen;

  /// Clé du bouton lui-même.
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    // `onTap` explicite : le nœud remplace celui du bouton.
    return Semantics(
      link: true,
      label: l.shoppingItemOpenLabel(name),
      onTap: onOpen,
      excludeSemantics: true,
      child: TextButton(
        key: buttonKey,
        onPressed: onOpen,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(kDonyMinTapTarget, 36),
          tapTargetSize: MaterialTapTargetSize.padded,
          alignment: AlignmentDirectional.centerStart,
          foregroundColor: cs.primary,
          textStyle: Theme.of(context).textTheme.labelLarge,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonyIcon('link', size: 15, color: cs.primary),
            const SizedBox(width: DonySpacing.xs),
            Flexible(
              child: Text(
                l.shoppingItemOpen,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « + N autres articles », sous les premières lignes d'une liste d'articles.
class ShoppingMoreItemsLink extends StatelessWidget {
  const ShoppingMoreItemsLink({
    super.key,
    required this.count,
    required this.onTap,
    this.buttonKey,
  });

  /// Articles cachés.
  final int count;
  final VoidCallback onTap;

  /// Clé du bouton lui-même.
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: buttonKey,
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
        tapTargetSize: MaterialTapTargetSize.padded,
        alignment: AlignmentDirectional.centerStart,
        foregroundColor: Theme.of(context).colorScheme.primary,
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      child: Text(
        context.l10n.shoppingItemsMore(count),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  );
}

/// Vignette de l'image gardée sur le téléphone, ou une icône sans image
/// (jamais téléchargée, ou déjà effacée).
class ShoppingLocalThumbnail extends StatelessWidget {
  const ShoppingLocalThumbnail({
    super.key,
    required this.path,
    required this.size,
  });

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
