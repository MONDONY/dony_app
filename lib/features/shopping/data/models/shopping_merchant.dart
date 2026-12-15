import 'package:flutter/foundation.dart';

/// Fin de fourchette (en jours) à partir de laquelle une boutique livre
/// « lentement » : la date de livraison est alors figée à la fin de la
/// fourchette (règle du back, `ShoppingMerchantCatalog.SLOW_DELIVERY_DAYS`).
const int kShoppingSlowDeliveryDays = 15;

/// Pays de livraison par défaut d'une boutique (pays de départ des trajets).
const String kShoppingDefaultDeliveryCountry = 'FR';

/// Code d'une boutique « Autre site » (saisie libre, site hors vitrine) :
/// inconnu du catalogue, il compte comme « Autre site » côté back (10 à 25
/// jours, date figée). Aussi la valeur du choix « Autre » de l'écran 2.
const String kShoppingOtherMerchantCode = 'other';

/// Boutique de la vitrine « achat en ligne » : un site marchand qu'on ouvre
/// dans l'app pour remplir son panier (`GET /config/shopping-merchants`).
///
/// [code] est la clé technique stable (mesures, `merchantCode` de la demande) ;
/// [name] est écrit en texte, sans logo de marque ; [startUrl] est toujours
/// en `https`, sans identifiant ni fragment. [categories] porte des codes
/// (`fashion`, `electronics`, `beauty`, `home`, `sport`, `other`) affichés par
/// `shoppingCategoryLabel`. [order] classe la vitrine.
///
/// Délais (lot 3) : fourchette [deliveryDaysMin]..[deliveryDaysMax] de
/// livraison chez le voyageur dans [deliveryCountry], nulle quand elle n'est
/// pas connue (la boutique compte alors comme « Autre site »). Sans
/// fourchette, un [deliveryDays] seul (catalogue antérieur au lot 3) donne
/// min = max = [deliveryDays]. [deliveryDays] vaut la fin de fourchette
/// quand il n'est pas donné (même règle que le back). [slowDelivery] absent :
/// fin de fourchette ≥ [kShoppingSlowDeliveryDays].
@immutable
class ShoppingMerchant {
  const ShoppingMerchant({
    required this.code,
    required this.name,
    required this.startUrl,
    this.categories = const [],
    int? deliveryDays,
    int? deliveryDaysMin,
    int? deliveryDaysMax,
    bool? slowDelivery,
    this.deliveryCountry = kShoppingDefaultDeliveryCountry,
    required this.order,
  }) : deliveryDaysMin = deliveryDaysMin ?? deliveryDaysMax ?? deliveryDays,
       deliveryDaysMax = deliveryDaysMax ?? deliveryDaysMin ?? deliveryDays,
       deliveryDays = deliveryDays ?? deliveryDaysMax ?? deliveryDaysMin,
       slowDelivery =
           slowDelivery ??
           (deliveryDaysMax ?? deliveryDaysMin ?? deliveryDays ?? 0) >=
               kShoppingSlowDeliveryDays;

  final String code;
  final String name;
  final Uri startUrl;
  final List<String> categories;

  /// Délai indicatif affiché sur la tuile (fin de fourchette), ou nul.
  final int? deliveryDays;
  final int? deliveryDaysMin;
  final int? deliveryDaysMax;
  final bool slowDelivery;

  /// Code ISO alpha-2 du pays où la boutique livre (`FR` par défaut).
  final String deliveryCountry;
  final int order;

  /// Vrai quand la boutique a une fourchette de délais connue.
  bool get hasDeliveryRange =>
      deliveryDaysMin != null && deliveryDaysMax != null;

  @override
  bool operator ==(Object other) =>
      other is ShoppingMerchant &&
      other.code == code &&
      other.name == name &&
      other.startUrl == startUrl &&
      listEquals(other.categories, categories) &&
      other.deliveryDays == deliveryDays &&
      other.deliveryDaysMin == deliveryDaysMin &&
      other.deliveryDaysMax == deliveryDaysMax &&
      other.slowDelivery == slowDelivery &&
      other.deliveryCountry == deliveryCountry &&
      other.order == order;

  @override
  int get hashCode => Object.hash(
    code,
    name,
    startUrl,
    Object.hashAll(categories),
    deliveryDays,
    deliveryDaysMin,
    deliveryDaysMax,
    slowDelivery,
    deliveryCountry,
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
/// Fourchettes de délais du lot 3 (décision du 15/12, mêmes valeurs que
/// `merchants.yml` du back) ; Temu et AliExpress livrent lentement.
final List<ShoppingMerchant> kEmbeddedShoppingMerchants = List.unmodifiable([
  ShoppingMerchant(
    code: 'shein',
    name: 'Shein',
    startUrl: Uri.parse('https://fr.shein.com/'),
    categories: const ['fashion'],
    deliveryDaysMin: 7,
    deliveryDaysMax: 14,
    order: 1,
  ),
  ShoppingMerchant(
    code: 'zara',
    name: 'Zara',
    startUrl: Uri.parse('https://www.zara.com/fr/'),
    categories: const ['fashion'],
    deliveryDaysMin: 3,
    deliveryDaysMax: 7,
    order: 2,
  ),
  ShoppingMerchant(
    code: 'amazon',
    name: 'Amazon',
    startUrl: Uri.parse('https://www.amazon.fr/'),
    categories: const ['fashion', 'electronics', 'home'],
    deliveryDaysMin: 2,
    deliveryDaysMax: 5,
    order: 3,
  ),
  ShoppingMerchant(
    code: 'asos',
    name: 'ASOS',
    startUrl: Uri.parse('https://www.asos.com/fr/'),
    categories: const ['fashion'],
    deliveryDaysMin: 4,
    deliveryDaysMax: 8,
    order: 4,
  ),
  ShoppingMerchant(
    code: 'hm',
    name: 'H&M',
    startUrl: Uri.parse('https://www2.hm.com/fr_fr/'),
    categories: const ['fashion'],
    deliveryDaysMin: 3,
    deliveryDaysMax: 7,
    order: 5,
  ),
  ShoppingMerchant(
    code: 'zalando',
    name: 'Zalando',
    startUrl: Uri.parse('https://www.zalando.fr/'),
    categories: const ['fashion'],
    deliveryDaysMin: 2,
    deliveryDaysMax: 5,
    order: 6,
  ),
  ShoppingMerchant(
    code: 'temu',
    name: 'Temu',
    startUrl: Uri.parse('https://www.temu.com/fr'),
    categories: const ['home', 'fashion', 'electronics', 'other'],
    deliveryDaysMin: 10,
    deliveryDaysMax: 25,
    slowDelivery: true,
    order: 7,
  ),
  ShoppingMerchant(
    code: 'aliexpress',
    name: 'AliExpress',
    startUrl: Uri.parse('https://fr.aliexpress.com/'),
    categories: const ['electronics', 'home', 'fashion', 'other'],
    deliveryDaysMin: 15,
    deliveryDaysMax: 35,
    slowDelivery: true,
    order: 8,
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
