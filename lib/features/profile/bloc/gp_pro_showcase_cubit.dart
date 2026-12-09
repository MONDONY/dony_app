import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Onglets de la vitrine d'un GP Pro.
enum GpProShowcaseTab { trips, prices, reviews, info }

enum GpProGridStatus { idle, loading, loaded, absent }

/// Actions de la barre du bas de la vitrine, telles que mesurées.
enum GpProShowcaseAction {
  sendParcel('send_parcel'),
  chooseTrip('choose_trip'),
  message('message');

  const GpProShowcaseAction(this.analyticsName);
  final String analyticsName;
}

class GpProShowcaseState extends Equatable {
  const GpProShowcaseState({
    this.tab = GpProShowcaseTab.trips,
    this.gridStatus = GpProGridStatus.idle,
    this.grid,
    this.quantities = const {},
  });

  final GpProShowcaseTab tab;
  final GpProGridStatus gridStatus;
  final PublicPriceGrid? grid;

  /// Articles choisis dans l'onglet Prix : libellé → quantité (> 0).
  final Map<String, int> quantities;

  int get selectedCount => quantities.values.fold(0, (a, b) => a + b);

  /// Total indicatif aux prix du profil ; le prix du trajet choisi fait foi.
  double get total {
    final g = grid;
    if (g == null) return 0;
    var sum = 0.0;
    quantities.forEach((label, qty) {
      sum += (g.find(label)?.unitPriceDisplay ?? 0) * qty;
    });
    return sum;
  }

  GpProShowcaseState copyWith({
    GpProShowcaseTab? tab,
    GpProGridStatus? gridStatus,
    PublicPriceGrid? grid,
    bool clearGrid = false,
    Map<String, int>? quantities,
  }) => GpProShowcaseState(
    tab: tab ?? this.tab,
    gridStatus: gridStatus ?? this.gridStatus,
    grid: clearGrid ? null : grid ?? this.grid,
    quantities: quantities ?? this.quantities,
  );

  @override
  List<Object?> get props => [tab, gridStatus, grid, quantities];
}

/// État de la vitrine d'un GP Pro : onglet affiché, prix par article et
/// articles choisis avant d'envoyer un colis.
class GpProShowcaseCubit extends Cubit<GpProShowcaseState> {
  GpProShowcaseCubit(this._repository, this._analytics)
    : super(const GpProShowcaseState());

  final PriceGridRepository _repository;
  final AnalyticsService _analytics;

  /// Sans grille à montrer (pas de prix, back antérieur, réseau), l'onglet
  /// Prix se replie sur le prix au kilo : jamais d'erreur affichée ici.
  Future<void> load(String travelerId) async {
    emit(state.copyWith(gridStatus: GpProGridStatus.loading, clearGrid: true));
    PublicPriceGrid? grid;
    try {
      grid = await _repository.getPublicGrid(travelerId);
    } catch (_) {
      grid = null;
    }
    if (isClosed) return;
    emit(
      grid == null
          ? state.copyWith(gridStatus: GpProGridStatus.absent, clearGrid: true)
          : state.copyWith(gridStatus: GpProGridStatus.loaded, grid: grid),
    );
  }

  void selectTab(GpProShowcaseTab tab) {
    if (tab == state.tab) return;
    emit(state.copyWith(tab: tab));
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.gpShowcaseTabSelected,
        properties: {'tab': tab.name},
      ),
    );
  }

  /// Action de la barre du bas touchée, avant d'ouvrir la suite.
  void trackAction(GpProShowcaseAction action, {required int tripCount}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.gpShowcaseActionTapped,
        properties: {
          'action': action.analyticsName,
          'items': state.selectedCount,
          'trips': tripCount,
        },
      ),
    );
  }

  void increment(String label) {
    if (state.grid?.find(label) == null) return;
    emit(
      state.copyWith(
        quantities: {
          ...state.quantities,
          label: (state.quantities[label] ?? 0) + 1,
        },
      ),
    );
  }

  void decrement(String label) {
    final current = state.quantities[label];
    if (current == null) return;
    final next = Map<String, int>.of(state.quantities);
    if (current <= 1) {
      next.remove(label);
    } else {
      next[label] = current - 1;
    }
    emit(state.copyWith(quantities: next));
  }

  void clearSelection() => emit(state.copyWith(quantities: const {}));
}
