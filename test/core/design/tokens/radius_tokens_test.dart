import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/l10n_test_helpers.dart';

void main() {
  test('rayons du nouveau style', () {
    expect(DonyRadius.card, 26);
    expect(DonyRadius.sheet, 32);
    expect(DonyRadius.button, 999);
    expect(DonyRadius.field, 24);
    expect(DonyRadius.tripCard, 16);
  });

  // 16 en dur, volontairement : le squelette doit garder l'arrondi de la carte
  // de trajet qu'il remplace, même si un jeton change.
  testWidgets("le squelette de la carte de trajet garde l'arrondi 16", (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(const Scaffold(body: DonyTripCardSkeleton())),
    );
    expect(tester.widget<DonyCard>(find.byType(DonyCard)).radius, 16);
  });

  testWidgets('DonyCard applique son rayon à la surface dessinée', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(
        const Scaffold(body: DonyCard(radius: 16, child: Text('x'))),
      ),
    );
    final card = tester.widget<Card>(find.byType(Card));
    expect(
      (card.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(16),
    );
  });
}
