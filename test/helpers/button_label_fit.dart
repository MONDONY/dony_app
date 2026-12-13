import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Chaque [DonyButton] trouvé sous [scope] garde son libellé à sa taille
/// normale, sur une ligne : le texte, mesuré avant le `FittedBox`
/// (`scaleDown`) du bouton, tient dans la place que ce `FittedBox` reçoit.
/// Un libellé trop long n'y déborde pas, il rapetisse : seule cette
/// comparaison le voit (la hauteur du bouton, elle, ne change pas).
void expectDonyButtonLabelsFit(WidgetTester tester, Finder scope) {
  final buttons = find.descendant(of: scope, matching: find.byType(DonyButton));
  expect(buttons, findsWidgets);
  for (final button in tester.widgetList<DonyButton>(buttons)) {
    final label = find.descendant(
      of: find.byWidget(button),
      matching: find.text(button.label),
    );
    expect(label, findsOneWidget, reason: button.label);
    final fitted = find.ancestor(of: label, matching: find.byType(FittedBox));
    expect(
      tester.getSize(label).width,
      lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
      reason: 'libellé rapetissé : ${button.label}',
    );
    final paragraph = tester.renderObject<RenderParagraph>(label);
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: 'libellé sur plusieurs lignes : ${button.label}',
    );
  }
}
