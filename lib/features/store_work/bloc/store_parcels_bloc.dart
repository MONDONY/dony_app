import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

sealed class StoreParcelsEvent extends Equatable {
  const StoreParcelsEvent();

  @override
  List<Object?> get props => [];
}

/// Lit (ou relit) la première page de l'onglet courant. [trackView] :
/// ouverture de l'écran (vue tracée).
class StoreParcelsRequested extends StoreParcelsEvent {
  const StoreParcelsRequested({this.trackView = false});

  final bool trackView;

  @override
  List<Object?> get props => [trackView];
}

class StoreParcelsTabChanged extends StoreParcelsEvent {
  const StoreParcelsTabChanged(this.tab);

  final StoreParcelTab tab;

  @override
  List<Object?> get props => [tab];
}

/// Saisie du champ de recherche : la recherche part 400 ms après la
/// dernière touche.
class StoreParcelsQueryChanged extends StoreParcelsEvent {
  const StoreParcelsQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// « Voir plus » : ajoute la page suivante.
class StoreParcelsMoreRequested extends StoreParcelsEvent {
  const StoreParcelsMoreRequested();
}

/// « Scanner un colis » touché depuis « Colis du magasin ».
class StoreParcelsScanTapped extends StoreParcelsEvent {
  const StoreParcelsScanTapped();
}

/// Paramètres de création d'un [StoreParcelsBloc] par GetIt.
class StoreParcelsArgs {
  const StoreParcelsArgs(
    this.storeId, {
    this.initialTab = StoreParcelTab.toReceive,
  });

  final String storeId;
  final StoreParcelTab initialTab;
}

enum StoreParcelsStatus { loading, loaded, unavailable, failure }

class StoreParcelsState extends Equatable {
  const StoreParcelsState({
    this.status = StoreParcelsStatus.loading,
    this.tab = StoreParcelTab.toReceive,
    this.query = '',
    this.items = const [],
    this.page = 0,
    this.last = true,
    this.loadingMore = false,
    this.totals = const {},
    this.error,
    this.moreError,
  });

  final StoreParcelsStatus status;
  final StoreParcelTab tab;

  /// Recherche en cours (texte nettoyé), vide sans recherche.
  final String query;
  final List<StoreParcelModel> items;
  final int page;
  final bool last;
  final bool loadingMore;

  /// Nombre de colis de chaque onglet, sans recherche.
  final Map<StoreParcelTab, int> totals;
  final AppException? error;
  final AppException? moreError;

  StoreParcelsState copyWith({
    StoreParcelsStatus? status,
    StoreParcelTab? tab,
    String? query,
    List<StoreParcelModel>? items,
    int? page,
    bool? last,
    bool? loadingMore,
    Map<StoreParcelTab, int>? totals,
    AppException? error,
    AppException? moreError,
    bool clearErrors = false,
  }) => StoreParcelsState(
    status: status ?? this.status,
    tab: tab ?? this.tab,
    query: query ?? this.query,
    items: items ?? this.items,
    page: page ?? this.page,
    last: last ?? this.last,
    loadingMore: loadingMore ?? this.loadingMore,
    totals: totals ?? this.totals,
    error: clearErrors ? null : (error ?? this.error),
    moreError: clearErrors ? null : (moreError ?? this.moreError),
  );

  @override
  List<Object?> get props => [
    status,
    tab,
    query,
    items,
    page,
    last,
    loadingMore,
    totals,
    error,
    moreError,
  ];
}

/// « Colis du magasin » (écran 31) et liste « À recevoir » de l'onglet Suivi
/// d'un magasinier : deux onglets, recherche par numéro ou prénom, pages de
/// [StoreWorkRepository.pageSize]. Jamais de téléphone ni de nom complet :
/// le back ne les envoie pas, le modèle ne les lit pas.
class StoreParcelsBloc extends Bloc<StoreParcelsEvent, StoreParcelsState> {
  StoreParcelsBloc(
    this._repository,
    this._analytics,
    this._storeId, {
    StoreParcelTab initialTab = StoreParcelTab.toReceive,
  }) : super(StoreParcelsState(tab: initialTab)) {
    on<StoreParcelsRequested>(_onRequested, transformer: _restartable());
    on<StoreParcelsTabChanged>(_onTabChanged, transformer: _restartable());
    on<StoreParcelsQueryChanged>(
      _onQueryChanged,
      transformer: (events, mapper) =>
          events.debounceTime(searchDebounce).switchMap(mapper),
    );
    on<StoreParcelsMoreRequested>(_onMore);
    on<StoreParcelsScanTapped>(
      (_, _) => unawaited(
        _analytics.logEvent(
          AnalyticsEvents.storeWorkScanOpened,
          properties: {'source': 'store_parcels'},
        ),
      ),
    );
  }

  /// Attente après la dernière touche avant de chercher.
  static const searchDebounce = Duration(milliseconds: 400);

  final StoreWorkRepository _repository;
  final AnalyticsService _analytics;
  final String _storeId;

  String get storeId => _storeId;

  static EventTransformer<E> _restartable<E>() =>
      (events, mapper) => events.switchMap(mapper);

  Future<void> _onRequested(
    StoreParcelsRequested event,
    Emitter<StoreParcelsState> emit,
  ) => _loadFirst(emit, trackView: event.trackView);

  Future<void> _onTabChanged(
    StoreParcelsTabChanged event,
    Emitter<StoreParcelsState> emit,
  ) async {
    if (event.tab == state.tab) return;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.storeParcelsTabChanged,
        properties: {'tab': event.tab.analyticsName},
      ),
    );
    emit(
      state.copyWith(
        tab: event.tab,
        status: StoreParcelsStatus.loading,
        items: const [],
        clearErrors: true,
      ),
    );
    await _loadFirst(emit);
  }

  Future<void> _onQueryChanged(
    StoreParcelsQueryChanged event,
    Emitter<StoreParcelsState> emit,
  ) async {
    final query = event.query.trim();
    if (query == state.query) return;
    emit(state.copyWith(query: query));
    await _loadFirst(emit, searched: query.isNotEmpty);
  }

  Future<void> _loadFirst(
    Emitter<StoreParcelsState> emit, {
    bool trackView = false,
    bool searched = false,
  }) async {
    final tab = state.tab;
    final query = state.query;
    try {
      final page = await _repository.listStoreParcels(
        _storeId,
        tab: tab,
        query: query,
      );
      // Onglet ou recherche changés pendant l'appel : réponse périmée.
      if (state.tab != tab || state.query != query) return;
      final totals = {...state.totals};
      if (query.isEmpty) totals[tab] = page.totalElements;
      emit(
        state.copyWith(
          status: StoreParcelsStatus.loaded,
          items: page.content,
          page: page.page,
          last: page.last,
          loadingMore: false,
          totals: totals,
          clearErrors: true,
        ),
      );
      if (trackView) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.storeParcelsViewed,
            properties: {
              'tab': tab.analyticsName,
              'count': page.content.length,
              'has_more': !page.last,
            },
          ),
        );
      }
      if (searched) {
        unawaited(
          _analytics.logEvent(
            AnalyticsEvents.storeParcelsSearched,
            properties: {'matches': page.totalElements},
          ),
        );
      }
      await _loadOtherTotal(emit, tab);
    } on StoresUnavailableException {
      // Réponse périmée (onglet ou recherche changés) : comme une page.
      if (state.tab != tab || state.query != query) return;
      emit(state.copyWith(status: StoreParcelsStatus.unavailable));
    } catch (e) {
      if (state.tab != tab || state.query != query) return;
      final error = unwrapDioError(e);
      emit(state.copyWith(status: StoreParcelsStatus.failure, error: error));
      _logFailure(error);
    }
  }

  /// Compteur de l'autre onglet, lu une fois, sans bruit en cas d'échec.
  Future<void> _loadOtherTotal(
    Emitter<StoreParcelsState> emit,
    StoreParcelTab current,
  ) async {
    final other = current == StoreParcelTab.toReceive
        ? StoreParcelTab.toDeliver
        : StoreParcelTab.toReceive;
    if (state.totals.containsKey(other)) return;
    try {
      final count = await _repository.parcelCount(_storeId, other);
      emit(state.copyWith(totals: {...state.totals, other: count}));
    } catch (_) {
      // Compteur absent : l'onglet s'affiche sans nombre.
    }
  }

  Future<void> _onMore(
    StoreParcelsMoreRequested event,
    Emitter<StoreParcelsState> emit,
  ) async {
    if (state.status != StoreParcelsStatus.loaded ||
        state.last ||
        state.loadingMore) {
      return;
    }
    final tab = state.tab;
    final query = state.query;
    emit(state.copyWith(loadingMore: true, clearErrors: true));
    try {
      final page = await _repository.listStoreParcels(
        _storeId,
        tab: tab,
        query: query,
        page: state.page + 1,
      );
      // Onglet ou recherche changés pendant l'appel : page ignorée.
      if (state.tab != tab || state.query != query) return;
      emit(
        state.copyWith(
          items: [...state.items, ...page.content],
          page: page.page,
          last: page.last,
          loadingMore: false,
        ),
      );
    } catch (e) {
      final error = unwrapDioError(e);
      emit(state.copyWith(loadingMore: false, moreError: error));
      _logFailure(error);
    }
  }

  void _logFailure(AppException error) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.storeParcelsLoadFailed,
      properties: {'error_code': error.code ?? 'unknown'},
    ),
  );
}
