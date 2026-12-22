import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_journey_step.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

void main() {
  test('sans réponse, ou à payer : Réserver', () {
    for (final status in [
      'NEGOTIATING',
      'PENDING',
      'PAYMENT_ESCROWED',
      'AWAITING_PAYMENT',
    ]) {
      final journey = shoppingJourneyOf(shoppingTestBid(status: status));
      expect(journey?.step, ShoppingJourneyStep.reserve, reason: status);
      expect(journey?.done, isFalse, reason: status);
    }
  });

  test('accepté : Commander, avec ou sans commande', () {
    for (final orders in [
      const <ShoppingOrder>[],
      [shoppingTestOrder()],
    ]) {
      final journey = shoppingJourneyOf(
        shoppingTestBid(shopping: shoppingTestView(orders: orders)),
      );
      expect(journey?.step, ShoppingJourneyStep.order);
      expect(journey?.done, isFalse);
    }
  });

  test('reçu par le voyageur, ou en route : les trois étapes sont faites', () {
    final received = shoppingJourneyOf(
      shoppingTestBid(
        shopping: shoppingTestView(
          state: ShoppingState.received,
          orders: [shoppingTestOrder()],
        ),
      ),
    );
    expect(received, (
      step: ShoppingJourneyStep.order,
      done: true,
      title: ShoppingSenderTitle.received,
    ));

    final onTheWay = shoppingJourneyOf(shoppingTestBid(status: 'IN_TRANSIT'));
    expect(onTheWay?.done, isTrue);
    expect(onTheWay?.title, ShoppingSenderTitle.onTheWayToRecipient);
  });

  test('problème ou report : Commander, jamais « fait », titre gardé', () {
    final cases = {
      ShoppingState.problem: ShoppingSenderTitle.problem,
      ShoppingState.deferred: ShoppingSenderTitle.deferred,
      // Reçu après le départ : le colis n'est pas parti, rien n'est fini.
      ShoppingState.receivedDeferred: ShoppingSenderTitle.deferred,
    };
    cases.forEach((state, title) {
      final journey = shoppingJourneyOf(
        shoppingTestBid(
          shopping: shoppingTestView(
            state: state,
            orders: [shoppingTestOrder()],
          ),
        ),
      );
      expect(journey, (
        step: ShoppingJourneyStep.order,
        done: false,
        title: title,
      ), reason: '$state');
    });
  });

  test('colis ordinaire, annulé ou arrivé : pas d’en-tête', () {
    expect(shoppingJourneyOf(shoppingTestBid(parcelKind: 'STANDARD')), isNull);
    for (final status in ['CANCELLED', 'REJECTED', 'ARRIVED', 'COMPLETED']) {
      expect(
        shoppingJourneyOf(shoppingTestBid(status: status)),
        isNull,
        reason: status,
      );
    }
  });
}
