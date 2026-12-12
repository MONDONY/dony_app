import 'dart:ui' show PathMetric;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_amount_input.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Carte d'un objet de la vitrine « Mes prix par article ».
///
/// Pas pris : dessin, nom et pastille « + Ajouter ». Pris : fond bleu clair,
/// contour primaire, coche, prix net en grand et son unité dessous. Toute la
/// carte est un seul bouton pour le lecteur d'écran, le dessin est décoratif.
class PriceItemTile extends StatelessWidget {
  const PriceItemTile({super.key, required this.tile, required this.onTap});

  final VitrineTile tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final item = tile.item;
    final price = item == null ? null : formatVitrinePrice(item.unitPriceNet);
    final radius = BorderRadius.circular(DonyRadius.card);

    return Semantics(
      button: true,
      label: price == null
          ? l.priceGridVitrineTileAddSemantics(tile.label)
          : l.priceGridVitrineTileEditSemantics(tile.label, price),
      // `excludeSemantics` retire aussi l'action de l'InkWell : le nœud
      // porte donc lui-même le toucher.
      onTap: onTap,
      excludeSemantics: true,
      child: DecoratedBox(
        // DecoratedBox et non Container : le contour de la carte prise se
        // dessine sans changer la mise en page, rien ne saute au changement
        // d'état.
        decoration: BoxDecoration(
          color: price == null ? cs.surface : cs.primaryContainer,
          borderRadius: radius,
          border: price == null
              ? donyCardBorder(context)
              : Border.all(color: cs.primary, width: 2),
          boxShadow: price == null ? DonyShadow.sm : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DonySpacing.md + 2,
                    DonySpacing.md,
                    DonySpacing.md + 2,
                    DonySpacing.md + 2,
                  ),
                  // Dans une rangée de cartes à hauteur égale, le prix ou la
                  // pastille descend en bas ; sans hauteur imposée, la carte
                  // prend juste sa taille (pas de Spacer, qui l'exigerait).
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Center(child: PriceItemArt(kind: tile.kind)),
                          const SizedBox(height: DonySpacing.sm),
                          Text(
                            tile.label,
                            style: tt.titleLarge?.copyWith(color: cs.onSurface),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: DonySpacing.sm),
                        child: price == null
                            ? const _AddPill()
                            : _PriceBlock(
                                price: price,
                                unit:
                                    tile.kind?.unit(l) ?? l.priceItemUnitOther,
                              ),
                      ),
                    ],
                  ),
                ),
                if (price != null)
                  Positioned(
                    top: DonySpacing.sm + 2,
                    right: DonySpacing.sm + 2,
                    child: Container(
                      key: const Key('price-tile-check'),
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: DonyIcon('check', size: 16, color: cs.onPrimary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Prix net en grand, couleur primaire, et son unité (« par valise »).
class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.price, required this.unit});

  final String price;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Un prix ne se coupe pas (espaces insécables du format) : un montant
        // très long en F CFA rétrécit plutôt que de déborder de la carte.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            price,
            key: const Key('price-tile-price'),
            maxLines: 1,
            style: tt.displayMedium?.copyWith(
              fontSize: 24,
              height: 1.1,
              color: cs.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.xxs),
        Text(unit, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

/// Petite pastille « + Ajouter » d'une carte pas encore prise. Ce n'est pas
/// un bouton à part : toute la carte l'est.
class _AddPill extends StatelessWidget {
  const _AddPill();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.xs,
      ),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyIcon('plus', size: 14, color: cs.onPrimaryContainer),
          const SizedBox(width: DonySpacing.xs + 2),
          Flexible(
            child: Text(
              context.l10n.priceGridVitrineAdd,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: tt.labelLarge?.copyWith(
                fontSize: 13,
                color: cs.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte en pointillés « Autre chose » : un article qui n'est pas dessiné.
class PriceOtherTile extends StatelessWidget {
  const PriceOtherTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final radius = BorderRadius.circular(DonyRadius.card);

    return Semantics(
      button: true,
      label: '${l.priceGridOtherTitle}, ${l.priceGridOtherTileHint}',
      onTap: onTap,
      excludeSemantics: true,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: cs.onSurfaceVariant.withValues(alpha: 0.4),
          radius: DonyRadius.card,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.all(DonySpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: DonyIcon('plus', color: cs.onPrimary),
                  ),
                  const SizedBox(height: DonySpacing.sm + 2),
                  Text(
                    l.priceGridOtherTitle,
                    textAlign: TextAlign.center,
                    style: tt.titleLarge?.copyWith(color: cs.onSurface),
                  ),
                  const SizedBox(height: DonySpacing.xs),
                  Text(
                    l.priceGridOtherTileHint,
                    textAlign: TextAlign.center,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contour pointillé arrondi de la carte « Autre chose ».
class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _dash = 7.0;
  static const _gap = 5.0;
  static const _stroke = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(_stroke / 2),
          Radius.circular(radius),
        ),
      );
    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + _dash).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
