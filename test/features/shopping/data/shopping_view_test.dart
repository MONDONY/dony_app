import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _fullJson() => {
  'state': 'RECEIVED',
  'merchantCode': 'zara',
  'merchantName': 'Zara',
  'expectedDeliveryDate': '2026-12-20',
  'consentGiven': true,
  'receptionAddress': {
    'label': 'Chez Awa',
    'street': '12 rue de la Roquette',
    'extra': 'Bâtiment B',
    'postalCode': '75011',
    'city': 'Paris',
    'country': 'France',
    'recipientName': 'Awa Traoré',
  },
  'orders': [
    {
      'id': 'o1',
      'orderNumber': 'ZA-1001',
      'amount': 49.9,
      'currency': 'EUR',
      'expectedDeliveryDate': '2026-12-18',
      'trackingUrl': 'https://track.example/1',
      'captureUrl': 'https://img.example/1.jpg',
    },
    {'id': 'o2', 'orderNumber': 'ZA-1002', 'amount': 30, 'currency': 'EUR'},
  ],
  'reception': {
    'receivedAt': '2026-12-19T10:30:00',
    'weightKg': 2.4,
    'photoUrls': ['https://img.example/r1.jpg', 'https://img.example/r2.jpg'],
    'conform': true,
  },
  'cartUrl': 'https://shop.example/cart',
  'cartCaptureUrl': 'https://img.example/cart.jpg',
  'deferredAt': '2026-12-19T11:00:00',
  'strayArrivalAt': '2026-12-21T09:00:00',
  'strayDeclarable': true,
};

void main() {
  group('ShoppingView.fromJsonOrNull', () {
    test('null ou non-objet donne null', () {
      expect(ShoppingView.fromJsonOrNull(null), isNull);
      expect(ShoppingView.fromJsonOrNull('x'), isNull);
      expect(ShoppingView.fromJsonOrNull(<Object?>[]), isNull);
    });

    test(
      'lit un JSON complet : adresse, deux commandes, réception conforme',
      () {
        final v = ShoppingView.fromJsonOrNull(_fullJson())!;
        expect(v.state, ShoppingState.received);
        expect(v.merchantCode, 'zara');
        expect(v.merchantName, 'Zara');
        expect(v.expectedDeliveryDate, DateTime(2026, 12, 20));
        expect(v.consentGiven, isTrue);
        expect(v.receptionAddress!.street, '12 rue de la Roquette');
        expect(v.receptionAddress!.label, 'Chez Awa');
        expect(v.receptionAddress!.extra, 'Bâtiment B');
        expect(v.orders, hasLength(2));
        expect(v.orders[0].orderNumber, 'ZA-1001');
        expect(v.orders[0].amount, 49.9);
        expect(v.orders[0].expectedDeliveryDate, DateTime(2026, 12, 18));
        expect(v.orders[0].trackingUrl, 'https://track.example/1');
        expect(v.orders[0].captureUrl, 'https://img.example/1.jpg');
        expect(v.orders[1].amount, 30.0);
        expect(v.orders[1].expectedDeliveryDate, isNull);
        expect(v.orders[1].trackingUrl, isNull);
        expect(v.reception!.weightKg, 2.4);
        expect(v.reception!.photoUrls, hasLength(2));
        expect(v.reception!.conform, isTrue);
        expect(v.reception!.problemReason, isNull);
        // LocalDateTime du back = UTC sans fuseau : 10:30 UTC, pas 10:30 local.
        expect(
          v.reception!.receivedAt!.isAtSameMomentAs(
            DateTime.utc(2026, 12, 19, 10, 30),
          ),
          isTrue,
        );
        expect(v.cartUrl, 'https://shop.example/cart');
        expect(v.cartCaptureUrl, 'https://img.example/cart.jpg');
        expect(
          v.deferredAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 19, 11)),
          isTrue,
        );
        expect(
          v.strayArrivalAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 21, 9)),
          isTrue,
        );
        expect(v.hasExpectedDeliveryDate, isTrue);
        expect(v.strayDeclarable, isTrue);
      },
    );

    test('état inconnu donne unknown, sans exception', () {
      final v = ShoppingView.fromJsonOrNull({
        ..._fullJson(),
        'state': 'NEW_STATE',
      })!;
      expect(v.state, ShoppingState.unknown);
    });

    test('champs absents : valeurs par défaut, orders vide', () {
      final v = ShoppingView.fromJsonOrNull({'state': 'AWAITING_CONSENT'})!;
      expect(v.state, ShoppingState.awaitingConsent);
      expect(v.orders, isEmpty);
      expect(v.consentGiven, isFalse);
      expect(v.strayDeclarable, isFalse);
      expect(v.receptionAddress, isNull);
      expect(v.reception, isNull);
      expect(v.merchantCode, isNull);
      expect(v.merchantName, '');
    });

    test('réception avec motif inconnu : motif nul, sans exception', () {
      final v = ShoppingView.fromJsonOrNull({
        'state': 'PROBLEM',
        'reception': {
          'conform': false,
          'problemReason': 'WEIRD',
          'problemComment': 'Boîte écrasée',
        },
      })!;
      expect(v.reception!.conform, isFalse);
      expect(v.reception!.problemReason, isNull);
      expect(v.reception!.problemComment, 'Boîte écrasée');
      expect(v.reception!.photoUrls, isEmpty);
    });

    test('commande mal formée ignorée', () {
      final v = ShoppingView.fromJsonOrNull({
        'state': 'CONSENTED',
        'orders': [
          'oops',
          {'id': 'o1', 'orderNumber': 'A', 'amount': 1},
        ],
      })!;
      expect(v.orders, hasLength(1));
    });
  });

  group('ShoppingView : cas limites', () {
    test('horodatage invalide : null, sans exception', () {
      final v = ShoppingView.fromJsonOrNull({
        'state': 'RECEIVED',
        'deferredAt': 'pas une date',
        'strayArrivalAt': '',
        'reception': {'receivedAt': 'nope'},
      })!;
      expect(v.deferredAt, isNull);
      expect(v.strayArrivalAt, isNull);
      expect(v.reception!.receivedAt, isNull);
    });

    test('horodatage avec fuseau explicite lu à l\'instant exact', () {
      final v = ShoppingView.fromJsonOrNull({
        'state': 'RECEIVED',
        'deferredAt': '2026-12-19T11:00:00Z',
      })!;
      expect(
        v.deferredAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 19, 11)),
        isTrue,
      );
    });

    test('objet vide : vue unknown, sans exception', () {
      final v = ShoppingView.fromJsonOrNull(<String, dynamic>{})!;
      expect(v.state, ShoppingState.unknown);
      expect(v.orders, isEmpty);
      expect(v.hasExpectedDeliveryDate, isFalse);
    });

    test('orders et reception de mauvais type : ignorés', () {
      final v = ShoppingView.fromJsonOrNull({
        'state': 'CONSENTED',
        'orders': 'x',
        'reception': <Object?>[],
      })!;
      expect(v.orders, isEmpty);
      expect(v.reception, isNull);
    });

    test('amount en chaîne numérique', () {
      final v = ShoppingView.fromJsonOrNull({
        'state': 'CONSENTED',
        'orders': [
          {'id': 'o1', 'orderNumber': 'A', 'amount': '49.90'},
          {'id': 'o2', 'orderNumber': 'B', 'amount': 'abc'},
        ],
      })!;
      expect(v.orders[0].amount, 49.9);
      expect(v.orders[1].amount, 0.0);
    });

    test('toJson ne contient ni adresse ni photos signées', () {
      final json = ShoppingView.fromJsonOrNull(_fullJson())!.toJson();
      expect(json.containsKey('receptionAddress'), isFalse);
      expect((json['reception'] as Map).containsKey('photoUrls'), isFalse);
      expect(json.toString(), isNot(contains('Roquette')));
      expect(json.toString(), isNot(contains('r1.jpg')));
    });
  });

  group('ShoppingState.fromApi', () {
    test('tous les états du contrat', () {
      expect(
        ShoppingState.fromApi('AWAITING_CONSENT'),
        ShoppingState.awaitingConsent,
      );
      expect(ShoppingState.fromApi('CONSENTED'), ShoppingState.consented);
      expect(ShoppingState.fromApi('RECEIVED'), ShoppingState.received);
      expect(ShoppingState.fromApi('PROBLEM'), ShoppingState.problem);
      expect(ShoppingState.fromApi('DEFERRED'), ShoppingState.deferred);
      expect(
        ShoppingState.fromApi('RECEIVED_DEFERRED'),
        ShoppingState.receivedDeferred,
      );
      expect(ShoppingState.fromApi('CLOSED'), ShoppingState.closed);
      expect(ShoppingState.fromApi(null), ShoppingState.unknown);
    });
  });

  group('ShoppingProblemReason', () {
    test('fromApi et wire', () {
      for (final r in ShoppingProblemReason.values) {
        expect(ShoppingProblemReason.fromApi(r.wire), r);
      }
      expect(ShoppingProblemReason.forbiddenContent.wire, 'FORBIDDEN_CONTENT');
      expect(
        ShoppingProblemReason.missingOrDifferent.wire,
        'MISSING_OR_DIFFERENT',
      );
      expect(ShoppingProblemReason.damaged.wire, 'DAMAGED');
      expect(ShoppingProblemReason.other.wire, 'OTHER');
      expect(ShoppingProblemReason.fromApi('X'), isNull);
      expect(ShoppingProblemReason.fromApi(null), isNull);
    });
  });

  group('ShoppingReceptionAddress', () {
    test('cityLine et copyAllText', () {
      final a = ShoppingView.fromJsonOrNull(_fullJson())!.receptionAddress!;
      expect(a.cityLine, '75011 Paris');
      final lines = a.copyAllText.split('\n');
      expect(lines, [
        'Awa Traoré',
        '12 rue de la Roquette',
        'Bâtiment B',
        '75011 Paris',
        'France',
      ]);
    });

    test('copyAllText saute le complément absent ou vide', () {
      final a = ShoppingView.fromJsonOrNull({
        'state': 'CONSENTED',
        'receptionAddress': {
          'street': '1 rue X',
          'extra': '',
          'postalCode': '69001',
          'city': 'Lyon',
          'country': 'France',
          'recipientName': 'Moi',
        },
      })!.receptionAddress!;
      expect(a.copyAllText, 'Moi\n1 rue X\n69001 Lyon\nFrance');
      expect(a.label, isNull);
    });
  });
}
