import 'package:dony/features/shopping/data/models/shopping_view.dart'
    show isValidShoppingItemUrl;
import 'package:dony/features/shopping/domain/shopping_product_link.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Quantité maximale d'une ligne de la sélection (règle du back).
const int kShoppingItemQuantityMax = 99;

/// Longueur maximale des précisions d'une ligne (taille, couleur…).
const int kShoppingItemOptionsMaxChars = 120;

/// D'où vient un article de la sélection.
enum ShoppingItemSource {
  /// Lu sur la fiche produit (« Ajouter à ma sélection »).
  page,

  /// Ajouté au titre de la page : la fiche ne donnait pas ses informations
  /// (pas de données produit, cadre de paiement, réponse illisible). Sans
  /// prix ni image : la feuille de précisions propose de les compléter.
  title,

  /// Repris d'un colis déjà proposé (`shoppingDraftFromParcel`) : son image
  /// est une adresse signée du back, à retélécharger avant l'envoi. Jamais
  /// rangé dans la sélection.
  parcel,
}

/// Article de la sélection Yadony de la session : ce que l'expéditeur veut
/// faire acheter, gardé le temps de trouver un voyageur.
///
/// Une ligne = un lien et des précisions ([lineKey]) : la même robe en M et
/// en L fait deux lignes.
///
/// [toString] ne montre ni le nom, ni les précisions, ni une adresse, ni
/// l'hôte d'un « Autre site » : un article peut finir dans un journal.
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
    this.quantity = 1,
    this.options,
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

  /// Image téléchargée dans le dossier des photos de la sélection.
  final String? localImagePath;

  final ShoppingItemSource source;
  final DateTime addedAt;

  /// Quantité voulue, 1 à [kShoppingItemQuantityMax].
  final int quantity;

  /// Taille, couleur ou autre précision, 1 à
  /// [kShoppingItemOptionsMaxChars] caractères, ou nulle.
  final String? options;

  /// Clé de la ligne : lien comparable et précisions normalisées
  /// (minuscules, blancs regroupés).
  String get lineKey =>
      '${shoppingProductLinkKey(productUrl)}|${shoppingOptionsKey(options)}';

  /// [options] se passe en fonction pour pouvoir l'effacer
  /// (`options: () => null`).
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
    int? quantity,
    String? Function()? options,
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
    quantity: quantity ?? this.quantity,
    options: options != null ? options() : this.options,
  );

  /// Cet article, sans sa photo sur le téléphone (fichier disparu).
  ShoppingSelectionItem withoutImage() => ShoppingSelectionItem(
    localId: localId,
    merchantKey: merchantKey,
    merchantCode: merchantCode,
    merchantName: merchantName,
    name: name,
    priceAmount: priceAmount,
    priceCurrency: priceCurrency,
    productUrl: productUrl,
    imageSourceUrl: imageSourceUrl,
    source: source,
    addedAt: addedAt,
    quantity: quantity,
    options: options,
  );

  /// Article gardé sur le téléphone (`ShoppingSelectionVault`), jamais
  /// envoyé. La photo se garde par son nom de fichier seul : le dossier de
  /// l'app change de chemin à une mise à jour.
  Map<String, dynamic> toJson() => {
    'localId': localId,
    'merchantKey': merchantKey,
    'merchantCode': ?merchantCode,
    'merchantName': merchantName,
    'name': name,
    'priceAmount': ?priceAmount,
    'priceCurrency': ?priceCurrency,
    'productUrl': productUrl.toString(),
    'imageSourceUrl': ?imageSourceUrl?.toString(),
    'image': ?localImagePath?.split('/').last,
    'source': source.name,
    'addedAt': addedAt.toIso8601String(),
    'quantity': quantity,
    'options': ?options,
  };

  /// Relit [toJson], la photo cherchée dans [imageDirectory] (son existence
  /// n'est pas vérifiée ici). Nul au moindre champ obligatoire absent ou
  /// lien qui n'est plus recevable ; une valeur hors bornes est ramenée ou
  /// écartée.
  static ShoppingSelectionItem? fromJsonOrNull(
    Object? json, {
    required String imageDirectory,
  }) {
    if (json is! Map<String, dynamic>) return null;
    String? text(String key) {
      final value = json[key];
      return value is String && value.trim().isNotEmpty ? value : null;
    }

    final localId = text('localId');
    final merchantKey = text('merchantKey');
    final merchantName = text('merchantName');
    final name = text('name');
    final link = text('productUrl');
    final source = ShoppingItemSource.values.asNameMap()[text('source')];
    final addedAt = DateTime.tryParse(text('addedAt') ?? '');
    if (localId == null ||
        merchantKey == null ||
        merchantName == null ||
        name == null ||
        link == null ||
        !isValidShoppingItemUrl(link) ||
        source == null ||
        source == ShoppingItemSource.parcel ||
        addedAt == null) {
      return null;
    }
    final amount = json['priceAmount'];
    final currency = text('priceCurrency');
    final priced =
        currency != null &&
        amount is num &&
        amount > 0 &&
        amount <= _maxStoredPrice;
    final imageUrl = Uri.tryParse(text('imageSourceUrl') ?? '');
    final image = text('image');
    final quantity = json['quantity'];
    return ShoppingSelectionItem(
      localId: localId,
      merchantKey: merchantKey,
      merchantCode: text('merchantCode'),
      merchantName: merchantName,
      name: name,
      priceAmount: priced ? amount.toDouble() : null,
      priceCurrency: priced ? currency : null,
      productUrl: Uri.parse(link),
      imageSourceUrl: imageUrl != null && imageUrl.isScheme('https')
          ? imageUrl
          : null,
      localImagePath: image != null && _fileName.hasMatch(image)
          ? '$imageDirectory/$image'
          : null,
      source: source,
      addedAt: addedAt,
      quantity: quantity is int
          ? quantity.clamp(1, kShoppingItemQuantityMax)
          : 1,
      options: shoppingProductCleanText(
        text('options'),
        max: kShoppingItemOptionsMaxChars,
      ),
    );
  }

  static const _maxStoredPrice = 100000;

  /// Un nom de fichier, jamais un chemin.
  static final _fileName = RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9._-]*$');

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
    quantity,
    options,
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

  /// La même ligne (même lien, sans fragment ni barre finale, et mêmes
  /// précisions normalisées) y était déjà : elle est remplacée à sa place,
  /// sous son ancien identifiant local, avec sa quantité et ses précisions.
  replaced,

  /// La sélection compte déjà [ShoppingSelectionStore.maxItems] articles.
  full,
}

/// Sélection Yadony de la session, calquée sur `shopping_flag.dart` : une
/// seule liste en mémoire, gardée 7 jours sur le téléphone par
/// `ShoppingSelectionVault`, vidée à la déconnexion
/// (`resetShoppingSessionMemory`).
///
/// Ordre d'ajout ; une ligne déjà présente ([ShoppingSelectionItem.lineKey])
/// est remplacée à sa place.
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

  /// Remplace la liste par [items], relus sur le téléphone au lancement
  /// ([maxItems] au plus).
  static void restore(List<ShoppingSelectionItem> items) =>
      _set(items.take(maxItems).toList());

  static void _set(List<ShoppingSelectionItem> items) =>
      _notifier.value = List.unmodifiable(items);

  /// Ajoute [item], ou remplace la ligne de même
  /// [ShoppingSelectionItem.lineKey] à sa place. Une ligne remplacée garde
  /// son ancien [ShoppingSelectionItem.localId] (son image téléchargée est
  /// rangée sous ce nom), sa quantité et ses précisions. [asNewLine] ajoute
  /// toujours une ligne (« Ajouter une autre taille »), sauf sélection
  /// pleine.
  static ShoppingSelectionAdd add(
    ShoppingSelectionItem item, {
    bool asNewLine = false,
  }) {
    final current = items;
    final index = asNewLine
        ? -1
        : current.indexWhere((i) => i.lineKey == item.lineKey);
    if (index >= 0) {
      final kept = current[index];
      _set(
        [...current]
          ..[index] = item.copyWith(
            localId: kept.localId,
            quantity: kept.quantity,
            options: () => kept.options,
          ),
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

  /// Ligne de clé [key] ([ShoppingSelectionItem.lineKey]), nulle si elle
  /// n'y est pas.
  static ShoppingSelectionItem? byLineKey(String key) {
    for (final i in items) {
      if (i.lineKey == key) return i;
    }
    return null;
  }

  /// Lignes de l'article affiché à [page] : celles dont le lien a la même
  /// clé que le lien réel de la page ([shoppingProductLink]), dans l'ordre
  /// d'ajout. Vide si [page] est nulle ou sans lien réel.
  static List<ShoppingSelectionItem> linesForPage(Uri? page) {
    final link = page == null ? null : shoppingProductLink(page);
    if (link == null) return const [];
    final key = shoppingProductLinkKey(link);
    return [
      for (final i in items)
        if (shoppingProductLinkKey(i.productUrl) == key) i,
    ];
  }

  /// Change la quantité et les précisions de la ligne [localId] (et son
  /// nom ou son prix quand ils sont donnés ; [priceAmount] et
  /// [priceCurrency] vont ensemble). Quantité bornée à [1 ; 99], précisions
  /// nettoyées comme un nom et coupées à 120 caractères, vides : nulles.
  ///
  /// Si la ligne prend la clé d'une AUTRE ligne, les deux fusionnent : la
  /// plus ancienne (index le plus bas) est gardée, avec la somme des
  /// quantités (99 au plus) et, si c'est la ligne modifiée, ses nouvelles
  /// précisions (sinon elle reprend le nom saisi si elle est au titre de la
  /// page, et le prix saisi si elle n'en a pas) ; l'autre est retirée et
  /// rendue dans `mergedAway` (son image est à effacer par l'appelant).
  /// Nul si la ligne n'y est plus.
  static ({String keptId, ShoppingSelectionItem? mergedAway})? updateDetails(
    String localId, {
    required int quantity,
    required String? options,
    String? name,
    double? priceAmount,
    String? priceCurrency,
  }) {
    final current = items;
    final index = current.indexWhere((i) => i.localId == localId);
    if (index < 0) return null;
    final cleanOptions = shoppingProductCleanText(
      options,
      max: kShoppingItemOptionsMaxChars,
    );
    final cleanName = name == null ? null : shoppingProductCleanText(name);
    final withPrice = priceAmount != null && priceCurrency != null;
    final updated = current[index].copyWith(
      quantity: _boundedQuantity(quantity),
      options: () => cleanOptions,
      name: cleanName,
      priceAmount: withPrice ? priceAmount : null,
      priceCurrency: withPrice ? priceCurrency : null,
    );
    final other = current.indexWhere(
      (i) => i.localId != localId && i.lineKey == updated.lineKey,
    );
    if (other < 0) {
      _set([...current]..[index] = updated);
      return (keptId: localId, mergedAway: null);
    }
    final editedFirst = index < other;
    final kept = editedFirst ? updated : current[other];
    final away = editedFirst ? current[other] : current[index];
    // Ligne gardée = l'autre, plus ancienne : elle reprend le nom et le prix
    // saisis sur la ligne modifiée quand elle ne les a pas (article au
    // titre de la page, prix non lu), pour ne rien perdre de la saisie.
    final takeName =
        !editedFirst &&
        cleanName != null &&
        kept.source == ShoppingItemSource.title;
    final takePrice = !editedFirst && withPrice && kept.priceAmount == null;
    final merged = kept.copyWith(
      quantity: _boundedQuantity(current[other].quantity + updated.quantity),
      name: takeName ? cleanName : null,
      priceAmount: takePrice ? priceAmount : null,
      priceCurrency: takePrice ? priceCurrency : null,
    );
    _set([
      for (final i in current)
        if (i.localId == kept.localId)
          merged
        else if (i.localId != away.localId)
          i,
    ]);
    return (keptId: kept.localId, mergedAway: away);
  }

  static int _boundedQuantity(int quantity) =>
      quantity.clamp(1, kShoppingItemQuantityMax);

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
}
