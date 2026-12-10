import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Numéro de colis tapé dans le champ : `DON-` suivi de lettres et chiffres.
final _trackingNumber = RegExp(r'^DON-?[A-Z0-9]{4,}$', caseSensitive: false);

class ComposerQuickSearchState extends Equatable {
  const ComposerQuickSearchState({
    this.query = '',
    this.cities = const [],
    this.people = const [],
    this.peopleAvailable = true,
    this.loading = false,
    this.trackingNumber,
    this.recents = const [],
  });

  final String query;
  final List<CityModel> cities;
  final List<PersonHit> people;

  /// Faux quand la recherche par nom n'est pas ouverte à ce compte ou à ce
  /// back (404, 403, 429) : la section disparaît, sans message.
  final bool peopleAvailable;
  final bool loading;

  /// Numéro de colis reconnu dans le champ (`DON-…`), en majuscules.
  final String? trackingNumber;
  final List<SearchRecent> recents;

  bool get active => query.trim().isNotEmpty;

  ComposerQuickSearchState copyWith({
    String? query,
    List<CityModel>? cities,
    List<PersonHit>? people,
    bool? peopleAvailable,
    bool? loading,
    String? trackingNumber,
    bool clearTrackingNumber = false,
    List<SearchRecent>? recents,
  }) => ComposerQuickSearchState(
    query: query ?? this.query,
    cities: cities ?? this.cities,
    people: people ?? this.people,
    peopleAvailable: peopleAvailable ?? this.peopleAvailable,
    loading: loading ?? this.loading,
    trackingNumber: clearTrackingNumber
        ? null
        : trackingNumber ?? this.trackingNumber,
    recents: recents ?? this.recents,
  );

  @override
  List<Object?> get props => [
    query,
    cities,
    people,
    peopleAvailable,
    loading,
    trackingNumber,
    recents,
  ];
}

/// Champ unique de l'écran de recherche du nouvel accueil (groupe `test`) :
/// « Ville, voyageur ou n° de colis » en mode trajets, « Ville, expéditeur ou
/// n° de colis » en mode colis. Propose, pendant la frappe, des villes
/// (`/cities/search`), des personnes (yadony-back #831 : voyageurs avec un
/// trajet en ligne, ou auteurs d'une demande d'envoi en ligne) et reconnaît un
/// numéro de colis. Garde aussi les raccourcis « Récemment ».
class ComposerQuickSearchCubit extends Cubit<ComposerQuickSearchState> {
  ComposerQuickSearchCubit({
    required this.mode,
    required CityRepository cities,
    required PeopleSearchRepository people,
    required SearchRecentsStore recents,
    required AnalyticsService analytics,
    this.debounce = const Duration(milliseconds: 300),
  }) : _cities = cities,
       _people = people,
       _recents = recents,
       _analytics = analytics,
       super(ComposerQuickSearchState(recents: recents.forMode(mode)));

  final SearchMode mode;
  final CityRepository _cities;
  final PeopleSearchRepository _people;
  final SearchRecentsStore _recents;
  final AnalyticsService _analytics;
  final Duration debounce;

  Timer? _timer;
  int _generation = 0;

  void queryChanged(String raw) {
    _timer?.cancel();
    final query = raw.trim();
    final generation = ++_generation;
    if (query.isEmpty) {
      emit(
        state.copyWith(
          query: '',
          cities: const [],
          people: const [],
          loading: false,
          clearTrackingNumber: true,
        ),
      );
      return;
    }
    if (_trackingNumber.hasMatch(query)) {
      emit(
        state.copyWith(
          query: query,
          cities: const [],
          people: const [],
          loading: false,
          trackingNumber: query.toUpperCase(),
        ),
      );
      return;
    }
    emit(state.copyWith(query: query, clearTrackingNumber: true));
    if (query.length < PeopleSearchRepository.minQueryLength) return;
    _timer = Timer(debounce, () => unawaited(_search(query, generation)));
  }

  Future<void> _search(String query, int generation) async {
    emit(state.copyWith(loading: true));
    final results = await Future.wait<Object?>([
      Future.sync(
        () => _cities.searchCities(query),
      ).then<Object?>((v) => v, onError: (_) => null),
      Future.sync(
        () => mode.isTrips ? _people.travelers(query) : _people.authors(query),
      ).then<Object?>((v) => v ?? false, onError: (_) => const <PersonHit>[]),
    ]);
    // Une frappe plus récente a pris la main : sa réponse fait foi.
    if (isClosed || generation != _generation) return;
    final people = results[1];
    emit(
      state.copyWith(
        loading: false,
        cities: (results[0] as List<CityModel>?)?.take(5).toList() ?? const [],
        people: people is List<PersonHit> ? people : const [],
        peopleAvailable: people is! bool && state.peopleAvailable,
      ),
    );
  }

  /// Une suggestion touchée (`search_quick_result_tapped`). `kind` :
  /// `city`, `person` (fiche de la personne), `listing` (un trajet ou une
  /// demande de la personne), `tracking` (numéro de colis). Ni texte saisi,
  /// ni nom, ni identifiant.
  void resultTapped(String kind) =>
      _log(AnalyticsEvents.searchQuickResultTapped, {'kind': kind});

  /// Raccourci « Récemment » touché (`search_recent_tapped`, `kind` :
  /// `corridor` / `person`).
  void recentTapped(SearchRecent recent) => _log(
    AnalyticsEvents.searchRecentTapped,
    {'kind': recent.isPerson ? 'person' : 'corridor'},
  );

  /// Destination du moment touchée (`search_destination_tapped`).
  void destinationTapped() =>
      _log(AnalyticsEvents.searchDestinationTapped, const {});

  /// Seuls les voyageurs sont gardés : ils ont un profil qui montre leurs
  /// départs. L'auteur d'une demande n'en a pas, on ne saurait pas quoi
  /// rouvrir.
  Future<void> rememberPerson(PersonHit person) {
    if (!mode.isTrips) return Future.value();
    return _remember(
      SearchRecent.person(
        mode: mode,
        personId: person.id,
        personName: person.displayName,
      ),
    );
  }

  Future<void> rememberCorridor({String? departure, String? arrival}) {
    if (departure == null && arrival == null) return Future.value();
    return _remember(
      SearchRecent.corridor(
        mode: mode,
        departureCity: departure,
        arrivalCity: arrival,
      ),
    );
  }

  Future<void> _remember(SearchRecent recent) async {
    await _recents.add(recent);
    if (!isClosed) emit(state.copyWith(recents: _recents.forMode(mode)));
  }

  void _log(String event, Map<String, Object> properties) => unawaited(
    _analytics.logEvent(
      event,
      properties: {...properties, 'mode': mode.name, 'experience': 'test'},
    ),
  );

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
