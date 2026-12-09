import 'package:dony/features/price_grid/data/models/public_price_grid.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Onglets de la vitrine d'un GP Pro.
enum GpProShowcaseTab { trips, prices, reviews, info }

enum GpProGridStatus { idle, loading, loaded, absent }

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
  GpProShowcaseCubit(this._repository) : super(const GpProShowcaseState());

  final PriceGridRepository _repository;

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

  void selectTab(GpProShowcaseTab tab) => emit(state.copyWith(tab: tab));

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
