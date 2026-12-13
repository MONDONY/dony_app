import 'package:dony/core/widgets/dony_icon.dart';
import 'package:flutter/material.dart';

/// Bouton rond « − » / « + » d'un compteur (poids de la demande, poids réel à
/// la réception d'un achat en ligne) : contour pour « − », plein pour « + »,
/// grisé quand [onPressed] est nul. [size] pt de côté, 56 par défaut.
class RoundStepButton extends StatelessWidget {
  const RoundStepButton({
    super.key,
    required this.iconAsset,
    required this.semanticLabel,
    required this.filled,
    required this.onPressed,
    this.size = 56,
  });

  final String iconAsset;
  final String semanticLabel;
  final bool filled;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    final Color background;
    final Color foreground;
    final BorderSide side;
    if (!enabled) {
      background = cs.surfaceContainerLow;
      foreground = cs.onSurfaceVariant;
      side = BorderSide(color: cs.outline);
    } else if (filled) {
      background = cs.primary;
      foreground = cs.onPrimary;
      side = BorderSide(color: cs.primary, width: 2);
    } else {
      background = cs.surface;
      foreground = cs.primary;
      side = BorderSide(color: cs.primary, width: 2);
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: background,
        shape: CircleBorder(side: side),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: DonyIcon(
                iconAsset,
                size: size * 26 / 56,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
