import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/domain/shopping_cash.dart';
import 'package:flutter_test/flutter_test.dart';

BidModel _bid({
  String parcelKind = 'SHOPPING',
  BidPaymentMethod method = BidPaymentMethod.cash,
  String status = 'ACCEPTED',
  double? gross = 44.8,
  String currency = 'EUR',
}) => BidModel(
  id: 'bid-1',
  announcementId: 'ann-1',
  senderId: 'sender-1',
  weightKg: 2,
  status: status,
  parcelKind: parcelKind,
  paymentMethod: method,
  pricePerKg: 20,
  totalAmountEur: 40,
  totalSenderAmountEur: gross,
  currency: currency,
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

void main() {
  test('cash on delivery is shopping + cash only', () {
    expect(shoppingCashOnDelivery(_bid()), isTrue);
    expect(shoppingCashOnDelivery(_bid(parcelKind: 'STANDARD')), isFalse);
    for (final method in BidPaymentMethod.values) {
      expect(
        shoppingCashOnDelivery(_bid(method: method)),
        method == BidPaymentMethod.cash,
        reason: method.name,
      );
    }
  });

  test('agreement pending is shopping + cash + PENDING only', () {
    expect(shoppingCashAgreementPending(_bid(status: 'PENDING')), isTrue);
    for (final status in [
      'NEGOTIATING',
      'AWAITING_PAYMENT',
      'PAYMENT_ESCROWED',
      'ACCEPTED',
      'HANDED_OVER',
      'ARRIVED',
      'COMPLETED',
      'CANCELLED',
    ]) {
      expect(
        shoppingCashAgreementPending(_bid(status: status)),
        isFalse,
        reason: status,
      );
    }
    expect(
      shoppingCashAgreementPending(
        _bid(status: 'PENDING', parcelKind: 'STANDARD'),
      ),
      isFalse,
    );
    expect(
      shoppingCashAgreementPending(
        _bid(status: 'PENDING', method: BidPaymentMethod.stripe),
      ),
      isFalse,
    );
  });

  test('cash to collect is the gross in the trip currency, null for ordinary '
      'cash', () {
    expect(shoppingCashToCollectLabel(_bid()), formatPriceIn(44.8, 'EUR'));
    expect(
      shoppingCashToCollectLabel(_bid(gross: 21000, currency: 'XOF')),
      formatPriceIn(21000, 'XOF'),
    );
    expect(shoppingCashToCollectLabel(_bid(parcelKind: 'STANDARD')), isNull);
    expect(
      shoppingCashToCollectLabel(_bid(method: BidPaymentMethod.stripe)),
      isNull,
    );
    // Jamais le net ni un montant recalculé à la place du prix accordé.
    expect(shoppingCashToCollectLabel(_bid(gross: null)), isNull);
  });
}
