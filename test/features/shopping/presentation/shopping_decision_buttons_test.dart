import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/shopping/presentation/request/shopping_decision_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

void main() {
  setUpAll(loadAppFonts);

  const decline = Key('refuser');
  const other = Key('autre');
  const accept = Key('accepter');

  Future<void> pump(
    WidgetTester tester, {
    required double width,
    double textScale = 1,
    bool withOther = true,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ShoppingDecisionButton button(Key key, String label) =>
        ShoppingDecisionButton(buttonKey: key, label: label, onPressed: () {});
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: ShoppingDecisionButtons(
            decline: button(decline, 'Refuser'),
            other: withOther ? button(other, 'Autre prix') : null,
            accept: button(accept, 'Accepter'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expectDonyButtonLabelsFit(tester, find.byType(ShoppingDecisionButtons));
  }

  double top(WidgetTester tester, Key key) =>
      tester.getTopLeft(find.byKey(key)).dy;

  testWidgets('la place suffit : une ligne, « Accepter » à droite', (
    tester,
  ) async {
    await pump(tester, width: 328);
    expect(top(tester, decline), top(tester, accept));
    expect(top(tester, other), top(tester, accept));
    expect(
      tester.getTopLeft(find.byKey(accept)).dx,
      greaterThan(tester.getTopLeft(find.byKey(other)).dx),
    );
  });

  testWidgets('trop étroit : « Accepter » en pleine largeur, au-dessus des '
      'deux autres', (tester) async {
    await pump(tester, width: 328, textScale: 1.5);
    expect(tester.getSize(find.byKey(accept)).width, 328);
    expect(top(tester, accept), lessThan(top(tester, decline)));
    expect(top(tester, other), top(tester, decline));
  });

  testWidgets('très grand texte : les trois l un sous l autre', (tester) async {
    await pump(tester, width: 300, textScale: 2);
    expect(top(tester, accept), lessThan(top(tester, other)));
    expect(top(tester, other), lessThan(top(tester, decline)));
  });

  testWidgets('sans contre-offre possible : deux boutons', (tester) async {
    await pump(tester, width: 328, withOther: false);
    expect(find.byType(DonyButton), findsNWidgets(2));
    expect(top(tester, decline), top(tester, accept));
  });
}
