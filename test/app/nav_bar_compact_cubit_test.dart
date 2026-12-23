import 'package:dony/app/nav_bar_compact_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NavBarCompactCubit cubit;

  setUp(() => cubit = NavBarCompactCubit());
  tearDown(() => cubit.close());

  FixedScrollMetrics at(
    double pixels, {
    double max = 1000,
    AxisDirection direction = AxisDirection.down,
  }) => FixedScrollMetrics(
    minScrollExtent: 0,
    maxScrollExtent: max,
    pixels: pixels,
    viewportDimension: 600,
    axisDirection: direction,
    devicePixelRatio: 1,
  );

  test('entière au départ', () => expect(cubit.state, isFalse));

  test('descendre la réduit, remonter la rend entière', () {
    cubit.scrolled(at(200), 20);
    expect(cubit.state, isTrue);
    cubit.scrolled(at(180), -20);
    expect(cubit.state, isFalse);
  });

  test('un petit mouvement ne change rien, le même sens se cumule', () {
    cubit.scrolled(at(200), 5);
    expect(cubit.state, isFalse);
    cubit.scrolled(at(205), 5);
    expect(cubit.state, isFalse);
    cubit.scrolled(at(210), 5);
    expect(cubit.state, isTrue);
  });

  test('un changement de sens remet le cumul à zéro', () {
    cubit
      ..scrolled(at(200), 10)
      ..scrolled(at(197), -3)
      ..scrolled(at(207), 10);
    expect(cubit.state, isFalse);
  });

  test('entière en haut et en bas de la page', () {
    cubit.scrolled(at(200), 20);
    cubit.scrolled(at(990), 20);
    expect(cubit.state, isFalse, reason: 'bas');
    cubit.scrolled(at(200), 20);
    cubit.scrolled(at(10), 20);
    expect(cubit.state, isFalse, reason: 'haut');
  });

  test('une page courte ne la réduit jamais', () {
    cubit.scrolled(at(60, max: 120), 40);
    expect(cubit.state, isFalse);
  });

  test('un carrousel horizontal est ignoré', () {
    cubit.scrolled(at(200, direction: AxisDirection.right), 80);
    expect(cubit.state, isFalse);

    cubit.scrolled(at(200), 20);
    cubit.metricsChanged(at(0, direction: AxisDirection.right));
    expect(cubit.state, isTrue);
  });

  test('une page qui s ouvre en haut la rend entière', () {
    cubit.scrolled(at(200), 20);
    cubit.metricsChanged(at(300, max: 2000));
    expect(cubit.state, isTrue, reason: 'suite de liste chargée');
    cubit.metricsChanged(at(0));
    expect(cubit.state, isFalse);
  });

  test('fermé, ne lève pas d erreur', () async {
    await cubit.close();
    cubit.scrolled(at(200), 20);
    expect(cubit.state, isFalse);
  });

  testWidgets('NavBarCompactListener suit la liste affichée', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NavBarCompactListener(
          cubit: cubit,
          child: ListView(
            children: [
              for (var i = 0; i < 40; i++) SizedBox(height: 80, key: Key('$i')),
            ],
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(cubit.state, isTrue);

    await tester.drag(find.byType(ListView), const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(cubit.state, isFalse);
  });
}
