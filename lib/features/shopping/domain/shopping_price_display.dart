/// Prix d'un article de la sélection vu dans la devise du lecteur (C7, lot
/// 2c) : affichage seulement, le corps de la demande garde toujours le prix
/// et la devise du marchand.
library;

import 'package:dony/core/currency/active_currency.dart';
import 'package:dony/core/currency/country_catalog.dart';
import 'package:dony/core/currency/currency_conversion.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:flutter/foundation.dart';

/// Remplace [shoppingReaderCurrency] en test.
@visibleForTesting
SupportedCurrency? Function()? debugShoppingReaderCurrency;

/// Devise du lecteur : la préférence d'affichage (`kDisplayCurrencyCode`)
/// si elle désigne une devise du catalogue, sinon (`AUTO`, absente,
/// inconnue) la devise du pays de résidence (`kCountryCode`, celui de
/// l'onboarding : un compte de Côte d'Ivoire voit des F CFA même si son
/// portefeuille reste en euros), sinon la devise active (celle du
/// portefeuille, confirmée par le back), sinon aucune.
SupportedCurrency? shoppingReaderCurrency({HiveService? hive}) {
  final override = debugShoppingReaderCurrency;
  if (override != null) return override();
  final service =
      hive ?? (getIt.isRegistered<HiveService>() ? getIt<HiveService>() : null);
  if (service == null) return null;
  Object? display;
  try {
    display = service.userPrefs.get(HiveService.kDisplayCurrencyCode);
  } catch (_) {
    display = null;
  }
  final chosen = SupportedCurrency.fromCode(display is String ? display : null);
  if (chosen != null) return chosen;
  try {
    final country = service.userPrefs.get(HiveService.kCountryCode);
    final residence = CountryCatalog.byCode(country is String ? country : null);
    if (residence != null) return residence.currency;
  } catch (_) {
    // Pays illisible : on retombe sur la devise active.
  }
  try {
    return ActiveCurrency.fromHive(service);
  } catch (_) {
    return null;
  }
}

/// [amount] en [currency] converti dans la devise du lecteur, avec les
/// seuls taux serveur (`convertWithServerRates`, même calcul que le back).
///
/// Nul (pas de conversion, prix d'origine seul) quand le lecteur est
/// inconnu, que la devise d'origine est hors du catalogue (`SEK`), qu'elle
/// est celle du lecteur, ou qu'un des deux taux serveur manque. Jamais de
/// taux figé du catalogue.
({double amount, SupportedCurrency currency})? shoppingConvertedPrice(
  double amount,
  String currency, {
  required SupportedCurrency? reader,
}) {
  if (reader == null) return null;
  final from = SupportedCurrency.fromCode(currency);
  if (from == null || from == reader) return null;
  final converted = convertWithServerRates(amount, from: from, to: reader);
  if (converted == null) return null;
  return (amount: converted, currency: reader);
}

/// Prix dans sa devise ; une devise hors du catalogue de l'app garde son
/// code (jamais affichée en euros par erreur).
String shoppingFormatPrice(double amount, String currency) =>
    SupportedCurrency.fromCode(currency) != null
    ? formatPriceIn(amount, currency)
    : '${formatKgPrice(amount)} $currency';
