import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Barre d'onglets réduite (`true`) ou entière (`false`), selon le défilement
/// de l'écran affiché.
///
/// Descendre dans la page réduit la capsule pour laisser voir le contenu ;
/// remonter, arriver en haut ou en bas, ou changer d'onglet la rend entière.
class NavBarCompactCubit extends Cubit<bool> {
  NavBarCompactCubit() : super(false);

  /// Distance à parcourir dans un même sens avant de changer d'état : un doigt
  /// qui tremble ne fait pas clignoter la barre.
  static const double directionThreshold = 12;

  /// Zone, en haut et en bas de la page, où la barre reste entière.
  static const double edgeZone = 24;

  /// Une page qui défile de moins que cela ne réduit jamais la barre.
  static const double minScrollExtent = 160;

  double _travelled = 0;

  /// Défilement de [delta] points (positif en descendant).
  void scrolled(ScrollMetrics metrics, double delta) {
    // Les carrousels horizontaux des pages ne concernent pas la barre.
    if (metrics.axis != Axis.vertical) return;
    if (_mustStayExpanded(metrics)) {
      expand();
      return;
    }
    if (delta == 0) return;
    _travelled = _travelled.sign == delta.sign ? _travelled + delta : delta;
    if (_travelled >= directionThreshold) {
      _set(true);
    } else if (_travelled <= -directionThreshold) {
      _set(false);
    }
  }

  /// Dimensions d'une page connues ou changées sans défilement : une page qui
  /// s'ouvre en haut rend la barre entière, même si la précédente l'avait
  /// réduite.
  void metricsChanged(ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical && _mustStayExpanded(metrics)) expand();
  }

  void expand() {
    _travelled = 0;
    _set(false);
  }

  bool _mustStayExpanded(ScrollMetrics metrics) =>
      metrics.maxScrollExtent - metrics.minScrollExtent < minScrollExtent ||
      metrics.extentBefore <= edgeZone ||
      metrics.extentAfter <= edgeZone;

  void _set(bool compact) {
    if (!isClosed && state != compact) emit(compact);
  }
}

/// Relie le défilement de [child] à [cubit].
class NavBarCompactListener extends StatelessWidget {
  const NavBarCompactListener({
    super.key,
    required this.cubit,
    required this.child,
  });

  final NavBarCompactCubit cubit;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          cubit.metricsChanged(n.metrics);
          return false;
        },
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            cubit.scrolled(n.metrics, n.scrollDelta ?? 0);
            return false;
          },
          child: child,
        ),
      );
}
