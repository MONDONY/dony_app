import 'package:dony/core/design/accessibility_scope.dart';
import 'package:dony/core/design/tokens/spacing_tokens.dart';
import 'package:dony/core/design/utils/dony_layout.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Barre d'actions fixe au bas d'un écran : fond de surface, filet haut et
/// marges resserrées ([DonyLayout.actionBarGap]).
///
/// Une seule règle pour toute l'app : aucun écran n'ajoute lui-même la marge
/// de la zone sûre sous ses boutons. Deux ou trois actions se posent avec
/// [DonyActionRow], qui passe sur deux lignes quand elles ne tiennent pas.
class DonyActionBar extends StatelessWidget {
  const DonyActionBar({
    super.key,
    required this.child,
    this.aboveKeyboard = false,
    this.boxShadow,
  });

  /// Air entre le filet et le premier élément de la barre.
  static const double topPadding = 10;

  final Widget child;

  /// Barre posée dans `Scaffold.bottomNavigationBar`, que le clavier recouvre :
  /// elle remonte alors de sa hauteur.
  final bool aboveKeyboard;

  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = DonyLayout.hPadding(context);
    final keyboard = aboveKeyboard ? DonyLayout.keyboardPadding(context) : 0.0;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
        boxShadow: boxShadow,
      ),
      padding: EdgeInsets.fromLTRB(
        h,
        topPadding,
        h,
        keyboard + DonyLayout.actionBarBottom(context),
      ),
      child: SafeArea(top: false, bottom: false, child: child),
    );
  }
}

/// Une action d'une [DonyActionRow] : la description d'un [DonyButton], dont la
/// rangée doit pouvoir mesurer le libellé avant de le poser.
@immutable
class DonyBarAction {
  const DonyBarAction({
    this.key,
    required this.label,
    required this.onPressed,
    this.iconAsset,
    this.iconRightAsset,
    this.variant = DonyButtonVariant.primary,
    this.flat = true,
    this.isLoading = false,
    this.wrap,
  });

  final Key? key;
  final String label;
  final VoidCallback? onPressed;
  final String? iconAsset;
  final String? iconRightAsset;
  final DonyButtonVariant variant;
  final bool flat;
  final bool isLoading;

  /// Enveloppe le bouton une fois construit (zone de toucher d'un bouton
  /// éteint, par exemple).
  final Widget Function(Widget button)? wrap;

  Widget _button({bool icons = true, DonyButtonVariant? variant}) {
    final button = DonyButton(
      key: key,
      label: label,
      onPressed: onPressed,
      iconAsset: icons ? iconAsset : null,
      iconRightAsset: icons ? iconRightAsset : null,
      variant: variant ?? this.variant,
      flat: flat,
      isLoading: isLoading,
    );
    return wrap?.call(button) ?? button;
  }

  int get _iconCount =>
      (iconAsset == null ? 0 : 1) + (iconRightAsset == null ? 0 : 1);
}

/// Deux ou trois actions sur une seule ligne : [lead] en rond (icône seule,
/// son libellé reste lu et montré à l'appui long), [secondary], puis [primary].
///
/// Les libellés sont mesurés à la taille du thème et à l'échelle de texte du
/// téléphone. Quand ils ne tiennent pas, rien ne rétrécit et rien n'est
/// coupé : les icônes partent d'abord, puis les boutons passent sur deux
/// lignes ([lead] redevient un bouton avec son texte), et en dernier recours
/// chacun prend toute la largeur, le principal en haut.
class DonyActionRow extends StatelessWidget {
  const DonyActionRow({
    super.key,
    required this.primary,
    this.secondary,
    this.lead,
    this.secondaryFlex = 1,
    this.primaryFlex = 2,
    this.leadStackedVariant = DonyButtonVariant.secondary,
  });

  final DonyBarAction primary;
  final DonyBarAction? secondary;

  /// Action d'appoint. Elle doit porter une [DonyBarAction.iconAsset].
  final DonyBarAction? lead;

  final int secondaryFlex;
  final int primaryFlex;

  /// Style de [lead] quand elle passe sous les autres, avec son texte.
  final DonyButtonVariant leadStackedVariant;

  static const double gap = 10;
  static const double _leadSize = 54;

  /// Marges intérieures du bouton, plus 2 px pour un éventuel contour.
  static const double _inner = 2 * DonySpacing.base + 2;
  static const double _iconWidth = 18 + DonySpacing.xs;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final rowWidth = lead == null ? width : width - _leadSize - gap;

      for (final icons in const [true, false]) {
        if (_fits(context, rowWidth, icons: icons)) {
          return _line(icons: icons, withLead: true);
        }
      }

      final below = lead?._button(variant: leadStackedVariant);
      if (secondary != null && below != null) {
        for (final icons in const [true, false]) {
          if (_fits(context, width, icons: icons)) {
            return _stack([_line(icons: icons, withLead: false), below]);
          }
        }
      }
      return _stack([primary._button(), ?secondary?._button(), ?below]);
    },
  );

  Widget _line({required bool icons, required bool withLead}) => Row(
    children: [
      if (lead case final action? when withLead) ...[
        _LeadButton(action),
        const SizedBox(width: gap),
      ],
      if (secondary case final action?) ...[
        Expanded(
          flex: secondaryFlex,
          child: action._button(icons: icons),
        ),
        const SizedBox(width: gap),
      ],
      Expanded(
        flex: primaryFlex,
        child: primary._button(icons: icons),
      ),
    ],
  );

  static Widget _stack(List<Widget> rows) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, row) in rows.indexed) ...[
        if (i > 0) const SizedBox(height: DonySpacing.sm),
        row,
      ],
    ],
  );

  bool _fits(BuildContext context, double width, {required bool icons}) {
    final other = secondary;
    if (other == null) return _labelFits(context, primary, width, icons: icons);
    final row = width - gap;
    final flex = secondaryFlex + primaryFlex;
    return _labelFits(
          context,
          other,
          row * secondaryFlex / flex,
          icons: icons,
        ) &&
        _labelFits(context, primary, row * primaryFlex / flex, icons: icons);
  }

  static bool _labelFits(
    BuildContext context,
    DonyBarAction action,
    double width, {
    required bool icons,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: action.label,
        style: Theme.of(context).textTheme.labelLarge,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final label = painter.width;
    painter.dispose();
    final iconsWidth = icons ? action._iconCount * _iconWidth : 0.0;
    return label + iconsWidth + _inner <= width;
  }
}

/// Action d'appoint en rond, à gauche de la rangée.
class _LeadButton extends StatelessWidget {
  const _LeadButton(this.action);

  final DonyBarAction action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final onPressed = action.isLoading ? null : action.onPressed;
    final button = IconButton(
      key: action.key,
      tooltip: action.label,
      onPressed: onPressed == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPressed();
            },
      style: IconButton.styleFrom(
        fixedSize: const Size.square(DonyActionRow._leadSize),
        minimumSize: const Size.square(DonyActionRow._leadSize),
        padding: EdgeInsets.zero,
        foregroundColor: cs.onSurface,
        side: BorderSide(
          color: context.a11y.highContrast ? cs.onSurface : cs.outline,
          width: 1.5,
        ),
      ),
      icon: Builder(
        builder: (context) => DonyIcon(
          action.iconAsset!,
          size: 22,
          color: IconTheme.of(context).color,
        ),
      ),
    );
    return action.wrap?.call(button) ?? button;
  }
}
