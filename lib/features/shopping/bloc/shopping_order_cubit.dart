import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ShoppingOrderState {
  const ShoppingOrderState();
}

class ShoppingOrderIdle extends ShoppingOrderState {
  const ShoppingOrderIdle();
}

/// Capture de la confirmation en cours d'envoi (`POST /bids/photos`).
class ShoppingOrderUploading extends ShoppingOrderState {
  const ShoppingOrderUploading();
}

/// Commande (ajout, modification ou suppression) en cours d'envoi.
class ShoppingOrderSubmitting extends ShoppingOrderState {
  const ShoppingOrderSubmitting();
}

/// Le back a enregistré le geste et rendu la fiche du colis à jour, qui
/// remplace celle de l'écran. [deleted] : c'était une suppression.
class ShoppingOrderDone extends ShoppingOrderState {
  const ShoppingOrderDone(this.bid, {this.deleted = false});

  final BidModel bid;
  final bool deleted;
}

/// Saisie refusée sans appel réseau, refus du back
/// (`shopping-orders-locked`, `shopping-too-many-orders`,
/// `shopping-invalid-tracking-url`, `invalid-photo-key`,
/// `shopping-invalid-currency`…) ou panne. Le `code` choisit le message du
/// catalogue d'erreurs.
class ShoppingOrderFailure extends ShoppingOrderState {
  const ShoppingOrderFailure(this.error);

  final AppException error;
}

/// Commandes passées par l'expéditeur chez le marchand
/// (`POST|PUT|DELETE /bids/{id}/shopping/orders`).
///
/// Une capture jointe est d'abord téléversée (`uploadOrderCapture`), puis sa
/// clé part dans `captureKey`. Un montant nul ou négatif, un numéro vide ou
/// une devise qui n'a pas trois lettres sont refusés sans appel réseau. Un
/// second geste pendant un envoi est ignoré (double tap).
///
/// Mesures : `shoppingOrderRecorded` à l'ajout accepté, `shoppingOrderFailed`
/// (`action`, `error_code`) à tout refus du back ou panne. Jamais le numéro
/// de commande, le montant ni le lien de suivi ; une saisie refusée sans
/// appel réseau n'est pas mesurée. `merchant` est le code de boutique
/// (`shoppingMerchantAnalyticsCode`), nul pour une boutique libre.
class ShoppingOrderCubit extends Cubit<ShoppingOrderState> {
  ShoppingOrderCubit(this._repository, {AnalyticsService? analytics})
    : _analytics = analytics,
      super(const ShoppingOrderIdle());

  final ShoppingRepository _repository;
  final AnalyticsService? _analytics;

  static final _currency = RegExp(r'^[A-Za-z]{3}$');

  bool get _busy =>
      state is ShoppingOrderUploading || state is ShoppingOrderSubmitting;

  Future<void> addOrder(
    String bidId,
    ShoppingOrderInput input, {
    String? capturePath,
    String? merchant,
  }) => _save(
    input,
    capturePath,
    (ready) => _repository.addOrder(bidId, ready),
    action: 'add',
    merchant: merchant,
  );

  Future<void> updateOrder(
    String bidId,
    String orderId,
    ShoppingOrderInput input, {
    String? capturePath,
    String? merchant,
  }) => _save(
    input,
    capturePath,
    (ready) => _repository.updateOrder(bidId, orderId, ready),
    action: 'update',
    merchant: merchant,
  );

  Future<void> deleteOrder(
    String bidId,
    String orderId, {
    String? merchant,
  }) async {
    if (_busy) return;
    emit(const ShoppingOrderSubmitting());
    try {
      final bid = await _repository.deleteOrder(bidId, orderId);
      if (isClosed) return;
      emit(ShoppingOrderDone(bid, deleted: true));
    } catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      emit(ShoppingOrderFailure(error));
      _logFailed('delete', merchant, error);
    }
  }

  /// Refus du back ou panne (jamais une saisie refusée en local).
  void _logFailed(String action, String? merchant, AppException error) {
    unawaited(
      _analytics?.logEvent(
        AnalyticsEvents.shoppingOrderFailed,
        properties: shoppingEventProperties(
          merchant: merchant,
          action: action,
          errorCode: error.code ?? 'unknown',
        ),
      ),
    );
  }

  Future<void> _save(
    ShoppingOrderInput input,
    String? capturePath,
    Future<BidModel> Function(ShoppingOrderInput ready) send, {
    required String action,
    String? merchant,
  }) async {
    if (_busy) return;
    final invalid = _validate(input);
    if (invalid != null) {
      emit(ShoppingOrderFailure(invalid));
      return;
    }
    var ready = input;
    try {
      if (capturePath != null) {
        emit(const ShoppingOrderUploading());
        final key = await _repository.uploadOrderCapture(capturePath);
        if (isClosed) return;
        ready = ShoppingOrderInput(
          orderNumber: input.orderNumber,
          amount: input.amount,
          currency: input.currency,
          expectedDeliveryDate: input.expectedDeliveryDate,
          trackingUrl: input.trackingUrl,
          captureKey: key,
        );
      }
      emit(const ShoppingOrderSubmitting());
      final bid = await send(ready);
      if (isClosed) return;
      emit(ShoppingOrderDone(bid));
      if (action == 'add') {
        unawaited(
          _analytics?.logEvent(
            AnalyticsEvents.shoppingOrderRecorded,
            properties: shoppingEventProperties(merchant: merchant),
          ),
        );
      }
    } catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      emit(ShoppingOrderFailure(error));
      _logFailed(action, merchant, error);
    }
  }

  /// Champ fautif, sous la forme d'un refus 422 `validation` du back.
  static AppException? _validate(ShoppingOrderInput input) {
    String? field;
    if (input.orderNumber.trim().isEmpty) {
      field = 'orderNumber';
    } else if (!input.amount.isFinite || input.amount <= 0) {
      field = 'amount';
    } else if (!_currency.hasMatch(input.currency.trim())) {
      field = 'currency';
    }
    if (field == null) return null;
    return ValidationException(
      'invalid $field', // i18n-ignore : jamais affiché, le code l'est
      code: 'validation',
      errors: {
        field: const ['invalid'],
      },
    );
  }
}
