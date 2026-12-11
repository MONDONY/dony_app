import 'dart:async';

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

  /// Lecture en cours ; `null` au repos.
  Completer<void>? _inFlight;

  /// Une relecture a été demandée pendant une lecture : elle repart dès que
  /// la lecture en cours a fini, pour ne pas perdre ce que l'éditeur vient
  /// d'enregistrer.
  bool _again = false;

  /// Première lecture. Sans effet si la grille est déjà lue ; si une lecture
  /// est en cours, attend sa fin.
  Future<void> load() {
    if (state.loaded) return Future<void>.value();
    final running = _inFlight;
    if (running != null) return running.future;
    return _read();
  }

  /// Relit la grille, au retour de l'éditeur du profil. Pendant une lecture,
  /// la relecture suit la lecture en cours.
  Future<void> refresh() => _read();

  Future<void> _read() {
    final running = _inFlight;
    if (running != null) {
      _again = true;
      return running.future;
    }
    final done = _inFlight = Completer<void>();
    unawaited(
      _run().whenComplete(() {
        _inFlight = null;
        done.complete();
      }),
    );
    return done.future;
  }

  Future<void> _run() async {
    do {
      _again = false;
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
      }
    } while (_again && !isClosed);
  }
}
