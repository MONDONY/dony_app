import 'dart:async';

import 'package:dony/features/matching/bloc/bid_photo_upload.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_eligibility.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Valeur de [ShoppingPurchaseController.merchant] pour la boutique « Autre »
/// (nom libre, aucun code).
const String kShoppingOtherMerchant = 'other';

/// Saisie de l'achat en ligne à l'écran 2 de « Faire une demande » : choix
/// « Je l'achète en ligne », boutique, date de livraison prévue, lien et
/// capture du panier. La valeur et le contenu restent ceux de l'écran.
///
/// Comme `RecipientSectionController`, il vit dans le `State` de
/// `CreateBidScreen`, créé seulement pour un trajet éligible, et y est disposé
/// dans `dispose()`. La capture passe par un [BidPhotosCubit] dédié : elle est
/// téléversée (`POST /bids/photos`) dès qu'elle est jointe, donc avant
/// l'envoi, et sa clé part dans `cartCaptureKey`.
///
/// Un panier gardé par « Trouver un voyageur » de la vitrine
/// (`ShoppingCartDraftStore`) préremplit la saisie à la création
/// ([applyPendingDraft]) ; il est vidé une fois la demande partie
/// ([requestSent]) ou quand la demande se ferme sur « J'ai déjà le colis ».
class ShoppingPurchaseController {
  ShoppingPurchaseController({required this.capture})
    : _captureState = ValueNotifier(capture.state) {
    _captureSub = capture.stream.listen((uploads) {
      _captureState.value = uploads;
    });
  }

  /// Téléversement de la capture du panier (une seule à la fois).
  final BidPhotosCubit capture;

  /// « Je l'achète en ligne » choisi.
  final online = ValueNotifier<bool>(false);

  /// Code de la boutique choisie dans [kShoppingMerchants],
  /// [kShoppingOtherMerchant] pour « Autre », nul tant que rien n'est choisi.
  final merchant = ValueNotifier<String?>(null);

  /// Nom libre de la boutique « Autre ».
  final otherMerchantCtrl = TextEditingController();

  /// Date de livraison prévue chez le voyageur (jour seul).
  final deliveryDate = ValueNotifier<DateTime?>(null);

  /// Lien du panier, facultatif.
  final cartUrlCtrl = TextEditingController();

  final ValueNotifier<List<BidPhotoUpload>> _captureState;
  StreamSubscription<List<BidPhotoUpload>>? _captureSub;

  /// État du téléversement de la capture, suivi par l'écran.
  ValueListenable<List<BidPhotoUpload>> get captureState => _captureState;

  /// Tout ce qui peut changer dans la saisie de l'achat.
  Listenable get listenable => Listenable.merge([
    online,
    merchant,
    otherMerchantCtrl,
    deliveryDate,
    cartUrlCtrl,
    _captureState,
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

  /// Préremplit la saisie avec le brouillon de panier laissé par « Trouver
  /// un voyageur » ([ShoppingCartDraftStore]) : « Je l'achète en ligne »,
  /// la boutique et le lien (seulement si le brouillon en a un et qu'il est
  /// recevable par le back ; le champ reste modifiable). Rien sans
  /// brouillon. La date, la valeur et la capture restent à saisir.
  ///
  /// À appeler à la création, pour un trajet éligible seulement : un
  /// brouillon ne s'applique jamais à une demande ordinaire.
  void applyPendingDraft() {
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
    final url = draft.cartUrl?.toString();
    if (url != null && isValidShoppingCartUrl(url)) cartUrlCtrl.text = url;
    online.value = true;
  }

  /// La demande est partie (créée par le serveur) : le brouillon qui l'a
  /// préremplie est vidé.
  void requestSent() => _releaseDraft();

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
    cartUrl: cartUrlCtrl.text,
    cartCapturePath: captureUpload?.localPath,
    cartCaptureReady: captureKey != null,
  );

  /// Bloc `shopping` à envoyer. Nul pour un colis ordinaire, et aussi quand
  /// la saisie est incomplète : l'appelant n'envoie alors rien plutôt qu'une
  /// demande ordinaire par erreur.
  ShoppingDetails? details() {
    if (!online.value) return null;
    final date = deliveryDate.value;
    final key = captureKey;
    final name = merchantName;
    if (date == null || key == null || name.isEmpty) return null;
    final url = cartUrlCtrl.text.trim();
    return ShoppingDetails(
      merchantCode: merchantCode,
      merchantName: name,
      expectedDeliveryDate: date,
      cartUrl: url.isNotEmpty && isValidShoppingCartUrl(url) ? url : null,
      cartCaptureKey: key,
    );
  }

  /// Saisie de l'achat, pour le garde-fou de sortie de l'écran.
  String get signature => [
    online.value,
    merchant.value ?? '',
    otherMerchantCtrl.text,
    deliveryDate.value?.toIso8601String() ?? '',
    cartUrlCtrl.text,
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
  /// sans l'envoyer (il peut choisir un autre voyageur).
  void dispose() {
    if (!online.value) _releaseDraft();
    unawaited(_captureSub?.cancel());
    unawaited(capture.close());
    online.dispose();
    merchant.dispose();
    otherMerchantCtrl.dispose();
    deliveryDate.dispose();
    cartUrlCtrl.dispose();
    _captureState.dispose();
  }
}
