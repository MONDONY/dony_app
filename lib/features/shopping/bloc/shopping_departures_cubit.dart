import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/data/models/shopping_departure.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Voyageurs montrés avant « Voir plus de voyageurs » : au-delà, les
/// boutiques sortiraient de l'écran.
const int kShoppingDeparturesPreview = 3;

/// Où en est l'accueil Shopping.
enum ShoppingDeparturesStatus {
  /// Première lecture, ou nouvelle ville.
  loading,

  /// Aucune ville connue : à choisir d'abord.
  needsCity,

  /// Au moins un voyageur part.
  loaded,

  /// Personne ne part vers cette ville.
  empty,

  /// Le back ne sait pas répondre (version antérieure, panne, hors ligne) :
  /// l'accueil d'avant s'affiche, sans message.
  unavailable,
}

/// D'où vient le choix d'un voyageur (mesure `source`).
enum ShoppingDepartureSource {
  /// Ligne de « Qui vous l'apporte ? ».
  list('list'),

  /// Raccourci d'une boutique en retard (« Voir Fanta »).
  lateShop('late_shop'),

  /// Feuille « Collez le lien de l'article ».
  link('link');

  const ShoppingDepartureSource(this.wire);

  final String wire;
}

class ShoppingDeparturesState extends Equatable {
  const ShoppingDeparturesState({
    this.status = ShoppingDeparturesStatus.loading,
    this.destination,
    this.departures = const [],
    this.selectedId,
    this.hasMore = false,
    this.expanded = false,
    this.loadingMore = false,
    this.preparing = false,
    this.goneTraveler,
  });

  final ShoppingDeparturesStatus status;
  final ShoppingDestination? destination;

  /// Départs lus, du plus proche au plus lointain.
  final List<ShoppingDeparture> departures;
  final String? selectedId;
  final bool hasMore;

  /// « Voir plus de voyageurs » touché.
  final bool expanded;
  final bool loadingMore;

  /// « Préparer ma liste » sans voyageur : les boutiques, sans date limite.
  final bool preparing;

  /// Nom du voyageur choisi qui n'est plus disponible, à dire une fois.
  final String? goneTraveler;

  ShoppingDeparture? get selected {
    for (final d in departures) {
      if (d.trip.id == selectedId) return d;
    }
    return null;
  }

  /// Départs montrés : les premiers, plus celui qui est choisi s'il est plus
  /// loin, tous une fois la liste dépliée.
  List<ShoppingDeparture> get visible {
    if (expanded) return departures;
    final head = departures.take(kShoppingDeparturesPreview).toList();
    final chosen = selected;
    return chosen == null || head.contains(chosen) ? head : [...head, chosen];
  }

  bool get canShowMore => visible.length < departures.length || hasMore;

  /// Premier départ qui laisse le temps de commander dans [merchantCode].
  ShoppingDeparture? firstInTimeFor(String merchantCode) {
    for (final d in departures) {
      if (d.orderBefore.containsKey(merchantCode)) return d;
    }
    return null;
  }

  ShoppingDeparturesState copyWith({
    ShoppingDeparturesStatus? status,
    List<ShoppingDeparture>? departures,
    String? selectedId,
    bool? hasMore,
    bool? expanded,
    bool? loadingMore,
    bool? preparing,
    String? Function()? goneTraveler,
  }) => ShoppingDeparturesState(
    status: status ?? this.status,
    destination: destination,
    departures: departures ?? this.departures,
    selectedId: selectedId ?? this.selectedId,
    hasMore: hasMore ?? this.hasMore,
    expanded: expanded ?? this.expanded,
    loadingMore: loadingMore ?? this.loadingMore,
    preparing: preparing ?? this.preparing,
    goneTraveler: goneTraveler != null ? goneTraveler() : this.goneTraveler,
  );

  @override
  List<Object?> get props => [
    status,
    destination,
    departures,
    selectedId,
    hasMore,
    expanded,
    loadingMore,
    preparing,
    goneTraveler,
  ];
}

/// Pilote l'accueil Shopping « voyageur d'abord » : la ville, qui y part, et
/// le voyageur choisi ([ShoppingTripChoiceStore], repris par le site de la
/// boutique et par « Réserver »).
///
/// Ville : la dernière choisie ([ShoppingDestinationMemory]), sinon celle du
/// profil hors du pays de départ, sinon à choisir. Le premier départ est
/// choisi d'office, sauf si le voyageur déjà choisi part toujours.
///
/// Une première lecture en échec passe en
/// [ShoppingDeparturesStatus.unavailable] (accueil d'avant) ; une relecture en
/// échec garde ce qui est affiché.
///
/// Mesures, sans ville ni nom : `shopping_departures_viewed`,
/// `shopping_departures_empty`, `shopping_departures_failed`,
/// `shopping_departure_chosen`, `shopping_destination_changed`.
class ShoppingDeparturesCubit extends Cubit<ShoppingDeparturesState> {
  ShoppingDeparturesCubit(this._shopping, this._memory, this._analytics)
    : super(const ShoppingDeparturesState());

  final ShoppingRepository _shopping;
  final ShoppingDestinationMemory _memory;
  final AnalyticsService _analytics;

  /// Numéro de la dernière lecture : une réponse plus ancienne est ignorée.
  int _generation = 0;

  Future<void> load({String? profileCity, String? profileCountry}) async {
    final destination =
        _memory.last ??
        ShoppingDestination.fromProfile(
          city: profileCity,
          country: profileCountry,
        );
    if (destination == null) {
      emit(
        const ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.needsCity,
        ),
      );
      return;
    }
    await _open(destination);
  }

  /// Nouvelle ville : tout se relit, le voyageur de l'ancienne est oublié.
  Future<void> chooseDestination(ShoppingDestination destination) async {
    _memory.remember(destination);
    if (destination == state.destination &&
        state.status != ShoppingDeparturesStatus.unavailable) {
      return;
    }
    unawaited(_analytics.logEvent(AnalyticsEvents.shoppingDestinationChanged));
    await _open(destination);
  }

  Future<void> _open(ShoppingDestination destination) async {
    emit(ShoppingDeparturesState(destination: destination));
    await _fetch(size: kShoppingDeparturesPageSize, first: true);
  }

  /// Relecture silencieuse au retour sur l'accueil : le trajet choisi a pu se
  /// remplir, ou un autre être choisi dans « Choisir un voyageur ».
  Future<void> refresh() async {
    if (state.destination == null ||
        state.status == ShoppingDeparturesStatus.unavailable ||
        state.status == ShoppingDeparturesStatus.loading) {
      return;
    }
    await _fetch(size: _loadedSize);
  }

  /// « Voir plus de voyageurs » : déplie ce qui est lu, puis allonge la liste.
  Future<void> showMore() async {
    if (state.loadingMore || state.status != ShoppingDeparturesStatus.loaded) {
      return;
    }
    if (!state.expanded && state.departures.length > state.visible.length) {
      emit(state.copyWith(expanded: true));
      return;
    }
    if (!state.hasMore) return;
    emit(state.copyWith(expanded: true, loadingMore: true));
    await _fetch(
      size: (state.departures.length + kShoppingDeparturesPageSize).clamp(
        kShoppingDeparturesPageSize,
        kShoppingDeparturesMax,
      ),
    );
  }

  int get _loadedSize => state.departures.length.clamp(
    kShoppingDeparturesPageSize,
    kShoppingDeparturesMax,
  );

  /// Voyageur touché : les boutiques et les dates suivent sans rechargement.
  void select(String tripId, {required ShoppingDepartureSource source}) {
    final index = state.departures.indexWhere((d) => d.trip.id == tripId);
    final destination = state.destination;
    if (index < 0 || destination == null || tripId == state.selectedId) return;
    emit(state.copyWith(selectedId: tripId));
    ShoppingTripChoiceStore.choose(
      ShoppingTripChoice.of(state.departures[index], destination),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingDepartureChosen,
        properties: {'rank': index + 1, 'source': source.wire},
      ),
    );
  }

  /// « Préparer ma liste » : les boutiques s'ouvrent sans voyageur.
  void prepareList() => emit(state.copyWith(preparing: true));

  /// « Moussa n'est plus disponible » a été dit.
  void goneAcknowledged() => emit(state.copyWith(goneTraveler: () => null));

  Future<void> _fetch({required int size, bool first = false}) async {
    final destination = state.destination!;
    final generation = ++_generation;
    final ShoppingDeparturesPage page;
    try {
      page = await _shopping.shoppingDepartures(
        arrivalCity: destination.city,
        arrivalCountry: destination.countryCode,
        size: size,
      );
    } on Object catch (e) {
      if (isClosed || generation != _generation) return;
      final code = unwrapDioError(e).code;
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.shoppingDeparturesFailed,
          properties: {
            'error_code': code == null || code.isEmpty ? 'unknown' : code,
          },
        ),
      );
      emit(
        first
            ? state.copyWith(status: ShoppingDeparturesStatus.unavailable)
            : state.copyWith(loadingMore: false),
      );
      return;
    }
    if (isClosed || generation != _generation) return;
    _show(page, destination, first: first);
  }

  void _show(
    ShoppingDeparturesPage page,
    ShoppingDestination destination, {
    required bool first,
  }) {
    final before = ShoppingTripChoiceStore.value;
    final departures = page.departures;
    if (departures.isEmpty) {
      ShoppingTripChoiceStore.clear();
      emit(
        ShoppingDeparturesState(
          status: ShoppingDeparturesStatus.empty,
          destination: destination,
          preparing: state.preparing,
        ),
      );
      if (first) {
        unawaited(_analytics.logEvent(AnalyticsEvents.shoppingDeparturesEmpty));
      }
      return;
    }
    final kept = departures.where((d) => d.trip.id == before?.tripId);
    final chosen = kept.isEmpty ? departures.first : kept.first;
    final gone =
        kept.isEmpty &&
        before != null &&
        before.destination == destination &&
        before.travelerName.isNotEmpty;
    ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(chosen, destination));
    emit(
      ShoppingDeparturesState(
        status: ShoppingDeparturesStatus.loaded,
        destination: destination,
        departures: departures,
        selectedId: chosen.trip.id,
        hasMore: page.hasMore && departures.length < kShoppingDeparturesMax,
        expanded: state.expanded,
        goneTraveler: gone ? before.travelerName : null,
      ),
    );
    if (first) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.shoppingDeparturesViewed,
          properties: {'count': departures.length},
        ),
      );
    }
  }
}
