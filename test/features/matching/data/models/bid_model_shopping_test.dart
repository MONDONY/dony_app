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

    test('parcelKind nul : retombe sur STANDARD', () {
      expect(
        BidModel.fromJson(_minimalBid()..['parcelKind'] = null).parcelKind,
        'STANDARD',
      );
    });

    test('parcelKind inconnu : conservé, mais isShopping faux', () {
      final m = BidModel.fromJson(_minimalBid()..['parcelKind'] = 'FOO');
      expect(m.isShopping, isFalse);
    });

    test('toJson ne contient aucune adresse ni photo signée', () {
      final m = BidModel.fromJson(
        _minimalBid()
          ..['parcelKind'] = 'SHOPPING'
          ..['shopping'] = {
            'state': 'RECEIVED',
            'merchantName': 'Zara',
            'expectedDeliveryDate': '2026-12-20',
            'receptionAddress': {
              'street': '12 rue de la Roquette',
              'postalCode': '75011',
              'city': 'Paris',
              'country': 'France',
              'recipientName': 'Awa Traoré',
            },
            'reception': {
              'photoUrls': ['https://img.example/r1.jpg'],
              'conform': true,
            },
          },
      );
      expect(m.shopping!.receptionAddress, isNotNull);
      final text = m.toJson().toString();
      expect(text, isNot(contains('Roquette')));
      expect(text, isNot(contains('Awa')));
      expect(text, isNot(contains('r1.jpg')));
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
