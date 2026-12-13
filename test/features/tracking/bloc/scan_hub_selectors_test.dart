import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/tracking/bloc/scan_hub_selectors.dart';
import 'package:flutter_test/flutter_test.dart';

AnnouncementModel _trip(String id, String status, DateTime date) =>
    AnnouncementModel(
      id: id,
      travelerId: 'traveler-1',
      status: status,
      departureDate: date,
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      availableKg: 10,
      totalKg: 20,
      pricePerKg: 5,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

BidModel _bid(String status, {String parcelKind = 'STANDARD'}) => BidModel(
  id: 'b-$status-$parcelKind',
  announcementId: 'a',
  senderId: 's',
  status: status,
  parcelKind: parcelKind,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

BidModel _shopping(String status) => _bid(status, parcelKind: 'SHOPPING');

void main() {
  group('selectScannableTrips', () {
    test(
      'IN_PROGRESS triés par date, avant les ACTIVE/FULL triés par date',
      () {
        final trips = [
          _trip('1', 'ACTIVE', DateTime(2026, 7)),
          _trip('2', 'IN_PROGRESS', DateTime(2026, 6, 20)),
          _trip('3', 'IN_PROGRESS', DateTime(2026, 6, 10)),
          _trip('4', 'FULL', DateTime(2026, 6, 28)),
        ];
        final result = selectScannableTrips(trips);
        expect(result.map((t) => t.id), ['3', '2', '4', '1']);
      },
    );

    test('un seul trajet scannable → liste à un élément', () {
      final trips = [_trip('1', 'IN_PROGRESS', DateTime(2026, 6, 20))];
      expect(selectScannableTrips(trips).map((t) => t.id), ['1']);
    });

    test('aucun trajet scannable → liste vide', () {
      expect(
        selectScannableTrips([_trip('1', 'CANCELLED', DateTime(2026))]),
        isEmpty,
      );
      expect(selectScannableTrips(const []), isEmpty);
    });
  });

  group('nextRequiredStep', () {
    test('ACCEPTED → DEPART', () {
      expect(nextRequiredStep(_bid('ACCEPTED')), 'DEPART');
    });
    test('HANDED_OVER → ARRIVEE (transit facultatif)', () {
      expect(nextRequiredStep(_bid('HANDED_OVER')), 'ARRIVEE');
    });
    test('IN_TRANSIT → ARRIVEE', () {
      expect(nextRequiredStep(_bid('IN_TRANSIT')), 'ARRIVEE');
    });
    test('ARRIVED → ARRIVEE (jamais DEPART)', () {
      expect(nextRequiredStep(_bid('ARRIVED')), 'ARRIVEE');
    });
    test('COMPLETED → null (tout est déjà scanné)', () {
      expect(nextRequiredStep(_bid('COMPLETED')), isNull);
    });

    test('achat en ligne ACCEPTED → null : jamais de scan Départ, la remise '
        'passe par sa réception', () {
      expect(nextRequiredStep(_shopping('ACCEPTED')), isNull);
      expect(awaitsShoppingReception(_shopping('ACCEPTED')), isTrue);
    });

    test('achat en ligne reçu (HANDED_OVER) → ARRIVEE, comme un colis '
        'ordinaire', () {
      expect(nextRequiredStep(_shopping('HANDED_OVER')), 'ARRIVEE');
      expect(nextRequiredStep(_shopping('IN_TRANSIT')), 'ARRIVEE');
      expect(nextRequiredStep(_shopping('COMPLETED')), isNull);
      expect(awaitsShoppingReception(_shopping('HANDED_OVER')), isFalse);
    });

    test('colis ordinaire ACCEPTED : toujours DEPART', () {
      expect(nextRequiredStep(_bid('ACCEPTED')), 'DEPART');
      expect(awaitsShoppingReception(_bid('ACCEPTED')), isFalse);
    });
  });

  group('defaultScanTripId', () {
    test('un trajet qui n\'a qu\'un achat en ligne à recevoir n\'est pas '
        'choisi pour « Valider »', () {
      final trips = [
        _trip('shop', 'IN_PROGRESS', DateTime(2026, 6, 10)),
        _trip('std', 'ACTIVE', DateTime(2026, 6, 20)),
      ];
      final bids = {
        'shop': [_shopping('ACCEPTED')],
        'std': [_bid('ACCEPTED')],
      };
      expect(defaultScanTripId(trips, bids), 'std');
    });
  });

  group('confirmedColis', () {
    test('garde les statuts confirmés, exclut PENDING/REJECTED/CANCELLED', () {
      final accepted = _bid('ACCEPTED');
      final handedOver = _bid('HANDED_OVER');
      final inTransit = _bid('IN_TRANSIT');
      final completed = _bid('COMPLETED');
      final pending = _bid('PENDING');
      final rejected = _bid('REJECTED');
      final cancelled = _bid('CANCELLED');
      final result = confirmedColis([
        accepted,
        handedOver,
        inTransit,
        completed,
        pending,
        rejected,
        cancelled,
      ]);
      expect(
        result,
        containsAll(<BidModel>[accepted, handedOver, inTransit, completed]),
      );
      expect(result, isNot(contains(pending)));
      expect(result, isNot(contains(rejected)));
      expect(result, isNot(contains(cancelled)));
      expect(result.length, 4);
    });

    test('ARRIVED reste dans le hub Scan & Suivi', () {
      final arrived = _bid('ARRIVED');
      expect(confirmedColis([arrived]), contains(arrived));
    });

    test('liste vide → liste vide', () {
      expect(confirmedColis(const []), isEmpty);
    });
  });

  group('colisStepProgress', () {
    test('ACCEPTED → aucune étape faite', () {
      final p = colisStepProgress(_bid('ACCEPTED'));
      expect(p.depart, isFalse);
      expect(p.transit, isFalse);
      expect(p.arrivee, isFalse);
    });
    test('HANDED_OVER → départ fait seulement', () {
      final p = colisStepProgress(_bid('HANDED_OVER'));
      expect(p.depart, isTrue);
      expect(p.transit, isFalse);
      expect(p.arrivee, isFalse);
    });
    test('IN_TRANSIT → départ + transit faits', () {
      final p = colisStepProgress(_bid('IN_TRANSIT'));
      expect(p.depart, isTrue);
      expect(p.transit, isTrue);
      expect(p.arrivee, isFalse);
    });
    test('ARRIVED → départ + transit faits, arrivée pas encore scannée', () {
      final p = colisStepProgress(_bid('ARRIVED'));
      expect(p.depart, isTrue);
      expect(p.transit, isTrue);
      expect(p.arrivee, isFalse);
    });
    test('COMPLETED → tout fait', () {
      final p = colisStepProgress(_bid('COMPLETED'));
      expect(p.depart, isTrue);
      expect(p.transit, isTrue);
      expect(p.arrivee, isTrue);
    });
  });

  group('defaultScanTripId', () {
    final trips = [
      _trip('en-cours', 'IN_PROGRESS', DateTime(2026, 6)),
      _trip('bientot', 'ACTIVE', DateTime(2026, 7)),
      _trip('plus-tard', 'ACTIVE', DateTime(2026, 8)),
    ];

    test(
      'premier trajet qui a un colis à valider, pas le premier par date',
      () {
        expect(
          defaultScanTripId(trips, {
            'en-cours': [_bid('COMPLETED'), _bid('PENDING')],
            'plus-tard': [_bid('IN_TRANSIT')],
          }),
          'plus-tard',
        );
      },
    );

    test('rien à valider → premier trajet', () {
      expect(
        defaultScanTripId(trips, {
          'bientot': [_bid('COMPLETED')],
        }),
        'en-cours',
      );
    });
  });

  group('transitClosedByArrival (FLUTTER-D6)', () {
    test('colis ARRIVED, aucun colis récupéré → transit fermé', () {
      expect(
        transitClosedByArrival([_bid('ARRIVED'), _bid('COMPLETED')]),
        isTrue,
      );
    });

    test('un colis encore HANDED_OVER → transit encore possible', () {
      expect(
        transitClosedByArrival([_bid('ARRIVED'), _bid('HANDED_OVER')]),
        isFalse,
      );
    });

    test('trajet pas encore arrivé → transit possible', () {
      expect(
        transitClosedByArrival([_bid('HANDED_OVER'), _bid('IN_TRANSIT')]),
        isFalse,
      );
      expect(transitClosedByArrival(const []), isFalse);
    });
  });
}
