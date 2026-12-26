import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show ShoppingReceptionAddress;
import 'package:flutter/foundation.dart';

/// Poids maximum proposé par défaut à un voyageur qui règle l'option.
const double kShoppingOptionDefaultMaxKg = 5;

/// Plus grand poids maximum que la feuille propose.
const double kShoppingOptionMaxKg = 30;

/// « Je reçois des achats en ligne » sur un trajet (yadony-back,
/// `TripShoppingOptionResponse`) : lue et réglée par le seul voyageur.
///
/// [toString] ne montre ni l'adresse, ni le nom, ni le numéro.
@immutable
class TripShoppingOption {
  const TripShoppingOption({
    this.enabled = false,
    this.available = true,
    this.maxKg,
    this.pickupAddressId,
    this.address,
    this.recipientName = '',
    this.phone,
  });

  /// Lit la réponse du back. Lève une [FormatException] sans `enabled`.
  factory TripShoppingOption.fromJson(Map<String, dynamic> json) {
    final enabled = json['enabled'];
    if (enabled is! bool) {
      throw const FormatException('shopping-option'); // i18n-ignore
    }
    final maxKg = json['maxKg'];
    final addressId = json['pickupAddressId'];
    final name = json['recipientName'];
    final phone = json['phone'];
    return TripShoppingOption(
      enabled: enabled,
      available: json['available'] != false,
      maxKg: maxKg is num ? maxKg.toDouble() : null,
      pickupAddressId: addressId is String && addressId.isNotEmpty
          ? addressId
          : null,
      address: ShoppingReceptionAddress.fromJsonOrNull(json['address']),
      recipientName: name is String ? name.trim() : '',
      phone: phone is String && phone.trim().isNotEmpty ? phone.trim() : null,
    );
  }

  final bool enabled;

  /// Le trajet peut recevoir des achats : en avion, sans magasin de départ,
  /// ouvert et pas encore parti.
  final bool available;

  /// Poids maximum d'une commande, nul sans maximum.
  final double? maxKg;

  /// Adresse du carnet, nulle si jamais réglée ou supprimée depuis.
  final String? pickupAddressId;
  final ShoppingReceptionAddress? address;

  /// Nom écrit sur le colis.
  final String recipientName;

  /// Numéro que le livreur appelle (E.164), nul sans numéro ou avec un back
  /// qui ne le connaît pas. Facultatif : il ne compte pas dans [complete].
  final String? phone;

  /// Adresse et nom présents : rien à redemander au voyageur.
  bool get complete =>
      pickupAddressId != null && address != null && recipientName.isNotEmpty;

  /// Une demande s'accepte sans autre feuille.
  bool get ready => enabled && complete;

  TripShoppingOption withEnabled({required bool enabled}) => TripShoppingOption(
    enabled: enabled,
    available: available,
    maxKg: maxKg,
    pickupAddressId: pickupAddressId,
    address: address,
    recipientName: recipientName,
    phone: phone,
  );

  /// Corps de `PUT /announcements/{id}/shopping-option`. Éteinte : le back
  /// garde l'ancien réglage, rien d'autre ne part.
  Map<String, dynamic> toRequest() => enabled
      ? {
          'enabled': true,
          'maxKg': ?maxKg,
          'pickupAddressId': pickupAddressId,
          'recipientName': recipientName,
          'phone': ?phone,
        }
      : const {'enabled': false};

  @override
  bool operator ==(Object other) =>
      other is TripShoppingOption &&
      other.enabled == enabled &&
      other.available == available &&
      other.maxKg == maxKg &&
      other.pickupAddressId == pickupAddressId &&
      other.recipientName == recipientName &&
      other.phone == phone &&
      other.address?.street == address?.street;

  @override
  int get hashCode => Object.hash(
    enabled,
    available,
    maxKg,
    pickupAddressId,
    recipientName,
    phone,
  );

  @override
  String toString() =>
      'TripShoppingOption(enabled: $enabled, available: $available, '
      'complete: $complete)';
}
