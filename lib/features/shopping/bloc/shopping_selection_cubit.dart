import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Message à montrer après un geste sur la sélection.
enum ShoppingSelectionNotice {
  /// « Article ajouté à votre sélection ».
  added,

  /// « Cet article était déjà dans votre sélection, il est mis à jour ».
  replaced,

  /// « Votre sélection compte déjà 20 articles… ».
  full,

  /// Panier, caisse, paiement, connexion ou compte : « Ouvrez la page d'un
  /// article pour l'ajouter… ».
  notProductPage,

  /// La page porte un champ de carte ou de mot de passe, ou un cadre de
  /// paiement : « Cette page contient un paiement : elle n'est pas lue… »
  /// (aussi sur une vraie fiche produit qui embarque un cadre Stripe ou
  /// PayPal).
  paymentPage,

  /// « La page vient de changer. Touchez de nouveau le bouton. »
  pageChanged,

  /// « Impossible de lire cet article… ».
  readFailed,

  /// La page ne donne pas les informations de l'article : ajout à la main.
  noInfo,
}

/// État de la sélection Yadony vue depuis un écran.
class ShoppingSelectionState extends Equatable {
  const ShoppingSelectionState({
    this.items = const [],
    this.busy = false,
    this.notice,
  });

  /// Articles de la sélection (toutes boutiques), dans l'ordre d'ajout.
  final List<ShoppingSelectionItem> items;

  /// Une lecture de fiche produit est en cours.
  final bool busy;

  /// Message du dernier geste, nul au début de chaque geste.
  final ShoppingSelectionNotice? notice;

  ShoppingSelectionState copyWith({
    List<ShoppingSelectionItem>? items,
    bool? busy,
    ShoppingSelectionNotice? notice,
    bool clearNotice = false,
  }) => ShoppingSelectionState(
    items: items ?? this.items,
    busy: busy ?? this.busy,
    notice: clearNotice ? null : notice ?? this.notice,
  );

  @override
  List<Object?> get props => [items, busy, notice];
}

/// « Ajouter à ma sélection » sur le site d'un marchand : ce qu'une lecture
/// de fiche produit ([ShoppingProductReader]) devient dans la sélection
/// ([ShoppingSelectionStore], suivie en direct dans [ShoppingSelectionState
/// .items]), le message à montrer et les mesures.
///
/// Mesures : `shopping_selection_item_added` (`merchant`, `source`,
/// `with_price`, `with_image`, `count`) pour un nouvel article ;
/// `shopping_selection_read_failed` (`merchant`, `reason` : nom de
/// [ShoppingProductReadFailure], `no_metadata` ou `full`). `merchant` est le
/// code d'une boutique de la vitrine ([shoppingVitrineAnalyticsCode]),
/// absent pour un autre site. Jamais un nom d'article, une adresse ni un
/// hôte.
class ShoppingSelectionCubit extends Cubit<ShoppingSelectionState> {
  ShoppingSelectionCubit(this._analytics, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(ShoppingSelectionState(items: ShoppingSelectionStore.items)) {
    ShoppingSelectionStore.listenable.addListener(_onStoreChanged);
  }

  final AnalyticsService _analytics;
  final DateTime Function() _clock;

  /// Numéro de l'article suivant : avec l'heure, un identifiant local
  /// unique pour la session.
  static int _sequence = 0;

  void _onStoreChanged() {
    if (isClosed) return;
    emit(state.copyWith(items: ShoppingSelectionStore.items));
  }

  /// Lit la page par [reader] puis l'ajoute ([addFromRead]). Un second
  /// appui pendant la lecture est ignoré (`null`).
  Future<ShoppingSelectionAdd?> addFromPage(
    ShoppingProductReader reader, {
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
  }) async {
    if (isClosed || state.busy) return null;
    emit(state.copyWith(busy: true, clearNotice: true));
    final ShoppingProductRead read;
    try {
      read = await reader.read();
    } catch (_) {
      // Le lecteur ne lève pas ; par sûreté, une lecture ratée.
      return addFromRead(
        const ShoppingProductRefused(ShoppingProductReadFailure.invalidResult),
        merchantKey: merchantKey,
        merchantCode: merchantCode,
        merchantName: merchantName,
      );
    }
    return addFromRead(
      read,
      merchantKey: merchantKey,
      merchantCode: merchantCode,
      merchantName: merchantName,
    );
  }

  /// Ajoute l'article lu ([ShoppingProductFound]) à la sélection.
  ///
  /// Rend l'issue de l'ajout, ou `null` quand rien n'est ajouté (page
  /// refusée, page sans les informations de l'article, cubit fermé).
  Future<ShoppingSelectionAdd?> addFromRead(
    ShoppingProductRead read, {
    required String merchantKey,
    String? merchantCode,
    required String merchantName,
  }) async {
    if (isClosed) return null;
    final merchant = shoppingVitrineAnalyticsCode(merchantCode);
    switch (read) {
      case ShoppingProductRefused(:final reason):
        _logFailed(merchant, reason.name);
        _finish(switch (reason) {
          ShoppingProductReadFailure.blockedPage =>
            ShoppingSelectionNotice.notProductPage,
          ShoppingProductReadFailure.sensitivePage =>
            ShoppingSelectionNotice.paymentPage,
          ShoppingProductReadFailure.pageChanged =>
            ShoppingSelectionNotice.pageChanged,
          ShoppingProductReadFailure.invalidResult =>
            ShoppingSelectionNotice.readFailed,
        });
        return null;
      case ShoppingProductManual():
        _logFailed(merchant, 'no_metadata');
        _finish(ShoppingSelectionNotice.noInfo);
        return null;
      case ShoppingProductFound(:final snapshot):
        final now = _clock();
        final item = ShoppingSelectionItem(
          localId: '${now.microsecondsSinceEpoch}-${_sequence++}',
          merchantKey: merchantKey,
          merchantCode: merchantCode,
          merchantName: merchantName,
          name: snapshot.name,
          priceAmount: snapshot.priceAmount,
          priceCurrency: snapshot.priceCurrency,
          productUrl: snapshot.productUrl,
          imageSourceUrl: snapshot.imageUrl,
          source: ShoppingItemSource.page,
          addedAt: now,
        );
        final result = ShoppingSelectionStore.add(item);
        switch (result) {
          case ShoppingSelectionAdd.added:
            unawaited(
              _analytics.logEvent(
                AnalyticsEvents.shoppingSelectionItemAdded,
                properties: {
                  'merchant': ?merchant,
                  'source': ShoppingItemSource.page.name,
                  'with_price': snapshot.priceAmount != null,
                  'with_image': snapshot.imageUrl != null,
                  'count': ShoppingSelectionStore.items.length,
                },
              ),
            );
            _finish(ShoppingSelectionNotice.added);
          case ShoppingSelectionAdd.replaced:
            _finish(ShoppingSelectionNotice.replaced);
          case ShoppingSelectionAdd.full:
            _logFailed(merchant, 'full');
            _finish(ShoppingSelectionNotice.full);
        }
        return result;
    }
  }

  void _finish(ShoppingSelectionNotice notice) {
    if (isClosed) return;
    emit(
      state.copyWith(
        items: ShoppingSelectionStore.items,
        busy: false,
        notice: notice,
      ),
    );
  }

  void _logFailed(String? merchant, String reason) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingSelectionReadFailed,
        properties: {'merchant': ?merchant, 'reason': reason},
      ),
    );
  }

  @override
  Future<void> close() {
    ShoppingSelectionStore.listenable.removeListener(_onStoreChanged);
    return super.close();
  }
}
