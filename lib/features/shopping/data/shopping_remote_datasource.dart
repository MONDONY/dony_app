import 'package:dio/dio.dart' show ListFormat, Options;
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/models/shopping_next_trips.dart';
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';

/// Accord de réception du voyageur (`PUT /bids/{id}/shopping/reception-consent`).
///
/// Soit [pickupAddressId] (adresse du carnet), soit [street], [postalCode],
/// [city] et [country]. Le consentement est toujours envoyé à `true` : sans
/// lui le back refuse (422). Les champs nuls ne partent pas.
class ReceptionConsentInput {
  const ReceptionConsentInput({
    required this.recipientName,
    this.pickupAddressId,
    this.label,
    this.street,
    this.extra,
    this.postalCode,
    this.city,
    this.country,
    this.phone,
  });

  final String? pickupAddressId;
  final String? label;
  final String? street;
  final String? extra;
  final String? postalCode;
  final String? city;
  final String? country;
  final String recipientName;

  /// Numéro que le livreur appelle (E.164), nul si le voyageur n'en donne pas.
  final String? phone;

  Map<String, dynamic> toJson() => {
    'pickupAddressId': ?pickupAddressId,
    'label': ?label,
    'street': ?street,
    'extra': ?extra,
    'postalCode': ?postalCode,
    'city': ?city,
    'country': ?country,
    'recipientName': recipientName,
    'phone': ?phone,
    'consent': true,
  };
}

/// Commande passée chez le marchand, enregistrée par l'expéditeur.
class ShoppingOrderInput {
  const ShoppingOrderInput({
    this.orderNumber = '',
    required this.amount,
    required this.currency,
    this.expectedDeliveryDate,
    this.trackingUrl,
    this.captureKey,
  });

  /// Facultatif (lot 5) : vide, il n'est pas envoyé.
  final String orderNumber;
  final double amount;

  /// Code ISO à trois lettres ; envoyé en majuscules.
  final String currency;
  final DateTime? expectedDeliveryDate;
  final String? trackingUrl;

  /// Clé d'une capture déjà envoyée (`bids/{senderId}/…`).
  final String? captureKey;

  Map<String, dynamic> toJson() => {
    if (orderNumber.trim().isNotEmpty) 'orderNumber': orderNumber.trim(),
    'amount': amount,
    'currency': currency.toUpperCase(),
    if (expectedDeliveryDate != null)
      'expectedDeliveryDate': _dateOnly(expectedDeliveryDate!),
    'trackingUrl': ?trackingUrl,
    'captureKey': ?captureKey,
  };
}

/// Réception du colis par le voyageur. [problemReason] n'est envoyé que pour
/// un colis non conforme.
class ShoppingReceptionInput {
  const ShoppingReceptionInput({
    required this.photoKeys,
    required this.weightKg,
    required this.conform,
    this.weighed = true,
    this.problemReason,
    this.problemComment,
  });

  /// Clés `tracking/{bidId}/…`.
  final List<String> photoKeys;

  /// Poids réel ; poids prévu si le colis n'est pas [weighed].
  final double weightKg;

  /// Faux : problème signalé sans peser, le back n'enregistre aucun poids.
  final bool weighed;
  final bool conform;
  final ShoppingProblemReason? problemReason;
  final String? problemComment;

  Map<String, dynamic> toJson() => {
    'photoKeys': photoKeys,
    'weightKg': weightKg,
    'conform': conform,
    if (!weighed) 'weighed': false,
    if (problemReason != null) 'problemReason': problemReason!.wire,
    'problemComment': ?problemComment,
  };
}

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Accès HTTP aux routes `/bids/{id}/shopping/*` (yadony-back, lot 1).
///
/// Les erreurs HTTP sortent en `AppException` typées (intercepteur Dio) avec le
/// code métier du back, résolu ensuite par `ErrorCatalog`.
class ShoppingRemoteDatasource {
  ShoppingRemoteDatasource(this._apiClient);

  final ApiClient _apiClient;

  Future<void> recordConsent(String bidId, ReceptionConsentInput input) async {
    await _apiClient.dio.put(
      '/bids/$bidId/shopping/reception-consent',
      data: input.toJson(),
    );
  }

  Future<BidModel> addOrder(String bidId, ShoppingOrderInput input) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/shopping/orders',
      data: input.toJson(),
    );
    return _bid(response.data);
  }

  Future<BidModel> updateOrder(
    String bidId,
    String orderId,
    ShoppingOrderInput input,
  ) async {
    final response = await _apiClient.dio.put(
      '/bids/$bidId/shopping/orders/$orderId',
      data: input.toJson(),
    );
    return _bid(response.data);
  }

  Future<BidModel> deleteOrder(String bidId, String orderId) async {
    final response = await _apiClient.dio.delete(
      '/bids/$bidId/shopping/orders/$orderId',
    );
    return _bid(response.data);
  }

  /// Colis resté à quai : l'expéditeur attend le prochain voyage (lot 5).
  Future<BidModel> waitForNextTrip(String bidId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/shopping/wait-next-trip',
    );
    return _bid(response.data);
  }

  /// Colis resté à quai : trajets à venir où le voyageur peut l'emporter.
  Future<ShoppingNextTrips> nextTrips(String bidId) async {
    final response = await _apiClient.dio.get(
      '/bids/$bidId/shopping/next-trips',
    );
    return ShoppingNextTrips.fromJson(response.data);
  }

  /// Colis resté à quai : le voyageur l'emporte à ce trajet.
  Future<BidModel> moveToNextTrip(String bidId, String announcementId) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/shopping/next-trip',
      data: {'announcementId': announcementId},
    );
    return _bid(response.data);
  }

  Future<BidModel> confirmReception(
    String bidId,
    ShoppingReceptionInput input,
  ) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/shopping/reception',
      data: input.toJson(),
    );
    return _bid(response.data);
  }

  Future<BidModel> declareStray(
    String bidId,
    List<String> photoKeys,
    String? comment,
  ) async {
    final response = await _apiClient.dio.post(
      '/bids/$bidId/shopping/stray-arrival',
      data: {'photoKeys': photoKeys, 'comment': ?comment},
    );
    return _bid(response.data);
  }

  /// Trajets compatibles avec une commande (`GET
  /// /announcements/shopping-trips`, lot 3). [merchantCodes] est répété dans
  /// la requête (`other` pour une saisie libre) ; [deliveryDate] part en
  /// `YYYY-MM-DD`, [arrivalCountry] en ISO alpha-2. [arrivalCity] et [tripId]
  /// réduisent la liste à une ville et à un trajet (un back antérieur les
  /// ignore). Jamais de date de départ minimale : le back la calcule. [includeCash] ajoute les trajets payables
  /// en espèces seulement ; faux, le paramètre ne part pas (requête d'avant
  /// les espèces à la livraison). Les erreurs HTTP remontent typées
  /// (`feature-disabled`, `shopping-delivery-too-early`…).
  Future<ShoppingTripsPage> getShoppingTrips({
    required List<String> merchantCodes,
    DateTime? deliveryDate,
    String? arrivalCountry,
    String? arrivalCity,
    String? tripId,
    int page = 0,
    int size = kShoppingTripsPageSize,
    bool includeCash = false,
  }) async {
    final response = await _apiClient.dio.get(
      '/announcements/shopping-trips',
      queryParameters: <String, dynamic>{
        if (merchantCodes.isNotEmpty) 'merchantCodes': merchantCodes,
        if (deliveryDate != null) 'deliveryDate': _dateOnly(deliveryDate),
        'arrivalCountry': ?arrivalCountry,
        'arrivalCity': ?arrivalCity,
        'tripId': ?tripId,
        if (includeCash) 'includeCash': true,
        'page': page,
        'size': size,
      },
      options: Options(listFormat: ListFormat.multi),
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) throw _invalidPayload();
    try {
      return ShoppingTripsPage.fromJson(data);
    } on TypeError {
      throw _invalidPayload();
    } on FormatException {
      throw _invalidPayload();
    }
  }

  /// Prochains départs vers [arrivalCity], avec le dernier jour pour commander
  /// dans chaque boutique (`GET /announcements/shopping-departures`) : les
  /// [size] premiers, du plus proche au plus lointain. Un back sans cette
  /// route répond une erreur, qui remonte telle quelle.
  Future<ShoppingDeparturesPage> getShoppingDepartures({
    required String arrivalCity,
    String? arrivalCountry,
    int size = kShoppingDeparturesPageSize,
    bool includeCash = false,
  }) async {
    final response = await _apiClient.dio.get(
      '/announcements/shopping-departures',
      queryParameters: <String, dynamic>{
        'arrivalCity': arrivalCity,
        'arrivalCountry': ?arrivalCountry,
        if (includeCash) 'includeCash': true,
        'page': 0,
        'size': size,
      },
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) throw _invalidPayload();
    try {
      return ShoppingDeparturesPage.fromJson(data);
    } on FormatException {
      throw _invalidPayload();
    }
  }

  /// « Je reçois des achats en ligne » du trajet [tripId], pour son voyageur.
  Future<TripShoppingOption> getTripOption(String tripId) async {
    final response = await _apiClient.dio.get(
      '/announcements/$tripId/shopping-option',
    );
    return _tripOption(response.data);
  }

  Future<TripShoppingOption> saveTripOption(
    String tripId,
    TripShoppingOption option,
  ) async {
    final response = await _apiClient.dio.put(
      '/announcements/$tripId/shopping-option',
      data: option.toRequest(),
    );
    return _tripOption(response.data);
  }

  /// Dernier réglage du voyageur, nul s'il n'en a jamais fait (204).
  Future<TripShoppingOption?> getLastTripOption() async {
    final response = await _apiClient.dio.get(
      '/announcements/shopping-option/last',
    );
    final data = response.data;
    if (response.statusCode == 204 || data == null || data == '') return null;
    return _tripOption(data);
  }

  TripShoppingOption _tripOption(Object? data) {
    if (data is! Map<String, dynamic>) throw _invalidPayload();
    try {
      return TripShoppingOption.fromJson(data);
    } on FormatException {
      throw _invalidPayload();
    }
  }

  /// Code de l'erreur rendue pour une réponse du back illisible (corps vide,
  /// non objet, champ du mauvais type). La réponse est arrivée : jamais
  /// présentée comme une panne de connexion.
  static const invalidPayloadCode = 'invalid_payload';

  BidModel _bid(Object? data) {
    if (data is! Map<String, dynamic>) throw _invalidPayload();
    try {
      return BidModel.fromJson(data);
    } on TypeError {
      throw _invalidPayload();
    } on FormatException {
      throw _invalidPayload();
    }
  }

  static AppException _invalidPayload() =>
      const ServerException('Unexpected server response', invalidPayloadCode);
}
