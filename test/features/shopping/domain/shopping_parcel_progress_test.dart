import 'package:dony/features/matching/presentation/widgets/shipment_card.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

void main() {
  group('shoppingParcelStepFor', () {
    test(
      'colis ordinaire : aucune étape shopping, shipmentStepFor inchangé',
      () {
        final standard = shoppingTestBid(
          parcelKind: 'STANDARD',
          withShopping: false,
        );
        expect(shoppingParcelStepFor(standard), isNull);
        // Non-régression : le colis ordinaire accepté reste à l'étape 1.
        expect(shipmentStepFor('ACCEPTED'), 1);
        expect(shipmentStepFor('HANDED_OVER'), 2);
        expect(shipmentStepFor('IN_TRANSIT'), 2);
        expect(shipmentStepFor('ARRIVED'), 3);
        expect(shipmentStepFor('COMPLETED'), 4);
        expect(shipmentStepFor('PENDING'), isNull);
      },
    );

    test('accepté sans commande : À commander (1)', () {
      expect(shoppingParcelStepFor(shoppingTestBid()), 1);
    });

    test('accepté avec une commande : Commandé (2)', () {
      final bid = shoppingTestBid(
        shopping: shoppingTestView(orders: [shoppingTestOrder()]),
      );
      expect(shoppingParcelStepFor(bid), 2);
    });

    test('reçu par le voyageur (remis, trajet pas parti) : 3', () {
      final bid = shoppingTestBid(
        status: 'HANDED_OVER',
        shopping: shoppingTestView(state: ShoppingState.received),
      );
      expect(shoppingParcelStepFor(bid), 3);
    });

    test('en route, arrivé, livré : 4, 5, 6', () {
      expect(shoppingParcelStepFor(shoppingTestBid(status: 'IN_TRANSIT')), 4);
      expect(
        shoppingParcelStepFor(
          shoppingTestBid(status: 'HANDED_OVER', departureDate: DateTime(2020)),
        ),
        4,
      );
      expect(shoppingParcelStepFor(shoppingTestBid(status: 'ARRIVED')), 5);
      expect(shoppingParcelStepFor(shoppingTestBid(status: 'COMPLETED')), 6);
    });

    test('problème signalé : reste à Commandé, sans étape Reçu', () {
      final bid = shoppingTestBid(
        shopping: shoppingTestView(
          state: ShoppingState.problem,
          orders: [shoppingTestOrder()],
        ),
      );
      expect(shoppingParcelStepFor(bid), 2);
    });

    test('reporté sans réception : reste à Commandé', () {
      final bid = shoppingTestBid(
        shopping: shoppingTestView(
          state: ShoppingState.deferred,
          orders: [shoppingTestOrder()],
        ),
      );
      expect(shoppingParcelStepFor(bid), 2);
    });

    test('avant l’accord, annulé ou refusé : aucune frise', () {
      for (final status in [
        'PENDING',
        'NEGOTIATING',
        'CANCELLED',
        'REJECTED',
      ]) {
        expect(
          shoppingParcelStepFor(shoppingTestBid(status: status)),
          isNull,
          reason: status,
        );
      }
    });

    test('achat en ligne sans bloc shopping : À commander, sans plantage', () {
      final bid = shoppingTestBid(withShopping: false);
      expect(shoppingParcelStepFor(bid), 1);
      expect(shoppingStampFor(bid), ShoppingStamp.toOrder);
      expect(shoppingCancelLocked(bid), isFalse);
      expect(shoppingOrdersEditable(bid), isFalse);
    });
  });

  group('shoppingStampFor', () {
    test('colis ordinaire : null (tampon habituel)', () {
      expect(
        shoppingStampFor(
          shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        ),
        isNull,
      );
    });

    test('À commander, Commandé, Reçu, Reporté, Problème signalé', () {
      expect(shoppingStampFor(shoppingTestBid()), ShoppingStamp.toOrder);
      expect(
        shoppingStampFor(
          shoppingTestBid(
            shopping: shoppingTestView(orders: [shoppingTestOrder()]),
          ),
        ),
        ShoppingStamp.ordered,
      );
      expect(
        shoppingStampFor(
          shoppingTestBid(
            status: 'HANDED_OVER',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
        ),
        ShoppingStamp.received,
      );
      expect(
        shoppingStampFor(
          shoppingTestBid(
            shopping: shoppingTestView(state: ShoppingState.receivedDeferred),
          ),
        ),
        ShoppingStamp.deferred,
      );
      expect(
        shoppingStampFor(
          shoppingTestBid(
            shopping: shoppingTestView(state: ShoppingState.deferred),
          ),
        ),
        ShoppingStamp.deferred,
      );
      expect(
        shoppingStampFor(
          shoppingTestBid(
            shopping: shoppingTestView(state: ShoppingState.problem),
          ),
        ),
        ShoppingStamp.problem,
      );
    });

    test('en route : tampon habituel', () {
      expect(shoppingStampFor(shoppingTestBid(status: 'IN_TRANSIT')), isNull);
    });
  });

  group('règles de la fiche', () {
    test('commandes modifiables : accepté, pas encore reçu', () {
      expect(shoppingOrdersEditable(shoppingTestBid()), isTrue);
      expect(
        shoppingOrdersEditable(
          shoppingTestBid(
            shopping: shoppingTestView(state: ShoppingState.deferred),
          ),
        ),
        isTrue,
      );
      for (final state in [
        ShoppingState.received,
        ShoppingState.problem,
        ShoppingState.receivedDeferred,
        ShoppingState.closed,
      ]) {
        expect(
          shoppingOrdersEditable(
            shoppingTestBid(shopping: shoppingTestView(state: state)),
          ),
          isFalse,
          reason: state.name,
        );
      }
      expect(
        shoppingOrdersEditable(shoppingTestBid(status: 'HANDED_OVER')),
        isFalse,
      );
    });

    test('annulation fermée après une réception conforme', () {
      expect(shoppingCancelLocked(shoppingTestBid()), isFalse);
      expect(
        shoppingCancelLocked(
          shoppingTestBid(
            status: 'HANDED_OVER',
            shopping: shoppingTestView(state: ShoppingState.received),
          ),
        ),
        isTrue,
      );
      expect(
        shoppingCancelLocked(
          shoppingTestBid(
            shopping: shoppingTestView(state: ShoppingState.receivedDeferred),
          ),
        ),
        isTrue,
      );
      expect(
        shoppingCancelLocked(
          shoppingTestBid(
            shopping: shoppingTestView(state: ShoppingState.problem),
          ),
        ),
        isFalse,
      );
      expect(
        shoppingCancelLocked(
          shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        ),
        isFalse,
      );
    });

    test('merchant uri ignores cartUrl and falls back to the first item '
        'origin', () {
      // Boutique connue : son site, jamais le lien du panier servi.
      expect(
        shoppingMerchantUri(
          shoppingTestView(cartUrl: 'https://www.zara.com/fr/panier'),
        ),
        Uri.parse('https://www.zara.com/fr/'),
      );
      expect(
        shoppingMerchantUri(shoppingTestView(cartUrl: 'http://evil.example')),
        Uri.parse('https://www.zara.com/fr/'),
      );
      // Boutique inconnue : l'origine https du premier article.
      final items = [
        shoppingTestItem(productUrl: 'https://boutique.example:8443/a/b?c=d'),
        shoppingTestItem(id: 'i2', productUrl: 'https://autre.example/x'),
      ];
      expect(
        shoppingMerchantUri(
          shoppingTestView(
            merchantCode: null,
            merchantName: 'Boutique',
            cartUrl: 'https://panier.example/cart',
            items: items,
          ),
        ),
        Uri.parse('https://boutique.example:8443/'),
      );
      // Ni site connu ni article : rien, même avec un lien de panier.
      expect(
        shoppingMerchantUri(
          shoppingTestView(
            merchantCode: null,
            merchantName: 'Decathlon',
            cartUrl: 'https://www.decathlon.fr/panier',
          ),
        ),
        isNull,
      );
    });

    test('clé de la capture déduite du lien signé de l’expéditeur', () {
      expect(
        shoppingOrderCaptureKey(
          shoppingTestOrder(
            captureUrl:
                'https://s3.test/yadony/bids/sender-1/1_c.jpg?X-Amz-Signature=a',
          ),
          senderId: 'sender-1',
        ),
        'bids/sender-1/1_c.jpg',
      );
      expect(
        shoppingOrderCaptureKey(
          shoppingTestOrder(
            captureUrl: 'https://s3.test/yadony/bids/other/1_c.jpg?sig=a',
          ),
          senderId: 'sender-1',
        ),
        isNull,
      );
      expect(
        shoppingOrderCaptureKey(shoppingTestOrder(), senderId: 'sender-1'),
        isNull,
      );
    });
  });

  group('shoppingReceptionOpen', () {
    for (final state in [
      ShoppingState.consented,
      ShoppingState.problem,
      ShoppingState.deferred,
    ]) {
      test('ACCEPTED, état ${state.name} : réception possible', () {
        expect(
          shoppingReceptionOpen(
            shoppingTestBid(shopping: shoppingTestView(state: state)),
          ),
          isTrue,
        );
      });
    }

    for (final state in [
      ShoppingState.awaitingConsent,
      ShoppingState.received,
      ShoppingState.receivedDeferred,
      ShoppingState.closed,
      ShoppingState.unknown,
    ]) {
      test('ACCEPTED, état ${state.name} : pas de réception', () {
        expect(
          shoppingReceptionOpen(
            shoppingTestBid(shopping: shoppingTestView(state: state)),
          ),
          isFalse,
        );
      });
    }

    test('colis remis, colis ordinaire ou bloc absent : pas de réception', () {
      expect(
        shoppingReceptionOpen(shoppingTestBid(status: 'HANDED_OVER')),
        isFalse,
      );
      expect(
        shoppingReceptionOpen(
          shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
        ),
        isFalse,
      );
      expect(
        shoppingReceptionOpen(shoppingTestBid(withShopping: false)),
        isFalse,
      );
    });
  });
}
