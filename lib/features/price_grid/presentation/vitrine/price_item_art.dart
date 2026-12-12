import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Dessin d'un objet de la vitrine « Mes prix par article ».
///
/// `kind == null` : colis générique (article libre). Les traits sombres des
/// SVG sont en `currentColor`, repris de `onSurface` pour suivre le mode
/// sombre. Décoratif : le nom de l'objet est lu par le texte voisin.
class PriceItemArt extends StatelessWidget {
  const PriceItemArt({super.key, this.kind, this.width = 88, this.height = 70});

  final PriceItemKind? kind;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      kind?.asset ?? kParcelAsset,
      width: width,
      height: height,
      excludeFromSemantics: true,
      theme: SvgTheme(currentColor: Theme.of(context).colorScheme.onSurface),
    );
  }
}
