import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('chaque objet et le colis générique se chargent sans erreur', (
    tester,
  ) async {
    for (final kind in [...PriceItemKind.values, null]) {
      await tester.pumpWidget(MaterialApp(home: PriceItemArt(kind: kind)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SvgPicture), findsOneWidget);
    }
  });

  testWidgets('mode sombre : currentColor = onSurface du thème', (
    tester,
  ) async {
    final dark = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark,
        home: const PriceItemArt(kind: PriceItemKind.suitcase23),
      ),
    );
    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    // flutter_svg 2.3.0 : le thème vit sur le chargeur, pas sur le widget.
    final loader = svg.bytesLoader as SvgLoader<dynamic>;
    expect(loader.theme?.currentColor, dark.colorScheme.onSurface);
  });

  testWidgets("décoratif : absent de l'arbre d'accessibilité", (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(home: PriceItemArt(kind: PriceItemKind.tv)),
    );
    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    handle.dispose();
  });
}
