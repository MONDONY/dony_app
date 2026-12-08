import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:dony/core/design/tokens/spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('AppTheme', () {
    // Sans valeur, Flutter prend `secondary` pour le fond aussi : l'icône de la
    // tuile FAQ disparaissait, orange sur orange.
    testWidgets('fond tertiaire clair, distinct de sa couleur', (tester) async {
      for (final t in [AppTheme.light(), AppTheme.dark()]) {
        final cs = t.colorScheme;
        expect(cs.tertiaryContainer, cs.secondaryContainer);
        expect(cs.tertiaryContainer, isNot(cs.tertiary));
      }
    });

    testWidgets('champs : arrondi field, contour gardé', (tester) async {
      for (final t in [AppTheme.light(), AppTheme.dark()]) {
        final d = t.inputDecorationTheme;
        for (final b in [
          d.border,
          d.enabledBorder,
          d.focusedBorder,
          d.errorBorder,
        ]) {
          final border = b! as OutlineInputBorder;
          expect(border.borderRadius, BorderRadius.circular(DonyRadius.field));
          expect(border.borderSide.style, BorderStyle.solid);
          expect(border.borderSide.width, greaterThanOrEqualTo(1));
        }
      }
    });

    testWidgets('boutons Material entièrement arrondis', (tester) async {
      for (final t in [AppTheme.light(), AppTheme.dark()]) {
        for (final style in [
          t.filledButtonTheme.style,
          t.outlinedButtonTheme.style,
          t.textButtonTheme.style,
          t.elevatedButtonTheme.style,
        ]) {
          final shape = style!.shape!.resolve({})! as RoundedRectangleBorder;
          expect(shape.borderRadius, BorderRadius.circular(DonyRadius.button));
        }
      }
    });

    testWidgets('light has Brightness.light', (tester) async {
      expect(AppTheme.light().brightness, Brightness.light);
      expect(AppTheme.light().colorScheme.brightness, Brightness.light);
    });

    testWidgets('dark has Brightness.dark', (tester) async {
      expect(AppTheme.dark().brightness, Brightness.dark);
      expect(AppTheme.dark().colorScheme.brightness, Brightness.dark);
    });

    testWidgets('light vs dark have different surfaces', (tester) async {
      expect(
        AppTheme.light().colorScheme.surface,
        isNot(AppTheme.dark().colorScheme.surface),
      );
    });

    testWidgets('dark uses recalibrated primary blue', (tester) async {
      expect(AppTheme.dark().colorScheme.primary, DonyColors.blueDark500);
      expect(AppTheme.light().colorScheme.primary, DonyColors.primary);
    });

    testWidgets('dark scaffold background is neutralDark0', (tester) async {
      expect(AppTheme.dark().scaffoldBackgroundColor, DonyColors.neutralDark0);
    });

    testWidgets('dark text color uses neutralDark700', (tester) async {
      expect(AppTheme.dark().colorScheme.onSurface, DonyColors.neutralDark700);
    });
  });
}
