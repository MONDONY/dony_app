import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contour et fond des cartes du nouveau style (décision du 10/12/2026) :
/// aucun contour en thème clair, contour fin en sombre, plein en contraste
/// élevé ; une carte posée sur du blanc prend un fond gris clair en clair.
void main() {
  late BuildContext captured;

  Future<void> pump(
    WidgetTester tester, {
    required ThemeData theme,
    bool highContrast = false,
    Widget? child,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: AccessibilityScope(
          highContrast: highContrast,
          underlineLinks: false,
          reinforceLabels: false,
          persistentMessages: false,
          confirmImportantActions: false,
          child: Scaffold(
            body: Builder(
              builder: (context) {
                captured = context;
                return child ?? const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
  }

  group('donyCardBorder', () {
    testWidgets('aucun contour en thème clair', (tester) async {
      await pump(tester, theme: AppTheme.light());
      expect(donyCardBorder(captured), isNull);
    });

    testWidgets('contour fin en thème sombre', (tester) async {
      final theme = AppTheme.dark();
      await pump(tester, theme: theme);
      final border = donyCardBorder(captured);
      expect(border, isNotNull);
      expect(border!.top.width, 1);
      expect(
        border.top.color,
        theme.colorScheme.outline.withValues(alpha: 0.6),
      );
    });

    testWidgets('contour plein en contraste élevé, même en clair', (
      tester,
    ) async {
      final theme = AppTheme.light(
        a11y: const A11yThemeOptions(highContrast: true),
      );
      await pump(tester, theme: theme, highContrast: true);
      final border = donyCardBorder(captured);
      expect(border, isNotNull);
      expect(border!.top.width, 1.5);
      expect(border.top.color, theme.colorScheme.outline);
    });
  });

  group('donyInsetCardColor', () {
    testWidgets('gris clair en thème clair', (tester) async {
      final theme = AppTheme.light();
      await pump(tester, theme: theme);
      expect(
        donyInsetCardColor(captured),
        theme.colorScheme.surfaceContainerHighest,
      );
      expect(donyInsetCardColor(captured), isNot(theme.colorScheme.surface));
    });

    testWidgets('surface en thème sombre', (tester) async {
      final theme = AppTheme.dark();
      await pump(tester, theme: theme);
      expect(donyInsetCardColor(captured), theme.colorScheme.surface);
    });

    testWidgets('surface en contraste élevé', (tester) async {
      final theme = AppTheme.light(
        a11y: const A11yThemeOptions(highContrast: true),
      );
      await pump(tester, theme: theme, highContrast: true);
      expect(donyInsetCardColor(captured), theme.colorScheme.surface);
    });
  });

  group('DonyCard', () {
    BoxDecoration cardDecoration(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(DonyCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      return box.decoration as BoxDecoration;
    }

    testWidgets('sans contour en thème clair, avec ombre', (tester) async {
      await pump(
        tester,
        theme: AppTheme.light(),
        child: const DonyCard(child: Text('Carte')),
      );
      final deco = cardDecoration(tester);
      expect(deco.border, isNull);
      expect(deco.boxShadow, isNotEmpty);
    });

    testWidgets('contour en thème sombre', (tester) async {
      await pump(
        tester,
        theme: AppTheme.dark(),
        child: const DonyCard(child: Text('Carte')),
      );
      expect(cardDecoration(tester).border, isNotNull);
    });
  });
}
