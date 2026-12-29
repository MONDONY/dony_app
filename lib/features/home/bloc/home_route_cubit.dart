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

/// Au retour sur l'accueil, une section lue depuis moins longtemps n'est pas
/// relue.
const _freshFor = Duration(seconds: 60);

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

  /// Une fois lu vrai, le drapeau n'est relu qu'au changement de compte et
  /// après [flagsReloaded].
  bool _flagOn = false;

  /// Nombre de [flagsReloaded], et sa valeur lors de la dernière lecture du
  /// drapeau : différentes, le drapeau est à relire.
  int _flagsVersion = 0;
  int _flagReadVersion = 0;

  /// Réponse lue par [alertCreated], et le chargement en cours à ce moment :
  /// la lecture des alertes de ce chargement peut dater d'avant la création.
  /// Ne vaut que s'il garde la route.
  ({int request, bool active})? _alertAfterCreation;

  /// Heure de la dernière lecture réussie, et la route locale à ce moment.
  /// `null` : à relire au prochain retour.
  DateTime? _readAt;
  HomeRoute? _localRoute;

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

    if (!_flagOn || _flagReadVersion != _flagsVersion) {
      final version = _flagsVersion;
      final on = await _flags.enabled(
        kHomeRouteFlag,
        onLate: (on) {
          if (!on || _stale(request)) return;
          _flagOn = true;
          unawaited(_showFound(request, mode, userId));
        },
      );
      if (_stale(request)) return;
      _flagReadVersion = version;
      _flagOn = on;
      if (!on) return _hide(request);
    }
    await _showFound(request, mode, userId);
  }

  /// Retour sur l'accueil : [load], sauf si la section affichée vient d'être
  /// lue et que rien n'a changé depuis sur le téléphone.
  Future<void> refresh(SearchMode mode, {required String? userId}) async {
    final readAt = _readAt;
    final fresh =
        readAt != null &&
        state.status == HomeRouteStatus.ready &&
        mode == _mode &&
        userId == _userId &&
        _flagReadVersion == _flagsVersion &&
        _now().difference(readAt) < _freshFor &&
        _routes.local(mode) == _localRoute;
    if (!fresh) await load(mode, userId: userId);
  }

  /// Le prochain [refresh] relira, même tout de suite.
  void invalidate() => _readAt = null;

  /// Les interrupteurs ont été rechargés : la valeur gardée peut être celle du
  /// visiteur ou du compte précédent. Relue au prochain [load] ou [refresh].
  void flagsReloaded() => _flagsVersion++;

  /// Route choisie par la personne, pour le mode du dernier [load]. En mode
  /// trajets, elle devient une recherche récente et s'affiche comme telle :
  /// c'est l'origine que le prochain chargement lui trouvera.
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
    await _show(
      request,
      mode.isTrips
          ? HomeRoute(
              departureCity: route.departureCity,
              arrivalCity: route.arrivalCity,
              source: HomeRouteSource.recent,
            )
          : route,
    );
  }

  /// Les routes à proposer au choix, avec le mode et le compte du dernier
  /// [load].
  Future<List<HomeRoute>> knownRoutes() =>
      _routes.known(_mode, signedIn: _userId != null);

  void expand() {
    if (isClosed || state.status != HomeRouteStatus.ready) return;
    emit(state.copyWith(expanded: true));
  }

  /// Une alerte vient d'être créée depuis la section. Son formulaire permet de
  /// changer les villes : les alertes sont relues, et la route n'est marquée
  /// d'office que si elles sont illisibles.
  Future<void> alertCreated() async {
    invalidate();
    final route = state.route;
    if (isClosed || state.status != HomeRouteStatus.ready || route == null) {
      return;
    }
    final mode = state.mode;
    final active = await _routes.hasActiveAlert(mode, route) ?? true;
    if (isClosed || !_shows(mode, route)) return;
    _alertAfterCreation = (request: _request, active: active);
    emit(state.copyWith(alertActive: active));
  }

  /// La section montre-t-elle déjà cette route dans ce mode ?
  bool _shows(SearchMode mode, HomeRoute route) =>
      state.status == HomeRouteStatus.ready &&
      state.mode == mode &&
      (state.route?.sameCorridor(route.departureCity, route.arrivalCity) ??
          false);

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
      await _show(request, shown);
    } else {
      if (route == null) return _hide(request);
      await _show(request, route);
    }
    // Une source illisible : la route n'est pas sûre, le retour la relira.
    if (found.failed && !_stale(request)) invalidate();
  }

  Future<void> _show(int request, HomeRoute route) async {
    final mode = _mode;
    // La même route déjà affichée le reste jusqu'à la réponse, et en cas
    // d'erreur.
    final keep = _shows(mode, route);
    final local = _routes.local(mode);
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
      _readAt = _now();
      _localRoute = local;
      final created = _alertAfterCreation;
      emit(
        loaded.copyWith(
          expanded: state.expanded,
          // Sans lecture réussie, la valeur connue de la même route reste.
          alertActive: keep && created?.request == request
              ? created!.active
              : alert ?? (keep && state.alertActive),
        ),
      );
    } catch (_) {
      if (_stale(request)) return;
      invalidate();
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
      recordSearch: false,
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
        recordSearch: false,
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
