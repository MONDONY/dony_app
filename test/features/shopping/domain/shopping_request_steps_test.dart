import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/shopping/domain/shopping_request_steps.dart';
import 'package:flutter_test/flutter_test.dart';

BidNegotiationMessage _m(
  String id,
  BidNegotiationMessageKind kind,
  String author, {
  double? gross,
  double? net,
  String? body,
  DateTime? at,
}) => BidNegotiationMessage(
  id: id,
  kind: kind,
  authorId: author,
  proposedGrossEur: gross,
  proposedNetEur: net,
  body: body,
  createdAt: at,
);

BidNegotiation _thread(
  List<BidNegotiationMessage> messages, {
  String role = 'SENDER',
  double gross = 40,
  double? net,
}) => BidNegotiation(
  bidId: 'b',
  announcementId: 'a',
  status: 'NEGOTIATING',
  role: role,
  proposedGrossEur: gross,
  netEur: net,
  messages: messages,
  parcelKind: 'SHOPPING',
);

void main() {
  const proposal = BidNegotiationMessageKind.proposal;
  const counter = BidNegotiationMessageKind.counter;
  const accept = BidNegotiationMessageKind.accept;
  const reject = BidNegotiationMessageKind.reject;

  final messages = [
    _m('1', proposal, 'awa', gross: 32.1, net: 30, body: ' Petit carton. '),
    _m('2', counter, 'moussa', gross: 40, net: 37.4, body: '  '),
    _m('3', accept, 'awa'),
  ];

  test('le client : demande, prix d en face, accord, au brut', () {
    final steps = shoppingRequestSteps(_thread(messages));
    final sent = steps[0] as ShoppingRequestSent;
    expect((sent.mine, sent.price, sent.words), (true, 32.1, 'Petit carton.'));
    final offer = steps[1] as ShoppingPriceOffered;
    expect(
      (offer.mine, offer.price, offer.previous, offer.words),
      (false, 40, 32.1, null),
    );
    expect((steps[2] as ShoppingPriceAgreed).price, 40);
  });

  test('le voyageur : les mêmes étapes, à son net, jamais le brut', () {
    final steps = shoppingRequestSteps(
      _thread(messages, role: 'TRAVELER', net: 37.4),
    );
    final sent = steps[0] as ShoppingRequestSent;
    expect((sent.mine, sent.price), (false, 30));
    final offer = steps[1] as ShoppingPriceOffered;
    expect((offer.mine, offer.price, offer.previous), (true, 37.4, 30));
    expect((steps[2] as ShoppingPriceAgreed).price, 37.4);
  });

  test('net absent des messages (ancien back) : celui du fil pour le prix en '
      'cours, rien pour les autres', () {
    final steps = shoppingRequestSteps(
      _thread(
        [
          _m('1', proposal, 'awa', gross: 32.1),
          _m('2', counter, 'moussa', gross: 40),
        ],
        role: 'TRAVELER',
        net: 37.4,
      ),
    );
    expect((steps[0] as ShoppingRequestSent).price, isNull);
    final offer = steps[1] as ShoppingPriceOffered;
    expect((offer.price, offer.previous), (37.4, null));
  });

  test('refus : son auteur et ses mots', () {
    ShoppingRequestStopped stopped(String author, String role) =>
        shoppingRequestSteps(
              _thread([
                messages.first,
                _m('9', reject, author, body: 'Trop lourd'),
              ], role: role),
            ).last
            as ShoppingRequestStopped;
    expect(stopped('moussa', 'SENDER').mine, isFalse);
    expect(stopped('moussa', 'TRAVELER').mine, isTrue);
    expect(stopped('awa', 'SENDER').mine, isTrue);
    expect(stopped('awa', 'TRAVELER').words, 'Trop lourd');
  });

  test('une deuxième proposition du client est un prix, pas une demande', () {
    final steps = shoppingRequestSteps(
      _thread([messages.first, _m('2', proposal, 'awa', gross: 35)]),
    );
    expect(steps.last, isA<ShoppingPriceOffered>());
  });

  test('heure du back sans fuseau : lue en UTC', () {
    final n = BidNegotiation.fromJson(const {
      'bidId': 'b',
      'announcementId': 'a',
      'status': 'NEGOTIATING',
      'parcelKind': 'SHOPPING',
      'messages': [
        {
          'id': '1',
          'kind': 'PROPOSAL',
          'authorId': 'awa',
          'createdAt': '2026-12-24T17:05:00.120',
        },
        {'id': '2', 'kind': 'ACCEPT', 'authorId': 'moussa'},
      ],
    });
    final steps = shoppingRequestSteps(n);
    expect(steps.first.at, DateTime.utc(2026, 12, 24, 17, 5, 0, 120));
    expect(steps.last.at, isNull);
  });

  test('prix en cours : brut du client, net du voyageur, nul s il manque', () {
    expect(shoppingRequestPrice(_thread(const [])), 40);
    expect(shoppingRequestPrice(_thread(const [], gross: 0)), isNull);
    expect(shoppingRequestPrice(_thread(const [], role: 'TRAVELER')), isNull);
    expect(
      shoppingRequestPrice(_thread(const [], role: 'TRAVELER', net: 37.4)),
      37.4,
    );
  });
}
