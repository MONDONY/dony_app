/// Devise du prix d'un article de la sélection.
library;

/// Codes ISO 4217 des devises en circulation qu'un prix d'article peut
/// porter. Seul endroit de la règle : lecture d'une fiche produit
/// (`parseShoppingProductEnvelope`), prix saisi dans la feuille de
/// précisions (`ShoppingSelectionCubit.updateDetails`) et corps de la demande
/// (`shoppingItemDetailsOf`).
///
/// Le back refuse toute devise absente de
/// `java.util.Currency.getAvailableCurrencies()` par un 422
/// `shopping-invalid-item` qui fait tomber la demande entière : cette liste
/// en est un sous-ensemble prudent. Ni fonds ni unités de compte (`XDR`,
/// `CLF`…), ni métaux (`XAU`…), ni codes de test (`XTS`, `XXX`), ni codes
/// retirés (`HRK`, `CUC`, `SLL`, `ZWL`) ou trop récents pour être sûrs côté
/// Java (`VED`, `ZWG`, `XCG`). Un code hors liste (`RMB` pour `CNY`, `NTD`
/// pour `TWD`, `GBX` pour les pence, une valeur forgée par la page) laisse
/// l'article sans prix, jamais refusé.
const Set<String> kShoppingIsoCurrencies = {
  'AED', 'AFN', 'ALL', 'AMD', 'ANG', 'AOA', 'ARS', 'AUD', 'AWG', 'AZN', //
  'BAM', 'BBD', 'BDT', 'BGN', 'BHD', 'BIF', 'BMD', 'BND', 'BOB', 'BRL', //
  'BSD', 'BTN', 'BWP', 'BYN', 'BZD', 'CAD', 'CDF', 'CHF', 'CLP', 'CNY', //
  'COP', 'CRC', 'CUP', 'CVE', 'CZK', 'DJF', 'DKK', 'DOP', 'DZD', 'EGP', //
  'ERN', 'ETB', 'EUR', 'FJD', 'FKP', 'GBP', 'GEL', 'GHS', 'GIP', 'GMD', //
  'GNF', 'GTQ', 'GYD', 'HKD', 'HNL', 'HTG', 'HUF', 'IDR', 'ILS', 'INR', //
  'IQD', 'IRR', 'ISK', 'JMD', 'JOD', 'JPY', 'KES', 'KGS', 'KHR', 'KMF', //
  'KPW', 'KRW', 'KWD', 'KYD', 'KZT', 'LAK', 'LBP', 'LKR', 'LRD', 'LSL', //
  'LYD', 'MAD', 'MDL', 'MGA', 'MKD', 'MMK', 'MNT', 'MOP', 'MRU', 'MUR', //
  'MVR', 'MWK', 'MXN', 'MYR', 'MZN', 'NAD', 'NGN', 'NIO', 'NOK', 'NPR', //
  'NZD', 'OMR', 'PAB', 'PEN', 'PGK', 'PHP', 'PKR', 'PLN', 'PYG', 'QAR', //
  'RON', 'RSD', 'RUB', 'RWF', 'SAR', 'SBD', 'SCR', 'SDG', 'SEK', 'SGD', //
  'SHP', 'SLE', 'SOS', 'SRD', 'SSP', 'STN', 'SVC', 'SYP', 'SZL', 'THB', //
  'TJS', 'TMT', 'TND', 'TOP', 'TRY', 'TTD', 'TWD', 'TZS', 'UAH', 'UGX', //
  'USD', 'UYU', 'UZS', 'VES', 'VND', 'VUV', 'WST', 'XAF', 'XCD', 'XOF', //
  'XPF', 'YER', 'ZAR', 'ZMW',
};

/// Code de [value] en majuscules, espaces de bord retirés (« eur » donne
/// `EUR`), s'il est dans [kShoppingIsoCurrencies] ; nul sinon, ou si
/// [value] n'est pas une chaîne.
String? shoppingIsoCurrency(Object? value) {
  if (value is! String) return null;
  final code = value.trim().toUpperCase();
  return kShoppingIsoCurrencies.contains(code) ? code : null;
}
