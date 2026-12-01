import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Côté du trajet : départ (remise des colis) ou arrivée (livraison).
enum TripStoreSide {
  departure('departure'),
  arrival('arrival');

  const TripStoreSide(this.analytics);

  /// Valeur de la propriété `side` des événements.
  final String analytics;
}

class TripStoresState extends Equatable {
  const TripStoresState({
    this.stores = const [],
    this.departureLocked = false,
    this.arrivalLocked = false,
  });

  /// Magasins actifs de la société, proposés en tête des feuilles d'adresse.
  /// Vide pour tout autre compte, ou quand le serveur ne les propose pas : la
  /// feuille reste alors celle d'avant.
  final List<StoreModel> stores;

  /// Le serveur a refusé de changer ce côté : un colis y est déjà passé.
  final bool departureLocked;
  final bool arrivalLocked;

  bool lockedFor(TripStoreSide side) => switch (side) {
    TripStoreSide.departure => departureLocked,
    TripStoreSide.arrival => arrivalLocked,
  };

  TripStoresState copyWith({
    List<StoreModel>? stores,
    bool? departureLocked,
    bool? arrivalLocked,
  }) => TripStoresState(
    stores: stores ?? this.stores,
    departureLocked: departureLocked ?? this.departureLocked,
    arrivalLocked: arrivalLocked ?? this.arrivalLocked,
  );

  @override
  List<Object?> get props => [stores, departureLocked, arrivalLocked];
}

/// « Mes magasins » dans le formulaire d'un trajet (création ou
/// modification, maquettes 6 et 7).
///
/// Seule une société lit ses magasins : pour tout autre compte, aucun appel
/// n'est fait et les feuilles d'adresse gardent leur comportement. Une
/// lecture ratée ou un serveur sans la fonction ne montre rien non plus :
/// les magasins sont un raccourci, jamais un passage obligé.
class TripStoresCubit extends Cubit<TripStoresState> {
  TripStoresCubit(this._repository, this._analytics)
    : super(const TripStoresState());

  final CompanyStoresRepository _repository;
  final AnalyticsService _analytics;

  Future<void> load({required bool isCompany}) async {
    if (!isCompany) return;
    try {
      final stores = await _repository.listStores();
      if (isClosed) return;
      emit(state.copyWith(stores: stores.where((s) => !s.isArchived).toList()));
    } catch (_) {
      // Fonction absente ou lecture ratée : la feuille reste celle d'avant.
    }
  }

  /// Un magasin vient d'être choisi pour [side] ([edit] : modification d'un
  /// trajet publié). Ni nom ni adresse dans la mesure.
  void storeChosen(TripStoreSide side, {required bool edit}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.tripStoreChosen,
        properties: {'side': side.analytics, 'mode': edit ? 'edit' : 'create'},
      ),
    );
  }

  /// Refus du serveur sur un côté déjà figé (409 `departure-store-locked`,
  /// `arrival-store-locked`) : ce côté ne se change plus dans le formulaire.
  /// Rend le côté figé, `null` pour tout autre refus.
  TripStoreSide? lockFromError(AppException error) {
    final side = switch (error.code) {
      'departure-store-locked' => TripStoreSide.departure,
      'arrival-store-locked' => TripStoreSide.arrival,
      _ => null,
    };
    if (side == null) return null;
    emit(
      state.copyWith(
        departureLocked: side == TripStoreSide.departure ? true : null,
        arrivalLocked: side == TripStoreSide.arrival ? true : null,
      ),
    );
    return side;
  }
}
