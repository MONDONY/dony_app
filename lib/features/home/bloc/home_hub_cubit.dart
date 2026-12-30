import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// État du nouvel accueil (groupe `test` du test A/B de l'accueil).
class HomeHubState extends Equatable {
  const HomeHubState({this.mode = SearchMode.trips});

  /// « J'envoie un colis » (`trips` : voyageurs disponibles) ou « Je
  /// voyage » (`parcels` : colis à transporter).
  final SearchMode mode;

  HomeHubState copyWith({SearchMode? mode}) =>
      HomeHubState(mode: mode ?? this.mode);

  @override
  List<Object?> get props => [mode];
}

/// Pilote le mode du nouvel accueil et sa mesure. Le nouvel accueil n'est
/// montré qu'au groupe `test` : chaque événement porte `experience: test`.
class HomeHubCubit extends Cubit<HomeHubState> {
  HomeHubCubit(this._analytics, {SearchMode initialMode = SearchMode.trips})
    : super(HomeHubState(mode: initialMode));

  final AnalyticsService _analytics;

  bool _actionsShownLogged = false;
  final Set<SearchMode> _swipedModes = {};
  final List<(SearchMode, HomeRoute)> _shownRoutes = [];

  /// Change le mode. Mesuré comme sur l'accueil actuel
  /// (`home_search_mode_changed`), avec `source: hub`.
  void setMode(SearchMode mode) {
    if (mode == state.mode) return;
    emit(state.copyWith(mode: mode));
    _log(AnalyticsEvents.homeSearchModeChanged, {
      'mode': mode.name,
      'source': 'hub',
    });
  }

  void serviceTapped(
    String service, {
    required String source,
    bool soon = false,
  }) => _log(AnalyticsEvents.homeHubServiceTapped, {
    'service': service,
    'source': source,
    'soon': soon,
    'mode': state.mode.name,
  });

  void allServicesOpened() =>
      _log(AnalyticsEvents.homeHubAllServicesOpened, {'mode': state.mode.name});

  /// Une fois par écran : le bloc « En ce moment » est apparu.
  void actionsShown({required int requests, required int negotiations}) {
    if (_actionsShownLogged) return;
    _actionsShownLogged = true;
    _log(AnalyticsEvents.homeHubActionsShown, {
      'count': requests + negotiations,
      'requests': requests,
      'negotiations': negotiations,
    });
  }

  void actionTapped(String action, int count) => _log(
    AnalyticsEvents.homeHubActionTapped,
    {'action': action, 'count': count},
  );

  void resultsSeeAll({required int count, required String source}) => _log(
    AnalyticsEvents.homeHubResultsSeeAll,
    {'mode': state.mode.name, 'count': count, 'source': source},
  );

  /// Carte du carrousel touchée ; [position] est son rang, à partir de 0.
  void cardOpened(int position) => _log(AnalyticsEvents.homeHubCardOpened, {
    'mode': state.mode.name,
    'position': position,
  });

  /// Carrousel défilé par la personne : une fois par mode et par écran.
  void carouselSwiped() {
    if (!_swipedModes.add(state.mode)) return;
    _log(AnalyticsEvents.homeHubCarouselSwiped, {'mode': state.mode.name});
  }

  /// Feuille des départs ouverte depuis une carte du carrousel
  /// (`home_series_dates_opened`, `source: hub_card`).
  void seriesDatesOpened(int count) => _log(
    AnalyticsEvents.homeSeriesDatesOpened,
    {'count': count, 'source': 'hub_card', 'mode': state.mode.name},
  );

  /// Recherche validée sur l'écran de recherche ouvert par la barre de
  /// l'accueil (`search_submitted`, comme depuis la liste ; `source:
  /// home_hub`). La liste s'ouvre ensuite déjà filtrée.
  void searchSubmitted({required int filterCount}) =>
      _log(AnalyticsEvents.searchSubmitted, {
        'mode': state.mode.name,
        'filter_count': filterCount,
        'source': 'home_hub',
      });

  /// Section « route » prête : une fois par mode et par route, quelle que soit
  /// son origine. [count] est le total de l'état ; [alertActive] n'est envoyé
  /// que sans résultat, seul cas où les alertes sont lues.
  void routeShown(
    HomeRoute route, {
    required int count,
    required bool alertActive,
  }) {
    final mode = state.mode;
    final known = _shownRoutes.any(
      (s) =>
          s.$1 == mode &&
          s.$2.sameCorridor(route.departureCity, route.arrivalCity),
    );
    if (known) return;
    _shownRoutes.add((mode, route));
    _log(AnalyticsEvents.homeRouteShown, {
      'mode': mode.name,
      'source': route.source.name,
      'count': count,
      if (count == 0) 'alert_active': alertActive,
    });
  }

  /// Ligne de la section touchée ; [position] est son rang, à partir de 0.
  /// [alternative] : départ d'une autre ville vers la même arrivée.
  void routeRowOpened(int position, {bool alternative = false}) =>
      _log(AnalyticsEvents.homeRouteRowOpened, {
        'mode': state.mode.name,
        'position': position,
        'kind': alternative ? 'alternative' : 'route',
      });

  /// Liste complète de la route ouverte ; [count] est le total de la section.
  void routeSeeAll(int count) => _log(AnalyticsEvents.homeRouteSeeAll, {
    'mode': state.mode.name,
    'count': count,
  });

  /// Autre route choisie ; [source] est son origine.
  void routeChanged(HomeRouteSource source) => _log(
    AnalyticsEvents.homeRouteChanged,
    {'mode': state.mode.name, 'source': source.name},
  );

  void routeAlertCreated() =>
      _log(AnalyticsEvents.homeRouteAlertCreated, {'mode': state.mode.name});

  void offerTapped(String offer) =>
      _log(AnalyticsEvents.homeHubOfferTapped, {'offer': offer});

  void _log(String event, Map<String, Object> properties) {
    unawaited(
      _analytics.logEvent(
        event,
        properties: {...properties, 'experience': 'test'},
      ),
    );
  }
}
