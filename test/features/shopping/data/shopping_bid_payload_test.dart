import 'dart:convert';

import 'package:dony/features/matching/data/datasources/bid_negotiation_remote_datasource.dart';
import 'package:dony/features/matching/data/datasources/bid_remote_datasource.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

// Les trois chemins de création d'une demande (paiement carte, demande en
// Mobile Money ou espèces, proposition de prix) portent le bloc `shopping`
// d'un achat en ligne. Un colis ordinaire part octet pour octet comme avant.

const _bidJson = {
  'id': 'bid-001',
  'announcementId': 'ann-001',
  'senderId': 'sender-001',
  'weightKg': 2.0,
  'description': 'Vêtements',
  'status': 'PENDING',
  'voyageurConfirmed': false,
  'createdAt': '2026-12-13T00:00:00.000Z',
  'updatedAt': '2026-12-13T00:00:00.000Z',
};

const _checkoutJson = {
  'bidId': 'bid-001',
  'clientSecret': 'pi_secret',
  'publishableKey': 'pk',
  'expiresAt': '2026-12-14T10:00:00Z',
};

const _threadJson = {
  'bidId': 'bid-001',
  'announcementId': 'ann-001',
  'status': 'NEGOTIATING',
  'round': 1,
  'maxRounds': 6,
  'myTurn': false,
  'canCounter': true,
  'currency': 'EUR',
  'proposedGrossEur': 32.1,
};

final _details = ShoppingDetails(
  merchantCode: 'zara',
  merchantName: 'Zara',
  expectedDeliveryDate: DateTime(2026, 12, 15),
  cartUrl: 'https://www.zara.com/fr/panier',
  cartCaptureKey: 'bids/sender-001/panier.jpg',
);

const _shoppingJson = {
  'merchantName': 'Zara',
  'merchantCode': 'zara',
  'expectedDeliveryDate': '2026-12-15',
  'cartUrl': 'https://www.zara.com/fr/panier',
  'cartCaptureKey': 'bids/sender-001/panier.jpg',
  // Lot 3 : toujours envoyé, sur les trois chemins de création.
  'purchaser': 'SENDER',
};

/// Achat du lot 2b : les articles de la sélection, sans lien de panier ni
/// capture (un article suffit comme preuve).
final _withItems = ShoppingDetails(
  merchantCode: 'zara',
  merchantName: 'Zara',
  expectedDeliveryDate: DateTime(2026, 12, 15),
  items: const [
    ShoppingItemDetails(
      name: 'Robe midi satinée',
      priceAmount: 39.95,
      priceCurrency: 'EUR',
      productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
      imageKey: 'bids/sender-001/robe.jpg',
    ),
    ShoppingItemDetails(
      name: 'Sac cabas',
      productUrl: 'https://www.zara.com/fr/fr/sac-p2.html',
    ),
  ],
);

const _itemsJson = [
  {
    'name': 'Robe midi satinée',
    'priceAmount': 39.95,
    'priceCurrency': 'EUR',
    'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
    'imageKey': 'bids/sender-001/robe.jpg',
    'quantity': 1,
  },
  {
    'name': 'Sac cabas',
    'productUrl': 'https://www.zara.com/fr/fr/sac-p2.html',
    'quantity': 1,
  },
];

const _withItemsJson = {
  'merchantName': 'Zara',
  'merchantCode': 'zara',
  'expectedDeliveryDate': '2026-12-15',
  'purchaser': 'SENDER',
  'items': _itemsJson,
};

void main() {
  late RecordingApi api;

  setUp(() => api = RecordingApi());

  Map<String, dynamic> lastBody() => api.last.data as Map<String, dynamic>;

  group('POST /bids/checkout', () {
    Future<void> checkout({ShoppingDetails? shopping}) async {
      api.on('POST', '/bids/checkout', _checkoutJson);
      await BidRemoteDatasource(api.client).checkoutBid(
        announcementId: 'ann-001',
        weightKg: 2,
        description: 'Vêtements',
        contentCategory: 'Vêtements',
        recipientName: 'Awa Diop',
        recipientPhone: '+225070000000',
        parcelValue: 79.9,
        customsRiskAcknowledged: true,
        shopping: shopping,
      );
    }

    test('achat en ligne : le bloc shopping part avec la demande', () async {
      await checkout(shopping: _details);
      expect(lastBody()['shopping'], _shoppingJson);
      expect(lastBody()['parcelValue'], 79.9);
    });

    test('request body carries shopping.items', () async {
      await checkout(shopping: _withItems);
      final body = jsonDecode(jsonEncode(lastBody())) as Map<String, dynamic>;
      expect(body['shopping'], _withItemsJson);
      expect(body['shopping'], isNot(contains('cartUrl')));
    });

    test('colis ordinaire : corps inchangé, octet pour octet', () async {
      await checkout();
      expect(
        jsonEncode(lastBody()),
        '{"announcementId":"ann-001","description":"Vêtements",'
        '"contentCategory":"Vêtements","recipientName":"Awa Diop",'
        '"recipientPhone":"+225070000000","disclaimerSigned":true,'
        '"parcelValue":79.9,"customsRiskAcknowledged":true,"weightKg":2.0}',
      );
    });
  });

  group('POST /announcements/{id}/bids', () {
    Future<void> create({
      ShoppingDetails? shopping,
      BidPaymentMethod method = BidPaymentMethod.mobileMoney,
    }) async {
      api.on('POST', '/announcements/ann-001/bids', _bidJson);
      await BidRemoteDatasource(api.client).createBid(
        announcementId: 'ann-001',
        weightKg: 2,
        description: 'Vêtements',
        contentCategory: 'Vêtements',
        recipientName: 'Awa Diop',
        recipientPhone: '+225070000000',
        paymentMethod: method,
        parcelValue: 50000,
        customsRiskAcknowledged: true,
        shopping: shopping,
      );
    }

    test('achat en ligne en Mobile Money : moyen transmis tel quel, bloc '
        'shopping présent', () async {
      await create(shopping: _details);
      expect(lastBody()['paymentMethod'], 'MOBILE_MONEY');
      expect(lastBody()['shopping'], _shoppingJson);
    });

    test('articles de la sélection : shopping.items dans le corps', () async {
      await create(shopping: _withItems);
      final body = jsonDecode(jsonEncode(lastBody())) as Map<String, dynamic>;
      expect(body['shopping'], _withItemsJson);
    });

    test('colis ordinaire : corps inchangé, octet pour octet', () async {
      await create(method: BidPaymentMethod.cash);
      expect(
        jsonEncode(lastBody()),
        '{"description":"Vêtements","contentCategory":"Vêtements",'
        '"recipientName":"Awa Diop","recipientPhone":"+225070000000",'
        '"disclaimerSigned":true,"parcelValue":50000.0,'
        '"customsRiskAcknowledged":true,"paymentMethod":"CASH",'
        '"weightKg":2.0}',
      );
    });
  });

  group('POST /announcements/{id}/bids/negotiation', () {
    Future<void> propose({ShoppingDetails? shopping}) async {
      api.on('POST', '/announcements/ann-001/bids/negotiation', _threadJson);
      await BidNegotiationRemoteDatasource(api.client).propose(
        announcementId: 'ann-001',
        weightKg: 2,
        description: 'Vêtements',
        contentCategory: 'Vêtements',
        recipientName: 'Awa Diop',
        recipientPhone: '+225070000000',
        proposedTotalEur: 32.1,
        parcelValue: 79.9,
        customsRiskAcknowledged: true,
        shopping: shopping,
      );
    }

    test(
      'achat en ligne : le bloc shopping part avec la proposition',
      () async {
        await propose(shopping: _details);
        expect(lastBody()['shopping'], _shoppingJson);
        expect(lastBody()['paymentMethod'], 'STRIPE');
      },
    );

    test(
      'articles de la sélection : shopping.items avec la proposition',
      () async {
        await propose(shopping: _withItems);
        final body = jsonDecode(jsonEncode(lastBody())) as Map<String, dynamic>;
        expect(body['shopping'], _withItemsJson);
      },
    );

    test('colis ordinaire : corps inchangé, octet pour octet', () async {
      await propose();
      expect(
        jsonEncode(lastBody()),
        '{"description":"Vêtements","contentCategory":"Vêtements",'
        '"recipientName":"Awa Diop","recipientPhone":"+225070000000",'
        '"disclaimerSigned":true,"parcelValue":79.9,'
        '"customsRiskAcknowledged":true,"paymentMethod":"STRIPE",'
        '"proposedTotalEur":32.1,"weightKg":2.0}',
      );
    });
  });
}
