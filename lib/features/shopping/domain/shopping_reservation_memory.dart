import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:flutter/foundation.dart';

/// Personne qui récupère le colis à l'arrivée : soi-même, un proche (nom et
/// téléphone), ou un compte Yadony ([username], sans `@`).
///
/// [toString] ne montre ni nom, ni numéro, ni compte.
@immutable
class ShoppingRecipient {
  const ShoppingRecipient.person({
    required String this.name,
    required String this.phone,
    this.isMe = false,
  }) : username = null;

  const ShoppingRecipient.account(String this.username)
    : name = null,
      phone = null,
      isMe = false;

  final String? name;
  final String? phone;
  final String? username;
  final bool isMe;

  /// Nom à l'écran.
  String get label => username != null ? '@$username' : name!;

  @override
  bool operator ==(Object other) =>
      other is ShoppingRecipient &&
      other.name == name &&
      other.phone == phone &&
      other.username == username &&
      other.isMe == isMe;

  @override
  int get hashCode => Object.hash(name, phone, username, isMe);

  @override
  String toString() => 'ShoppingRecipient(me: $isMe)';
}

/// Ce que le client a changé sur « Réserver », retenu tant que la demande
/// n'est pas partie : il peut revenir à sa liste, ajouter un article, et
/// retrouver son poids, son destinataire et son moyen de paiement.
@immutable
class ShoppingReservationChoices {
  const ShoppingReservationChoices({
    this.weightKg,
    this.recipient,
    this.recipientCountry,
    this.method,
  });

  /// Poids réglé à la main, nul tant que l'app le propose.
  final double? weightKg;
  final ShoppingRecipient? recipient;

  /// Pays d'arrivée du trajet pour lequel [recipient] a été choisi : la même
  /// personne ne récupère pas un colis à Dakar et à Abidjan.
  final String? recipientCountry;
  final BidPaymentMethod? method;

  ShoppingReservationChoices copyWith({
    double? weightKg,
    ShoppingRecipient? recipient,
    String? recipientCountry,
    BidPaymentMethod? method,
  }) => ShoppingReservationChoices(
    weightKg: weightKg ?? this.weightKg,
    recipient: recipient ?? this.recipient,
    recipientCountry: recipientCountry ?? this.recipientCountry,
    method: method ?? this.method,
  );

  @override
  String toString() =>
      'ShoppingReservationChoices(weight: ${weightKg != null}, '
      'recipient: ${recipient != null}, method: ${method != null})';
}

/// Choix de « Réserver » par boutique (`ShoppingCartDraft.merchantKey`), en
/// mémoire vive seulement : un nom et un numéro ne s'écrivent pas sur le
/// téléphone. Vidés à l'envoi de la demande et au changement de compte
/// (`resetShoppingSessionMemory`).
abstract final class ShoppingReservationMemory {
  static final Map<String, ShoppingReservationChoices> _byMerchant = {};

  static ShoppingReservationChoices of(String merchantKey) =>
      _byMerchant[merchantKey] ?? const ShoppingReservationChoices();

  static void update(
    String merchantKey,
    ShoppingReservationChoices Function(ShoppingReservationChoices) change,
  ) => _byMerchant[merchantKey] = change(of(merchantKey));

  static void forget(String merchantKey) => _byMerchant.remove(merchantKey);

  static void clear() => _byMerchant.clear();
}
