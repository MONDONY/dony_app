import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/domain/shopping_request_stage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_request_test_helpers.dart';

void main() {
  final now = DateTime.utc(2026, 12, 24, 17);

  ShoppingRequestStage? stage(BidNegotiation n) =>
      shoppingRequestStageOf(n, now: now);

  test('en attente jusqu à l heure de relance du back, comprise ensuite', () {
    expect(
      stage(requestThread(replyDueAt: now.add(const Duration(minutes: 1)))),
      ShoppingRequestStage.waiting,
    );
    expect(stage(requestThread(replyDueAt: now)), ShoppingRequestStage.overdue);
  });

  test('sans l heure du back (ancien serveur, voyageur qui a répondu) : '
      'jamais de relance', () {
    expect(stage(requestThread()), ShoppingRequestStage.waiting);
  });

  test('chaque moment du client', () {
    expect(
      stage(requestThread(myTurn: true)),
      ShoppingRequestStage.counterOffer,
    );
    for (final method in [
      BidPaymentMethod.stripe,
      BidPaymentMethod.mobileMoney,
    ]) {
      expect(
        stage(requestThread(status: 'AWAITING_PAYMENT', method: method)),
        ShoppingRequestStage.toPay,
      );
    }
    expect(
      stage(requestThread(status: 'PENDING', method: BidPaymentMethod.cash)),
      ShoppingRequestStage.cashToConfirm,
    );
    expect(
      stage(requestThread(status: 'ACCEPTED')),
      ShoppingRequestStage.booked,
    );
    // Payé sans que l'accord ait pu se conclure : l'adresse n'est pas là.
    expect(
      stage(requestThread(status: 'PAYMENT_ESCROWED')),
      ShoppingRequestStage.paidToConfirm,
    );
    for (final status in ['REJECTED', 'NEGOTIATION_CLOSED']) {
      expect(stage(requestThread(status: status)), ShoppingRequestStage.closed);
    }
  });

  test('chaque moment du voyageur', () {
    ShoppingRequestStage? traveler(
      String status, {
      bool myTurn = false,
      List<BidNegotiationMessage> messages = const [requestProposal],
    }) => stage(
      requestThread(
        role: 'TRAVELER',
        status: status,
        myTurn: myTurn,
        messages: messages,
      ),
    );
    expect(
      traveler('NEGOTIATING', myTurn: true),
      ShoppingRequestStage.toAnswer,
    );
    expect(traveler('NEGOTIATING'), ShoppingRequestStage.awaitingSender);
    expect(traveler('AWAITING_PAYMENT'), ShoppingRequestStage.awaitingPayment);
    expect(traveler('PENDING'), ShoppingRequestStage.commissionToSettle);
    // Demande qui n'est pas passée par la négociation : elle s'accepte.
    expect(
      traveler('PENDING', messages: const []),
      ShoppingRequestStage.paidToAnswer,
    );
    expect(traveler('PAYMENT_ESCROWED'), ShoppingRequestStage.paidToAnswer);
    expect(traveler('ACCEPTED'), ShoppingRequestStage.confirmed);
    expect(traveler('NEGOTIATION_CLOSED'), ShoppingRequestStage.closed);
  });

  test('après l accord : en route jusqu à la livraison, ou terminé', () {
    for (final role in ['SENDER', 'TRAVELER']) {
      for (final status in [
        'HANDED_OVER',
        'IN_TRANSIT',
        'ARRIVED',
        'DELIVERED',
        'COMPLETED',
      ]) {
        expect(
          stage(requestThread(status: status, role: role)),
          ShoppingRequestStage.underway,
          reason: '$role $status',
        );
      }
      for (final status in ['NO_SHOW', 'PARCEL_REFUSED', 'INCONNU']) {
        expect(
          stage(requestThread(status: status, role: role)),
          ShoppingRequestStage.ended,
          reason: '$role $status',
        );
      }
    }
  });

  test('arrêtée sans refus : fermée avant tout accord, terminée après', () {
    for (final status in ['CANCELLED', 'EXPIRED']) {
      expect(stage(requestThread(status: status)), ShoppingRequestStage.closed);
      // Après un accord, le client a pu payer le marchand.
      expect(
        stage(
          requestThread(
            status: status,
            messages: const [requestProposal, requestAccept],
          ),
        ),
        ShoppingRequestStage.ended,
      );
      expect(
        stage(requestThread(status: status, messages: const [])),
        ShoppingRequestStage.ended,
      );
    }
  });

  test('refusée après le paiement : le transport est rendu', () {
    BidNegotiation refused({
      BidPaymentMethod method = BidPaymentMethod.stripe,
      bool agreed = true,
    }) => requestThread(
      status: 'REJECTED',
      method: method,
      messages: [requestProposal, if (agreed) requestAccept],
    );
    expect(shoppingRequestRefunded(refused()), isTrue);
    expect(shoppingRequestRefunded(refused(agreed: false)), isFalse);
    expect(
      shoppingRequestRefunded(refused(method: BidPaymentMethod.cash)),
      isFalse,
    );
  });

  test('payée, à confirmer : l écran se relit tout seul', () {
    expect(requestThread(status: 'PAYMENT_ESCROWED').awaitsOtherParty, isTrue);
    expect(
      requestThread(
        status: 'PAYMENT_ESCROWED',
        role: 'TRAVELER',
      ).awaitsOtherParty,
      isFalse,
    );
    expect(
      requestThread(
        status: 'PAYMENT_ESCROWED',
        shopping: false,
      ).awaitsOtherParty,
      isFalse,
    );
  });

  test('colis ordinaire : jamais', () {
    expect(stage(requestThread(shopping: false)), isNull);
    expect(stage(requestThread(shopping: false, role: 'TRAVELER')), isNull);
  });

  group('qui a fermé', () {
    ShoppingRequestClosure closure(List<BidNegotiationMessage> messages) =>
        shoppingRequestClosureOf(
          requestThread(status: 'NEGOTIATION_CLOSED', messages: messages),
        );

    test('refus du voyageur, arrêt du client, silence', () {
      expect(
        closure([requestProposal, requestReject('t-1')]),
        ShoppingRequestClosure.byTraveler,
      );
      expect(
        closure([requestProposal, requestReject('u-1')]),
        ShoppingRequestClosure.bySender,
      );
      expect(closure([requestProposal]), ShoppingRequestClosure.expired);
    });

    test('ancien statut REJECTED sans message : le voyageur', () {
      expect(
        shoppingRequestClosureOf(requestThread(status: 'REJECTED')),
        ShoppingRequestClosure.byTraveler,
      );
    });
  });

  test('heure du back sans fuseau : lue en UTC', () {
    final n = BidNegotiation.fromJson(const {
      'bidId': 'b',
      'announcementId': 'a',
      'status': 'NEGOTIATING',
      'parcelKind': 'SHOPPING',
      'shoppingReplyDueAt': '2026-12-25T17:05:00',
      'shoppingOrderBefore': '2026-12-27',
    });
    expect(n.shoppingReplyDueAt, DateTime.utc(2026, 12, 25, 17, 5));
    expect(n.shoppingOrderBefore, DateTime(2026, 12, 27));
    final old = BidNegotiation.fromJson(const {
      'bidId': 'b',
      'announcementId': 'a',
      'status': 'NEGOTIATING',
    });
    expect(old.shoppingReplyDueAt, isNull);
    expect(old.shoppingOrderBefore, isNull);
  });
}
