import 'package:dony/core/design/tokens/color_tokens.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/ratings/presentation/widgets/star_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/l10n_test_helpers.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('label d\'accessibilité de chaque étoile en français', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(StarSelector(selected: 0, onSelect: (_) {})));

    expect(find.bySemanticsLabel('Noter 1 sur 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Noter 5 sur 5'), findsOneWidget);
  });

  testWidgets('label d\'accessibilité traduit en anglais', (tester) async {
    useEnglish();
    await tester.pumpWidget(wrap(StarSelector(selected: 0, onSelect: (_) {})));

    expect(find.bySemanticsLabel('Rate 1 out of 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Rate 5 out of 5'), findsOneWidget);
  });

  testWidgets('tap sur une étoile déclenche onSelect', (tester) async {
    int? selected;
    await tester.pumpWidget(
      wrap(StarSelector(selected: 0, onSelect: (s) => selected = s)),
    );

    await tester.tap(find.bySemanticsLabel('Noter 3 sur 5'));
    expect(selected, 3);
  });

  testWidgets('taille, zone tappable et couleurs données par l\'appelant', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        StarSelector(
          selected: 2,
          iconSize: 40,
          targetSize: 52,
          filledColor: DonyColors.terra500,
          emptyColor: DonyColors.neutral400,
          onSelect: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final icons = tester.widgetList<DonyIcon>(find.byType(DonyIcon)).toList();
    expect(icons.map((i) => i.size), everyElement(40));
    expect(icons.where((i) => i.color == DonyColors.terra500), hasLength(2));
    expect(icons.where((i) => i.color == DonyColors.neutral400), hasLength(3));
    expect(
      tester.getSize(find.bySemanticsLabel('Noter 1 sur 5')),
      const Size(52, 52),
    );
  });
}
