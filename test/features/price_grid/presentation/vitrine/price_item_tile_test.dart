import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_tile.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/currency_test_doubles.dart';
import '../../../../helpers/l10n_test_helpers.dart';

const _suitcase = PriceGridItemModel(
  id: 'a1',
  label: 'Valise 23 kg',
  unitPriceNet: 150,
  unitPriceDisplay: 157.5,
  position: 1,
);

const _bike = PriceGridItemModel(
  id: 'a2',
  label: 'Vélo',
  unitPriceNet: 90,
  unitPriceDisplay: 94.5,
  position: 2,
);

/// Monte [child] dans une colonne de la largeur d'une carte à 360 dp.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  ThemeData? theme,
  double width = 154,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: IntrinsicHeight(child: child),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Texte égal à [expected], espaces insécables (formats de prix) comptés comme
/// des espaces.
Finder _text(String expected) => find.byWidgetPredicate(
  (w) => w is Text && _plain(w.data) == _plain(expected),
);

String _plain(String? s) => (s ?? '').replaceAll(RegExp(r'[  ]'), ' ');

void main() {
  group('PriceItemTile', () {
    testWidgets('objet pas pris : dessin, nom, pastille « Ajouter », '
        'ni prix ni coche', (tester) async {
      await _pump(
        tester,
        PriceItemTile(
          tile: const VitrineTile(
            kind: PriceItemKind.suitcase23,
            label: 'Valise 23 kg',
          ),
          onTap: () {},
        ),
      );

      expect(
        tester.widget<PriceItemArt>(find.byType(PriceItemArt)).kind,
        PriceItemKind.suitcase23,
      );
      expect(find.text('Valise 23 kg'), findsOneWidget);
      expect(find.text('Ajouter'), findsOneWidget);
      expect(find.byKey(const Key('price-tile-price')), findsNothing);
      expect(find.byKey(const Key('price-tile-check')), findsNothing);
    });

    testWidgets('objet pris : prix net en grand, unité, coche', (tester) async {
      await _pump(
        tester,
        PriceItemTile(
          tile: const VitrineTile(
            kind: PriceItemKind.suitcase23,
            label: 'Valise 23 kg',
            item: _suitcase,
          ),
          onTap: () {},
        ),
      );

      // Prix net (règle du 20/10), pas le prix payé par l'expéditeur.
      expect(_text('150 €'), findsOneWidget);
      expect(find.text('par valise'), findsOneWidget);
      expect(find.byKey(const Key('price-tile-check')), findsOneWidget);
      expect(find.text('Ajouter'), findsNothing);
    });

    testWidgets('article hors vitrine pris : colis générique, « par '
        'article »', (tester) async {
      await _pump(
        tester,
        PriceItemTile(
          tile: const VitrineTile(kind: null, label: 'Vélo', item: _bike),
          onTap: () {},
        ),
      );

      expect(tester.widget<PriceItemArt>(find.byType(PriceItemArt)).kind, null);
      expect(_text('90 €'), findsOneWidget);
      expect(find.text('par article'), findsOneWidget);
    });

    testWidgets('lecteur d\'écran : un seul bouton, « Ajouter … » ou '
        '« …, prix, modifier »', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        Column(
          children: [
            PriceItemTile(
              tile: const VitrineTile(
                kind: PriceItemKind.bag10,
                label: 'Sac 10 kg',
              ),
              onTap: () {},
            ),
            PriceItemTile(
              tile: const VitrineTile(
                kind: PriceItemKind.suitcase23,
                label: 'Valise 23 kg',
                item: _suitcase,
              ),
              onTap: () {},
            ),
          ],
        ),
      );

      expect(
        tester.getSemantics(find.byType(PriceItemTile).first),
        matchesSemantics(
          label: 'Ajouter Sac 10 kg',
          isButton: true,
          hasTapAction: true,
        ),
      );
      final taken = tester.getSemantics(find.byType(PriceItemTile).last);
      expect(_plain(taken.label), 'Valise 23 kg, 150 €, modifier');
      semantics.dispose();
    });

    testWidgets('toucher la carte appelle onTap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        PriceItemTile(
          tile: const VitrineTile(kind: PriceItemKind.tv, label: 'Télévision'),
          onTap: () => taps++,
        ),
      );

      await tester.tap(find.byType(PriceItemTile));
      expect(taps, 1);
    });

    testWidgets('en F CFA, carte de 154 dp à texte 1,5 : montant entier, '
        'sans débordement', (tester) async {
      registerCurrencyPreference('XOF');
      await _pump(
        tester,
        PriceItemTile(
          tile: const VitrineTile(
            kind: PriceItemKind.suitcase32,
            label: 'Valise 32 kg',
            item: PriceGridItemModel(
              id: 'a3',
              label: 'Valise 32 kg',
              unitPriceNet: 125000,
              unitPriceDisplay: 131250,
              position: 1,
            ),
          ),
          onTap: () {},
        ),
        textScale: 1.5,
      );

      expect(tester.takeException(), isNull);
      expect(_text('125 000 F CFA'), findsOneWidget);
    });

    testWidgets('anglais : « Add » et « per suitcase »', (tester) async {
      useEnglish();
      await _pump(
        tester,
        Column(
          children: [
            PriceItemTile(
              tile: const VitrineTile(
                kind: PriceItemKind.bag10,
                label: '10 kg bag',
              ),
              onTap: () {},
            ),
            PriceItemTile(
              tile: const VitrineTile(
                kind: PriceItemKind.suitcase23,
                label: '23 kg suitcase',
                item: _suitcase,
              ),
              onTap: () {},
            ),
          ],
        ),
      );

      expect(find.text('Add'), findsOneWidget);
      expect(find.text('per suitcase'), findsOneWidget);
    });

    testWidgets('mode sombre : rendu sans erreur', (tester) async {
      await _pump(
        tester,
        PriceItemTile(
          tile: const VitrineTile(
            kind: PriceItemKind.laptop,
            label: 'Ordinateur portable',
            item: _suitcase,
          ),
          onTap: () {},
        ),
        theme: AppTheme.dark(),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Ordinateur portable'), findsOneWidget);
    });
  });

  group('PriceOtherTile', () {
    testWidgets('« Autre chose », exemples, un seul bouton', (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await _pump(tester, PriceOtherTile(onTap: () => taps++));

      expect(find.text('Autre chose'), findsOneWidget);
      expect(find.text('Sac de riz, vélo, tablette…'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(PriceOtherTile)),
        matchesSemantics(
          label: 'Autre chose, Sac de riz, vélo, tablette…',
          isButton: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.byType(PriceOtherTile));
      expect(taps, 1);
      semantics.dispose();
    });

    testWidgets('anglais : « Something else »', (tester) async {
      useEnglish();
      await _pump(tester, PriceOtherTile(onTap: () {}));

      expect(find.text('Something else'), findsOneWidget);
    });
  });
}
