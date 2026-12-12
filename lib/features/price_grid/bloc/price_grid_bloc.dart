import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/price_grid/bloc/price_grid_event.dart';
import 'package:dony/features/price_grid/bloc/price_grid_state.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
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
  Completer<void>? _idle;

  /// Se termine quand plus aucune action n'est en cours : tout de suite s'il
  /// n'y en a pas, sinon à la fin de la dernière, réussie ou refusée.
  ///
  /// « Terminé » de la vitrine l'attend avant de quitter l'écran : la feuille
  /// d'un objet se ferme dès l'envoi, et quitter avant la réponse ferait
  /// relire une grille où l'article manque encore.
  Future<void> whenIdle() {
    if (_pending == 0) return Future<void>.value();
    return (_idle ??= Completer<void>()).future;
  }

  /// Applique une mutation puis recharge la grille, sans jamais passer par
  /// [PriceGridLoading].
  ///
  /// Un indicateur plein cadre entre l'action et la réponse ferait disparaître
  /// la grille à chaque ajout, modification ou suppression et perdrait la
  /// position de défilement. En cas d'échec, l'état d'erreur déclenche le
  /// message puis la liste précédente est rétablie : le serveur, lui, n'a rien
  /// changé.
  Future<bool> _mutate(
    Emitter<PriceGridState> emit,
    Future<void> Function() action,
  ) async {
    _pending++;
    final current = state;
    final previous = current is PriceGridLoaded ? current.items : null;
    try {
      await action();
      emit(PriceGridLoaded(await _repository.getItems()));
      return true;
    } catch (e) {
      emit(PriceGridError(unwrapDioError(e)));
      if (previous != null) emit(PriceGridLoaded(previous));
      return false;
    } finally {
      _pending--;
      if (_pending == 0) {
        final idle = _idle;
        _idle = null;
        idle?.complete();
      }
    }
  }

  /// `price_grid_created` marque le tout premier article : c'est ce qui rend
  /// l'outil « grille de prix » prêt. Jamais le libellé ni le prix : seulement
  /// l'origine de l'article et la clé de l'objet de la vitrine.
  Future<void> _onAdd(
    PriceGridItemAddRequested event,
    Emitter<PriceGridState> emit,
  ) async {
    final current = state;
    final wasEmpty = current is PriceGridLoaded && current.items.isEmpty;
    final ok = await _mutate(
      emit,
      () => _repository.addItem(
        label: event.label,
        unitPriceNet: event.unitPriceNet,
      ),
    );
    if (!ok) return;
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
