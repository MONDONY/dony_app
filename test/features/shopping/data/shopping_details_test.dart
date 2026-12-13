import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShoppingDetails.toJson', () {
    test('boutique connue avec lien : code, nom, date et lien', () {
      final details = ShoppingDetails(
        merchantCode: 'shein',
        merchantName: 'Shein',
        expectedDeliveryDate: DateTime(2026, 12, 20),
        cartUrl: 'https://www.shein.com/cart',
      );
      expect(details.toJson(), {
        'merchantName': 'Shein',
        'merchantCode': 'shein',
        'expectedDeliveryDate': '2026-12-20',
        'cartUrl': 'https://www.shein.com/cart',
      });
    });

    test('boutique « Autre » avec capture : ni code ni lien, la clé part', () {
      final details = ShoppingDetails(
        merchantName: 'Decathlon',
        expectedDeliveryDate: DateTime(2027, 1, 5, 23, 59),
        cartCaptureKey: 'bids/sender-1/capture.jpg',
      );
      expect(details.toJson(), {
        'merchantName': 'Decathlon',
        'expectedDeliveryDate': '2027-01-05',
        'cartCaptureKey': 'bids/sender-1/capture.jpg',
      });
    });
  });

  group('kShoppingMerchants', () {
    test('liste fixe du lot 1, dans l\'ordre', () {
      expect(
        [for (final m in kShoppingMerchants) '${m.code}:${m.name}'],
        [
          'shein:Shein',
          'zara:Zara',
          'amazon:Amazon',
          'asos:ASOS',
          'hm:H&M',
          'zalando:Zalando',
        ],
      );
    });
  });
}
