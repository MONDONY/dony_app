import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'trip_wizard_publish_test.dart' show completeData;

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockAnalytics analytics;

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  TripWizardCubit cubitWith(TripWizardData data, TripWizardStep step) {
    final c = TripWizardCubit(
      analytics,
      isCompany: false,
      isGpPro: false,
      now: () => DateTime(2026, 12, 11, 10),
    )..restore(data, step);
    addTearDown(c.close);
    return c;
  }

  group('ensureStepsComplete', () {
    test('complete data passes', () {
      final c = cubitWith(completeData(), TripWizardStep.summary);
      expect(
        c.ensureStepsComplete(cardUsable: false, mobileMoneyUsable: false),
        isTrue,
      );
      expect(c.state.step, TripWizardStep.summary);
    });

    test('goes back to the first incomplete screen, highlighted', () {
      final c = cubitWith(
        completeData().copyWith(pickup: null, availableKg: 0),
        TripWizardStep.summary,
      );
      expect(
        c.ensureStepsComplete(cardUsable: false, mobileMoneyUsable: false),
        isFalse,
      );
      expect(c.state.step, TripWizardStep.pickup);
      expect(c.state.highlighted, {TripWizardField.pickupAddress});
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripStepBlockedMissingFields,
          properties: any(named: 'properties'),
        ),
      ).called(1);
    });
  });

  group('ensurePaymentMethod', () {
    test('a usable method passes', () {
      final c = cubitWith(completeData(), TripWizardStep.summary);
      expect(
        c.ensurePaymentMethod(
          'publish',
          cardUsable: false,
          mobileMoneyUsable: false,
        ),
        isTrue,
      );
    });

    test('all off: summary in orange and blocked payment logged', () {
      final c = cubitWith(
        completeData().copyWith(cash: false, card: true),
        TripWizardStep.capacity,
      );
      expect(
        c.ensurePaymentMethod(
          'draft',
          cardUsable: false,
          mobileMoneyUsable: false,
        ),
        isFalse,
      );
      expect(c.state.step, TripWizardStep.summary);
      expect(c.state.highlighted, {TripWizardField.paymentMethod});
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripPublishBlockedPayment,
          properties: {'action': 'draft', 'flow': 'wizard'},
        ),
      ).called(1);
      // Rallumer les espèces retire le surlignage.
      c.update((d) => d.copyWith(cash: true));
      expect(c.state.highlighted, isEmpty);
    });
  });

  test('showServerError goes to the screen with the fields', () {
    final c = cubitWith(completeData(), TripWizardStep.summary);
    final before = c.state.attempt;
    c.showServerError(TripWizardStep.pickup, {TripWizardField.pickupAddress});
    expect(c.state.step, TripWizardStep.pickup);
    expect(c.state.highlighted, {TripWizardField.pickupAddress});
    expect(c.state.attempt, before + 1);
    // Même écran : seulement le surlignage.
    c.showServerError(TripWizardStep.pickup, {TripWizardField.pickupAddress});
    expect(c.state.step, TripWizardStep.pickup);
    expect(c.state.attempt, before + 2);
  });

  group('setCurrency', () {
    test('marks the currency chosen and re-suggests an untouched price', () {
      final c = cubitWith(
        completeData().copyWith(mobileMoney: true),
        TripWizardStep.summary,
      );
      c.setCurrency(SupportedCurrency.xof);
      expect(c.state.data.currency, 'XOF');
      expect(c.state.data.currencyChosen, isTrue);
      expect(c.state.data.priceTouched, isFalse);
      expect(c.state.data.pricePerKg, greaterThan(100));
      expect(c.state.data.mobileMoney, isTrue);
      c.setCurrency(SupportedCurrency.eur);
      expect(c.state.data.mobileMoney, isFalse);
    });

    test('keeps a touched price still within bounds', () {
      final c = cubitWith(
        completeData().copyWith(pricePerKg: 9.0, priceTouched: true),
        TripWizardStep.summary,
      );
      c.setCurrency(SupportedCurrency.usd);
      expect(c.state.data.pricePerKg, 9);
      expect(c.state.data.priceTouched, isTrue);
    });

    test('same currency only marks it chosen', () {
      final c = cubitWith(completeData(), TripWizardStep.summary);
      c.setCurrency(SupportedCurrency.eur);
      expect(c.state.data.currencyChosen, isTrue);
      expect(c.state.data.pricePerKg, 8);
    });
  });
}
