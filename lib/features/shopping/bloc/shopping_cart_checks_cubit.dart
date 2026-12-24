import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/data/shopping_cart_checks_vault.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Repère d'un article dans la liste à cocher : son identifiant, ou sa place
/// quand le back ne l'a pas servi.
String shoppingCartItemKey(ShoppingItem item) =>
    item.id.isEmpty ? 'position-${item.position}' : item.id;

/// Liste à cocher d'un colis : [keys] tous ses articles, [checked] ceux déjà
/// dans le panier. [collapsed] : la liste laisse la place à la page.
class ShoppingCartChecksState extends Equatable {
  const ShoppingCartChecksState({
    this.keys = const [],
    this.checked = const {},
    this.collapsed = false,
  });

  final List<String> keys;
  final Set<String> checked;
  final bool collapsed;

  int get total => keys.length;
  int get done => keys.where(checked.contains).length;
  bool get allDone => keys.isNotEmpty && done == total;

  ShoppingCartChecksState copyWith({Set<String>? checked, bool? collapsed}) =>
      ShoppingCartChecksState(
        keys: keys,
        checked: checked ?? this.checked,
        collapsed: collapsed ?? this.collapsed,
      );

  @override
  List<Object?> get props => [keys, checked, collapsed];
}

/// « Mettez ces articles dans le panier » : ce que le client a déjà mis dans le
/// panier de la boutique, pour le colis qu'il commande. L'app ne remplit pas le
/// panier et ne le lit pas : c'est lui qui coche, et ses cases sont gardées
/// 7 jours par colis ([ShoppingCartChecksVault]).
///
/// Mesures : `shopping_cart_item_checked` (`checked`, `done`, `total`) et
/// `shopping_cart_item_opened`, jamais un nom ni un lien d'article.
class ShoppingCartChecksCubit extends Cubit<ShoppingCartChecksState> {
  ShoppingCartChecksCubit(this._vault, this._analytics)
    : super(const ShoppingCartChecksState());

  final ShoppingCartChecksVault _vault;
  final AnalyticsService _analytics;

  String? _bidId;
  String? _merchant;

  /// Une case a changé avant la fin de la relecture : elle l'emporte.
  bool _touched = false;

  /// Prépare la liste du colis [bid], une fois par colis.
  Future<void> start(BidModel bid) async {
    if (_bidId == bid.id) return;
    _bidId = bid.id;
    _touched = false;
    _merchant = shoppingVitrineAnalyticsCode(bid.shopping?.merchantCode);
    final items = bid.shopping?.items ?? const <ShoppingItem>[];
    final keys = [for (final item in items) shoppingCartItemKey(item)];
    emit(ShoppingCartChecksState(keys: keys));
    final saved = await _vault.read(bid.id);
    if (isClosed || _touched || _bidId != bid.id) return;
    final known = saved.intersection(keys.toSet());
    if (known.isEmpty) return;
    final next = state.copyWith(checked: known);
    // Tout est déjà dans le panier : la liste reste repliée.
    emit(next.copyWith(collapsed: next.allDone));
  }

  void toggle(String key) {
    final bidId = _bidId;
    if (isClosed || bidId == null || !state.keys.contains(key)) return;
    _touched = true;
    final adding = !state.checked.contains(key);
    final checked = adding
        ? {...state.checked, key}
        : state.checked.difference({key});
    final next = state.copyWith(checked: checked);
    emit(next.copyWith(collapsed: adding && next.allDone));
    unawaited(_vault.write(bidId, checked));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingCartItemChecked,
        properties: {
          ...shoppingEventProperties(merchant: _merchant),
          'checked': adding,
          'done': next.done,
          'total': next.total,
        },
      ),
    );
  }

  /// « Ouvrir » : la page de l'article se charge dans le même écran. [fold] :
  /// petit téléphone, la liste laisse la place à la page.
  void opened({required bool fold}) {
    if (isClosed) return;
    if (fold) emit(state.copyWith(collapsed: true));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingCartItemOpened,
        properties: shoppingEventProperties(merchant: _merchant),
      ),
    );
  }

  void toggleCollapsed() {
    if (isClosed) return;
    emit(state.copyWith(collapsed: !state.collapsed));
  }
}
