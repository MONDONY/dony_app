import 'package:flutter/foundation.dart';

/// Les quatre écrans plein écran de la demande de kilos. `index + 1` est le
/// numéro d'étape annoncé au lecteur d'écran et envoyé à l'analytics.
enum CreateBidStep { weight, parcel, recipient, summary }

/// Champ qu'un écran peut signaler comme manquant, dans l'ordre d'affichage.
enum CreateBidField {
  // Écran 1 : poids et prix
  weight,
  gridItems,
  proposalPrice,
  // Écran 2 : colis (achat en ligne : boutique, contenu, valeur, date de
  // livraison et preuve du panier, sans photo du colis)
  photo,
  photoUploading,
  merchant,
  content,
  otherContent,
  deliveryDate,
  // Ni article de la sélection ni capture du panier prête (D2, lot 2b).
  cartProof,
  // Photos des articles de la sélection encore en cours d'envoi.
  itemImagesUploading,
  gridSuggestion,
  // Écran 3 : destinataire et valeur
  recipientAccount,
  recipientName,
  recipientPhone,
  recipientPhoneInvalid,
  parcelValue,
  customs,
}

/// Valeur sentinelle de [CreateBidSnapshot.copyWith] : distingue « champ
/// omis » (on garde la valeur) de « null explicite » (on efface la valeur).
const Object _keep = Object();

/// Photographie immuable de ce que l'utilisateur a saisi dans le parcours.
/// Aucune dépendance à l'UI : le widget la construit, [missingFieldsFor] la lit.
@immutable
class CreateBidSnapshot {
  const CreateBidSnapshot({
    required this.kgPricing,
    required this.gridOnly,
    required this.negotiation,
    required this.weightKg,
    required this.hasGridItems,
    required this.hasCustomItems,
    required this.proposalPrice,
    required this.readyPhotos,
    required this.uploadingPhotos,
    required this.contents,
    required this.otherSelected,
    required this.otherText,
    required this.pendingGridSuggestion,
    required this.recipientIsYadonyUser,
    required this.recipientUsername,
    required this.recipientName,
    required this.recipientPhone,
    required this.recipientPhoneValid,
    required this.parcelValue,
    required this.customsAccepted,
    this.otherRefused = false,
    this.isShopping = false,
    this.merchantName = '',
    this.deliveryDate,
    this.cartCapturePath,
    this.cartCaptureReady = false,
    this.itemCount = 0,
    this.itemImagesUploading = false,
    this.captureRequired = false,
  });

  /// Formulaire vide : au kilo, rien saisi.
  const CreateBidSnapshot.empty()
    : kgPricing = true,
      gridOnly = false,
      negotiation = false,
      weightKg = 0,
      hasGridItems = false,
      hasCustomItems = false,
      proposalPrice = null,
      readyPhotos = 0,
      uploadingPhotos = 0,
      contents = const {},
      otherSelected = false,
      otherText = '',
      pendingGridSuggestion = false,
      recipientIsYadonyUser = false,
      recipientUsername = null,
      recipientName = '',
      recipientPhone = '',
      recipientPhoneValid = false,
      parcelValue = null,
      customsAccepted = false,
      otherRefused = false,
      isShopping = false,
      merchantName = '',
      deliveryDate = null,
      cartCapturePath = null,
      cartCaptureReady = false,
      itemCount = 0,
      itemImagesUploading = false,
      captureRequired = false;

  /// Formulaire entièrement rempli, au kilo, 5 kg. Sert de point de départ aux
  /// tests, qui dégradent un champ à la fois.
  @visibleForTesting
  const CreateBidSnapshot.complete()
    : kgPricing = true,
      gridOnly = false,
      negotiation = false,
      weightKg = 5,
      hasGridItems = false,
      hasCustomItems = false,
      proposalPrice = 20,
      readyPhotos = 1,
      uploadingPhotos = 0,
      contents = const {'clothes'},
      otherSelected = false,
      otherText = '',
      pendingGridSuggestion = false,
      recipientIsYadonyUser = false,
      recipientUsername = null,
      recipientName = 'Awa Diop',
      recipientPhone = '+221770000000',
      recipientPhoneValid = true,
      parcelValue = 50,
      customsAccepted = true,
      otherRefused = false,
      isShopping = false,
      merchantName = '',
      deliveryDate = null,
      cartCapturePath = null,
      cartCaptureReady = false,
      itemCount = 0,
      itemImagesUploading = false,
      captureRequired = false;

  final bool kgPricing;
  final bool gridOnly;
  final bool negotiation;
  final double weightKg;
  final bool hasGridItems;
  final bool hasCustomItems;
  final double? proposalPrice;
  final int readyPhotos;
  final int uploadingPhotos;
  final Set<String> contents;
  final bool otherSelected;
  final String otherText;
  final bool pendingGridSuggestion;
  final bool recipientIsYadonyUser;
  final String? recipientUsername;
  final String recipientName;
  final String recipientPhone;
  final bool recipientPhoneValid;
  final double? parcelValue;
  final bool customsAccepted;

  /// Le texte de « Autre » nomme un contenu refusé par le voyageur : le back
  /// refuserait la demande au moment de payer (règle FLUTTER-8C).
  final bool otherRefused;

  // ── Achat en ligne (écran 2) ────────────────────────────────────────────────
  /// « Je l'achète en ligne » choisi : la photo du colis n'est plus demandée,
  /// la boutique, la valeur, la date de livraison et le panier le sont à
  /// l'écran 2 (la valeur quitte l'écran 3).
  final bool isShopping;

  /// Nom de la boutique (liste fixe ou « Autre »), vide si rien n'est choisi.
  final String merchantName;

  /// Date de livraison prévue chez le voyageur.
  final DateTime? deliveryDate;

  /// Capture du panier jointe (chemin local). Obligatoire sans article de
  /// la sélection, facultative avec.
  final String? cartCapturePath;

  /// La capture est téléversée : sa clé partira dans `cartCaptureKey`.
  final bool cartCaptureReady;

  /// Articles de la sélection Yadony qui partent avec la demande.
  final int itemCount;

  /// Des photos d'articles s'envoient encore (`POST /bids/photos`).
  final bool itemImagesUploading;

  /// Le back a refusé la demande faute de preuve alors que des articles
  /// partaient (back antérieur à #846, qui ignore `items`) : la capture
  /// redevient la seule preuve recevable.
  final bool captureRequired;

  /// Les champs nullables ([proposalPrice], [recipientUsername],
  /// [parcelValue], [deliveryDate], [cartCapturePath]) acceptent un `null`
  /// explicite pour effacer la valeur.
  CreateBidSnapshot copyWith({
    bool? kgPricing,
    bool? gridOnly,
    bool? negotiation,
    double? weightKg,
    bool? hasGridItems,
    bool? hasCustomItems,
    Object? proposalPrice = _keep,
    int? readyPhotos,
    int? uploadingPhotos,
    Set<String>? contents,
    bool? otherSelected,
    String? otherText,
    bool? pendingGridSuggestion,
    bool? recipientIsYadonyUser,
    Object? recipientUsername = _keep,
    String? recipientName,
    String? recipientPhone,
    bool? recipientPhoneValid,
    Object? parcelValue = _keep,
    bool? customsAccepted,
    bool? otherRefused,
    bool? isShopping,
    String? merchantName,
    Object? deliveryDate = _keep,
    Object? cartCapturePath = _keep,
    bool? cartCaptureReady,
    int? itemCount,
    bool? itemImagesUploading,
    bool? captureRequired,
  }) {
    return CreateBidSnapshot(
      kgPricing: kgPricing ?? this.kgPricing,
      gridOnly: gridOnly ?? this.gridOnly,
      negotiation: negotiation ?? this.negotiation,
      weightKg: weightKg ?? this.weightKg,
      hasGridItems: hasGridItems ?? this.hasGridItems,
      hasCustomItems: hasCustomItems ?? this.hasCustomItems,
      proposalPrice: identical(proposalPrice, _keep)
          ? this.proposalPrice
          : (proposalPrice as num?)?.toDouble(),
      readyPhotos: readyPhotos ?? this.readyPhotos,
      uploadingPhotos: uploadingPhotos ?? this.uploadingPhotos,
      contents: contents ?? this.contents,
      otherSelected: otherSelected ?? this.otherSelected,
      otherText: otherText ?? this.otherText,
      pendingGridSuggestion:
          pendingGridSuggestion ?? this.pendingGridSuggestion,
      recipientIsYadonyUser:
          recipientIsYadonyUser ?? this.recipientIsYadonyUser,
      recipientUsername: identical(recipientUsername, _keep)
          ? this.recipientUsername
          : recipientUsername as String?,
      recipientName: recipientName ?? this.recipientName,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      recipientPhoneValid: recipientPhoneValid ?? this.recipientPhoneValid,
      parcelValue: identical(parcelValue, _keep)
          ? this.parcelValue
          : (parcelValue as num?)?.toDouble(),
      customsAccepted: customsAccepted ?? this.customsAccepted,
      otherRefused: otherRefused ?? this.otherRefused,
      isShopping: isShopping ?? this.isShopping,
      merchantName: merchantName ?? this.merchantName,
      deliveryDate: identical(deliveryDate, _keep)
          ? this.deliveryDate
          : deliveryDate as DateTime?,
      cartCapturePath: identical(cartCapturePath, _keep)
          ? this.cartCapturePath
          : cartCapturePath as String?,
      cartCaptureReady: cartCaptureReady ?? this.cartCaptureReady,
      itemCount: itemCount ?? this.itemCount,
      itemImagesUploading: itemImagesUploading ?? this.itemImagesUploading,
      captureRequired: captureRequired ?? this.captureRequired,
    );
  }
}

/// Le panier d'un achat en ligne est prouvé (D2, lot 2b) : au moins un
/// article de la sélection, ou une capture téléversée. Un lien de panier
/// n'est plus une preuve (il menait à l'accueil du site). Après un refus
/// d'un back qui ignore les articles ([CreateBidSnapshot.captureRequired]),
/// seule la capture prête compte.
bool _cartProofComplete(CreateBidSnapshot s) =>
    (!s.captureRequired && s.itemCount > 0) ||
    (s.cartCapturePath != null && s.cartCaptureReady);

bool _missingValue(CreateBidSnapshot s) =>
    s.parcelValue == null || s.parcelValue! <= 0;

/// Champs manquants d'un écran, dans l'ordre où ils apparaissent. Vide quand
/// l'écran est complet ; le récapitulatif ne bloque jamais.
List<CreateBidField> missingFieldsFor(CreateBidStep step, CreateBidSnapshot s) {
  switch (step) {
    case CreateBidStep.weight:
      return [
        if (s.kgPricing &&
            s.weightKg <= 0 &&
            !s.hasGridItems &&
            !s.hasCustomItems)
          CreateBidField.weight,
        if (s.gridOnly && !s.hasGridItems && !s.hasCustomItems)
          CreateBidField.gridItems,
        // Ni tarif au kilo ni grille : rien ne se réserve, sauf un article
        // hors grille en proposition de prix. L'ancien formulaire exigeait
        // aussi un poids tarifé ou un article.
        if (!s.kgPricing && !s.gridOnly && !s.hasCustomItems)
          CreateBidField.gridItems,
        if (s.negotiation && (s.proposalPrice == null || s.proposalPrice! <= 0))
          CreateBidField.proposalPrice,
      ];
    case CreateBidStep.parcel:
      return [
        if (!s.isShopping) ...[
          if (s.readyPhotos == 0 && s.uploadingPhotos == 0)
            CreateBidField.photo,
          if (s.readyPhotos == 0 && s.uploadingPhotos > 0)
            CreateBidField.photoUploading,
        ],
        if (s.isShopping && s.merchantName.trim().isEmpty)
          CreateBidField.merchant,
        // Des articles de grille, ou hors grille en proposition de prix,
        // disent déjà ce que contient le colis.
        if (s.contents.isEmpty &&
            !s.otherSelected &&
            !s.hasGridItems &&
            !s.hasCustomItems)
          CreateBidField.content,
        if ((s.contents.isEmpty &&
                s.otherSelected &&
                s.otherText.trim().isEmpty) ||
            (s.otherSelected && s.otherRefused))
          CreateBidField.otherContent,
        if (s.isShopping) ...[
          if (_missingValue(s)) CreateBidField.parcelValue,
          if (s.deliveryDate == null) CreateBidField.deliveryDate,
          if (!_cartProofComplete(s)) CreateBidField.cartProof,
          if (s.itemImagesUploading) CreateBidField.itemImagesUploading,
        ],
        if (s.pendingGridSuggestion) CreateBidField.gridSuggestion,
      ];
    case CreateBidStep.recipient:
      return [
        if (s.recipientIsYadonyUser) ...[
          if ((s.recipientUsername ?? '').trim().isEmpty)
            CreateBidField.recipientAccount,
        ] else ...[
          if (s.recipientName.trim().isEmpty) CreateBidField.recipientName,
          if (s.recipientPhone.trim().isEmpty)
            CreateBidField.recipientPhone
          else if (!s.recipientPhoneValid)
            CreateBidField.recipientPhoneInvalid,
        ],
        // Achat en ligne : la valeur est demandée à l'écran 2.
        if (!s.isShopping && _missingValue(s)) CreateBidField.parcelValue,
        if (!s.customsAccepted) CreateBidField.customs,
      ];
    case CreateBidStep.summary:
      return const [];
  }
}
