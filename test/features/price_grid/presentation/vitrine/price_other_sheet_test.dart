import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_other_sheet.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';

class _MockPriceGridBloc extends MockBloc<PriceGridEvent, PriceGridState>
    implements PriceGridBloc {}

const _suitcase = VitrineTile(
  kind: PriceItemKind.suitcase23,
  label: 'Valise 23 kg',
);

const _tabletItem = PriceGridItemModel(
  id: 't1',
  label: 'Tablette',
  unitPriceNet: 60.0,
  unitPriceDisplay: 63.0,
  position: 1,
);

const _tabletTile = VitrineTile(
  kind: null,
  label: 'Tablette',
  item: _tabletItem,
);

/// Monte un bouton qui ouvre la feuille « Autre chose » sur [tiles] et l'ouvre.
Future<PriceGridBloc> _open(
  WidgetTester tester, {
  List<VitrineTile> tiles = const [_suitcase],
  Size size = const Size(1200, 2600),
  Locale locale = AppL10n.fr,
}) async {
  // La fenêtre de test par défaut (800×600) tronque le pavé numérique.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final bloc = _MockPriceGridBloc();
  whenListen(
    bloc,
    const Stream<PriceGridState>.empty(),
    initialState: const PriceGridLoaded([]),
  );

  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<PriceGridBloc>.value(
        value: bloc,
        child: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => PriceOtherSheet.show(context, tiles: tiles),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Ouvrir'));
  // Le pavé joue une animation d'entrée (flutter_animate) : la laisser finir.
  await tester.pumpAndSettle();
  return bloc;
}

/// Texte égal à [expected], espaces insécables (formats de prix) comptés comme
/// des espaces.
Finder _text(String expected) => find.byWidgetPredicate(
  (w) => w is Text && _plain(w.data) == _plain(expected),
);

String _plain(String? s) => (s ?? '').replaceAll(RegExp(r'[  ]'), ' ');

Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, d).last);
    await tester.pump();
  }
}

Future<void> _name(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextFormField), name);
  await tester.pump();
}

bool _nameHasFocus(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

DonyButton _submit(WidgetTester tester) =>
    tester.widget<DonyButton>(find.byKey(const Key('price-other-submit')));

void main() {
  setUpAll(() {
    registerFallbackValue(const PriceGridLoadRequested());
  });

  group('PriceOtherSheet', () {
    testWidgets('contenu : titre, sous-titre, champ « Quoi ? » et idées', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Autre chose'), findsOneWidget);
      expect(
        find.text('Écrivez ce que vous prenez, puis votre prix.'),
        findsOneWidget,
      );
      expect(find.text('Quoi ?'), findsOneWidget);
      expect(find.text('Ex. : Sac de riz 25 kg'), findsOneWidget);
      expect(find.text('Idées'), findsOneWidget);
      expect(find.text('Votre prix pour un article'), findsOneWidget);
      expect(find.text('Vélo'), findsOneWidget);
    });

    testWidgets('bouton désactivé tant que le nom ou le montant manque '
        '(espaces seuls compris)', (tester) async {
      await _open(tester);

      // Ni nom ni montant.
      expect(find.text('Ajouter'), findsOneWidget);
      expect(_submit(tester).onPressed, isNull);

      // Montant seul.
      await _type(tester, '40');
      expect(_submit(tester).onPressed, isNull);
      expect(find.text('Ajouter'), findsOneWidget);

      // Des espaces ne font pas un nom.
      await _name(tester, '   ');
      expect(_submit(tester).onPressed, isNull);
    });

    testWidgets('nom seul, sans montant : bouton désactivé', (tester) async {
      await _open(tester);

      await _name(tester, 'Pirogue');

      expect(_submit(tester).onPressed, isNull);
      expect(find.text('Ajouter'), findsOneWidget);
    });

    testWidgets('nom et montant valides : « Ajouter à 40 € » actif', (
      tester,
    ) async {
      await _open(tester);

      await _name(tester, 'Pirogue');
      await _type(tester, '40');

      expect(_text('Ajouter à 40 €'), findsOneWidget);
      expect(_submit(tester).onPressed, isNotNull);
    });

    testWidgets('idée touchée remplit le champ', (tester) async {
      await _open(tester);

      await tester.tap(find.text('Sac de riz 25 kg'));
      await tester.pump();

      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Sac de riz 25 kg',
      );
    });

    testWidgets('idée déjà dans la grille absente', (tester) async {
      await _open(tester, tiles: const [_suitcase, _tabletTile]);

      expect(find.text('Tablette'), findsNothing);
      expect(find.text('Vélo'), findsOneWidget);
    });

    testWidgets('nouveau nom + 40 : ajout source custom, libellé trimé', (
      tester,
    ) async {
      final bloc = await _open(tester);

      await _name(tester, '  Pirogue  ');
      await _type(tester, '40');
      await tester.tap(find.byKey(const Key('price-other-submit')));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemAddRequested>()
                .having((e) => e.label, 'label', 'Pirogue')
                .having((e) => e.unitPriceNet, 'prix', 40)
                .having((e) => e.source, 'source', 'custom')
                .having((e) => e.catalogKey, 'clé', isNull),
          ),
        ),
      ).called(1);
      // La feuille est fermée.
      expect(find.text('Quoi ?'), findsNothing);
    });

    testWidgets('nom changé pendant l\'animation de sortie : aucune erreur '
        '(FLUTTER-1C)', (tester) async {
      await _open(tester);
      await _name(tester, 'Pirogue');
      await _type(tester, '40');
      final controller = tester
          .widget<TextFormField>(find.byType(TextFormField))
          .controller!;

      await tester.tap(find.byKey(const Key('price-other-submit')));
      // Fermeture, puis la frame d'après : `whenComplete` est passé et son
      // rappel différé a tourné, la feuille sort encore.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(TextFormField), findsOneWidget);

      // Ce que fait le clavier qui se replie : il valide le mot en cours, le
      // contrôleur notifie, le nom est recopié.
      controller.text = 'Pirogue rouge';
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(TextFormField), findsNothing);
    });

    // Un toucher hors du champ replie déjà le clavier (`onTapOutside` de
    // DonyTextField) : ces deux tests activent la touche et l'idée sans
    // pointeur, comme un lecteur d'écran, pour vérifier la feuille elle-même.
    testWidgets('première touche du pavé : le clavier du système se replie', (
      tester,
    ) async {
      await _open(tester);
      await tester.showKeyboard(find.byType(TextFormField));
      await tester.pump();
      expect(_nameHasFocus(tester), isTrue);

      tester.widget<InkWell>(find.widgetWithText(InkWell, '4').last).onTap!();
      await tester.pump();

      expect(_nameHasFocus(tester), isFalse);
      expect(find.byKey(const Key('price-amount')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('price-amount'))).data,
        '4',
      );
    });

    testWidgets('idée choisie : le clavier du système se replie', (
      tester,
    ) async {
      await _open(tester);
      await tester.showKeyboard(find.byType(TextFormField));
      await tester.pump();
      expect(_nameHasFocus(tester), isTrue);

      tester
          .widget<DonyChip>(find.widgetWithText(DonyChip, 'Sac de riz 25 kg'))
          .onTap!();
      await tester.pump();

      expect(_nameHasFocus(tester), isFalse);
    });

    testWidgets('« 23 kg suitcase » en français : rouvre la feuille de '
        'Valise 23 kg avec le montant tapé, aucun ajout', (tester) async {
      final bloc = await _open(tester);

      await _name(tester, '23 kg suitcase');
      await _type(tester, '40');
      await tester.tap(find.byKey(const Key('price-other-submit')));
      await tester.pumpAndSettle();

      verifyNever(() => bloc.add(any(that: isA<PriceGridItemAddRequested>())));
      // La feuille « Autre chose » est partie, celle de la valise s'ouvre.
      expect(find.text('Quoi ?'), findsNothing);
      expect(find.text('Valise 23 kg'), findsOneWidget);
      expect(_text('Je prends à 40 €'), findsOneWidget);
    });

    testWidgets('nom de 120 caractères : le champ en garde 100 et l\'événement '
        'porte au plus 100 caractères', (tester) async {
      final bloc = await _open(tester);

      await _name(tester, 'a' * 120);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text
            .length,
        100,
      );

      await _type(tester, '40');
      await tester.tap(find.byKey(const Key('price-other-submit')));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemAddRequested>().having(
              (e) => e.label.length,
              'longueur du libellé',
              100,
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets(
      'anglais : libellés anglais et « Add for 40 € » sur une ligne',
      (tester) async {
        enableEnglish();
        await _open(tester, size: const Size(360, 2000), locale: AppL10n.en);

        expect(find.text('Something else'), findsOneWidget);
        expect(find.text('What?'), findsOneWidget);
        expect(find.text('Add'), findsOneWidget);

        await _name(tester, 'Pirogue');
        await _type(tester, '40');

        expect(tester.takeException(), isNull);
        expect(_text('Add for 40 €'), findsOneWidget);
      },
    );

    testWidgets('360 dp : aucun débordement, libellé du bouton sur une ligne', (
      tester,
    ) async {
      await _open(tester, size: const Size(360, 2000));

      await _name(tester, 'Pirogue');
      await _type(tester, '25000');

      expect(tester.takeException(), isNull);
      final label = find.byWidgetPredicate(
        (w) => w is Text && (w.data ?? '').startsWith('Ajouter à'),
      );
      expect(label, findsOneWidget);
      expect(tester.widget<Text>(label).maxLines, anyOf(isNull, 1));
    });
  });
}
