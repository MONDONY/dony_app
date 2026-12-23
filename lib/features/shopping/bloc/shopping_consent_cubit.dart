import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_analytics.dart';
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
/// Mesure `shoppingConsentGiven` au succès, `shoppingConsentFailed` (avec
/// `error_code`) à tout refus du back ou panne, avec le seul `merchant` : ni
/// l'adresse, ni le nom sur le colis, ni le message d'erreur ne partent aux
/// analytics.
class ShoppingConsentCubit extends Cubit<ShoppingConsentState> {
  ShoppingConsentCubit(this._repository, {AnalyticsService? analytics})
    : _analytics = analytics,
      super(const ShoppingConsentInitial());

  final ShoppingRepository _repository;
  final AnalyticsService? _analytics;

  /// Double tap pendant l'envoi, ou accord déjà enregistré : ignoré. Après
  /// un échec, un nouvel essai repart. [merchant] : code de boutique à
  /// mesurer (`shoppingMerchantAnalyticsCode`), nul pour une boutique libre.
  /// [fromOption] : adresse et nom réglés sur le trajet, aucune feuille.
  Future<void> submit(
    String bidId,
    ReceptionConsentInput input, {
    String? merchant,
    bool fromOption = false,
  }) async {
    if (state is ShoppingConsentSubmitting || state is ShoppingConsentDone) {
      return;
    }
    emit(const ShoppingConsentSubmitting());
    try {
      await _repository.recordConsent(bidId, input);
      if (isClosed) return;
      emit(const ShoppingConsentDone());
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.shoppingConsentGiven,
          properties: {
            ...shoppingEventProperties(merchant: merchant),
            if (fromOption) 'source': 'option',
          },
        ),
      );
    } catch (e) {
      if (isClosed) return;
      final error = unwrapDioError(e);
      emit(ShoppingConsentFailure(error));
      unawaited(
        _analytics?.logEvent(
          AnalyticsEvents.shoppingConsentFailed,
          properties: shoppingEventProperties(
            merchant: merchant,
            errorCode: error.code ?? 'unknown',
          ),
        ),
      );
    }
  }
}
