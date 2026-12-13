import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

void main() {
  group('shoppingSenderStep', () {
    for (final status in [
      'NEGOTIATING',
      'PENDING',
      'AWAITING_PAYMENT',
      'PAYMENT_ESCROWED',
    ]) {
      test('$status : demande envoyée, étape 2', () {
        expect(
          shoppingSenderStep(
            shoppingTestBid(
              status: status,
              shopping: shoppingTestView(
                state: ShoppingState.awaitingConsent,
                receptionAddress: null,
              ),
            ),
          ),
          2,
        );
      });
    }

    test('ACCEPTED sans commande : étape 3', () {
      expect(shoppingSenderStep(shoppingTestBid()), 3);
    });

    test('ACCEPTED sans bloc shopping : étape 3, aucun plantage', () {
      expect(shoppingSenderStep(shoppingTestBid(withShopping: false)), 3);
    });

    test('ACCEPTED avec une commande : étape 4', () {
      expect(
        shoppingSenderStep(
          shoppingTestBid(
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
        ),
        4,
      );
    });

    test('problème signalé à la réception : reste à la commande (4)', () {
      expect(
        shoppingSenderStep(
          shoppingTestBid(
            shopping: shoppingTestView(
              state: ShoppingState.problem,
              orders: [shoppingTestOrder()],
            ),
          ),
        ),
        4,
      );
    });

    test('fiche RECEIVED : étape 5', () {
      expect(
        shoppingSenderStep(
          shoppingTestBid(
            shopping: shoppingTestView(
              state: ShoppingState.received,
              orders: [shoppingTestOrder()],
            ),
          ),
        ),
        5,
      );
    });

    test('HANDED_OVER avant le départ : étape 5', () {
      expect(
        shoppingSenderStep(
          shoppingTestBid(
            status: 'HANDED_OVER',
            departureDate: DateTime.now().add(const Duration(days: 5)),
          ),
        ),
        5,
      );
    });

    test('colis reporté : 4 sans réception, 5 reçu, libellé « Reporté »', () {
      final deferred = shoppingTestBid(
        shopping: shoppingTestView(
          state: ShoppingState.deferred,
          orders: [shoppingTestOrder()],
        ),
      );
      final receivedDeferred = shoppingTestBid(
        shopping: shoppingTestView(
          state: ShoppingState.receivedDeferred,
          orders: [shoppingTestOrder()],
        ),
      );
      expect(shoppingSenderStep(deferred), 4);
      expect(shoppingSenderDeferred(deferred), isTrue);
      expect(shoppingSenderStep(receivedDeferred), 5);
      expect(shoppingSenderDeferred(receivedDeferred), isTrue);
      expect(shoppingSenderDeferred(shoppingTestBid()), isFalse);
    });

    for (final status in ['IN_TRANSIT', 'ARRIVED', 'COMPLETED', 'DELIVERED']) {
      test('$status : étape 6', () {
        expect(shoppingSenderStep(shoppingTestBid(status: status)), 6);
      });
    }

    test('HANDED_OVER après le départ : déjà en route (6)', () {
      expect(
        shoppingSenderStep(
          shoppingTestBid(
            status: 'HANDED_OVER',
            departureDate: DateTime(2020, 1, 10),
          ),
        ),
        6,
      );
    });

    for (final status in [
      'CANCELLED',
      'REJECTED',
      'NEGOTIATION_CLOSED',
      'EXPIRED',
      'PARCEL_REFUSED',
      'NO_SHOW',
      'STATUT_FUTUR',
    ]) {
      test('$status : 0, pas d’en-tête', () {
        expect(shoppingSenderStep(shoppingTestBid(status: status)), 0);
      });
    }

    test('colis ordinaire : 0 à tous les statuts', () {
      for (final status in ['PENDING', 'ACCEPTED', 'IN_TRANSIT', 'COMPLETED']) {
        expect(
          shoppingSenderStep(
            shoppingTestBid(
              status: status,
              parcelKind: 'STANDARD',
              withShopping: false,
            ),
          ),
          0,
          reason: status,
        );
      }
    });
  });
}
