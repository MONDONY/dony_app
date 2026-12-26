import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/l10n/l10n.dart';

/// Poids de l'exemple de gain : deux ou trois vêtements.
const double kShoppingOptionExampleKg = 1.5;

/// « Exemple : 1,5 kg = 16,07 € pour vous », au prix net du voyageur ; nul sans
/// prix au kilo.
String? shoppingOptionExampleText(
  AppLocalizations l,
  double? netPricePerKg,
  SupportedCurrency currency,
) {
  if (netPricePerKg == null || netPricePerKg <= 0) return null;
  return l.shoppingOptionExample(
    formatWeightKg(l, kShoppingOptionExampleKg),
    CurrencyFormatter.formatOrPlain(
      netPricePerKg * kShoppingOptionExampleKg,
      currency,
    ),
  );
}

/// « Chez moi, 5 kg maximum », ou l'adresse seule sans maximum. Porte le nom
/// donné à l'adresse : à montrer sous `DonyReplayMask`.
String shoppingOptionSummaryText(
  AppLocalizations l,
  TripShoppingOption option,
) {
  final address = option.address;
  final label = address?.label?.trim() ?? '';
  final place = label.isNotEmpty ? label : (address?.street ?? '');
  final maxKg = option.maxKg;
  return maxKg == null
      ? place
      : l.shoppingOptionSummary(place, formatWeightKg(l, maxKg));
}
