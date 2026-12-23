import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Angle de la roue qui met le centre de la case [index] sous la flèche.
double wheelAngleFor(int index, int count) => -index * 2 * math.pi / count;

/// Mouvement de la roue : vitesse constante en attendant le serveur, puis un
/// ralentissement qui part de cette vitesse et finit pile au centre de la case.
/// Angles en radians, temps en secondes.
@visibleForTesting
class WheelMotion {
  WheelMotion({this.start = 0});

  /// Tours par seconde pendant l'attente.
  static const _speed = 1.9 * 2 * math.pi;
  static const ramp = 0.3;
  static const _turn = 2 * math.pi;

  final double start;

  double? _landStart;
  double _landFrom = 0;
  double _landDistance = 0;

  bool get isLanding => _landStart != null;

  /// Durée du ralentissement. La courbe part à 3D/T : T = 3D/v prolonge la
  /// vitesse en cours, sans à-coup.
  double get _landDuration => 3 * _landDistance / _speed;

  double _free(double t) => t < ramp
      ? start + _speed * t * t / (2 * ramp)
      : start + _speed * (t - ramp / 2);

  /// Freine vers [target] (l'angle exact, au tour près) après [minTurns].
  void land(double t, double target, {required double minTurns}) {
    if (isLanding) return;
    // Pas de freinage avant la pleine vitesse : la courbe serait cassée.
    _landStart = math.max(t, ramp);
    _landFrom = _free(_landStart!);
    final least = _landFrom + minTurns * _turn;
    _landDistance = least + (target - least) % _turn - _landFrom;
  }

  /// Freine sans case : la roue s'arrête où elle est.
  void stop(double t) {
    if (isLanding) return;
    _landStart = math.max(t, ramp);
    _landFrom = _free(_landStart!);
    _landDistance = _turn / 3;
  }

  double angleAt(double t) {
    final begin = _landStart;
    if (begin == null || t < begin) return _free(t);
    final p = ((t - begin) / _landDuration).clamp(0.0, 1.0);
    return _landFrom + _landDistance * (1 - math.pow(1 - p, 3));
  }

  bool isDoneAt(double t) => isLanding && t >= _landStart! + _landDuration;
}

/// Roue dessinée à partir de ses cases, pilotée par la phase d'un tour.
class WheelView extends StatefulWidget {
  const WheelView({
    super.key,
    required this.segments,
    required this.phase,
    required this.onLanded,
    this.targetIndex,
    this.gold = false,
  });

  final List<WheelPrize> segments;
  final WheelSpinPhase phase;

  /// Case tirée par le serveur, connue à partir de [WheelSpinPhase.landing].
  final int? targetIndex;
  final VoidCallback onLanded;
  final bool gold;

  @override
  State<WheelView> createState() => _WheelViewState();
}

class _WheelViewState extends State<WheelView>
    with SingleTickerProviderStateMixin {
  static const _fade = Duration(milliseconds: 180);

  late final Ticker _ticker;
  final _angle = ValueNotifier<double>(0);

  /// Cases dessinées. Celles du tirage n'y entrent qu'à pleine vitesse : le
  /// changement ne se voit pas.
  late final _drawn = ValueNotifier<List<WheelPrize>>(widget.segments);
  WheelMotion _motion = WheelMotion();
  double _seconds = 0;
  bool _reduceMotion = false;

  /// Roue estompée pendant un tour sans animation (mouvements réduits).
  final _dimmed = ValueNotifier<bool>(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    final target = widget.targetIndex;
    if (widget.phase == WheelSpinPhase.settled && target != null) {
      _angle.value = _targetAngle(target);
    }
    // Montée en plein tour (la feuille ou l'écran a été reconstruit).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.phase == WheelSpinPhase.spinning) _start();
      if (widget.phase == WheelSpinPhase.landing) _land();
    });
  }

  @override
  void didUpdateWidget(WheelView old) {
    super.didUpdateWidget(old);
    if (!_ticker.isActive || _seconds >= WheelMotion.ramp) {
      _drawn.value = widget.segments;
    }
    if (old.phase == widget.phase) return;
    switch (widget.phase) {
      case WheelSpinPhase.spinning:
        _start();
      case WheelSpinPhase.landing:
        _land();
      case WheelSpinPhase.failed ||
          WheelSpinPhase.idle ||
          WheelSpinPhase.revealed:
        _dimmed.value = false;
        if (_ticker.isActive) _motion.stop(_seconds);
      case WheelSpinPhase.settled || WheelSpinPhase.resolving:
        break;
    }
  }

  double _targetAngle(int index) =>
      wheelAngleFor(index, math.max(1, widget.segments.length));

  void _start() {
    if (_reduceMotion) {
      _dimmed.value = true;
      return;
    }
    if (_ticker.isActive) _ticker.stop();
    _motion = WheelMotion(start: _angle.value % (2 * math.pi));
    _seconds = 0;
    _ticker.start();
  }

  void _land() {
    final target = _targetAngle(widget.targetIndex ?? 0);
    if (!_reduceMotion) {
      // Réponse arrivée avant la première image du tour.
      if (!_ticker.isActive) _start();
      _motion.land(_seconds, target, minTurns: 1.5);
      return;
    }
    // Mouvements réduits : la roue réapparaît arrêtée sur la case.
    _angle.value = target;
    _dimmed.value = false;
    Future<void>.delayed(_fade, () {
      if (mounted) widget.onLanded();
    });
  }

  void _onTick(Duration elapsed) {
    _seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_seconds >= WheelMotion.ramp) _drawn.value = widget.segments;
    _angle.value = _motion.angleAt(_seconds);
    if (!_motion.isDoneAt(_seconds)) return;
    _ticker.stop();
    if (widget.phase == WheelSpinPhase.landing) widget.onLanded();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _angle.dispose();
    _drawn.dispose();
    _dimmed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<List<WheelPrize>>(
        valueListenable: _drawn,
        builder: (context, segments, _) => _wheel(context, segments),
      );

  Widget _wheel(BuildContext context, List<WheelPrize> segments) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(
      context,
    ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800, height: 1);
    final colors = widget.gold
        ? const WheelColors.gold()
        : WheelColors.normal(cs);
    final maxWallet = segments.fold<double>(
      0,
      (max, s) => math.max(max, s.amount),
    );
    final painter = _WheelPainter(
      slices: [
        for (final prize in segments)
          _Slice(
            wheelSegmentLabel(l, prize),
            colors.of(prize, topAmount: maxWallet),
          ),
      ],
      rim: colors.rim,
      hub: colors.hub,
      labelStyle: style,
      // Le texte grandit avec le réglage du téléphone, borné par la case.
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      direction: Directionality.of(context),
    );
    final prizes = {
      for (final s in segments)
        if (s.isWin) wheelPrizeLabel(l, s),
    }.join(', ');
    return Semantics(
      image: true,
      label: l.wheelSemantics(prizes),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _dimmed,
              builder: (_, dimmed, child) => AnimatedOpacity(
                opacity: dimmed ? 0.35 : 1,
                duration: _fade,
                child: child,
              ),
              child: ValueListenableBuilder<double>(
                key: const Key('wheel-rotation'),
                valueListenable: _angle,
                builder: (_, angle, child) =>
                    Transform.rotate(angle: angle, child: child),
                child: RepaintBoundary(child: CustomPaint(painter: painter)),
              ),
            ),
            CustomPaint(
              painter: _PointerPainter(
                fill: DonyColors.terra500,
                outline: colors.hub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef WheelSliceColors = ({Color fill, Color label});

/// Couleurs unies des cases, par lot.
@visibleForTesting
class WheelColors {
  const WheelColors._({
    required this.rim,
    required this.hub,
    required this.lost,
    required this.strong,
    required this.wallet,
  });

  /// Roue bleue, posée sur le fond de la page (clair ou sombre).
  WheelColors.normal(ColorScheme cs)
    : this._(
        rim: DonyColors.blue500,
        hub: cs.surface,
        lost: (fill: cs.surface, label: cs.onSurfaceVariant),
        strong: (fill: DonyColors.ink800, label: DonyColors.neutral0),
        wallet: (fill: DonyColors.terra100, label: DonyColors.terra800),
      );

  /// Roue en or, toujours sur le bleu nuit de son écran.
  const WheelColors.gold()
    : this._(
        rim: DonyColors.terra200,
        hub: DonyColors.neutral0,
        lost: (fill: DonyColors.ink500, label: DonyColors.neutral0),
        // Le bleu nuit se confondrait avec les cases perdantes.
        strong: (fill: DonyColors.blue500, label: DonyColors.neutral0),
        wallet: (fill: DonyColors.terra100, label: DonyColors.terra800),
      );

  final Color rim;
  final Color hub;
  final WheelSliceColors lost;

  /// Grosse réduction (75 % et plus).
  final WheelSliceColors strong;
  final WheelSliceColors wallet;

  /// Plus le lot est gros, plus la case se voit. [topAmount] : le plus gros
  /// montant de solde de la roue.
  WheelSliceColors of(WheelPrize prize, {required double topAmount}) =>
      switch (prize.type) {
        WheelPrizeType.none => lost,
        WheelPrizeType.unknown => (
          fill: DonyColors.blue100,
          label: DonyColors.blue700,
        ),
        WheelPrizeType.wallet when prize.amount >= topAmount => (
          fill: DonyColors.neutral0,
          label: DonyColors.ink800,
        ),
        WheelPrizeType.wallet => wallet,
        WheelPrizeType.feeCode => switch (prize.percent) {
          >= 100 => (fill: DonyColors.terra600, label: DonyColors.neutral0),
          >= 75 => strong,
          >= 40 => (fill: DonyColors.blue500, label: DonyColors.neutral0),
          _ => (fill: DonyColors.blue100, label: DonyColors.blue700),
        },
      };
}

class _Slice {
  const _Slice(this.label, this.colors);

  final String label;
  final WheelSliceColors colors;

  @override
  bool operator ==(Object other) =>
      other is _Slice && other.label == label && other.colors == colors;

  @override
  int get hashCode => Object.hash(label, colors);
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({
    required this.slices,
    required this.rim,
    required this.hub,
    required this.labelStyle,
    required this.textScaler,
    required this.direction,
  });

  final List<_Slice> slices;
  final Color rim;
  final Color hub;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final radius = outer * 0.91;
    canvas.drawCircle(center, outer, Paint()..color = rim);
    if (slices.isEmpty) return;

    final sweep = 2 * math.pi / slices.length;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final fill = Paint();
    final line = Paint()
      ..color = rim
      ..strokeWidth = 2;
    for (final (i, slice) in slices.indexed) {
      // La case 0 est centrée en haut, sous la flèche.
      canvas.drawArc(
        bounds,
        -math.pi / 2 + (i - 0.5) * sweep,
        sweep,
        true,
        fill..color = slice.colors.fill,
      );
    }
    for (final (i, slice) in slices.indexed) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(i * sweep);
      final painter = TextPainter(
        text: TextSpan(
          text: slice.label,
          style: labelStyle.copyWith(color: slice.colors.label),
        ),
        textDirection: direction,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      // Un libellé plus large que sa case (« Offerts », grands textes) est
      // ramené à la corde, jamais coupé.
      final distance = radius * 0.8;
      final room = 2 * distance * math.tan(sweep / 2) - 8;
      final scale = painter.width > room ? room / painter.width : 1.0;
      canvas
        ..translate(0, -distance)
        ..scale(scale);
      painter
        ..paint(canvas, Offset(-painter.width / 2, -painter.height / 2))
        ..dispose();
      canvas.restore();

      final edge = -math.pi / 2 + (i - 0.5) * sweep;
      canvas.drawLine(
        center,
        center + Offset(math.cos(edge), math.sin(edge)) * radius,
        line,
      );
    }
    canvas.drawCircle(center, outer * 0.2, Paint()..color = hub);
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      !_sameSlices(old.slices, slices) ||
      old.rim != rim ||
      old.hub != hub ||
      old.labelStyle != labelStyle ||
      old.textScaler != textScaler;

  static bool _sameSlices(List<_Slice> a, List<_Slice> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Flèche fixe en haut de la roue, pointe vers le centre.
class _PointerPainter extends CustomPainter {
  const _PointerPainter({required this.fill, required this.outline});

  final Color fill;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / 100;
    final x = size.width / 2;
    final path = Path()
      ..moveTo(x, 8.5 * unit)
      ..lineTo(x - 4.6 * unit, 0.6 * unit)
      ..arcToPoint(
        Offset(x + 4.6 * unit, 0.6 * unit),
        radius: Radius.circular(5 * unit),
      )
      ..close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.6 * unit,
      )
      ..drawPath(path, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      old.fill != fill || old.outline != outline;
}
