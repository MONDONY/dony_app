import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';

/// Articles choisis sur le profil d'un GP Pro, rapportés à la grille d'un de
/// ses trajets. La grille d'un trajet est une copie de celle du profil, figée
/// à la publication : un article retiré ou renommé depuis n'y est plus.
class GridPrefill {
  const GridPrefill._(this.quantities, this.missing);

  /// [chosen] : libellé → quantité, tels que choisis sur le profil.
  factory GridPrefill.of(AnnouncementModel trip, Map<String, int> chosen) {
    final byLabel = <String, AnnouncementGridItemModel>{
      if (trip.pricingMode == 'MIXED')
        for (final item in trip.priceGridItems)
          normalizeGridLabel(item.label): item,
    };
    final quantities = <String, int>{};
    final missing = <String>[];
    chosen.forEach((label, qty) {
      if (qty <= 0) return;
      final item = byLabel[normalizeGridLabel(label)];
      if (item == null) {
        missing.add(label);
      } else {
        quantities[item.id] = (quantities[item.id] ?? 0) + qty;
      }
    });
    return GridPrefill._(quantities, missing);
  }

  /// Identifiant d'article de la grille du trajet → quantité.
  final Map<String, int> quantities;

  /// Libellés choisis que ce trajet ne propose pas.
  final List<String> missing;

  bool get allAccepted => missing.isEmpty;
}
