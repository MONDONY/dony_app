import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingDefaultDeliveryCountry;
import 'package:dony/features/shopping/data/models/shopping_trips_page.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Délai au-delà duquel le pays du lecteur n'est plus attendu : la liste part
/// sans lui (le back retombe sur le pays du profil).
const Duration kShoppingTripsProfileTimeout = Duration(seconds: 4);

/// État de « Choisir un voyageur ».
sealed class ShoppingTripsState extends Equatable {
  const ShoppingTripsState();
}

/// Lecture en cours. [previous] : la vue d'avant, quand sa date ne tenait
/// plus, gardée pour que l'en-tête ne saute pas pendant la relecture.
final class ShoppingTripsLoading extends ShoppingTripsState {
  const ShoppingTripsLoading({this.previous});

  final ShoppingTripsLoaded? previous;

  @override
  List<Object?> get props => [previous];
}

/// Au moins un trajet compatible.
///
/// [page] porte tous les trajets lus jusqu'ici (pages suivantes ajoutées),
/// `page.page` = dernière page lue (demander `page + 1` pour la suite).
/// [selectedDate] : date de livraison retenue par le back, toujours la fin
/// du délai de la boutique ; elle part telle quelle dans la proposition.
/// [minDays] et [maxDays] : fourchette de la boutique, en jours depuis
/// aujourd'hui (UTC, comme le back). [loadMoreFailed] : la page suivante
/// n'a pas pu être lue (le pied de liste propose « Réessayer »).
final class ShoppingTripsLoaded extends ShoppingTripsState {
  const ShoppingTripsLoaded({
    required this.page,
    required this.selectedDate,
    required this.minDays,
    required this.maxDays,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final ShoppingTripsPage page;
  final DateTime selectedDate;
  final int minDays;
  final int maxDays;
  final bool loadingMore;
  final bool loadMoreFailed;

  ShoppingTripsLoaded copyWith({
    ShoppingTripsPage? page,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) => ShoppingTripsLoaded(
    page: page ?? this.page,
    selectedDate: selectedDate,
    minDays: minDays,
    maxDays: maxDays,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
  );

  @override
  List<Object?> get props => [
    page.page,
    page.trips.length,
    page.hasMore,
    page.deliveryDate,
    selectedDate,
    minDays,
    maxDays,
    loadingMore,
    loadMoreFailed,
  ];
}

/// Aucun trajet compatible : [view] garde l'en-tête (date, fourchette).
final class ShoppingTripsEmpty extends ShoppingTripsState {
  const ShoppingTripsEmpty(this.view);

  final ShoppingTripsLoaded view;

  ShoppingTripsPage get page => view.page;

  @override
  List<Object?> get props => [view];
}

/// Lecture impossible : [code] de l'[AppException] (`unknown` sans code).
final class ShoppingTripsError extends ShoppingTripsState {
  const ShoppingTripsError(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

/// Pilote « Choisir un voyageur » (`/shopping/voyageurs`) : les
/// trajets en avion compatibles avec la livraison d'UNE boutique
/// ([ShoppingCartDraft.merchantCodes]), lus par
/// [ShoppingRepository.shoppingTrips] (repli local sur un ancien back).
///
/// Le pays d'arrivée est celui du lecteur quand il le connaît et qu'il n'est
/// pas le pays de départ (diaspora en France : le back choisit alors) ; lu
/// sur le profil ([AuthRepository.getProfile]) si l'écran ne l'a pas donné.
///
/// La date de livraison ne se choisit pas : c'est la boutique qui livre.
/// La vue est demandée sans date, le back rend la fin de son délai, et cette
/// date repart telle quelle pour la page suivante et pour la proposition.
///
/// Mesures (aucune donnée personnelle) : `shopping_trips_viewed`,
/// `shopping_trips_empty`, `shopping_trips_failed`,
/// `shopping_trips_alert_tapped`, `shopping_trip_chosen`.
class ShoppingTripsCubit extends Cubit<ShoppingTripsState> {
  ShoppingTripsCubit(
    this._shopping,
    this._auth,
    this._analytics, {
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()),
       super(const ShoppingTripsLoading());

  final ShoppingRepository _shopping;
  final AuthRepository _auth;
  final AnalyticsService _analytics;
  final DateTime Function() _clock;

  ShoppingCartDraft? _draft;
  String? _arrivalCountry;
  String? _arrivalCity;

  /// La vue vient d'être relue parce que sa date était refusée par la page
  /// suivante : un second refus ne la relit plus tout seul (pas de boucle).
  bool _reloadedForDate = false;

  /// Numéro de la dernière lecture : une réponse plus ancienne est ignorée.
  int _generation = 0;

  /// Pays d'arrivée envoyé au back, nul s'il le choisit lui-même.
  String? get arrivalCountry => _arrivalCountry;

  /// Ville d'arrivée demandée, nulle sans choix sur l'accueil Shopping.
  String? get arrivalCity => _arrivalCity;

  /// Aucune lecture demandée : la proposition s'est ouverte sans passer par
  /// la liste (voyageur déjà choisi).
  bool get neverLoaded => _draft == null;

  /// Première lecture pour [draft]. [readerCountry] : pays du lecteur déjà
  /// connu de l'écran (session), sinon lu sur le profil.
  ///
  /// [destination] : ville choisie sur l'accueil Shopping. Elle fixe alors
  /// l'arrivée, le pays du lecteur ne compte plus.
  Future<void> load(
    ShoppingCartDraft draft, {
    String? readerCountry,
    ShoppingDestination? destination,
  }) async {
    _draft = draft;
    _reloadedForDate = false;
    emit(const ShoppingTripsLoading());
    if (destination != null) {
      _arrivalCity = destination.city;
      _arrivalCountry = destination.countryCode;
      await _fetch();
      return;
    }
    final country = _isoCountry(readerCountry) ?? await _profileCountry();
    if (isClosed) return;
    // Lecteur résident du pays de départ (diaspora en France) : le back
    // choisit l'arrivée (pays visé déclaré), l'app n'en impose aucune.
    _arrivalCountry = country == kShoppingDefaultDeliveryCountry
        ? null
        : country;
    await _fetch();
  }

  /// Page suivante, quand il y en a une et qu'aucune lecture n'est en cours ;
  /// relance aussi après un échec. Un échec garde la liste et passe
  /// [ShoppingTripsLoaded.loadMoreFailed] (pied « Réessayer ») ; un 422 de
  /// date relit toute la vue sans date, une seule fois : refusée de nouveau,
  /// la suite attend un « Réessayer ».
  Future<void> loadMore() async {
    final current = state;
    final draft = _draft;
    if (current is! ShoppingTripsLoaded ||
        draft == null ||
        current.loadingMore ||
        !current.page.hasMore ||
        isClosed) {
      return;
    }
    // « Réessayer » touché : la vue peut être relue une fois de plus.
    if (current.loadMoreFailed) _reloadedForDate = false;
    final generation = _generation;
    emit(current.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final next = await _shopping.shoppingTrips(
        merchantCodes: draft.merchantCodes,
        deliveryDate: current.selectedDate,
        arrivalCountry: _arrivalCountry,
        arrivalCity: _arrivalCity,
        page: current.page.page + 1,
      );
      if (isClosed || generation != _generation) return;
      _reloadedForDate = false;
      final seen = {for (final t in current.page.trips) t.id};
      emit(
        current.copyWith(
          loadingMore: false,
          loadMoreFailed: false,
          page: ShoppingTripsPage(
            deliveryDate: current.page.deliveryDate,
            deliveryDateMin: current.page.deliveryDateMin,
            deliveryDateMax: current.page.deliveryDateMax,
            earliestDeparture: current.page.earliestDeparture,
            slowDelivery: current.page.slowDelivery,
            trips: [
              ...current.page.trips,
              ...next.trips.where((t) => seen.add(t.id)),
            ],
            maxKgByTrip: {...current.page.maxKgByTrip, ...next.maxKgByTrip},
            hasMore: next.hasMore,
            page: next.page,
          ),
        ),
      );
    } on Object catch (e) {
      if (isClosed || generation != _generation) return;
      if (_isDateOutdated(e) && !_reloadedForDate) {
        // La date de la vue ne tient plus (changement de jour UTC, délai de
        // la boutique modifié) : le back en redonne une.
        _reloadedForDate = true;
        emit(ShoppingTripsLoading(previous: current));
        await _fetch();
        return;
      }
      emit(current.copyWith(loadingMore: false, loadMoreFailed: true));
      _logFailed(unwrapDioError(e).code, stage: 'load_more');
    }
  }

  /// Relit toute la vue : après une erreur, ou au retour d'une proposition
  /// dont la date ne tenait plus.
  Future<void> retry() async {
    if (_draft == null || isClosed) return;
    _reloadedForDate = false;
    emit(const ShoppingTripsLoading());
    await _fetch();
  }

  /// Trajet [trip] touché, à la place [rank] (à partir de 1).
  void chooseTrip(AnnouncementModel trip, int rank) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingTripChosen,
        properties: {'rank': rank},
      ),
    );
  }

  /// « Créer une alerte » de l'état vide touché.
  void alertTapped() {
    final view = _view;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingTripsAlertTapped,
        properties: {'slow': view?.page.slowDelivery ?? false},
      ),
    );
  }

  ShoppingTripsLoaded? get _view => switch (state) {
    final ShoppingTripsLoaded s => s,
    final ShoppingTripsEmpty s => s.view,
    _ => null,
  };

  /// Lit la première page, toujours sans date : le back rend la fin du délai
  /// de la boutique.
  Future<void> _fetch() async {
    final draft = _draft;
    if (draft == null) return;
    final generation = ++_generation;
    final ShoppingTripsPage page;
    try {
      page = await _shopping.shoppingTrips(
        merchantCodes: draft.merchantCodes,
        arrivalCountry: _arrivalCountry,
        arrivalCity: _arrivalCity,
      );
    } on Object catch (e) {
      if (isClosed || generation != _generation) return;
      final code = unwrapDioError(e).code;
      emit(ShoppingTripsError(code ?? 'unknown'));
      _logFailed(code, stage: 'load');
      return;
    }
    if (isClosed || generation != _generation) return;
    final today = _day(_clock());
    final view = ShoppingTripsLoaded(
      page: page,
      selectedDate: _day(page.deliveryDate),
      minDays: _daysBetween(today, _day(page.deliveryDateMin)),
      maxDays: _daysBetween(today, _day(page.deliveryDateMax)),
    );
    final slow = page.slowDelivery;
    if (page.trips.isEmpty) {
      emit(ShoppingTripsEmpty(view));
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.shoppingTripsEmpty,
          properties: {'slow': slow},
        ),
      );
      return;
    }
    emit(view);
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingTripsViewed,
        properties: {
          'merchants': draft.merchantCodes.length,
          'slow': slow,
          'count': page.trips.length,
        },
      ),
    );
  }

  /// Lecture en échec : [stage] `load` (vue entière : ouverture, relance) ou
  /// `load_more` (page suivante). Une date refusée puis relue avec succès
  /// n'est pas un échec.
  void _logFailed(String? code, {required String stage}) {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shoppingTripsFailed,
        properties: {
          'error_code': code == null || code.isEmpty ? 'unknown' : code,
          'stage': stage,
        },
      ),
    );
  }

  Future<String?> _profileCountry() async {
    try {
      final user = await _auth.getProfile().timeout(
        kShoppingTripsProfileTimeout,
      );
      return _isoCountry(user.country);
    } on Object {
      return null;
    }
  }
}

/// 422 d'une date de livraison qui ne tient plus (B1,
/// [shoppingProposalRefusalOf]).
bool _isDateOutdated(Object error) =>
    shoppingProposalRefusalOf(error) ==
    ShoppingProposalRefusal.deliveryOutdated;

final RegExp _iso2 = RegExp(r'^[A-Z]{2}$');

/// Code ISO alpha-2 en majuscules, nul sinon.
String? _isoCountry(String? raw) {
  final code = raw?.trim().toUpperCase();
  return code != null && _iso2.hasMatch(code) ? code : null;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Jours civils de [from] à [to] (au moins 0), sans effet d'heure d'été.
int _daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  final days = b.difference(a).inDays;
  return days < 0 ? 0 : days;
}
