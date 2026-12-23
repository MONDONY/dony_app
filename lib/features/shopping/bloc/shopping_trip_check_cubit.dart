import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class ShoppingTripCheckState {
  const ShoppingTripCheckState();
}

/// Rien à vérifier (aucun voyageur choisi), ou relecture impossible : la liste
/// des voyageurs s'affiche, comme sans choix.
final class ShoppingTripCheckNone extends ShoppingTripCheckState {
  const ShoppingTripCheckNone();
}

final class ShoppingTripChecking extends ShoppingTripCheckState {
  const ShoppingTripChecking();
}

/// Le voyageur peut recevoir la commande : la proposition s'ouvre avec lui.
final class ShoppingTripReady extends ShoppingTripCheckState {
  const ShoppingTripReady({required this.trip, required this.deliveryDate});

  final AnnouncementModel trip;
  final DateTime deliveryDate;
}

/// Complet, parti, ou trop proche du départ pour cette boutique. [traveler] :
/// son nom affiché, vide s'il est inconnu.
final class ShoppingTripGone extends ShoppingTripCheckState {
  const ShoppingTripGone(this.traveler);

  final String traveler;
}

/// Revérifie le voyageur choisi sur l'accueil Shopping au moment de réserver :
/// une copie de plusieurs jours ne suffit pas à envoyer une demande. Le back
/// refait la recherche des voyageurs, réduite à ce trajet
/// ([ShoppingRepository.recheckTrip]).
///
/// Mesure : `shopping_trip_checked` (`outcome` : `ready`, `gone`, `error`).
class ShoppingTripCheckCubit extends Cubit<ShoppingTripCheckState> {
  ShoppingTripCheckCubit(this._shopping, this._analytics)
    : super(const ShoppingTripCheckNone());

  final ShoppingRepository _shopping;
  final AnalyticsService _analytics;

  Future<void> check(
    ShoppingTripChoice? choice, {
    required List<String> merchantCodes,
  }) async {
    if (choice == null) return;
    emit(const ShoppingTripChecking());
    try {
      final found = await _shopping.recheckTrip(
        choice.tripId,
        merchantCodes: merchantCodes,
        arrivalCountry: choice.destination.countryCode,
        arrivalCity: choice.destination.city,
      );
      if (isClosed) return;
      _log(found == null ? 'gone' : 'ready');
      emit(
        found == null
            ? ShoppingTripGone(choice.travelerName)
            : ShoppingTripReady(
                trip: found.trip,
                deliveryDate: found.deliveryDate,
              ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      _log('error', code: unwrapDioError(e).code);
      emit(const ShoppingTripCheckNone());
    }
  }

  void _log(String outcome, {String? code}) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.shoppingTripChecked,
      properties: {'outcome': outcome, 'error_code': ?code},
    ),
  );
}
