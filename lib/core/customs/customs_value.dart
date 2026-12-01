import 'package:dony/core/currency/active_rates.dart';
import 'package:dony/core/currency/currency_conversion.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/l10n/l10n.dart';

/// Seuil de valeur (en euros) au-delà duquel un colis peut être retenu par la
/// douane. Strictement supérieur : 500 € pile reste un colis ordinaire.
const double kCustomsValueThresholdEur = 500;

/// Équivalent en euros de [amount] exprimé en [currency].
///
/// Taux serveur d'abord (même calcul que le back), repli sur le catalogue
/// quand ils ne sont pas encore chargés, pour que le formulaire fonctionne
/// hors ligne.
double _toEur(double amount, SupportedCurrency currency) =>
    convertWithServerRates(amount, from: currency, to: SupportedCurrency.eur) ??
    convertCurrencyAmount(
      amount,
      from: currency,
      fromUnitsPerEur: ActiveRates.unitsPerEurFor(currency),
      to: SupportedCurrency.eur,
      toUnitsPerEur: 1,
    );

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
