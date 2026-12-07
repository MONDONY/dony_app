import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/utils/text_search.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show DateTimeRange, DateUtils;
import 'package:flutter_bloc/flutter_bloc.dart';

enum ShipmentPeriodBasis { departure, creation }

enum ShipmentPeriodPreset {
  all,
  thisWeek,
  thisMonth,
  last3Months,
  thisYear,
  custom,
}

/// Groupes de statuts pour les puces rapides (miroir de _populateLists).
const kEnvoisEnCours = <String>{
  'ACCEPTED',
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
};
const kEnvoisAVenir = <String>{
  'PENDING',
  'AWAITING_PAYMENT',
  'PAYMENT_ESCROWED',
};

/// Envois clos sans livraison. Puce « Non aboutis » : sans elle, ces colis
/// n'étaient visibles que sous « Tous ».
const kEnvoisNonAboutis = <String>{
  'REJECTED',
  'CANCELLED',
  'NO_SHOW',
  'EXPIRED',
  'PARCEL_REFUSED',
};
const kEnvoisPasses = <String>{'COMPLETED', ...kEnvoisNonAboutis};

const _statusPriority = {
  // ARRIVED est l'étape la plus avancée avant la livraison → priorité la plus
  // haute, sinon un colis arrivé retombait en bas de liste avec les COMPLETED.
  'ARRIVED': 7,
  'IN_TRANSIT': 6,
  'HANDED_OVER': 5,
  'ACCEPTED': 4,
  'PAYMENT_ESCROWED': 3,
  'AWAITING_PAYMENT': 2,
  'PENDING': 1,
  'COMPLETED': 0,
};

class ShipmentFilterState extends Equatable {
  final String query;
  final Set<String> statuses; // {} = tous
  final ShipmentPeriodBasis periodBasis;
  final ShipmentPeriodPreset periodPreset;
  final DateTimeRange? customRange;

  const ShipmentFilterState({
    this.query = '',
    this.statuses = const {},
    this.periodBasis = ShipmentPeriodBasis.departure,
    this.periodPreset = ShipmentPeriodPreset.all,
    this.customRange,
  });

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      statuses.isNotEmpty ||
      periodPreset != ShipmentPeriodPreset.all;

  ShipmentFilterState copyWith({String? query, Set<String>? statuses}) =>
      ShipmentFilterState(
        query: query ?? this.query,
        statuses: statuses ?? this.statuses,
        periodBasis: periodBasis,
        periodPreset: periodPreset,
        customRange: customRange,
      );

  // `statuses` (Set) est comparé sans tenir compte de l'ordre : Equatable utilise
  // DeepCollectionEquality, pas Set.== (qui dépend de l'ordre d'insertion).
  @override
  List<Object?> get props => [
    query,
    statuses,
    periodBasis,
    periodPreset,
    customRange,
  ];
}

bool shipmentMatchesQuery(BidModel b, String query) {
  final q = normalizeSearch(query.trim());
  if (q.isEmpty) return true;
  bool m(String? s) => s != null && normalizeSearch(s).contains(q);
  return m(b.departureCity) ||
      m(b.arrivalCity) ||
      m(b.recipientName) ||
      m(b.travelerName) ||
      m(b.trackingNumber);
}

DateTime shipmentDateFor(BidModel b, ShipmentPeriodBasis basis) =>
    basis == ShipmentPeriodBasis.departure
    ? (b.departureDate ?? b.createdAt)
    : b.createdAt;

DateTimeRange? rangeForPreset(
  ShipmentPeriodPreset preset,
  DateTimeRange? custom,
  DateTime now,
) {
  switch (preset) {
    case ShipmentPeriodPreset.all:
      return null;
    // Les périodes vont jusqu'à leur fin, pas jusqu'à maintenant : la base par
    // défaut est la date de départ, et un colis déposé aujourd'hui pour un
    // trajet qui part demain disparaissait de « Cette semaine » (FLUTTER-4Q).
    case ShipmentPeriodPreset.thisWeek:
      final monday = DateUtils.dateOnly(
        now,
      ).subtract(Duration(days: now.weekday - 1));
      return DateTimeRange(
        start: monday,
        end: _endOfDay(monday.add(const Duration(days: 6))),
      );
    case ShipmentPeriodPreset.thisMonth:
      return DateTimeRange(
        start: DateTime(now.year, now.month),
        end: _endOfDay(DateTime(now.year, now.month + 1, 0)),
      );
    case ShipmentPeriodPreset.last3Months:
      // dateOnly : on borne au début de journée pour ne pas exclure un envoi
      // daté plus tôt dans la journée que l'heure courante.
      return DateTimeRange(
        start: DateUtils.dateOnly(now.subtract(const Duration(days: 90))),
        end: _endOfDay(now),
      );
    case ShipmentPeriodPreset.thisYear:
      return DateTimeRange(
        start: DateTime(now.year),
        end: _endOfDay(DateTime(now.year, 12, 31)),
      );
    case ShipmentPeriodPreset.custom:
      if (custom == null) return null;
      return DateTimeRange(
        start: DateUtils.dateOnly(custom.start),
        end: _endOfDay(custom.end),
      );
  }
}

DateTime _endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

/// Rang d'un statut dans la liste (le plus avancé d'abord) ; inconnu : 0.
/// Partagé avec les colis hors Yadony, rangés dans la même liste.
int shipmentStatusPriority(String status) => _statusPriority[status] ?? 0;

/// Date de départ servant à l'ordre de la liste ; sans date, en dernier.
DateTime shipmentSortDate(DateTime? departure) => departure ?? DateTime(9999);

List<BidModel> _sortShipments(List<BidModel> bids) {
  bids.sort((a, b) {
    final pa = shipmentStatusPriority(a.status);
    final pb = shipmentStatusPriority(b.status);
    if (pa != pb) return pb.compareTo(pa);
    final da = shipmentSortDate(a.departureDate);
    final db = shipmentSortDate(b.departureDate);
    return da.compareTo(db);
  });
  return bids;
}

List<BidModel> applyShipmentFilters(
  List<BidModel> bids,
  ShipmentFilterState f,
  DateTime now,
) {
  // Un fil de négociation n'est pas un envoi ; le back l'écarte de /bids/me,
  // mais une prod pas encore déployée renvoyait les fils clos (FLUTTER-4Q).
  Iterable<BidModel> out = bids.where(
    (b) => b.status != 'NEGOTIATING' && b.status != 'NEGOTIATION_CLOSED',
  );
  if (f.statuses.isNotEmpty) {
    out = out.where((b) => f.statuses.contains(b.status));
  }
  if (f.query.trim().isNotEmpty) {
    out = out.where((b) => shipmentMatchesQuery(b, f.query));
  }
  final range = rangeForPreset(f.periodPreset, f.customRange, now);
  if (range != null) {
    out = out.where((b) {
      final d = shipmentDateFor(b, f.periodBasis);
      return !d.isBefore(range.start) && !d.isAfter(range.end);
    });
  }
  return _sortShipments(out.toList());
}

/// Statuts demandés par l'URL (`/envois?status=delivered`). Une valeur
/// inconnue laisse la liste sur « Tous ».
Set<String> resolveShipmentStatuses(String? value) =>
    value == 'delivered' ? const {'COMPLETED'} : const {};

class ShipmentFilterCubit extends Cubit<ShipmentFilterState> {
  ShipmentFilterCubit(this._analytics) : super(const ShipmentFilterState());
  final AnalyticsService _analytics;

  void setQuery(String query) => emit(state.copyWith(query: query));

  void setStatuses(Set<String> statuses) {
    emit(state.copyWith(statuses: statuses));
    _track();
  }

  void applyQuickPreset(Set<String> group) {
    emit(state.copyWith(statuses: group));
    _track();
  }

  void setPeriod({
    required ShipmentPeriodBasis basis,
    required ShipmentPeriodPreset preset,
    DateTimeRange? range,
  }) {
    emit(
      ShipmentFilterState(
        query: state.query,
        statuses: state.statuses,
        periodBasis: basis,
        periodPreset: preset,
        customRange: preset == ShipmentPeriodPreset.custom ? range : null,
      ),
    );
    _track();
  }

  void reset() => emit(const ShipmentFilterState());

  /// Statuts posés à l'arrivée sur l'écran, sans événement analytics.
  void seedStatuses(Set<String> statuses) {
    if (statuses.isEmpty) return;
    emit(state.copyWith(statuses: statuses));
  }

  void _track() {
    unawaited(
      _analytics.logEvent(
        AnalyticsEvents.shipmentFilterApplied,
        properties: {
          'has_query': state.query.trim().isNotEmpty,
          'status_count': state.statuses.length,
          'period_preset': state.periodPreset.name,
          'period_basis': state.periodBasis.name,
        },
      ),
    );
  }
}
