import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

Widget _wrapDark(Widget child) => MaterialApp(
  theme: AppTheme.dark(),
  home: Scaffold(body: Center(child: child)),
);

Finder _inkWellIn(Finder parent) =>
    find.descendant(of: parent, matching: find.byType(InkWell));

/// Même app, en contraste élevé : thème et drapeau, comme `app.dart`.
Widget _wrapHighContrast(Widget child) => MaterialApp(
  theme: AppTheme.light(a11y: const A11yThemeOptions(highContrast: true)),
  home: AccessibilityScope(
    highContrast: true,
    underlineLinks: false,
    reinforceLabels: false,
    persistentMessages: false,
    confirmImportantActions: false,
    child: Scaffold(body: Center(child: child)),
  ),
);

ButtonStyle _secondaryStyle(WidgetTester tester) =>
    tester.widget<OutlinedButton>(find.byType(OutlinedButton)).style!;

void main() {
  group('nouveau style', () {
    for (final variant in [
      DonyButtonVariant.primary,
      DonyButtonVariant.success,
      DonyButtonVariant.destructive,
      DonyButtonVariant.accent,
    ]) {
      testWidgets('${variant.name} : entièrement arrondi, 54 de haut', (
        tester,
      ) async {
        await tester.pumpWidget(
          _wrap(DonyButton(label: 'Test', variant: variant, onPressed: () {})),
        );
        final box = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(
          (box.decoration! as BoxDecoration).borderRadius,
          BorderRadius.circular(DonyRadius.button),
        );
        expect(tester.getSize(find.byType(DonyButton)).height, 54);
      });
    }

    testWidgets('secondary : fond clair, sans contour, 54 de haut', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Test',
            variant: DonyButtonVariant.secondary,
            onPressed: () {},
          ),
        ),
      );
      final cs = AppTheme.light().colorScheme;
      final style = _secondaryStyle(tester);
      expect(style.backgroundColor!.resolve({}), cs.primaryContainer);
      expect(style.foregroundColor!.resolve({}), cs.primary);
      expect(style.side!.resolve({}), BorderSide.none);
      expect(tester.getSize(find.byType(DonyButton)).height, 54);
    });

    testWidgets('secondary désactivé : le fond reste visible', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const DonyButton(
            label: 'Test',
            variant: DonyButtonVariant.secondary,
            onPressed: null,
          ),
        ),
      );
      final bg = _secondaryStyle(
        tester,
      ).backgroundColor!.resolve({WidgetState.disabled});
      expect(bg!.a, greaterThan(0));
    });

    testWidgets('secondary en contraste élevé : contour de 1,5', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapHighContrast(
          DonyButton(
            label: 'Test',
            variant: DonyButtonVariant.secondary,
            onPressed: () {},
          ),
        ),
      );
      final side = _secondaryStyle(tester).side!.resolve({})!;
      expect(side.width, 1.5);
      expect(
        side.color,
        Theme.of(tester.element(find.byType(DonyButton))).colorScheme.primary,
      );
    });

    group('compact is 44 dp high and keeps its label unscaled', () {
      for (final variant in DonyButtonVariant.values) {
        for (final fullWidth in [true, false]) {
          testWidgets('${variant.name}, fullWidth $fullWidth', (tester) async {
            tester.view.physicalSize = const Size(360, 800);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              _wrap(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: DonyButton(
                    label: 'Ajouter',
                    iconAsset: 'plus',
                    variant: variant,
                    compact: true,
                    fullWidth: fullWidth,
                    onPressed: () {},
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull);
            expect(
              tester.getSize(find.byType(DonyButton)).height,
              kDonyMinTapTarget,
            );
            final label = tester.renderObject<RenderParagraph>(
              find.text('Ajouter'),
            );
            expect(label.didExceedMaxLines, isFalse);
            if (fullWidth) {
              final text = find.text('Ajouter');
              final fitted = find.ancestor(
                of: text,
                matching: find.byType(FittedBox),
              );
              expect(
                tester.getSize(text).width,
                lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
              );
            }
          });
        }
      }
    });

    for (final label in [
      'Changer de destinataire',
      'Request a new appointment',
    ]) {
      testWidgets('« $label » tient sur une ligne à 360 dp', (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: DonyButton(
                label: label,
                iconAsset: 'send',
                onPressed: () {},
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(DonyButton)).height, 54);
      });
    }
  });

  group('DonyButton', () {
    // ─── Variants rendering ─────────────────────────────────────────────────

    testWidgets('primary variant renders InkWell (filled button)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(DonyButton(label: 'Test', onPressed: () {})),
      );
      expect(find.text('Test'), findsOneWidget);
      expect(_inkWellIn(find.byType(DonyButton)), findsOneWidget);
    });

    testWidgets('secondary variant renders OutlinedButton', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Test',
            onPressed: () {},
            variant: DonyButtonVariant.secondary,
          ),
        ),
      );
      expect(find.byType(OutlinedButton), findsOneWidget);
    });

    testWidgets('ghost variant renders TextButton', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Test',
            onPressed: () {},
            variant: DonyButtonVariant.ghost,
          ),
        ),
      );
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('destructive variant renders InkWell (filled button)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Test',
            onPressed: () {},
            variant: DonyButtonVariant.destructive,
          ),
        ),
      );
      expect(find.text('Test'), findsOneWidget);
      expect(_inkWellIn(find.byType(DonyButton)), findsOneWidget);
    });

    testWidgets('success variant renders InkWell (filled button)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Test',
            onPressed: () {},
            variant: DonyButtonVariant.success,
          ),
        ),
      );
      expect(find.text('Test'), findsOneWidget);
      expect(_inkWellIn(find.byType(DonyButton)), findsOneWidget);
    });

    // ─── Dark mode ──────────────────────────────────────────────────────────

    testWidgets('primary dark mode renders InkWell', (tester) async {
      await tester.pumpWidget(
        _wrapDark(DonyButton(label: 'Dark', onPressed: () {})),
      );
      expect(find.text('Dark'), findsOneWidget);
      expect(_inkWellIn(find.byType(DonyButton)), findsOneWidget);
    });

    // ─── Disabled state ─────────────────────────────────────────────────────

    testWidgets('disabled primary: InkWell.onTap is null', (tester) async {
      await tester.pumpWidget(
        _wrap(const DonyButton(label: 'Test', onPressed: null)),
      );
      final inkWell = tester.widget<InkWell>(
        _inkWellIn(find.byType(DonyButton)),
      );
      expect(inkWell.onTap, isNull);
    });

    testWidgets('disabled secondary: OutlinedButton.onPressed is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const DonyButton(
            label: 'Test',
            onPressed: null,
            variant: DonyButtonVariant.secondary,
          ),
        ),
      );
      final btn = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(btn.onPressed, isNull);
    });

    // ─── Icons ──────────────────────────────────────────────────────────────

    testWidgets('shows leading icon when provided', (tester) async {
      await tester.pumpWidget(
        _wrap(DonyButton(label: 'Test', onPressed: () {}, icon: Icons.send)),
      );
      expect(find.byIcon(Icons.send), findsOneWidget);
    });

    testWidgets('shows trailing icon when provided', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Test',
            onPressed: () {},
            iconRight: Icons.arrow_forward,
          ),
        ),
      );
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
    });

    // ─── Full width ─────────────────────────────────────────────────────────

    testWidgets('is full width by default', (tester) async {
      await tester.pumpWidget(
        _wrap(DonyButton(label: 'Full', onPressed: () {})),
      );
      final btn = tester.widget<DonyButton>(find.byType(DonyButton));
      expect(btn.fullWidth, isTrue);
    });

    testWidgets('fullWidth false sets compact size', (tester) async {
      await tester.pumpWidget(
        _wrap(DonyButton(label: 'Compact', onPressed: () {}, fullWidth: false)),
      );
      final btn = tester.widget<DonyButton>(find.byType(DonyButton));
      expect(btn.fullWidth, isFalse);
    });

    // ─── Tap ────────────────────────────────────────────────────────────────

    testWidgets('tap triggers onPressed callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(DonyButton(label: 'Tap', onPressed: () => tapped = true)),
      );
      await tester.tap(_inkWellIn(find.byType(DonyButton)));
      expect(tapped, isTrue);
    });

    testWidgets('secondary tap triggers onPressed callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Tap',
            onPressed: () => tapped = true,
            variant: DonyButtonVariant.secondary,
          ),
        ),
      );
      await tester.tap(find.byType(OutlinedButton));
      expect(tapped, isTrue);
    });

    // ─── Loading ────────────────────────────────────────────────────────────

    testWidgets('isLoading shows CircularProgressIndicator (primary)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(DonyButton(label: 'Loading', onPressed: () {}, isLoading: true)),
      );
      final inkWell = tester.widget<InkWell>(
        _inkWellIn(find.byType(DonyButton)),
      );
      expect(inkWell.onTap, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('secondary loading disables button', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Loading',
            onPressed: () {},
            variant: DonyButtonVariant.secondary,
            isLoading: true,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final btn = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(btn.onPressed, isNull);
    });

    testWidgets('ghost loading disables button', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DonyButton(
            label: 'Loading',
            onPressed: () {},
            variant: DonyButtonVariant.ghost,
            isLoading: true,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final btn = tester.widget<TextButton>(find.byType(TextButton));
      expect(btn.onPressed, isNull);
    });

    // ─── Accent variant ─────────────────────────────────────────────────────

    testWidgets(
      'DonyButtonVariant.accent renders with a solid terracotta background',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            DonyButton(
              label: 'Voir mon trajet',
              variant: DonyButtonVariant.accent,
              onPressed: () {},
            ),
          ),
        );
        await tester.pump();

        final container = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final decoration = container.decoration as BoxDecoration;

        // Couleur unie, jamais de dégradé (demande du propriétaire). Token et
        // non littéral : terra600 porte le libellé blanc à 4.79:1, terra500
        // n'en donnait que 3.46:1.
        expect(decoration.gradient, isNull);
        expect(decoration.color, DonyColors.terra600);
      },
    );
  });

  testWidgets('flat : aucune ombre, pour toutes les variantes pleines', (
    tester,
  ) async {
    for (final variant in [
      DonyButtonVariant.primary,
      DonyButtonVariant.success,
      DonyButtonVariant.destructive,
      DonyButtonVariant.accent,
    ]) {
      for (final flat in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: DonyButton(
                label: 'OK',
                variant: variant,
                flat: flat,
                onPressed: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final box = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(DonyButton),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final shadows = (box.decoration! as BoxDecoration).boxShadow!;
        expect(shadows.isEmpty, flat, reason: '$variant, flat: $flat');
      }
    }
  });
}
