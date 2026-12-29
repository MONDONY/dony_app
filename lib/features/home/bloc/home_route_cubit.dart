import 'dart:async';
import 'dart:math';

import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/features/home/data/home_route_repository.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Drapeau PostHog de la section « route » de l'accueil.
const kHomeRouteFlag = 'accueil-route-habituelle';

/// Lignes montrées tant que la section n'est pas dépliée.
const kHomeRouteCollapsed = 3;

const _maxAlternatives = 2;

enum HomeRouteStatus { hidden, loading, ready }

class HomeRouteState extends Equatable {
  const HomeRouteState({
    this.mode = SearchMode.trips,
    this.status = HomeRouteStatus.hidden,
    this.route,
    this.trips = const [],
    this.parcels = const [],
    this.total = 0,
    this.alternatives = const [],
    this.alertActive = false,
    this.expanded = false,
  });

  final SearchMode mode;
  final HomeRouteStatus status;
  final HomeRoute? route;

  /// Départs de la route, sans ceux de la personne (mode trajets).
  final List<AnnouncementModel> trips;

  /// Colis demandés sur la route, sans ceux de la personne (mode colis).
  final List<PackageRequestSearchItem> parcels;

  /// Total du serveur, sans les siens.
  final int total;

  /// Départs vers la même ville d'arrivée quand la route n'en a aucun.
  final List<AnnouncementModel> alternatives;

  /// Une alerte couvre déjà cette route. Lu seulement quand la section est vide.
  final bool alertActive;
  final bool expanded;

  HomeRouteState copyWith({bool? alertActive, bool? expanded}) =>
      HomeRouteState(
        mode: mode,
        status: status,
        route: route,
        trips: trips,
        parcels: parcels,
        total: total,
        alternatives: alternatives,
        alertActive: alertActive ?? this.alertActive,
        expanded: expanded ?? this.expanded,
      );

  @override
  List<Object?> get props => [
    mode,
    status,
    route,
    trips,
    parcels,
    total,
    alternatives,
    alertActive,
    expanded,
  ];
}

/// Section « route » de l'accueil : les départs de la route habituelle (mode
/// trajets) ou les colis demandés sur la route du prochain départ (mode colis).
///
/// La section ne montre jamais d'erreur : sans drapeau, sans route ou sans
/// réponse, elle reste cachée.
class HomeRouteCubit extends Cubit<HomeRouteState> {
  HomeRouteCubit({
    required HomeRouteRepository routes,
    required AnnouncementRepository announcements,
    required PackageRequestRepository requests,
    required FeatureFlagsService flags,
    DateTime Function()? now,
  }) : _routes = routes,
       _announcements = announcements,
       _requests = requests,
       _flags = flags,
       _now = now ?? DateTime.now,
       super(const HomeRouteState());

  final HomeRouteRepository _routes;
  final AnnouncementRepository _announcements;
  final PackageRequestRepository _requests;
  final FeatureFlagsService _flags;
  final DateTime Function() _now;

  SearchMode _mode = SearchMode.trips;
  String? _userId;

  /// Route choisie en mode colis : elle n'est pas mémorisée, le cubit la garde
  /// tant que le compte ne change pas.
  HomeRoute? _chosenParcels;

  /// Numéro du dernier `load` ou `choose` : toute réponse plus ancienne est
  /// jetée.
  int _request = 0;

  /// Une fois lu vrai, le drapeau n'est plus relu pour ce compte : un SDK lent
  /// ne doit pas cacher une section affichée.
  bool _flagOn = false;

  /// Chargement pendant lequel [alertCreated] a été appelé : sa lecture des
  /// alertes peut dater d'avant la création. Ne vaut que s'il garde la route.
  int? _alertCreatedDuring;

  Future<void> load(SearchMode mode, {required String? userId}) async {
    final request = ++_request;
    final accountChanged = userId != _userId;
    if (accountChanged) {
      _chosenParcels = null;
      _flagOn = false;
    }
    _userId = userId;
    _mode = mode;
    // Rien d'un autre mode ou d'un autre compte ne doit rester à l'écran.
    if (accountChanged || state.mode != mode) _hide(request);

    if (!_flagOn) {
      final on = await _flags.enabled(
        kHomeRouteFlag,
        onLate: (on) {
          if (!on || _stale(request)) return;
          _flagOn = true;
          unawaited(_showFound(request, mode, userId));
        },
      );
      if (_stale(request)) return;
      if (!on) return _hide(request);
      _flagOn = true;
    }
    await _showFound(request, mode, userId);
  }

  /// Route choisie par la personne, pour le mode du dernier [load].
  Future<void> choose(HomeRoute route) async {
    final mode = _mode;
    // Tant que le drapeau n'est pas vrai, le choix est seulement retenu et le
    // chargement en cours reste valable.
    final request = _flagOn ? ++_request : null;
    if (mode.isTrips) {
      try {
        await _routes.remember(mode, route);
      } catch (_) {
        // La mémorisation ne doit pas empêcher d'afficher la route choisie.
      }
    } else {
      _chosenParcels = route;
    }
    if (request == null || _stale(request)) return;
    await _show(request, route);
  }

  /// Les routes à proposer au choix, avec le mode et le compte du dernier
  /// [load].
  Future<List<HomeRoute>> knownRoutes() =>
      _routes.known(_mode, signedIn: _userId != null);

  void expand() {
    if (isClosed || state.status != HomeRouteStatus.ready) return;
    emit(state.copyWith(expanded: true));
  }

  /// Une alerte vient d'être créée sur la route affichée.
  void alertCreated() {
    if (isClosed || state.status != HomeRouteStatus.ready) return;
    _alertCreatedDuring = _request;
    emit(state.copyWith(alertActive: true));
  }

  bool _stale(int request) => isClosed || request != _request;

  void _hide(int request) {
    if (_stale(request)) return;
    final hidden = HomeRouteState(mode: _mode);
    if (state != hidden) emit(hidden);
  }

  Future<({HomeRoute? route, bool failed})> _findRoute(
    SearchMode mode,
    String? userId,
  ) async {
    if (mode.isParcels && _chosenParcels != null) {
      return (route: _chosenParcels, failed: false);
    }
    try {
      return await _routes.primary(mode, signedIn: userId != null);
    } catch (_) {
      return (route: null, failed: true);
    }
  }

  Future<void> _showFound(int request, SearchMode mode, String? userId) async {
    final found = await _findRoute(mode, userId);
    if (_stale(request)) return;
    final route = found.route;
    final shown = state.route;
    // Une route mal lue ne remplace ni ne cache une section affichée (un autre
    // mode ou un autre compte l'a déjà cachée dans `load`). La même route est
    // rafraîchie, avec l'origine déjà affichée.
    if (found.failed &&
        shown != null &&
        state.status == HomeRouteStatus.ready) {
      if (route == null ||
          !shown.sameCorridor(route.departureCity, route.arrivalCity)) {
        return;
      }
      return _show(request, shown);
    }
    if (route == null) return _hide(request);
    await _show(request, route);
  }

  Future<void> _show(int request, HomeRoute route) async {
    final mode = _mode;
    // La même route déjà affichée le reste jusqu'à la réponse, et en cas
    // d'erreur.
    final keep =
        state.status == HomeRouteStatus.ready &&
        state.mode == mode &&
        (state.route?.sameCorridor(route.departureCity, route.arrivalCity) ??
            false);
    if (!keep) {
      emit(
        HomeRouteState(
          mode: mode,
          status: HomeRouteStatus.loading,
          route: route,
        ),
      );
    }
    try {
      final (loaded, alert) = mode.isTrips
          ? await _loadTrips(route, _userId)
          : await _loadParcels(route, _userId);
      if (_stale(request)) return;
      emit(
        loaded.copyWith(
          expanded: state.expanded,
          // Sans lecture réussie, la valeur connue de la même route reste.
          alertActive:
              (keep && _alertCreatedDuring == request) ||
              (alert ?? (keep && state.alertActive)),
        ),
      );
    } catch (_) {
      if (!keep) _hide(request);
    }
  }

  DateTime get _today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Trié par date, le serveur rend une annonce par départ (le tri par score
  /// regroupe par voyageur).
  Future<(HomeRouteState, bool?)> _loadTrips(
    HomeRoute route,
    String? userId,
  ) async {
    final page = await _announcements.searchAnnouncementsPage(
      departureCity: route.departureCity,
      arrivalCity: route.arrivalCity,
      departureDateFrom: _today,
      sortBy: 'date',
    );
    final trips = page.content.where((a) => a.travelerId != userId).toList();
    final empty = trips.isEmpty;
    final alternatives = empty
        ? _alternatives(route, userId)
        : Future.value(const <AnnouncementModel>[]);
    final alert = _readAlert(SearchMode.trips, route, userId, empty: empty);
    final loaded = HomeRouteState(
      status: HomeRouteStatus.ready,
      route: route,
      trips: trips,
      total: _total(page.totalElements, page.content.length, trips.length),
      alternatives: await alternatives,
    );
    return (loaded, await alert);
  }

  Future<(HomeRouteState, bool?)> _loadParcels(
    HomeRoute route,
    String? userId,
  ) async {
    final page = await _requests.search(
      departure: route.departureCity,
      arrival: route.arrivalCity,
    );
    final parcels = page.content.where((p) => p.sender.id != userId).toList();
    final loaded = HomeRouteState(
      mode: SearchMode.parcels,
      status: HomeRouteStatus.ready,
      route: route,
      parcels: parcels,
      total: _total(page.totalElements, page.content.length, parcels.length),
    );
    final alert = await _readAlert(
      SearchMode.parcels,
      route,
      userId,
      empty: parcels.isEmpty,
    );
    return (loaded, alert);
  }

  /// Total du serveur moins les siens retirés de la page, jamais inférieur au
  /// nombre de lignes gardées.
  static int _total(int server, int received, int kept) =>
      max(server - (received - kept), kept);

  /// `null` quand les alertes ne sont pas lues (section remplie, visiteur) ou
  /// illisibles.
  Future<bool?> _readAlert(
    SearchMode mode,
    HomeRoute route,
    String? userId, {
    required bool empty,
  }) async => empty && userId != null
      ? await _routes.hasActiveAlert(mode, route)
      : null;

  Future<List<AnnouncementModel>> _alternatives(
    HomeRoute route,
    String? userId,
  ) async {
    try {
      final page = await _announcements.searchAnnouncementsPage(
        arrivalCity: route.arrivalCity,
        departureDateFrom: _today,
        sortBy: 'date',
      );
      return page.content
          .where(
            (a) =>
                a.travelerId != userId &&
                !route.sameCorridor(a.departureCity, a.arrivalCity),
          )
          .take(_maxAlternatives)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
