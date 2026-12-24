import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_reached_step.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

void main() {
  ShoppingReachedStep? step(
    String status, [
    ShoppingState state = ShoppingState.consented,
    BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
    String parcelKind = 'SHOPPING',
  ]) => shoppingReachedStepOf(
    shoppingTestBid(
      status: status,
      paymentMethod: paymentMethod,
      parcelKind: parcelKind,
      shopping: shoppingTestView(state: state),
    ),
  );

  test('colis : accord, place réservée, reçu, remis ; rien avant ni après une '
      'annulation', () {
    expect(step('PENDING'), isNull);
    // Accord vu depuis la fiche du colis, comme dans « Votre demande ».
    expect(step('AWAITING_PAYMENT'), ShoppingReachedStep.agreed);
    expect(
      step('PENDING', ShoppingState.consented, BidPaymentMethod.cash),
      ShoppingReachedStep.agreed,
      reason: 'espèces : un colis PENDING vient toujours d’un prix accepté',
    );
    expect(step('ACCEPTED'), ShoppingReachedStep.booked);
    expect(
      step('ACCEPTED', ShoppingState.deferred),
      ShoppingReachedStep.booked,
    );
    expect(step('ACCEPTED', ShoppingState.problem), ShoppingReachedStep.booked);
    expect(
      step('ACCEPTED', ShoppingState.receivedDeferred),
      ShoppingReachedStep.received,
    );
    expect(step('HANDED_OVER'), ShoppingReachedStep.received);
    expect(step('IN_TRANSIT'), ShoppingReachedStep.received);
    expect(step('ARRIVED'), ShoppingReachedStep.received);
    expect(step('COMPLETED'), ShoppingReachedStep.delivered);
    expect(step('CANCELLED'), isNull);
    expect(step('PARCEL_REFUSED'), isNull);
  });

  test('colis ordinaire : jamais une étape d’achat', () {
    for (final status in ['AWAITING_PAYMENT', 'ACCEPTED', 'COMPLETED']) {
      expect(
        step(
          status,
          ShoppingState.received,
          BidPaymentMethod.stripe,
          'STANDARD',
        ),
        isNull,
        reason: status,
      );
    }
  });

  test('« Votre demande » : accord, puis place réservée', () {
    expect(
      {
        for (final stage in ShoppingRequestStage.values)
          stage: shoppingReachedStepAt(stage),
      },
      {
        ShoppingRequestStage.waiting: null,
        ShoppingRequestStage.overdue: null,
        ShoppingRequestStage.counterOffer: null,
        ShoppingRequestStage.closed: null,
        ShoppingRequestStage.toPay: ShoppingReachedStep.agreed,
        ShoppingRequestStage.cashToConfirm: ShoppingReachedStep.agreed,
        ShoppingRequestStage.paidToConfirm: ShoppingReachedStep.agreed,
        ShoppingRequestStage.booked: ShoppingReachedStep.booked,
      },
    );
  });
}
