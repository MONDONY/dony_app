import 'dart:async';
import 'dart:io';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Feuille « Ma sélection », ouverte par le sac de la barre du site d'un
/// marchand : les articles de la sélection Yadony, boutique par boutique.
///
/// Une puce par boutique s'il y en a plusieurs (une demande porte une seule
/// boutique), la boutique du site choisie d'abord ; une ligne par article
/// de la boutique choisie (vignette de l'image gardée sur le téléphone, nom
/// sur deux lignes, prix ou « Prix non lu », « Retirer ») ; un texte quand
/// la sélection est vide. Pied collant : « Trouver un voyageur », grisé sans
/// article, qui garde l'achat en brouillon avec les articles de la boutique
/// choisie (`ShoppingSelectionCubit.findTraveler`) puis ouvre la recherche
/// des trajets en avion.
///
/// Masquée du replay. Ouverture mesurée (`shopping_selection_opened`).
abstract final class ShoppingSelectionSheet {
  /// Nom de la feuille dans les mesures d'écran (`/sheet/...`).
  static const analyticsName = 'shopping/selection';

  static Future<void> show(
    BuildContext context, {
    required String initialMerchantKey,
  }) {
    // Lu avant la feuille : elle vit sur le navigateur racine.
    final router = GoRouter.maybeOf(context);
    // Écrit par les gestes (puce touchée) ; disposé par le State du contenu,
    // jamais en `whenComplete` : la feuille reste affichée pendant son
    // animation de sortie.
    final chosen = ValueNotifier<String>(initialMerchantKey);
    var going = false;
    return DonyBottomSheet.show<void>(
      context,
      maskReplay: true,
      analyticsName: analyticsName,
      title: context.l10n.shoppingSelectionTitle,
      wrapper: (child) => BlocProvider<ShoppingSelectionCubit>(
        create: (_) => getIt<ShoppingSelectionCubit>()..selectionOpened(),
        child: child,
      ),
      stickyBottom: ValueListenableBuilder<String>(
        valueListenable: chosen,
        builder: (context, chosenKey, _) =>
            BlocBuilder<ShoppingSelectionCubit, ShoppingSelectionState>(
              builder: (context, state) {
                final key = shoppingSelectionShownMerchant(
                  state.items,
                  chosenKey,
                );
                final hasItems = state.items.any((i) => i.merchantKey == key);
                return DonyButton(
                  key: const Key('shopping-selection-find-traveler'),
                  label: context.l10n.shoppingFindTraveler,
                  iconAsset: 'plane',
                  onPressed: hasItems
                      ? () {
                          if (going) return;
                          going = true;
                          context.read<ShoppingSelectionCubit>().findTraveler(
                            key,
                          );
                          Navigator.of(context).pop();
                          router?.go(
                            kShoppingFindTravelerRoute,
                            extra: const HomeSearchFilters(
                              transportMode: TransportMode.plane,
                            ),
                          );
                        }
                      : null,
                );
              },
            ),
      ),
      child: _SelectionContent(chosen: chosen),
    );
  }
}

/// Boutique affichée : celle choisie si elle a des articles, sinon la
/// première de la sélection (ouverte depuis une boutique sans article, ou
/// dernier article de la boutique retiré), sinon celle choisie.
@visibleForTesting
String shoppingSelectionShownMerchant(
  List<ShoppingSelectionItem> items,
  String chosen,
) {
  if (items.isEmpty || items.any((i) => i.merchantKey == chosen)) {
    return chosen;
  }
  return items.first.merchantKey;
}

class _SelectionContent extends StatefulWidget {
  const _SelectionContent({required this.chosen});

  final ValueNotifier<String> chosen;

  @override
  State<_SelectionContent> createState() => _SelectionContentState();
}

class _SelectionContentState extends State<_SelectionContent> {
  @override
  void dispose() {
    widget.chosen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShoppingSelectionCubit, ShoppingSelectionState>(
      builder: (context, state) => ValueListenableBuilder<String>(
        valueListenable: widget.chosen,
        builder: (context, chosenKey, _) => _content(
          context,
          state.items,
          shoppingSelectionShownMerchant(state.items, chosenKey),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    List<ShoppingSelectionItem> items,
    String shown,
  ) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    if (items.isEmpty) {
      return Padding(
        key: const Key('shopping-selection-empty'),
        padding: const EdgeInsets.symmetric(vertical: DonySpacing.xl),
        child: Column(
          children: [
            ExcludeSemantics(
              child: DonyIcon(
                'shopping-bag',
                size: 40,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: DonySpacing.md),
            Text(
              l.shoppingSelectionEmpty,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
    final merchants = <String, String>{
      for (final i in items) i.merchantKey: i.merchantName,
    };
    final shownItems = [
      for (final i in items)
        if (i.merchantKey == shown) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (merchants.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final MapEntry(:key, :value) in merchants.entries)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: DonySpacing.sm,
                    ),
                    child: DonyChip(
                      key: Key('shopping-selection-merchant-$key'),
                      label: value,
                      selected: key == shown,
                      singleLine: true,
                      onTap: () => widget.chosen.value = key,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: DonySpacing.base),
        ],
        Text(
          l.shoppingSelectionItems(shownItems.length),
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: DonySpacing.sm),
        for (final item in shownItems) ...[
          _ItemRow(
            item: item,
            onRemove: () => unawaited(
              context.read<ShoppingSelectionCubit>().remove(item.localId),
            ),
          ),
          if (item != shownItems.last) const Divider(height: DonySpacing.base),
        ],
      ],
    );
  }
}

/// Ligne d'un article : vignette, nom, prix, « Retirer ».
class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.onRemove});

  final ShoppingSelectionItem item;
  final VoidCallback onRemove;

  static const double _thumb = 56;

  /// Prix dans sa devise ; une devise hors du catalogue de l'app garde son
  /// code (jamais affichée en euros par erreur).
  static String _price(double amount, String currency) =>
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
      key: Key('shopping-selection-item-${item.localId}'),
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
                      ? _price(amount, currency)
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
            key: Key('shopping-selection-remove-${item.localId}'),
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

/// Vignette de l'image gardée sur le téléphone, ou une icône sans image.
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
