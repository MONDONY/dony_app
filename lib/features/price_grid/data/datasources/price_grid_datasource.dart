import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';

class PriceGridDatasource {
  final ApiClient _apiClient;

  PriceGridDatasource(this._apiClient);

  Future<List<PriceGridItemModel>> getItems() async {
    final response = await _apiClient.dio.get('/travelers/me/price-grid');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected List from API'); // i18n-ignore
    }
    return data
        .map((e) => PriceGridItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PriceGridItemModel> addItem({
    required String label,
    required double unitPriceNet,
  }) async {
    final response = await _apiClient.dio.post(
      '/travelers/me/price-grid/items',
      data: {'label': label, 'unitPriceNet': unitPriceNet},
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected Map from API'); // i18n-ignore
    }
    return PriceGridItemModel.fromJson(data);
  }

  Future<PriceGridItemModel> updateItem({
    required String itemId,
    required String label,
    required double unitPriceNet,
  }) async {
    final response = await _apiClient.dio.put(
      '/travelers/me/price-grid/items/$itemId',
      data: {'label': label, 'unitPriceNet': unitPriceNet},
    );
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Expected Map from API'); // i18n-ignore
    }
    return PriceGridItemModel.fromJson(data);
  }

  Future<void> deleteItem(String itemId) =>
      _apiClient.dio.delete('/travelers/me/price-grid/items/$itemId');

  Future<List<PriceGridItemModel>> reorder(List<String> orderedIds) async {
    final response = await _apiClient.dio.put(
      '/travelers/me/price-grid/reorder',
      // Le back attend un objet {orderedIds: [...]} (PriceGridReorderRequest) :
      // une liste brute était refusée en 400 (YADONY-BACK-STAGING-H).
      data: {'orderedIds': orderedIds},
    );
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected List from API'); // i18n-ignore
    }
    return data
        .map((e) => PriceGridItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Prix par article d'un GP Pro, lus depuis son profil. `null` quand il n'y
  /// en a pas à montrer : pas GP Pro ou masqué (404), back antérieur (405).
  Future<PublicPriceGrid?> getPublicGrid(String travelerId) async {
    try {
      final response = await _apiClient.dio.get(
        '/travelers/$travelerId/price-grid',
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return PublicPriceGrid.fromJson(data);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 404 || code == 405) return null;
      rethrow;
    }
  }
}
