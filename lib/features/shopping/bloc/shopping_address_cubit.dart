import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ShoppingAddressState {
  const ShoppingAddressState();
}

final class ShoppingAddressLoading extends ShoppingAddressState {
  const ShoppingAddressLoading();
}

/// L'adresse du voyageur est là, rien n'est encore commandé.
final class ShoppingAddressReady extends ShoppingAddressState {
  const ShoppingAddressReady(this.bid);

  final BidModel bid;
}

/// L'écran n'a plus lieu d'être : commande déjà enregistrée, adresse pas
/// encore donnée, colis remis ou annulé. La fiche du colis prend sa place.
final class ShoppingAddressMoved extends ShoppingAddressState {
  const ShoppingAddressMoved();
}

final class ShoppingAddressFailed extends ShoppingAddressState {
  const ShoppingAddressFailed(this.error);

  final AppException error;
}

/// Lit le colis de « Faites livrer chez Moussa » (`GET /bids/{id}`), puis le
/// relit au retour du site du marchand : une commande a pu y être
/// enregistrée.
///
/// Juste après un paiement, le back peut ne pas encore servir l'adresse : le
/// colis est relu [_retries] fois avant de renvoyer à la fiche.
class ShoppingAddressCubit extends Cubit<ShoppingAddressState> {
  ShoppingAddressCubit(
    this._bids, {
    Duration retryDelay = const Duration(seconds: 2),
  }) : _retryDelay = retryDelay,
       super(const ShoppingAddressLoading());

  final BidRepository _bids;
  final Duration _retryDelay;

  static const _retries = 3;

  /// Statuts où l'accord vient d'aboutir et l'adresse arrive.
  static const _settling = {
    'AWAITING_PAYMENT',
    'PENDING',
    'PAYMENT_ESCROWED',
    'ACCEPTED',
  };

  bool _reading = false;

  Future<void> load(String bidId) async {
    if (_reading || isClosed) return;
    _reading = true;
    if (state is ShoppingAddressFailed) emit(const ShoppingAddressLoading());
    try {
      for (var attempt = 0; ; attempt++) {
        final bid = await _bids.getBidById(bidId);
        if (isClosed) return;
        if (_ready(bid)) {
          emit(ShoppingAddressReady(bid));
          return;
        }
        final waiting =
            bid.isShopping &&
            _settling.contains(bid.status) &&
            bid.shopping?.receptionAddress == null &&
            (bid.shopping?.orders.isEmpty ?? true);
        if (!waiting || attempt >= _retries) {
          emit(const ShoppingAddressMoved());
          return;
        }
        await Future<void>.delayed(_retryDelay);
        if (isClosed) return;
      }
    } on Object catch (e) {
      if (isClosed) return;
      // Une relecture en échec garde l'adresse affichée.
      if (state is! ShoppingAddressReady) {
        emit(ShoppingAddressFailed(unwrapDioError(e)));
      }
    } finally {
      _reading = false;
    }
  }

  static bool _ready(BidModel bid) =>
      bid.isShopping &&
      bid.shopping?.receptionAddress != null &&
      shoppingAwaitsOrder(bid);
}
