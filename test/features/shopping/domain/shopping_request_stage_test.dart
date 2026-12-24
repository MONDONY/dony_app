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

  test('après l accord, plus loin ou annulé : l écran d avant', () {
    for (final status in [
      'DISPUTED',
      'PARCEL_REFUSED',
      'HANDED_OVER',
      'IN_TRANSIT',
      'DELIVERED',
    ]) {
      expect(stage(requestThread(status: status)), isNull, reason: status);
    }
  });

  test('trajet annulé pendant l attente : fermée, un autre voyageur', () {
    expect(
      stage(requestThread(status: 'CANCELLED')),
      ShoppingRequestStage.closed,
    );
    // Après un accord, le client a pu payer le marchand.
    expect(
      stage(
        requestThread(
          status: 'CANCELLED',
          messages: const [requestProposal, requestAccept],
        ),
      ),
      isNull,
    );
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

  test('voyageur, ou colis ordinaire : jamais', () {
    expect(stage(requestThread(role: 'TRAVELER')), isNull);
    expect(stage(requestThread(shopping: false)), isNull);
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

  test('mots du voyageur : les derniers, jamais ceux du client', () {
    expect(
      shoppingTravelerWords(
        requestThread(
          messages: [
            requestProposal,
            requestCounter('t-1', 40, body: ' Il me reste peu de place. '),
          ],
        ),
      ),
      'Il me reste peu de place.',
    );
    expect(
      shoppingTravelerWords(requestThread(messages: [requestProposal])),
      isNull,
    );
    expect(
      shoppingTravelerWords(
        requestThread(messages: [requestProposal, requestCounter('t-1', 40)]),
      ),
      isNull,
    );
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
