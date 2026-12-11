import 'package:dony/features/matching/data/models/grid_preview_item.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TripWizardGridState extends Equatable {
  const TripWizardGridState({this.loaded = false, this.items = const []});

  /// Une lecture de la grille du profil a abouti.
  final bool loaded;

  /// Articles de la grille du profil, dans la devise active du voyageur.
  final List<GridPreviewItem> items;

  /// Le voyageur a déjà une grille (au moins un article).
  bool get hasGrid => items.isNotEmpty;

  @override
  List<Object?> get props => [loaded, items];
}

/// Grille de prix par article du profil, lue pour l'écran « kilos et prix » du
/// parcours « Publier un trajet ». Fournie au niveau du parcours : la grille
/// lue survit au va-et-vient entre les écrans.
///
/// Une lecture en échec ne dit rien à l'écran (aperçu non bloquant) : l'état
/// reste tel quel, sans grille connue.
class TripWizardGridCubit extends Cubit<TripWizardGridState> {
  TripWizardGridCubit(this._repository) : super(const TripWizardGridState());

  final PriceGridRepository _repository;
  bool _reading = false;

  /// Première lecture. Sans effet si la grille est déjà lue ou en cours de
  /// lecture.
  Future<void> load() async {
    if (state.loaded) return;
    await _read();
  }

  /// Relit la grille, au retour de l'éditeur du profil.
  Future<void> refresh() => _read();

  Future<void> _read() async {
    if (_reading) return;
    _reading = true;
    try {
      final items = await _repository.getItems();
      if (isClosed) return;
      emit(
        TripWizardGridState(
          loaded: true,
          items: [
            for (final e in items)
              GridPreviewItem(
                id: e.id,
                label: e.label,
                unitPriceDisplay: e.unitPriceDisplay,
                unitPriceNet: e.unitPriceNet,
              ),
          ],
        ),
      );
    } catch (_) {
      // Aperçu seulement : une grille illisible n'arrête pas la publication.
    } finally {
      _reading = false;
    }
  }
}
