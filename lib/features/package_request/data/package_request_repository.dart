import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/pricing/commission_grid_preload.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/data/models/negotiation_quote.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/package_request_insights.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/models/trip_city_gap.dart';

class PackageRequestPage {
  const PackageRequestPage({
    required this.content,
    required this.totalElements,
    required this.page,
    required this.size,
  });

  final List<PackageRequest> content;
  final int totalElements;
  final int page;
  final int size;

  factory PackageRequestPage.fromJson(Map<String, dynamic> json) =>
      PackageRequestPage(
        content: (json['content'] as List<dynamic>)
            .map((e) => PackageRequest.fromJson(e as Map<String, dynamic>))
            .toList(),
        totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
        page: ((json['number'] as num?) ?? 0).toInt(),
        size: ((json['size'] as num?) ?? 20).toInt(),
      );
}

class PackageRequestSearchPage {
  const PackageRequestSearchPage({
    required this.content,
    required this.totalElements,
    required this.page,
    required this.size,
  });

  final List<PackageRequestSearchItem> content;
  final int totalElements;
  final int page;
  final int size;

  factory PackageRequestSearchPage.fromJson(Map<String, dynamic> json) =>
      PackageRequestSearchPage(
        content: (json['content'] as List<dynamic>)
            .map(
              (e) =>
                  PackageRequestSearchItem.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
        totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
        page: ((json['number'] as num?) ?? 0).toInt(),
        size: ((json['size'] as num?) ?? 20).toInt(),
      );
}

class PackageRequestRepository {
  const PackageRequestRepository(
    this._apiClient, {
    CommissionGridLoader? gridLoader,
  }) : _gridLoader = gridLoader;

  final ApiClient _apiClient;

  /// Lit les grilles figées des fils d'une demande inconnues de l'app avant
  /// de les rendre (voir `NegotiationRepository`). `null` (tests) : aucune
  /// lecture.
  final CommissionGridLoader? _gridLoader;

  Future<String> uploadPhoto(File photo) async {
    final bytes = await photo.readAsBytes();
    final filename = '${DateTime.now().millisecondsSinceEpoch}_photo.jpg';
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/storage/upload/package-request',
      data: formData,
    );
    return response.data!['url'] as String;
  }

  /// Upload une photo colis et renvoie la CLÉ S3 (pour photoKeys[] à la création/édition).
  Future<String> uploadPhotoKey(File photo) async {
    final bytes = await photo.readAsBytes();
    final filename = '${DateTime.now().millisecondsSinceEpoch}_photo.jpg';
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/storage/upload/package-request',
      data: formData,
    );
    return response.data!['key'] as String;
  }

  Future<PackageRequest> create({
    required String departureCity,
    required String arrivalCity,
    CityCountries countries = kNoCityCountries,
    required DateTime? desiredDate,
    required int? dateToleranceDays,
    required double weightKg,
    required ParcelSize parcelSize,
    required TransportMode transportMode,
    required List<String> categories,
    required bool negotiable,
    required Set<PaymentMethod> acceptedPaymentMethods,
    double? totalBudgetEur,
    String? description,
    String? photoUrl,
    String? pickupNeighborhood,
    String? deliveryNeighborhood,
    List<String>? photoKeys,
    bool saveAsDraft = false,
    String? promoCode,
    String? currency,
    double? parcelValue,
    String? parcelValueCurrency,
    bool customsRiskAcknowledged = false,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/package-requests',
      data: {
        'departureCity': departureCity,
        'arrivalCity': arrivalCity,
        'departureCountryCode': ?countries.departure,
        'arrivalCountryCode': ?countries.arrival,
        // Sans date (« Date flexible ») : les deux clés partent à null,
        // explicitement, pour qu'une édition puisse retirer une date.
        'desiredDate': desiredDate?.toIso8601String().substring(0, 10),
        'dateToleranceDays': desiredDate == null ? null : dateToleranceDays,
        'weightKg': weightKg,
        'parcelSize': parcelSize.wireName,
        'transportMode': transportModeToWire(transportMode),
        'contentCategory': categories.join(','),
        'negotiable': negotiable,
        'acceptedPaymentMethods': acceptedPaymentMethods
            .map((m) => m.wireName)
            .toList(),
        'totalBudgetEur': ?totalBudgetEur,
        'description': ?description,
        'photoUrl': ?photoUrl,
        'pickupNeighborhood': ?pickupNeighborhood,
        'deliveryNeighborhood': ?deliveryNeighborhood,
        if (photoKeys != null && photoKeys.isNotEmpty) 'photoKeys': photoKeys,
        'promoCode': ?promoCode,
        'saveAsDraft': saveAsDraft,
        // Optionnel : absente, l'API retombe sur la devise du portefeuille de
        // l'expéditeur (cf. plan devise-par-annonce, tâche 6).
        'currency': ?currency,
        ..._parcelValueBody(
          parcelValue,
          parcelValueCurrency,
          customsRiskAcknowledged,
        ),
      },
    );
    return PackageRequest.fromJson(response.data!);
  }

  /// Modifie une demande existante (PUT). Autorisé tant qu'aucun accord n'a été
  /// conclu (OPEN/NEGOTIATING côté backend) ; sinon 409 `request/not-editable`.
  Future<PackageRequest> update(
    String id, {
    required String departureCity,
    required String arrivalCity,
    CityCountries countries = kNoCityCountries,
    required DateTime? desiredDate,
    required int? dateToleranceDays,
    required double weightKg,
    required ParcelSize parcelSize,
    required TransportMode transportMode,
    required List<String> categories,
    required bool negotiable,
    required Set<PaymentMethod> acceptedPaymentMethods,
    double? totalBudgetEur,
    String? description,
    String? photoUrl,
    String? pickupNeighborhood,
    String? deliveryNeighborhood,
    List<String>? photoKeys,
    String? promoCode,
    double? parcelValue,
    String? parcelValueCurrency,
    bool customsRiskAcknowledged = false,
  }) async {
    final response = await _apiClient.dio.put<Map<String, dynamic>>(
      '/package-requests/$id',
      data: {
        'departureCity': departureCity,
        'arrivalCity': arrivalCity,
        'departureCountryCode': ?countries.departure,
        'arrivalCountryCode': ?countries.arrival,
        // Sans date (« Date flexible ») : les deux clés partent à null,
        // explicitement, pour qu'une édition puisse retirer une date.
        'desiredDate': desiredDate?.toIso8601String().substring(0, 10),
        'dateToleranceDays': desiredDate == null ? null : dateToleranceDays,
        'weightKg': weightKg,
        'parcelSize': parcelSize.wireName,
        'transportMode': transportModeToWire(transportMode),
        'contentCategory': categories.join(','),
        'negotiable': negotiable,
        'acceptedPaymentMethods': acceptedPaymentMethods
            .map((m) => m.wireName)
            .toList(),
        'totalBudgetEur': ?totalBudgetEur,
        'description': ?description,
        'photoUrl': ?photoUrl,
        'pickupNeighborhood': ?pickupNeighborhood,
        'deliveryNeighborhood': ?deliveryNeighborhood,
        if (photoKeys != null && photoKeys.isNotEmpty) 'photoKeys': photoKeys,
        'promoCode': ?promoCode,
        ..._parcelValueBody(
          parcelValue,
          parcelValueCurrency,
          customsRiskAcknowledged,
        ),
      },
    );
    return PackageRequest.fromJson(response.data!);
  }

  /// Valeur estimée du colis et case douane (yadony-back #810), communes à la
  /// création et à la modification. La devise de la valeur est la sienne,
  /// pas forcément celle du budget ; absente, le back prend celle de la
  /// demande. La case part toujours, explicitement : au-delà de 500 €, une
  /// demande publiée l'exige, et une modification envoyée décochée efface la
  /// signature gardée par le serveur. Sous le seuil, le back l'ignore.
  static Map<String, Object> _parcelValueBody(
    double? parcelValue,
    String? parcelValueCurrency,
    bool customsRiskAcknowledged,
  ) => {
    'parcelValue': ?parcelValue,
    'parcelValueCurrency': ?parcelValueCurrency,
    'customsRiskAcknowledged': customsRiskAcknowledged,
  };

  Future<PackageRequestPage> findMine({int page = 0, int size = 20}) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/package-requests/me',
      queryParameters: {'page': page, 'size': size},
    );
    return PackageRequestPage.fromJson(response.data!);
  }

  Future<PackageRequest> getById(String id) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/package-requests/$id',
    );
    return PackageRequest.fromJson(response.data!);
  }

  /// All negotiation threads attached to a request (sender inbox view).
  Future<List<NegotiationThread>> listThreadsForRequest(
    String requestId,
  ) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/package-requests/$requestId/threads',
    );
    final threads = (response.data ?? <dynamic>[])
        .map((e) => NegotiationThread.fromJson(e as Map<String, dynamic>))
        .toList();
    await preloadCommissionGrids(
      threads.map((t) => t.commissionGridId),
      _gridLoader,
    );
    return threads;
  }

  Future<void> cancel(String id) async {
    await _apiClient.dio.delete<void>('/package-requests/$id');
  }

  /// Devis transparent pendant que l'expéditeur fixe son budget (étape 3) :
  /// net voyageur, commission Yadony (taux + montant), et prévisualisation
  /// d'un code promo optionnel — avant même qu'un voyageur/thread existe.
  ///
  /// [currency] (code ISO) est facultatif : sans lui le back chiffre dans la
  /// devise par défaut du budget. Sous grille, `commissionEur` inclut le code
  /// promo et `totalEur` vaut net + commission (l'expéditeur paie moins que son
  /// budget).
  Future<NegotiationQuote> quote(
    double budgetEur, {
    String? promoCode,
    String? currency,
  }) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/package-requests/quote',
      queryParameters: {
        'budgetEur': budgetEur,
        if (promoCode != null && promoCode.isNotEmpty) 'promoCode': promoCode,
        'currency': ?currency,
      },
    );
    return NegotiationQuote.fromJson(response.data!);
  }

  /// Publie un brouillon (DRAFT → OPEN). Rejoue les mêmes contrôles que la
  /// création (KYC, corridor, date, quota) ; 403 `draft-limit-reached` n'a
  /// pas cours ici, seul `publish` de trajet le porte.
  Future<PackageRequest> publish(String id) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/package-requests/$id/publish',
    );
    return PackageRequest.fromJson(response.data!);
  }

  /// Retire une demande de la circulation sans l'annuler (OPEN → DRAFT).
  /// 409 `request/has-offers` si un voyageur a déjà répondu, 403
  /// `draft-limit-reached` si le quota de brouillons est déjà atteint.
  Future<PackageRequest> unpublish(String id) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/package-requests/$id/unpublish',
    );
    return PackageRequest.fromJson(response.data!);
  }

  /// Vues et trajets déjà invités. `null` si le back ne connaît pas encore la
  /// route (404) : l'écran masque alors le compteur au lieu d'échouer.
  Future<PackageRequestInsights?> getInsights(String requestId) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/package-requests/$requestId/insights',
      );
      return PackageRequestInsights.fromJson(response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Invite le voyageur d'un trajet. 201 = push envoyé, 200 = déjà invité.
  /// 404 = route absente (ancien back) OU trajet disparu entre-temps (back à
  /// jour) : seul l'appelant sait lequel via l'historique de `getInsights`
  /// (voir `InvitationOutcome.notFound`). 409 `request/not-invitable` =
  /// demande qui n'accepte plus d'invitations. 422 `invitation/limit-reached`
  /// = quota d'invitations atteint ; les autres 422 (own-trip,
  /// trip-not-active, off-corridor) remontent tels quels, l'appelant les
  /// traite comme un refus générique.
  Future<InvitationOutcome> inviteTraveler(
    String requestId,
    String announcementId,
  ) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/package-requests/$requestId/invitations',
        data: {'announcementId': announcementId},
      );
      return response.statusCode == 201
          ? InvitationOutcome.sent
          : InvitationOutcome.alreadySent;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404) return InvitationOutcome.notFound;
      if (status == 409) return InvitationOutcome.notInvitable;
      if (status == 422) {
        final data = e.response?.data;
        final code = data is Map ? data['code'] as String? : null;
        if (code == 'invitation/limit-reached') {
          return InvitationOutcome.limitReached;
        }
      }
      rethrow;
    }
  }

  /// Signale une demande (modération). reason = code court (SCAM, PROHIBITED…).
  Future<void> report(
    String id, {
    required String reason,
    String? details,
  }) async {
    await _apiClient.dio.post<void>(
      '/package-requests/$id/report',
      data: {
        'reason': reason,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  }

  Future<PackageRequest> completeDetails(
    String id, {
    required String recipientName,
    required String recipientPhone,
    String? recipientCity,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>(
      '/package-requests/$id/complete-details',
      data: {
        'recipientName': recipientName,
        'recipientPhone': recipientPhone,
        if (recipientCity != null && recipientCity.isNotEmpty)
          'recipientCity': recipientCity,
      },
    );
    return PackageRequest.fromJson(response.data!);
  }

  /// État du toggle « notifier quand un colis matche un de mes trajets »
  /// (cloche de l'écran « Colis sur mes trajets »). Défaut serveur = activé.
  Future<bool> getPackageMatchAlert() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/notifications/package-match-alert',
    );
    return (response.data?['enabled'] as bool?) ?? true;
  }

  /// Active ou coupe la notif temps réel de match colis pour le voyageur.
  Future<void> setPackageMatchAlert(bool enabled) async {
    await _apiClient.dio.put<void>(
      '/notifications/package-match-alert',
      data: {'enabled': enabled},
    );
  }

  Future<PackageRequestSearchPage> search({
    String? departure,
    String? arrival,
    DateTime? dateFrom,
    DateTime? dateTo,
    double? maxWeight,
    ParcelSize? parcelSize,
    double? lat,
    double? lng,
    double? radiusKm,
    int page = 0,
    int size = 20,
    bool? urgent,
    bool? matchingMyTrips,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'size': size,
      'departure': ?departure,
      'arrival': ?arrival,
      if (dateFrom != null)
        'dateFrom': dateFrom.toIso8601String().substring(0, 10),
      if (dateTo != null) 'dateTo': dateTo.toIso8601String().substring(0, 10),
      'maxWeight': ?maxWeight,
      if (parcelSize != null) 'parcelSize': parcelSize.wireName,
      'lat': ?lat,
      'lng': ?lng,
      'radiusKm': ?radiusKm,
      // Filtre serveur « demandes urgentes » — jamais envoyer urgent=false,
      // seulement présent quand le chip est actif (cf. PR back #112).
      if (urgent == true) 'urgent': true,
      // Filtre serveur « demandes compatibles avec mes trajets actifs »
      // (`GET /package-requests?matchingMyTrips=true`) : restreint aux
      // demandes matchant un trajet du voyageur et trie par score. Même
      // convention que `urgent` : jamais envoyé à false, présent ou absent.
      if (matchingMyTrips == true) 'matchingMyTrips': true,
    };
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/package-requests',
      queryParameters: query,
    );
    return PackageRequestSearchPage.fromJson(response.data!);
  }
}
