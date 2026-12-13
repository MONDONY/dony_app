import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ShoppingConsentState {
  const ShoppingConsentState();
}

class ShoppingConsentInitial extends ShoppingConsentState {
  const ShoppingConsentInitial();
}

class ShoppingConsentSubmitting extends ShoppingConsentState {
  const ShoppingConsentSubmitting();
}

/// Accord enregistré par le back : le voyageur peut accepter ou contre-offrir.
class ShoppingConsentDone extends ShoppingConsentState {
  const ShoppingConsentDone();
}

/// Refus du back (`shopping-consent-locked`, adresse incomplète, adresse du
/// carnet introuvable…) ou panne réseau. Le `code` choisit le message du
/// catalogue d'erreurs.
class ShoppingConsentFailure extends ShoppingConsentState {
  const ShoppingConsentFailure(this.error);

  final AppException error;
}

/// Accord de réception du voyageur pour un colis achat en ligne
/// (`PUT /bids/{id}/shopping/reception-consent`) : adresse, nom sur le colis
/// et case cochée.
///
/// Aucune mesure ici : l'adresse et le nom ne partent jamais aux analytics
/// (l'événement de l'accord est posé avec les autres mesures shopping).
class ShoppingConsentCubit extends Cubit<ShoppingConsentState> {
  ShoppingConsentCubit(this._repository)
    : super(const ShoppingConsentInitial());

  final ShoppingRepository _repository;

  /// Double tap pendant l'envoi, ou accord déjà enregistré : ignoré. Après
  /// un échec, un nouvel essai repart.
  Future<void> submit(String bidId, ReceptionConsentInput input) async {
    if (state is ShoppingConsentSubmitting || state is ShoppingConsentDone) {
      return;
    }
    emit(const ShoppingConsentSubmitting());
    try {
      await _repository.recordConsent(bidId, input);
      if (isClosed) return;
      emit(const ShoppingConsentDone());
    } catch (e) {
      if (isClosed) return;
      emit(ShoppingConsentFailure(unwrapDioError(e)));
    }
  }
}
