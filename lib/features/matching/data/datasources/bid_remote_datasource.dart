import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/matching/data/models/acceptance_response.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_quote_response.dart';
import 'package:dony/features/matching/data/models/commission_allocation_preview.dart';
import 'package:dony/features/matching/data/models/contact_phone_model.dart';
import 'package:dony/features/matching/data/models/traveler_bids_page.dart';

class BidRemoteDatasource {
  final ApiClient _apiClient;

  BidRemoteDatasource(this._apiClient);

  /// Upload une photo de colis (multipart) → renvoie la clé S3.
  Future<String> uploadBidPhoto(String filePath) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: 'colis.jpg'),
    });
    final response = await _apiClient.dio.post('/bids/photos', data: formData);
    return (response.data as Map<String, dynamic>)['key'] as String;
  }

  Future<BidCheckoutResponseModel> checkoutBid({
    required String announcementId,
    required double weightKg,
    required String description,
    required String contentCategory,
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
    List<String>? photoKeys,
    List<Map<String, dynamic>>? gridItems,
    required double parcelValue,
    required bool customsRiskAcknowledged,
    String? promoCode,
  }) async {
    final body = <String, dynamic>{
      'announcementId': announcementId,
      'description': description,
      'contentCategory': contentCategory,
      ..._recipientFields(recipientName, recipientPhone, recipientUsername),
      'disclaimerSigned': true,
      // Valeur dans la devise de l'annonce ; le back refuse (422
      // `customs-risk-not-acknowledged`) plus de 500 € sans signature.
      'parcelValue': parcelValue,
      'customsRiskAcknowledged': customsRiskAcknowledged,
    };
    // Poids omis en mode GRID pur (le backend exige ≥ 0.1 kg s'il est présent).
    if (weightKg > 0) body['weightKg'] = weightKg;
    // Relu strictement par le back : un code devenu invalide est refusé (422
    // `promo-*`) au lieu de débiter le prix plein. Un back plus ancien l'ignore.
    if (promoCode != null && promoCode.isNotEmpty) {
      body['promoCode'] = promoCode.trim().toUpperCase();
    }
    if (photoKeys != null && photoKeys.isNotEmpty) {
      body['photoKeys'] = photoKeys;
    }
    if (gridItems != null && gridItems.isNotEmpty) {
      body['gridItems'] = gridItems;
    }
    final response = await _apiClient.dio.post('/bids/checkout', data: body);
    return BidCheckoutResponseModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// Devis : calcule net/commission/total avec promo éventuel.
  /// Lève une [DioException] avec le code promo-* si le code est invalide.
  Future<BidQuoteResponse> quoteBid({
    required String announcementId,
    double? weightKg,
    String? promoCode,
    List<Map<String, dynamic>>? gridItems,
  }) async {
    final body = <String, dynamic>{'announcementId': announcementId};
    // Poids omis en mode GRID pur (le backend exige ≥ 0.1 kg s'il est présent).
    if (weightKg != null && weightKg > 0) body['weightKg'] = weightKg;
    if (promoCode != null && promoCode.isNotEmpty) {
      body['promoCode'] = promoCode.trim().toUpperCase();
    }
    if (gridItems != null && gridItems.isNotEmpty) {
      body['gridItems'] = gridItems;
    }
    final response = await _apiClient.dio.post('/bids/quote', data: body);
    return BidQuoteResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidModel> createBid({
    required String announcementId,
    required double weightKg,
    required String description,
    required String contentCategory,
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
    BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
    String? countryCode,
    String? promoCode,
    List<String>? photoKeys,
    List<Map<String, dynamic>>? gridItems,
    required double parcelValue,
    required bool customsRiskAcknowledged,
  }) async {
    final body = <String, dynamic>{
      'description': description,
      'contentCategory': contentCategory,
      ..._recipientFields(recipientName, recipientPhone, recipientUsername),
      'disclaimerSigned': true,
      'parcelValue': parcelValue,
      'customsRiskAcknowledged': customsRiskAcknowledged,
      'paymentMethod': paymentMethod.apiValue,
    };
    // Poids omis en mode GRID pur (le backend exige ≥ 0.1 kg s'il est présent).
    if (weightKg > 0) body['weightKg'] = weightKg;
    if (countryCode != null) body['countryCode'] = countryCode;
    if (promoCode != null && promoCode.isNotEmpty) {
      body['promoCode'] = promoCode.trim().toUpperCase();
    }
    if (photoKeys != null && photoKeys.isNotEmpty) {
      body['photoKeys'] = photoKeys;
    }
    if (gridItems != null && gridItems.isNotEmpty) {
      body['gridItems'] = gridItems;
    }
    final response = await _apiClient.dio.post(
      '/announcements/$announcementId/bids',
      data: body,
    );
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<BidModel>> getBidsForAnnouncement(String announcementId) async {
    final response = await _apiClient.dio.get(
      '/announcements/$announcementId/bids',
    );
    return (response.data as List)
        .map((j) => BidModel.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  Future<BidModel> getBidById(String bidId) async {
    final response = await _apiClient.dio.get('/bids/$bidId');
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<BidModel>> getMyBids() async {
    final response = await _apiClient.dio.get('/bids/me');
    return (response.data as List)
        .map((j) => BidModel.fromJson(j as Map<String, dynamic>))
        .toList();
  }

  /// Mes colis restreints à [statuses] (et à un trajet si [announcementId]),
  /// lus page par page.
  ///
  /// La liste complète de `/bids/me` renvoyait tout l'historique (1,47 Mo pour
  /// 741 colis au test de charge du 08/10/2026) alors que l'accueil, le Suivi
  /// et le contrôle « déjà une demande » ne regardent que les colis en cours.
  ///
  /// Au plus [maxPages] pages de [pageSize] : au-delà, la liste est tronquée
  /// (les plus anciens d'abord écartés, le serveur trie du plus récent).
  ///
  /// Un serveur antérieur à la pagination ignore `page` et renvoie le tableau
  /// complet : il est alors filtré ici, pour un résultat identique.
  ///
  /// [includeNegotiating] ajoute les offres de prix encore ouvertes
  /// (`NEGOTIATING`) de l'expéditeur (FLUTTER-GC, yadony-back #455). Un serveur
  /// qui ne connaît pas le paramètre l'ignore : la liste revient alors sans
  /// offre, comme avant.
  Future<List<BidModel>> getMyBidsFiltered({
    required Set<String> statuses,
    String? announcementId,
    int pageSize = 50,
    int maxPages = 10,
    bool includeNegotiating = false,
  }) async {
    bool wanted(String status) =>
        statuses.contains(status) ||
        (includeNegotiating && status == kNegotiatingBidStatus);
    final bids = <BidModel>[];
    for (var page = 0; page < maxPages; page++) {
      final response = await _apiClient.dio.get(
        '/bids/me',
        queryParameters: {
          'page': page,
          'size': pageSize,
          'status': statuses.join(','),
          'announcementId': ?announcementId,
          if (includeNegotiating) 'includeNegotiating': true,
        },
      );
      final data = response.data;
      if (data is List) {
        return data
            .map((j) => BidModel.fromJson(j as Map<String, dynamic>))
            .where(
              (b) =>
                  wanted(b.status) &&
                  (announcementId == null ||
                      b.announcementId == announcementId),
            )
            .toList();
      }
      final body = data as Map<String, dynamic>;
      bids.addAll(
        (body['content'] as List).map(
          (j) => BidModel.fromJson(j as Map<String, dynamic>),
        ),
      );
      if (body['last'] as bool? ?? true) break;
    }
    return bids;
  }

  /// Numéro de la contrepartie, demandé au moment où l'utilisateur veut appeler.
  ///
  /// Le numéro ne fait plus partie des réponses de colis : le serveur ne le
  /// communique que par cet appel, vérifie que l'appelant est bien partie au colis
  /// et journalise la révélation. Renvoie null si le compte n'a pas de numéro.
  Future<String?> getCounterpartyPhone(String bidId) async =>
      (await getCounterpartyContact(bidId)).phoneNumber;

  /// Comme [getCounterpartyPhone], avec le niveau de vérification du numéro
  /// (SMS, Yadony ou aucun pour un numéro seulement déclaré).
  Future<ContactPhoneModel> getCounterpartyContact(String bidId) async {
    final response = await _apiClient.dio.get('/bids/$bidId/contact');
    return ContactPhoneModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Demandes reçues sur tous les trajets du voyageur, en un seul appel.
  ///
  /// `/bids/me` ne renvoie que les bids créés en tant qu'expéditeur ; cet
  /// endpoint couvre le sens inverse.
  Future<TravelerBidsPage> getTravelerBids({
    int page = 0,
    int size = 20,
  }) async {
    // Filtrage et recherche restent côté client (TravelerBidsBloc charge
    // tout) : pas de paramètres serveur tant qu'aucun appelant n'en a besoin.
    final response = await _apiClient.dio.get(
      '/travelers/me/bids',
      queryParameters: {'page': page, 'size': size},
    );
    return TravelerBidsPage.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidModel> acceptBid(String bidId) async {
    final response = await _apiClient.dio.put('/bids/$bidId/accept');
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Accepte un bid payé en mobile money : le statut de paiement renvoyé par
  /// l'endpoint accept n'est pas exploité ici (les tâches suivantes le font
  /// via `MobileMoneyRepository`) : seul le bid à jour est utile à
  /// l'appelant, on le relit donc avec le même appel que `getBidById`
  /// (celui utilisé pour `BidDetailRequested` dans `BidBloc`).
  Future<BidModel> acceptMobileMoneyBid(String bidId) async {
    await _apiClient.dio.post('/bids/$bidId/mobile-money/accept');
    return getBidById(bidId);
  }

  Future<BidModel> rejectBid(String bidId, {String? reason}) async {
    final response = await _apiClient.dio.put(
      '/bids/$bidId/reject',
      data: reason != null ? {'reason': reason} : null,
    );
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// [shownTripId] : trajet que l'écran montrait, envoyé seulement par
  /// « Annuler sans frais » d'un achat resté à quai. Le voyageur a pu l'ajouter
  /// à un autre voyage entre-temps : le back refuse alors
  /// (`shopping-moved-to-next-trip`) au lieu d'annuler avec les règles
  /// ordinaires. Un ancien back ignore ce paramètre.
  Future<BidModel> cancelBid(
    String bidId, {
    String? reason,
    String? shownTripId,
  }) async {
    final response = await _apiClient.dio.put(
      '/bids/$bidId/cancel',
      queryParameters: shownTripId != null
          ? {'announcementId': shownTripId}
          : null,
      data: reason != null ? {'reason': reason} : null,
    );
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Photo du colis refusé, déposée avec les photos de suivi du voyageur
  /// (`POST /storage/upload/tracking`, réservé au voyageur du trajet). Rend
  /// la clé à transmettre à [refuseParcel].
  Future<String> uploadRefusalPhoto(String bidId, String filePath) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: 'refus.jpg'),
      'bidId': bidId,
    });
    final response = await _apiClient.dio.post(
      '/storage/upload/tracking',
      data: formData,
    );
    return (response.data as Map<String, dynamic>)['key'] as String;
  }

  /// Le voyageur refuse un colis non conforme à la remise
  /// (`POST /bids/{bidId}/refuse-parcel`), depuis ACCEPTED ou HANDED_OVER
  /// avant le départ. Le serveur passe le colis en PARCEL_REFUSED, rembourse
  /// l'expéditeur (carte, mobile money) et le prévient. Erreurs : 422
  /// `invalid-bid-status`, 409 `parcel-refusal-locked` (trajet parti).
  Future<BidModel> refuseParcel(
    String bidId, {
    required String reason,
    String? photoKey,
  }) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/refuse-parcel',
      data: {'reason': reason, 'refusalPhotoUrl': ?photoKey},
    );
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// L'expéditeur change de destinataire jusqu'à la remise (ACCEPTED,
  /// HANDED_OVER, IN_TRANSIT, ARRIVED). Un numéro différent renouvelle le
  /// lien de suivi et le code de retrait côté serveur ; le bid renvoyé porte
  /// déjà les nouveaux. Un statut hors de la fenêtre lève un 409
  /// (`recipient-change-not-allowed`).
  Future<BidModel> changeRecipient(
    String bidId, {
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
  }) async {
    final response = await _apiClient.dio.put(
      '/bids/$bidId/recipient',
      data: _recipientFields(recipientName, recipientPhone, recipientUsername),
    );
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Le voyageur demande à l'expéditeur de désigner un autre destinataire,
  /// après un refus (lien `DECLINED`, yadony-back #412). Rend le bid à jour
  /// (`recipientReplacementRequestedAt` renseigné). Erreurs : 403 `forbidden`,
  /// 409 `recipient-not-declined` / `recipient-replacement-not-allowed`, 429
  /// `recipient-replacement-too-soon` avec `nextRequestAllowedAt`.
  Future<BidModel> requestRecipientReplacement(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/recipient/replacement-request',
    );
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Annulation par l'expéditeur d'une demande qui attend son paiement
  /// (yadony-back, `POST /bids/{id}/cancel-before-payment`) : autorisation
  /// carte libérée ou paiement mobile money en attente clos, voyageur prévenu.
  /// Rend `true` si la demande était déjà annulée (double appel). Erreurs :
  /// 409 `payment-already-authorized` / `payment-in-progress` /
  /// `bid-not-awaiting-payment`, 403, 404 `bid-not-found`. Un back antérieur
  /// répond 404 sans code (route inconnue) : voir [BidBloc].
  Future<bool> cancelBeforePayment(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/cancel-before-payment',
    );
    final data = response.data;
    return data is Map && data['alreadyCancelled'] == true;
  }

  Future<void> hideBid(String bidId) async {
    await _apiClient.dio.delete('/bids/$bidId/me');
  }

  Future<void> dismissBidAsTraveler(String bidId) async {
    await _apiClient.dio.delete('/bids/$bidId/traveler');
  }

  Future<BidModel> confirmPresence(String bidId) async {
    final response = await _apiClient.dio.put('/bids/$bidId/confirm-presence');
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidModel> confirmPayment(String bidId) async {
    final response = await _apiClient.dio.post('/bids/$bidId/confirm-payment');
    return BidModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AcceptanceResponse> acceptBidWithCommission(
    String bidId, {
    String commissionSource = 'WALLET_FIRST',
    String? fundingCurrency,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/bids/$bidId/accept-with-commission',
        queryParameters: {
          'commissionSource': commissionSource,
          // Complément pris dans ce portefeuille au taux du jour, au lieu de
          // celui de la devise active (FLUTTER-CG).
          'fundingCurrency': ?fundingCurrency,
        },
      );
      return AcceptanceResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      // Le backend retourne 409 pour INSUFFICIENT_WALLET et 422 pour FAILED.
      // On parse le body comme AcceptanceResponse pour obtenir les détails (solde dispo, etc.)
      // Une 409 ProblemDetail (trajet complet `capacity-insufficient`, trajet
      // fermé…) remonte telle quelle : son `code` choisit le message.
      final code = e.response?.statusCode;
      if ((code == 409 || code == 422) &&
          AcceptanceResponse.isAcceptanceBody(e.response?.data)) {
        return AcceptanceResponse.fromJson(
          e.response!.data as Map<String, dynamic>,
        );
      }
      rethrow;
    }
  }

  /// Aperçu de la répartition de la commission entre les portefeuilles, avant
  /// l'acceptation d'un colis payé en espèces. Lecture seule.
  Future<CommissionAllocationPreview> previewCommissionAllocation(
    String bidId, {
    String? fundingCurrency,
  }) async {
    final response = await _apiClient.dio.get(
      '/bids/$bidId/commission-allocation',
      queryParameters: {'fundingCurrency': ?fundingCurrency},
    );
    return CommissionAllocationPreview.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<ConfirmResponse> confirmCommissionAcceptance(String bidId) async {
    try {
      final response = await _apiClient.dio.post(
        '/bids/$bidId/confirm-acceptance',
      );
      return ConfirmResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      // Le backend retourne 422 avec ConfirmAcceptanceResponse(accepted:false, error:...)
      // quand la confirmation échoue après 3DS. Sans ce catch Dio lèverait une exception
      // au lieu de retourner le ConfirmResponse, rendant le chemin cardDeclined mort.
      if (e.response?.statusCode == 422 && e.response?.data != null) {
        return ConfirmResponse.fromJson(
          e.response!.data as Map<String, dynamic>,
        );
      }
      rethrow;
    }
  }
}

/// Champs « destinataire » d'un corps de requête. Avec un identifiant Yadony,
/// seul `recipientUsername` part (le back refuse le mélange avec nom et numéro,
/// 422 `recipient-mode-conflict`) ; sinon nom et numéro, comme avant.
Map<String, dynamic> _recipientFields(
  String? name,
  String? phone,
  String? username,
) {
  final u = username?.trim();
  if (u != null && u.isNotEmpty) return {'recipientUsername': u};
  return {'recipientName': ?name, 'recipientPhone': ?phone};
}
