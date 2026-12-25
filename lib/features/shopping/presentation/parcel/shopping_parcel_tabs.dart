import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/get_it_safe.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_tab_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_parcel_unread_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Les deux onglets du colis d'un achat en ligne, sous la barre du haut :
/// « Colis » et « Discussion », avec le nombre de messages non lus tant que la
/// discussion n'est pas ouverte. Lit [ShoppingParcelTabCubit] au-dessus d'elle.
class ShoppingParcelTabs extends StatefulWidget implements PreferredSizeWidget {
  const ShoppingParcelTabs({
    super.key,
    required this.bidId,
    required this.role,
  });

  final String bidId;

  /// Rôle du lecteur pour la mesure : `sender` ou `traveler`.
  final String role;

  @override
  Size get preferredSize => const Size.fromHeight(
    DonySpacing.xs + kDonyMinTapTarget + DonySpacing.sm + 1,
  );

  @override
  State<ShoppingParcelTabs> createState() => _ShoppingParcelTabsState();
}

class _ShoppingParcelTabsState extends State<ShoppingParcelTabs> {
  /// Au-delà, « Discussion » et sa pastille ne tiendraient plus dans une
  /// demi-largeur de téléphone. Même plafond que les onglets de Material.
  static const double _maxTextScale = 1.3;

  late final ShoppingParcelUnreadCubit? _unread =
      getItSafe<ShoppingParcelUnreadCubit>()?..watch(widget.bidId);

  @override
  void dispose() {
    unawaited(_unread?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = _unread;
    return Container(
      height: widget.preferredSize.height,
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.xs,
        DonySpacing.base,
        DonySpacing.sm,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maxTextScale,
        child: unread == null
            ? _tabs(context, 0)
            : BlocBuilder<ShoppingParcelUnreadCubit, int>(
                bloc: unread,
                builder: _tabs,
              ),
      ),
    );
  }

  Widget _tabs(BuildContext context, int unread) {
    final l = context.l10n;
    final cubit = context.watch<ShoppingParcelTabCubit>();
    Widget tab(ShoppingParcelTab tab, String icon, String label, int unread) =>
        Expanded(
          child: _Tab(
            key: Key('shopping-parcel-tab-${tab.name}'),
            icon: icon,
            label: label,
            selected: cubit.state == tab,
            unread: cubit.state == tab ? 0 : unread,
            onTap: () => cubit.select(tab, role: widget.role),
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DonySpacing.xs,
      children: [
        tab(ShoppingParcelTab.parcel, 'package', l.shoppingParcelTabParcel, 0),
        tab(
          ShoppingParcelTab.discussion,
          'message-circle',
          l.shoppingParcelTabDiscussion,
          unread,
        ),
      ],
    );
  }
}

/// Pilule pleine : bleu nuit ouverte, gris clair sinon.
class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.unread,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final int unread;
  final VoidCallback onTap;

  static const double _iconMaxScale = 1.15;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ink = selected ? cs.onInverseSurface : cs.onSurfaceVariant;
    final radius = BorderRadius.circular(DonyRadius.full);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: unread > 0
          ? '$label, ${context.l10n.shoppingParcelTabUnread(unread)}'
          : label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? cs.inverseSurface : cs.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: context.a11y.highContrast && !selected
              ? BorderSide(color: cs.outline, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: DonySpacing.sm,
            children: [
              // En grand texte, sa place revient au libellé et à la pastille.
              if (MediaQuery.textScalerOf(context).scale(1) <= _iconMaxScale)
                DonyIcon(icon, size: 18, color: ink),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: ink),
              ),
              if (unread > 0) _UnreadBadge(unread),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge(this.count);

  final int count;

  static const int _max = 99;
  static const double _size = 20;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: const Key('shopping-parcel-unread'),
      constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
      padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
      decoration: BoxDecoration(
        color: cs.error,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          count > _max ? '$_max+' : '$count',
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: cs.onError,
            height: 1.2,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
