import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/shopping/domain/shopping_proposal_refusal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shoppingProposalRefusalOf', () {
    test('too-early and fixed share the outdated delivery treatment', () {
      for (final code in [
        'shopping-delivery-too-early',
        'shopping-delivery-fixed',
      ]) {
        expect(
          shoppingProposalRefusalOf(ValidationException('x', code: code)),
          ShoppingProposalRefusal.deliveryOutdated,
        );
      }
    });

    test('409 agreement pending, 422 cash, 429 rate limited', () {
      expect(
        shoppingProposalRefusalOf(
          const ConflictException('x', code: 'shopping-agreement-pending'),
        ),
        ShoppingProposalRefusal.agreementPending,
      );
      expect(
        shoppingProposalRefusalOf(
          const ValidationException('x', code: 'shopping-cash-not-allowed'),
        ),
        ShoppingProposalRefusal.cashNotAllowed,
      );
      expect(
        shoppingProposalRefusalOf(
          const RateLimitException('x', 'negotiation-rate-limited'),
        ),
        ShoppingProposalRefusal.rateLimited,
      );
    });

    test('an error carried by a DioException is unwrapped', () {
      final dio = DioException(
        requestOptions: RequestOptions(path: '/x'),
        error: const ConflictException('x', code: 'shopping-agreement-pending'),
      );
      expect(
        shoppingProposalRefusalOf(dio),
        ShoppingProposalRefusal.agreementPending,
      );
    });

    test('other errors are null', () {
      expect(
        shoppingProposalRefusalOf(const RateLimitException('x', 'other')),
        isNull,
      );
      expect(
        shoppingProposalRefusalOf(
          const ValidationException('x', code: 'shopping-delivery-too-late'),
        ),
        isNull,
      );
      expect(shoppingProposalRefusalOf(const OfflineException()), isNull);
    });
  });

  group('isFeatureDisabledError', () {
    test('code or type slug feature-disabled', () {
      expect(
        isFeatureDisabledError(
          const NotFoundException(apiCode: 'feature-disabled'),
        ),
        isTrue,
      );
      expect(
        isFeatureDisabledError(
          const NotFoundException(
            extensions: {'type': 'https://yadony.app/errors/feature-disabled'},
          ),
        ),
        isTrue,
      );
    });

    test('a bare 404 (old back) or another error is not', () {
      expect(isFeatureDisabledError(const NotFoundException()), isFalse);
      expect(
        isFeatureDisabledError(
          const ValidationException('x', code: 'feature-disabled'),
        ),
        isFalse,
      );
    });
  });

  test('cash-not-accepted is read, any other error is not', () {
    expect(
      isShoppingCashNotAcceptedError(
        const ValidationException('x', code: kCashNotAcceptedCode),
      ),
      isTrue,
    );
    expect(
      isShoppingCashNotAcceptedError(
        const ValidationException('x', code: kShoppingCashNotAllowedCode),
      ),
      isFalse,
    );
    expect(isShoppingCashNotAcceptedError(null), isFalse);
  });
}
