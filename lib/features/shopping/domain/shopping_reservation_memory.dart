import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/recipients/data/phone_validation.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:equatable/equatable.dart';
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

/// Saisie de « Qui récupère le colis ? », telle qu'elle est à l'écran : soi
/// ([isMe]), un compte Yadony ([username]), ou le nom et le numéro d'un proche,
/// peut-être incomplets.
///
/// [toString] ne montre ni nom, ni numéro, ni compte.
class ShoppingRecipientEntry extends Equatable {
  const ShoppingRecipientEntry({
    this.isMe = false,
    this.name = '',
    this.phone = '',
    this.username,
  });

  /// Saisie qui redonne [known] ; vide sans personne connue. Pour « Moi », le
  /// proche reste à saisir.
  factory ShoppingRecipientEntry.of(ShoppingRecipient? known) =>
      known == null || known.isMe
      ? ShoppingRecipientEntry(isMe: known != null)
      : ShoppingRecipientEntry(
          name: known.name ?? '',
          phone: known.phone ?? '',
          username: known.username,
        );

  final bool isMe;
  final String name;
  final String phone;
  final String? username;

  ShoppingRecipientEntry forMe({required bool isMe}) => ShoppingRecipientEntry(
    isMe: isMe,
    name: name,
    phone: phone,
    username: username,
  );

  bool get hasName => name.trim().isNotEmpty;

  /// La personne, nulle tant que la saisie est incomplète. Un numéro local
  /// prend l'indicatif de [country], le pays d'arrivée.
  ShoppingRecipient? resolve({
    required ShoppingRecipient? me,
    required String? country,
  }) {
    if (isMe) return me;
    if (username case final String account) {
      return ShoppingRecipient.account(account);
    }
    final intl = internationalizeRecipientPhone(phone, country);
    if (!hasName || !kRecipientPhoneE164.hasMatch(intl)) return null;
    return ShoppingRecipient.person(name: name.trim(), phone: intl);
  }

  @override
  List<Object?> get props => [isMe, name, phone, username];

  @override
  String toString() => 'ShoppingRecipientEntry(me: $isMe)';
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

/// La personne et le moyen d'une demande déjà partie.
@immutable
class ShoppingSentChoices {
  const ShoppingSentChoices({required this.recipient, required this.method});

  final ShoppingRecipient recipient;
  final BidPaymentMethod method;

  @override
  String toString() => 'ShoppingSentChoices(method: ${method.name})';
}

/// Choix de « Réserver » par commande ([keyOf]), en mémoire vive seulement : un
/// nom et un numéro ne s'écrivent pas sur le téléphone. Oubliés à l'envoi de
/// la demande ; la personne et le moyen de la dernière demande partie restent,
/// par pays d'arrivée ([sentTo]), pour préremplir la suivante. Tout est vidé à
/// la déconnexion et au changement de compte (`resetShoppingSessionMemory`).
abstract final class ShoppingReservationMemory {
  static final Map<String, ShoppingReservationChoices> _byOrder = {};
  static final Map<String, ShoppingSentChoices> _sentByCountry = {};

  /// Commande de [draft] : la liste d'une boutique, ou les articles d'une
  /// demande qu'on repropose (« Trouver un autre voyageur »). Les deux peuvent
  /// venir de la même boutique : huit kilos réglés pour l'une ne valent pas
  /// pour la robe de l'autre.
  static String keyOf(ShoppingCartDraft draft) {
    final first = draft.items.firstOrNull;
    return first != null && first.source == ShoppingItemSource.parcel
        ? first.localId
        : draft.merchantKey;
  }

  static ShoppingReservationChoices of(String order) =>
      _byOrder[order] ?? const ShoppingReservationChoices();

  static void update(
    String order,
    ShoppingReservationChoices Function(ShoppingReservationChoices) change,
  ) => _byOrder[order] = change(of(order));

  static void forget(String order) => _byOrder.remove(order);

  /// Dernière demande partie vers [country] pendant la session, nulle s'il n'y
  /// en a pas ou si le pays est inconnu.
  static ShoppingSentChoices? sentTo(String? country) =>
      _sentByCountry[country?.toUpperCase()];

  static void rememberSent(
    String? country, {
    required ShoppingRecipient recipient,
    required BidPaymentMethod method,
  }) {
    if (country == null) return;
    _sentByCountry[country.toUpperCase()] = ShoppingSentChoices(
      recipient: recipient,
      method: method,
    );
  }

  static void clear() {
    _byOrder.clear();
    _sentByCountry.clear();
  }
}
