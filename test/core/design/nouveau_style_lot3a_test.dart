import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Nouveau style, lot 3a : puces de choix Material (`chipTheme`) et feuilles
/// ouvertes sans `DonyBottomSheet` (`bottomSheetTheme`).
void main() {
  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.light
        ? AppTheme.light()
        : AppTheme.dark();
    final cs = theme.colorScheme;

    group('chipTheme (${brightness.name})', () {
      testWidgets('ChoiceChip choisi : pilule, fond onSurface, sans coche ni '
          'contour', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Center(
                child: ChoiceChip(
                  label: const Text('Paris'),
                  selected: true,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        final chipTheme = ChipTheme.of(tester.element(find.byType(ChoiceChip)));
        expect(chipTheme.shape, isA<StadiumBorder>());
        expect(chipTheme.side, BorderSide.none);
        expect(chipTheme.showCheckmark, isFalse);
        expect(chipTheme.color!.resolve({WidgetState.selected}), cs.onSurface);
        expect(
          chipTheme.color!.resolve(<WidgetState>{}),
          cs.surfaceContainerHighest,
        );
        // Le fond réellement peint est bien onSurface.
        final painted = tester
            .widgetList<Ink>(
              find.descendant(
                of: find.byType(ChoiceChip),
                matching: find.byType(Ink),
              ),
            )
            .map((i) => i.decoration)
            .whereType<ShapeDecoration>()
            .map((d) => d.color);
        expect(painted, contains(cs.onSurface));
      });
    });

    test('bottomSheetTheme (${brightness.name}) : arrondi haut de 30', () {
      final shape = theme.bottomSheetTheme.shape! as RoundedRectangleBorder;
      expect(
        shape.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(30)),
      );
    });
  }
}
