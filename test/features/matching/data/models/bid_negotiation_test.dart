import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fil servi par le back à commission par paliers (yadony-back, commission
/// par grille) : grille figée du bid, réductions figées servies au seul
/// voyageur.
Map<String, dynamic> _json({
  String role = 'TRAVELER',
  Object? commissionGridId = 'g-thread',
  Object? commissionRate,
  Object? commissionOverrideRate,
  Object? commissionVoucherFactor,
}) => {
  'bidId': 'bid-1',
  'announcementId': 'ann-1',
  'status': 'NEGOTIATING',
  'role': role,
  'proposedGrossEur': 51.0,
  'commissionGridId': ?commissionGridId,
  'commissionRate': ?commissionRate,
  'commissionOverrideRate': ?commissionOverrideRate,
  'commissionVoucherFactor': ?commissionVoucherFactor,
};

void main() {
  // Recette du 17/12 (F1) : le fil se relit seul tant qu'il attend un geste
  // de l'autre partie, jamais pendant une saisie ni un paiement du lecteur.
  group('awaitsOtherParty', () {
    BidNegotiation thread({
      required String status,
      String role = 'SENDER',
      bool myTurn = false,
      BidPaymentMethod? paymentMethod,
    }) => BidNegotiation(
      bidId: 'bid-1',
      announcementId: 'ann-1',
      status: status,
      role: role,
      myTurn: myTurn,
      paymentMethod: paymentMethod,
    );

    test('en discussion : vrai quand c est à l autre de répondre', () {
      expect(thread(status: 'NEGOTIATING').awaitsOtherParty, isTrue);
      expect(
        thread(status: 'NEGOTIATING', myTurn: true).awaitsOtherParty,
        isFalse,
      );
    });

    test('accord à payer : le voyageur attend, l expéditeur paie', () {
      for (final method in [
        BidPaymentMethod.stripe,
        BidPaymentMethod.mobileMoney,
      ]) {
        expect(
          thread(
            status: 'AWAITING_PAYMENT',
            role: 'TRAVELER',
            paymentMethod: method,
          ).awaitsOtherParty,
          isTrue,
          reason: '$method',
        );
        expect(
          thread(
            status: 'AWAITING_PAYMENT',
            paymentMethod: method,
          ).awaitsOtherParty,
          isFalse,
          reason: '$method',
        );
      }
    });

    test('accord en espèces : l expéditeur attend, le voyageur règle', () {
      expect(thread(status: 'PENDING').awaitsOtherParty, isTrue);
      expect(
        thread(status: 'PENDING', role: 'TRAVELER').awaitsOtherParty,
        isFalse,
      );
    });

    test('fil terminé : plus rien à attendre', () {
      for (final status in [
        'ACCEPTED',
        'PAYMENT_ESCROWED',
        'NEGOTIATION_CLOSED',
        'CANCELLED',
      ]) {
        expect(
          thread(status: status).awaitsOtherParty,
          isFalse,
          reason: status,
        );
      }
    });
  });

  group('BidNegotiation : grille et réductions figées', () {
    test('lit commissionGridId, commissionOverrideRate, '
        'commissionVoucherFactor', () {
      final t = BidNegotiation.fromJson(
        _json(
          commissionRate: 0.12,
          commissionOverrideRate: 0.04,
          commissionVoucherFactor: 0.5,
        ),
      );
      expect(t.commissionGridId, 'g-thread');
      expect(t.commissionOverrideRate, 0.04);
      expect(t.commissionVoucherFactor, 0.5);
    });

    test('ancien back : les trois champs sont nuls', () {
      final t = BidNegotiation.fromJson(_json(commissionGridId: null));
      expect(t.commissionGridId, isNull);
      expect(t.commissionOverrideRate, isNull);
      expect(t.commissionVoucherFactor, isNull);
    });

    test('counterInNet vrai pour un voyageur sur un fil à grille sans '
        'commissionRate', () {
      final t = BidNegotiation.fromJson(_json());
      expect(t.commissionRate, isNull);
      expect(t.counterInNet, isTrue);
    });

    test('expéditeur sur un fil à grille : saisie brute', () {
      final t = BidNegotiation.fromJson(_json(role: 'SENDER'));
      expect(t.counterInNet, isFalse);
    });

    test('voyageur sans grille ni taux : saisie brute', () {
      final t = BidNegotiation.fromJson(_json(commissionGridId: null));
      expect(t.counterInNet, isFalse);
    });
  });

  group('shopping', () {
    Map<String, dynamic> base() => {
      'bidId': 'bid-1',
      'announcementId': 'ann-1',
      'status': 'NEGOTIATING',
    };

    test('fil ordinaire : valeurs par défaut', () {
      final t = BidNegotiation.fromJson(base());
      expect(t.parcelKind, 'STANDARD');
      expect(t.isShopping, isFalse);
      expect(t.shoppingConsentGiven, isFalse);
      expect(t.shoppingMerchantName, isNull);
      expect(t.shoppingExpectedDeliveryDate, isNull);
      expect(t.shoppingCartUrl, isNull);
      expect(t.shoppingCartCaptureUrl, isNull);
      expect(t.shoppingParcelValue, isNull);
      expect(t.shoppingParcelValueCurrency, isNull);
    });

    test('fil shopping : lit tous les champs', () {
      final t = BidNegotiation.fromJson({
        ...base(),
        'parcelKind': 'SHOPPING',
        'shoppingMerchantName': 'Zara',
        'shoppingExpectedDeliveryDate': '2026-12-20',
        'shoppingCartUrl': 'https://shop.example/cart',
        'shoppingCartCaptureUrl': 'https://img.example/cart.jpg',
        'shoppingParcelValue': 120,
        'shoppingParcelValueCurrency': 'EUR',
        'shoppingConsentGiven': true,
      });
      expect(t.isShopping, isTrue);
      expect(t.shoppingMerchantName, 'Zara');
      expect(t.shoppingExpectedDeliveryDate, DateTime(2026, 12, 20));
      expect(t.shoppingCartUrl, 'https://shop.example/cart');
      expect(t.shoppingCartCaptureUrl, 'https://img.example/cart.jpg');
      expect(t.shoppingParcelValue, 120.0);
      expect(t.shoppingParcelValueCurrency, 'EUR');
      expect(t.shoppingConsentGiven, isTrue);
    });

    test('negotiation reads shoppingItems', () {
      final t = BidNegotiation.fromJson({
        ...base(),
        'parcelKind': 'SHOPPING',
        'shoppingItems': [
          {
            'id': 'i2',
            'position': 1,
            'name': 'Sac',
            'productUrl': 'https://shop.example/p/2',
          },
          {
            'id': 'i1',
            'position': 0,
            'name': 'Robe',
            'priceAmount': 49.9,
            'priceCurrency': 'EUR',
            'productUrl': 'https://shop.example/p/1',
            'imageUrl': 'https://cdn.test/1.jpg?sig=1',
          },
          {
            'id': 'bad',
            'position': 2,
            'name': 'Piège',
            'productUrl': 'http://shop.example/p/3',
          },
        ],
      });
      expect([for (final i in t.shoppingItems) i.id], ['i1', 'i2']);
      expect(t.shoppingItems.first.priceAmount, 49.9);
    });

    test('negotiation without shoppingItems (old back) has an empty list', () {
      expect(BidNegotiation.fromJson(base()).shoppingItems, isEmpty);
    });
  });
}
