import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Un bouton d'une décision.
@immutable
class ShoppingDecisionButton {
  const ShoppingDecisionButton({
    required this.buttonKey,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final Key buttonKey;
  final String label;

  /// Nul : grisé.
  final VoidCallback? onPressed;
  final bool loading;
}

/// « Refuser », « Autre prix » et « Accepter ».
///
/// Sur une ligne s'ils y tiennent à la taille normale du texte, chacun prenant
/// la place de son libellé ; sinon « Accepter » en pleine largeur au-dessus des
/// deux autres. Un libellé n'est jamais rétréci.
class ShoppingDecisionButtons extends StatelessWidget {
  const ShoppingDecisionButtons({
    super.key,
    required this.decline,
    required this.accept,
    this.other,
    this.compact = false,
  });

  final ShoppingDecisionButton decline;
  final ShoppingDecisionButton? other;
  final ShoppingDecisionButton accept;

  /// Clavier ouvert : boutons plus bas.
  final bool compact;

  static const double _gap = DonySpacing.sm;

  /// Marges du bouton, et de quoi ne jamais tomber juste.
  static const double _padding = DonySpacing.base * 2 + 4;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(ShoppingDecisionButton button) {
      final painter = TextPainter(
        text: TextSpan(text: button.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width + _padding;
      painter.dispose();
      return width;
    }

    final others = [decline, ?other];
    return LayoutBuilder(
      builder: (context, space) {
        final row = _fit([...others, accept], widthOf, space.maxWidth);
        if (row != null) return row;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            _button(accept),
            _fit(others, widthOf, space.maxWidth) ??
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [for (final b in others.reversed) _button(b)],
                ),
          ],
        );
      },
    );
  }

  /// [buttons] sur une ligne de [max], nul s'ils n'y tiennent pas.
  Widget? _fit(
    List<ShoppingDecisionButton> buttons,
    double Function(ShoppingDecisionButton) widthOf,
    double max,
  ) {
    final widths = [for (final b in buttons) widthOf(b)];
    final free =
        max - _gap * (buttons.length - 1) - widths.fold<double>(0, _sum);
    if (free < 0) return null;
    return Row(
      spacing: _gap,
      children: [
        for (final (i, b) in buttons.indexed)
          Expanded(
            flex: math.max(
              1,
              ((widths[i] + free / buttons.length) * 10).round(),
            ),
            child: _button(b),
          ),
      ],
    );
  }

  static double _sum(double a, double b) => a + b;

  Widget _button(ShoppingDecisionButton b) => DonyButton(
    key: b.buttonKey,
    label: b.label,
    flat: true,
    compact: compact,
    isLoading: b.loading,
    variant: identical(b, accept)
        ? DonyButtonVariant.primary
        : identical(b, decline)
        ? DonyButtonVariant.ghost
        : DonyButtonVariant.secondary,
    onPressed: b.onPressed,
  );
}
