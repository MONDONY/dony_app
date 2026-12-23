import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/external_url_launcher.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Articles de la sélection d'une demande achat en ligne, vus par le voyageur
/// avant de répondre (ou par l'expéditeur, [forTraveler] faux) : une ligne par
/// article, vignette de 56 dp, nom sur deux lignes, quantité et précisions
/// (deux lignes au plus, absentes pour 1 sans précisions), prix dans la
/// devise du lecteur (« ≈ converti (original) », `shoppingPriceLabel`) ou
/// « Prix non indiqué », et « Voir l'article ».
///
/// « Voir l'article » ouvre la page de l'article dans le navigateur du
/// téléphone ([ExternalUrlLauncher], jamais la WebView Yadony ni une route),
/// et seulement si l'adresse est un `https` sans identifiants ni fragment :
/// l'app la revérifie, elle ne fait pas confiance au serveur. Une ligne dont
/// l'adresse n'est pas sûre n'a pas de lien. Le nom est un texte, jamais
/// interprété.
///
/// [onOpenItem] remplace ce navigateur : « En cours » de la vitrine ouvre
/// l'article dans le site du marchand, dans l'app. L'adresse y passe la même
/// vérification avant l'appel, et `shopping_item_link_opened` n'est pas
/// mesuré (l'appelant mesure son geste).
///
/// Au-delà de [maxRows] lignes, « + N autres articles » ouvre une feuille avec
/// la liste entière (sans bouton). Sous `DonyReplayMask` : ni un nom, ni une
/// image d'article ne part dans le replay.
///
/// Mesure `shopping_item_link_opened` : la boutique ([merchantCode] de la
/// vitrine, comme `shopping_parcel_created`, sinon le nom d'une boutique
/// connue seulement) et le rôle, jamais le nom, le lien, le prix ni l'image.
class ShoppingItemsList extends StatelessWidget {
  const ShoppingItemsList({
    super.key,
    required this.items,
    this.maxRows = 3,
    this.forTraveler = true,
    this.merchantCode,
    this.merchantName,
    this.launcher,
    this.onOpenItem,
    this.localImages = const {},
  });

  final List<ShoppingItem> items;

  /// Photos gardées sur le téléphone, par identifiant d'article, pour un
  /// article que le back ne connaît pas encore (proposition pas envoyée).
  final Map<String, String> localImages;

  /// Lignes montrées avant « + N autres articles ».
  final int maxRows;
  final bool forTraveler;
  final String? merchantCode;
  final String? merchantName;

  /// Injecté en test ; sinon celui du conteneur.
  final ExternalUrlLauncher? launcher;

  /// Ouvre un article à la place du navigateur du téléphone. Depuis la liste
  /// entière, la feuille se ferme d'abord.
  final void Function(ShoppingItem item)? onOpenItem;

  @override
  Widget build(BuildContext context) {
    final shown = items.length > maxRows ? items.take(maxRows).toList() : items;
    final hidden = items.length - shown.length;
    return DonyReplayMask(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const Divider(height: DonySpacing.base),
            _ItemRow(
              item: shown[i],
              localImage: localImages[shown[i].id],
              onOpen: () => unawaited(_open(context, shown[i])),
            ),
          ],
          if (hidden > 0)
            ShoppingMoreItemsLink(
              buttonKey: const Key('shopping-items-more'),
              count: hidden,
              onTap: () => unawaited(_showAll(context)),
            ),
        ],
      ),
    );
  }

  Future<void> _showAll(BuildContext context) {
    final l = context.l10n;
    final open = onOpenItem;
    return DonyBottomSheet.show<void>(
      context,
      title: l.shoppingItemsSheetTitle,
      maskReplay: true,
      child: Builder(
        builder: (sheetContext) => ShoppingItemsList(
          items: items,
          localImages: localImages,
          maxRows: items.length,
          forTraveler: forTraveler,
          merchantCode: merchantCode,
          merchantName: merchantName,
          launcher: launcher,
          onOpenItem: open == null
              ? null
              : (item) {
                  // Un second appui pendant la fermeture fermerait l'écran
                  // dessous.
                  if (!(ModalRoute.of(sheetContext)?.isCurrent ?? false)) {
                    return;
                  }
                  Navigator.of(sheetContext).pop();
                  open(item);
                },
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, ShoppingItem item) async {
    if (!_canOpen(item)) return;
    final open = onOpenItem;
    if (open != null) {
      open(item);
      return;
    }
    final opener =
        launcher ?? getItSafe<ExternalUrlLauncher>() ?? ExternalUrlLauncher();
    final opened = await opener.open(item.productUrl);
    if (opened) {
      unawaited(
        getItSafe<AnalyticsService>()?.logEvent(
          AnalyticsEvents.shoppingItemLinkOpened,
          properties: shoppingEventProperties(
            merchant:
                shoppingVitrineAnalyticsCode(merchantCode) ??
                shoppingMerchantAnalyticsCode(name: merchantName),
            role: forTraveler ? 'traveler' : 'sender',
          ),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    DonySnackbar.show(
      context,
      message: context.l10n.shoppingItemOpenFailed,
      type: DonySnackbarType.error,
    );
  }
}

/// L'adresse de l'article est un `https` sûr (revérifié à chaque ouverture).
bool _canOpen(ShoppingItem item) =>
    isValidShoppingItemUrl(item.productUrl.toString());

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.localImage,
    required this.onOpen,
  });

  final ShoppingItem item;
  final String? localImage;
  final VoidCallback onOpen;

  static const double _thumb = 56;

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
    return Row(
      key: Key('shopping-items-row-${item.id}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Thumbnail(item: item, localImage: localImage, size: _thumb),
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
                  key: Key('shopping-items-extras-${item.id}'),
                  maxLines: 2,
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
                    : l.shoppingItemNoPrice,
                key: Key('shopping-items-price-${item.id}'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(
                  color: priced ? cs.onSurface : cs.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (_canOpen(item))
                ShoppingItemOpenLink(
                  buttonKey: Key('shopping-items-open-${item.id}'),
                  name: item.name,
                  onOpen: onOpen,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Vignette de l'article : l'image servie (URL signée d'une heure, mise en
/// cache sur l'identifiant de l'article, donc rechargée seulement si
/// l'article change), sinon celle du téléphone, ou une icône sans image ou si
/// elle ne se charge pas.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.item,
    required this.localImage,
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
