import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/l10n_test_helpers.dart';

void main() {
  testWidgets(
    'champ de cinq lignes à 360 dp : aucun texte rogné par les coins',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = TextEditingController(
        text: 'Un\nDeux\nTrois\nQuatre\nCinq',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        localizedApp(
          Theme(
            data: AppTheme.light(),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: DonyTextField(
                  label: 'Description',
                  controller: controller,
                  maxLines: 5,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final field = tester.getRect(find.byType(InputDecorator));
      final text = tester.getRect(find.byType(EditableText));
      expect(text.left - field.left, greaterThanOrEqualTo(16));
      expect(field.right - text.right, greaterThanOrEqualTo(16));
    },
  );
}
