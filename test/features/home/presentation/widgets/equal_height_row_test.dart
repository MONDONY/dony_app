import 'package:dony/features/home/presentation/widgets/equal_height_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {TextDirection dir = TextDirection.ltr}) =>
    Directionality(
      textDirection: dir,
      child: Align(alignment: Alignment.topLeft, child: child),
    );

void main() {
  testWidgets('chaque élément prend la hauteur du plus haut, à sa largeur', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const EqualHeightRow(
          itemWidth: 100,
          gap: 10,
          children: [
            SizedBox(key: Key('a'), height: 40),
            ColoredBox(
              key: Key('b'),
              color: Colors.red,
              child: SizedBox(height: 90),
            ),
            // Un LayoutBuilder est permis : aucune dimension intrinsèque.
            LayoutBuilder(key: Key('c'), builder: _small),
          ],
        ),
      ),
    );

    for (final k in ['a', 'b', 'c']) {
      expect(tester.getSize(find.byKey(Key(k))), const Size(100, 90));
    }
    expect(tester.getTopLeft(find.byKey(const Key('b'))).dx, 110);
    expect(tester.getTopLeft(find.byKey(const Key('c'))).dx, 220);
    expect(tester.getSize(find.byType(EqualHeightRow)), const Size(320, 90));
    expect(tester.takeException(), isNull);
  });

  testWidgets('de droite à gauche : le premier élément est à droite', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const EqualHeightRow(
          itemWidth: 50,
          gap: 4,
          children: [
            SizedBox(key: Key('a'), height: 10),
            SizedBox(key: Key('b'), height: 10),
          ],
        ),
        dir: TextDirection.rtl,
      ),
    );

    expect(tester.getTopLeft(find.byKey(const Key('a'))).dx, 54);
    expect(tester.getTopLeft(find.byKey(const Key('b'))).dx, 0);
  });

  testWidgets('sans élément : taille nulle, et touche transmise', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(_app(const EqualHeightRow(itemWidth: 50)));
    expect(tester.getSize(find.byType(EqualHeightRow)), Size.zero);

    await tester.pumpWidget(
      _app(
        EqualHeightRow(
          itemWidth: 60,
          gap: 8,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox(key: Key('t'), height: 30),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('t')));
    expect(taps, 1);
  });
}

Widget _small(BuildContext context, BoxConstraints constraints) =>
    const SizedBox(height: 20);
