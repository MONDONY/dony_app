import 'dart:ui';

import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/features/price_grid/data/price_label.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/features/price_grid/presentation/vitrine/vitrine_tiles.dart';
import 'package:dony/l10n/generated/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

PriceGridItemModel item(String id, String label, int position) =>
    PriceGridItemModel(
      id: id,
      label: label,
      unitPriceNet: 10,
      unitPriceDisplay: 10,
      position: position,
    );

void main() {
  final locales = vitrineMatchLocales();
  final fr = lookupAppLocalizations(const Locale('fr'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('normalizePriceLabel : casse, accents, espaces', () {
    expect(
      normalizePriceLabel('Valise 23kg'),
      normalizePriceLabel('valise 23 KG'),
    );
    expect(
      normalizePriceLabel('Télévision'),
      'television',
    ); // i18n-ignore: test
  });

  test('grille vide : 7 cartes d\'objet, pas prises, dans l\'ordre', () {
    final t = buildVitrineTiles(
      items: [],
      suggestions: [],
      current: fr,
      matchLocales: locales,
    );
    expect(t.map((e) => e.kind), PriceItemKind.values);
    expect(t.every((e) => !e.taken), isTrue);
    expect(t.first.label, 'Valise 23 kg');
  });

  test('libellé anglais enregistré rattaché à son objet, libellé gardé', () {
    final t = buildVitrineTiles(
      items: [item('a', '23 kg suitcase', 1)],
      suggestions: [],
      current: fr,
      matchLocales: locales,
    );
    expect(t.first.item?.id, 'a');
    expect(t.first.label, '23 kg suitcase');
  });

  test('deux articles pour le même objet : le premier prend la carte', () {
    final t = buildVitrineTiles(
      items: [item('b', 'valise 23kg', 2), item('a', 'Valise 23 kg', 1)],
      suggestions: [],
      current: fr,
      matchLocales: locales,
    );
    expect(t.first.item?.id, 'a');
    expect(t.where((e) => e.kind == null).single.item?.id, 'b');
  });

  test(
    'ancien nom de catégorie enregistré : hors vitrine, jamais rattaché',
    () {
      final t = buildVitrineTiles(
        items: [item('c', 'Téléphone & électronique', 1)], // i18n-ignore: test
        suggestions: [],
        current: fr,
        matchLocales: locales,
      );
      expect(t.firstWhere((e) => e.kind == PriceItemKind.phone).taken, isFalse);
      expect(
        t.where((e) => e.kind == null).single.label,
        'Téléphone & électronique', // i18n-ignore: test
      );
    },
  );

  test('prix de route : objet, inconnu, catégorie ignorée', () {
    final t = buildVitrineTiles(
      items: [],
      current: fr,
      matchLocales: locales,
      suggestions: const [
        PriceGridSuggestion(label: 'Carton moyen', unitPriceNet: 45),
        PriceGridSuggestion(label: 'Sac de riz 25 kg', unitPriceNet: 40),
        PriceGridSuggestion(label: 'Autre', unitPriceNet: 10),
        PriceGridSuggestion(
          label: 'Téléphone & électronique', // i18n-ignore: test
          unitPriceNet: 12,
        ),
      ],
    );
    expect(
      t.firstWhere((e) => e.kind == PriceItemKind.mediumBox).routePrice,
      45,
    );
    expect(t.where((e) => e.kind == null).map((e) => e.label), [
      'Sac de riz 25 kg',
    ]);
  });

  test(
    'prix de route : article enregistré hors vitrine, doublons de route',
    () {
      final t = buildVitrineTiles(
        items: [item('r', 'Sac de riz 25 kg', 1)],
        current: fr,
        matchLocales: locales,
        suggestions: const [
          PriceGridSuggestion(label: 'sac de riz 25kg', unitPriceNet: 40),
          PriceGridSuggestion(label: 'Pirogue', unitPriceNet: 5),
          PriceGridSuggestion(label: 'PIROGUE', unitPriceNet: 6),
          PriceGridSuggestion(label: 'Cosmetics & perfume', unitPriceNet: 6),
        ],
      );
      final off = t.where((e) => e.kind == null).toList();
      expect(off.map((e) => e.label), ['Sac de riz 25 kg', 'Pirogue']);
      expect(off.first.item?.id, 'r');
      expect(off.first.routePrice, 40);
      expect(off.last.item, isNull);
      expect(off.last.routePrice, 5);
    },
  );

  test('prix de route du même objet en deux langues : une seule carte', () {
    final t = buildVitrineTiles(
      items: [],
      current: fr,
      matchLocales: locales,
      suggestions: const [
        PriceGridSuggestion(label: 'Medium box', unitPriceNet: 44),
        PriceGridSuggestion(label: 'Carton moyen', unitPriceNet: 45),
      ],
    );
    expect(t, hasLength(PriceItemKind.values.length));
    expect(
      t.firstWhere((e) => e.kind == PriceItemKind.mediumBox).routePrice,
      isNotNull,
    );
  });

  test('findTileForLabel trouve l\'objet par son libellé anglais', () {
    final t = buildVitrineTiles(
      items: [],
      suggestions: [],
      current: fr,
      matchLocales: locales,
    );
    expect(
      findTileForLabel(t, '23 KG suitcase', locales)?.kind,
      PriceItemKind.suitcase23,
    );
    expect(findTileForLabel(t, 'Pirogue', locales), isNull);
  });

  test('priceIdeas : 10 idées, la première est Sac de riz 25 kg', () {
    expect(priceIdeas(fr), hasLength(10));
    expect(priceIdeas(fr).first, 'Sac de riz 25 kg');
    expect(priceIdeas(en).first, '25 kg rice bag');
  });

  test('catalogue : libellés, aides, unités et visuels pour chaque objet', () {
    for (final kind in PriceItemKind.values) {
      for (final l in [fr, en]) {
        expect(kind.label(l), isNotEmpty);
        expect(kind.hint(l), isNotEmpty);
        expect(kind.unit(l), isNotEmpty);
      }
      expect(kind.asset, startsWith('assets/price_items/'));
      expect(kind.asset, endsWith('.svg'));
    }
    expect(PriceItemKind.mediumBox.asset, 'assets/price_items/medium_box.svg');
    expect(kParcelAsset, 'assets/price_items/parcel.svg');
    expect(PriceItemKind.tv.unit(en), 'per TV');
  });
}
