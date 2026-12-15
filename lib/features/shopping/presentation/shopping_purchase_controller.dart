import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Valeur de [ShoppingPurchaseController.merchant] pour la boutique « Autre »
/// (nom libre, aucun code).
const String kShoppingOtherMerchant = 'other';

/// Saisie de l'achat en ligne à l'écran 2 de « Faire une demande » : choix
/// « Je l'achète en ligne », boutique, date de livraison prévue, articles de
/// la sélection et capture du panier. La valeur et le contenu restent ceux
/// de l'écran.
///
/// Comme `RecipientSectionController`, il vit dans le `State` de
/// `CreateBidScreen`, créé seulement pour un trajet éligible, et y est disposé
/// dans `dispose()`. La capture passe par un [BidPhotosCubit] dédié : elle est
/// téléversée (`POST /bids/photos`) dès qu'elle est jointe, donc avant
/// l'envoi, et sa clé part dans `cartCaptureKey`.
///
/// Un achat gardé par « Trouver un voyageur » de la vitrine
/// (`ShoppingCartDraftStore`) préremplit la saisie à la création
/// ([applyPendingDraft]) : boutique et articles, dont les images gardées
/// sur le téléphone sont alors téléversées ([maxConcurrentUploads] à la
/// fois, par [BidRepository.uploadBidPhoto]). Chaque ouverture d'une
/// demande préremplie téléverse de nouveau ces images (jusqu'à 20) et
/// compte dans le quota de photos du back (60 envois par 24 h) : trois
/// demandes abandonnées avec 20 articles l'atteignent, les articles partent
/// alors sans image. Le brouillon est vidé une fois la demande partie
/// ([requestSent]) ou quand la demande se ferme sur « J'ai déjà le colis ».
class ShoppingPurchaseController {
  ShoppingPurchaseController({
    required this.capture,
    BidRepository? repository,
    AnalyticsService? analytics,
  }) : _repository = repository,
       _analytics = analytics,
       _captureState = ValueNotifier(capture.state) {
    _captureSub = capture.stream.listen((uploads) {
      _captureState.value = uploads;
    });
  }

  /// Envois d'images d'articles menés en même temps.
  static const maxConcurrentUploads = 3;

  /// Téléversement de la capture du panier (une seule à la fois).
  final BidPhotosCubit capture;

  /// Téléversement des images des articles ; nul (tests d'écran sans
  /// dépôt) : les articles partent sans image.
  final BidRepository? _repository;
  final AnalyticsService? _analytics;

  /// « Je l'achète en ligne » choisi.
  final online = ValueNotifier<bool>(false);

  /// Code de la boutique choisie dans [kShoppingMerchants],
  /// [kShoppingOtherMerchant] pour « Autre », nul tant que rien n'est choisi.
  final merchant = ValueNotifier<String?>(null);

  /// Nom libre de la boutique « Autre ».
  final otherMerchantCtrl = TextEditingController();

  /// Date de livraison prévue chez le voyageur (jour seul).
  final deliveryDate = ValueNotifier<DateTime?>(null);

  final ValueNotifier<List<BidPhotoUpload>> _captureState;
  StreamSubscription<List<BidPhotoUpload>>? _captureSub;

  final _items = ValueNotifier<List<ShoppingSelectionItem>>(const []);

  /// Identifiants locaux des articles dont l'image attend son envoi ou
  /// s'envoie.
  final _pendingImages = ValueNotifier<Set<String>>(const {});

  /// Clés des images téléversées, par identifiant local d'article.
  final _imageKeys = <String, String>{};

  final _captureRequired = ValueNotifier<bool>(false);

  bool _disposed = false;

  /// État du téléversement de la capture, suivi par l'écran.
  ValueListenable<List<BidPhotoUpload>> get captureState => _captureState;

  /// Articles de la sélection qui partent avec la demande, dans l'ordre de
  /// la sélection (copie du brouillon, sans ceux retirés de la demande).
  ValueListenable<List<ShoppingSelectionItem>> get items => _items;

  /// Envois des images d'articles, suivis par l'écran.
  ValueListenable<Set<String>> get pendingImages => _pendingImages;

  /// Des images d'articles s'envoient encore : l'écran 2 attend.
  bool get itemImagesUploading => _pendingImages.value.isNotEmpty;

  /// La capture du panier est exigée même avec des articles
  /// ([requireCapture]).
  ValueListenable<bool> get captureRequired => _captureRequired;

  /// Le back a refusé la demande faute de preuve (422
  /// `shopping-cart-proof-required`) alors que des articles partaient : un
  /// back antérieur à #846 ignore `items`. La capture redevient obligatoire
  /// pour cette demande (cadre orange, « Suivant » bloqué sans elle), sans
  /// quoi la même demande serait refusée en boucle. Les articles restent et
  /// partent avec elle.
  void requireCapture() => _captureRequired.value = true;

  /// Tout ce qui peut changer dans la saisie de l'achat.
  Listenable get listenable => Listenable.merge([
    online,
    merchant,
    otherMerchantCtrl,
    deliveryDate,
    _captureState,
    _items,
    _pendingImages,
    _captureRequired,
  ]);

  /// Capture jointe (dernière), téléversée ou non.
  BidPhotoUpload? get captureUpload => _captureState.value.lastOrNull;

  /// Clé de la capture téléversée, nulle tant qu'elle n'est pas prête.
  String? get captureKey {
    final upload = captureUpload;
    if (upload == null || upload.status != BidPhotoUploadStatus.ready) {
      return null;
    }
    return upload.remoteKey;
  }

  /// Brouillon de panier de la vitrine qui a prérempli la saisie
  /// ([applyPendingDraft]), nul sinon.
  ShoppingCartDraft? _draft;

  /// Boutique de la vitrine absente des puces (servie par le back), venue du
  /// brouillon et posée en « Autre » avec son nom : son code part avec la
  /// demande tant que ce nom n'est pas changé (même code que les mesures de
  /// la vitrine).
  ({String code, String name})? _vitrineMerchant;

  /// Code de la boutique : celui d'une puce, ou celui d'une boutique de la
  /// vitrine venue du brouillon ; nul pour une boutique « Autre » saisie ou
  /// sans choix.
  String? get merchantCode {
    final code = merchant.value;
    if (code == null) return null;
    if (code != kShoppingOtherMerchant) return code;
    final vitrine = _vitrineMerchant;
    if (vitrine == null || otherMerchantCtrl.text.trim() != vitrine.name) {
      return null;
    }
    return vitrine.code;
  }

  /// Préremplit la saisie avec le brouillon d'achat laissé par « Trouver
  /// un voyageur » ([ShoppingCartDraftStore]) : « Je l'achète en ligne », la
  /// boutique et ses articles de la sélection (20 au plus, ceux qui ne
  /// peuvent pas partir écartés), puis lance l'envoi de leurs images. Jamais
  /// de lien de panier : le brouillon n'en porte plus (il menait à l'accueil
  /// du site). Rien sans brouillon. La date, la valeur et la capture restent
  /// à saisir.
  ///
  /// À appeler à la création, pour un trajet éligible seulement : un
  /// brouillon ne s'applique jamais à une demande ordinaire.
  void applyPendingDraft() {
    // Déjà appliqué : jamais un deuxième lot d'envois.
    if (_draft != null) return;
    final draft = ShoppingCartDraftStore.current;
    if (draft == null) return;
    _draft = draft;
    final code = shoppingVitrineAnalyticsCode(draft.merchantCode);
    var name = draft.merchantName?.trim() ?? '';
    if (name.length > kShoppingMerchantNameMaxLength) {
      name = name.substring(0, kShoppingMerchantNameMaxLength).trim();
    }
    if (code != null && kShoppingMerchants.any((m) => m.code == code)) {
      merchant.value = code;
    } else if (name.isNotEmpty) {
      merchant.value = kShoppingOtherMerchant;
      otherMerchantCtrl.text = name;
      if (code != null) _vitrineMerchant = (code: code, name: name);
    }
    final loaded = [
      for (final item in draft.items)
        if (shoppingItemDetailsOf(item) != null) _withCurrentImage(item),
    ].take(ShoppingSelectionStore.maxItems).toList();
    _items.value = List.unmodifiable(loaded);
    // Après les articles : le passage en ligne relit la valeur suggérée.
    online.value = true;
    unawaited(_uploadImages(loaded));
  }

  /// [item] du brouillon avec l'image que la sélection garde maintenant :
  /// le brouillon est une copie figée au moment de « Trouver un voyageur »,
  /// et une image téléchargée juste après n'y est pas. Retiré de la
  /// sélection entre-temps : la copie du brouillon reste (son fichier
  /// effacé ne sera pas envoyé).
  static ShoppingSelectionItem _withCurrentImage(ShoppingSelectionItem item) {
    final path = ShoppingSelectionStore.byLocalId(item.localId)?.localImagePath;
    if (path == null || path == item.localImagePath) return item;
    return item.copyWith(localImagePath: path);
  }

  /// Retire un article de cette demande (il reste dans la sélection).
  void removeItem(String localId) {
    _items.value = List.unmodifiable([
      for (final i in _items.value)
        if (i.localId != localId) i,
    ]);
    _imageKeys.remove(localId);
    if (_pendingImages.value.contains(localId)) {
      _pendingImages.value = {..._pendingImages.value}..remove(localId);
    }
  }

  /// Téléverse les images des articles, [maxConcurrentUploads] à la fois,
  /// dans l'ordre de la sélection.
  Future<void> _uploadImages(List<ShoppingSelectionItem> items) async {
    final repository = _repository;
    final queue = [
      for (final i in items)
        if (i.localImagePath != null) i,
    ];
    if (repository == null || queue.isEmpty) return;
    _pendingImages.value = {for (final i in queue) i.localId};
    var next = 0;
    Future<void> worker() async {
      while (next < queue.length && !_disposed) {
        await _uploadImage(repository, queue[next++]);
      }
    }

    await Future.wait([
      for (var w = 0; w < math.min(maxConcurrentUploads, queue.length); w++)
        worker(),
    ]);
  }

  /// Un échec (quota `photo-upload-quota-exceeded`, réseau, fichier déjà
  /// effacé) laisse l'article sans image : jamais d'exception, la demande
  /// peut partir.
  Future<void> _uploadImage(
    BidRepository repository,
    ShoppingSelectionItem item,
  ) async {
    final id = item.localId;
    try {
      // Retiré de la demande entre-temps : rien à envoyer.
      if (!_pendingImages.value.contains(id)) return;
      // Image effacée du téléphone (« Retirer » de la sélection après
      // « Trouver un voyageur », déconnexion) : l'article part sans elle.
      if (!File(item.localImagePath!).existsSync()) return;
      final key = await repository.uploadBidPhoto(item.localImagePath!);
      if (_disposed) return;
      if (_items.value.any((i) => i.localId == id)) _imageKeys[id] = key;
    } catch (_) {
      if (_disposed) return;
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.shoppingSelectionImageFailed,
          properties: {
            'merchant': ?shoppingVitrineAnalyticsCode(item.merchantCode),
            'reason': 'upload',
          },
        ),
      );
    } finally {
      if (!_disposed && _pendingImages.value.contains(id)) {
        _pendingImages.value = {..._pendingImages.value}..remove(id);
      }
    }
  }

  /// Valeur de la commande à proposer, dans [tripCurrency] : la somme des
  /// quantités × prix des articles (en centimes) quand TOUS ont un prix dans
  /// cette devise, nulle sinon (sans article, un prix manquant ou une autre
  /// devise). Jamais de conversion.
  double? suggestedParcelValue(String tripCurrency) {
    final items = _items.value;
    if (items.isEmpty) return null;
    final currency = tripCurrency.trim().toUpperCase();
    var cents = 0;
    for (final item in items) {
      final details = shoppingItemDetailsOf(item);
      final amount = details?.priceAmount;
      if (amount == null || details!.priceCurrency != currency) return null;
      cents += (amount * 100).round() * details.quantity;
    }
    return cents / 100;
  }

  /// La demande est partie (créée par le serveur) : ses articles quittent la
  /// sélection et leurs images sont effacées du téléphone (leurs clés sont
  /// déjà téléversées) ; ceux retirés de la demande restent dans la
  /// sélection avec leur image. Puis le brouillon qui l'a préremplie est
  /// vidé.
  void requestSent() {
    final sent = _items.value;
    if (sent.isNotEmpty) {
      ShoppingSelectionStore.removeAll([for (final i in sent) i.localId]);
      for (final item in sent) {
        _deleteQuietly(item.localImagePath);
      }
    }
    _captureRequired.value = false;
    _releaseDraft();
  }

  /// Efface une image du téléphone ; jamais d'exception (déjà effacée,
  /// dossier vidé par la déconnexion).
  static void _deleteQuietly(String? path) {
    if (path == null) return;
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Rien à faire : le dossier est vidé à la déconnexion.
    }
  }

  /// Vide le brouillon appliqué, sauf s'il a été remplacé entre-temps (un
  /// autre panier gardé depuis la vitrine).
  void _releaseDraft() {
    final draft = _draft;
    if (draft == null) return;
    _draft = null;
    if (identical(ShoppingCartDraftStore.current, draft)) {
      ShoppingCartDraftStore.clear();
    }
  }

  /// Nom de la boutique envoyé au back, vide tant que rien n'est choisi.
  String get merchantName {
    final code = merchant.value;
    if (code == null) return '';
    if (code == kShoppingOtherMerchant) return otherMerchantCtrl.text.trim();
    for (final known in kShoppingMerchants) {
      if (known.code == code) return known.name;
    }
    return '';
  }

  /// Complète l'instantané du parcours avec l'achat en ligne.
  CreateBidSnapshot applyTo(CreateBidSnapshot snapshot) => snapshot.copyWith(
    isShopping: online.value,
    merchantName: merchantName,
    deliveryDate: deliveryDate.value,
    cartCapturePath: captureUpload?.localPath,
    cartCaptureReady: captureKey != null,
    itemCount: _items.value.length,
    itemImagesUploading: itemImagesUploading,
    captureRequired: _captureRequired.value,
  );

  /// Bloc `shopping` à envoyer. Nul pour un colis ordinaire, et aussi quand
  /// la saisie est incomplète (sans date, sans boutique, ni article ni
  /// capture prête, ou sans capture quand elle est exigée) : l'appelant
  /// n'envoie alors rien plutôt qu'une demande ordinaire par erreur. Les articles partent avec la clé de leur image
  /// quand elle a pu être téléversée.
  ShoppingDetails? details() {
    if (!online.value) return null;
    final date = deliveryDate.value;
    final name = merchantName;
    if (date == null || name.isEmpty) return null;
    final key = captureKey;
    final items = [
      for (final i in _items.value)
        ?shoppingItemDetailsOf(i, imageKey: _imageKeys[i.localId]),
    ];
    if ((items.isEmpty || _captureRequired.value) && key == null) return null;
    return ShoppingDetails(
      merchantCode: merchantCode,
      merchantName: name,
      expectedDeliveryDate: date,
      cartCaptureKey: key,
      items: items,
    );
  }

  /// Saisie de l'achat, pour le garde-fou de sortie de l'écran.
  String get signature => [
    online.value,
    merchant.value ?? '',
    otherMerchantCtrl.text,
    deliveryDate.value?.toIso8601String() ?? '',
    _items.value.map((i) => i.localId).join(','),
    captureUpload?.localId ?? '',
  ].join('|');

  /// Joint [path] comme capture du panier, à la place de la précédente.
  Future<void> attachCapture(String path) async {
    removeCapture();
    await capture.add(path);
  }

  void removeCapture() {
    for (final upload in capture.state) {
      capture.remove(upload.localId);
    }
  }

  /// La demande se ferme. Le brouillon appliqué est vidé si l'expéditeur a
  /// choisi « J'ai déjà le colis » ; gardé s'il abandonne son achat en ligne
  /// sans l'envoyer (il peut choisir un autre voyageur). Un envoi d'image
  /// encore en cours n'écrit plus rien.
  void dispose() {
    _disposed = true;
    if (!online.value) _releaseDraft();
    unawaited(_captureSub?.cancel());
    unawaited(capture.close());
    online.dispose();
    merchant.dispose();
    otherMerchantCtrl.dispose();
    deliveryDate.dispose();
    _captureState.dispose();
    _items.dispose();
    _pendingImages.dispose();
    _captureRequired.dispose();
  }
}
