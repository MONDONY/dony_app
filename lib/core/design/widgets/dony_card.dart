import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DonyCard extends StatelessWidget {
  const DonyCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.elevated = false,
    this.radius = DonyRadius.card,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  /// Arrondi de la surface. À ne changer que pour un squelette qui doit garder
  /// l'arrondi de la carte qu'il remplace ([DonyRadius.tripCard]).
  final double radius;

  /// Retour tactile au press (léger enfoncement, ombre atténuée). À réserver aux
  /// cartes qui doivent se lire comme des objets cliquables (hub Activités).
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final inner = Padding(
      padding: padding ?? const EdgeInsets.all(DonySpacing.base),
      child: child,
    );

    final onTap = this.onTap;
    if (elevated) {
      return _ElevatedDonyCard(onTap: onTap, radius: radius, child: inner);
    }

    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: _cardDecoration(context, radius),
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null
              ? inner
              : InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
                  borderRadius: BorderRadius.circular(radius),
                  child: inner,
                ),
        ),
      ),
    );
  }
}

/// Surface commune à toutes les [DonyCard] : arrondi, ombre légère et contour
/// atténué, qui redevient plein en contraste élevé. Le contour garde la carte
/// lisible en thème sombre, où l'ombre porte peu.
BoxDecoration _cardDecoration(
  BuildContext context,
  double radius, {
  List<BoxShadow> shadows = DonyShadow.sm,
}) {
  final cs = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: cs.surface,
    borderRadius: BorderRadius.circular(radius),
    border: context.a11y.highContrast
        ? Border.all(color: cs.outline, width: 1.5)
        : Border.all(color: cs.outline.withValues(alpha: 0.6)),
    boxShadow: shadows,
  );
}

/// Carte surélevée avec retour tactile.
///
/// Même surface que la carte simple. Au press : léger scale + ombre réduite,
/// interruptible.
class _ElevatedDonyCard extends StatefulWidget {
  const _ElevatedDonyCard({
    required this.child,
    required this.radius,
    this.onTap,
  });

  final Widget child;
  final double radius;
  final VoidCallback? onTap;

  @override
  State<_ElevatedDonyCard> createState() => _ElevatedDonyCardState();
}

class _ElevatedDonyCardState extends State<_ElevatedDonyCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    const duration = Duration(milliseconds: 120);

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: duration,
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: _cardDecoration(
          context,
          widget.radius,
          shadows: _pressed ? DonyShadow.xs : DonyShadow.sm,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    widget.onTap!();
                  },
            onHighlightChanged: _setPressed,
            borderRadius: radius,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
