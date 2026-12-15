import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/shopping/domain/shopping_price_display.dart';
import 'package:dony/features/shopping/presentation/shopping_item_row.dart';
import 'package:dony/l10n/l10n.dart';

/// Prix d'un article pour le lecteur : « ≈ 26 205 F CFA (39,95 €) » quand
/// la conversion est sûre ([shoppingConvertedPrice]), sinon le prix du
/// marchand seul, sans « ≈ ». Affichage seulement : la demande garde le
/// prix et la devise du marchand.
String shoppingPriceLabel(
  AppLocalizations l,
  double amount,
  String currency, {
  required SupportedCurrency? reader,
}) {
  final original = ShoppingItemRow.formatPrice(amount, currency);
  final converted = shoppingConvertedPrice(amount, currency, reader: reader);
  if (converted == null) return original;
  return l.shoppingPriceApprox(
    formatPriceIn(converted.amount, converted.currency.code),
    original,
  );
}

/// Quantité et précisions d'un article : « Quantité 2 · M, bleu »,
/// « Quantité 2 » ou « M, bleu » ; nul pour 1 sans précisions.
String? shoppingItemExtrasLabel(
  AppLocalizations l, {
  required int quantity,
  String? options,
}) {
  final text = options?.trim() ?? '';
  final many = quantity > 1;
  if (!many) return text.isEmpty ? null : text;
  return text.isEmpty
      ? l.shoppingItemQuantity(quantity)
      : l.shoppingItemExtras(quantity, text);
}
