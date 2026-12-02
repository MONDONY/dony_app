import 'dart:async';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum MembershipsStatus {
  /// Pas encore lu.
  initial,

  /// Appartenances lues (éventuellement aucune).
  loaded,

  /// Fonction absente ou lecture en échec : rien ne s'affiche.
  hidden,
}

/// Compteurs des deux onglets d'un magasin ; `null` tant qu'inconnu.
class StoreParcelCounts extends Equatable {
  const StoreParcelCounts({this.toReceive, this.toDeliver});

  final int? toReceive;
  final int? toDeliver;

  @override
  List<Object?> get props => [toReceive, toDeliver];
}

class MembershipsState extends Equatable {
  const MembershipsState({
    this.status = MembershipsStatus.initial,
    this.memberships = const [],
    this.counts = const {},
    this.carrierTripCounts,
    this.retryable = false,
  });

  final MembershipsStatus status;

  /// Dernière lecture en échec pour une raison passagère (hors ligne, délai,
  /// 5xx), pas parce que la fonction manque : à relire au retour au premier
  /// plan ([MembershipsCubit.retryIfFailed]).
  final bool retryable;

  /// Appartenances acceptées (le back n'envoie que celles-là).
  final List<MembershipModel> memberships;

  /// Compteurs par magasin (`storeId`).
  final Map<String, StoreParcelCounts> counts;

  /// Trajets confiés au voyageur d'équipe, par société (`companyId`) ;
  /// `null` : ligne « Mes trajets à faire » masquée (pas voyageur d'équipe,
  /// back sans la route, lecture en échec).
  final Map<String, int>? carrierTripCounts;

  /// Magasinier d'un magasin : une ligne « Je travaille pour » chacune.
  List<MembershipModel> get storekeeperMemberships => [
    for (final m in memberships)
      if (m.isStorekeeper && (m.storeId ?? '').isNotEmpty) m,
  ];

  /// Voyageur d'équipe (ligne « Mes trajets à faire », T10).
  List<MembershipModel> get travelerMemberships => [
    for (final m in memberships)
      if (!m.isStorekeeper) m,
  ];

  /// Le bloc « Je travaille pour » a au moins une ligne de magasinier.
  bool get isVisible =>
      status == MembershipsStatus.loaded && storekeeperMemberships.isNotEmpty;

  MembershipsState copyWith({
    Map<String, StoreParcelCounts>? counts,
    Map<String, int>? Function()? carrierTripCounts,
  }) => MembershipsState(
    status: status,
    memberships: memberships,
    counts: counts ?? this.counts,
    carrierTripCounts: carrierTripCounts != null
        ? carrierTripCounts()
        : this.carrierTripCounts,
  );

  @override
  List<Object?> get props => [
    status,
    memberships,
    counts,
    carrierTripCounts,
    retryable,
  ];
}

/// Appartenances de l'utilisateur à l'équipe d'une société (`GET
/// /me/memberships`) et compteurs de ses magasins, pour le bloc « Je
/// travaille pour {société} » d'Activités.
///
/// Silencieux : sans équipe, sur un back sans la fonction ou en échec, rien
/// ne s'affiche et Activités reste comme avant. Un rechargement en échec
/// garde ce qui est déjà affiché.
class MembershipsCubit extends Cubit<MembershipsState> {
  MembershipsCubit(this._repository, this._analytics)
    : super(const MembershipsState());

  final StoreWorkRepository _repository;
  final AnalyticsService _analytics;
  bool _shownTracked = false;
  bool _loading = false;

  @override
  void emit(MembershipsState state) {
    if (!isClosed) super.emit(state);
  }

  /// Appartenances seules, sans comptage ni mesure : onglet Suivi, qui n'a
  /// besoin que du magasin.
  Future<void> loadLight() => load(withCounts: false);

  /// Relecture légère si la dernière a échoué pour une raison passagère
  /// (onglet Suivi ouvert hors ligne, puis retour au premier plan) ; sans
  /// effet sinon (lecture réussie, fonction absente).
  Future<void> retryIfFailed() async {
    if (!state.retryable) return;
    await loadLight();
  }

  /// Appartenances, puis compteurs des magasins et mesure d'affichage du
  /// bloc (Activités), sauf [withCounts] faux. Les compteurs déjà lus
  /// restent affichés pendant un rafraîchissement.
  Future<void> load({bool withCounts = true}) async {
    if (_loading) return;
    _loading = true;
    try {
      final List<MembershipModel> memberships;
      try {
        memberships = await _repository.myMemberships();
      } catch (e) {
        if (state.status != MembershipsStatus.loaded) {
          emit(
            MembershipsState(
              status: MembershipsStatus.hidden,
              retryable: e is! StoresUnavailableException,
            ),
          );
        }
        return;
      }
      emit(
        MembershipsState(
          status: MembershipsStatus.loaded,
          memberships: memberships,
          counts: state.counts,
          carrierTripCounts: state.carrierTripCounts,
        ),
      );
      if (!withCounts) return;
      final keepers = state.storekeeperMemberships;
      if (keepers.isNotEmpty) _trackShown(keepers.length);
      // Sonde du détail (ligne « Mes trajets à faire ») et compteurs des
      // magasins en parallèle : la sonde ne retarde pas les compteurs.
      await Future.wait([
        _loadCarrierTrips().then((_) {
          // Bloc d'un voyageur d'équipe seul : visible une fois la ligne
          // « Mes trajets à faire » confirmée.
          if (state.carrierTripCounts != null &&
              state.travelerMemberships.isNotEmpty) {
            _trackShown(keepers.length);
          }
        }),
        if (keepers.isNotEmpty) _loadCounts(keepers),
      ]);
    } finally {
      _loading = false;
    }
  }

  /// Bloc « Je travaille pour » affiché : mesuré une fois par écran.
  void _trackShown(int stores) {
    if (_shownTracked) return;
    _shownTracked = true;
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.storeWorkBlockShown,
        properties: {'stores': stores},
      ),
    );
  }

  Future<void> _loadCounts(List<MembershipModel> keepers) async {
    final entries = await Future.wait([
      for (final m in keepers) _countsOf(m.storeId!),
    ]);
    emit(state.copyWith(counts: {for (final e in entries) e.$1: e.$2}));
  }

  /// Voyageur d'équipe : nombre de trajets confiés par société, pour la
  /// ligne « Mes trajets à faire ». Route absente ou échec : ligne masquée
  /// (un rafraîchissement en échec garde ce qui est affiché).
  Future<void> _loadCarrierTrips() async {
    if (state.travelerMemberships.isEmpty) {
      emit(state.copyWith(carrierTripCounts: () => null));
      return;
    }
    try {
      final trips = await _repository.carrierTrips();
      final counts = {
        for (final m in state.travelerMemberships) m.companyId: 0,
      };
      for (final t in trips) {
        counts[t.companyId] = (counts[t.companyId] ?? 0) + 1;
      }
      // La liste répond même drapeau des magasins éteint, pas le détail :
      // un 404 sur le premier trajet = détails pas encore ouverts, la ligne
      // mènerait à un écran vide. Elle reste masquée.
      if (trips.isNotEmpty && !await _detailsOpen(trips.first)) {
        emit(state.copyWith(carrierTripCounts: () => null));
        return;
      }
      emit(state.copyWith(carrierTripCounts: () => counts));
    } on StoresUnavailableException {
      emit(state.copyWith(carrierTripCounts: () => null));
    } catch (_) {
      // Panne passagère : on garde la ligne déjà affichée.
    }
  }

  /// Détail du trajet [trip] lisible ? Seul un 404 (ou la route absente)
  /// dit non ; une panne passagère n'enlève pas la ligne.
  Future<bool> _detailsOpen(CarrierTripModel trip) async {
    try {
      await _repository.carrierTrip(trip.announcementId);
      return true;
    } on StoresUnavailableException {
      return false;
    } catch (e) {
      return unwrapDioError(e) is! NotFoundException;
    }
  }

  /// Ligne « Mes trajets à faire » touchée.
  void trackCarrierTripsOpened(String companyId) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.carrierTripsOpened,
      properties: {'count': state.carrierTripCounts?[companyId] ?? 0},
    ),
  );

  Future<(String, StoreParcelCounts)> _countsOf(String storeId) async {
    Future<int?> count(StoreParcelTab tab) async {
      try {
        return await _repository.parcelCount(storeId, tab);
      } catch (_) {
        return null;
      }
    }

    final results = await Future.wait([
      count(StoreParcelTab.toReceive),
      count(StoreParcelTab.toDeliver),
    ]);
    return (
      storeId,
      StoreParcelCounts(toReceive: results[0], toDeliver: results[1]),
    );
  }

  /// Tuile « Colis à recevoir » / « Colis à livrer » touchée.
  void trackParcelsOpened(StoreParcelTab tab) => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.storeWorkParcelsOpened,
      properties: {'tab': tab.analyticsName},
    ),
  );

  /// Tuile « Scanner un colis » touchée.
  void trackScanOpened() => unawaited(
    _analytics.logEvent(
      AnalyticsEvents.storeWorkScanOpened,
      properties: {'source': 'activities'},
    ),
  );
}
