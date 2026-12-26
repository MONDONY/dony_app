import 'dart:math' as math;

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/rewards/bloc/wheel_spin_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/widgets/wheel_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/l10n_test_helpers.dart';
import '../rewards_test_doubles.dart';

const _turn = 2 * math.pi;

/// Écart entre deux angles, au tour près.
double _gap(double a, double b) {
  final d = (a - b) % _turn;
  return math.min(d, _turn - d);
}

double _rotation(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find.descendant(
      of: find.byKey(const Key('wheel-rotation')),
      matching: find.byType(Transform),
    ),
  );
  return math.atan2(
    transform.transform.entry(1, 0),
    transform.transform.entry(0, 0),
  );
}

void main() {
  group('WheelMotion', () {
    for (var index = 0; index < 10; index++) {
      test('s\'arrête au centre de la case $index', () {
        final motion = WheelMotion(start: 1.2);
        final target = wheelAngleFor(index, 10);
        motion.land(0.9, target, minTurns: 1.5);
        expect(motion.isDoneAt(1), isFalse);
        expect(motion.isDoneAt(10), isTrue);
        expect(_gap(motion.angleAt(10), target), closeTo(0, 1e-9));
        expect(
          motion.angleAt(10) - motion.angleAt(0.9),
          greaterThan(1.5 * _turn),
        );
      });
    }

    test('ralentit sans à-coup ni recul', () {
      final motion = WheelMotion()..land(0.1, 0, minTurns: 1.5);
      var previous = motion.angleAt(0);
      var speed = 0.0;
      var peak = 0.0;
      for (var t = 0.01; t < 6; t += 0.01) {
        final angle = motion.angleAt(t);
        final step = angle - previous;
        expect(step, greaterThanOrEqualTo(0));
        // Vitesse continue : aucun saut entre deux images.
        expect((step - speed).abs(), lessThan(0.01));
        peak = math.max(peak, step);
        speed = step;
        previous = angle;
      }
      expect(peak, greaterThan(0));
      expect(speed, closeTo(0, 1e-3));
    });

    test('sans réponse : s\'arrête vite, sans viser de case', () {
      final motion = WheelMotion()
        ..stop(1)
        ..land(1.1, 3, minTurns: 1.5)
        ..stop(2);
      expect(motion.isDoneAt(1.7), isTrue);
    });
  });

  group('WheelView', () {
    late int landed;
    setUp(() => landed = 0);

    Widget view(
      WheelSpinPhase phase, {
      int? target,
      bool reduceMotion = false,
      List<WheelPrize> segments = kSegments,
      bool gold = false,
      ThemeData? theme,
    }) => localizedApp(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Theme(
          data: theme ?? AppTheme.light(),
          child: Center(
            child: SizedBox(
              width: 300,
              child: WheelView(
                segments: segments,
                phase: phase,
                targetIndex: target,
                gold: gold,
                onLanded: () => landed++,
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets('tourne dès le toucher et finit sur la case tirée', (
      tester,
    ) async {
      await tester.pumpWidget(view(WheelSpinPhase.idle));
      expect(_rotation(tester), 0);
      await tester.pumpWidget(view(WheelSpinPhase.spinning));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_rotation(tester), isNot(0));

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(view(WheelSpinPhase.landing, target: 7));
      await tester.pump(const Duration(milliseconds: 100));
      expect(landed, 0);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(landed, 1);
      expect(_gap(_rotation(tester), wheelAngleFor(7, 10)), closeTo(0, 1e-6));
    });

    testWidgets('cases du tirage : redessinées à pleine vitesse seulement', (
      tester,
    ) async {
      final drawn = [...kSegments.skip(1), kSegments.first];
      CustomPainter? painter() => tester
          .widget<CustomPaint>(
            find
                .descendant(
                  of: find.byKey(const Key('wheel-rotation')),
                  matching: find.byType(CustomPaint),
                )
                .first,
          )
          .painter;
      await tester.pumpWidget(view(WheelSpinPhase.idle));
      final before = painter()!;
      await tester.pumpWidget(view(WheelSpinPhase.spinning));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pumpWidget(
        view(WheelSpinPhase.landing, target: 6, segments: drawn),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(painter()!.shouldRepaint(before), isFalse);
      await tester.pump(const Duration(milliseconds: 300));
      expect(painter()!.shouldRepaint(before), isTrue);
      await tester.pumpAndSettle();
      expect(landed, 1);
      expect(_gap(_rotation(tester), wheelAngleFor(6, 10)), closeTo(0, 1e-6));
    });

    testWidgets('panne : la roue s\'arrête sans résultat, puis repart', (
      tester,
    ) async {
      await tester.pumpWidget(view(WheelSpinPhase.idle));
      await tester.pumpWidget(view(WheelSpinPhase.spinning));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(view(WheelSpinPhase.failed));
      await tester.pumpAndSettle();
      expect(landed, 0);
      final stopped = _rotation(tester);
      await tester.pumpWidget(view(WheelSpinPhase.spinning));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(_rotation(tester), isNot(stopped));
      await tester.pumpWidget(view(WheelSpinPhase.failed));
      await tester.pumpAndSettle();
    });

    testWidgets('mouvements réduits : fondu court vers le résultat', (
      tester,
    ) async {
      await tester.pumpWidget(view(WheelSpinPhase.idle, reduceMotion: true));
      await tester.pumpWidget(
        view(WheelSpinPhase.spinning, reduceMotion: true),
      );
      await tester.pumpAndSettle();
      expect(_rotation(tester), 0);
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        lessThan(1),
      );
      await tester.pumpWidget(
        view(WheelSpinPhase.landing, target: 3, reduceMotion: true),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(landed, 1);
      expect(_gap(_rotation(tester), wheelAngleFor(3, 10)), closeTo(0, 1e-6));
      expect(
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
        1,
      );
    });

    testWidgets('montée déjà arrêtée : posée sur la case', (tester) async {
      await tester.pumpWidget(view(WheelSpinPhase.settled, target: 4));
      expect(_gap(_rotation(tester), wheelAngleFor(4, 10)), closeTo(0, 1e-6));
    });

    testWidgets('montée pendant l\'atterrissage : le tour se termine', (
      tester,
    ) async {
      await tester.pumpWidget(view(WheelSpinPhase.landing, target: 4));
      await tester.pump(const Duration(milliseconds: 200));
      // Réponse reçue avant la première image : la roue tourne quand même.
      expect(landed, 0);
      await tester.pumpAndSettle();
      expect(landed, 1);
    });

    testWidgets('lecteur d\'écran : les lots, une seule fois chacun', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(view(WheelSpinPhase.idle));
      final label = tester.getSemantics(find.byType(WheelView)).label;
      expect(label, contains('Frais offerts'));
      expect('-20'.allMatches(label).length, 1);
      semantics.dispose();
    });

    testWidgets('roue en or et thème sombre se dessinent', (tester) async {
      await tester.pumpWidget(
        view(
          WheelSpinPhase.idle,
          segments: kGoldSegments,
          gold: true,
          theme: AppTheme.dark(),
        ),
      );
      await tester.pumpWidget(
        view(WheelSpinPhase.idle, theme: AppTheme.dark()),
      );
      await tester.pumpWidget(view(WheelSpinPhase.idle, segments: const []));
      expect(tester.takeException(), isNull);
    });
  });

  group('couleurs', () {
    for (final (name, colors) in [
      ('clair', WheelColors.normal(AppTheme.light().colorScheme)),
      ('sombre', WheelColors.normal(AppTheme.dark().colorScheme)),
      ('or', const WheelColors.gold()),
    ]) {
      test('$name : chaque libellé se lit (4,5:1)', () {
        double luminance(Color c) => c.computeLuminance() + 0.05;
        for (final prize in [...kSegments, ...kGoldSegments]) {
          final c = colors.of(prize, topAmount: 5);
          final a = luminance(c.fill);
          final b = luminance(c.label);
          expect(
            math.max(a, b) / math.min(a, b),
            greaterThanOrEqualTo(4.5),
            reason: '$prize',
          );
        }
      });
    }
  });
}
