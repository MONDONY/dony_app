import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_cart_checks_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_item_thumbnail.dart';
import 'package:dony/features/shopping/presentation/shopping_price_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Mettez ces articles dans le panier », au-dessus de la page de la boutique
/// ouverte pour commander : photo, nom, taille et quantité, « Ouvrir » qui
/// charge la page de l'article dans le même écran, case à cocher et « 1 sur
/// 2 ». Repliable ; elle se replie seule quand tout est coché.
///
/// Doit vivre sous un [ShoppingCartChecksCubit]. Masquée du replay : la liste
/// d'achats d'une personne ne s'enregistre pas.
class ShoppingCartPanel extends StatelessWidget {
  const ShoppingCartPanel({
    super.key,
    required this.items,
    required this.onOpen,
  });

  final List<ShoppingItem> items;

  /// Charge la page de l'article dans la boutique ouverte.
  final void Function(ShoppingItem item) onOpen;

  /// Part de la hauteur de l'écran que peut prendre la liste, qui défile
  /// au-delà : la page de la boutique reste utilisable.
  static const double _listMaxShare = 0.26;

  /// Sous cette hauteur d'écran, « Ouvrir » replie la liste.
  static const double _smallScreen = 700;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final state = context.watch<ShoppingCartChecksCubit>().state;
    final cubit = context.read<ShoppingCartChecksCubit>();
    final height = MediaQuery.sizeOf(context).height;
    final h = DonyLayout.hPadding(context);
    final done = state.allDone;
    final accent = done ? cs.success : cs.primary;
    return DonyReplayMask(
      child: Material(
        key: const Key('shopping-cart-panel'),
        color: done ? cs.successLight : cs.primaryContainer,
        child: AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: const Key('shopping-cart-panel-header'),
                onTap: cubit.toggleCollapsed,
                excludeFromSemantics: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: h,
                      end: h - DonySpacing.sm,
                    ),
                    child: Row(
                      children: [
                        if (done) ...[
                          ExcludeSemantics(
                            child: DonyIcon(
                              'circle-check',
                              size: 20,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: DonySpacing.sm),
                        ],
                        Expanded(
                          child: Text(
                            done
                                ? l.shoppingCartPanelDone(state.total)
                                : l.shoppingCartPanelTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                        if (!done) ...[
                          const SizedBox(width: DonySpacing.sm),
                          Text(
                            l.shoppingCartPanelProgress(
                              state.done,
                              state.total,
                            ),
                            key: const Key('shopping-cart-panel-progress'),
                            style: tt.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                        IconButton(
                          key: const Key('shopping-cart-panel-toggle'),
                          tooltip: state.collapsed
                              ? l.shoppingCartPanelExpand
                              : l.shoppingCartPanelCollapse,
                          onPressed: cubit.toggleCollapsed,
                          icon: AnimatedRotation(
                            turns: state.collapsed ? 0 : 0.5,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            child: DonyIcon(
                              'chevron-down',
                              size: 20,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!state.collapsed)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: height * _listMaxShare,
                  ),
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsetsDirectional.only(
                      start: h - DonySpacing.sm,
                      end: h - DonySpacing.sm,
                      bottom: DonySpacing.sm,
                    ),
                    children: [
                      for (final item in items)
                        _Row(
                          item: item,
                          checked: state.checked.contains(
                            shoppingCartItemKey(item),
                          ),
                          onToggle: () =>
                              cubit.toggle(shoppingCartItemKey(item)),
                          onOpen: () {
                            cubit.opened(fold: height < _smallScreen);
                            onOpen(item);
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.checked,
    required this.onToggle,
    required this.onOpen,
  });

  final ShoppingItem item;
  final bool checked;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final key = shoppingCartItemKey(item);
    final extras = shoppingItemExtrasLabel(
      l,
      quantity: item.quantity,
      options: item.options,
    );
    return Padding(
      key: Key('shopping-cart-row-$key'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Semantics(
            label: l.shoppingCartItemInCart(item.name),
            child: Checkbox(
              key: Key('shopping-cart-check-$key'),
              value: checked,
              activeColor: cs.success,
              onChanged: (_) => onToggle(),
            ),
          ),
          ShoppingItemThumbnail(item: item, size: 44),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onToggle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.name,
                    maxLines: extras == null ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (extras != null)
                    Text(
                      extras,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.xs),
          if (checked)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DonySpacing.md),
              child: Text(
                l.shoppingCartItemDone,
                style: tt.labelLarge?.copyWith(
                  color: cs.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            TextButton(
              key: Key('shopping-cart-open-$key'),
              onPressed: onOpen,
              style: TextButton.styleFrom(
                minimumSize: const Size(kDonyMinTapTarget, kDonyMinTapTarget),
              ),
              child: Text(l.shoppingCartItemOpen, maxLines: 1, softWrap: false),
            ),
        ],
      ),
    );
  }
}
