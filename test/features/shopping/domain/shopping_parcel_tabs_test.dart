// Quand le colis d'un achat en ligne s'affiche en deux onglets, et lequel
// s'ouvre d'abord.
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_tabs.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

const _tabbed = [
  'ACCEPTED',
  'HANDED_OVER',
  'IN_TRANSIT',
  'ARRIVED',
  'COMPLETED',
  'DELIVERED',
];

const _plain = [
  'PENDING',
  'NEGOTIATING',
  'AWAITING_PAYMENT',
  'PAYMENT_ESCROWED',
  'REJECTED',
  'CANCELLED',
  'EXPIRED',
  'NO_SHOW',
  'PARCEL_REFUSED',
  'NEGOTIATION_CLOSED',
  '',
];

void main() {
  for (final status in _tabbed) {
    test('achat en ligne $status : deux onglets', () {
      expect(shoppingParcelHasTabs(shoppingTestBid(status: status)), isTrue);
    });
  }

  for (final status in _plain) {
    test('achat en ligne « $status » : fiche d aujourd hui', () {
      expect(shoppingParcelHasTabs(shoppingTestBid(status: status)), isFalse);
    });
  }

  test('colis ordinaire : jamais d onglets', () {
    for (final status in [..._tabbed, ..._plain]) {
      expect(
        shoppingParcelHasTabs(
          shoppingTestBid(
            status: status,
            parcelKind: 'STANDARD',
            withShopping: false,
          ),
        ),
        isFalse,
        reason: status,
      );
    }
  });

  test('colis pas encore lu : pas d onglets', () {
    expect(shoppingParcelHasTabs(BidModel.skeleton('bid-1')), isFalse);
  });

  test('?tab=discussion ouvre la discussion, le reste ouvre le colis', () {
    expect(shoppingParcelTabOf('discussion'), ShoppingParcelTab.discussion);
    for (final value in [null, '', 'parcel', 'colis', 'DISCUSSION ', 'x']) {
      expect(
        shoppingParcelTabOf(value),
        ShoppingParcelTab.parcel,
        reason: '$value',
      );
    }
  });
}
