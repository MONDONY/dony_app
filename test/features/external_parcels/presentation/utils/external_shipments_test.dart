import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/presentation/utils/external_shipments.dart';
import 'package:dony/features/matching/bloc/shipment_filter_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_test/flutter_test.dart';

MyExternalParcel _parcel(
  String id, {
  ExternalParcelStatus status = ExternalParcelStatus.withTraveler,
  DateTime? departureAt,
  String departureCity = 'Paris',
  String arrivalCity = 'Dakar',
  String? counterpart = 'Khady',
  String? traveler = 'Ibrahima',
  List<ExternalParcelStep> steps = const [],
}) => MyExternalParcel(
  id: id,
  trackingNumber: 'DON-HY-$id',
  role: ExternalParcelRole.sender,
  status: status,
  departureCity: departureCity,
  arrivalCity: arrivalCity,
  departureAt: departureAt,
  weightKg: 12,
  contentCategory: 'Vêtements',
  photoUrl: null,
  counterpartFirstName: counterpart,
  travelerFirstName: traveler,
  trackingUrl: null,
  steps: steps,
);

BidModel _bid(String id, String status, {DateTime? departureDate}) => BidModel(
  id: id,
  announcementId: 'a1',
  senderId: 's1',
  status: status,
  departureCity: 'Paris',
  arrivalCity: 'Bamako',
  departureDate: departureDate,
  createdAt: DateTime(2026, 5),
  updatedAt: DateTime(2026, 5),
);

final _now = DateTime(2026, 12, 10, 12);

void main() {
  group('externalShipmentStepFor', () {
    test('1 enregistré, 2 en route, 3 arrivé, 4 livré', () {
      expect(externalShipmentStepFor(ExternalParcelStatus.atDepartureStore), 1);
      expect(externalShipmentStepFor(ExternalParcelStatus.withTraveler), 2);
      expect(externalShipmentStepFor(ExternalParcelStatus.arrived), 3);
      expect(externalShipmentStepFor(ExternalParcelStatus.delivered), 4);
    });

    test('rendu, annulé et inconnu : pas de frise', () {
      expect(externalShipmentStepFor(ExternalParcelStatus.returned), isNull);
      expect(externalShipmentStepFor(ExternalParcelStatus.cancelled), isNull);
      expect(externalShipmentStepFor(ExternalParcelStatus.unknown), isNull);
    });
  });

  group('applyExternalShipmentFilters : états', () {
    final all = [
      _parcel('open1', status: ExternalParcelStatus.atDepartureStore),
      _parcel('open2'),
      _parcel('open3', status: ExternalParcelStatus.arrived),
      _parcel('done', status: ExternalParcelStatus.delivered),
      _parcel('back', status: ExternalParcelStatus.returned),
      _parcel('off', status: ExternalParcelStatus.cancelled),
      _parcel('new', status: ExternalParcelStatus.unknown),
    ];

    List<String> ids(ShipmentFilterState f) =>
        applyExternalShipmentFilters(all, f, _now).map((p) => p.id).toList();

    test('« Tous » garde tout, même un statut inconnu', () {
      expect(ids(const ShipmentFilterState()), hasLength(7));
    });

    test('« En cours » : les colis ouverts', () {
      expect(
        ids(const ShipmentFilterState(statuses: kEnvoisEnCours)),
        unorderedEquals(['open1', 'open2', 'open3']),
      );
    });

    test('« Livrés » : seulement les livrés', () {
      expect(ids(const ShipmentFilterState(statuses: {'COMPLETED'})), ['done']);
    });

    test('« Non aboutis » : rendus et annulés', () {
      expect(
        ids(const ShipmentFilterState(statuses: kEnvoisNonAboutis)),
        unorderedEquals(['back', 'off']),
      );
    });

    test('« À venir » (en attente de paiement) : aucun colis hors Yadony, '
        'qui n\'a ni paiement ni attente', () {
      expect(ids(const ShipmentFilterState(statuses: kEnvoisAVenir)), isEmpty);
    });

    test('un statut individuel HANDED_OVER ou IN_TRANSIT garde « avec le '
        'voyageur »', () {
      expect(ids(const ShipmentFilterState(statuses: {'HANDED_OVER'})), [
        'open2',
      ]);
      expect(ids(const ShipmentFilterState(statuses: {'IN_TRANSIT'})), [
        'open2',
      ]);
    });
  });

  group('applyExternalShipmentFilters : recherche', () {
    final all = [
      _parcel('a'),
      _parcel('b', counterpart: 'Moussa', arrivalCity: 'Abidjan'),
      _parcel(
        'c',
        traveler: 'Fatoumata',
        counterpart: null,
        arrivalCity: 'Lyon',
      ),
    ];

    List<String> ids(String q) => applyExternalShipmentFilters(
      all,
      ShipmentFilterState(query: q),
      _now,
    ).map((p) => p.id).toList();

    test('ville, sans accent ni casse', () {
      expect(ids('abidjan'), ['b']);
      expect(ids('DAKAR'), ['a']);
    });

    test('prénom de l\'autre partie et du voyageur', () {
      expect(ids('khady'), ['a']);
      expect(ids('fatou'), ['c']);
    });

    test('numéro de suivi', () {
      expect(ids('hy-b'), ['b']);
    });

    test('rien de trouvé', () {
      expect(ids('zzz'), isEmpty);
    });
  });

  group('applyExternalShipmentFilters : période', () {
    final inRange = _parcel('in', departureAt: DateTime.utc(2026, 12, 11, 9));
    final outRange = _parcel('out', departureAt: DateTime.utc(2026, 8));
    final noDate = _parcel('none');

    ShipmentFilterState week({
      ShipmentPeriodBasis basis = ShipmentPeriodBasis.departure,
    }) => ShipmentFilterState(
      periodBasis: basis,
      periodPreset: ShipmentPeriodPreset.custom,
      customRange: DateTimeRange(
        start: DateTime(2026, 12, 7),
        end: DateTime(2026, 12, 13),
      ),
    );

    test('base départ : seul le colis dans la période reste', () {
      final out = applyExternalShipmentFilters(
        [inRange, outRange, noDate],
        week(),
        _now,
      );
      expect(out.map((p) => p.id), ['in']);
    });

    test('base création : date de la première étape, repli sur le départ', () {
      final created = _parcel(
        'created',
        departureAt: DateTime.utc(2026, 8),
        steps: [
          ExternalParcelStep(
            type: 'CREATED',
            label: 'Enregistré',
            occurredAt: DateTime.utc(2026, 12, 9, 8),
          ),
        ],
      );
      final out = applyExternalShipmentFilters(
        [created, inRange, outRange],
        week(basis: ShipmentPeriodBasis.creation),
        _now,
      );
      expect(out.map((p) => p.id), ['created', 'in']);
    });

    test('base création : l\'étape de date minimale, quel que soit l\'ordre '
        'reçu', () {
      // Étapes dans le désordre : la première de la liste n'est pas la plus
      // ancienne. La plus ancienne (6 août) sort de la période, la liste
      // reçue en premier (9 décembre) y serait.
      final shuffled = _parcel(
        'shuffled',
        departureAt: DateTime.utc(2026, 12, 11),
        steps: [
          ExternalParcelStep(
            type: 'ARRIVED',
            label: 'Arrivé',
            occurredAt: DateTime.utc(2026, 12, 9, 8),
          ),
          ExternalParcelStep(
            type: 'CREATED',
            label: 'Enregistré',
            occurredAt: DateTime.utc(2026, 8, 6),
          ),
        ],
      );
      final out = applyExternalShipmentFilters(
        [shuffled],
        week(basis: ShipmentPeriodBasis.creation),
        _now,
      );
      expect(out, isEmpty);
    });

    test('sans filtre de période, un colis sans date reste', () {
      final out = applyExternalShipmentFilters(
        [noDate],
        const ShipmentFilterState(),
        _now,
      );
      expect(out, hasLength(1));
    });
  });

  group('mergeShipmentEntries', () {
    test('sans colis hors Yadony : les colis Yadony, dans le même ordre', () {
      final bids = [_bid('b1', 'ARRIVED'), _bid('b2', 'ACCEPTED')];
      final out = mergeShipmentEntries(bids, const []);
      expect(out.map((e) => e.key), ['b1', 'b2']);
      expect(out.every((e) => e is BidShipmentEntry), isTrue);
    });

    test('mêle les deux par rang de statut puis date de départ', () {
      final bids = [
        _bid(
          'b-transit-early',
          'IN_TRANSIT',
          departureDate: DateTime(2026, 12),
        ),
        _bid(
          'b-transit-late',
          'IN_TRANSIT',
          departureDate: DateTime(2026, 12, 30),
        ),
        _bid('b-done', 'COMPLETED', departureDate: DateTime(2026, 11)),
      ];
      final externals = [
        _parcel('x-transit', departureAt: DateTime(2026, 12, 15)),
        _parcel(
          'x-arrived',
          status: ExternalParcelStatus.arrived,
          departureAt: DateTime(2026, 12, 20),
        ),
        _parcel(
          'x-done',
          status: ExternalParcelStatus.delivered,
          departureAt: DateTime(2026, 10),
        ),
      ];
      final out = mergeShipmentEntries(bids, externals);
      expect(out.map((e) => e.key), [
        'x-arrived',
        'b-transit-early',
        'x-transit',
        'b-transit-late',
        'x-done',
        'b-done',
      ]);
    });

    test('à rang et date égaux, le colis Yadony passe devant', () {
      final d = DateTime(2026, 12, 15);
      final out = mergeShipmentEntries(
        [_bid('b', 'IN_TRANSIT', departureDate: d)],
        [_parcel('x', departureAt: d)],
      );
      expect(out.map((e) => e.key), ['b', 'x']);
    });

    test('à rang et date égaux, les colis hors Yadony se départagent par '
        'identifiant, quel que soit l\'ordre reçu', () {
      final d = DateTime(2026, 12, 15);
      final a = mergeShipmentEntries(const [], [
        _parcel('b', departureAt: d),
        _parcel('a', departureAt: d),
        _parcel('c', departureAt: d),
      ]);
      final b = mergeShipmentEntries(const [], [
        _parcel('c', departureAt: d),
        _parcel('a', departureAt: d),
        _parcel('b', departureAt: d),
      ]);
      expect(a.map((e) => e.key), ['a', 'b', 'c']);
      expect(b.map((e) => e.key), ['a', 'b', 'c']);
      expect(
        applyExternalShipmentFilters(
          [_parcel('z', departureAt: d), _parcel('y', departureAt: d)],
          const ShipmentFilterState(),
          _now,
        ).map((p) => p.id),
        ['y', 'z'],
      );
    });

    test('sans colis Yadony : les colis hors Yadony triés', () {
      final out = mergeShipmentEntries(const [], [
        _parcel('late', departureAt: DateTime(2026, 12, 30)),
        _parcel('early', departureAt: DateTime(2026, 12, 2)),
      ]);
      expect(out.map((e) => e.key), ['early', 'late']);
      expect(out.every((e) => e is ExternalShipmentEntry), isTrue);
    });
  });
}
