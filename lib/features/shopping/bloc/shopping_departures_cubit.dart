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

  /// Autre date du voyageur choisi.
  date('date'),

  /// Raccourci d'une boutique en retard (« Voir Fanta », « Voir le 9 janv. »).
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
    this.expanded = false,
    this.preparing = false,
    this.goneTraveler = false,
  });

  final ShoppingDeparturesStatus status;
  final ShoppingDestination? destination;

  /// Départs lus, dans l'ordre du back : les voyageurs qui reçoivent des
  /// achats en ligne d'abord, puis du plus proche au plus lointain.
  final List<ShoppingDeparture> departures;
  final String? selectedId;

  /// « Voir plus de voyageurs » touché.
  final bool expanded;

  /// « Préparer ma liste » sans voyageur : les boutiques, sans date limite.
  final bool preparing;

  /// Le voyageur choisi n'est plus disponible, à dire une fois.
  final bool goneTraveler;

  ShoppingDeparture? get selected {
    for (final d in departures) {
      if (d.trip.id == selectedId) return d;
    }
    return null;
  }

  /// Une ligne par voyageur, dans l'ordre de leur premier départ.
  List<ShoppingTraveler> get travelers =>
      ShoppingTraveler.group(departures, selectedId: selectedId);

  /// Voyageurs montrés : les premiers, plus celui qui est choisi s'il est plus
  /// loin, tous une fois la liste dépliée.
  List<ShoppingTraveler> get visible {
    final all = travelers;
    return [
      for (final (i, t) in all.indexed)
        if (expanded ||
            i < kShoppingDeparturesPreview ||
            t.selected(selectedId) != null)
          t,
    ];
  }

  bool get canShowMore => visible.length < travelers.length;

  /// Départ le plus proche qui laisse le temps, au [today], de commander dans
  /// l'une des boutiques [merchantCodes].
  ShoppingDeparture? firstInTimeFor(
    Iterable<String> merchantCodes, {
    required DateTime today,
  }) {
    ShoppingDeparture? nearest;
    for (final d in departures) {
      if (merchantCodes.every((c) => d.orderDayFor(c, today: today) == null)) {
        continue;
      }
      if (nearest == null ||
          d.trip.departureDate.isBefore(nearest.trip.departureDate)) {
        nearest = d;
      }
    }
    return nearest;
  }

  ShoppingDeparturesState copyWith({
    ShoppingDeparturesStatus? status,
    List<ShoppingDeparture>? departures,
    String? selectedId,
    bool? expanded,
    bool? preparing,
    bool? goneTraveler,
  }) => ShoppingDeparturesState(
    status: status ?? this.status,
    destination: destination,
    departures: departures ?? this.departures,
    selectedId: selectedId ?? this.selectedId,
    expanded: expanded ?? this.expanded,
    preparing: preparing ?? this.preparing,
    goneTraveler: goneTraveler ?? this.goneTraveler,
  );

  @override
  List<Object?> get props => [
    status,
    destination,
    departures,
    selectedId,
    expanded,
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
/// [ShoppingDeparturesStatus.unavailable] (accueil d'avant), réessayée par
/// [retry] ; une relecture en échec garde ce qui est affiché.
///
/// Mesures, sans ville ni nom : `shopping_departures_viewed`,
/// `shopping_departures_empty`, `shopping_departures_failed`,
/// `shopping_departure_chosen`, `shopping_destination_changed`.
class ShoppingDeparturesCubit extends Cubit<ShoppingDeparturesState> {
  ShoppingDeparturesCubit(
    this._shopping,
    this._memory,
    this._analytics, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const ShoppingDeparturesState());

  final ShoppingRepository _shopping;
  final ShoppingDestinationMemory _memory;
  final AnalyticsService _analytics;
  final DateTime Function() _clock;

  /// Jour UTC, comme le back : une date limite passée depuis la lecture ne se
  /// montre plus.
  DateTime get today => _clock().toUtc();

  /// Numéro de la dernière lecture : une réponse plus ancienne est ignorée.
  int _generation = 0;

  /// La ville vient du profil et aucun départ ne l'a encore confirmée. Elle se
  /// tape à la main (« Cocody », « Thies ») : sans départ, elle est peut-être
  /// mal nommée. La demander vaut mieux que d'affirmer que personne ne part.
  bool _unsureCity = false;

  Future<void> load({String? profileCity, String? profileCountry}) async {
    final known = _memory.last;
    final destination =
        known ??
        ShoppingDestination.fromProfile(
          city: profileCity,
          country: profileCountry,
        );
    if (destination == null) {
      _askCity();
      return;
    }
    _unsureCity = known == null;
    await _open(destination);
  }

  void _askCity() => emit(
    const ShoppingDeparturesState(status: ShoppingDeparturesStatus.needsCity),
  );

  /// Nouvelle ville : tout se relit, le voyageur de l'ancienne est oublié.
  Future<void> chooseDestination(ShoppingDestination destination) async {
    _memory.remember(destination);
    if (destination == state.destination &&
        state.status != ShoppingDeparturesStatus.unavailable) {
      return;
    }
    unawaited(_analytics.logEvent(AnalyticsEvents.shoppingDestinationChanged));
    _unsureCity = false;
    await _open(destination);
  }

  Future<void> _open(ShoppingDestination destination) async {
    _memory.use(destination);
    // Voyageur d'une autre ville : oublié tout de suite. Si la lecture échoue,
    // « Réserver » ne doit pas partir avec lui.
    final chosen = ShoppingTripChoiceStore.value;
    if (chosen != null && chosen.destination != destination) {
      ShoppingTripChoiceStore.clear();
    }
    emit(ShoppingDeparturesState(destination: destination));
    await _fetch(first: true);
  }

  /// L'accueil d'avant s'affiche après un échec : nouvel essai (connexion
  /// retrouvée, app reprise), sans rien montrer tant qu'il n'aboutit pas.
  Future<void> retry() async {
    if (state.destination == null ||
        state.status != ShoppingDeparturesStatus.unavailable) {
      return;
    }
    await _fetch(first: true);
  }

  /// Relecture silencieuse au retour sur l'accueil : le trajet choisi a pu se
  /// remplir, ou un autre être choisi dans « Choisir un voyageur ».
  Future<void> refresh() async {
    if (state.destination == null ||
        state.status == ShoppingDeparturesStatus.unavailable ||
        state.status == ShoppingDeparturesStatus.loading) {
      return;
    }
    await _fetch();
  }

  /// « Voir plus de voyageurs ».
  void showMore() => emit(state.copyWith(expanded: true));

  /// Départ touché : les boutiques et les dates suivent sans rechargement.
  void select(String tripId, {required ShoppingDepartureSource source}) {
    final index = state.departures.indexWhere((d) => d.trip.id == tripId);
    final destination = state.destination;
    if (index < 0 ||
        destination == null ||
        (tripId == state.selectedId &&
            tripId == ShoppingTripChoiceStore.value?.tripId)) {
      return;
    }
    emit(state.copyWith(selectedId: tripId));
    final rank = state.travelers.indexWhere((t) => t.selected(tripId) != null);
    ShoppingTripChoiceStore.choose(
      ShoppingTripChoice.of(state.departures[index], destination),
    );
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingDepartureChosen,
        properties: {'rank': rank + 1, 'source': source.wire},
      ),
    );
  }

  /// « Préparer ma liste » : les boutiques s'ouvrent sans voyageur.
  void prepareList() => emit(state.copyWith(preparing: true));

  /// « Votre voyageur n'est plus disponible » a été dit.
  void goneAcknowledged() => emit(state.copyWith(goneTraveler: false));

  Future<void> _fetch({bool first = false}) async {
    final destination = state.destination!;
    final generation = ++_generation;
    final ShoppingDeparturesPage page;
    try {
      page = await _shopping.shoppingDepartures(
        arrivalCity: destination.city,
        arrivalCountry: destination.countryCode,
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
            : state.copyWith(
                // Choisi ailleurs entre-temps (« Choisir un voyageur ») : la
                // ligne cochée suit, même sans relecture.
                selectedId: _shownChoice,
              ),
      );
      return;
    }
    if (isClosed || generation != _generation) return;
    _show(page, destination, first: first);
  }

  /// Trajet choisi s'il fait partie des départs affichés.
  String? get _shownChoice {
    final chosen = ShoppingTripChoiceStore.value?.tripId;
    return state.departures.any((d) => d.trip.id == chosen) ? chosen : null;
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
      if (_unsureCity) {
        _memory.reset();
        _askCity();
      }
      return;
    }
    _unsureCity = false;
    final kept = departures.where((d) => d.trip.id == before?.tripId);
    final chosen = kept.isEmpty ? departures.first : kept.first;
    // Liste coupée par le back : il part peut-être plus tard, rien ne se dit.
    final gone = kept.isEmpty && before != null && !page.hasMore;
    ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(chosen, destination));
    emit(
      ShoppingDeparturesState(
        status: ShoppingDeparturesStatus.loaded,
        destination: destination,
        departures: departures,
        selectedId: chosen.trip.id,
        expanded: state.expanded,
        goneTraveler: gone,
      ),
    );
    if (first) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.shoppingDeparturesViewed,
          properties: {
            'count': departures.length,
            'travelers': state.travelers.length,
          },
        ),
      );
    }
  }
}
