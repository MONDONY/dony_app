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
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Délai au-delà duquel le pays du lecteur n'est plus attendu : la liste part
/// sans lui (le back retombe sur le pays du profil).
const Duration kShoppingTripsProfileTimeout = Duration(seconds: 4);

/// État de « Voyageurs pour votre commande ».
sealed class ShoppingTripsState extends Equatable {
  const ShoppingTripsState();
}

/// Lecture en cours. [previous] : la vue d'avant un changement de date,
/// gardée pour que l'en-tête ne saute pas pendant la relecture.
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
/// [selectedDate] : date de livraison retenue par le back. [canChangeDate] :
/// faux pour une livraison lente (date figée) ou une fourchette d'un jour.
/// [minDays] et [maxDays] : fourchette de la boutique, en jours depuis
/// aujourd'hui (UTC, comme le back). [loadMoreFailed] : la page suivante
/// n'a pas pu être lue (le pied de liste propose « Réessayer »).
/// [dateRecalculated] : la date demandée ne tenait plus (422 de date, par
/// exemple après minuit UTC) et la fenêtre a été relue.
final class ShoppingTripsLoaded extends ShoppingTripsState {
  const ShoppingTripsLoaded({
    required this.page,
    required this.selectedDate,
    required this.canChangeDate,
    required this.minDays,
    required this.maxDays,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.dateRecalculated = false,
  });

  final ShoppingTripsPage page;
  final DateTime selectedDate;
  final bool canChangeDate;
  final int minDays;
  final int maxDays;
  final bool loadingMore;
  final bool loadMoreFailed;
  final bool dateRecalculated;

  ShoppingTripsLoaded copyWith({
    ShoppingTripsPage? page,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) => ShoppingTripsLoaded(
    page: page ?? this.page,
    selectedDate: selectedDate,
    canChangeDate: canChangeDate,
    minDays: minDays,
    maxDays: maxDays,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    dateRecalculated: dateRecalculated,
  );

  @override
  List<Object?> get props => [
    page.page,
    page.trips.length,
    page.hasMore,
    page.deliveryDate,
    selectedDate,
    canChangeDate,
    minDays,
    maxDays,
    loadingMore,
    loadMoreFailed,
    dateRecalculated,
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

/// Pilote « Voyageurs pour votre commande » (`/shopping/voyageurs`) : les
/// trajets en avion compatibles avec la livraison d'UNE boutique
/// ([ShoppingCartDraft.merchantCodes]), lus par
/// [ShoppingRepository.shoppingTrips] (repli local sur un ancien back).
///
/// Le pays d'arrivée est celui du lecteur quand il le connaît et qu'il n'est
/// pas le pays de départ (diaspora en France : le back choisit alors) ; lu
/// sur le profil ([AuthRepository.getProfile]) si l'écran ne l'a pas donné.
/// La date de livraison vient du back : fin de fourchette par défaut, figée
/// pour une boutique lente, sinon changeable dans [min ; max].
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

  /// Dernière date demandée au back (nulle : celle qu'il choisit). Jamais
  /// une date refusée par un 422 de date : elle repasse à nul.
  DateTime? _requestedDate;

  /// La date a été choisie dans le calendrier (mesure `date_changed`).
  bool _dateChanged = false;

  /// Numéro de la dernière lecture : une réponse plus ancienne est ignorée.
  int _generation = 0;

  /// Pays d'arrivée envoyé au back, nul s'il le choisit lui-même.
  String? get arrivalCountry => _arrivalCountry;

  /// Première lecture pour [draft]. [readerCountry] : pays du lecteur déjà
  /// connu de l'écran (session), sinon lu sur le profil.
  Future<void> load(ShoppingCartDraft draft, {String? readerCountry}) async {
    _draft = draft;
    emit(const ShoppingTripsLoading());
    final country = _isoCountry(readerCountry) ?? await _profileCountry();
    if (isClosed) return;
    // Lecteur résident du pays de départ (diaspora en France) : le back
    // choisit l'arrivée (pays visé déclaré), l'app n'en impose aucune.
    _arrivalCountry = country == kShoppingDefaultDeliveryCountry
        ? null
        : country;
    await _fetch(deliveryDate: null, dateChanged: false);
  }

  /// Relit avec la date de livraison [date], ramenée dans [min ; max].
  /// Ignoré pour une livraison lente (date figée), pendant une lecture, ou
  /// si la date ne change pas.
  Future<void> changeDate(DateTime date) async {
    final view = _view;
    if (view == null || !view.canChangeDate) return;
    final page = view.page;
    final min = _day(page.deliveryDateMin);
    final max = _day(page.deliveryDateMax);
    var day = _day(date);
    if (day.isBefore(min)) day = min;
    if (day.isAfter(max)) day = max;
    if (day == _day(view.selectedDate) || isClosed) return;
    emit(ShoppingTripsLoading(previous: view));
    await _fetch(deliveryDate: day, dateChanged: true);
  }

  /// Page suivante, quand il y en a une et qu'aucune lecture n'est en cours ;
  /// relance aussi après un échec. Un échec garde la liste et passe
  /// [ShoppingTripsLoaded.loadMoreFailed] (pied « Réessayer ») ; un 422 de
  /// date relit toute la vue avec une date recalculée.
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
    final generation = _generation;
    emit(current.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final next = await _shopping.shoppingTrips(
        merchantCodes: draft.merchantCodes,
        deliveryDate: current.selectedDate,
        arrivalCountry: _arrivalCountry,
        page: current.page.page + 1,
      );
      if (isClosed || generation != _generation) return;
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
            hasMore: next.hasMore,
            page: next.page,
          ),
        ),
      );
    } on Object catch (e) {
      if (isClosed || generation != _generation) return;
      if (_isDateOutdated(e)) {
        // La date de la vue ne tient plus (changement de jour UTC, boutique
        // devenue lente) : toute la vue est relue, jamais avec cette date.
        emit(ShoppingTripsLoading(previous: current));
        await _fetch(
          deliveryDate: null,
          dateChanged: _dateChanged,
          recovering: true,
          wanted: current.selectedDate,
        );
        return;
      }
      emit(current.copyWith(loadingMore: false, loadMoreFailed: true));
      _logFailed(unwrapDioError(e).code, stage: 'load_more');
    }
  }

  /// Relance après une erreur, avec la dernière date demandée (jamais une
  /// date refusée par un 422 de date).
  Future<void> retry() async {
    if (_draft == null || isClosed) return;
    emit(const ShoppingTripsLoading());
    await _fetch(deliveryDate: _requestedDate, dateChanged: _dateChanged);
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

  /// Lit la première page pour [deliveryDate] (nulle : le back choisit).
  ///
  /// Un 422 de date (`shopping-delivery-too-early`, `shopping-delivery-fixed`,
  /// [ShoppingProposalRefusal.deliveryOutdated]) relit sans date
  /// ([recovering]), puis, si la boutique n'est pas lente, ramène [wanted]
  /// (la date refusée) dans la nouvelle fourchette : en pratique le nouveau
  /// plancher. Une seule reprise : un second refus de date devient une
  /// erreur, et la relance repart sans date.
  Future<void> _fetch({
    required DateTime? deliveryDate,
    required bool dateChanged,
    bool recovering = false,
    DateTime? wanted,
  }) async {
    final draft = _draft;
    if (draft == null) return;
    final generation = ++_generation;
    _requestedDate = deliveryDate;
    _dateChanged = dateChanged;
    final ShoppingTripsPage page;
    try {
      page = await _shopping.shoppingTrips(
        merchantCodes: draft.merchantCodes,
        deliveryDate: deliveryDate,
        arrivalCountry: _arrivalCountry,
      );
    } on Object catch (e) {
      if (isClosed || generation != _generation) return;
      if (_isDateOutdated(e)) {
        if (deliveryDate != null && !recovering) {
          await _fetch(
            deliveryDate: null,
            dateChanged: dateChanged,
            recovering: true,
            wanted: deliveryDate,
          );
          return;
        }
        // Jamais rejouer une date refusée.
        _requestedDate = null;
      }
      final code = unwrapDioError(e).code;
      emit(ShoppingTripsError(code ?? 'unknown'));
      _logFailed(code, stage: 'load');
      return;
    }
    if (isClosed || generation != _generation) return;
    final today = _day(_clock());
    final min = _day(page.deliveryDateMin);
    final max = _day(page.deliveryDateMax);
    if (recovering && wanted != null && !page.slowDelivery) {
      var target = _day(wanted);
      if (target.isBefore(min)) target = min;
      if (target.isAfter(max)) target = max;
      // Jamais la date refusée elle-même, même si la fourchette relue la
      // contient encore : la vue du back reste alors telle quelle.
      if (target != _day(wanted) && target != _day(page.deliveryDate)) {
        await _fetch(
          deliveryDate: target,
          dateChanged: dateChanged,
          recovering: true,
        );
        return;
      }
    }
    final view = ShoppingTripsLoaded(
      page: page,
      selectedDate: _day(page.deliveryDate),
      canChangeDate: !page.slowDelivery && max.isAfter(min),
      minDays: _daysBetween(today, min),
      maxDays: _daysBetween(today, max),
      dateRecalculated: recovering,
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
          'date_changed': dateChanged,
          'count': page.trips.length,
        },
      ),
    );
  }

  /// Lecture en échec : [stage] `load` (vue entière : ouverture, date
  /// changée, relance) ou `load_more` (page suivante). Une date refusée puis
  /// recalculée avec succès n'est pas un échec.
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
