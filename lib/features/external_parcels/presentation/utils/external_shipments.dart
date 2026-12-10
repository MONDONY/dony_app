import 'package:dony/core/utils/text_search.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';

/// Étape (1 à 4) de la frise `ShipmentStepper` d'un colis hors Yadony :
/// 1 enregistré, 2 avec le voyageur (en route), 3 arrivé, 4 livré. Rendu,
/// annulé ou inconnu : pas de frise (`null`), l'étape s'écrit en texte.
int? externalShipmentStepFor(ExternalParcelStatus s) => switch (s) {
  ExternalParcelStatus.atDepartureStore => 1,
  ExternalParcelStatus.withTraveler => 2,
  ExternalParcelStatus.arrived => 3,
  ExternalParcelStatus.delivered => 4,
  ExternalParcelStatus.returned ||
  ExternalParcelStatus.cancelled ||
  ExternalParcelStatus.unknown => null,
};

/// Statuts d'un colis Yadony que ce colis hors Yadony remplace dans les
/// filtres d'état de Mes colis. « En cours » = colis ouvert, « Livrés » =
/// livré, « Non aboutis » = rendu ou annulé. Aucune équivalence pour « À
/// venir » (en attente d'acceptation ou de paiement) : ce colis n'a ni
/// paiement ni attente, il n'y apparaît jamais. Statut inconnu : aucun, il
/// n'est donc montré que sous « Tous ».
Set<String> externalShipmentEquivalentStatuses(ExternalParcelStatus s) =>
    switch (s) {
      ExternalParcelStatus.atDepartureStore => const {'ACCEPTED'},
      ExternalParcelStatus.withTraveler => const {'IN_TRANSIT', 'HANDED_OVER'},
      ExternalParcelStatus.arrived => const {'ARRIVED'},
      ExternalParcelStatus.delivered => const {'COMPLETED'},
      ExternalParcelStatus.returned ||
      ExternalParcelStatus.cancelled => const {'CANCELLED'},
      ExternalParcelStatus.unknown => const {},
    };

/// Rang du colis dans la liste, le même que celui du statut équivalent d'un
/// colis Yadony (le plus avancé d'abord).
int _priority(MyExternalParcel p) {
  final eq = externalShipmentEquivalentStatuses(p.status);
  return eq.isEmpty ? 0 : shipmentStatusPriority(eq.first);
}

DateTime _sortDate(MyExternalParcel p) =>
    shipmentSortDate(p.departureAt?.toLocal());

/// Date prise en compte par le filtre de période : le départ, ou
/// l'enregistrement (première étape) pour la base « création » ; l'autre date
/// sert de repli. `null` : aucune des deux, le colis sort d'une période
/// choisie.
DateTime? _periodDate(MyExternalParcel p, ShipmentPeriodBasis basis) {
  // Le contrat ne garantit pas l'ordre des étapes : la plus ancienne est
  // l'enregistrement.
  final registered = p.steps.isEmpty
      ? null
      : p.steps
            .map((e) => e.occurredAt)
            .reduce((a, b) => a.isBefore(b) ? a : b);
  final date = basis == ShipmentPeriodBasis.departure
      ? p.departureAt ?? registered
      : registered ?? p.departureAt;
  return date?.toLocal();
}

bool _matchesQuery(MyExternalParcel p, String query) {
  final q = normalizeSearch(query.trim());
  if (q.isEmpty) return true;
  bool m(String? s) => s != null && normalizeSearch(s).contains(q);
  return m(p.departureCity) ||
      m(p.arrivalCity) ||
      m(p.counterpartFirstName) ||
      m(p.travelerFirstName) ||
      m(p.trackingNumber);
}

/// Les filtres de Mes colis (état, recherche, période) appliqués aux colis
/// hors Yadony, triés comme la liste des colis Yadony.
List<MyExternalParcel> applyExternalShipmentFilters(
  List<MyExternalParcel> parcels,
  ShipmentFilterState f,
  DateTime now,
) {
  Iterable<MyExternalParcel> out = parcels;
  if (f.statuses.isNotEmpty) {
    out = out.where(
      (p) =>
          externalShipmentEquivalentStatuses(p.status).any(f.statuses.contains),
    );
  }
  if (f.query.trim().isNotEmpty) {
    out = out.where((p) => _matchesQuery(p, f.query));
  }
  final range = rangeForPreset(f.periodPreset, f.customRange, now);
  if (range != null) {
    out = out.where((p) {
      final d = _periodDate(p, f.periodBasis);
      return d != null && !d.isBefore(range.start) && !d.isAfter(range.end);
    });
  }
  return _sorted(out);
}

/// Colis hors Yadony dans l'ordre de la liste : rang de statut, puis départ.
List<MyExternalParcel> _sorted(Iterable<MyExternalParcel> parcels) =>
    parcels.toList()..sort((a, b) {
      final pa = _priority(a);
      final pb = _priority(b);
      if (pa != pb) return pb.compareTo(pa);
      final byDate = _sortDate(a).compareTo(_sortDate(b));
      // Dernier critère stable : l'identifiant, pour que l'ordre ne dépende
      // pas de celui de la réponse.
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

/// Une ligne de Mes colis : un colis Yadony ou un colis hors Yadony.
sealed class ShipmentEntry {
  const ShipmentEntry();

  /// Identifiant du colis (clé de liste).
  String get key;
}

class BidShipmentEntry extends ShipmentEntry {
  const BidShipmentEntry(this.bid);

  final BidModel bid;

  @override
  String get key => bid.id;
}

class ExternalShipmentEntry extends ShipmentEntry {
  const ExternalShipmentEntry(this.parcel);

  final MyExternalParcel parcel;

  @override
  String get key => parcel.id;
}

/// Mêle les colis Yadony [bids] (déjà filtrés et triés par
/// `applyShipmentFilters`) et les colis hors Yadony [externals] (déjà filtrés)
/// par rang de statut puis date de départ, comme le tri de la liste. À égalité, le colis Yadony passe
/// devant. Sans colis hors Yadony, rend les colis Yadony dans leur ordre.
List<ShipmentEntry> mergeShipmentEntries(
  List<BidModel> bids,
  List<MyExternalParcel> unsortedExternals,
) {
  final externals = _sorted(unsortedExternals);
  final out = <ShipmentEntry>[];
  var i = 0;
  var j = 0;
  while (i < bids.length && j < externals.length) {
    final b = bids[i];
    final x = externals[j];
    final pb = shipmentStatusPriority(b.status);
    final px = _priority(x);
    final externalFirst = px != pb
        ? px > pb
        : _sortDate(x).isBefore(shipmentSortDate(b.departureDate));
    if (externalFirst) {
      out.add(ExternalShipmentEntry(x));
      j++;
    } else {
      out.add(BidShipmentEntry(b));
      i++;
    }
  }
  while (i < bids.length) {
    out.add(BidShipmentEntry(bids[i++]));
  }
  while (j < externals.length) {
    out.add(ExternalShipmentEntry(externals[j++]));
  }
  return out;
}
