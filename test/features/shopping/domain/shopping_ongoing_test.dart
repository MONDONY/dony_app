import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_ongoing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

/// Colis de la liste `GET /bids/me` : jamais d'adresse.
BidModel _bid(
  String id, {
  String status = 'ACCEPTED',
  String parcelKind = 'SHOPPING',
  ShoppingState state = ShoppingState.consented,
  bool ordered = false,
  bool withShopping = true,
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  DateTime? departure,
}) => shoppingTestBid(
  id: id,
  status: status,
  parcelKind: parcelKind,
  paymentMethod: paymentMethod,
  departureDate: departure,
  withShopping: withShopping,
  shopping: shoppingTestView(
    state: state,
    receptionAddress: null,
    orders: ordered ? [shoppingTestOrder()] : const [],
  ),
);

List<String> _ids(List<BidModel> bids) => [for (final b in bids) b.id];

void main() {
  test('splits accepted, to pay and under discussion, ignores ordinary and '
      'deferred parcels', () {
    final split = splitShoppingOngoing([
      _bid('order'),
      _bid('pay', status: 'AWAITING_PAYMENT'),
      _bid('talk', status: 'NEGOTIATING', state: ShoppingState.awaitingConsent),
      _bid('wait', status: 'PENDING'),
      for (final status in [
        'ACCEPTED',
        'AWAITING_PAYMENT',
        'NEGOTIATING',
        'PENDING',
      ]) ...[
        _bid('ordinary-$status', status: status, parcelKind: 'STANDARD'),
        _bid('deferred-$status', status: status, state: ShoppingState.deferred),
        _bid(
          'received-deferred-$status',
          status: status,
          state: ShoppingState.receivedDeferred,
        ),
      ],
    ]);

    expect(_ids(split.toOrder), ['order']);
    expect(_ids(split.toPay), ['pay']);
    expect(_ids(split.inDiscussion), ['talk', 'wait']);
  });

  test('a parcel already ordered, received or with a problem is nowhere', () {
    final split = splitShoppingOngoing([
      _bid('ordered', ordered: true),
      _bid('received', state: ShoppingState.received),
      _bid('problem', state: ShoppingState.problem),
      _bid('handed', status: 'HANDED_OVER'),
      _bid('transit', status: 'IN_TRANSIT'),
      _bid('cancelled', status: 'CANCELLED'),
      _bid('refused', status: 'REJECTED'),
    ]);

    expect(split.toOrder, isEmpty);
    expect(split.toPay, isEmpty);
    expect(split.inDiscussion, isEmpty);
  });

  test('agreed cash parcel is listed under discussion, never to order', () {
    final split = splitShoppingOngoing([
      _bid('cash', status: 'PENDING', paymentMethod: BidPaymentMethod.cash),
    ]);

    expect(split.toOrder, isEmpty);
    expect(split.toPay, isEmpty);
    expect(_ids(split.inDiscussion), ['cash']);
  });

  test('each list is sorted by departure, the next flight first; no date '
      'last, same day keeps the server order', () {
    for (final status in ['ACCEPTED', 'AWAITING_PAYMENT', 'NEGOTIATING']) {
      final undated = BidModel(
        id: 'undated',
        announcementId: 'ann-1',
        senderId: 'sender-1',
        weightKg: 1,
        status: status,
        parcelKind: 'SHOPPING',
        shopping: shoppingTestView(receptionAddress: null),
        createdAt: DateTime(2026, 12),
        updatedAt: DateTime(2026, 12),
      );
      final split = splitShoppingOngoing([
        undated,
        _bid('late', status: status, departure: DateTime(2027, 2, 3)),
        _bid('same-1', status: status, departure: DateTime(2027, 1, 12)),
        _bid('same-2', status: status, departure: DateTime(2027, 1, 12)),
        _bid('soon', status: status, departure: DateTime(2026, 12, 30)),
      ]);
      final ids = _ids([
        ...split.toOrder,
        ...split.toPay,
        ...split.inDiscussion,
      ]);
      expect(ids, [
        'soon',
        'same-1',
        'same-2',
        'late',
        'undated',
      ], reason: status);
    }
  });

  test('a parcel served twice (page shift) is listed once, and a reply '
      'without its shopping block is ignored', () {
    final split = splitShoppingOngoing([
      _bid('a'),
      _bid('a'),
      _bid('b', status: 'AWAITING_PAYMENT', withShopping: false),
    ]);

    expect(_ids(split.toOrder), ['a']);
    expect(split.toPay, isEmpty);
  });
}
