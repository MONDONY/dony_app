/// Montants écrits avec des séparateurs : prix lu sur une fiche produit
/// (`shopping_product_snapshot.dart`) et prix saisi à la main (feuille de
/// précisions d'un article, montant de la feuille de commande).
library;

/// Chiffres, points et virgules seulement, en commençant par un chiffre.
final RegExp _separatedBody = RegExp(r'^\d[\d.,]*$');

final RegExp _separator = RegExp('[.,]');

final RegExp _adjacentSeparators = RegExp('[.,]{2}');

/// Espaces, insécables compris (U+00A0, U+202F d'un prix copié).
final RegExp _spaces = RegExp(r'\s');

/// Nombre [body] écrit avec des séparateurs, règle des fiches produit : le
/// dernier séparateur (point ou virgule) est décimal s'il est suivi d'un ou
/// deux chiffres, de milliers sinon ; les autres séparent les milliers.
/// « 1.299,00 » et « 1,299.00 » valent 1299, « 39.95 » 39,95, « 1.299 »
/// 1299. Nul si [body] porte autre chose que des chiffres et des
/// séparateurs, ou ne commence pas par un chiffre.
double? shoppingSeparatedAmount(String body) {
  if (!_separatedBody.hasMatch(body)) return null;
  final last = body.lastIndexOf(_separator);
  if (last < 0) return double.tryParse(body);
  final decimals = body.length - last - 1;
  if (decimals == 1 || decimals == 2) {
    final integer = body.substring(0, last).replaceAll(_separator, '');
    return double.tryParse('$integer.${body.substring(last + 1)}');
  }
  return double.tryParse(body.replaceAll(_separator, ''));
}

/// Montant tapé ou collé dans un champ de prix, espaces retirés.
///
/// Un seul séparateur est toujours décimal : c'est la touche du clavier
/// (« 29,99 », « 39.955 » ; « 1.299 » vaut donc 1,299, comme « 39.955 »
/// vaut 39,955). Deux séparateurs ou plus suivent la règle des fiches
/// produit ([shoppingSeparatedAmount]) : « 1.299,00 » et « 1,299.00 »
/// valent 1299, comme « 1 299,00 ». Nul si la saisie est illisible, ou
/// porte deux séparateurs collés (« 1,, »).
double? parseShoppingTypedAmount(String raw) {
  final body = raw.replaceAll(_spaces, '');
  if (!_separatedBody.hasMatch(body) || _adjacentSeparators.hasMatch(body)) {
    return null;
  }
  if (_separator.allMatches(body).length == 1) {
    return double.tryParse(body.replaceAll(',', '.'));
  }
  return shoppingSeparatedAmount(body);
}

/// Pourquoi un prix saisi est refusé : chacune a son message.
enum ShoppingPriceInputIssue {
  /// Illisible, nul ou arrondi à 0 : « Indiquez un montant supérieur à 0. »
  notPositive,

  /// Au-delà du plafond : « Indiquez un montant de 100 000 au plus. »
  tooHigh,
}

/// Lecture d'un prix saisi : [amount] arrondi au centime quand il est
/// recevable, sinon la raison du refus ([issue]). Tous deux nuls pour un
/// champ vide (le prix est facultatif).
typedef ShoppingPriceInput = ({double? amount, ShoppingPriceInputIssue? issue});

/// Lit le prix saisi [raw] ([parseShoppingTypedAmount]), l'arrondit au
/// centime (le montant envoyé) puis le borne : strictement positif, et
/// [max] au plus quand il est donné.
ShoppingPriceInput readShoppingPriceInput(String raw, {num? max}) {
  if (raw.trim().isEmpty) return (amount: null, issue: null);
  final value = parseShoppingTypedAmount(raw);
  if (value == null || !value.isFinite) {
    return (amount: null, issue: ShoppingPriceInputIssue.notPositive);
  }
  final amount = (value * 100).roundToDouble() / 100;
  if (amount <= 0) {
    return (amount: null, issue: ShoppingPriceInputIssue.notPositive);
  }
  if (max != null && amount > max) {
    return (amount: null, issue: ShoppingPriceInputIssue.tooHigh);
  }
  return (amount: amount, issue: null);
}
