import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_keypad.dart';
import 'package:dony/features/price_grid/bloc/price_grid_bloc.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_sheet.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/app_fonts.dart';
import '../../../../helpers/currency_test_doubles.dart';
import '../../../../helpers/l10n_test_helpers.dart';

class _MockPriceGridBloc extends MockBloc<PriceGridEvent, PriceGridState>
    implements PriceGridBloc {}

const _taken = PriceGridItemModel(
  id: 'a1',
  label: 'Sac 10 kg',
  unitPriceNet: 25.0,
  unitPriceDisplay: 26.25,
  position: 1,
);

/// Monte un bouton qui ouvre la feuille de [tile] et l'ouvre.
Future<PriceGridBloc> _open(
  WidgetTester tester,
  VitrineTile tile, {
  String? initialRaw,
  Size size = const Size(1200, 2600),
  ThemeData? theme,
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
      theme: theme,
      home: BlocProvider<PriceGridBloc>.value(
        value: bloc,
        child: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => PriceItemSheet.show(
                context,
                tile: tile,
                initialRaw: initialRaw,
              ),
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

String _plain(String? s) =>
    (s ?? '').replaceAll(RegExp(r'[\u00a0\u202f]'), ' ');

Future<void> _type(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, d).last);
    await tester.pump();
  }
}

DonyButton _button(WidgetTester tester, Key key) =>
    tester.widget<DonyButton>(find.byKey(key));

void main() {
  setUpAll(() {
    registerFallbackValue(const PriceGridLoadRequested());
  });

  group('PriceItemSheet', () {
    testWidgets('objet pas pris, sans prix de route : montant vide, '
        '« Je prends » désactivé', (tester) async {
      await _open(
        tester,
        const VitrineTile(kind: PriceItemKind.bag10, label: 'Sac 10 kg'),
      );

      expect(find.text('Je prends'), findsOneWidget);
      expect(
        tester
            .widget<DonyButton>(find.widgetWithText(DonyButton, 'Je prends'))
            .onPressed,
        isNull,
      );
      expect(find.text('Retirer cet article'), findsNothing);
      expect(find.byKey(const Key('price-item-route-pill')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('price-amount'))).data,
        '0',
      );
    });

    testWidgets('contenu : dessin, nom et précision de l\'objet', (
      tester,
    ) async {
      await _open(
        tester,
        const VitrineTile(kind: PriceItemKind.bag10, label: 'Sac 10 kg'),
      );

      final art = tester.widget<PriceItemArt>(find.byType(PriceItemArt));
      expect(art.kind, PriceItemKind.bag10);
      expect(art.width, 120);
      expect(art.height, 96);
      expect(find.text('Sac 10 kg'), findsOneWidget);
      expect(find.text('Sac de sport ou bagage cabine'), findsOneWidget);
    });

    testWidgets('article hors vitrine : colis générique, pas de précision', (
      tester,
    ) async {
      await _open(tester, const VitrineTile(kind: null, label: 'Vélo'));

      expect(tester.widget<PriceItemArt>(find.byType(PriceItemArt)).kind, null);
      expect(find.text('Vélo'), findsOneWidget);
    });

    testWidgets('taper 35 puis valider envoie l\'ajout avec la source catalog '
        'et ferme la feuille', (tester) async {
      final bloc = await _open(
        tester,
        const VitrineTile(kind: PriceItemKind.bag10, label: 'Sac 10 kg'),
      );

      await _type(tester, '35');
      expect(_text('Je prends à 35 €'), findsOneWidget);

      await tester.tap(find.byKey(const Key('price-item-submit')));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemAddRequested>()
                .having((e) => e.label, 'label', 'Sac 10 kg')
                .having((e) => e.unitPriceNet, 'prix', 35)
                .having((e) => e.source, 'source', 'catalog')
                .having((e) => e.catalogKey, 'clé', 'bag10'),
          ),
        ),
      ).called(1);
      expect(find.byType(PriceItemArt), findsNothing);
    });

    testWidgets('prix de route : prérempli et pastille affichée', (
      tester,
    ) async {
      await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.mediumBox,
          label: 'Carton moyen',
          routePrice: 45,
        ),
      );

      expect(_text('Prix habituel sur ce trajet : 45 €'), findsOneWidget);
      expect(_text('Je prends à 45 €'), findsOneWidget);
    });

    testWidgets('prix de route d\'un article libre : source route_suggestion, '
        'sans clé', (tester) async {
      final bloc = await _open(
        tester,
        const VitrineTile(kind: null, label: 'Vélo', routePrice: 30),
      );

      await tester.tap(find.byKey(const Key('price-item-submit')));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemAddRequested>()
                .having((e) => e.label, 'label', 'Vélo')
                .having((e) => e.unitPriceNet, 'prix', 30)
                .having((e) => e.source, 'source', 'route_suggestion')
                .having((e) => e.catalogKey, 'clé', isNull),
          ),
        ),
      ).called(1);
    });

    testWidgets('article libre sans prix de route : source custom', (
      tester,
    ) async {
      final bloc = await _open(
        tester,
        const VitrineTile(kind: null, label: 'Vélo'),
      );

      await _type(tester, '20');
      await tester.tap(find.byKey(const Key('price-item-submit')));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemAddRequested>()
                .having((e) => e.source, 'source', 'custom')
                .having((e) => e.catalogKey, 'clé', isNull),
          ),
        ),
      ).called(1);
    });

    testWidgets('initialRaw l\'emporte sur le prix de route', (tester) async {
      await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.mediumBox,
          label: 'Carton moyen',
          routePrice: 45,
        ),
        initialRaw: '50',
      );

      expect(_text('Je prends à 50 €'), findsOneWidget);
      expect(_text('Je prends à 45 €'), findsNothing);
    });

    testWidgets('article pris : prix de l\'article, « Garder à », pas de '
        'pastille', (tester) async {
      await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.bag10,
          label: 'Sac 10 kg',
          item: _taken,
          routePrice: 45,
        ),
      );

      expect(_text('Garder à 25 €'), findsOneWidget);
      expect(find.byKey(const Key('price-item-route-pill')), findsNothing);
      expect(find.text('Retirer cet article'), findsOneWidget);
    });

    testWidgets('article pris : changer le prix envoie la modification', (
      tester,
    ) async {
      final bloc = await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.bag10,
          label: 'Sac 10 kg',
          item: _taken,
        ),
      );

      tester.widget<DonyKeypad>(find.byType(DonyKeypad)).onDelete();
      await tester.pump();
      await _type(tester, '0');
      expect(_text('Garder à 20 €'), findsOneWidget);

      await tester.tap(find.byKey(const Key('price-item-submit')));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemUpdateRequested>()
                .having((e) => e.itemId, 'id', 'a1')
                .having((e) => e.label, 'label', 'Sac 10 kg')
                .having((e) => e.unitPriceNet, 'prix', 20),
          ),
        ),
      ).called(1);
    });

    testWidgets('article pris : « Garder » désactivé quand le montant est '
        'vidé', (tester) async {
      await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.bag10,
          label: 'Sac 10 kg',
          item: _taken,
        ),
      );

      tester.widget<DonyKeypad>(find.byType(DonyKeypad)).onDelete();
      await tester.pump();
      tester.widget<DonyKeypad>(find.byType(DonyKeypad)).onDelete();
      await tester.pump();

      expect(find.text('Garder'), findsOneWidget);
      expect(_button(tester, const Key('price-item-submit')).onPressed, isNull);
    });

    testWidgets('article pris : retirer sans confirmation', (tester) async {
      final bloc = await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.bag10,
          label: 'Sac 10 kg',
          item: _taken,
        ),
      );

      await tester.tap(find.text('Retirer cet article'));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          any(
            that: isA<PriceGridItemDeleteRequested>().having(
              (e) => e.itemId,
              'id',
              'a1',
            ),
          ),
        ),
      ).called(1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(PriceItemArt), findsNothing);
    });

    testWidgets('anglais : « Add for 35 € »', (tester) async {
      useEnglish();
      await _open(
        tester,
        const VitrineTile(kind: PriceItemKind.bag10, label: 'Bag 10 kg'),
      );

      expect(find.text('Add'), findsOneWidget);
      await _type(tester, '35');
      // Le format suit la devise (EUR : « 35 € »), pas la langue de l'écran.
      expect(_text('Add for 35 €'), findsOneWidget);
    });

    testWidgets('en F CFA : montant entier, sans décimales', (tester) async {
      registerCurrencyPreference('XOF');
      await _open(
        tester,
        const VitrineTile(
          kind: PriceItemKind.suitcase23,
          label: 'Valise 23 kg',
          routePrice: 25000,
        ),
      );

      expect(
        _text('Prix habituel sur ce trajet : 25 000 F CFA'),
        findsOneWidget,
      );
      final label = tester
          .widget<DonyButton>(find.byKey(const Key('price-item-submit')))
          .label;
      expect(_plain(label), 'Je prends à 25 000 F CFA');
    });

    for (final english in [false, true]) {
      testWidgets(
        'libellés longs à 360 dp (${english ? 'en' : 'fr'}) : une ligne, '
        'sans débordement ni bouton plus haut',
        (tester) async {
          if (english) useEnglish();
          registerCurrencyPreference('XOF');
          await _open(
            tester,
            const VitrineTile(
              kind: PriceItemKind.suitcase32,
              label: 'Valise 32 kg',
              item: _taken,
            ),
            initialRaw: '123456',
            size: const Size(360, 2600),
          );

          expect(tester.takeException(), isNull);
          final submit = find.byKey(const Key('price-item-submit'));
          final remove = find.byKey(const Key('price-item-remove'));
          expect(tester.getSize(submit).height, 54);
          expect(tester.getSize(remove).height, 54);
          expect(tester.getSize(submit).width, lessThanOrEqualTo(360));
        },
      );
    }

    for (final english in [false, true]) {
      testWidgets(
        'petit écran 360×640 (${english ? 'en' : 'fr'}), objet pris : '
        'dessin et deux boutons sans débordement, dernière rangée du pavé '
        'atteignable',
        (tester) async {
          if (english) useEnglish();
          // Vraies polices et vrai thème : la police de repli des tests (un
          // carré par caractère) fausserait les hauteurs.
          await loadAppFonts();
          await _open(
            tester,
            const VitrineTile(
              kind: PriceItemKind.suitcase23,
              label: 'Valise 23 kg',
              item: _taken,
            ),
            size: const Size(360, 640),
            theme: AppTheme.light(),
          );
          expect(tester.takeException(), isNull);

          expect(find.byType(PriceItemArt), findsOneWidget);
          final submit = find.byKey(const Key('price-item-submit'));
          final remove = find.byKey(const Key('price-item-remove'));
          expect(submit.hitTestable(), findsOneWidget);
          expect(remove.hitTestable(), findsOneWidget);
          expect(tester.getRect(remove).bottom, lessThanOrEqualTo(640));

          // Dernière rangée du pavé : la feuille défile jusqu'à elle, et la
          // touche n'est pas cachée sous les boutons collés en bas.
          final zero = find.widgetWithText(InkWell, '0').last;
          await tester.ensureVisible(zero);
          await tester.pumpAndSettle();
          expect(zero.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(zero).bottom,
            lessThanOrEqualTo(tester.getRect(submit).top),
          );

          await tester.tap(zero);
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            tester.widget<Text>(find.byKey(const Key('price-amount'))).data,
            '250',
            reason: 'la touche 0 a bien été reçue (25 → 250)',
          );
        },
      );
    }
  });
}
