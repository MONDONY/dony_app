import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_currency.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart'
    show isValidShoppingCartUrl;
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
  /// « Article ajouté à votre sélection ».
  added,

  /// « Cet article était déjà dans votre sélection, il est mis à jour ».
  replaced,

  /// « Votre sélection compte déjà 20 articles… ».
  full,

  /// Panier, caisse, paiement, connexion ou compte : « Ouvrez la page d'un
  /// article pour l'ajouter… ».
  notProductPage,

  /// La page porte un champ de carte ou de mot de passe, ou un cadre de
  /// paiement : « Cette page contient un champ de paiement ou de connexion :
  /// elle n'est pas lue… »
  /// (aussi sur une vraie fiche produit qui embarque un cadre Stripe ou
  /// PayPal).
  paymentPage,

  /// « La page vient de changer. Touchez de nouveau le bouton. »
  pageChanged,

  /// « Impossible de lire cet article… ».
  readFailed,

  /// La page ne donne pas les informations de l'article : ajout à la main.
  noInfo,
}

/// État de la sélection Yadony vue depuis un écran.
class ShoppingSelectionState extends Equatable {
  const ShoppingSelectionState({
    this.items = const [],
    this.busy = false,
    this.notice,
    this.manual,
  });

  /// Articles de la sélection (toutes boutiques), dans l'ordre d'ajout.
  final List<ShoppingSelectionItem> items;

  /// Une lecture de fiche produit est en cours.
  final bool busy;

  /// Message du dernier geste, nul au début de chaque geste.
  final ShoppingSelectionNotice? notice;

  /// Lien et titre de la page pour proposer « Ajouter à la main » après le
  /// dernier geste (page sans les informations de l'article, cadre de
  /// paiement, réponse illisible), nul sinon. Effacé au geste suivant.
  final ShoppingProductManual? manual;

  ShoppingSelectionState copyWith({
    List<ShoppingSelectionItem>? items,
    bool? busy,
    ShoppingSelectionNotice? notice,
    ShoppingProductManual? manual,
    bool clearNotice = false,
  }) => ShoppingSelectionState(
    items: items ?? this.items,
    busy: busy ?? this.busy,
    notice: clearNotice ? null : notice ?? this.notice,
    manual: clearNotice ? null : manual ?? this.manual,
  );

  @override
  List<Object?> get props => [items, busy, notice, manual];
}

/// Sélection Yadony vue depuis un écran : ce qu'une lecture de fiche
/// produit ([ShoppingProductReader]) ou un ajout à la main devient dans la
/// sélection ([ShoppingSelectionStore], suivie en direct dans
/// [ShoppingSelectionState.items]), l'image de chaque article, le retrait,
/// le brouillon de « Trouver un voyageur », le message à montrer et les
/// mesures.
///
/// Images : celle d'un article lu sur sa fiche est téléchargée par
/// [ShoppingImageFetcher] (borné : `https`, 5 Mo, 3 redirections, octets
/// vérifiés, 10 s, sans jeton ni cookie) sous l'identifiant local que garde
/// la sélection ; la photo d'un article ajouté à la main y est rangée. Le
/// fichier d'un article retiré est supprimé. Un échec laisse l'article sans
/// image. La mise à jour vise la sélection elle-même : elle aboutit même si
/// l'écran qui l'a lancée est fermé.
///
/// Mesures : `shopping_selection_item_added` (`merchant`, `source`,
/// `with_price`, `with_image`, `count`) pour un nouvel article ;
/// `shopping_selection_read_failed` (`merchant`, `reason` : nom de
/// [ShoppingProductReadFailure], `no_metadata` ou `full`) ;
/// `shopping_selection_image_failed` (`merchant`, `reason` : nom de
/// [ShoppingImageFailure]) ; `shopping_selection_opened` (`count`,
/// `merchants`) ; `shopping_selection_item_removed` (`merchant`, `count`) ;
/// `shopping_find_traveler_tapped` (`merchant`, `items`). `merchant` est le
/// code d'une boutique de la vitrine ([shoppingVitrineAnalyticsCode]),
/// absent pour un autre site. Jamais un nom d'article, une adresse ni un
/// hôte.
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
  /// paiement ou une réponse illisible, le lien et le titre de la page
  /// ([ShoppingProductReader.manualPrefill]) préparent l'ajout à la main.
  /// [siteHost] : voir [addFromRead].
  Future<ShoppingSelectionAdd?> addFromPage(
    ShoppingProductReader reader, {
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
    String? siteHost,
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
    ShoppingProductManual? prefill;
    if (read case ShoppingProductRefused(
      reason: ShoppingProductReadFailure.sensitivePage ||
          ShoppingProductReadFailure.invalidResult,
    )) {
      try {
        prefill = await reader.manualPrefill();
      } catch (_) {
        prefill = null;
      }
    }
    return addFromRead(
      read,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      manualPrefill: prefill,
      siteHost: siteHost,
    );
  }

  /// Ajoute l'article lu ([ShoppingProductFound]) à la sélection, puis
  /// télécharge son image.
  ///
  /// Rend l'issue de l'ajout, ou `null` quand rien n'est ajouté (page
  /// refusée, page sans les informations de l'article, cubit fermé).
  /// [manualPrefill] : lien et titre de la page, proposés pour l'ajout à la
  /// main après un cadre de paiement ou une réponse illisible.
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
    ShoppingProductManual? manualPrefill,
    String? siteHost,
  }) async {
    if (isClosed) return null;
    final shop = read is ShoppingProductFound
        ? _merchantFor(
            read.snapshot.productUrl,
            merchantKey: merchantKey,
            merchantCode: merchantCode,
            merchantName: merchantName,
            siteHost: siteHost,
          )
        : (key: merchantKey, code: merchantCode, name: merchantName);
    final merchant = shoppingVitrineAnalyticsCode(shop.code);
    switch (read) {
      case ShoppingProductRefused(:final reason):
        _logFailed(merchant, reason.name);
        _finish(switch (reason) {
          ShoppingProductReadFailure.blockedPage =>
            ShoppingSelectionNotice.notProductPage,
          ShoppingProductReadFailure.sensitivePage =>
            ShoppingSelectionNotice.paymentPage,
          ShoppingProductReadFailure.pageChanged =>
            ShoppingSelectionNotice.pageChanged,
          ShoppingProductReadFailure.invalidResult =>
            ShoppingSelectionNotice.readFailed,
        }, manual: _offersManual(reason) ? manualPrefill : null);
        return null;
      case ShoppingProductManual():
        _logFailed(merchant, 'no_metadata');
        _finish(ShoppingSelectionNotice.noInfo, manual: read);
        return null;
      case ShoppingProductFound(:final snapshot):
        final now = _clock();
        final item = ShoppingSelectionItem(
          localId: _nextLocalId(now),
          merchantKey: shop.key,
          merchantCode: shop.code,
          merchantName: shop.name,
          name: snapshot.name,
          priceAmount: snapshot.priceAmount,
          priceCurrency: snapshot.priceCurrency,
          productUrl: snapshot.productUrl,
          imageSourceUrl: snapshot.imageUrl,
          source: ShoppingItemSource.page,
          addedAt: now,
        );
        final previous = ShoppingSelectionStore.byLineKey(item.lineKey);
        final result = ShoppingSelectionStore.add(item);
        switch (result) {
          case ShoppingSelectionAdd.added:
            _logAdded(
              merchant,
              ShoppingItemSource.page,
              withPrice: snapshot.priceAmount != null,
              withImage: snapshot.imageUrl != null,
            );
            _finish(ShoppingSelectionNotice.added);
          case ShoppingSelectionAdd.replaced:
            _finish(ShoppingSelectionNotice.replaced);
          case ShoppingSelectionAdd.full:
            _logFailed(merchant, 'full');
            _finish(ShoppingSelectionNotice.full);
            return result;
        }
        // Le remplacement garde l'ancien identifiant : l'image est rangée
        // sous celui que la sélection a gardé.
        final localId = previous?.localId ?? item.localId;
        unawaited(
          _attachImage(
            localId: localId,
            source: snapshot.imageUrl,
            previous: previous,
            merchant: merchant,
          ),
        );
        return result;
    }
  }

  /// « Ajouter l'article à la main » : nom (1 à 200 caractères), lien de
  /// l'article (`https`, sans identifiants ni espace, 500 caractères au
  /// plus ; le fragment est retiré), prix facultatif dans ]0 ; 100 000]
  /// avec sa devise `[A-Z]{3}`, photo facultative ([photoPath], rangée dans
  /// le dossier de la sélection puis effacée de son emplacement d'origine).
  /// Une devise hors des codes ISO 4217 en circulation
  /// ([shoppingIsoCurrency]) laisse l'article sans prix. [siteHost] : voir
  /// [addFromRead].
  ///
  /// Rend l'issue de l'ajout, ou `null` pour une saisie hors de ces bornes
  /// (rien n'est ajouté). La photo est prise en charge dans tous les cas :
  /// rangée, ou effacée si rien n'est ajouté.
  Future<ShoppingSelectionAdd?> addManual({
    required String name,
    required Uri productUrl,
    double? priceAmount,
    String? priceCurrency,
    String? photoPath,
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
    String? siteHost,
  }) async {
    final cleanName = shoppingProductCleanText(name);
    // Lien collé : suivi et session retirés comme pour une page lue
    // (C1) ; un lien que la règle refuse (http, identifiants) reste tel
    // quel pour être refusé plus bas.
    final link = shoppingProductLink(productUrl) ?? productUrl.removeFragment();
    final priceOk = priceAmount == null
        ? priceCurrency == null
        : priceAmount.isFinite &&
              priceAmount > 0 &&
              priceAmount <= kShoppingItemMaxPrice &&
              priceCurrency != null &&
              RegExp(r'^[A-Z]{3}$').hasMatch(priceCurrency);
    if (cleanName == null ||
        !isValidShoppingCartUrl(link.toString()) ||
        !priceOk) {
      if (photoPath != null) await _images.discard(photoPath);
      return null;
    }
    // `RMB`, `NTD` : le back refuserait toute la demande, l'article reste
    // sans prix.
    final currency = priceAmount == null
        ? null
        : shoppingIsoCurrency(priceCurrency);
    final shop = _merchantFor(
      link,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
      siteHost: siteHost,
    );
    final merchant = shoppingVitrineAnalyticsCode(shop.code);
    final now = _clock();
    final item = ShoppingSelectionItem(
      localId: _nextLocalId(now),
      merchantKey: shop.key,
      merchantCode: shop.code,
      merchantName: shop.name,
      name: cleanName,
      priceAmount: currency == null ? null : priceAmount,
      priceCurrency: currency,
      productUrl: link,
      imageSourceUrl: null,
      source: ShoppingItemSource.manual,
      addedAt: now,
    );
    final previous = ShoppingSelectionStore.byLineKey(item.lineKey);
    final result = ShoppingSelectionStore.add(item);
    if (result == ShoppingSelectionAdd.full) {
      _logFailed(merchant, 'full');
      _finish(ShoppingSelectionNotice.full);
      if (photoPath != null) await _images.discard(photoPath);
      return result;
    }
    final localId = previous?.localId ?? item.localId;
    final previousPath = previous?.localImagePath;
    var withImage = false;
    if (photoPath != null) {
      // Un téléchargement de la page encore en cours pour cet article n'est
      // plus le plus récent : il ne remplacera pas la photo choisie.
      final run = ++_imageRunSequence;
      _imageRuns[localId] = run;
      final adopted = await _images.adoptPhoto(photoPath, localId: localId);
      if (_imageRuns[localId] == run) _imageRuns.remove(localId);
      await _images.discard(photoPath);
      if (adopted case ShoppingImageFetched(:final path)) {
        withImage = _setImage(localId, path);
        if (withImage && previousPath != null && previousPath != path) {
          await _images.discard(previousPath);
        } else if (!withImage) {
          await _images.discard(path);
        }
      }
    } else if (previousPath != null) {
      // Sans nouvelle photo, l'article remplacé garde la sienne.
      _setImage(localId, previousPath);
    }
    if (result == ShoppingSelectionAdd.added) {
      _logAdded(
        merchant,
        ShoppingItemSource.manual,
        withPrice: item.priceAmount != null,
        withImage: withImage,
      );
    }
    _finish(
      result == ShoppingSelectionAdd.added
          ? ShoppingSelectionNotice.added
          : ShoppingSelectionNotice.replaced,
    );
    return result;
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

  /// Photo choisie pour un ajout à la main qui n'a pas eu lieu (feuille
  /// fermée) : effacée.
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

  /// « Trouver un voyageur » de « Ma sélection » : l'achat est gardé en
  /// brouillon avec les articles de la boutique [merchantKey]
  /// ([ShoppingCartDraftStore], à la place d'un brouillon précédent), puis
  /// le geste est mesuré (`merchant`, `items`). Le code et le nom de la
  /// boutique viennent de ses articles ; un autre site n'a ni l'un ni
  /// l'autre.
  void findTraveler(String merchantKey) {
    final items = ShoppingSelectionStore.forMerchant(merchantKey);
    final first = items.isEmpty ? null : items.first;
    final code = shoppingVitrineAnalyticsCode(first?.merchantCode);
    ShoppingCartDraftStore.set(
      ShoppingCartDraft(
        merchantKey: merchantKey,
        merchantCode: code,
        merchantName: code == null ? null : first?.merchantName,
        items: items,
        createdAt: _clock(),
      ),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingFindTravelerTapped,
        properties: {'merchant': ?code, 'items': items.length},
      ),
    );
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
  /// site ([siteHost], `shoppingIsSameSite` : même hôte, sous-domaine, ou
  /// sous-domaine du même domaine parent, `m.shein.com` sur
  /// `fr.shein.com`) ou si [siteHost] est nul ; sinon un « Autre site » sous
  /// l'hôte affiché de l'article (code nul, clé et nom = hôte), que les
  /// mesures ne portent jamais.
  static ({String key, String? code, String name}) _merchantFor(
    Uri productUrl, {
    required String merchantKey,
    required String? merchantCode,
    required String merchantName,
    required String? siteHost,
  }) {
    if (siteHost == null ||
        siteHost.isEmpty ||
        shoppingIsSameSite(productUrl.host, siteHost)) {
      return (key: merchantKey, code: merchantCode, name: merchantName);
    }
    final host = shoppingSiteDisplayHost(productUrl.host);
    return (key: host, code: null, name: host);
  }

  /// Un cadre de paiement ou une réponse illisible laissent proposer
  /// l'ajout à la main ; un panier, une page changée, non.
  static bool _offersManual(ShoppingProductReadFailure reason) =>
      reason == ShoppingProductReadFailure.sensitivePage ||
      reason == ShoppingProductReadFailure.invalidResult;

  void _finish(
    ShoppingSelectionNotice notice, {
    ShoppingProductManual? manual,
  }) {
    if (isClosed) return;
    emit(
      ShoppingSelectionState(
        items: ShoppingSelectionStore.items,
        notice: notice,
        manual: manual,
      ),
    );
  }

  void _logAdded(
    String? merchant,
    ShoppingItemSource source, {
    required bool withPrice,
    required bool withImage,
  }) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionItemAdded,
        properties: {
          'merchant': ?merchant,
          'source': source.name,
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
