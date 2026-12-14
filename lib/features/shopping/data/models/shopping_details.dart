import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:flutter/foundation.dart';

/// Boutiques proposées au lot 1, dans l'ordre de l'écran. « Autre » s'y
/// ajoute avec un nom libre (et aucun code). Vue de
/// [kEmbeddedShoppingMerchants], seule source des boutiques embarquées.
final List<({String code, String name})> kShoppingMerchants = List.unmodifiable(
  [for (final m in kEmbeddedShoppingMerchants) (code: m.code, name: m.name)],
);

/// Longueur maximale du nom d'une boutique « Autre » (règle du back).
const int kShoppingMerchantNameMaxLength = 80;

/// Bloc `shopping` d'une demande « achat en ligne », envoyé avec la demande
/// sur les trois chemins de création (`POST /bids/checkout`,
/// `POST /announcements/{id}/bids`, `POST /announcements/{id}/bids/negotiation`).
///
/// Un champ nul est absent du JSON. La date part en `yyyy-MM-dd`. Le back
/// exige au moins le lien ou la clé de la capture ; l'app exige la capture.
@immutable
class ShoppingDetails {
  const ShoppingDetails({
    this.merchantCode,
    required this.merchantName,
    required this.expectedDeliveryDate,
    this.cartUrl,
    this.cartCaptureKey,
  });

  /// Code d'une boutique de [kShoppingMerchants], ou d'une boutique de la
  /// vitrine servie par le back venue d'un brouillon de panier
  /// (`[a-z0-9_-]`, 40 caractères au plus) ; nul pour « Autre ».
  final String? merchantCode;
  final String merchantName;

  /// Date de livraison annoncée par le marchand, chez le voyageur.
  final DateTime expectedDeliveryDate;

  /// Lien `https` du panier, facultatif.
  final String? cartUrl;

  /// Clé de la capture du panier, rendue par `POST /bids/photos`.
  final String? cartCaptureKey;

  Map<String, dynamic> toJson() => {
    'merchantName': merchantName,
    'merchantCode': ?merchantCode,
    'expectedDeliveryDate': _dateOnly(expectedDeliveryDate),
    'cartUrl': ?cartUrl,
    'cartCaptureKey': ?cartCaptureKey,
  };

  @override
  bool operator ==(Object other) =>
      other is ShoppingDetails &&
      other.merchantCode == merchantCode &&
      other.merchantName == merchantName &&
      other.expectedDeliveryDate == expectedDeliveryDate &&
      other.cartUrl == cartUrl &&
      other.cartCaptureKey == cartCaptureKey;

  @override
  int get hashCode => Object.hash(
    merchantCode,
    merchantName,
    expectedDeliveryDate,
    cartUrl,
    cartCaptureKey,
  );
}

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
