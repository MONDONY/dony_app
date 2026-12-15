import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show isValidShoppingItemUrl;
import 'package:dony/features/shopping/domain/shopping_analytics.dart'
    show shoppingVitrineAnalyticsCode;
import 'package:dony/features/shopping/domain/shopping_currency.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart'
    show shoppingProductCleanText;
import 'package:dony/features/shopping/domain/shopping_selection.dart';

/// Longueur maximale du nom d'un article (règle du back).
const int kShoppingItemNameMaxLength = 200;

/// Prix maximal d'un article (règle du back), dans sa devise.
const double kShoppingItemPriceMax = 100000;

final RegExp _spaces = RegExp(r'\s+');

/// Article de la sélection mis au format du back (`shopping.items[]`,
/// yadony-back #846), avec la clé de son image téléversée ([imageKey]).
/// Nul quand l'article ne peut pas partir : il ferait refuser la demande
/// entière (422 `shopping-invalid-item` ou `shopping-invalid-item-url`).
///
/// - nom : espaces regroupés, 1 à 200 caractères (coupé au-delà), vide :
///   nul ;
/// - prix arrondi au centime (le back refuse plus de deux décimales), dans
///   ]0 ; 100 000], avec une devise ISO 4217 en circulation
///   ([shoppingIsoCurrency]) : sinon ni prix ni devise (le back refuserait
///   toute la demande pour `RMB` ou `NTD`) ;
/// - lien `https` sans fragment (retiré ici), sans identifiants, 500
///   caractères au plus : sinon nul ;
/// - quantité bornée à [1 ; 99], précisions nettoyées comme un nom et
///   coupées à 120 caractères (vides : absentes) ;
/// - l'adresse de l'image chez le marchand ne part jamais ;
/// - code de la boutique de la vitrine (lot 3), nul pour un autre site.
ShoppingItemDetails? shoppingItemDetailsOf(
  ShoppingSelectionItem item, {
  String? imageKey,
}) {
  final name = _name(item.name);
  if (name == null) return null;
  final url = item.productUrl.removeFragment().toString();
  if (!isValidShoppingItemUrl(url)) return null;
  final price = _price(item.priceAmount, item.priceCurrency);
  final key = imageKey?.trim();
  return ShoppingItemDetails(
    name: name,
    priceAmount: price?.amount,
    priceCurrency: price?.currency,
    productUrl: url,
    imageKey: key == null || key.isEmpty ? null : key,
    quantity: item.quantity.clamp(1, kShoppingItemQuantityMax),
    options: shoppingProductCleanText(
      item.options,
      max: kShoppingItemOptionsMaxChars,
    ),
    merchantCode: shoppingVitrineAnalyticsCode(item.merchantCode),
  );
}

String? _name(String raw) {
  var name = raw.replaceAll(_spaces, ' ').trim();
  if (name.isEmpty) return null;
  if (name.length > kShoppingItemNameMaxLength) {
    name = name.substring(0, kShoppingItemNameMaxLength);
    // Jamais une moitié de caractère (paire de substitution coupée).
    final last = name.codeUnitAt(name.length - 1);
    if (last >= 0xD800 && last <= 0xDBFF) {
      name = name.substring(0, name.length - 1);
    }
    name = name.trim();
  }
  return name.isEmpty ? null : name;
}

({double amount, String currency})? _price(double? amount, String? currency) {
  if (amount == null || currency == null || !amount.isFinite) return null;
  final code = shoppingIsoCurrency(currency);
  if (code == null) return null;
  final rounded = (amount * 100).round() / 100;
  if (rounded <= 0 || rounded > kShoppingItemPriceMax) return null;
  return (amount: rounded, currency: code);
}

/// Refus du back qui concerne l'achat en ligne d'une demande, à montrer sans
/// texte technique ([shoppingRequestRefusalOf]).
enum ShoppingRequestRefusal {
  /// Ni article ni capture (422 `shopping-cart-proof-required`).
  proof,

  /// Un article refusé : nom, prix, lien, trop d'articles (422
  /// `shopping-invalid-item`, `shopping-invalid-item-url`,
  /// `shopping-too-many-items`, ou 422 générique sur `shopping.items`).
  items,

  /// Autre champ de l'achat refusé par la validation générique (422 sur un
  /// champ `shopping.*` vide ou trop long).
  incomplete,
}

const Set<String> _itemCodes = {
  'shopping-invalid-item',
  'shopping-invalid-item-url',
  'shopping-too-many-items',
};

/// Lit un refus du back à la création d'une demande d'achat en ligne. Nul
/// pour toute autre erreur, qui garde le catalogue habituel
/// (`ErrorPresenter`) : `invalid-photo-key`, date trop tardive, réseau…
///
/// La validation générique (422 avec `violations`) rend le texte du
/// serveur, parfois technique (« size must be between 1 and 200 ») : seul
/// le nom du champ est lu ici, jamais ce texte.
ShoppingRequestRefusal? shoppingRequestRefusalOf(Object error) {
  if (error is! AppException) return null;
  final code = error.code;
  if (code == 'shopping-cart-proof-required') {
    return ShoppingRequestRefusal.proof;
  }
  if (_itemCodes.contains(code)) return ShoppingRequestRefusal.items;
  if (error is! ValidationException) return null;
  final fields = error.errors?.keys ?? const <String>[];
  if (fields.any((f) => f.startsWith('shopping.items'))) {
    return ShoppingRequestRefusal.items;
  }
  if (fields.any((f) => f == 'shopping' || f.startsWith('shopping.'))) {
    return ShoppingRequestRefusal.incomplete;
  }
  return null;
}
