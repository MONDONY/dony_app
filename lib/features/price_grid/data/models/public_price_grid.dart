import 'package:equatable/equatable.dart';

/// Prix par article d'un GP Pro, tels qu'un expéditeur les lit sur son profil
/// (`GET /travelers/{id}/price-grid`). Jamais le net du voyageur : seulement
/// le prix affiché, dans la devise active du voyageur.
class PublicPriceGrid extends Equatable {
  const PublicPriceGrid({
    required this.currency,
    required this.priceBeforeServiceFee,
    required this.items,
  });

  factory PublicPriceGrid.fromJson(Map<String, dynamic> json) =>
      PublicPriceGrid(
        currency: json['currency'] as String? ?? 'EUR',
        priceBeforeServiceFee: json['priceBeforeServiceFee'] as bool? ?? false,
        items: [
          for (final e in (json['items'] as List<dynamic>? ?? const []))
            PublicPriceGridItem.fromJson(e as Map<String, dynamic>),
        ],
      );

  final String currency;

  /// Vrai quand le prix s'entend hors frais de service (grille de commission
  /// en vigueur) : l'affichage le précise.
  final bool priceBeforeServiceFee;
  final List<PublicPriceGridItem> items;

  /// Article de ce libellé, comparé sans casse ni espaces autour.
  PublicPriceGridItem? find(String label) {
    final key = normalizeGridLabel(label);
    for (final item in items) {
      if (normalizeGridLabel(item.label) == key) return item;
    }
    return null;
  }

  @override
  List<Object?> get props => [currency, priceBeforeServiceFee, items];
}

class PublicPriceGridItem extends Equatable {
  const PublicPriceGridItem({
    required this.label,
    required this.unitPriceDisplay,
  });

  factory PublicPriceGridItem.fromJson(Map<String, dynamic> json) =>
      PublicPriceGridItem(
        label: json['label'] as String? ?? '',
        unitPriceDisplay: (json['unitPriceDisplay'] as num?)?.toDouble() ?? 0,
      );

  final String label;
  final double unitPriceDisplay;

  @override
  List<Object?> get props => [label, unitPriceDisplay];
}

/// Clé de comparaison d'un libellé d'article : la grille d'un trajet est une
/// copie de celle du profil, mêmes libellés, mais saisis à la main.
String normalizeGridLabel(String label) => label.trim().toLowerCase();
