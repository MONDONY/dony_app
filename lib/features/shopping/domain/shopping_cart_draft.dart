import 'package:flutter/foundation.dart';

/// Panier laissé par « Trouver un voyageur » sur le site d'un marchand : la
/// boutique et l'adresse de la page, gardées le temps de choisir un trajet.
/// La demande « achat en ligne » suivante s'en sert pour se préremplir
/// (`ShoppingPurchaseController.applyPendingDraft`).
///
/// Rien n'est lu dans la page : seule son adresse (`https`) est connue, par
/// le navigateur. La capture du panier, elle, est jointe par l'expéditeur.
@immutable
class ShoppingCartDraft {
  const ShoppingCartDraft({
    this.merchantCode,
    this.merchantName,
    required this.cartUrl,
    required this.createdAt,
  });

  /// Code de la boutique de la vitrine (`shoppingVitrineAnalyticsCode`),
  /// nul pour un autre site.
  final String? merchantCode;

  /// Nom de la boutique dans la vitrine, nul pour un autre site.
  final String? merchantName;

  /// Adresse `https` de la page affichée au moment du geste, ou l'adresse de
  /// départ du site quand la page n'a pas pu être lue.
  final Uri cartUrl;

  final DateTime createdAt;

  /// Jamais l'adresse : elle peut porter un jeton de session et finirait
  /// dans un journal.
  @override
  String toString() => 'ShoppingCartDraft(${merchantCode ?? 'other'})';
}

/// Brouillon de panier de la session, calqué sur `shopping_flag.dart` : une
/// seule valeur globale en mémoire, jamais écrite sur le téléphone.
///
/// Posé par « Trouver un voyageur » (un nouveau geste remplace le
/// précédent), lu à l'ouverture d'une demande sur un trajet éligible, vidé
/// après l'envoi de cette demande, quand l'expéditeur choisit « J'ai déjà le
/// colis » puis ferme la demande, et à la déconnexion (`app.dart`).
abstract final class ShoppingCartDraftStore {
  static final ValueNotifier<ShoppingCartDraft?> _notifier = ValueNotifier(
    null,
  );

  /// Brouillon courant, nul s'il n'y en a pas.
  static ShoppingCartDraft? get current => _notifier.value;

  /// Écoute le brouillon ; `.value` donne le brouillon courant.
  static ValueListenable<ShoppingCartDraft?> get listenable => _notifier;

  static void set(ShoppingCartDraft draft) => _notifier.value = draft;

  static void clear() => _notifier.value = null;
}
