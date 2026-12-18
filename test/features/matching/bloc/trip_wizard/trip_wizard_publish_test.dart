import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/bloc/trip_content_rules.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _pickup = AddressData(label: 'Gare de Lyon', lat: 48.84, lng: 2.37);
const _delivery = AddressData(label: 'Almadies', lat: 14.74, lng: -17.51);

TripWizardData completeData() => TripWizardData(
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  departureDate: DateTime(2026, 12, 19),
  departureTime: const TimeOfDay(hour: 10, minute: 5),
  pickup: _pickup,
  delivery: _delivery,
  pricePerKg: 8,
  currency: 'EUR',
);

void main() {
  final now = DateTime(2026, 12, 11, 10);

  group('buildWizardCreateRequest', () {
    test('sends PLANE, KG_EXACT and the default deadline', () {
      final e = buildWizardCreateRequest(
        completeData(),
        idempotencyKey: 'k1',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: false,
        mobileMoneyUsable: false,
        now: now,
      );
      expect(e.transportMode, TransportMode.plane);
      expect(e.capacityUnit, 'KG_EXACT');
      expect(e.availableKg, 23);
      expect(e.pricingMode, 'KG');
      expect(e.handoverDeadline, DateTime(2026, 12, 18, 20));
      expect(e.departureTime, '10:05');
      expect(e.arrivalTime, isNull);
      expect(e.arrivalDate, isNull);
      expect(e.currency, 'EUR');
      expect(e.pricePerKg, 8);
      expect(e.acceptedPaymentMethods, ['CASH']);
      expect(e.saveAsDraft, isFalse);
      expect(e.idempotencyKey, 'k1');
      expect(e.analyticsFlow, 'wizard');
      expect(e.description, isNull);
      expect(e.negotiable, isTrue);
    });

    test('recomputes a stale default deadline at publication', () {
      // Défaut posé la veille (18 à 20:00), publication le 18 à 21:00 : la
      // date limite envoyée n'est jamais passée.
      final late = DateTime(2026, 12, 18, 21);
      final e = buildWizardCreateRequest(
        completeData().copyWith(handoverDeadline: DateTime(2026, 12, 18, 20)),
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: false,
        mobileMoneyUsable: false,
        now: late,
      );
      expect(e.handoverDeadline.isBefore(late), isFalse);
    });

    test('keeps an edited deadline at publication, even past', () {
      final e = buildWizardCreateRequest(
        completeData().copyWith(
          handoverDeadline: DateTime(2026, 12, 18, 20),
          handoverEdited: true,
        ),
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: false,
        mobileMoneyUsable: false,
        now: DateTime(2026, 12, 18, 21),
      );
      expect(e.handoverDeadline, DateTime(2026, 12, 18, 20));
    });

    test('keeps a deadline chosen by hand, arrival day and description', () {
      final e = buildWizardCreateRequest(
        completeData().copyWith(
          handoverDeadline: DateTime(2026, 12, 17, 9),
          handoverEdited: true,
          arrivalTime: const TimeOfDay(hour: 6, minute: 0),
          arrivalDayOffset: 1,
          description: '  au métro  ',
          carrierId: 'u2',
        ),
        idempotencyKey: 'k',
        saveAsDraft: true,
        hasGrid: false,
        cardUsable: false,
        mobileMoneyUsable: false,
        now: now,
      );
      expect(e.handoverDeadline, DateTime(2026, 12, 17, 9));
      expect(e.arrivalTime, '06:00');
      expect(e.arrivalDate, '2026-12-20');
      expect(e.description, 'au métro');
      expect(e.saveAsDraft, isTrue);
      expect(e.carrierId, 'u2');
    });

    test('MIXED only with item prices on AND a grid', () {
      String mode({required bool on, required bool grid}) =>
          buildWizardCreateRequest(
            completeData().copyWith(itemPricesOn: on),
            idempotencyKey: 'k',
            saveAsDraft: false,
            hasGrid: grid,
            cardUsable: false,
            mobileMoneyUsable: false,
            now: now,
          ).pricingMode;
      expect(mode(on: true, grid: true), 'MIXED');
      expect(mode(on: true, grid: false), 'KG');
      expect(mode(on: false, grid: true), 'KG');
    });

    test('payment methods follow the usable rails', () {
      List<String> methods({
        bool card = true,
        bool mm = true,
        required bool cardUsable,
        required bool mmUsable,
      }) => buildWizardCreateRequest(
        completeData().copyWith(card: card, mobileMoney: mm),
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: cardUsable,
        mobileMoneyUsable: mmUsable,
        now: now,
      ).acceptedPaymentMethods;
      expect(methods(cardUsable: true, mmUsable: true), [
        'STRIPE',
        'CASH',
        'MOBILE_MONEY',
      ]);
      expect(methods(cardUsable: false, mmUsable: false), ['CASH']);
      expect(methods(card: false, cardUsable: true, mmUsable: false), ['CASH']);
    });

    test('missing price falls back to the suggested one, then 0', () {
      final d = completeData().copyWith(pricePerKg: null);
      double priceWith(double? fallback) => buildWizardCreateRequest(
        d,
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: false,
        mobileMoneyUsable: false,
        now: now,
        fallbackPricePerKg: fallback,
      ).pricePerKg;
      expect(priceWith(9), 9);
      expect(priceWith(null), 0);
    });

    test('contents: other replaced by its precision, refused kept', () {
      final e = buildWizardCreateRequest(
        completeData().copyWith(
          accepted: const ['Vêtements', kOtherContentLabel],
          otherPrecision: 'pièces, auto',
          refused: const ['Alimentaire', kOtherContentLabel],
        ),
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: false,
        mobileMoneyUsable: false,
        now: now,
      );
      expect(e.acceptedContentTypes, ['Vêtements', 'pièces auto']);
      expect(e.refusedTypes, ['Alimentaire']);
    });

    test('currency falls back to the departure country', () {
      expect(
        wizardCurrency(completeData().copyWith(currency: null)),
        SupportedCurrency.eur,
      );
      expect(
        wizardCurrency(
          completeData().copyWith(currency: null, departureCountryCode: 'SN'),
        ),
        SupportedCurrency.xof,
      );
    });
  });

  test('wizardPricingMode', () {
    expect(
      wizardPricingMode(itemPricesOn: true, hasGrid: true),
      PricingMode.mixed,
    );
    expect(
      wizardPricingMode(itemPricesOn: true, hasGrid: false),
      PricingMode.kg,
    );
    // Grille illisible : on ne retire pas en silence les prix par article.
    expect(
      wizardPricingMode(itemPricesOn: true, hasGrid: false, gridLoaded: false),
      PricingMode.mixed,
    );
    expect(
      wizardPricingMode(itemPricesOn: false, hasGrid: false, gridLoaded: false),
      PricingMode.kg,
    );
  });

  test('buildWizardCreateRequest sends MIXED when the grid is unreadable', () {
    final e = buildWizardCreateRequest(
      completeData().copyWith(itemPricesOn: true),
      idempotencyKey: 'k',
      saveAsDraft: false,
      hasGrid: false,
      gridLoaded: false,
      cardUsable: false,
      mobileMoneyUsable: false,
      now: now,
    );
    expect(e.pricingMode, 'MIXED');
  });

  group('stepForServerError', () {
    test('store locked goes to the address screen of its side', () {
      const dep = ConflictException('x', code: 'departure-store-locked');
      const arr = ConflictException('x', code: 'arrival-store-locked');
      expect(stepForServerError(dep), TripWizardStep.pickup);
      expect(stepForServerError(arr), TripWizardStep.delivery);
      expect(wizardServerErrorTarget(dep)!.fields, {
        TripWizardField.pickupAddress,
      });
      expect(wizardServerErrorTarget(arr)!.fields, {
        TripWizardField.deliveryAddress,
      });
    });

    test('price out of bounds goes to the price screen', () {
      expect(
        stepForServerError(
          const ValidationException('x', code: 'price-out-of-bounds'),
        ),
        TripWizardStep.price,
      );
      expect(
        stepForServerError(
          const ValidationException('x', code: 'invalid-price'),
        ),
        TripWizardStep.price,
      );
    });

    test('weekly limit goes to route', () {
      expect(
        stepForServerError(
          const ConflictException('x', code: 'weekly-limit-reached'),
        ),
        TripWizardStep.route,
      );
    });

    test('dates go to when', () {
      expect(
        wizardServerErrorTarget(
          const ValidationException('x', code: 'departure-date-passed'),
        )!.fields,
        {TripWizardField.departureDate},
      );
      expect(
        wizardServerErrorTarget(
          const ValidationException('x', code: 'handover-deadline-passed'),
        )!.fields,
        {TripWizardField.handoverDeadline},
      );
    });

    test('422 field goes to the screen of the field', () {
      TripWizardStep? forField(String f) => stepForServerError(
        ValidationException(
          'x',
          errors: {
            f: const ['bad'],
          },
        ),
      );
      expect(forField('departureCity'), TripWizardStep.route);
      expect(forField('arrivalCity'), TripWizardStep.route);
      expect(forField('carrierId'), TripWizardStep.route);
      expect(forField('departureDate'), TripWizardStep.when);
      expect(forField('departureTime'), TripWizardStep.when);
      expect(forField('handoverDeadline'), TripWizardStep.when);
      expect(forField('arrivalTime'), TripWizardStep.when);
      expect(forField('pickupAddress.label'), TripWizardStep.pickup);
      expect(forField('departureStoreId'), TripWizardStep.pickup);
      expect(forField('deliveryAddress'), TripWizardStep.delivery);
      expect(forField('arrivalStoreId'), TripWizardStep.delivery);
      // « Comment vous remettre le colis ? » est sur l'écran de l'arrivée.
      expect(forField('description'), TripWizardStep.delivery);
      expect(forField('availableKg'), TripWizardStep.kilos);
      expect(forField('capacityUnit'), TripWizardStep.kilos);
      expect(forField('pricePerKg'), TripWizardStep.price);
      expect(forField('negotiable'), TripWizardStep.price);
      expect(forField('pricingMode'), TripWizardStep.itemPrices);
      expect(forField('acceptedContentTypes[0]'), TripWizardStep.content);
      expect(forField('acceptedPaymentMethods'), TripWizardStep.summary);
      expect(forField('currency'), TripWizardStep.summary);
      expect(forField('somethingElse'), isNull);
    });

    test('unknown error stays where it is', () {
      expect(stepForServerError(const ServerException('x')), isNull);
      expect(
        stepForServerError(const ValidationException('x', errors: {})),
        isNull,
      );
    });
  });
}
