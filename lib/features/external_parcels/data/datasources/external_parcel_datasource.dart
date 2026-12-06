import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_draft.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel_share.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';

/// Routes des colis hors Yadony. Aucune logique : les erreurs remontent en
/// `DioException`, le dépôt s'en charge.
class ExternalParcelDatasource {
  ExternalParcelDatasource(this._apiClient);

  final ApiClient _apiClient;

  /// `POST /external-parcels/photos?announcementId=` : rend la `key` à
  /// joindre à la création.
  Future<String> uploadPhoto(String announcementId, String filePath) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: 'parcel.jpg'),
    });
    final r = await _apiClient.dio.post<Object?>(
      '/external-parcels/photos',
      queryParameters: {'announcementId': announcementId},
      data: form,
    );
    final data = r.data;
    final key = data is Map ? parcelText(data['key']) : null;
    if (key == null) throw const FormatException('Missing photo key');
    return key;
  }

  Future<ExternalParcel> create(
    String announcementId,
    ExternalParcelDraft draft,
  ) async {
    final r = await _apiClient.dio.post<Object?>(
      '/announcements/$announcementId/external-parcels',
      data: draft.toJson(),
    );
    return _parcel(r.data);
  }

  Future<List<ExternalParcel>> listForTrip(String announcementId) async {
    final r = await _apiClient.dio.get<Object?>(
      '/announcements/$announcementId/external-parcels',
    );
    return _list(r.data, ExternalParcel.fromJson);
  }

  Future<ExternalParcelShare> share(String parcelId) async {
    final r = await _apiClient.dio.get<Object?>(
      '/external-parcels/$parcelId/share',
    );
    final data = r.data;
    if (data is! Map || parcelText(data['trackingUrl']) == null) {
      throw const FormatException('Invalid share');
    }
    return ExternalParcelShare.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ExternalParcel> transition(
    String parcelId,
    ExternalParcelAction action,
  ) async {
    final r = await _apiClient.dio.post<Object?>(
      '/external-parcels/$parcelId/${action.path}',
    );
    return _parcel(r.data);
  }

  Future<ExternalParcel> answerDelivery(
    String parcelId,
    ExternalDeliveryAnswer answer,
  ) async {
    final r = await _apiClient.dio.post<Object?>(
      '/external-parcels/$parcelId/delivery-answer',
      data: {'answer': answer.wire},
    );
    return _parcel(r.data);
  }

  Future<MyExternalParcel> claimByNumber(String trackingNumber) =>
      _claim({'trackingNumber': trackingNumber});

  Future<MyExternalParcel> claimByToken(String token) =>
      _claim({'token': token});

  Future<List<MyExternalParcel>> mine() async {
    final r = await _apiClient.dio.get<Object?>('/me/external-parcels');
    return _list(r.data, MyExternalParcel.fromJson);
  }

  Future<MyExternalParcel> _claim(Map<String, String> body) async {
    final r = await _apiClient.dio.post<Object?>(
      '/me/external-parcels/claim',
      data: body,
    );
    final data = r.data;
    final parcel = data is Map
        ? MyExternalParcel.fromJson(Map<String, dynamic>.from(data))
        : null;
    if (parcel == null) throw const FormatException('Invalid parcel');
    return parcel;
  }

  static ExternalParcel _parcel(Object? data) {
    final parcel = data is Map
        ? ExternalParcel.fromJson(Map<String, dynamic>.from(data))
        : null;
    if (parcel == null) throw const FormatException('Invalid parcel');
    return parcel;
  }

  /// Liste tolérante : une ligne illisible est écartée, un corps qui n'est
  /// pas une liste donne une liste vide.
  static List<T> _list<T>(
    Object? data,
    T? Function(Map<String, dynamic>) decode,
  ) => [
    if (data is List)
      for (final item in data)
        if (item is Map) ?decode(Map<String, dynamic>.from(item)),
  ];
}
