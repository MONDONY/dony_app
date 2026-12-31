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
    const pending = StripeAccountReady(ConnectAccountStatus(status: 'PENDING'));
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

  group('tripMobileMoneyOnly', () {
    bool only({
      bool cash = false,
      bool card = false,
      TripCardStatus cardStatus = TripCardStatus.currencyUnavailable,
      bool mobileMoney = true,
      bool usable = true,
    }) => tripMobileMoneyOnly(
      cash: cash,
      card: card,
      cardStatus: cardStatus,
      mobileMoney: mobileMoney,
      mobileMoneyUsable: usable,
    );

    test('vrai quand seul le mobile money partirait avec le trajet', () {
      expect(only(), isTrue);
      // Carte cochée mais impossible dans cette devise : elle ne part pas.
      expect(only(card: true), isTrue);
    });

    test('faux avec les espèces, une carte active ou en vérification', () {
      expect(only(cash: true), isFalse);
      expect(only(card: true, cardStatus: TripCardStatus.active), isFalse);
      expect(only(card: true, cardStatus: TripCardStatus.checking), isFalse);
    });

    test('faux sans mobile money, ou quand il n\'est pas utilisable', () {
      expect(only(mobileMoney: false), isFalse);
      expect(only(usable: false), isFalse);
    });
  });
}
