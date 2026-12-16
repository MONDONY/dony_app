import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_sender_step.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

/// Achat en ligne accepté dont la fiche est dans [state], avec ou sans
/// commande.
BidModel _accepted(ShoppingState state, {bool ordered = false}) =>
    shoppingTestBid(
      shopping: shoppingTestView(
        state: state,
        orders: ordered ? [shoppingTestOrder()] : const [],
      ),
    );

void main() {
  group('shoppingSenderProgress : étape et titre, statut par statut', () {
    final cases = <(String, BidModel, int, ShoppingSenderTitle)>[
      for (final status in ['NEGOTIATING', 'PENDING', 'PAYMENT_ESCROWED'])
        (
          '$status : le voyageur répond',
          shoppingTestBid(
            status: status,
            shopping: shoppingTestView(
              state: ShoppingState.awaitingConsent,
              receptionAddress: null,
            ),
          ),
          2,
          ShoppingSenderTitle.travelerReplies,
        ),
      (
        'AWAITING_PAYMENT : le voyageur a répondu, à l’expéditeur de payer',
        shoppingTestBid(
          status: 'AWAITING_PAYMENT',
          shopping: shoppingTestView(receptionAddress: null),
        ),
        2,
        ShoppingSenderTitle.payTransport,
      ),
      (
        'ACCEPTED sans commande : commander',
        _accepted(ShoppingState.consented),
        3,
        ShoppingSenderTitle.orderAtStore,
      ),
      (
        'ACCEPTED sans bloc shopping : commander, aucun plantage',
        shoppingTestBid(withShopping: false),
        3,
        ShoppingSenderTitle.orderAtStore,
      ),
      (
        'ACCEPTED avec une commande : commande enregistrée',
        _accepted(ShoppingState.consented, ordered: true),
        4,
        ShoppingSenderTitle.orderSaved,
      ),
      (
        'problème signalé sans commande : 4, jamais l’ordre de commander',
        _accepted(ShoppingState.problem),
        4,
        ShoppingSenderTitle.problem,
      ),
      (
        'problème signalé avec commande : 4, « Problème signalé »',
        _accepted(ShoppingState.problem, ordered: true),
        4,
        ShoppingSenderTitle.problem,
      ),
      (
        'reporté sans commande : 3 comme la frise « À commander », « Reporté »',
        _accepted(ShoppingState.deferred),
        3,
        ShoppingSenderTitle.deferred,
      ),
      (
        'reporté avec commande : 4 comme la frise « Commandé », « Reporté »',
        _accepted(ShoppingState.deferred, ordered: true),
        4,
        ShoppingSenderTitle.deferred,
      ),
      (
        'reçu puis reporté : 5 comme la frise « Reçu », « Reporté »',
        _accepted(ShoppingState.receivedDeferred, ordered: true),
        5,
        ShoppingSenderTitle.deferred,
      ),
      (
        'fiche RECEIVED : reçu par le voyageur',
        _accepted(ShoppingState.received, ordered: true),
        5,
        ShoppingSenderTitle.received,
      ),
      (
        'HANDED_OVER avant le départ : reçu par le voyageur',
        shoppingTestBid(
          status: 'HANDED_OVER',
          departureDate: DateTime.now().add(const Duration(days: 5)),
        ),
        5,
        ShoppingSenderTitle.received,
      ),
      (
        'HANDED_OVER après le départ : en route vers le destinataire',
        shoppingTestBid(
          status: 'HANDED_OVER',
          departureDate: DateTime(2020, 1, 10),
        ),
        6,
        ShoppingSenderTitle.onTheWayToRecipient,
      ),
      (
        'IN_TRANSIT, destinataire tiers : en route vers votre destinataire',
        shoppingTestBid(status: 'IN_TRANSIT'),
        6,
        ShoppingSenderTitle.onTheWayToRecipient,
      ),
      (
        'IN_TRANSIT, l’expéditeur est le destinataire : en route vers vous',
        shoppingTestBid(status: 'IN_TRANSIT', recipientIsSender: true),
        6,
        ShoppingSenderTitle.onTheWayToYou,
      ),
    ];
    for (final (name, bid, step, title) in cases) {
      test(name, () {
        final progress = shoppingSenderProgress(bid);
        expect(progress?.step, step);
        expect(progress?.title, title);
        expect(shoppingSenderStep(bid), step);
      });
    }

    for (final status in ['ARRIVED', 'COMPLETED', 'DELIVERED']) {
      test('$status : aucun en-tête, la frise du billet le dit déjà', () {
        final bid = shoppingTestBid(status: status);
        expect(shoppingSenderProgress(bid), isNull);
        expect(shoppingSenderStep(bid), 0);
        // La frise du billet porte bien l'étape (Arrivé / Livraison).
        expect(shoppingParcelStepFor(bid), isNotNull);
      });
    }

    for (final status in [
      'CANCELLED',
      'REJECTED',
      'NEGOTIATION_CLOSED',
      'EXPIRED',
      'PARCEL_REFUSED',
      'NO_SHOW',
      'STATUT_FUTUR',
    ]) {
      test('$status : pas d’en-tête', () {
        expect(shoppingSenderProgress(shoppingTestBid(status: status)), isNull);
        expect(shoppingSenderStep(shoppingTestBid(status: status)), 0);
      });
    }

    test('colis ordinaire : aucun en-tête à tous les statuts', () {
      for (final status in [
        'PENDING',
        'AWAITING_PAYMENT',
        'ACCEPTED',
        'IN_TRANSIT',
        'ARRIVED',
        'COMPLETED',
      ]) {
        final bid = shoppingTestBid(
          status: status,
          parcelKind: 'STANDARD',
          withShopping: false,
        );
        expect(shoppingSenderProgress(bid), isNull, reason: status);
        expect(shoppingSenderStep(bid), 0, reason: status);
      }
    });
  });

  group('cohérence avec la frise du billet', () {
    // En-tête 3 ↔ frise 1 (À commander), 4 ↔ 2 (Commandé), 5 ↔ 3 (Reçu),
    // 6 ↔ 4 (En route) : l'en-tête a toujours deux crans d'avance (panier et
    // réponse du voyageur), puis s'efface quand la frise dit Arrivé.
    final accepted = [
      for (final state in ShoppingState.values)
        if (state != ShoppingState.problem) ...[
          _accepted(state),
          _accepted(state, ordered: true),
        ],
      shoppingTestBid(status: 'IN_TRANSIT'),
      shoppingTestBid(status: 'HANDED_OVER', departureDate: DateTime(2020)),
      shoppingTestBid(
        status: 'HANDED_OVER',
        departureDate: DateTime.now().add(const Duration(days: 3)),
      ),
    ];
    for (final (i, bid) in accepted.indexed) {
      test('cas $i (${bid.status}, ${bid.shopping?.state})', () {
        final step = shoppingSenderStep(bid);
        final frise = shoppingParcelStepFor(bid);
        expect(step, (frise ?? 0) + 2);
      });
    }
  });

  group('shoppingAwaitsOrder : colis qui attend sa commande', () {
    test('accepté, accord donné, aucune commande : oui', () {
      expect(shoppingAwaitsOrder(_accepted(ShoppingState.consented)), isTrue);
    });

    final refused = <String, BidModel>{
      'commande enregistrée': _accepted(ShoppingState.consented, ordered: true),
      'reçu': _accepted(ShoppingState.received),
      'problème signalé': _accepted(ShoppingState.problem),
      'reporté': _accepted(ShoppingState.deferred),
      'reçu puis reporté': _accepted(ShoppingState.receivedDeferred),
      'clos': _accepted(ShoppingState.closed),
      'pas encore accepté': shoppingTestBid(status: 'PENDING'),
      'en route': shoppingTestBid(status: 'IN_TRANSIT'),
      'colis ordinaire': shoppingTestBid(parcelKind: 'STANDARD'),
      'sans bloc shopping': shoppingTestBid(withShopping: false),
    };
    for (final MapEntry(key: name, value: bid) in refused.entries) {
      test('$name : non', () => expect(shoppingAwaitsOrder(bid), isFalse));
    }
  });

  group('espèces à la livraison (lot 4)', () {
    BidModel cash(String status, {String kind = 'SHOPPING'}) => shoppingTestBid(
      status: status,
      parcelKind: kind,
      paymentMethod: BidPaymentMethod.cash,
      shopping: shoppingTestView(receptionAddress: null),
    );

    test('pending cash agreement shows the traveler confirms', () {
      expect(shoppingSenderProgress(cash('PENDING')), (
        step: 2,
        title: ShoppingSenderTitle.travelerConfirms,
      ));
      // Rien à commander tant que le voyageur n'a pas confirmé.
      expect(shoppingAwaitsOrder(cash('PENDING')), isFalse);
    });

    test('en discussion : le voyageur répond ; accepté : commander', () {
      expect(
        shoppingSenderProgress(cash('NEGOTIATING'))?.title,
        ShoppingSenderTitle.travelerReplies,
      );
      expect(
        shoppingSenderProgress(
          shoppingTestBid(paymentMethod: BidPaymentMethod.cash),
        ),
        (step: 3, title: ShoppingSenderTitle.orderAtStore),
      );
    });

    test('colis ordinaire en espèces : aucun en-tête', () {
      expect(shoppingSenderProgress(cash('PENDING', kind: 'STANDARD')), isNull);
    });
  });
}
