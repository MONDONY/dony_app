import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/features/matching/bloc/trip_payment_rules.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tripCardStatusFor', () {
    const complete = StripeAccountReady(
      ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
    );
    const pending = StripeAccountReady(
      ConnectAccountStatus(status: 'PENDING'),
    );
    const noCountry = StripeAccountReady(
      ConnectAccountStatus(status: 'PENDING', connectAvailableInCountry: false),
    );

    test('currency first: XOF is never usable by card', () {
      expect(
        tripCardStatusFor(complete, SupportedCurrency.xof),
        TripCardStatus.currencyUnavailable,
      );
    });

    test('complete account in EUR is active', () {
      expect(
        tripCardStatusFor(complete, SupportedCurrency.eur),
        TripCardStatus.active,
      );
    });

    test('loading is checking', () {
      expect(
        tripCardStatusFor(const StripeAccountLoading(), SupportedCurrency.eur),
        TripCardStatus.checking,
      );
    });

    test('country not covered', () {
      expect(
        tripCardStatusFor(noCountry, SupportedCurrency.eur),
        TripCardStatus.countryUnavailable,
      );
    });

    test('onboarding not done', () {
      expect(
        tripCardStatusFor(pending, SupportedCurrency.eur),
        TripCardStatus.notConfigured,
      );
    });
  });

  group('tripMobileMoneyUsable', () {
    test('needs CFA, an account and a covered currency', () {
      expect(
        tripMobileMoneyUsable(
          SupportedCurrency.xof,
          accountActive: true,
          accountCurrencies: const {'XOF'},
        ),
        isTrue,
      );
      expect(
        tripMobileMoneyUsable(
          SupportedCurrency.xof,
          accountActive: true,
          accountCurrencies: const {},
        ),
        isTrue,
      );
      expect(
        tripMobileMoneyUsable(
          SupportedCurrency.xof,
          accountActive: true,
          accountCurrencies: const {'XAF'},
        ),
        isFalse,
      );
      expect(
        tripMobileMoneyUsable(
          SupportedCurrency.xof,
          accountActive: false,
          accountCurrencies: const {'XOF'},
        ),
        isFalse,
      );
      expect(
        tripMobileMoneyUsable(
          SupportedCurrency.eur,
          accountActive: true,
          accountCurrencies: const {},
        ),
        isFalse,
      );
    });
  });
}
