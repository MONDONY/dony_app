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
    final paragraph = tester.renderObject<RenderParagraph>(label);
    if (button.fullWidth) {
      final fitted = find.ancestor(of: label, matching: find.byType(FittedBox));
      expect(
        tester.getSize(label).width,
        lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
        reason: 'libellé rapetissé : ${button.label}',
      );
    } else {
      // Largeur du libellé : rien ne le rapetisse, il pourrait passer à la
      // ligne.
      expect(
        paragraph.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(paragraph.size.width + 0.5),
        reason: 'libellé sur plusieurs lignes : ${button.label}',
      );
    }
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: 'libellé sur plusieurs lignes : ${button.label}',
    );
  }
}

/// Textes dessinés sous [scope], pour vérifier qu'aucun n'est coupé.
Iterable<RenderParagraph> renderedParagraphs(
  WidgetTester tester,
  Finder scope,
) => tester.renderObjectList<RenderParagraph>(
  find.descendant(of: scope, matching: find.byType(RichText)),
);
