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

  group('ShoppingView : articles de la sélection', () {
    Map<String, dynamic> item(
      String id,
      int position, {
      String url = 'https://shop.example/p/1',
      Object? name = 'Robe',
      Object? amount = 49.9,
      Object? currency = 'EUR',
      Object? imageUrl = 'https://cdn.test/items/1.jpg?sig=1',
    }) => {
      'id': id,
      'position': position,
      'name': name,
      'priceAmount': amount,
      'priceCurrency': currency,
      'productUrl': url,
      'imageUrl': imageUrl,
    };

    ShoppingView view(List<Object?> items) => ShoppingView.fromJsonOrNull({
      'state': 'AWAITING_CONSENT',
      'items': items,
    })!;

    test('parses items in position order', () {
      final v = view([
        item('c', 2, url: 'https://shop.example/p/3'),
        item('a', 0),
        item('b', 1, url: 'https://shop.example/p/2'),
      ]);
      expect([for (final i in v.items) i.id], ['a', 'b', 'c']);
      final first = v.items.first;
      expect(first.name, 'Robe');
      expect(first.priceAmount, 49.9);
      expect(first.priceCurrency, 'EUR');
      expect(first.productUrl, Uri.parse('https://shop.example/p/1'));
      expect(first.imageUrl, 'https://cdn.test/items/1.jpg?sig=1');
    });

    test('drops an http item', () {
      final v = view([
        item('a', 0, url: 'http://shop.example/p/1'),
        item('b', 1),
      ]);
      expect([for (final i in v.items) i.id], ['b']);
    });

    test('drops an item with credentials, a fragment, a javascript link or '
        'no link', () {
      final v = view([
        item('a', 0, url: 'https://user:secret@shop.example/p/1'),
        item('b', 1, url: 'https://@shop.example/p/1'),
        item('c', 2, url: 'https://shop.example/p/1#avis'),
        item('d', 3, url: 'javascript:alert(1)'),
        item('e', 4, url: ''),
        {'id': 'f', 'position': 5, 'name': 'Sans lien'},
        'pas un objet',
        item('ok', 6),
      ]);
      expect([for (final i in v.items) i.id], ['ok']);
    });

    test('old back without items gives an empty list', () {
      final v = ShoppingView.fromJsonOrNull({'state': 'AWAITING_CONSENT'})!;
      expect(v.items, isEmpty);
      expect(
        ShoppingView.fromJsonOrNull({
          'state': 'CONSENTED',
          'items': 'x',
        })!.items,
        isEmpty,
      );
    });

    test('price needs both amount and currency, and a positive amount', () {
      final v = view([
        item('a', 0, currency: null),
        item('b', 1, amount: null),
        item('c', 2, amount: 0),
        item('d', 3, amount: '12.5', currency: 'USD'),
      ]);
      expect(v.items[0].priceAmount, isNull);
      expect(v.items[0].priceCurrency, isNull);
      expect(v.items[1].priceAmount, isNull);
      expect(v.items[2].priceAmount, isNull);
      expect(v.items[3].priceAmount, 12.5);
      expect(v.items[3].priceCurrency, 'USD');
    });

    test('ShoppingItem reads quantity and options, absent gives 1 and null, '
        '0, 100 or 2.5 give 1', () {
      final v = view([
        {...item('a', 0), 'quantity': 3, 'options': '  M, bleu  '},
        item('b', 1),
        {...item('c', 2), 'quantity': 0},
        {...item('d', 3), 'quantity': 100},
        {...item('e', 4), 'quantity': 2.5},
        {...item('f', 5), 'quantity': '4', 'options': '   '},
        {...item('g', 6), 'quantity': 99, 'options': 'x' * 300},
      ]);
      expect(v.items[0].quantity, 3);
      expect(v.items[0].options, 'M, bleu');
      expect(v.items[1].quantity, 1);
      expect(v.items[1].options, isNull);
      expect(v.items[2].quantity, 1);
      expect(v.items[3].quantity, 1);
      expect(v.items[4].quantity, 1);
      expect(v.items[5].quantity, 1);
      expect(v.items[5].options, isNull);
      expect(v.items[6].quantity, 99);
      expect(v.items[6].options, hasLength(120));

      final json = v.items[0].toJson();
      expect(json['quantity'], 3);
      expect(json['options'], 'M, bleu');
      expect(v.items[1].toJson(), isNot(contains('options')));
      expect(v.items[0].toString(), isNot(contains('bleu')));
    });

    test('options cut at 120 never split a surrogate pair', () {
      final v = view([
        {...item('a', 0), 'options': '${'x' * 119}\u{1F600}suite'},
      ]);
      final options = v.items.single.options!;
      expect(options, 'x' * 119);
      final last = options.codeUnitAt(options.length - 1);
      expect(last < 0xD800 || last > 0xDBFF, isTrue);
    });

    test('a non https image is ignored', () {
      final v = view([
        item('a', 0, imageUrl: 'http://cdn.test/1.jpg'),
        item('b', 1, imageUrl: null),
      ]);
      expect(v.items[0].imageUrl, isNull);
      expect(v.items[1].imageUrl, isNull);
    });

    test('toJson never writes the signed image url nor a name in toString', () {
      final v = view([item('a', 0)]);
      final json = v.toJson();
      expect(json.toString(), isNot(contains('cdn.test')));
      expect(json['items'], hasLength(1));
      expect(
        ShoppingView.fromJsonOrNull(json)!.items.single.productUrl,
        Uri.parse('https://shop.example/p/1'),
      );
      expect(v.items.single.toString(), isNot(contains('Robe')));
      expect(v.items.single.toString(), isNot(contains('shop.example')));
    });
  });

  group('ShoppingView : lot 3', () {
    test('purchaser absent : SENDER', () {
      final v = ShoppingView.fromJsonOrNull(_fullJson())!;
      expect(v.purchaser, 'SENDER');
      expect(v.toJson()['purchaser'], 'SENDER');
    });

    test('purchaser and item merchant code are read', () {
      final v = ShoppingView.fromJsonOrNull({
        ..._fullJson(),
        'purchaser': 'traveler',
        'items': [
          {
            'id': 'i1',
            'position': 0,
            'name': 'Robe',
            'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
            'merchantCode': 'zara',
          },
          {
            'id': 'i2',
            'position': 1,
            'name': 'Sac',
            'productUrl': 'https://www.zara.com/fr/fr/sac-p2.html',
            'merchantCode': ' ',
          },
        ],
      })!;
      expect(v.purchaser, 'TRAVELER');
      expect(v.items[0].merchantCode, 'zara');
      expect(v.items[1].merchantCode, isNull);
      expect(v.items[0].toJson()['merchantCode'], 'zara');
      expect(v.items[1].toJson(), isNot(contains('merchantCode')));
      expect(
        ShoppingView.fromJsonOrNull(v.toJson())!.items.first.merchantCode,
        'zara',
      );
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

    test('numéro à appeler : lu, dernière ligne de « Tout copier », jamais '
        'dans un journal', () {
      final json = _fullJson();
      (json['receptionAddress'] as Map)['phone'] = '+33612345678';
      final a = ShoppingView.fromJsonOrNull(json)!.receptionAddress!;
      expect(a.phone, '+33612345678');
      expect(a.copyAllText.split('\n').last, '+33612345678');
      expect(
        a.copyAllTextWith(country: 'France').split('\n').reversed.take(2),
        ['+33612345678', 'France'],
      );
      expect('$a', isNot(contains('612345678')));
    });

    test('sans numéro (ancien back, ou voyageur qui n\'en donne pas) : rien '
        'de plus à copier', () {
      final a = ShoppingView.fromJsonOrNull(_fullJson())!.receptionAddress!;
      expect(a.phone, isNull);
      expect(a.copyAllText, isNot(contains('+')));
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
