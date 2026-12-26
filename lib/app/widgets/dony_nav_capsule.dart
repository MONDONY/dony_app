import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:dony/app/nav_bar_compact_cubit.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// Mesures de la capsule flottante de la barre d'onglets.
abstract final class DonyNavMetrics {
  static const double height = 54;
  static const double compactHeight = 42;
  static const double compactWidth = 268;

  /// Hauteur touchable des onglets, même quand la capsule est plus fine.
  static const double touchHeight = height;

  /// Marge intérieure entre le bord de la capsule et la pastille.
  static const double inset = 4;

  /// Air entre le contenu de la page et le haut de la capsule.
  static const double topGap = 12;

  /// Largeur maximale, pour une tablette ou un téléphone couché.
  static const double maxWidth = 480;

  /// Barre de gestes la plus haute (iPhone : 34). Au-delà, le téléphone affiche
  /// ses boutons retour, accueil et applications.
  static const double _gestureInsetMax = 34;

  static bool hasSystemButtons(double safeBottom) =>
      safeBottom > _gestureInsetMax;

  /// Distance entre le bas de l'écran et la capsule, selon la marge système.
  static double bottomGap(double safeBottom) {
    if (hasSystemButtons(safeBottom)) return safeBottom + DonySpacing.md;
    return safeBottom == 0 ? DonySpacing.base : DonySpacing.xl;
  }

  /// Hauteur occupée en bas de l'écran, marge système comprise. Elle ne change
  /// pas quand la capsule se réduit : les pages ne bougent pas.
  static double slotHeight(double safeBottom) =>
      topGap + height + bottomGap(safeBottom);
}

/// Capsule flottante de la barre d'onglets : fond arrondi détaché des bords,
/// pastille qui glisse sous l'onglet choisi, réduction pilotée par [compact].
///
/// La réduction anime la capsule sans reconstruire [itemsBuilder] : les
/// onglets écoutent des compteurs en direct, les rebâtir à chaque image
/// rouvrirait ces écoutes.
class DonyNavCapsule extends StatefulWidget {
  const DonyNavCapsule({
    super.key,
    required this.currentIndex,
    required this.itemCount,
    required this.itemsBuilder,
    this.compact,
  });

  final int currentIndex;
  final int itemCount;

  /// Onglets, avec la progression de la réduction (0 entière, 1 réduite).
  final List<Widget> Function(Animation<double> compactness) itemsBuilder;

  /// Sans cubit, la capsule reste entière.
  final NavBarCompactCubit? compact;

  @override
  State<DonyNavCapsule> createState() => _DonyNavCapsuleState();
}

class _DonyNavCapsuleState extends State<DonyNavCapsule>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 300);
  static const _curve = Cubic(0.2, 0, 0, 1);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );
  StreamSubscription<bool>? _sub;
  bool _reduceMotion = false;
  bool _screenReader = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _screenReader = MediaQuery.accessibleNavigationOf(context);
    _apply(widget.compact?.state ?? false);
  }

  @override
  void didUpdateWidget(DonyNavCapsule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.compact == widget.compact) return;
    unawaited(_sub?.cancel());
    _listen();
    _apply(widget.compact?.state ?? false);
  }

  void _listen() => _sub = widget.compact?.stream.listen(_apply);

  void _apply(bool compact) {
    // Avec un lecteur d'écran, la barre garde toujours sa taille entière.
    final target = compact && !_screenReader ? 1.0 : 0.0;
    if (_reduceMotion) {
      _controller.value = target;
    } else {
      unawaited(_controller.animateTo(target, curve: _curve));
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = context.a11y.highContrast;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    final items = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in widget.itemsBuilder(_controller))
          Expanded(child: item),
      ],
    );

    return SizedBox(
      height: DonyNavMetrics.slotHeight(safeBottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          // Petit téléphone : marge réduite, « Rechercher » garde de l'air.
          final margin = screenWidth < 380 ? DonySpacing.sm : DonySpacing.base;
          final fullWidth = math.min(
            screenWidth - 2 * margin,
            DonyNavMetrics.maxWidth,
          );
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Boutons retour, accueil et applications du téléphone : ils
              // gardent un fond uni, sans contenu qui défile derrière.
              if (DonyNavMetrics.hasSystemButtons(safeBottom))
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: safeBottom,
                  child: ColoredBox(
                    key: const Key('nav-system-buttons-backdrop'),
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
                ),
              AnimatedBuilder(
                animation: _controller,
                child: items,
                builder: (context, child) {
                  final t = _controller.value;
                  final width = lerpDouble(
                    fullWidth,
                    math.min(DonyNavMetrics.compactWidth, fullWidth),
                    t,
                  )!;
                  final height = lerpDouble(
                    DonyNavMetrics.height,
                    DonyNavMetrics.compactHeight,
                    t,
                  )!;
                  final capsule = Container(
                    key: const Key('nav-capsule'),
                    width: width,
                    height: height,
                    padding: const EdgeInsets.symmetric(
                      horizontal: DonyNavMetrics.inset,
                    ),
                    decoration: BoxDecoration(
                      color: isDark && !highContrast
                          ? DonyColors.neutralDark200
                          : cs.surface,
                      borderRadius: BorderRadius.circular(DonyRadius.full),
                      border: donyCardBorder(context),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.5)
                              : DonyColors.ink800.withValues(alpha: 0.18),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                        if (!isDark)
                          BoxShadow(
                            color: DonyColors.ink800.withValues(alpha: 0.10),
                            blurRadius: 3,
                            offset: const Offset(0, 1),
                          ),
                      ],
                    ),
                    child: _SlidingPill(
                      index: widget.currentIndex,
                      count: widget.itemCount,
                      duration: _reduceMotion ? Duration.zero : _duration,
                      color: isDark
                          ? DonyColors.blueDark100
                          : DonyColors.blue100,
                    ),
                  );
                  // Les onglets gardent leur hauteur touchable : ils dépassent
                  // la capsule réduite, d'autant au-dessus que dessous.
                  return Positioned(
                    bottom:
                        DonyNavMetrics.bottomGap(safeBottom) -
                        (DonyNavMetrics.touchHeight - height) / 2,
                    width: width,
                    height: DonyNavMetrics.touchHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        capsule,
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DonyNavMetrics.inset,
                          ),
                          child: child,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Pastille de l'onglet choisi, qui glisse d'un onglet à l'autre.
class _SlidingPill extends StatelessWidget {
  const _SlidingPill({
    required this.index,
    required this.count,
    required this.duration,
    required this.color,
  });

  final int index;
  final int count;
  final Duration duration;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedAlign(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment(count < 2 ? 0 : 2 * index / (count - 1) - 1, 0),
      child: FractionallySizedBox(
        widthFactor: 1 / count,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DonyNavMetrics.inset),
          child: DecoratedBox(
            key: const Key('nav-active-pill'),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(DonyRadius.full),
            ),
          ),
        ),
      ),
    );
  }
}
