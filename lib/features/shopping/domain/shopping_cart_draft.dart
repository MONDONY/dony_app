import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter/foundation.dart';

/// Achat laissé par « Trouver un voyageur » : UNE boutique et ses articles
/// de la sélection Yadony, passés en `extra` le temps de choisir un trajet. Une
/// sélection de plusieurs boutiques se propose boutique par boutique.
/// « Voyageurs pour votre commande » et « Proposer ma commande » s'en
/// servent.
///
/// Plus jamais de lien de panier (lot 2b) : un panier de marchand est lié à
/// la session de l'expéditeur, son adresse menait le voyageur à l'accueil
/// du site. Seuls les articles portent un lien, celui de leur fiche
/// produit. Sans article, la capture du panier reste la preuve.
@immutable
class ShoppingCartDraft {
  ShoppingCartDraft({
    required this.merchantKey,
    this.merchantCode,
    this.merchantName,
    List<ShoppingSelectionItem> items = const [],
    required this.createdAt,
  }) : items = List.unmodifiable(items);

  /// Boutique de la sélection (`ShoppingSelectionItem.merchantKey`) : code
  /// de la vitrine, sinon hôte affiché d'un autre site.
  final String merchantKey;

  /// Code de la boutique de la vitrine (`shoppingVitrineAnalyticsCode`),
  /// nul pour un autre site.
  final String? merchantCode;

  /// Nom de la boutique dans la vitrine, nul pour un autre site.
  final String? merchantName;

  /// Articles de cette boutique dans la sélection au moment du geste, dans
  /// l'ordre d'ajout (copie figée, vide s'il n'y en avait pas).
  final List<ShoppingSelectionItem> items;

  final DateTime createdAt;

  /// Codes des boutiques de la proposition, pour `GET
  /// /announcements/shopping-trips` : une seule boutique par proposition
  /// (décision du 15/12, un bid shopping n'a qu'un marchand), donc ce seul
  /// code, ou `other` pour un autre site ou une saisie libre (« Autre
  /// site », 10 à 25 jours, date figée).
  List<String> get merchantCodes => [merchantCode ?? 'other'];

  /// Le code d'une boutique de la vitrine et le nombre d'articles : jamais
  /// un nom, une adresse ni l'hôte d'un autre site.
  @override
  String toString() =>
      'ShoppingCartDraft(${merchantCode ?? 'other'}, items: ${items.length})';
}
