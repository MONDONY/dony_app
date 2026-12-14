import 'package:flutter/foundation.dart';

/// Panier laissé par « Trouver un voyageur » sur le site d'un marchand : la
/// boutique et, s'il y en a un, le lien de la page, gardés le temps de
/// choisir un trajet. La demande « achat en ligne » suivante s'en sert pour
/// se préremplir (`ShoppingPurchaseController.applyPendingDraft`).
///
/// Rien n'est lu dans la page : seule son adresse (`https`) est connue, par
/// le navigateur. La capture du panier, elle, est jointe par l'expéditeur.
@immutable
class ShoppingCartDraft {
  const ShoppingCartDraft({
    this.merchantCode,
    this.merchantName,
    this.cartUrl,
    required this.createdAt,
  });

  /// Code de la boutique de la vitrine (`shoppingVitrineAnalyticsCode`),
  /// nul pour un autre site.
  final String? merchantCode;

  /// Nom de la boutique dans la vitrine, nul pour un autre site.
  final String? merchantName;

  /// Lien de la page affichée au moment du geste ([shoppingCartDraftUrl] :
  /// schéma, hôte et chemin seulement). Nul quand la page n'a pas pu être
  /// lue en `https` ou qu'elle est la page de départ du site.
  final Uri? cartUrl;

  final DateTime createdAt;

  /// Jamais l'adresse : elle peut porter un jeton de session et finirait
  /// dans un journal.
  @override
  String toString() => 'ShoppingCartDraft(${merchantCode ?? 'other'})';
}

/// Lien de panier à garder dans le brouillon, tiré de [page], l'adresse de
/// la page affichée au moment de « Trouver un voyageur ».
///
/// Seuls le schéma, l'hôte (avec un port explicite) et le chemin sont
/// gardés : ni identifiant, ni paramètres, ni fragment, où vivent les
/// jetons de session et de caisse. Nul, sans repli sur l'adresse de départ,
/// quand [page] manque ou n'est pas en `https` avec un hôte, et quand c'est
/// la page de départ du site ([startUrl], comparée sans paramètres, fragment
/// ni barre finale) : une page d'accueil n'est pas un panier.
Uri? shoppingCartDraftUrl(Uri? page, {required Uri? startUrl}) {
  if (page == null || page.scheme != 'https' || page.host.isEmpty) {
    return null;
  }
  final link = Uri(
    scheme: 'https',
    host: page.host,
    port: page.hasPort ? page.port : null,
    path: page.path,
  );
  if (startUrl != null && _pageKey(link) == _pageKey(startUrl)) return null;
  return link;
}

/// Page comparable : schéma, hôte, port et chemin sans barre finale.
String _pageKey(Uri url) {
  var path = url.path;
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return '${url.scheme.toLowerCase()}://${url.host.toLowerCase()}'
      ':${url.port}$path';
}

/// Brouillon de panier de la session, calqué sur `shopping_flag.dart` : une
/// seule valeur globale en mémoire, jamais écrite sur le téléphone.
///
/// Posé par « Trouver un voyageur » (un nouveau geste remplace le
/// précédent), lu à l'ouverture d'une demande sur un trajet éligible, vidé
/// après l'envoi de cette demande, quand l'expéditeur choisit « J'ai déjà le
/// colis » puis ferme la demande, et à la déconnexion
/// (`resetShoppingSessionMemory`, appelé par `app.dart`).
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
