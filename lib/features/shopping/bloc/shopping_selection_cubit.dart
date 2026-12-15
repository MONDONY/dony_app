import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_currency.dart';
import 'package:dony/features/shopping/domain/shopping_product_link.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:dony/features/shopping/presentation/shopping_site_controller.dart'
    show shoppingSiteDisplayHost;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Message à montrer après un geste sur la sélection.
enum ShoppingSelectionNotice {
  /// Nouvel article : la feuille de précisions s'ouvre, titrée « Ajouté à
  /// votre sélection » (aucun message en bas, caché sous la feuille).
  added,

  /// L'article était déjà dans la sélection, il est mis à jour : la feuille
  /// de précisions s'ouvre, titrée « Précisions de l'article ».
  replaced,

  /// « Votre sélection compte déjà 20 articles… ».
  full,

  /// Panier, caisse, paiement, connexion ou compte : « Ouvrez la page d'un
  /// article pour l'ajouter… ».
  notProductPage,

  /// Résultats de recherche, liste ou catégorie : « Ouvrez la fiche d'un
  /// article pour l'ajouter. » (recette du 15/12, E1).
  listingPage,

  /// « La page vient de changer. Touchez de nouveau le bouton. »
  pageChanged,

  /// L'adresse de la page ne se lit pas : rien n'est ajouté.
  readFailed,

  /// Des précisions ont rendu une ligne identique à une autre : les deux ne
  /// font plus qu'une, quantités additionnées.
  merged,
}

/// État de la sélection Yadony vue depuis un écran.
class ShoppingSelectionState extends Equatable {
  const ShoppingSelectionState({
    this.items = const [],
    this.busy = false,
    this.notice,
    this.addedLocalId,
  });

  /// Articles de la sélection (toutes boutiques), dans l'ordre d'ajout.
  final List<ShoppingSelectionItem> items;

  /// Une lecture de fiche produit est en cours.
  final bool busy;

  /// Message du dernier geste, nul au début de chaque geste.
  final ShoppingSelectionNotice? notice;

  /// Ligne gardée par le dernier ajout ([ShoppingSelectionNotice.added] ou
  /// [ShoppingSelectionNotice.replaced]) : la feuille de précisions s'ouvre
  /// sur elle. Nul sinon, effacé au geste suivant. Identifiant local
  /// seulement, jamais un nom ni une adresse.
  final String? addedLocalId;

  ShoppingSelectionState copyWith({
    List<ShoppingSelectionItem>? items,
    bool? busy,
    ShoppingSelectionNotice? notice,
    bool clearNotice = false,
  }) => ShoppingSelectionState(
    items: items ?? this.items,
    busy: busy ?? this.busy,
    notice: clearNotice ? null : notice ?? this.notice,
    addedLocalId: clearNotice ? null : addedLocalId,
  );

  @override
  List<Object?> get props => [items, busy, notice, addedLocalId];
}

/// Sélection Yadony vue depuis un écran : ce qu'une lecture de fiche
/// produit ([ShoppingProductReader]) devient dans la sélection
/// ([ShoppingSelectionStore], suivie en direct dans
/// [ShoppingSelectionState.items]), les précisions de chaque ligne
/// (quantité, taille, couleur), l'image de chaque article, le retrait, le
/// brouillon de « Trouver un voyageur », le message à montrer et les
/// mesures.
///
/// L'ajout réussit toujours sur une page d'article (C3, lot 2c) : fiche lue,
/// article complet ; page sans données produit, cadre de paiement ou
/// réponse illisible, article au titre de la page (au nom de la boutique
/// s'il est vide), lien réel, sans prix ni image
/// ([ShoppingItemSource.title]). Restent refusés : panier, caisse,
/// paiement, connexion, compte, page qui change pendant la lecture,
/// sélection pleine, adresse illisible.
///
/// Images : celle d'un article lu sur sa fiche est téléchargée par
/// [ShoppingImageFetcher] (borné : `https`, 5 Mo, 3 redirections, octets
/// vérifiés, 10 s, sans jeton ni cookie) sous l'identifiant local que garde
/// la sélection ; la photo jointe dans la feuille de précisions y est
/// rangée. Le fichier d'un article retiré, ou d'une ligne fondue dans une
/// autre, est supprimé. Un échec laisse l'article sans image. La mise à
/// jour vise la sélection elle-même : elle aboutit même si l'écran qui l'a
/// lancée est fermé.
///
/// Mesures : `shopping_selection_item_added` (`merchant`, `source`, `read`
/// pour un article au titre de la page, `variant`, `with_price`,
/// `with_image`, `count`) pour une nouvelle ligne ;
/// `shopping_selection_read_failed` (`merchant`, `reason` : `blockedPage`,
/// `pageChanged`, `invalidResult` ou `full`) ;
/// `shopping_selection_details_saved` (`merchant`, `quantity`,
/// `with_options`, `with_price`, `merged`) ;
/// `shopping_selection_details_skipped` (`merchant`, `merged`) ;
/// `shopping_selection_image_failed` (`merchant`, `reason` : nom de
/// [ShoppingImageFailure]) ; `shopping_selection_opened` (`count`,
/// `merchants`) ; `shopping_selection_item_removed` (`merchant`, `count`) ;
/// `shopping_selection_merchant_switched` (`merchant`, `count`) ;
/// `shopping_find_traveler_tapped` (`merchant`, `items`, `surface`).
/// `merchant` est le code d'une boutique de la vitrine ([shoppingVitrineAnalyticsCode]),
/// absent pour un autre site. Jamais un nom d'article, des précisions, une
/// adresse ni un hôte.
class ShoppingSelectionCubit extends Cubit<ShoppingSelectionState> {
  ShoppingSelectionCubit(
    this._analytics,
    this._images, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(ShoppingSelectionState(items: ShoppingSelectionStore.items)) {
    ShoppingSelectionStore.listenable.addListener(_onStoreChanged);
  }

  final AnalyticsService _analytics;
  final ShoppingImageFetcher _images;
  final DateTime Function() _clock;

  /// Numéro de l'article suivant : avec l'heure, un identifiant local
  /// unique pour la session.
  static int _sequence = 0;

  /// Dernier téléchargement lancé pour chaque identifiant local : seul le
  /// plus récent décide de l'image (un article remplacé deux fois de suite).
  /// Partagé entre les écrans : la sélection l'est aussi.
  static final Map<String, int> _imageRuns = {};
  static int _imageRunSequence = 0;

  void _onStoreChanged() {
    if (isClosed) return;
    emit(state.copyWith(items: ShoppingSelectionStore.items));
  }

  /// Lit la page par [reader] puis l'ajoute ([addFromRead]). Un second
  /// appui pendant la lecture est ignoré (`null`). Après un cadre de
  /// paiement ou une réponse illisible, le lien réel et le titre de la page
  /// ([ShoppingProductReader.manualPrefill], sans script) donnent un
  /// article au titre de la page : ce repli n'écarte pas une fiche produit
  /// dotée d'un module de paiement intégré, mais `manualPrefill` rend nul sous
  /// un chemin de panier, de caisse, de connexion, de compte ou de mot de
  /// passe, et rien n'est alors ajouté. [siteHost], [asNewLine] : voir
  /// [addFromRead].
  Future<ShoppingSelectionAdd?> addFromPage(
    ShoppingProductReader reader, {
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
    String? siteHost,
    bool asNewLine = false,
  }) async {
    if (isClosed || state.busy) return null;
    emit(state.copyWith(busy: true, clearNotice: true));
    ShoppingProductRead read;
    try {
      read = await reader.read();
    } catch (_) {
      // Le lecteur ne lève pas ; par sûreté, une lecture ratée.
      read = const ShoppingProductRefused(
        ShoppingProductReadFailure.invalidResult,
      );
    }
    ShoppingProductManual? fallback;
    if (read case ShoppingProductRefused(
      reason: ShoppingProductReadFailure.sensitivePage ||
          ShoppingProductReadFailure.invalidResult,
    )) {
      try {
        fallback = await reader.manualPrefill();
      } catch (_) {
        fallback = null;
      }
    }
    return addFromRead(
      read,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      fallback: fallback,
      siteHost: siteHost,
      asNewLine: asNewLine,
    );
  }

  /// Ajoute l'article lu à la sélection, puis télécharge son image.
  ///
  /// - [ShoppingProductFound] : article complet ([ShoppingItemSource.page]) ;
  /// - [ShoppingProductManual] (pas de données produit), ou
  ///   `sensitivePage` / `invalidResult` avec un [fallback] (lien réel et
  ///   titre de la page) : article au titre de la page, au nom de la
  ///   boutique s'il est vide ([ShoppingItemSource.title]), sans prix ni
  ///   image ;
  /// - `blockedPage` : [ShoppingSelectionNotice.notProductPage] ;
  ///   `listingPage` : [ShoppingSelectionNotice.listingPage] ;
  ///   `pageChanged` : [ShoppingSelectionNotice.pageChanged] ; sans
  ///   [fallback] (adresse illisible) : [ShoppingSelectionNotice.readFailed].
  ///
  /// Sans [asNewLine], une page déjà dans la sélection (même lien réel,
  /// `ShoppingSelectionStore.linesForPage`, quelles que soient ses
  /// précisions) ne crée JAMAIS de ligne : sa première ligne est mise à
  /// jour, avec sa quantité et ses précisions (un article au titre de la
  /// page ne remplace rien : la ligne gardée vaut mieux qu'un titre). Avec
  /// [asNewLine] (« Ajouter une autre taille »), une nouvelle ligne, avec sa
  /// propre image.
  ///
  /// Rend l'issue de l'ajout, ou `null` quand rien n'est ajouté.
  ///
  /// [siteHost] : hôte du site ouvert dans l'app. Un article d'un autre site
  /// (l'expéditeur a suivi un lien vers une autre boutique) n'est jamais
  /// rangé sous la boutique ouverte : il devient un « Autre site » sous
  /// l'hôte de l'article ([_merchantFor]).
  Future<ShoppingSelectionAdd?> addFromRead(
    ShoppingProductRead read, {
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
    ShoppingProductManual? fallback,
    String? siteHost,
    bool asNewLine = false,
  }) async {
    if (isClosed) return null;
    final ShoppingProductSnapshot? snapshot;
    final ShoppingProductManual? titled;
    final String? readReason;
    switch (read) {
      case ShoppingProductFound():
        snapshot = read.snapshot;
        titled = null;
        readReason = null;
      case ShoppingProductManual():
        snapshot = null;
        titled = read;
        readReason = 'no_metadata';
      case ShoppingProductRefused(:final reason)
          when fallback != null &&
              (reason == ShoppingProductReadFailure.sensitivePage ||
                  reason == ShoppingProductReadFailure.invalidResult):
        snapshot = null;
        titled = fallback;
        readReason = reason.name;
      case ShoppingProductRefused(:final reason):
        final merchant = shoppingVitrineAnalyticsCode(merchantCode);
        final (notice, logged) = switch (reason) {
          ShoppingProductReadFailure.blockedPage => (
            ShoppingSelectionNotice.notProductPage,
            reason.name,
          ),
          ShoppingProductReadFailure.listingPage => (
            ShoppingSelectionNotice.listingPage,
            reason.name,
          ),
          ShoppingProductReadFailure.pageChanged => (
            ShoppingSelectionNotice.pageChanged,
            reason.name,
          ),
          // Cadre de paiement ou réponse illisible sans adresse lisible :
          // rien à ajouter.
          ShoppingProductReadFailure.sensitivePage ||
          ShoppingProductReadFailure.invalidResult => (
            ShoppingSelectionNotice.readFailed,
            ShoppingProductReadFailure.invalidResult.name,
          ),
        };
        _logFailed(merchant, logged);
        _finish(notice);
        return null;
    }
    final link = snapshot?.productUrl ?? titled!.productUrl;
    final shop = _merchantFor(
      link,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      siteHost: siteHost,
    );
    final merchant = shoppingVitrineAnalyticsCode(shop.code);
    final now = _clock();
    final source = snapshot != null
        ? ShoppingItemSource.page
        : ShoppingItemSource.title;
    var item = ShoppingSelectionItem(
      localId: _nextLocalId(now),
      merchantKey: shop.key,
      merchantCode: shop.code,
      merchantName: shop.name,
      name:
          snapshot?.name ??
          shoppingProductCleanText(titled!.title) ??
          shoppingProductCleanText(shop.name) ??
          shop.name,
      priceAmount: snapshot?.priceAmount,
      priceCurrency: snapshot?.priceCurrency,
      productUrl: link,
      imageSourceUrl: snapshot?.imageUrl,
      source: source,
      addedAt: now,
    );
    final previous = asNewLine ? null : _firstLineOf(link);
    if (previous != null) {
      if (snapshot == null) {
        // La ligne déjà là vaut mieux qu'un titre : rien ne change.
        _finish(ShoppingSelectionNotice.replaced, localId: previous.localId);
        return ShoppingSelectionAdd.replaced;
      }
      // Même clé que la ligne gardée : elle est remplacée à sa place. Une
      // fiche relue sans prix ne fait pas perdre celui de la ligne.
      item = item.copyWith(options: () => previous.options);
      if (item.priceAmount == null && previous.priceAmount != null) {
        item = item.copyWith(
          priceAmount: previous.priceAmount,
          priceCurrency: previous.priceCurrency,
        );
      }
    }
    // Ligne que le store remplacerait : celle trouvée par le lien, sinon
    // celle de même clé (repli : jamais d'identifiant inventé).
    final replaced =
        previous ??
        (asNewLine ? null : ShoppingSelectionStore.byLineKey(item.lineKey));
    final result = ShoppingSelectionStore.add(item, asNewLine: asNewLine);
    final keptId = result == ShoppingSelectionAdd.replaced
        ? replaced?.localId ?? item.localId
        : item.localId;
    switch (result) {
      case ShoppingSelectionAdd.added:
        _logAdded(
          merchant,
          source,
          read: readReason,
          variant: asNewLine,
          withPrice: item.priceAmount != null,
          withImage: item.imageSourceUrl != null,
        );
        _finish(ShoppingSelectionNotice.added, localId: item.localId);
      case ShoppingSelectionAdd.replaced:
        _finish(ShoppingSelectionNotice.replaced, localId: keptId);
      case ShoppingSelectionAdd.full:
        _logFailed(merchant, 'full');
        _finish(ShoppingSelectionNotice.full);
        return result;
    }
    // Le remplacement garde l'ancien identifiant : l'image est rangée sous
    // celui que la sélection a gardé.
    unawaited(
      _attachImage(
        localId: keptId,
        source: item.imageSourceUrl,
        previous: result == ShoppingSelectionAdd.replaced ? replaced : null,
        merchant: merchant,
      ),
    );
    return result;
  }

  /// Première ligne de la sélection pour le lien [link] : même lien réel
  /// (`ShoppingSelectionStore.linesForPage`), à défaut même lien
  /// comparable (lien trop long pour être nettoyé).
  static ShoppingSelectionItem? _firstLineOf(Uri link) {
    final lines = ShoppingSelectionStore.linesForPage(link);
    if (lines.isNotEmpty) return lines.first;
    final key = shoppingProductLinkKey(link);
    for (final i in ShoppingSelectionStore.items) {
      if (shoppingProductLinkKey(i.productUrl) == key) return i;
    }
    return null;
  }

  /// « Valider » de la feuille de précisions : quantité (1 à 99),
  /// précisions (120 caractères au plus, vides : aucune), nom (article au
  /// titre de la page), prix et devise (seulement s'ils sont recevables :
  /// ]0 ; 100 000] et code ISO 4217 en circulation, [shoppingIsoCurrency]),
  /// photo ([photoPath], rangée dans le dossier de la sélection puis effacée
  /// de son emplacement d'origine).
  ///
  /// Des précisions qui rendent la ligne identique à une autre fondent les
  /// deux (`ShoppingSelectionStore.updateDetails`) : l'image de la ligne
  /// fondue est effacée (ou reprise par la ligne gardée qui n'en a pas), et
  /// le message [ShoppingSelectionNotice.merged] est posé. Rend vrai s'il y
  /// a eu fusion. Ligne déjà retirée : rien, la photo est effacée.
  Future<bool> updateDetails(
    String localId, {
    required int quantity,
    required String? options,
    String? name,
    double? priceAmount,
    String? priceCurrency,
    String? photoPath,
  }) async {
    final currency = shoppingIsoCurrency(priceCurrency);
    final priceOk =
        priceAmount != null &&
        priceAmount.isFinite &&
        priceAmount > 0 &&
        priceAmount <= kShoppingItemMaxPrice &&
        currency != null;
    final outcome = ShoppingSelectionStore.updateDetails(
      localId,
      quantity: quantity,
      options: options,
      name: name,
      priceAmount: priceOk ? priceAmount : null,
      priceCurrency: priceOk ? currency : null,
    );
    if (outcome == null) {
      if (photoPath != null) await _images.discard(photoPath);
      return false;
    }
    final keptId = outcome.keptId;
    if (photoPath != null) await _adoptPhoto(keptId, photoPath);
    await _settleMerged(keptId, outcome.mergedAway);
    final merged = outcome.mergedAway != null;
    final kept = ShoppingSelectionStore.byLocalId(keptId);
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionDetailsSaved,
        properties: {
          'merchant': ?shoppingVitrineAnalyticsCode(kept?.merchantCode),
          'quantity': kept?.quantity ?? quantity,
          'with_options': kept?.options != null,
          'with_price': kept?.priceAmount != null,
          'merged': merged,
        },
      ),
    );
    if (merged) _finish(ShoppingSelectionNotice.merged);
    return merged;
  }

  /// Feuille de précisions fermée sans « Valider » (« Passer », glissement,
  /// retour) : la ligne garde ses valeurs, mais une ligne identique à une
  /// autre (« Ajouter une autre taille » puis « Passer ») fond dans
  /// celle-ci, quantités additionnées. Rend vrai s'il y a eu fusion.
  Future<bool> detailsSkipped(String localId) async {
    final item = ShoppingSelectionStore.byLocalId(localId);
    if (item == null) return false;
    final outcome = ShoppingSelectionStore.updateDetails(
      localId,
      quantity: item.quantity,
      options: item.options,
    );
    if (outcome == null) return false;
    await _settleMerged(outcome.keptId, outcome.mergedAway);
    final merged = outcome.mergedAway != null;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionDetailsSkipped,
        properties: {
          'merchant': ?shoppingVitrineAnalyticsCode(item.merchantCode),
          'merged': merged,
        },
      ),
    );
    if (merged) _finish(ShoppingSelectionNotice.merged);
    return merged;
  }

  /// Photo [photoPath] rangée sous [localId] : un téléchargement de la page
  /// encore en cours pour cette ligne n'est plus le plus récent et ne la
  /// remplacera pas ; l'ancienne image de la ligne est effacée.
  Future<void> _adoptPhoto(String localId, String photoPath) async {
    final run = ++_imageRunSequence;
    _imageRuns[localId] = run;
    final adopted = await _images.adoptPhoto(photoPath, localId: localId);
    if (_imageRuns[localId] == run) _imageRuns.remove(localId);
    await _images.discard(photoPath);
    if (adopted case ShoppingImageFetched(:final path)) {
      final previousPath = ShoppingSelectionStore.byLocalId(
        localId,
      )?.localImagePath;
      final kept = _setImage(localId, path);
      if (kept && previousPath != null && previousPath != path) {
        await _images.discard(previousPath);
      } else if (!kept) {
        await _images.discard(path);
      }
    }
  }

  /// Image de la ligne [away] fondue dans [keptId] : reprise par la ligne
  /// gardée si elle n'en a pas, sinon effacée (jamais celle de la ligne
  /// gardée).
  Future<void> _settleMerged(String keptId, ShoppingSelectionItem? away) async {
    final awayPath = away?.localImagePath;
    if (away == null || awayPath == null) return;
    final kept = ShoppingSelectionStore.byLocalId(keptId);
    if (kept != null && kept.localImagePath == null) {
      _setImage(keptId, awayPath);
      return;
    }
    if (kept?.localImagePath != awayPath) await _images.discard(awayPath);
  }

  /// Retire l'article [localId] de la sélection et supprime son image.
  /// Rien s'il n'y est plus.
  Future<void> remove(String localId) async {
    final item = ShoppingSelectionStore.byLocalId(localId);
    if (item == null) return;
    ShoppingSelectionStore.remove(localId);
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionItemRemoved,
        properties: {
          'merchant': ?shoppingVitrineAnalyticsCode(item.merchantCode),
          'count': ShoppingSelectionStore.items.length,
        },
      ),
    );
    final path = item.localImagePath;
    if (path != null) await _images.discard(path);
  }

  /// Photo choisie dans la feuille de précisions puis abandonnée (feuille
  /// fermée sans « Valider », photo remplacée) : effacée.
  Future<void> discardPhoto(String path) => _images.discard(path);

  /// « Ma sélection » ouverte : nombre d'articles et de boutiques, jamais
  /// leurs noms.
  void selectionOpened() {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionOpened,
        properties: {
          'count': ShoppingSelectionStore.items.length,
          'merchants': ShoppingSelectionStore.merchantKeys.length,
        },
      ),
    );
  }

  /// Boutique touchée dans « Continuer vos achats » : mesure le code de la
  /// boutique de la vitrine ([merchantCode], passé par
  /// [shoppingVitrineAnalyticsCode]) et le nombre d'articles, jamais son nom
  /// ni son adresse. La sélection, globale, n'est pas touchée.
  void merchantSwitched(String merchantCode) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionMerchantSwitched,
        properties: {
          'merchant': ?shoppingVitrineAnalyticsCode(merchantCode),
          'count': ShoppingSelectionStore.items.length,
        },
      ),
    );
  }

  /// « Trouver un voyageur » de « Ma sélection » ([surface] `sheet`) ou de
  /// « En cours » de la vitrine (`home`) : l'achat est mis en brouillon avec
  /// les articles de la boutique [merchantKey], puis le geste est mesuré
  /// (`merchant`, `items`, `surface`). Le code et le nom de la
  /// boutique viennent de sa première ligne ; sans article, de la boutique
  /// du site ouvert ([siteMerchantCode], [siteMerchantName], seulement si
  /// [merchantKey] est la sienne : la capture du panier reste la preuve).
  /// Le code passe par [shoppingVitrineAnalyticsCode] ; un autre site n'a
  /// ni code ni nom. Rend le brouillon posé, que « Voyageurs pour votre
  /// commande » reçoit en `extra`.
  ShoppingCartDraft findTraveler(
    String merchantKey, {
    String? siteMerchantCode,
    String? siteMerchantName,
    String surface = 'sheet',
  }) {
    final items = ShoppingSelectionStore.forMerchant(merchantKey);
    final first = items.isEmpty ? null : items.first;
    final code = shoppingVitrineAnalyticsCode(
      first == null ? siteMerchantCode : first.merchantCode,
    );
    final name = first == null ? siteMerchantName : first.merchantName;
    final draft = ShoppingCartDraft(
      merchantKey: merchantKey,
      merchantCode: code,
      merchantName: code == null ? null : name,
      items: items,
      createdAt: _clock(),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingFindTravelerTapped,
        properties: {
          'merchant': ?code,
          'items': items.length,
          'surface': surface,
        },
      ),
    );
    return draft;
  }

  /// Image de l'article [localId] lu sur sa fiche : celle déjà téléchargée
  /// est gardée si l'adresse n'a pas changé ; sinon [source] est téléchargée
  /// (l'ancienne image reste affichée en attendant, puis son fichier est
  /// supprimé). Un article retiré ou une sélection vidée entre-temps (autre
  /// compte) : le fichier téléchargé est supprimé.
  Future<void> _attachImage({
    required String localId,
    required Uri? source,
    required ShoppingSelectionItem? previous,
    required String? merchant,
  }) async {
    final previousPath = previous?.localImagePath;
    if (previousPath != null) _setImage(localId, previousPath);
    if (source == null) return;
    if (previousPath != null && previous?.imageSourceUrl == source) return;

    final run = ++_imageRunSequence;
    _imageRuns[localId] = run;
    ShoppingImageFetch result;
    try {
      result = await _images.fetch(source, localId: localId);
    } catch (_) {
      // Le téléchargeur ne lève pas ; par sûreté, l'article reste sans image.
      result = const ShoppingImageFetchFailed(ShoppingImageFailure.network);
    }
    final latest = _imageRuns[localId] == run;
    if (latest) _imageRuns.remove(localId);
    switch (result) {
      case ShoppingImageFetched(:final path):
        final current = ShoppingSelectionStore.byLocalId(localId);
        if (current == null) {
          await _images.discard(path);
          return;
        }
        // Un téléchargement plus récent du même article décide. Son fichier
        // peut porter le même nom : rien n'est supprimé ici, le dossier de
        // la sélection est vidé à la déconnexion.
        if (!latest) return;
        final old = current.localImagePath;
        _setImage(localId, path);
        if (old != null && old != path) await _images.discard(old);
      case ShoppingImageFetchFailed(:final reason):
        if (!latest || ShoppingSelectionStore.byLocalId(localId) == null) {
          return;
        }
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.shoppingSelectionImageFailed,
            properties: {'merchant': ?merchant, 'reason': reason.name},
          ),
        );
    }
  }

  /// Pose [path] comme image de l'article [localId] ; faux s'il n'est plus
  /// dans la sélection.
  static bool _setImage(String localId, String path) {
    final current = ShoppingSelectionStore.byLocalId(localId);
    if (current == null) return false;
    if (current.localImagePath != path) {
      ShoppingSelectionStore.update(current.copyWith(localImagePath: path));
    }
    return true;
  }

  static String _nextLocalId(DateTime now) =>
      '${now.microsecondsSinceEpoch}-${_sequence++}';

  /// Boutique d'un article de lien [productUrl] : celle du site ouvert
  /// ([merchantKey], [merchantCode], [merchantName]) si l'article est sur ce
  /// site ([siteHost], `shoppingIsOnOpenSite`, même règle que la ligne au
  /// cadenas : boutique de la vitrine ([merchantCode] posé), son domaine
  /// entier, `m.shein.com` sur `fr.shein.com` ; « Autre site », même hôte ou
  /// sous-domaine de l'un ou l'autre seulement, jamais
  /// `attaque.myshopify.com` sur `maboutique.myshopify.com`) ou si
  /// [siteHost] est nul ; sinon un « Autre site » sous l'hôte affiché de
  /// l'article (code nul, clé et nom = hôte), que les mesures ne portent
  /// jamais.
  static ({String key, String? code, String name}) _merchantFor(
    Uri productUrl, {
    required String merchantKey,
    required String? merchantCode,
    required String merchantName,
    required String? siteHost,
  }) {
    if (siteHost == null ||
        siteHost.isEmpty ||
        shoppingIsOnOpenSite(
          productUrl.host,
          siteHost,
          vitrine: merchantCode != null,
        )) {
      return (key: merchantKey, code: merchantCode, name: merchantName);
    }
    final host = shoppingSiteDisplayHost(productUrl.host);
    return (key: host, code: null, name: host);
  }

  void _finish(ShoppingSelectionNotice notice, {String? localId}) {
    if (isClosed) return;
    emit(
      ShoppingSelectionState(
        items: ShoppingSelectionStore.items,
        notice: notice,
        addedLocalId: localId,
      ),
    );
  }

  void _logAdded(
    String? merchant,
    ShoppingItemSource source, {
    required String? read,
    required bool variant,
    required bool withPrice,
    required bool withImage,
  }) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionItemAdded,
        properties: {
          'merchant': ?merchant,
          'source': source.name,
          'read': ?read,
          'variant': variant,
          'with_price': withPrice,
          'with_image': withImage,
          'count': ShoppingSelectionStore.items.length,
        },
      ),
    );
  }

  void _logFailed(String? merchant, String reason) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionReadFailed,
        properties: {'merchant': ?merchant, 'reason': reason},
      ),
    );
  }

  @override
  Future<void> close() {
    ShoppingSelectionStore.listenable.removeListener(_onStoreChanged);
    return super.close();
  }
}
