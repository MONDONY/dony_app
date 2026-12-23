import 'package:dony/app/widgets/dony_nav_capsule.dart';
import 'package:dony/features/flights/presentation/widgets/flight_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sous la barre d\'onglets, réserve sa hauteur une seule fois', (
    tester,
  ) async {
    late double reserve;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          // Même montage que le shell : contenu derrière la barre.
          child: Scaffold(
            extendBody: true,
            body: Scaffold(
              body: Builder(
                builder: (context) {
                  reserve = flightNavBarReserve(context);
                  return const SizedBox.expand();
                },
              ),
            ),
            bottomNavigationBar: SizedBox(
              height: DonyNavMetrics.slotHeight(34),
            ),
          ),
        ),
      ),
    );

    expect(reserve, DonyNavMetrics.slotHeight(34));
  });

  testWidgets('hors du shell, réserve la marge système', (tester) async {
    late double reserve;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
        child: Builder(
          builder: (context) {
            reserve = flightNavBarReserve(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(reserve, 34);
  });
}
