import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_option_form_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Je reçois des achats en ligne » du trajet en cours de publication. Reprend
/// le dernier réglage du voyageur (une adresse et un nom ne se disent qu'une
/// fois), et part une fois le trajet créé ([applyTo]).
///
/// `null` : rien à proposer (pas encore lu, back sans cette option, compte hors
/// du drapeau, panne).
class ShoppingOptionDraftCubit extends Cubit<TripShoppingOption?> {
  ShoppingOptionDraftCubit(this._shopping, this._analytics) : super(null);

  final ShoppingRepository _shopping;
  final AnalyticsService _analytics;

  /// Attente la plus longue avant l'écran de succès du trajet : au-delà,
  /// l'option se règle depuis le trajet.
  static const applyTimeout = Duration(seconds: 10);

  Future<void> load() async {
    if (state != null) return;
    try {
      final last = await _shopping.lastTripOption();
      if (isClosed) return;
      // Adresse supprimée du carnet : à choisir de nouveau, donc éteinte.
      final option = last ?? const TripShoppingOption();
      emit(option.withEnabled(enabled: option.ready));
    } on Object {
      // Rien à proposer : la publication reste celle d'avant.
    }
  }

  void changed(TripShoppingOption option) => emit(option);

  /// Enregistre l'option du trajet créé [tripId]. Faux : refusée ou impossible,
  /// à dire au voyageur (le trajet, lui, est publié). Éteinte : rien à envoyer.
  Future<bool> applyTo(String tripId) async {
    final option = state;
    if (option == null || !option.ready) return true;
    try {
      final saved = await _shopping
          .saveTripOption(tripId, option)
          .timeout(applyTimeout);
      logShoppingOptionSaved(_analytics, saved, 'publish');
      return true;
    } on Object catch (e) {
      logShoppingOptionFailed(_analytics, unwrapDioError(e), 'publish');
      return false;
    }
  }
}
