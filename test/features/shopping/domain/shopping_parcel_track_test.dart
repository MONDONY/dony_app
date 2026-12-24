import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_track.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

final _now = DateTime(2026, 12, 26, 9);

BidModel _bid({
  String status = 'ACCEPTED',
  ShoppingState state = ShoppingState.consented,
  List<ShoppingOrder>? orders,
  ShoppingReception? reception,
  ShoppingNextTrip? nextTrip,
  DateTime? departure,
  DateTime? arrival,
  String? arrivalTime,
  String parcelKind = 'SHOPPING',
}) => shoppingTestBid(
  status: status,
  parcelKind: parcelKind,
  departureDate: departure ?? DateTime(2027, 1, 5),
  arrivalDate: arrival,
  arrivalTime: arrivalTime,
  shopping: shoppingTestView(
    state: state,
    orders:
        orders ??
        [
          shoppingTestOrder(
            orderNumber: '',
            orderedAt: DateTime(2026, 12, 24, 18),
          ),
        ],
    reception: reception,
    nextTrip: nextTrip,
    expectedDeliveryDate: DateTime(2026, 12, 31),
  ),
);

ShoppingTrack _track(BidModel bid) => shoppingTrackOf(bid, now: _now)!;

ShoppingTrackLine _line(ShoppingTrack track, ShoppingTrackStep step) =>
    track.lines.singleWhere((l) => l.step == step);

void main() {
  test('rien avant la commande, pour un colis ordinaire ou annulé', () {
    expect(shoppingTrackOf(_bid(orders: const []), now: _now), isNull);
    expect(shoppingTrackOf(_bid(parcelKind: 'STANDARD'), now: _now), isNull);
    for (final status in ['CANCELLED', 'PARCEL_REFUSED', 'NEGOTIATING']) {
      expect(shoppingTrackOf(_bid(status: status), now: _now), isNull);
    }
  });

  test('commandé sans numéro : en route vers le voyageur, réception estimée, '
      'départ fixé', () {
    final track = _track(_bid(arrival: DateTime(2027, 1, 6)));
    expect(track.place, ShoppingTrackPlace.toTraveler);
    expect(track.lines.map((l) => l.done), [true, false, false, false]);
    expect(track.lines.map((l) => l.current), [false, true, false, false]);
    expect(track.lines.map((l) => (l.kind, l.date)), [
      (ShoppingTrackDateKind.exact, DateTime(2026, 12, 24, 18)),
      (ShoppingTrackDateKind.around, DateTime(2026, 12, 31)),
      (ShoppingTrackDateKind.exact, DateTime(2027, 1, 5)),
      (ShoppingTrackDateKind.from, DateTime(2027, 1, 6)),
    ]);
  });

  test('date d arrivée inconnue : « après le » départ, jamais une date '
      'inventée ; avec une heure seule, le jour du départ', () {
    final unknown = _line(_track(_bid()), ShoppingTrackStep.pickup);
    expect(unknown.kind, ShoppingTrackDateKind.after);
    expect(unknown.date, DateTime(2027, 1, 5));
    final sameDay = _line(
      _track(_bid(arrivalTime: '21:30')),
      ShoppingTrackStep.pickup,
    );
    expect(sameDay.kind, ShoppingTrackDateKind.from);
    expect(sameDay.date, DateTime(2027, 1, 5));
  });

  test('back sans date de commande : la ligne est faite, sans date', () {
    final line = _line(
      _track(_bid(orders: [shoppingTestOrder()])),
      ShoppingTrackStep.ordered,
    );
    expect((line.done, line.date), (true, null));
  });

  test('à deux jours du départ sans réception, cela se dit ; à trois jours, '
      'non', () {
    final soon = _track(_bid(departure: DateTime(2026, 12, 28, 6)));
    expect(soon.place, ShoppingTrackPlace.notArrived);
    expect(soon.daysToDeparture, 2);
    expect(
      _track(_bid(departure: DateTime(2026, 12, 29))).place,
      ShoppingTrackPlace.toTraveler,
    );
    expect(_track(_bid(departure: _now)).daysToDeparture, 0);
  });

  test('reçu, en vol, arrivé, livré', () {
    final reception = ShoppingReception(
      receivedAt: DateTime(2026, 12, 30, 14),
      conform: true,
    );
    final received = _track(_bid(status: 'HANDED_OVER', reception: reception));
    expect(received.place, ShoppingTrackPlace.atTraveler);
    expect(
      _line(received, ShoppingTrackStep.received).date,
      DateTime(2026, 12, 30, 14),
    );
    expect(_line(received, ShoppingTrackStep.departure).current, isTrue);

    final flying = _track(_bid(status: 'IN_TRANSIT', reception: reception));
    expect(flying.place, ShoppingTrackPlace.toCity);
    expect(_line(flying, ShoppingTrackStep.pickup).current, isTrue);

    expect(_track(_bid(status: 'ARRIVED')).place, ShoppingTrackPlace.atCity);
    final delivered = _track(_bid(status: 'COMPLETED'));
    expect(delivered.place, ShoppingTrackPlace.delivered);
    expect(delivered.lines.every((l) => l.done), isTrue);
    // Le jour de la remise n'est pas servi : aucune date, jamais celle de
    // l'arrivée à sa place.
    expect(_line(delivered, ShoppingTrackStep.pickup).date, isNull);
  });

  test('problème signalé : dit, sans annoncer la réception comme faite', () {
    final track = _track(
      _bid(
        state: ShoppingState.problem,
        reception: ShoppingReception(
          receivedAt: DateTime(2026, 12, 30),
          conform: false,
        ),
      ),
    );
    expect(track.place, ShoppingTrackPlace.problem);
    expect(_line(track, ShoppingTrackStep.received).done, isFalse);
  });

  group('resté à quai', () {
    test('le départ manqué ne s affiche plus : date estimée du prochain '
        'voyage une fois choisi d attendre, aucune sinon', () {
      final waiting = _track(
        _bid(
          state: ShoppingState.deferred,
          departure: DateTime(2026, 12, 20),
          arrival: DateTime(2026, 12, 21),
          nextTrip: ShoppingNextTrip(
            waitChosenAt: DateTime(2026, 12, 21),
            departureDate: DateTime(2027, 2, 2),
          ),
        ),
      );
      expect(waiting.place, ShoppingTrackPlace.leftBehind);
      final leaves = _line(waiting, ShoppingTrackStep.departure);
      expect((leaves.done, leaves.date), (false, DateTime(2027, 2, 2)));
      expect(leaves.kind, ShoppingTrackDateKind.around);
      expect(
        _line(waiting, ShoppingTrackStep.pickup).kind,
        ShoppingTrackDateKind.after,
      );

      final none = _track(
        _bid(
          state: ShoppingState.receivedDeferred,
          departure: DateTime(2026, 12, 20),
          nextTrip: ShoppingNextTrip(departureDate: DateTime(2027, 2, 2)),
        ),
      );
      expect(_line(none, ShoppingTrackStep.received).done, isTrue);
      for (final step in [
        ShoppingTrackStep.departure,
        ShoppingTrackStep.pickup,
      ]) {
        expect(_line(none, step).kind, ShoppingTrackDateKind.unknown);
      }
    });

    test('reçu après le départ : l annulation est ouverte avec le nouveau '
        'back, fermée avec l ancien', () {
      BidModel deferred(ShoppingNextTrip? next) => _bid(
        state: ShoppingState.receivedDeferred,
        reception: const ShoppingReception(conform: true),
        nextTrip: next,
      );
      expect(shoppingCancelLocked(deferred(const ShoppingNextTrip())), isFalse);
      expect(shoppingCancelLocked(deferred(null)), isTrue);
    });
  });
}
