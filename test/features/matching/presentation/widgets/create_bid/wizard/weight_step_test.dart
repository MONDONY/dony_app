import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/round_step_button.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid/wizard/weight_step.dart';
import 'package:dony/features/matching/presentation/widgets/custom_items_section.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_art.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../trip_owner/trip_card_harness.dart' show loadAppFonts;

AnnouncementModel _announcement({
  double availableKg = 10,
  double? totalKg,
  double? pricePerKg = 12,
  String capacityUnit = 'SUITCASE_23KG',
  List<AnnouncementGridItemModel> grid = const [],
}) => AnnouncementModel(
  id: 'ann-weight-step',
  travelerId: 'traveler-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 8),
  availableKg: availableKg,
  totalKg: totalKg ?? availableKg,
  pricePerKg: pricePerKg,
  capacityUnit: capacityUnit,
  priceGridItems: grid,
  status: 'OPEN',
  bidsCount: 0,
  createdAt: DateTime(2026, 7),
  updatedAt: DateTime(2026, 7),
);

const _gridItems = [
  AnnouncementGridItemModel(
    id: 'phone',
    label: 'Téléphone',
    unitPriceNet: 10,
    unitPriceDisplay: 10,
  ),
  AnnouncementGridItemModel(
    id: 'shoes',
    label: 'Chaussures',
    unitPriceNet: 8,
    unitPriceDisplay: 8,
  ),
];

void main() {
  late ValueNotifier<double> weight;
  late ValueNotifier<Map<String, int>> grid;
  late ValueNotifier<List<BidCustomItemDraft>> customItems;
  late TextEditingController proposal;
  late List<String> haptics;

  setUp(() {
    weight = ValueNotifier<double>(0);
    grid = ValueNotifier<Map<String, int>>({});
    customItems = ValueNotifier<List<BidCustomItemDraft>>([]);
    proposal = TextEditingController();
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
      weight.dispose();
      grid.dispose();
      customItems.dispose();
      proposal.dispose();
    });
  });

  Widget step({
    AnnouncementModel? announcement,
    bool negotiation = false,
    String? priceLabel,
    String? perKgLabel,
    Set<CreateBidField> highlighted = const {},
    int attempt = 0,
    Locale locale = AppL10n.fr,
    double width = 360,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: WeightStep(
              announcement: announcement ?? _announcement(),
              weight: weight,
              gridQuantities: grid,
              customItems: customItems,
              proposalCtrl: proposal,
              negotiation: negotiation,
              priceLabel: priceLabel,
              perKgLabel: perKgLabel,
              highlighted: highlighted,
              attempt: attempt,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    // flutter_animate (fondu des lignes de grille) : plusieurs images.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  String field(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('weight-field')))
      .controller!
      .text;

  Future<void> tapPlus(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('weight-increment')));
    await tester.pump();
  }

  Future<void> tapMinus(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('weight-decrement')));
    await tester.pump();
  }

  group('− et +', () {
    testWidgets('« + » fait passer 5 à 5,5', (tester) async {
      weight.value = 5;
      await pump(tester, step());

      await tapPlus(tester);

      expect(weight.value, 5.5);
      expect(field(tester), '5,5');
    });

    testWidgets('« − » à 0 reste à 0', (tester) async {
      await pump(tester, step());

      await tapMinus(tester);

      expect(weight.value, 0);
      expect(field(tester), '0');
    });

    testWidgets('« − » redescend de 0,5 kg', (tester) async {
      weight.value = 2;
      await pump(tester, step());

      await tapMinus(tester);

      expect(weight.value, 1.5);
    });

    testWidgets('« + » s\'arrête à availableKg', (tester) async {
      weight.value = 9.5;
      await pump(tester, step());

      await tapPlus(tester);
      expect(weight.value, 10);
      await tapPlus(tester);
      expect(weight.value, 10);
    });

    testWidgets('capacité non multiple du pas : arrêt au demi-kilo inférieur', (
      tester,
    ) async {
      weight.value = 10;
      await pump(tester, step(announcement: _announcement(availableKg: 10.3)));

      await tapPlus(tester);

      expect(weight.value, 10);
    });

    testWidgets('capacité de 0,3 kg : « + » ne dépasse jamais la capacité', (
      tester,
    ) async {
      await pump(tester, step(announcement: _announcement(availableKg: 0.3)));

      await tapPlus(tester);

      expect(weight.value, 0.3);
      expect(field(tester), '0,3');
      await tapPlus(tester);
      expect(weight.value, 0.3);
    });

    testWidgets('un poids changé hors du champ met le chiffre à jour', (
      tester,
    ) async {
      await pump(tester, step());

      weight.value = 3.5;
      await tester.pump();

      expect(field(tester), '3,5');
    });

    testWidgets('en anglais, le séparateur décimal est le point', (
      tester,
    ) async {
      weight.value = 0.5;
      await pump(tester, step(locale: AppL10n.en));

      expect(field(tester), '0.5');
    });
  });

  group('puces de raccourci', () {
    testWidgets('availableKg 18 : puces 1, 3 et 5 seulement', (tester) async {
      await pump(tester, step(announcement: _announcement(availableKg: 18)));

      for (final kg in [1, 3, 5]) {
        expect(find.byKey(Key('weight-chip-$kg')), findsOneWidget);
      }
      for (final kg in [23, 32]) {
        expect(find.byKey(Key('weight-chip-$kg')), findsNothing);
      }
    });

    testWidgets('availableKg 40 : cinq puces, toucher 23 pose 23 kg', (
      tester,
    ) async {
      await pump(tester, step(announcement: _announcement(availableKg: 40)));

      for (final kg in [1, 3, 5, 23, 32]) {
        expect(find.byKey(Key('weight-chip-$kg')), findsOneWidget);
      }

      await tester.tap(find.byKey(const Key('weight-chip-23')));
      await tester.pump();

      expect(weight.value, 23);
      expect(field(tester), '23');
    });

    testWidgets('puce choisie en bleu nuit, les autres en gris clair, sans '
        'contour, 44 de haut (nouveau style lot 3b)', (tester) async {
      weight.value = 5;
      await pump(tester, step(announcement: _announcement(availableKg: 40)));

      BoxDecoration decorationOf(int kg) {
        final box = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byKey(Key('weight-chip-$kg')),
            matching: find.byType(DecoratedBox),
          ),
        );
        return box.decoration as BoxDecoration;
      }

      final cs = AppTheme.light().colorScheme;
      expect(decorationOf(5).color, cs.inverseSurface);
      expect(decorationOf(5).border, isNull);
      expect(decorationOf(5).boxShadow, isNull);
      expect(decorationOf(3).color, cs.surfaceContainerHighest);
      expect(decorationOf(3).border, isNull);
      expect(
        decorationOf(3).borderRadius,
        BorderRadius.circular(DonyRadius.full),
      );
      expect(
        tester.getSize(find.byKey(const Key('weight-chip-3'))).height,
        greaterThanOrEqualTo(kDonyMinTapTarget),
      );
      final selectedText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('weight-chip-5')),
          matching: find.byType(Text),
        ),
      );
      expect(selectedText.style?.color, cs.onInverseSurface);

      await tester.tap(find.byKey(const Key('weight-chip-3')));
      await tester.pump();
      expect(decorationOf(3).color, cs.inverseSurface);
      expect(decorationOf(5).color, cs.surfaceContainerHighest);
    });

    testWidgets('kilo libre : toutes les puces, aucun plafond', (tester) async {
      await pump(
        tester,
        step(
          announcement: _announcement(availableKg: 1, capacityUnit: 'KG_FREE'),
        ),
      );

      for (final kg in [1, 3, 5, 23, 32]) {
        expect(find.byKey(Key('weight-chip-$kg')), findsOneWidget);
      }
      // Pas de « il reste 1 kg » : la capacité d'un kilo libre n'est pas fixe.
      expect(find.textContaining('Il reste'), findsNothing);
      expect(find.text('Kilo libre : choisissez votre poids'), findsOneWidget);
    });
  });

  group('saisie au clavier', () {
    testWidgets('toucher le chiffre ouvre un champ décimal, 2,7 donne 2.7', (
      tester,
    ) async {
      await pump(tester, step());

      final textField = tester.widget<TextField>(
        find.byKey(const Key('weight-field')),
      );
      expect(
        textField.keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );

      await tester.tap(find.byKey(const Key('weight-field')));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.enterText(find.byKey(const Key('weight-field')), '2,7');
      await tester.pump();

      expect(weight.value, 2.7);
    });

    testWidgets('saisie au point « 1.5 » acceptée, reformatée à la perte du '
        'focus', (tester) async {
      await pump(tester, step());

      await tester.enterText(find.byKey(const Key('weight-field')), '1.5');
      await tester.pump();
      expect(weight.value, 1.5);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(field(tester), '1,5');
    });

    testWidgets('lettres et second séparateur refusés', (tester) async {
      await pump(tester, step());

      await tester.enterText(find.byKey(const Key('weight-field')), '2,5');
      await tester.pump();
      await tester.enterText(find.byKey(const Key('weight-field')), '2,5,1');
      await tester.pump();
      expect(field(tester), '2,5');

      await tester.enterText(find.byKey(const Key('weight-field')), 'abc');
      await tester.pump();
      expect(field(tester), '2,5');
      expect(weight.value, 2.5);
    });

    testWidgets('champ vidé : reste vide pendant l\'édition, retombe à 0 à la '
        'perte du focus', (tester) async {
      weight.value = 7;
      await pump(tester, step());

      await tester.enterText(find.byKey(const Key('weight-field')), '');
      await tester.pump();
      expect(field(tester), '');

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(field(tester), '0');
      expect(weight.value, 0);
    });

    testWidgets('vider puis saisir 99 ne revient pas au minimum', (
      tester,
    ) async {
      await pump(
        tester,
        step(
          announcement: _announcement(availableKg: 1, capacityUnit: 'KG_FREE'),
        ),
      );

      await tester.enterText(find.byKey(const Key('weight-field')), '');
      await tester.pump();
      await tester.enterText(find.byKey(const Key('weight-field')), '99');
      await tester.pump();

      expect(field(tester), '99');
      expect(weight.value, 99);
    });

    testWidgets('trajet borné : une saisie au-delà de availableKg est ramenée '
        'au maximum', (tester) async {
      await pump(tester, step());

      await tester.enterText(find.byKey(const Key('weight-field')), '42');
      await tester.pump();

      expect(weight.value, 10);
      expect(field(tester), '10');
    });

    testWidgets('déjà au plafond : saisir 42 recadre le champ à 10 tout de '
        'suite', (tester) async {
      weight.value = 10;
      await pump(tester, step());

      await tester.enterText(find.byKey(const Key('weight-field')), '42');
      await tester.pump();

      expect(weight.value, 10);
      expect(field(tester), '10');
    });

    testWidgets('kilo libre : « + » dépasse availableKg', (tester) async {
      weight.value = 1;
      await pump(
        tester,
        step(
          announcement: _announcement(availableKg: 1, capacityUnit: 'KG_FREE'),
        ),
      );

      await tapPlus(tester);
      await tapPlus(tester);

      expect(weight.value, 2);
    });
  });

  group('textes et carte prix', () {
    testWidgets('titre, sous-titre et repère', (tester) async {
      await pump(tester, step(announcement: _announcement(availableKg: 18.5)));

      expect(
        find.text('Combien de kilos voulez-vous envoyer ?'),
        findsOneWidget,
      );
      expect(
        find.text('Il reste 18,5 kg dans la valise du voyageur.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Repère : un téléphone pèse environ 0,5 kg, une paire de chaussures '
          'environ 1 kg.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('en anglais', (tester) async {
      weight.value = 1;
      await pump(
        tester,
        step(locale: AppL10n.en, priceLabel: r'$12.60', perKgLabel: r'$12.60'),
      );

      expect(find.text('How many kilos do you want to send?'), findsOneWidget);
      expect(find.text('Price for this weight'), findsOneWidget);
      expect(find.textContaining('service fee included'), findsOneWidget);
    });

    testWidgets('carte prix : frais de service inclus, jamais « minimum »', (
      tester,
    ) async {
      weight.value = 2;
      await pump(tester, step(priceLabel: '25,20 €', perKgLabel: '12,60 €'));

      expect(find.text('Prix pour ce poids'), findsOneWidget);
      expect(find.text('25,20 €'), findsOneWidget);
      expect(find.textContaining('frais de service inclus'), findsOneWidget);
      expect(find.textContaining('minimum'), findsNothing);
      expect(find.textContaining('Minimum'), findsNothing);
    });

    testWidgets('le prix au kilo est celui que l\'écran a calculé', (
      tester,
    ) async {
      weight.value = 2;
      await pump(tester, step(priceLabel: '25,20 €', perKgLabel: '12,60 €'));

      expect(
        find.text('12,60 € / kg, frais de service inclus'),
        findsOneWidget,
      );
    });

    testWidgets('sans prix au kilo : la carte garde son total, sans ligne '
        '« / kg »', (tester) async {
      weight.value = 2;
      await pump(tester, step(priceLabel: '25,20 €'));

      expect(find.text('25,20 €'), findsOneWidget);
      expect(find.textContaining('/ kg'), findsNothing);
    });

    testWidgets('le champ du poids a un libellé pour le lecteur d\'écran', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, step());

      expect(find.bySemanticsLabel('Poids du colis'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('pas de poids : pas de carte prix', (tester) async {
      await pump(tester, step());

      expect(find.text('Prix pour ce poids'), findsNothing);
      expect(find.textContaining('frais de service inclus'), findsNothing);
    });

    testWidgets('boutons − et + lisibles au lecteur d\'écran', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, step());

      expect(find.bySemanticsLabel('Retirer 0,5 kg'), findsOneWidget);
      expect(find.bySemanticsLabel('Ajouter 0,5 kg'), findsOneWidget);
      handle.dispose();
    });
  });

  group('articles de la grille', () {
    testWidgets(
      'grille seule : titre « Quels articles envoyez-vous ? », pas de '
      '− / +, pas de poids',
      (tester) async {
        await pump(
          tester,
          step(announcement: _announcement(pricePerKg: null, grid: _gridItems)),
        );

        expect(find.text('Quels articles envoyez-vous ?'), findsOneWidget);
        expect(
          find.text('Combien de kilos voulez-vous envoyer ?'),
          findsNothing,
        );
        expect(find.byKey(const Key('weight-decrement')), findsNothing);
        expect(find.byKey(const Key('weight-increment')), findsNothing);
        expect(find.byKey(const Key('weight-field')), findsNothing);
        expect(find.byKey(const Key('weight-chip-1')), findsNothing);
        expect(find.text('Téléphone'), findsOneWidget);
        expect(find.text('Chaussures'), findsOneWidget);
        expect(find.text('Articles à prix fixe'), findsNothing);
      },
    );

    testWidgets('les compteurs de la grille écrivent dans le notifier', (
      tester,
    ) async {
      await pump(
        tester,
        step(announcement: _announcement(pricePerKg: null, grid: _gridItems)),
      );

      await tester.tap(find.byKey(const Key('grid-item-add-phone')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('grid-item-add-phone')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('grid-item-add-shoes')));
      await tester.pump();

      expect(grid.value, {'phone': 2, 'shoes': 1});

      await tester.tap(find.byKey(const Key('grid-item-remove-shoes')));
      await tester.pump();
      expect(grid.value, {'phone': 2});
    });

    testWidgets('trajet mixte : bande des kilos compacte, puis les tuiles', (
      tester,
    ) async {
      weight.value = 5;
      await pump(
        tester,
        step(
          announcement: _announcement(grid: _gridItems),
          priceLabel: '70,00 €',
        ),
      );

      expect(find.text('Composez votre colis'), findsOneWidget);
      expect(find.text('Combien de kilos voulez-vous envoyer ?'), findsNothing);
      expect(find.byKey(const Key('weight-band')), findsOneWidget);
      expect(find.textContaining('reste 10 kg'), findsOneWidget);
      expect(find.text('Articles à prix fixe'), findsOneWidget);
      // Le total vit dans la barre du bas, plus dans une carte.
      expect(find.byKey(const Key('weight-price-card')), findsNothing);
      // Deux tuiles sur la même ligne.
      expect(
        tester.getTopLeft(find.byKey(const Key('grid-tile-phone'))).dy,
        tester.getTopLeft(find.byKey(const Key('grid-tile-shoes'))).dy,
      );
    });

    testWidgets('le chiffre du poids n\'a pas de fond sur la bande bleue', (
      tester,
    ) async {
      await pump(tester, step(announcement: _announcement(grid: _gridItems)));

      final decoration = tester
          .widget<TextField>(find.byKey(const Key('weight-field')))
          .decoration!;
      expect(decoration.filled, isFalse);
    });

    testWidgets('trajet mixte : raccourcis et − / + règlent le poids', (
      tester,
    ) async {
      await pump(tester, step(announcement: _announcement(grid: _gridItems)));

      await tester.tap(find.byKey(const Key('weight-chip-5')));
      await tester.pump();
      expect(weight.value, 5);
      await tapPlus(tester);
      expect(weight.value, 5.5);
      expect(field(tester), '5,5');
      expect(find.byKey(const Key('weight-chip-23')), findsNothing);
    });

    testWidgets('retirer n\'apparaît que sur un article choisi ; toucher la '
        'tuile ajoute le premier', (tester) async {
      await pump(tester, step(announcement: _announcement(grid: _gridItems)));
      expect(find.byKey(const Key('grid-item-remove-phone')), findsNothing);

      await tester.tap(find.text('Téléphone'));
      await tester.pump();
      expect(grid.value, {'phone': 1});
      expect(find.byKey(const Key('grid-item-remove-phone')), findsOneWidget);

      // Déjà choisi : seuls − et + changent la quantité.
      await tester.tap(find.text('Téléphone'));
      await tester.pump();
      expect(grid.value, {'phone': 1});
    });

    testWidgets('dessin de « Mes prix par article », colis pour un article '
        'libre', (tester) async {
      await pump(tester, step(announcement: _announcement(grid: _gridItems)));

      final kinds = tester
          .widgetList<PriceItemArt>(find.byType(PriceItemArt))
          .map((a) => a.kind)
          .toList();
      expect(kinds, [PriceItemKind.phone, null]);
    });

    testWidgets('− et + d\'une tuile : 44 px, nommés par article', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      grid.value = {'phone': 1};
      await pump(tester, step(announcement: _announcement(grid: _gridItems)));

      for (final key in ['grid-item-add-phone', 'grid-item-remove-phone']) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }
      expect(find.bySemanticsLabel('Ajouter un Téléphone'), findsOneWidget);
      expect(find.bySemanticsLabel('Retirer un Téléphone'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('trajet au kilo seul : pas de liste d\'articles', (
      tester,
    ) async {
      await pump(tester, step());

      expect(find.text('Articles à prix fixe'), findsNothing);
      expect(find.byKey(const Key('grid-item-add-phone')), findsNothing);
    });
  });

  group('proposition de prix', () {
    testWidgets('négociation : champ « Votre prix » et articles hors grille', (
      tester,
    ) async {
      await pump(tester, step(negotiation: true, priceLabel: '25,20 €'));

      expect(
        find.byKey(const Key('negotiation-proposal-field')),
        findsOneWidget,
      );
      expect(find.textContaining('Votre prix'), findsOneWidget);
      expect(find.byType(CustomItemsSection), findsOneWidget);
    });

    testWidgets('le champ est branché sur le contrôleur de l\'écran', (
      tester,
    ) async {
      proposal.text = '30.00';
      await pump(tester, step(negotiation: true));

      expect(find.text('30.00'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('negotiation-proposal-field')),
        '28.5',
      );
      expect(proposal.text, '28.5');
    });

    testWidgets('hors négociation : ni champ ni articles hors grille', (
      tester,
    ) async {
      await pump(tester, step());

      expect(find.byKey(const Key('negotiation-proposal-field')), findsNothing);
      expect(find.byType(CustomItemsSection), findsNothing);
    });
  });

  group('champs manquants', () {
    testWidgets('rien en orange sans champ à signaler', (tester) async {
      await pump(tester, step());

      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsNothing,
      );
    });

    testWidgets('poids manquant : message sous la carte', (tester) async {
      await pump(tester, step(highlighted: {CreateBidField.weight}));

      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsOneWidget,
      );
    });

    testWidgets('trajet mixte (kilo et articles) : le message cite aussi les '
        'articles', (tester) async {
      await pump(
        tester,
        step(
          announcement: _announcement(grid: _gridItems),
          highlighted: {CreateBidField.weight},
        ),
      );

      expect(find.text('Choisissez un poids ou un article'), findsOneWidget);
      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsNothing,
      );
    });

    testWidgets('trajet mixte en anglais', (tester) async {
      await pump(
        tester,
        step(
          announcement: _announcement(grid: _gridItems),
          highlighted: {CreateBidField.weight},
          locale: AppL10n.en,
        ),
      );

      expect(find.text('Choose a weight or an item'), findsOneWidget);
    });

    testWidgets('ni tarif au kilo ni grille, en proposition de prix : '
        'l\'article hors grille est réclamé', (tester) async {
      await pump(
        tester,
        step(
          announcement: _announcement(pricePerKg: null),
          negotiation: true,
          highlighted: {CreateBidField.gridItems},
        ),
      );

      expect(find.text('Choisissez au moins un article'), findsOneWidget);
    });

    testWidgets('article manquant (grille seule)', (tester) async {
      await pump(
        tester,
        step(
          announcement: _announcement(pricePerKg: null, grid: _gridItems),
          highlighted: {CreateBidField.gridItems},
        ),
      );

      expect(find.text('Choisissez au moins un article'), findsOneWidget);
    });

    testWidgets('prix proposé manquant', (tester) async {
      await pump(
        tester,
        step(negotiation: true, highlighted: {CreateBidField.proposalPrice}),
      );

      expect(find.text('Indiquez le prix que vous proposez'), findsOneWidget);
    });

    testWidgets('le cadre disparaît dès que le champ est rempli', (
      tester,
    ) async {
      await pump(tester, step(highlighted: {CreateBidField.weight}));
      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsOneWidget,
      );

      await pump(tester, step());

      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsNothing,
      );
    });

    testWidgets('plusieurs champs manquants : une seule vibration', (
      tester,
    ) async {
      await pump(tester, step(negotiation: true));
      haptics.clear();

      await pump(
        tester,
        step(
          negotiation: true,
          highlighted: {CreateBidField.weight, CreateBidField.proposalPrice},
          attempt: 1,
        ),
      );

      expect(
        find.text('Choisissez le poids avec + ou un raccourci'),
        findsOneWidget,
      );
      expect(find.text('Indiquez le prix que vous proposez'), findsOneWidget);
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    });

    testWidgets('le poids manquant reçoit le focus et ouvre le clavier', (
      tester,
    ) async {
      await pump(tester, step());

      await pump(
        tester,
        step(highlighted: {CreateBidField.weight}, attempt: 1),
      );

      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('prix proposé seul manquant : reçoit le focus', (tester) async {
      await pump(tester, step(negotiation: true));

      await pump(
        tester,
        step(
          negotiation: true,
          highlighted: {CreateBidField.proposalPrice},
          attempt: 1,
        ),
      );

      final editable = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('negotiation-proposal-field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.focusNode.hasFocus, isTrue);
    });
  });

  group('360 dp', () {
    setUpAll(loadAppFonts);

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('aucun débordement, ${locale.languageCode}', (tester) async {
        weight.value = 23.5;
        await pump(
          tester,
          step(
            locale: locale,
            announcement: _announcement(availableKg: 40, grid: _gridItems),
            priceLabel: '1 234,56 €',
            perKgLabel: '1 234,56 €',
            negotiation: true,
            highlighted: {CreateBidField.weight, CreateBidField.proposalPrice},
          ),
        );

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('mixte : grands prix, 5 raccourcis, libellé long, sans '
        'débordement', (tester) async {
      weight.value = 999.99;
      grid.value = {'long': 12};
      await pump(
        tester,
        step(
          announcement: _announcement(
            availableKg: 1000,
            capacityUnit: 'KG_FREE',
            grid: const [
              AnnouncementGridItemModel(
                id: 'long',
                label: 'Ordinateur portable professionnel avec sa sacoche',
                unitPriceNet: 1234567,
                unitPriceDisplay: 1234567,
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('weight-chip-32')), findsOneWidget);
    });

    testWidgets('le plus grand poids saisissable tient sur une ligne', (
      tester,
    ) async {
      weight.value = 999.99;
      await pump(
        tester,
        step(
          announcement: _announcement(
            availableKg: 1000,
            capacityUnit: 'KG_FREE',
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final box = tester.getRect(find.byKey(const Key('weight-field')));
      expect(box.right, lessThanOrEqualTo(360));
    });
  });

  group('trajet sans kilos restants : la demande reste possible', () {
    testWidgets('au kilo à 0 kg : message dédié, − / + et raccourcis gardés '
        'jusqu\'à la capacité totale', (tester) async {
      await pump(
        tester,
        step(announcement: _announcement(availableKg: 0, totalKg: 10)),
      );

      expect(
        find.text(
          "Plus de kilos libres pour l'instant : le voyageur pourra "
          'augmenter sa capacité.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Il reste'), findsNothing);
      expect(find.byKey(const Key('weight-increment')), findsOneWidget);
      expect(find.byKey(const Key('weight-decrement')), findsOneWidget);
      expect(find.byKey(const Key('weight-chip-5')), findsOneWidget);
      expect(find.byKey(const Key('weight-chip-20')), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('weight-increment')));
      await tester.pump();
      expect(weight.value, kWeightStep);
    });

    testWidgets('plus que les kilos restants, jamais plus que la capacité '
        'totale', (tester) async {
      await pump(
        tester,
        step(announcement: _announcement(availableKg: 2, totalKg: 10)),
      );
      weight.value = 9.5;
      await tester.pump();
      await tester.tap(find.byKey(const Key('weight-increment')));
      await tester.pump();
      expect(weight.value, 10);
      expect(
        tester
            .widget<RoundStepButton>(find.byKey(const Key('weight-increment')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('en anglais : message dédié', (tester) async {
      await pump(
        tester,
        step(
          announcement: _announcement(availableKg: 0, totalKg: 10),
          locale: AppL10n.en,
        ),
      );
      expect(
        find.text(
          'No free kilos left for now: the traveler can increase their '
          'capacity.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('kilo libre à 0 kg : pas de message, − / + gardés', (
      tester,
    ) async {
      await pump(
        tester,
        step(
          announcement: _announcement(availableKg: 0, capacityUnit: 'KG_FREE'),
        ),
      );
      expect(find.textContaining('Plus de kilos libres'), findsNothing);
      expect(find.byKey(const Key('weight-increment')), findsOneWidget);
    });

    testWidgets('mixte à 0 kg : la liste d\'articles reste disponible', (
      tester,
    ) async {
      await pump(
        tester,
        step(
          announcement: _announcement(
            availableKg: 0,
            totalKg: 10,
            grid: _gridItems,
          ),
        ),
      );

      expect(find.textContaining('Plus de kilos libres'), findsOneWidget);
      expect(find.text('Articles à prix fixe'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('grid-item-add-phone')));
      await tester.tap(find.byKey(const Key('grid-item-add-phone')));
      await tester.pump();
      expect(grid.value, {'phone': 1});
    });
  });
}
