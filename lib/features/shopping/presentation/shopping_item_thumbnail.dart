import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:flutter/material.dart';

/// Vignette de l'article : l'image servie (URL signée d'une heure, mise en
/// cache sur l'identifiant de l'article, donc rechargée seulement si
/// l'article change), sinon celle du téléphone, ou une icône sans image ou si
/// elle ne se charge pas.
class ShoppingItemThumbnail extends StatelessWidget {
  const ShoppingItemThumbnail({
    super.key,
    required this.item,
    this.localImage,
    required this.size,
  });

  final ShoppingItem item;
  final String? localImage;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl;
    final local = localImage;
    final cache = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: SizedBox.square(
          dimension: size,
          child: url == null
              ? local == null
                    ? const _Placeholder()
                    : Image.file(
                        File(local),
                        fit: BoxFit.cover,
                        cacheWidth: cache,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const _Placeholder(),
                      )
              : CachedNetworkImage(
                  imageUrl: url,
                  cacheKey: item.id.isEmpty
                      ? DonyImage.stableCacheKey(url)
                      : item.id,
                  fit: BoxFit.cover,
                  memCacheWidth: cache,
                  fadeInDuration: DonyDuration.base,
                  fadeInCurve: DonyCurve.enter,
                  placeholder: (context, _) => ColoredBox(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                  ),
                  errorWidget: (_, _, _) => const _Placeholder(),
                ),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ColoredBox(
      key: const Key('shopping-items-placeholder'),
      color: donyInsetCardColor(context),
      child: Center(
        child: DonyIcon('image', size: 22, color: cs.onSurfaceVariant),
      ),
    );
  }
}
