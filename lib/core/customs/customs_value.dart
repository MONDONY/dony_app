import 'dart:math' as math;

import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/currency_conversion.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/l10n/l10n.dart';

/// Seuil de valeur (en euros) au-delà duquel un colis peut être retenu par la
/// douane. Strictement supérieur : 500 € pile reste un colis ordinaire.
const double kCustomsValueThresholdEur = 500;

/// Valeur estimée la plus haute acceptée par le back (`parcelValue`
/// 0,01 à 100 000 000, dans la devise de l'annonce ou de la demande).
const double kParcelValueMax = 100000000;

/// Équivalent en euros de [amount] exprimé en [currency], arrondi à 4
/// décimales (HALF_UP) comme le back (`ExchangeRateService.toEurPivot`) : le
/// seuil strict doit s'évaluer pareil des deux côtés (327 979 F CFA = 500,0008 €
/// est une grande valeur, un arrondi au centime dirait 500,00 €).
///
/// Taux serveur d'abord, repli sur le catalogue quand ils ne sont pas encore
/// chargés, pour que le formulaire fonctionne hors ligne. L'euro est pris tel
/// quel (taux 1).
double _toEur(double amount, SupportedCurrency currency) {
  final rate =
      ActiveRates.serverUnitsPerEurFor(currency) ??
      ActiveRates.unitsPerEurFor(currency);
  return roundHalfUp(amount / rate, 4);
}

/// Vrai quand la valeur déclarée dépasse **strictement** 500 € une fois
/// convertie.
bool isHighValueParcel(double amount, SupportedCurrency currency) =>
    _toEur(amount, currency) > kCustomsValueThresholdEur;

/// Seuil douanier affiché dans la devise de l'utilisateur.
///
/// En euros : « 500 € ». Sinon : « 328 000 F CFA (environ 500 €) », le seuil
/// converti étant arrondi au millier pour les devises sans sous-unité
/// (XOF, XAF) et à la dizaine pour les autres. Le mot de liaison suit la langue
/// ([l10n], sinon la langue courante).
String customsThresholdLabel(
  SupportedCurrency currency, {
  AppLocalizations? l10n,
}) {
  final eur = formatPriceIn(kCustomsValueThresholdEur, 'EUR');
  if (currency == SupportedCurrency.eur) return eur;
  final converted =
      convertWithServerRates(
        kCustomsValueThresholdEur,
        from: SupportedCurrency.eur,
        to: currency,
      ) ??
      convertCurrencyAmount(
        kCustomsValueThresholdEur,
        from: SupportedCurrency.eur,
        fromUnitsPerEur: 1,
        to: currency,
        toUnitsPerEur: ActiveRates.unitsPerEurFor(currency),
      );
  final step = currency.minorUnit == 0 ? 1000 : 10;
  final rounded = (converted / step).round() * step.toDouble();
  final approx = (l10n ?? AppL10n.current).customsThresholdApprox(eur);
  return '${formatPriceIn(rounded, currency.code)} $approx';
}

/// Lit la valeur estimée saisie : espaces (y compris insécables) et virgule
/// décimale acceptés. `null` si vide, nulle, négative, illisible ou non finie
/// (`double.tryParse` lit « NaN », « Infinity » et « 1e400 »).
double? parseParcelValue(String raw) {
  final value = parsePriceInput(raw.replaceAll(RegExp(r'[\s  ]+'), ''));
  return value != null && value.isFinite ? value : null;
}

/// Valeur saisie pour un colis en [currency] : lue par [parseParcelValue],
/// sans jamais deviner un séparateur ambigu.
///
/// Une décimale de trop est refusée (`null`) plutôt que lue : en F CFA (pas de
/// sous-unité), « 350.000 » n'est jamais 350 ; en euros, « 1,200 » n'est
/// jamais 1,20 €. Le montant lu est arrondi à l'unité mineure de la devise.
/// `null` aussi si vide, nul, négatif ou illisible.
double? readParcelValue(String raw, SupportedCurrency currency) {
  final compact = raw.replaceAll(RegExp(r'[\s\u00A0\u202F]+'), '');
  final separator = compact.lastIndexOf(RegExp('[.,]'));
  if (separator >= 0 &&
      (currency.minorUnit == 0 ||
          compact.length - separator - 1 > currency.minorUnit)) {
    return null;
  }
  final value = parseParcelValue(compact);
  if (value == null) return null;
  final factor = math.pow(10, currency.minorUnit);
  final rounded = (value * factor).roundToDouble() / factor;
  return rounded > 0 ? rounded : null;
}
