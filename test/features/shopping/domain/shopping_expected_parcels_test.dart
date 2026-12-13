// Colis attendus chez le voyageur : filtre et ordre de « Colis attendu chez
// vous » sur l'écran du trajet.
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_expected_parcels.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

void main() {
  group('shoppingExpectedParcels', () {
    test('un colis ordinaire est ignoré', () {
      final standard = shoppingTestBid(
        parcelKind: 'STANDARD',
        withShopping: false,
      );
      expect(shoppingExpectedParcels([standard]), isEmpty);
    });

    test('un colis ordinaire qui porterait un bloc shopping est ignoré', () {
      final standard = shoppingTestBid(parcelKind: 'STANDARD');
      expect(shoppingExpectedParcels([standard]), isEmpty);
    });

    test('un achat en ligne sans bloc shopping est ignoré', () {
      expect(
        shoppingExpectedParcels([shoppingTestBid(withShopping: false)]),
        isEmpty,
      );
    });

    test('accord donné, problème signalé et report sont retenus', () {
      for (final state in [
        ShoppingState.consented,
        ShoppingState.problem,
        ShoppingState.deferred,
      ]) {
        final bid = shoppingTestBid(shopping: shoppingTestView(state: state));
        expect(shoppingExpectedParcels([bid]), [bid], reason: state.name);
      }
    });

    test('les autres états sont ignorés (reçu, clos, accord en attente)', () {
      for (final state in [
        ShoppingState.awaitingConsent,
        ShoppingState.received,
        ShoppingState.receivedDeferred,
        ShoppingState.closed,
        ShoppingState.unknown,
      ]) {
        final bid = shoppingTestBid(shopping: shoppingTestView(state: state));
        expect(shoppingExpectedParcels([bid]), isEmpty, reason: state.name);
      }
    });

    test('seul un colis ACCEPTED est retenu', () {
      for (final status in [
        'PENDING',
        'PAYMENT_ESCROWED',
        'REJECTED',
        'HANDED_OVER',
        'IN_TRANSIT',
        'CANCELLED',
      ]) {
        expect(
          shoppingExpectedParcels([shoppingTestBid(status: status)]),
          isEmpty,
          reason: status,
        );
      }
    });

    test('trié par date de livraison prévue, le plus proche d’abord', () {
      BidModel bidOn(String id, DateTime date) => shoppingTestBid(
        id: id,
        shopping: shoppingTestView(expectedDeliveryDate: date),
      );
      final late = bidOn('late', DateTime(2026, 12, 20));
      final soon = bidOn('soon', DateTime(2026, 12, 14));
      final mid = bidOn('mid', DateTime(2026, 12, 16));
      expect(
        [
          for (final b in shoppingExpectedParcels([late, soon, mid])) b.id,
        ],
        ['soon', 'mid', 'late'],
      );
    });

    test('un colis sans date connue passe en dernier', () {
      final undated = shoppingTestBid(
        id: 'undated',
        shopping: shoppingTestView(
          expectedDeliveryDate: DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
      final dated = shoppingTestBid(id: 'dated');
      expect(
        [
          for (final b in shoppingExpectedParcels([undated, dated])) b.id,
        ],
        ['dated', 'undated'],
      );
    });

    test('à date égale, l’ordre de la liste est gardé', () {
      final day = DateTime(2026, 12, 15);
      final a = shoppingTestBid(
        id: 'a',
        shopping: shoppingTestView(expectedDeliveryDate: day),
      );
      final b = shoppingTestBid(
        id: 'b',
        shopping: shoppingTestView(expectedDeliveryDate: day),
      );
      expect(
        [
          for (final x in shoppingExpectedParcels([a, b])) x.id,
        ],
        ['a', 'b'],
      );
      expect(
        [
          for (final x in shoppingExpectedParcels([b, a])) x.id,
        ],
        ['b', 'a'],
      );
    });

    test('liste vide : vide, la liste d’entrée n’est pas modifiée', () {
      expect(shoppingExpectedParcels(const []), isEmpty);
      final input = [
        shoppingTestBid(
          id: 'x',
          shopping: shoppingTestView(
            expectedDeliveryDate: DateTime(2026, 12, 20),
          ),
        ),
        shoppingTestBid(
          id: 'y',
          shopping: shoppingTestView(
            expectedDeliveryDate: DateTime(2026, 12, 14),
          ),
        ),
      ];
      shoppingExpectedParcels(input);
      expect([for (final b in input) b.id], ['x', 'y']);
    });
  });
}
