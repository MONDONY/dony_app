import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/matching/data/models/bid_checkout_response_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';

/// Appels HTTP du fil de négociation du prix d'un trajet.
///
/// Style identique à [BidRemoteDatasource] : aucun try/catch, les
/// [DioException] remontent brutes et sont déballées par le BLoC via
/// `unwrapDioError`.
class BidNegotiationRemoteDatasource {
  final ApiClient _apiClient;

  BidNegotiationRemoteDatasource(this._apiClient);

  /// Première proposition d'un expéditeur sur un trajet négociable.
  Future<BidNegotiation> propose({
    required String announcementId,
    required double? weightKg,
    required String description,
    required String contentCategory,
    String? recipientName,
    String? recipientPhone,
    String? recipientUsername,
    required double proposedTotalEur,
    BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
    String? countryCode,
    List<String>? photoKeys,
    List<Map<String, dynamic>>? customItems,
    List<Map<String, dynamic>>? gridItems,
    required double parcelValue,
    required bool customsRiskAcknowledged,
    ShoppingDetails? shopping,
    String? message,
  }) async {
    final body = <String, dynamic>{
      'description': description,
      'contentCategory': contentCategory,
      ..._recipientFields(recipientName, recipientPhone, recipientUsername),
      'disclaimerSigned': true,
      // Valeur dans la devise de l'annonce, comme une demande directe.
      'parcelValue': parcelValue,
      'customsRiskAcknowledged': customsRiskAcknowledged,
      'paymentMethod': paymentMethod.apiValue,
      'proposedTotalEur': proposedTotalEur,
    };
    // Poids omis en mode grille pur (le backend exige ≥ 0.1 kg s'il est présent).
    if (weightKg != null && weightKg > 0) body['weightKg'] = weightKg;
    if (countryCode != null) body['countryCode'] = countryCode;
    if (photoKeys != null && photoKeys.isNotEmpty) {
      body['photoKeys'] = photoKeys;
    }
    if (customItems != null && customItems.isNotEmpty) {
      body['customItems'] = customItems;
    }
    if (gridItems != null && gridItems.isNotEmpty) {
      body['gridItems'] = gridItems;
    }
    // Achat en ligne seulement : un colis ordinaire garde son corps exact.
    if (shopping != null) body['shopping'] = shopping.toJson();
    // Mot du client, premier message de la discussion. Un ancien back l'ignore.
    final words = message?.trim() ?? '';
    if (words.isNotEmpty) body['message'] = words;
    final response = await _apiClient.dio.post(
      '/announcements/$announcementId/bids/negotiation',
      data: body,
    );
    return BidNegotiation.fromJson(response.data as Map<String, dynamic>);
  }

  /// Contre-offre de l'une des deux parties. Un seul montant part : le net
  /// quand il est fourni (voyageur, FLUTTER-NS), le brut sinon. Jamais les
  /// deux, le serveur répondrait `counter-amount-ambiguous`.
  Future<BidNegotiation> counter(
    String bidId, {
    double? proposedTotalEur,
    double? proposedNetEur,
    String? body,
  }) async {
    final payload = <String, dynamic>{
      if (proposedNetEur != null)
        'proposedNetEur': proposedNetEur
      else
        'proposedTotalEur': proposedTotalEur,
    };
    if (body != null && body.trim().isNotEmpty) payload['body'] = body;
    final response = await _apiClient.dio.post(
      '/bids/$bidId/negotiation/counter',
      data: payload,
    );
    return BidNegotiation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidNegotiation> accept(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/negotiation/accept',
    );
    return BidNegotiation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidNegotiation> reject(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/negotiation/reject',
    );
    return BidNegotiation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidNegotiation> cancel(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/negotiation/cancel',
    );
    return BidNegotiation.fromJson(response.data as Map<String, dynamic>);
  }

  Future<BidNegotiation> thread(String bidId) async {
    final response = await _apiClient.dio.get('/bids/$bidId/negotiation');
    return BidNegotiation.fromJson(response.data as Map<String, dynamic>);
  }

  /// Marque le fil comme lu (badge de non-lus). Réponse 204, sans corps.
  Future<void> markRead(String bidId) async {
    await _apiClient.dio.post('/bids/$bidId/negotiation/read');
  }

  /// Checkout d'un accord scellé côté carte.
  ///
  /// Aucun corps : le montant est celui figé à l'acceptation, le serveur ne
  /// prend rien du client. L'appel est idempotent, un double tap renvoie le
  /// même `clientSecret`. La réponse a la forme exacte de `POST /bids/checkout`,
  /// d'où la réutilisation de [BidCheckoutResponseModel].
  Future<BidCheckoutResponseModel> negotiationCheckout(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/negotiation/checkout',
    );
    return BidCheckoutResponseModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// Discussions de prix de trajet de l'appelant. [archived] choisit entre la
  /// liste courante et le filtre « Archivées » (yadony-back #423) ; un backend
  /// antérieur ignore le paramètre et renvoie la liste courante, que l'appelant
  /// filtre alors sur `archived`.
  Future<List<BidNegotiationSummary>> myNegotiations({
    bool archived = false,
  }) async {
    final response = await _apiClient.dio.get(
      '/bids/negotiations/me',
      queryParameters: {'archived': archived},
    );
    return ((response.data as List<dynamic>?) ?? const [])
        .map((e) => BidNegotiationSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Range un fil terminé dans ses archives (pour soi seulement). 204.
  Future<void> archive(String bidId) async {
    await _apiClient.dio.post('/bids/$bidId/negotiation/archive');
  }

  /// Ressort un fil des archives. 204.
  Future<void> unarchive(String bidId) async {
    await _apiClient.dio.post('/bids/$bidId/negotiation/unarchive');
  }

  /// Retire un fil terminé de sa liste, sans retour (l'autre participant le
  /// garde). 204.
  Future<void> delete(String bidId) async {
    await _apiClient.dio.delete('/bids/$bidId/negotiation');
  }
}

/// Champs « destinataire » : identifiant Yadony seul, ou nom et numéro (le
/// back refuse le mélange, 422 `recipient-mode-conflict`).
Map<String, dynamic> _recipientFields(
  String? name,
  String? phone,
  String? username,
) {
  final u = username?.trim();
  if (u != null && u.isNotEmpty) return {'recipientUsername': u};
  return {'recipientName': ?name, 'recipientPhone': ?phone};
}
