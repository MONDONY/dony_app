import 'dart:async';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Boutiques de la vitrine « achat en ligne ».
///
/// L'état démarre sur la vitrine embarquée ([kEmbeddedShoppingMerchants]) :
/// l'écran n'attend jamais le réseau, et un échec de lecture la laisse en
/// place (le dépôt la renvoie déjà). Le back n'est interrogé que si la
/// fonction est allumée ([shoppingEnabled]) : drapeau éteint, aucun appel.
class ShoppingMerchantsCubit extends Cubit<List<ShoppingMerchant>> {
  ShoppingMerchantsCubit(this._repository) : super(kEmbeddedShoppingMerchants);

  final IShoppingMerchantsRepository _repository;

  bool _requested = false;

  /// Lit la vitrine. Une seule fois : les appels suivants ne font rien. Un
  /// appel fait drapeau éteint ne compte pas, la lecture reste possible une
  /// fois la fonction allumée.
  Future<void> load() async {
    if (_requested || !shoppingEnabled()) return;
    _requested = true;
    try {
      final merchants = await _repository.merchants();
      if (isClosed || merchants.isEmpty) return;
      emit(merchants);
    } catch (_) {
      // La vitrine embarquée reste affichée : l'écran n'est jamais bloqué
      // par cette lecture.
    }
  }
}
