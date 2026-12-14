import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_datasource.dart';
import 'package:flutter/foundation.dart';

abstract class IShoppingMerchantsRepository {
  /// Vitrine servie par le back, mise en cache en mémoire pour la session.
  /// Sur 404, erreur réseau, corps invalide ou liste sans boutique valide,
  /// retourne [kEmbeddedShoppingMerchants] : ne lève jamais, la vitrine ne
  /// doit jamais être bloquée par cet appel.
  Future<List<ShoppingMerchant>> merchants();
}

class ShoppingMerchantsRepository implements IShoppingMerchantsRepository {
  ShoppingMerchantsRepository(this._datasource);

  final ShoppingMerchantsDatasource _datasource;
  List<ShoppingMerchant>? _cache;

  @override
  Future<List<ShoppingMerchant>> merchants() async {
    final cached = _cache;
    if (cached != null) return cached;
    try {
      final merchants = await _datasource.getMerchants();
      if (merchants.isEmpty) return kEmbeddedShoppingMerchants;
      return _cache = List.unmodifiable(merchants);
    } catch (e) {
      debugPrint(
        '[ShoppingMerchantsRepository] fallback to embedded merchants: $e', // i18n-ignore
      );
      return kEmbeddedShoppingMerchants;
    }
  }
}
