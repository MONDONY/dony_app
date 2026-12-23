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

  testWidgets('un élément qui change seul de hauteur : toute la rangée suit, '
      'sans débordement', (tester) async {
    final lines = ValueNotifier<int>(1);
    addTearDown(lines.dispose);
    await tester.pumpWidget(
      _app(
        EqualHeightRow(
          itemWidth: 100,
          children: [
            // Seul le contenu de l'élément est reconstruit, pas la rangée :
            // une étiquette qui arrive après le premier affichage.
            ValueListenableBuilder<int>(
              key: const Key('a'),
              valueListenable: lines,
              builder: (_, count, _) => Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < count; i++) const SizedBox(height: 20),
                  const SizedBox(key: Key('footer'), height: 10),
                ],
              ),
            ),
            const SizedBox(key: Key('b'), height: 50),
          ],
        ),
      ),
    );
    void expectHeight(double height) {
      for (final k in ['a', 'b']) {
        expect(tester.getSize(find.byKey(Key(k))), Size(100, height));
      }
      expect(tester.getSize(find.byType(EqualHeightRow)), Size(200, height));
      // Le pied reste collé en bas de l'élément.
      expect(tester.getBottomLeft(find.byKey(const Key('footer'))).dy, height);
      expect(tester.takeException(), isNull);
    }

    expectHeight(50);

    lines.value = 4;
    await tester.pump();
    expectHeight(90);

    lines.value = 1;
    await tester.pump();
    expectHeight(50);
  });

  testWidgets('hauteur plafonnée par le parent : la rangée ne la dépasse pas', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          height: 60,
          child: Align(
            alignment: Alignment.topLeft,
            child: EqualHeightRow(
              itemWidth: 100,
              children: [
                SizedBox(key: Key('a'), height: 90),
                SizedBox(key: Key('b'), height: 20),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const Key('a'))), const Size(100, 60));
    expect(tester.getSize(find.byKey(const Key('b'))), const Size(100, 60));
    expect(tester.getSize(find.byType(EqualHeightRow)), const Size(200, 60));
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
