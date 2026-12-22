import 'dart:ui' show Locale;

import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/features/price_grid/data/price_label.dart';
import 'package:dony/features/price_grid/presentation/vitrine/price_item_catalog.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:equatable/equatable.dart';

/// Une carte de la vitrine : un des sept objets (`kind`) ou un article hors
/// vitrine (`kind == null`), avec l'article enregistré et le prix habituel de
/// la route s'ils existent.
class VitrineTile extends Equatable {
  const VitrineTile({
    required this.kind,
    required this.label,
    this.item,
    this.routePrice,
  });

  final PriceItemKind? kind;

  /// Libellé de l'article enregistré s'il existe, sinon le nom de l'objet
  /// ou le libellé du prix de route.
  final String label;
  final PriceGridItemModel? item;
  final double? routePrice;

  bool get taken => item != null;

  @override
  List<Object?> get props => [kind, label, item, routePrice];
}

/// Langues dans lesquelles un libellé enregistré peut être rattaché à un objet.
List<AppLocalizations> vitrineMatchLocales() => [
  lookupAppLocalizations(const Locale('fr')),
  lookupAppLocalizations(const Locale('en')),
];

/// Objet de la vitrine dont [label] est le nom, en français ou en anglais.
/// `null` pour un article libre : il s'affiche avec le colis générique.
PriceItemKind? priceItemKindForLabel(String label) {
  final key = normalizePriceLabel(label);
  if (key.isEmpty) return null;
  final locales = vitrineMatchLocales();
  for (final kind in PriceItemKind.values) {
    if (locales.any((l) => normalizePriceLabel(kind.label(l)) == key)) {
      return kind;
    }
  }
  return null;
}

/// Construit les cartes : les sept objets dans l'ordre, puis les articles
/// enregistrés non rattachés (ordre de la grille), puis les prix de route sans
/// correspondance.
List<VitrineTile> buildVitrineTiles({
  required List<PriceGridItemModel> items,
  required List<PriceGridSuggestion> suggestions,
  required AppLocalizations current,
  required List<AppLocalizations> matchLocales,
}) {
  final sorted = [...items]..sort((a, b) => a.position.compareTo(b.position));

  // Prix de route par libellé normalisé : le premier de chaque libellé seul.
  final routePrices = <String, double>{};
  final routeLabels = <String, String>{};
  for (final s in suggestions) {
    final key = normalizePriceLabel(s.label);
    if (key.isEmpty || routePrices.containsKey(key)) continue;
    routePrices[key] = s.unitPriceNet;
    routeLabels[key] = s.label;
  }

  final categoryKeys = <String>{};
  for (final category in fallbackCatalog) {
    categoryKeys.add(normalizePriceLabel(category.label));
    for (final l in matchLocales) {
      categoryKeys.add(
        normalizePriceLabel(contentCategoryDisplayName(l, category.label)),
      );
    }
  }

  final usedItems = <String>{};
  final usedRoutes = <String>{};
  final tiles = <VitrineTile>[];

  for (final kind in PriceItemKind.values) {
    final keys = {
      normalizePriceLabel(kind.label(current)),
      for (final l in matchLocales) normalizePriceLabel(kind.label(l)),
    };
    PriceGridItemModel? match;
    for (final item in sorted) {
      if (usedItems.contains(item.id)) continue;
      if (keys.contains(normalizePriceLabel(item.label))) {
        match = item;
        break;
      }
    }
    double? routePrice;
    for (final key in keys) {
      final price = routePrices[key];
      if (price != null) {
        routePrice ??= price;
        usedRoutes.add(key);
      }
    }
    if (match != null) usedItems.add(match.id);
    tiles.add(
      VitrineTile(
        kind: kind,
        label: match?.label ?? kind.label(current),
        item: match,
        routePrice: routePrice,
      ),
    );
  }

  for (final item in sorted) {
    if (usedItems.contains(item.id)) continue;
    final key = normalizePriceLabel(item.label);
    final price = routePrices[key];
    if (price != null) usedRoutes.add(key);
    tiles.add(
      VitrineTile(kind: null, label: item.label, item: item, routePrice: price),
    );
  }

  for (final entry in routePrices.entries) {
    if (usedRoutes.contains(entry.key)) continue;
    if (categoryKeys.contains(entry.key)) continue;
    tiles.add(
      VitrineTile(
        kind: null,
        label: routeLabels[entry.key]!,
        routePrice: entry.value,
      ),
    );
  }

  return tiles;
}

/// Carte dont le libellé (normalisé) est celui d'un objet de la vitrine ou
/// d'un article de la liste, dans l'une des langues de [matchLocales].
VitrineTile? findTileForLabel(
  List<VitrineTile> tiles,
  String label,
  List<AppLocalizations> matchLocales,
) {
  final key = normalizePriceLabel(label);
  if (key.isEmpty) return null;
  for (final tile in tiles) {
    final kind = tile.kind;
    if (kind != null &&
        matchLocales.any((l) => normalizePriceLabel(kind.label(l)) == key)) {
      return tile;
    }
    if (normalizePriceLabel(tile.label) == key) return tile;
  }
  return null;
}
