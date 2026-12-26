import 'package:dony/core/currency/currency_conversion.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:equatable/equatable.dart';

/// Ce que coûteront les articles, dans la devise du trajet.
///
/// Jamais un total faux : un article sans prix, ou dans une devise que l'app
/// ne sait pas convertir, et le total n'existe pas. Le client donne alors
/// lui-même la valeur de sa commande, que le back exige.
sealed class ShoppingItemsTotal extends Equatable {
  const ShoppingItemsTotal();

  /// Total des articles de [items] en [currencyCode], devise du trajet.
  factory ShoppingItemsTotal.of(
    Iterable<ShoppingSelectionItem> items, {
    required String currencyCode,
  }) {
    final target = SupportedCurrency.fromCodeOrDefault(currencyCode);
    var missing = 0;
    // Somme par devise d'abord : une seule conversion, donc un seul arrondi.
    final cents = <String, int>{};
    for (final item in items) {
      final details = shoppingItemDetailsOf(item);
      final amount = details?.priceAmount;
      final currency = details?.priceCurrency;
      if (amount == null || currency == null) {
        missing++;
        continue;
      }
      cents.update(
        currency,
        (sum) => sum + (amount * 100).round() * details!.quantity,
        ifAbsent: () => (amount * 100).round() * details!.quantity,
      );
    }
    if (missing > 0 || cents.isEmpty) return ShoppingItemsUnpriced(missing);
    var total = 0.0;
    var converted = false;
    for (final MapEntry(key: code, value: sum) in cents.entries) {
      if (code == target.code) {
        total += sum / 100;
        continue;
      }
      final from = SupportedCurrency.fromCode(code);
      final amount = from == null
          ? null
          : convertWithServerRates(sum / 100, from: from, to: target);
      if (amount == null) return const ShoppingItemsUnpriced(0);
      total += amount;
      converted = true;
    }
    return ShoppingItemsPriced(
      roundHalfUp(total, target.minorUnit),
      approximate: converted,
    );
  }
}

/// Tous les articles ont un prix. [approximate] : au moins un prix a été
/// converti, le montant s'écrit précédé de « ≈ ».
final class ShoppingItemsPriced extends ShoppingItemsTotal {
  const ShoppingItemsPriced(this.amount, {this.approximate = false});

  final double amount;
  final bool approximate;

  @override
  List<Object?> get props => [amount, approximate];
}

/// Pas de total possible : [missing] articles sans prix, ou aucun taux pour
/// convertir (zéro).
final class ShoppingItemsUnpriced extends ShoppingItemsTotal {
  const ShoppingItemsUnpriced(this.missing);

  final int missing;

  @override
  List<Object?> get props => [missing];
}
