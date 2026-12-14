import 'package:flutter/foundation.dart';

/// Boutique de la vitrine « achat en ligne » : un site marchand qu'on ouvre
/// dans l'app pour remplir son panier (`GET /config/shopping-merchants`).
///
/// [code] est la clé technique stable (mesures, `merchantCode` de la demande) ;
/// [name] est écrit en texte, sans logo de marque ; [startUrl] est toujours
/// en `https`, sans identifiant ni fragment. [categories] porte des codes
/// (`fashion`, `electronics`, `beauty`, `home`, `sport`, `other`) affichés par
/// `shoppingCategoryLabel`. [deliveryDays] est le délai de livraison moyen du
/// marchand, absent quand il n'est pas connu. [order] classe la vitrine.
@immutable
class ShoppingMerchant {
  const ShoppingMerchant({
    required this.code,
    required this.name,
    required this.startUrl,
    this.categories = const [],
    this.deliveryDays,
    required this.order,
  });

  final String code;
  final String name;
  final Uri startUrl;
  final List<String> categories;
  final int? deliveryDays;
  final int order;

  @override
  bool operator ==(Object other) =>
      other is ShoppingMerchant &&
      other.code == code &&
      other.name == name &&
      other.startUrl == startUrl &&
      listEquals(other.categories, categories) &&
      other.deliveryDays == deliveryDays &&
      other.order == order;

  @override
  int get hashCode => Object.hash(
    code,
    name,
    startUrl,
    Object.hashAll(categories),
    deliveryDays,
    order,
  );

  @override
  String toString() => 'ShoppingMerchant($code)'; // i18n-ignore — débogage uniquement, jamais affiché
}

/// Vitrine embarquée : filet de sécurité quand `GET /config/shopping-merchants`
/// n'est pas disponible (404 d'un back sans la route, réseau, corps invalide).
/// Source UNIQUE des boutiques dans le code : `kShoppingMerchants` et
/// `kShoppingMerchantSites` (lot 1) en sont des vues dérivées.
///
/// Les sites sont les versions françaises : le marchand livre en France, chez
/// le voyageur. Les noms sont des noms de marque, pas du texte à traduire.
final List<ShoppingMerchant> kEmbeddedShoppingMerchants = List.unmodifiable([
  ShoppingMerchant(
    code: 'shein',
    name: 'Shein',
    startUrl: Uri.parse('https://fr.shein.com/'),
    categories: const ['fashion'],
    order: 1,
  ),
  ShoppingMerchant(
    code: 'zara',
    name: 'Zara',
    startUrl: Uri.parse('https://www.zara.com/fr/'),
    categories: const ['fashion'],
    order: 2,
  ),
  ShoppingMerchant(
    code: 'amazon',
    name: 'Amazon',
    startUrl: Uri.parse('https://www.amazon.fr/'),
    categories: const ['fashion', 'electronics', 'home'],
    order: 3,
  ),
  ShoppingMerchant(
    code: 'asos',
    name: 'ASOS',
    startUrl: Uri.parse('https://www.asos.com/fr/'),
    categories: const ['fashion'],
    order: 4,
  ),
  ShoppingMerchant(
    code: 'hm',
    name: 'H&M',
    startUrl: Uri.parse('https://www2.hm.com/fr_fr/'),
    categories: const ['fashion'],
    order: 5,
  ),
  ShoppingMerchant(
    code: 'zalando',
    name: 'Zalando',
    startUrl: Uri.parse('https://www.zalando.fr/'),
    categories: const ['fashion'],
    order: 6,
  ),
]);

/// Boutique de [merchants] portant ce [code], nulle si absente.
ShoppingMerchant? shoppingMerchantByCode(
  List<ShoppingMerchant> merchants,
  String code,
) {
  for (final merchant in merchants) {
    if (merchant.code == code) return merchant;
  }
  return null;
}
