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
        'purchaser': 'SENDER',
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
        'purchaser': 'SENDER',
      });
    });

    test('deux articles de la sélection : items[0] sans imageKey nulle, '
        'aucun cartUrl', () {
      final details = ShoppingDetails(
        merchantCode: 'zara',
        merchantName: 'Zara',
        expectedDeliveryDate: DateTime(2026, 12, 20),
        items: const [
          ShoppingItemDetails(
            name: 'Robe midi satinée',
            priceAmount: 39.95,
            priceCurrency: 'EUR',
            productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
          ),
          ShoppingItemDetails(
            name: 'Sac cabas',
            productUrl: 'https://www.zara.com/fr/fr/sac-p2.html',
            imageKey: 'bids/sender-1/sac.jpg',
          ),
        ],
      );
      final json = details.toJson();
      expect(json, {
        'merchantName': 'Zara',
        'merchantCode': 'zara',
        'expectedDeliveryDate': '2026-12-20',
        'purchaser': 'SENDER',
        'items': [
          {
            'name': 'Robe midi satinée',
            'priceAmount': 39.95,
            'priceCurrency': 'EUR',
            'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
            'quantity': 1,
          },
          {
            'name': 'Sac cabas',
            'productUrl': 'https://www.zara.com/fr/fr/sac-p2.html',
            'imageKey': 'bids/sender-1/sac.jpg',
            'quantity': 1,
          },
        ],
      });
      expect((json['items'] as List).first, isNot(contains('imageKey')));
      expect(json, isNot(contains('cartUrl')));
    });

    test('sans article : la clé items est absente', () {
      final json = ShoppingDetails(
        merchantName: 'Zara',
        expectedDeliveryDate: DateTime(2026, 12, 20),
        cartCaptureKey: 'bids/sender-1/capture.jpg',
      ).toJson();
      expect(json, isNot(contains('items')));
    });

    test('égalité : les articles comptent', () {
      ShoppingDetails details(String name) => ShoppingDetails(
        merchantName: 'Zara',
        expectedDeliveryDate: DateTime(2026, 12, 20),
        items: [
          ShoppingItemDetails(
            name: name,
            productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
          ),
        ],
      );
      expect(details('Robe'), details('Robe'));
      expect(details('Robe').hashCode, details('Robe').hashCode);
      expect(details('Robe'), isNot(details('Sac')));
    });

    test('toString d un article : ni nom, ni lien, ni précisions', () {
      const item = ShoppingItemDetails(
        name: 'Robe midi satinée',
        productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
        imageKey: 'bids/sender-1/robe.jpg',
        quantity: 2,
        options: 'M, bleu, pour Awa',
      );
      expect('$item', isNot(contains('Robe')));
      expect('$item', isNot(contains('zara')));
      expect('$item', isNot(contains('Awa')));
      expect('$item', isNot(contains('bleu')));
    });

    test('toJson carries quantity always and options when set', () {
      const withOptions = ShoppingItemDetails(
        name: 'Robe',
        productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
        quantity: 2,
        options: 'M, bleu',
      );
      expect(withOptions.toJson(), {
        'name': 'Robe',
        'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
        'quantity': 2,
        'options': 'M, bleu',
      });
      const plain = ShoppingItemDetails(
        name: 'Robe',
        productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
      );
      expect(plain.toJson()['quantity'], 1);
      expect(plain.toJson(), isNot(contains('options')));
      // Quantité et précisions comptent dans l'égalité.
      expect(withOptions, isNot(plain));
      expect(
        withOptions,
        const ShoppingItemDetails(
          name: 'Robe',
          productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
          quantity: 2,
          options: 'M, bleu',
        ),
      );
    });
  });

  group('lot 3 contract', () {
    test('toJson sends purchaser SENDER and item merchant codes', () {
      final json = ShoppingDetails(
        merchantCode: 'zara',
        merchantName: 'Zara',
        expectedDeliveryDate: DateTime(2027, 1, 4),
        items: const [
          ShoppingItemDetails(
            name: 'Robe',
            productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
            merchantCode: 'zara',
          ),
          ShoppingItemDetails(
            name: 'Sac',
            productUrl: 'https://www.zara.com/fr/fr/sac-p2.html',
          ),
        ],
      ).toJson();
      expect(json['purchaser'], 'SENDER');
      final items = json['items'] as List;
      expect((items[0] as Map)['merchantCode'], 'zara');
      // Saisie libre : pas de code (nul côté back).
      expect(items[1] as Map, isNot(contains('merchantCode')));
    });

    test('purchaser is never omitted, even without item', () {
      final json = ShoppingDetails(
        merchantName: 'Decathlon',
        expectedDeliveryDate: DateTime(2027, 1, 4),
        cartCaptureKey: 'bids/s/c.jpg',
      ).toJson();
      expect(json['purchaser'], 'SENDER');
    });

    test('item merchant code counts in equality, never in toString', () {
      const a = ShoppingItemDetails(
        name: 'Robe',
        productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
        merchantCode: 'zara',
      );
      const b = ShoppingItemDetails(
        name: 'Robe',
        productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
      );
      expect(a, isNot(b));
      expect('$a', isNot(contains('Robe')));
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
          'temu:Temu',
          'aliexpress:AliExpress',
        ],
      );
    });
  });
}
