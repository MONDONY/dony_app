import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _minimalBid() => {
  'id': 'bid1',
  'announcementId': 'ann1',
  'senderId': 'sender1',
  'weightKg': 5.0,
  'status': 'PENDING',
  'createdAt': '2024-01-01T00:00:00Z',
  'updatedAt': '2024-01-01T00:00:00Z',
};

void main() {
  group('BidModel : colis achat en ligne', () {
    test('colis ordinaire : STANDARD, pas de bloc shopping', () {
      final m = BidModel.fromJson(_minimalBid());
      expect(m.parcelKind, 'STANDARD');
      expect(m.shopping, isNull);
      expect(m.isShopping, isFalse);
    });

    test('parcelKind explicite STANDARD', () {
      final m = BidModel.fromJson(_minimalBid()..['parcelKind'] = 'STANDARD');
      expect(m.isShopping, isFalse);
    });

    test(
      'colis SHOPPING d\'un expéditeur avant acceptation : adresse nulle',
      () {
        final m = BidModel.fromJson(
          _minimalBid()
            ..['parcelKind'] = 'SHOPPING'
            ..['shopping'] = {
              'state': 'AWAITING_CONSENT',
              'merchantName': 'Zara',
              'expectedDeliveryDate': '2026-12-20',
              'consentGiven': false,
              'orders': <Object?>[],
              'strayDeclarable': false,
            },
        );
        expect(m.isShopping, isTrue);
        expect(m.shopping, isNotNull);
        expect(m.shopping!.state, ShoppingState.awaitingConsent);
        expect(m.shopping!.receptionAddress, isNull);
        expect(m.shopping!.merchantName, 'Zara');
      },
    );

    test('parcelKind inconnu ou nul : retombe sur STANDARD', () {
      expect(
        BidModel.fromJson(_minimalBid()..['parcelKind'] = null).parcelKind,
        'STANDARD',
      );
    });

    test('toJson : aller-retour du bloc shopping sans exception', () {
      final m = BidModel.fromJson(
        _minimalBid()
          ..['parcelKind'] = 'SHOPPING'
          ..['shopping'] = {
            'state': 'CONSENTED',
            'merchantName': 'Zara',
            'expectedDeliveryDate': '2026-12-20',
            'consentGiven': true,
            'orders': [
              {'id': 'o1', 'orderNumber': 'A', 'amount': 10, 'currency': 'EUR'},
            ],
          },
      );
      final back = BidModel.fromJson(m.toJson());
      expect(back.parcelKind, 'SHOPPING');
      expect(back.shopping!.state, ShoppingState.consented);
      expect(back.shopping!.orders.single.orderNumber, 'A');
    });
  });
}
