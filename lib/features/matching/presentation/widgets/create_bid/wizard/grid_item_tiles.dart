import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Articles à prix fixe du voyageur, en tuiles sur deux colonnes (écran 1 de
/// la demande). Chaque tuile reprend le dessin de « Mes prix par article ».
class GridItemTiles extends StatelessWidget {
  const GridItemTiles({
    super.key,
    required this.items,
    required this.quantities,
    required this.currency,
  });

  final List<AnnouncementGridItemModel> items;

  /// Identifiant d'article → quantité choisie (jamais 0).
  final ValueNotifier<Map<String, int>> quantities;
  final String currency;

  void _set(String id, int quantity) {
    unawaited(HapticFeedback.selectionClick());
    final next = {...quantities.value};
    if (quantity > 0) {
      next[id] = quantity;
    } else {
      next.remove(id);
    }
    quantities.value = next;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, int>>(
      valueListenable: quantities,
      builder: (context, selected, _) {
        Widget tile(int i) {
          final item = items[i];
          final quantity = selected[item.id] ?? 0;
          return _GridItemTile(
            key: Key('grid-tile-${item.id}'),
            item: item,
            quantity: quantity,
            currency: currency,
            onAdd: () => _set(item.id, quantity + 1),
            onRemove: () => _set(item.id, quantity - 1),
          );
        }

        return Column(
          children: [
            for (var i = 0; i < items.length; i += 2) ...[
              if (i > 0) const SizedBox(height: DonySpacing.sm),
              // Deux tuiles de même hauteur, même si un nom prend deux lignes.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: tile(i)),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(
                      child: i + 1 < items.length
                          ? tile(i + 1)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Une tuile : dessin et compteur en haut, nom et prix dessous. Choisie, elle
/// passe en bleu clair avec un contour et son « − » apparaît.
class _GridItemTile extends StatelessWidget {
  const _GridItemTile({
    super.key,
    required this.item,
    required this.quantity,
    required this.currency,
    required this.onAdd,
    required this.onRemove,
  });

  final AnnouncementGridItemModel item;
  final int quantity;
  final String currency;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final selected = quantity > 0;
    final radius = BorderRadius.circular(DonyRadius.xl);
    final price = formatPriceIn(item.unitPriceDisplay, currency);

    return AnimatedContainer(
      duration: DonyDuration.micro,
      decoration: BoxDecoration(
        color: selected ? cs.primaryContainer : cs.surfaceContainerHighest,
        borderRadius: radius,
        border: Border.all(
          color: selected
              ? cs.primary
              : context.a11y.highContrast
              ? cs.outline
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          // Toucher la tuile prend l'article ; ensuite, seuls − et + comptent,
          // pour ne pas en ajouter un sans le vouloir.
          onTap: selected ? null : onAdd,
          excludeFromSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: DonySpacing.md, top: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: PriceItemArt(
                          kind: priceItemKindForLabel(item.label),
                          width: 50,
                          height: 42,
                        ),
                      ),
                    ),
                    if (selected) ...[
                      _TileStepButton(
                        key: Key('grid-item-remove-${item.id}'),
                        iconAsset: 'minus',
                        filled: false,
                        semanticLabel: l.bidCreateGridItemRemoveSemantic(
                          item.label,
                        ),
                        onPressed: onRemove,
                      ),
                      SizedBox(
                        width: 20,
                        child: ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$quantity',
                              style: tt.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    _TileStepButton(
                      key: Key('grid-item-add-${item.id}'),
                      iconAsset: 'plus',
                      filled: true,
                      semanticLabel: l.bidCreateGridItemAddSemantic(item.label),
                      onPressed: onAdd,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  DonySpacing.md,
                  2,
                  DonySpacing.md,
                  DonySpacing.sm + 2,
                ),
                child: Semantics(
                  container: true,
                  label: selected
                      ? l.bidCreateGridItemSemanticSelected(
                          item.label,
                          price,
                          quantity,
                        )
                      : l.bidCreateGridItemSemanticUnit(item.label, price),
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        price,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « − » ou « + » d'une tuile : rond de 32 px, zone tactile de 44 px.
class _TileStepButton extends StatelessWidget {
  const _TileStepButton({
    super.key,
    required this.iconAsset,
    required this.filled,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String iconAsset;
  final bool filled;
  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    container: true,
    label: semanticLabel,
    onTap: onPressed,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: SizedBox.square(
        dimension: kDonyMinTapTarget,
        child: Center(
          child: RoundStepButton(
            iconAsset: iconAsset,
            semanticLabel: semanticLabel,
            filled: filled,
            onPressed: onPressed,
            size: 32,
          ),
        ),
      ),
    ),
  );
}
