import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show kShoppingPurchaserSender;
import 'package:flutter/foundation.dart';

/// Boutiques proposées au lot 1, dans l'ordre de l'écran. « Autre » s'y
/// ajoute avec un nom libre (et aucun code). Vue de
/// [kEmbeddedShoppingMerchants], seule source des boutiques embarquées.
final List<({String code, String name})> kShoppingMerchants = List.unmodifiable(
  [for (final m in kEmbeddedShoppingMerchants) (code: m.code, name: m.name)],
);

/// Longueur maximale du nom d'une boutique « Autre » (règle du back).
const int kShoppingMerchantNameMaxLength = 80;

/// Article de la sélection Yadony envoyé avec la demande (élément de
/// `shopping.items[]`, yadony-back #846), déjà mis au format du back par
/// `shoppingItemDetailsOf` : nom de 1 à 200 caractères, prix arrondi au
/// centime dans ]0 ; 100 000] avec sa devise (les deux ou aucun), lien
/// `https` sans fragment de 500 caractères au plus, clé d'image rendue par
/// `POST /bids/photos`, quantité de 1 à 99 et précisions de 120 caractères
/// au plus (lot 2c, facultatives au back). L'adresse de l'image chez le
/// marchand n'en fait jamais partie.
///
/// Un champ nul est absent du JSON ; `quantity` part toujours (un back qui
/// ne la connaît pas l'ignore). [toString] ne montre ni le nom, ni le lien,
/// ni les précisions : un article peut finir dans un journal.
@immutable
class ShoppingItemDetails {
  const ShoppingItemDetails({
    required this.name,
    this.priceAmount,
    this.priceCurrency,
    required this.productUrl,
    this.imageKey,
    this.quantity = 1,
    this.options,
    this.merchantCode,
  });

  final String name;
  final double? priceAmount;

  /// Code ISO à trois lettres majuscules, présent si et seulement si
  /// [priceAmount] l'est.
  final String? priceCurrency;
  final String productUrl;

  /// Clé de l'image téléversée (sous `bids/{senderId}/`), nulle sans image.
  final String? imageKey;

  /// Quantité voulue, 1 à 99.
  final int quantity;

  /// Taille, couleur ou autre précision, ou nulle.
  final String? options;

  /// Code de la boutique de la vitrine d'où vient l'article (lot 3, 40
  /// caractères au plus), nul pour une saisie libre : le back compte alors
  /// « Autre site » dans la fenêtre de livraison.
  final String? merchantCode;

  Map<String, dynamic> toJson() => {
    'name': name,
    'priceAmount': ?priceAmount,
    'priceCurrency': ?priceCurrency,
    'productUrl': productUrl,
    'imageKey': ?imageKey,
    'quantity': quantity,
    'options': ?options,
    'merchantCode': ?merchantCode,
  };

  @override
  bool operator ==(Object other) =>
      other is ShoppingItemDetails &&
      other.name == name &&
      other.priceAmount == priceAmount &&
      other.priceCurrency == priceCurrency &&
      other.productUrl == productUrl &&
      other.imageKey == imageKey &&
      other.quantity == quantity &&
      other.options == options &&
      other.merchantCode == merchantCode;

  @override
  int get hashCode => Object.hash(
    name,
    priceAmount,
    priceCurrency,
    productUrl,
    imageKey,
    quantity,
    options,
    merchantCode,
  );

  @override
  String toString() =>
      'ShoppingItemDetails(price: ${priceAmount != null}, '
      'image: ${imageKey != null}, quantity: $quantity, '
      'options: ${options != null}, merchant: ${merchantCode ?? 'other'})';
}

/// Bloc `shopping` d'une demande « achat en ligne », envoyé avec la demande
/// sur les trois chemins de création (`POST /bids/checkout`,
/// `POST /announcements/{id}/bids`, `POST /announcements/{id}/bids/negotiation`).
///
/// Un champ nul est absent du JSON, `items` aussi quand il n'y a pas
/// d'article. La date part en `yyyy-MM-dd`. Preuve du panier (D2, lot 2b) :
/// au moins un article ou la clé de la capture. L'app n'envoie plus de lien
/// de panier ([cartUrl] reste dans le modèle, le back l'accepte encore).
///
/// Lot 3 : `purchaser` part TOUJOURS, à `SENDER` (mode 1, l'expéditeur paie
/// lui-même le marchand), jamais nul ni omis : c'est le marqueur « build du
/// lot 3 » qui fait compter les codes des articles dans la fenêtre de
/// livraison du back. Une proposition ne porte qu'une boutique.
@immutable
class ShoppingDetails {
  const ShoppingDetails({
    this.merchantCode,
    required this.merchantName,
    required this.expectedDeliveryDate,
    this.cartUrl,
    this.cartCaptureKey,
    this.items = const [],
  });

  /// Code d'une boutique de [kShoppingMerchants], ou d'une boutique de la
  /// vitrine servie par le back venue d'un brouillon de panier
  /// (`[a-z0-9_-]`, 40 caractères au plus) ; nul pour « Autre ».
  final String? merchantCode;
  final String merchantName;

  /// Date de livraison annoncée par le marchand, chez le voyageur.
  final DateTime expectedDeliveryDate;

  /// Lien `https` du panier. Jamais rempli par l'app depuis le lot 2b : il
  /// menait le voyageur à l'accueil du site.
  final String? cartUrl;

  /// Clé de la capture du panier, rendue par `POST /bids/photos`.
  final String? cartCaptureKey;

  /// Articles de la sélection (20 au plus), dans l'ordre de la sélection.
  final List<ShoppingItemDetails> items;

  Map<String, dynamic> toJson() => {
    'merchantName': merchantName,
    'merchantCode': ?merchantCode,
    'expectedDeliveryDate': _dateOnly(expectedDeliveryDate),
    'cartUrl': ?cartUrl,
    'cartCaptureKey': ?cartCaptureKey,
    'purchaser': kShoppingPurchaserSender,
    if (items.isNotEmpty) 'items': [for (final i in items) i.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is ShoppingDetails &&
      other.merchantCode == merchantCode &&
      other.merchantName == merchantName &&
      other.expectedDeliveryDate == expectedDeliveryDate &&
      other.cartUrl == cartUrl &&
      other.cartCaptureKey == cartCaptureKey &&
      listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(
    merchantCode,
    merchantName,
    expectedDeliveryDate,
    cartUrl,
    cartCaptureKey,
    Object.hashAll(items),
  );
}

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
