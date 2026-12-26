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
  const ShoppingTripReady({
    required this.trip,
    required this.deliveryDate,
    this.maxKg,
  });

  final AnnouncementModel trip;
  final DateTime deliveryDate;

  /// Poids maximum qu'il accepte par commande, nul sans maximum.
  final double? maxKg;
}

/// Complet, parti, ou trop proche du départ pour cette boutique. [traveler] :
/// son nom affiché, vide s'il est inconnu.
final class ShoppingTripGone extends ShoppingTripCheckState {
  const ShoppingTripGone(this.traveler, {this.tooLateFor});

  final String traveler;

  /// Date de son départ quand c'est la boutique qui livre trop tard : lui est
  /// peut-être toujours disponible. Nul sinon.
  final DateTime? tooLateFor;
}

/// Revérifie le voyageur choisi sur l'accueil Shopping au moment de réserver :
/// une copie de plusieurs jours ne suffit pas à envoyer une demande. Le back
/// refait la recherche des voyageurs, réduite à ce trajet
/// ([ShoppingRepository.recheckTrip]).
///
/// Mesure : `shopping_trip_checked` (`outcome` : `ready`, `gone`, `late`,
/// `error`).
class ShoppingTripCheckCubit extends Cubit<ShoppingTripCheckState> {
  ShoppingTripCheckCubit(
    this._shopping,
    this._analytics, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const ShoppingTripCheckNone());

  final ShoppingRepository _shopping;
  final AnalyticsService _analytics;
  final DateTime Function() _clock;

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
      if (found != null) {
        _log('ready');
        emit(
          ShoppingTripReady(
            trip: found.trip,
            deliveryDate: found.deliveryDate,
            maxKg: found.maxKg,
          ),
        );
        return;
      }
      final late = _tooSlow(choice, merchantCodes);
      _log(late ? 'late' : 'gone');
      emit(
        ShoppingTripGone(
          choice.travelerName,
          tooLateFor: late ? choice.departureDate : null,
        ),
      );
    } on Object catch (e) {
      if (isClosed) return;
      _log('error', code: unwrapDioError(e).code);
      emit(const ShoppingTripCheckNone());
    }
  }

  /// L'accueil disait déjà qu'une des boutiques livre après son départ.
  bool _tooSlow(ShoppingTripChoice choice, List<String> merchantCodes) {
    final today = _clock().toUtc();
    final codes = merchantCodes.isEmpty ? const [null] : merchantCodes;
    return codes.any(
      (code) => choice.timingOf(code, today: today) is ShoppingShopLate,
    );
  }

  void _log(String outcome, {String? code}) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.shoppingTripChecked,
      properties: {'outcome': outcome, 'error_code': ?code},
    ),
  );
}
