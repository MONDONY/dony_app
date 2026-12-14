import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// D'où vient un article de la sélection.
enum ShoppingItemSource {
  /// Lu sur la fiche produit (« Ajouter à ma sélection »).
  page,

  /// Ajouté à la main (la page ne donnait pas ses informations).
  manual,
}

/// Article de la sélection Yadony de la session : ce que l'expéditeur veut
/// faire acheter, gardé en mémoire le temps de trouver un voyageur.
///
/// [toString] ne montre ni le nom ni une adresse, ni l'hôte d'un « Autre
/// site » : un article peut finir dans un journal.
@immutable
class ShoppingSelectionItem extends Equatable {
  const ShoppingSelectionItem({
    required this.localId,
    required this.merchantKey,
    required this.merchantCode,
    required this.merchantName,
    required this.name,
    required this.priceAmount,
    required this.priceCurrency,
    required this.productUrl,
    required this.imageSourceUrl,
    this.localImagePath,
    required this.source,
    required this.addedAt,
  });

  /// Identifiant de l'article sur le téléphone, jamais envoyé au back.
  final String localId;

  /// Boutique de l'article : code de la vitrine, sinon hôte affiché
  /// (`shoppingSiteDisplayHost`). Une demande porte une seule boutique.
  final String merchantKey;

  /// Code de la boutique de la vitrine, nul pour un autre site.
  final String? merchantCode;

  /// Nom de la boutique affiché (vitrine), ou hôte d'un autre site.
  final String merchantName;

  /// Nom de l'article, 1 à 200 caractères.
  final String name;

  /// Prix dans ]0 ; 100 000], toujours avec [priceCurrency], ou nul.
  final double? priceAmount;
  final String? priceCurrency;

  /// Lien `https` de l'article.
  final Uri productUrl;

  /// Image de l'article chez le marchand, jamais envoyée au back : l'app la
  /// télécharge puis la téléverse elle-même.
  final Uri? imageSourceUrl;

  /// Image téléchargée dans le dossier temporaire de la sélection.
  final String? localImagePath;

  final ShoppingItemSource source;
  final DateTime addedAt;

  ShoppingSelectionItem copyWith({
    String? localId,
    String? merchantKey,
    String? merchantCode,
    String? merchantName,
    String? name,
    double? priceAmount,
    String? priceCurrency,
    Uri? productUrl,
    Uri? imageSourceUrl,
    String? localImagePath,
    ShoppingItemSource? source,
    DateTime? addedAt,
  }) => ShoppingSelectionItem(
    localId: localId ?? this.localId,
    merchantKey: merchantKey ?? this.merchantKey,
    merchantCode: merchantCode ?? this.merchantCode,
    merchantName: merchantName ?? this.merchantName,
    name: name ?? this.name,
    priceAmount: priceAmount ?? this.priceAmount,
    priceCurrency: priceCurrency ?? this.priceCurrency,
    productUrl: productUrl ?? this.productUrl,
    imageSourceUrl: imageSourceUrl ?? this.imageSourceUrl,
    localImagePath: localImagePath ?? this.localImagePath,
    source: source ?? this.source,
    addedAt: addedAt ?? this.addedAt,
  );

  @override
  List<Object?> get props => [
    localId,
    merchantKey,
    merchantCode,
    merchantName,
    name,
    priceAmount,
    priceCurrency,
    productUrl,
    imageSourceUrl,
    localImagePath,
    source,
    addedAt,
  ];

  /// Le code d'une boutique de la vitrine (égal à [merchantKey]), `other`
  /// sinon : jamais l'hôte d'un autre site, le nom ni une adresse.
  @override
  String toString() => 'ShoppingSelectionItem(${merchantCode ?? 'other'})';
}

/// Issue d'un ajout à la sélection.
enum ShoppingSelectionAdd {
  /// Nouvel article.
  added,

  /// Le même article (même lien, sans fragment ni barre finale) y était
  /// déjà : il est remplacé à sa place, sous son ancien identifiant local.
  replaced,

  /// La sélection compte déjà [ShoppingSelectionStore.maxItems] articles.
  full,
}

/// Sélection Yadony de la session, calquée sur `ShoppingCartDraftStore` :
/// une seule liste en mémoire, jamais écrite sur le téléphone, vidée à la
/// déconnexion (`resetShoppingSessionMemory`).
///
/// Ordre d'ajout ; un article déjà présent est remplacé à sa place.
abstract final class ShoppingSelectionStore {
  /// Articles au plus dans la sélection (et dans une demande).
  static const maxItems = 20;

  static final ValueNotifier<List<ShoppingSelectionItem>> _notifier =
      ValueNotifier(const []);

  /// Écoute la sélection ; `.value` donne la liste courante.
  static ValueListenable<List<ShoppingSelectionItem>> get listenable =>
      _notifier;

  /// Articles, dans l'ordre d'ajout (lecture seule).
  static List<ShoppingSelectionItem> get items => _notifier.value;

  static void _set(List<ShoppingSelectionItem> items) =>
      _notifier.value = List.unmodifiable(items);

  /// Ajoute [item], ou remplace l'article de même lien à sa place. Un
  /// article remplacé garde son ancien [ShoppingSelectionItem.localId] :
  /// son image téléchargée est rangée sous ce nom.
  static ShoppingSelectionAdd add(ShoppingSelectionItem item) {
    final key = _productKey(item.productUrl);
    final current = items;
    final index = current.indexWhere((i) => _productKey(i.productUrl) == key);
    if (index >= 0) {
      _set(
        [...current]..[index] = item.copyWith(localId: current[index].localId),
      );
      return ShoppingSelectionAdd.replaced;
    }
    if (current.length >= maxItems) return ShoppingSelectionAdd.full;
    _set([...current, item]);
    return ShoppingSelectionAdd.added;
  }

  /// Remplace l'article de même [ShoppingSelectionItem.localId] ; rien si
  /// la sélection ne l'a pas (retiré entre-temps).
  static void update(ShoppingSelectionItem item) {
    final current = items;
    final index = current.indexWhere((i) => i.localId == item.localId);
    if (index < 0) return;
    _set([...current]..[index] = item);
  }

  static void remove(String localId) => removeAll([localId]);

  static void removeAll(Iterable<String> localIds) {
    final ids = localIds.toSet();
    final current = items;
    if (!current.any((i) => ids.contains(i.localId))) return;
    _set([
      for (final i in current)
        if (!ids.contains(i.localId)) i,
    ]);
  }

  /// Article d'identifiant local [localId], nul s'il n'y est plus.
  static ShoppingSelectionItem? byLocalId(String localId) {
    for (final i in items) {
      if (i.localId == localId) return i;
    }
    return null;
  }

  /// Article de même lien que [productUrl] (sans fragment ni barre finale),
  /// nul s'il n'y est pas.
  static ShoppingSelectionItem? byProductUrl(Uri productUrl) {
    final key = _productKey(productUrl);
    for (final i in items) {
      if (_productKey(i.productUrl) == key) return i;
    }
    return null;
  }

  /// Articles d'une boutique, dans l'ordre d'ajout.
  static List<ShoppingSelectionItem> forMerchant(String merchantKey) => [
    for (final i in items)
      if (i.merchantKey == merchantKey) i,
  ];

  /// Boutiques de la sélection, dans l'ordre de leur premier article.
  static List<String> get merchantKeys => [
    ...{for (final i in items) i.merchantKey},
  ];

  static void clear() {
    if (items.isEmpty) return;
    _set(const []);
  }

  /// Lien comparable : schéma et hôte en minuscules, port, chemin sans
  /// barre finale, paramètres ; jamais le fragment.
  static String _productKey(Uri url) {
    var path = url.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    final query = url.hasQuery ? '?${url.query}' : '';
    return '${url.scheme.toLowerCase()}://${url.host.toLowerCase()}'
        ':${url.port}$path$query';
  }
}
