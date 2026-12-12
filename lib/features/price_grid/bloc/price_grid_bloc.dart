import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/price_label.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PriceGridBloc extends Bloc<PriceGridEvent, PriceGridState> {
  final PriceGridRepository _repository;
  final AnalyticsService _analytics;

  PriceGridBloc(this._repository, this._analytics)
    : super(const PriceGridInitial()) {
    on<PriceGridLoadRequested>(_onLoad);
    on<PriceGridItemAddRequested>(_onAdd);
    on<PriceGridItemUpdateRequested>(_onUpdate);
    on<PriceGridItemDeleteRequested>(_onDelete);
    on<PriceGridSuggestionsAddRequested>(_onSuggestionsAdd);
  }

  Future<void> _onLoad(
    PriceGridLoadRequested event,
    Emitter<PriceGridState> emit,
  ) async {
    emit(const PriceGridLoading());
    try {
      final items = await _repository.getItems();
      emit(PriceGridLoaded(items));
    } catch (e) {
      emit(PriceGridError(unwrapDioError(e)));
    }
  }

  /// Actions en cours (ajout, modification, suppression) : voir [whenIdle].
  int _pending = 0;
  Completer<bool>? _idle;

  /// Une action du cycle en cours (depuis la dernière fois où rien n'était en
  /// cours) a échoué.
  bool _cycleFailed = false;

  final _saving = ValueNotifier<bool>(false);

  /// Vrai tant qu'une action est en cours. La vitrine s'en sert pour retenir
  /// le retour arrière (bouton, geste, retour Android) jusqu'à la réponse.
  ValueListenable<bool> get saving => _saving;

  /// Ajouts en cours, par libellé normalisé : chacun rend l'article qu'il a
  /// créé ou mis à jour, `null` s'il a échoué. Voir [_onAdd].
  final _addsByLabel = <String, Completer<PriceGridItemModel?>>{};

  /// Se termine quand plus aucune action n'est en cours : tout de suite s'il
  /// n'y en a pas, sinon à la fin de la dernière, réussie ou refusée.
  ///
  /// Rend `false` si l'une des actions attendues a échoué (le message est
  /// déjà parti), `true` sinon, et `true` tout de suite sans action en cours.
  ///
  /// « Terminé » de la vitrine l'attend avant de quitter l'écran : la feuille
  /// d'un objet se ferme dès l'envoi, et quitter avant la réponse ferait
  /// relire une grille où l'article manque encore. Un échec le garde sur la
  /// vitrine, où la carte a repris son état.
  Future<bool> whenIdle() {
    if (_pending == 0) return Future<bool>.value(true);
    return (_idle ??= Completer<bool>()).future;
  }

  void _begin() {
    if (_pending++ > 0) return;
    _cycleFailed = false;
    if (!isClosed) _saving.value = true;
  }

  void _end({required bool ok}) {
    if (!ok) _cycleFailed = true;
    if (--_pending > 0) return;
    if (!isClosed) _saving.value = false;
    final idle = _idle;
    _idle = null;
    idle?.complete(!_cycleFailed);
  }

  @override
  Future<void> close() async {
    await super.close();
    _saving.dispose();
  }

  /// Applique une mutation puis recharge la grille, sans jamais passer par
  /// [PriceGridLoading]. Rend `true` si le serveur a accepté la mutation.
  ///
  /// Un indicateur plein cadre entre l'action et la réponse ferait disparaître
  /// la grille à chaque ajout, modification ou suppression et perdrait la
  /// position de défilement. En cas de refus, l'état d'erreur déclenche le
  /// message puis la grille est relue : une autre action, réussie entre-temps,
  /// y figure (la liste d'avant l'action l'aurait cachée). Si la relecture
  /// échoue aussi, la liste d'avant l'action est rétablie.
  Future<bool> _mutate(
    Emitter<PriceGridState> emit,
    Future<void> Function() action,
  ) async {
    _begin();
    final current = state;
    final previous = current is PriceGridLoaded ? current.items : null;
    var ok = false;
    try {
      try {
        await action();
      } catch (e) {
        emit(PriceGridError(unwrapDioError(e)));
        await _reload(emit, fallback: previous);
        return false;
      }
      ok = true;
      // Le serveur a enregistré : une relecture ratée ne change rien à cela,
      // elle affiche seulement son message.
      try {
        emit(PriceGridLoaded(await _repository.getItems()));
      } catch (e) {
        emit(PriceGridError(unwrapDioError(e)));
        if (previous != null) emit(PriceGridLoaded(previous));
      }
      return true;
    } finally {
      _end(ok: ok);
    }
  }

  Future<void> _reload(
    Emitter<PriceGridState> emit, {
    List<PriceGridItemModel>? fallback,
  }) async {
    try {
      emit(PriceGridLoaded(await _repository.getItems()));
    } catch (_) {
      if (fallback != null) emit(PriceGridLoaded(fallback));
    }
  }

  /// Article enregistré dont le libellé normalisé est [key], s'il existe.
  PriceGridItemModel? _savedItem(String key) {
    final current = state;
    if (key.isEmpty || current is! PriceGridLoaded) return null;
    for (final item in current.items) {
      if (normalizePriceLabel(item.label) == key) return item;
    }
    return null;
  }

  /// Jamais deux articles du même nom : la feuille d'un objet se ferme dès
  /// l'envoi et sa carte reste « à prendre » jusqu'à la réponse, un second
  /// toucher renverrait le même ajout (le serveur ne refuse pas les doublons).
  ///
  /// Un ajout d'un article déjà enregistré (même libellé normalisé) le met à
  /// jour au nouveau prix. Un ajout du même libellé arrivé pendant qu'un autre
  /// est en cours attend sa fin, puis met à jour l'article créé.
  ///
  /// `price_grid_item_added` et `price_grid_created` ne partent que pour une
  /// vraie création ; `price_grid_created` marque le tout premier article :
  /// c'est ce qui rend l'outil « grille de prix » prêt. Jamais le libellé ni
  /// le prix : seulement l'origine de l'article et la clé de l'objet de la
  /// vitrine.
  Future<void> _onAdd(
    PriceGridItemAddRequested event,
    Emitter<PriceGridState> emit,
  ) async {
    final key = normalizePriceLabel(event.label);
    final earlier = key.isEmpty ? null : _addsByLabel[key]?.future;
    final done = Completer<PriceGridItemModel?>();
    if (key.isNotEmpty) _addsByLabel[key] = done;

    PriceGridItemModel? result;
    var created = false;
    var wasEmpty = false;
    final ok = await _mutate(emit, () async {
      final existing =
          (earlier == null ? null : await earlier) ?? _savedItem(key);
      if (existing != null) {
        result = await _repository.updateItem(
          itemId: existing.id,
          label: existing.label,
          unitPriceNet: event.unitPriceNet,
        );
        return;
      }
      final current = state;
      wasEmpty = current is PriceGridLoaded && current.items.isEmpty;
      result = await _repository.addItem(
        label: event.label,
        unitPriceNet: event.unitPriceNet,
      );
      created = true;
    });
    done.complete(ok ? result : null);
    if (identical(_addsByLabel[key], done)) _addsByLabel.remove(key);

    if (!ok || !created) return;
    final source = event.source;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.priceGridItemAdded,
        properties: source == null
            ? null
            : {
                'source': source,
                if (event.catalogKey != null) 'catalog_key': event.catalogKey!,
              },
      ),
    );
    if (wasEmpty) {
      unawaited(_analytics.logEvent(AnalyticsEvents.priceGridCreated));
    }
  }

  /// Les articles partent un par un, dans l'ordre proposé, puis la grille
  /// est relue une seule fois. Un article refusé (doublon, borne) n'arrête
  /// pas les suivants : la grille finale dit ce qui a été retenu.
  Future<void> _onSuggestionsAdd(
    PriceGridSuggestionsAddRequested event,
    Emitter<PriceGridState> emit,
  ) async {
    if (event.suggestions.isEmpty) return;
    final current = state;
    final wasEmpty = current is PriceGridLoaded && current.items.isEmpty;
    var added = 0;
    final ok = await _mutate(emit, () async {
      Object? firstError;
      for (final suggestion in event.suggestions) {
        try {
          await _repository.addItem(
            label: suggestion.label,
            unitPriceNet: suggestion.unitPriceNet,
          );
          added++;
        } catch (e) {
          firstError ??= e;
        }
      }
      if (added == 0 && firstError != null) throw firstError;
    });
    if (!ok || added == 0) return;
    for (var i = 0; i < added; i++) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.priceGridItemAdded,
          properties: const {'source': 'route_suggestion'},
        ),
      );
    }
    if (wasEmpty) {
      unawaited(_analytics.logEvent(AnalyticsEvents.priceGridCreated));
    }
  }

  Future<void> _onUpdate(
    PriceGridItemUpdateRequested event,
    Emitter<PriceGridState> emit,
  ) => _mutate(
    emit,
    () => _repository.updateItem(
      itemId: event.itemId,
      label: event.label,
      unitPriceNet: event.unitPriceNet,
    ),
  );

  Future<void> _onDelete(
    PriceGridItemDeleteRequested event,
    Emitter<PriceGridState> emit,
  ) => _mutate(emit, () => _repository.deleteItem(event.itemId));
}
