import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logos des boutiques livrés avec l'app, par code de la vitrine.
const Map<String, String> _files = {
  'aliexpress': 'aliexpress.png',
  'amazon': 'amazon.svg',
  'asos': 'asos.png',
  'hm': 'hm.svg',
  'shein': 'shein.png',
  'temu': 'temu.png',
  'zalando': 'zalando.svg',
  'zara': 'zara.svg',
};

/// Logo d'une boutique, dans un carré arrondi. Une icône de magasin le
/// remplace quand le back n'autorise pas les logos
/// ([ShoppingConfig.logosEnabled]) ou quand l'app n'a pas celui de [code] :
/// une boutique ajoutée côté back s'affiche sans nouvelle version.
///
/// Muet pour la lecture d'écran : le nom de la boutique est toujours écrit à
/// côté.
class ShoppingMerchantLogo extends StatelessWidget {
  const ShoppingMerchantLogo({super.key, required this.code, this.size = 40});

  final String? code;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ValueListenableBuilder<ShoppingConfig>(
        valueListenable: shoppingConfigListenable,
        builder: (context, config, _) {
          final file = config.logosEnabled ? _files[code] : null;
          final radius = BorderRadius.circular(size * 0.28);
          final Widget mark;
          if (file == null) {
            mark = ColoredBox(
              key: const Key('shopping-merchant-logo-fallback'),
              color: cs.primary.withValues(alpha: 0.12),
              child: Center(
                child: DonyIcon('store', size: size * 0.5, color: cs.primary),
              ),
            );
          } else {
            final asset = 'assets/logos/shops/$file';
            mark = ColoredBox(
              key: Key('shopping-merchant-logo-$code'),
              // Les logos sont dessinés pour un fond blanc, aussi en sombre.
              color: DonyColors.neutral0,
              child: file.endsWith('.svg')
                  ? SvgPicture.asset(asset, fit: BoxFit.cover)
                  : Image.asset(asset, fit: BoxFit.cover),
            );
          }
          return SizedBox.square(
            dimension: size,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.1)),
              ),
              child: ClipRRect(borderRadius: radius, child: mark),
            ),
          );
        },
      ),
    );
  }
}
