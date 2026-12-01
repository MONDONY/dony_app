import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/core/utils/server_date_time.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/tracking/data/models/batch_result.dart';
import 'package:dony/features/tracking/data/models/qr_code_model.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/models/tracking_search_model.dart';
import 'package:dony/features/tracking/data/models/trip_scan_history_entry_model.dart';

typedef ConfirmationCodeResult = ({
  String? code,
  DateTime? expiresAt,
  bool publicPageVisible,
});

/// Demande de nouveau code de retrait transmise à l'expéditeur (FLUTTER-G2).
typedef PickupCodeRequestResult = ({
  DateTime? requestedAt,
  DateTime? nextRequestAllowedAt,
});

class TrackingRepository {
  final ApiClient _apiClient;

  TrackingRepository(this._apiClient);

  Future<QrCodeModel> getQrCode(String bidId) async {
    final response = await _apiClient.dio.get('/tracking/$bidId/qr-code');
    return QrCodeModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<TrackingSearchModel> searchByTrackingNumber(String number) async {
    final response = await _apiClient.dio.get(
      '/tracking/search',
      queryParameters: {'number': number},
    );
    return TrackingSearchModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Étape d'un colis (`POST /tracking/events`) : `DEPART`, `TRANSIT` ou
  /// `STORE_ARRIVAL` (colis reçu au magasin d'arrivée). Le back répond 201
  /// quand il crée l'étape et 200 quand elle existait déjà (rejeu
  /// idempotent) : [TrackingEventModel.replayed]. Le rejeu d'un
  /// `STORE_ARRIVAL` porte `actorName` et `scannedAt` (« Colis déjà reçu »).
  Future<TrackingEventModel> postScan({
    required String bidId,
    required String eventType,
    double? gpsLat,
    double? gpsLon,
    String? gpsLabel,
    String? photoUrl,
    DateTime? offlineTimestamp,
    ScanMethod? scanMethod,
    String? trackingNumber,
  }) async {
    final response = await _apiClient.dio.post(
      '/tracking/events',
      data: {
        'bidId': bidId,
        'eventType': eventType,
        'gpsLat': ?gpsLat,
        'gpsLon': ?gpsLon,
        'gpsLabel': ?gpsLabel,
        'photoUrl': ?photoUrl,
        'scanMethod': ?scanMethod?.wire,
        // Remise du colis (DEPART) : numéro de suivi donné par l'expéditeur.
        'trackingNumber': ?trackingNumber,
        if (offlineTimestamp != null)
          'offlineTimestamp': offlineTimestamp.toUtc().toIso8601String(),
      },
    );
    final event = TrackingEventModel.fromJson(
      response.data as Map<String, dynamic>,
    );
    return response.statusCode == 200 ? event.asReplayed() : event;
  }

  /// « Remettre les N colis » (magasinier de départ) ou « J'ai pris les
  /// colis » (voyageur) : tous les colis du trajet reçus au départ passent en
  /// route. Rejouable : les colis déjà en route comptent dans
  /// [BatchResult.alreadyDone]. 404 quand la fonction des magasins est
  /// éteinte côté back.
  Future<BatchResult> handOverToCarrier(
    String announcementId, {
    DateTime? offlineTimestamp,
  }) async {
    final response = await _apiClient.dio.post(
      '/tracking/announcements/$announcementId/handover-to-carrier',
      data: _batchBody(offlineTimestamp),
    );
    return BatchResult.fromHandoverJson(response.data);
  }

  /// « Je suis arrivé » et réception groupée au magasin d'arrivée : une
  /// étape `STORE_ARRIVAL` par colis parti. Rejouable.
  ///
  /// Fonction des magasins absente (404 `store-not-found` drapeau éteint, ou
  /// 404 sans code d'un back plus ancien) : repli sur `mark-arrived`, le
  /// geste du voyageur d'avant les magasins. Le trajet est relu avant : le
  /// back remplace les instructions par celles du corps, un `null` effacerait
  /// celles déjà posées. Instructions présentes : renvoyées telles quelles ;
  /// absentes ou vides : corps `{}` (rien à effacer, l'arrivée reste
  /// possible) ; lecture du trajet en échec : l'erreur remonte, aucun
  /// `mark-arrived` (la file réessaie). Le résultat d'un repli vaut zéro
  /// colis, sans arrivée au magasin. Tout autre refus remonte.
  Future<BatchResult> arrived(
    String announcementId, {
    DateTime? offlineTimestamp,
  }) async {
    try {
      final response = await CompanyStoresRepository.guardFeature(
        () => _apiClient.dio.post<Object?>(
          '/tracking/announcements/$announcementId/arrived',
          data: _batchBody(offlineTimestamp),
        ),
        storeNotFoundIsAbsent: true,
      );
      return BatchResult.fromArrivedJson(response.data);
    } on StoresUnavailableException {
      final instructions = await _arrivalInstructionsOf(announcementId);
      await _apiClient.dio.post<Object?>(
        '/announcements/$announcementId/mark-arrived',
        data: {'arrivalInstructions': ?instructions},
      );
      return const BatchResult(done: 0, alreadyDone: 0);
    }
  }

  /// Instructions de retrait déjà posées sur le trajet, `null` si absentes
  /// ou vides. Une lecture en échec remonte.
  Future<String?> _arrivalInstructionsOf(String announcementId) async {
    final response = await _apiClient.dio.get<Object?>(
      '/announcements/$announcementId',
    );
    final data = response.data;
    final raw = data is Map ? data['arrivalInstructions'] : null;
    return raw is String && raw.trim().isNotEmpty ? raw : null;
  }

  /// Corps facultatif d'un lot : l'heure du geste mis en file hors ligne.
  static Map<String, dynamic> _batchBody(DateTime? offlineTimestamp) => {
    if (offlineTimestamp != null)
      'offlineTimestamp': offlineTimestamp.toUtc().toIso8601String(),
  };

  Future<List<TrackingEventModel>> getEvents(String bidId) async {
    final response = await _apiClient.dio.get('/tracking/$bidId/events');
    final list = response.data as List<dynamic>;
    return list
        .map((e) => TrackingEventModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<TripScanHistoryEntryModel>> getTripScanHistory(
    String announcementId,
  ) async {
    final response = await _apiClient.dio.get(
      '/tracking/announcements/$announcementId/events',
    );
    final list = response.data as List<dynamic>;
    return list
        .map(
          (e) => TripScanHistoryEntryModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }

  Future<String> uploadTrackingPhoto(String bidId, String filePath) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: 'scan.jpg'),
      'bidId': bidId,
    });
    final response = await _apiClient.dio.post(
      '/storage/upload/tracking',
      data: formData,
    );
    return (response.data as Map<String, dynamic>)['key'] as String;
  }

  Future<ConfirmationCodeResult> refreshCode(String bidId) async {
    final response = await _apiClient.dio.post('/tracking/$bidId/refresh-code');
    final data = response.data as Map<String, dynamic>;
    final rawExpiry = data['expiresAt'] as String?;
    return (
      code: data['confirmationCode'] as String?,
      expiresAt: rawExpiry != null ? DateTime.parse(rawExpiry) : null,
      publicPageVisible: data['publicPageVisible'] as bool? ?? false,
    );
  }

  /// Le voyageur demande à l'expéditeur un nouveau code de retrait, bloqué ou
  /// expiré (`POST /tracking/{bidId}/request-code`, yadony-back #461,
  /// FLUTTER-G2). Erreurs : 403 `forbidden`, 409 `code-request-not-allowed` /
  /// `code-still-valid`, 429 `code-request-too-soon` avec
  /// `nextRequestAllowedAt` et `retryAfterSeconds`.
  Future<PickupCodeRequestResult> requestNewCode(String bidId) async {
    final response = await _apiClient.dio.post('/tracking/$bidId/request-code');
    final data = response.data is Map
        ? response.data as Map<String, dynamic>
        : const <String, dynamic>{};
    DateTime? date(String key) {
      final raw = data[key];
      if (raw is! String || raw.trim().isEmpty) return null;
      try {
        return parseServerDateTime(raw);
      } on FormatException {
        return null;
      }
    }

    return (
      requestedAt: date('requestedAt'),
      nextRequestAllowedAt: date('nextRequestAllowedAt'),
    );
  }

  Future<ConfirmationCodeResult> setConfirmationCodePublicVisible(
    String bidId, {
    required bool visible,
  }) async {
    final response = await _apiClient.dio.post(
      '/tracking/$bidId/confirmation-code/public',
      queryParameters: {'visible': visible},
    );
    final data = response.data as Map<String, dynamic>;
    final rawExpiry = data['expiresAt'] as String?;
    return (
      code: data['confirmationCode'] as String?,
      expiresAt: rawExpiry != null ? DateTime.parse(rawExpiry) : null,
      publicPageVisible: data['publicPageVisible'] as bool? ?? false,
    );
  }

  Future<TrackingEventModel> confirmDelivery({
    required String bidId,
    required String code,
    String? photoUrl,
    ScanMethod? scanMethod,
    double? gpsLat,
    double? gpsLon,
    String? gpsLabel,
  }) async {
    final response = await _apiClient.dio.post(
      '/tracking/$bidId/confirm-delivery',
      data: {
        'confirmationCode': code,
        'photoUrl': ?photoUrl,
        'scanMethod': ?scanMethod?.wire,
        'gpsLat': ?gpsLat,
        'gpsLon': ?gpsLon,
        'gpsLabel': ?gpsLabel,
      },
    );
    return TrackingEventModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Lien `wa.me` qui prévient le destinataire sans compte d'un colis arrivé
  /// au magasin (`GET /company/stores/{storeId}/parcels/{bidId}/notify-link`,
  /// audité côté back). Demandé seulement au toucher de « Prévenir par
  /// WhatsApp » : l'URL porte le numéro du destinataire, elle n'est jamais
  /// gardée, journalisée ni envoyée en analytics. 422
  /// `recipient-not-notifiable` quand le destinataire a un compte, que le
  /// colis n'est pas arrivé ou que son numéro est inutilisable.
  Future<String> notifyLink({
    required String storeId,
    required String bidId,
  }) async {
    final response = await _apiClient.dio.get<Object?>(
      '/company/stores/$storeId/parcels/$bidId/notify-link',
    );
    final data = response.data;
    final url = data is Map ? data['url'] : null;
    if (url is! String || url.trim().isEmpty) {
      // Pas d'URL dans le message : elle porte un numéro.
      throw StateError('notify-link without url'); // i18n-ignore
    }
    return url.trim();
  }

  /// Problème constaté au guichet (`POST /reports/parcel-issue`, spec §9) :
  /// [reason] parmi `PARCEL_DAMAGED`, `PARCEL_OPENED`, `WRONG_PARCEL`,
  /// `PARCEL_MISSING` ; [photoKey] d'une photo déjà envoyée par
  /// `POST /reports/photos` ; [side] `DEPARTURE` ou `ARRIVAL` selon le
  /// passage (sans lui, un magasinier d'arrivée qui signale avant la
  /// réception reçoit 403 `wrong-store`). Rend `true` quand le signalement
  /// est créé (201), `false` quand le même était déjà ouvert (200).
  Future<bool> parcelIssue({
    required String bidId,
    required String reason,
    String? photoKey,
    String? side,
  }) async {
    final response = await _apiClient.dio.post<Object?>(
      '/reports/parcel-issue',
      data: {
        'bidId': bidId,
        'reason': reason,
        'photoKey': ?photoKey,
        'side': ?side,
      },
    );
    return response.statusCode != 200;
  }
}
