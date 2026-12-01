import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';

/// Routes du travail au magasin (`/company/stores/{id}/parcels`). Aucune
/// logique : les erreurs remontent en `DioException`, le dépôt s'en charge.
class StoreWorkDatasource {
  StoreWorkDatasource(this._apiClient);

  final ApiClient _apiClient;

  Future<StoreParcelPage> listStoreParcels(
    String storeId, {
    required StoreParcelTab tab,
    String? query,
    required int page,
    required int size,
  }) async {
    final q = query?.trim() ?? '';
    final r = await _apiClient.dio.get(
      '/company/stores/$storeId/parcels',
      queryParameters: {
        'tab': tab.wire,
        if (q.isNotEmpty) 'q': q,
        'page': page,
        'size': size,
      },
    );
    final data = r.data;
    return StoreParcelPage.fromJson(
      data is Map<String, dynamic> ? data : const {},
    );
  }
}
