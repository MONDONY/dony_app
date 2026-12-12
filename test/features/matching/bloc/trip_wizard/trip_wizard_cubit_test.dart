import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_state.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

const _address = AddressData(
  label: '12 rue de la Paix, Paris',
  lat: 48.86,
  lng: 2.33,
  city: 'Paris',
  country: 'FR',
);

TripWizardData _route() => const TripWizardData(
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
);

void main() {
  late _MockAnalytics analytics;
  final fixedNow = DateTime(2026, 12, 11, 10);

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  TripWizardCubit build({
    bool isCompany = false,
    bool isGpPro = false,
    TripWizardData initial = const TripWizardData(),
  }) => TripWizardCubit(
    analytics,
    isCompany: isCompany,
    isGpPro: isGpPro,
    initialData: initial,
    now: () => fixedNow,
  );

  bool next(TripWizardCubit c, {bool card = false, bool mobileMoney = false}) =>
      c.next(cardUsable: card, mobileMoneyUsable: mobileMoney);

  group('next', () {
    test('next on route without arrival city highlights it and stays', () {
      final c = build(initial: const TripWizardData(departureCity: 'Paris'));

      expect(next(c), isFalse);

      expect(c.state.step, TripWizardStep.route);
      expect(c.state.highlighted, {TripWizardField.arrivalCity});
      expect(c.state.attempt, 1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripStepBlockedMissingFields,
          properties: {
            'step': 1,
            'count': 1,
            'fields': ['arrivalCity'],
            'flow': 'wizard',
          },
        ),
      ).called(1);
      c.close();
    });

    test('next on a complete screen advances and clears highlights', () {
      final c = build();
      expect(next(c), isFalse);
      expect(c.state.highlighted, {
        TripWizardField.departureCity,
        TripWizardField.arrivalCity,
      });
      c.update((_) => _route());
      expect(c.state.highlighted, isEmpty);

      expect(next(c), isTrue);

      expect(c.state.step, TripWizardStep.when);
      expect(c.state.highlighted, isEmpty);
      c.close();
    });

    test('highlight leaves only fields still missing while typing', () {
      final c = build();
      next(c);
      c.update((d) => d.copyWith(departureCity: 'Paris'));
      expect(c.state.highlighted, {TripWizardField.arrivalCity});
      c.close();
    });

    test('next reports each missing field of the screen in order', () {
      final c = build(initial: _route());
      next(c); // route -> when
      expect(next(c), isFalse);
      expect(c.state.highlighted, {
        TripWizardField.departureDate,
        TripWizardField.departureTime,
      });
      c.update(
        (d) => d.copyWith(
          departureDate: DateTime(2026, 12, 19),
          departureTime: const TimeOfDay(hour: 14, minute: 30),
        ),
      );
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.pickup);
      expect(next(c), isFalse);
      expect(c.state.highlighted, {TripWizardField.pickupAddress});
      c.update((d) => d.copyWith(pickup: _address));
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.delivery);
      expect(next(c), isFalse);
      expect(c.state.highlighted, {TripWizardField.deliveryAddress});
      c.update((d) => d.copyWith(delivery: _address));
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.kilos);
      c.update((d) => d.copyWith(availableKg: 0));
      expect(next(c), isFalse);
      expect(c.state.highlighted, {TripWizardField.availableKg});
      c.update((d) => d.copyWith(availableKg: 5));
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.price);
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.itemPrices);
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.content);
      c.close();
    });

    test('price and item prices never block, even without a price yet', () {
      final c = build(initial: _route());
      for (final step in [TripWizardStep.price, TripWizardStep.itemPrices]) {
        c.goTo(step);
        expect(c.state.data.pricePerKg, isNull);
        expect(next(c), isTrue, reason: step.name);
        expect(c.state.highlighted, isEmpty, reason: step.name);
      }
      c.close();
    });

    test('next on content always passes', () {
      final c = build();
      c.goTo(TripWizardStep.content);

      expect(next(c), isTrue);

      expect(c.state.step, TripWizardStep.summary);
      c.close();
    });

    test('summary requires one payment method', () {
      final c = build(initial: const TripWizardData(cash: false, card: false));
      c.goTo(TripWizardStep.summary);

      expect(next(c), isFalse);
      expect(c.state.highlighted, {TripWizardField.paymentMethod});
      expect(c.state.step, TripWizardStep.summary);

      c.update((d) => d.copyWith(cash: true));
      expect(c.state.highlighted, isEmpty);
      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.summary);
      c.close();
    });

    test('summary ignores card when not usable and mobile money likewise', () {
      final c = build(
        initial: const TripWizardData(cash: false, mobileMoney: true),
      );
      c.goTo(TripWizardStep.summary);

      expect(next(c), isFalse);
      expect(next(c, card: true), isTrue);
      expect(next(c, mobileMoney: true), isTrue);
      c.close();
    });
  });

  group('deadline', () {
    test('changing departure date moves default deadline', () {
      final c = build();

      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 19)));
      expect(c.state.data.handoverDeadline, DateTime(2026, 12, 18, 20));

      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 24)));
      expect(c.state.data.handoverDeadline, DateTime(2026, 12, 23, 20));
      c.close();
    });

    test('edited deadline is not moved', () {
      final c = build();
      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 19)));
      c.update(
        (d) => d.copyWith(
          handoverDeadline: DateTime(2026, 12, 17, 9),
          handoverEdited: true,
        ),
      );

      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 24)));

      expect(c.state.data.handoverDeadline, DateTime(2026, 12, 17, 9));
      c.close();
    });

    test('departure today falls back and never before now', () {
      final c = build();
      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 11)));
      expect(c.state.data.handoverDeadline!.isBefore(fixedNow), isFalse);
      c.close();
    });

    test('clearing the departure date clears the default deadline', () {
      final c = build();
      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 19)));
      c.update((d) => d.copyWith(departureDate: null));
      expect(c.state.data.handoverDeadline, isNull);
      c.close();
    });

    test('update with the same data emits nothing', () {
      final c = build();
      final states = <TripWizardState>[];
      final sub = c.stream.listen(states.add);
      c.update((d) => d);
      expect(states, isEmpty);
      sub.cancel();
      c.close();
    });
  });

  group('navigation', () {
    test('previous keeps data', () {
      final c = build(initial: _route());
      next(c);
      c.update((d) => d.copyWith(departureDate: DateTime(2026, 12, 19)));

      c.previous();

      expect(c.state.step, TripWizardStep.route);
      expect(c.state.data.departureDate, DateTime(2026, 12, 19));
      expect(c.state.data.departureCity, 'Paris');
      c.close();
    });

    test('previous on the first screen does nothing', () {
      final c = build();
      c.previous();
      expect(c.state.step, TripWizardStep.route);
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
      c.close();
    });

    test('goTo clears highlights, same screen logs nothing', () {
      final c = build();
      next(c);
      expect(c.state.highlighted, isNotEmpty);
      clearInteractions(analytics);

      c.goTo(TripWizardStep.route);

      expect(c.state.highlighted, isEmpty);
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
      c.goTo(TripWizardStep.route); // déjà propre : sans effet
      c.close();
    });

    test('skipContent logs the skip and lands on the summary', () {
      final c = build();
      c.goTo(TripWizardStep.content);

      c.skipContent();

      expect(c.state.step, TripWizardStep.summary);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepSkipped,
          properties: {'step': 8, 'flow': 'wizard'},
        ),
      ).called(1);
      c.close();
    });

    test('skipContent outside the content screen does nothing', () {
      final c = build();
      c.skipContent();
      expect(c.state.step, TripWizardStep.route);
      c.close();
    });

    test('declineItemPrices switches them off, logs and goes to content', () {
      final c = build(isGpPro: true);
      c.restore(
        _route().copyWith(itemPricesOn: true),
        TripWizardStep.itemPrices,
      );

      c.declineItemPrices();

      expect(c.state.step, TripWizardStep.content);
      expect(c.state.data.itemPricesOn, isFalse);
      expect(c.isDirty, isTrue);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': false, 'flow': 'wizard'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepSkipped,
          properties: {'step': 7, 'flow': 'wizard'},
        ),
      ).called(1);
      // Le choix est arrêté : la valeur d'office ne le réécrit plus.
      c.applyItemPricesDefault(hasGrid: true);
      expect(c.state.data.itemPricesOn, isFalse);
      c.close();
    });

    test('declineItemPrices outside its screen does nothing', () {
      final c = build();
      c.restore(_route().copyWith(itemPricesOn: true), TripWizardStep.price);
      c.declineItemPrices();
      expect(c.state.step, TripWizardStep.price);
      expect(c.state.data.itemPricesOn, isTrue);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepSkipped,
          properties: any(named: 'properties'),
        ),
      );
      c.close();
    });

    test('restore sets data and step and becomes the baseline', () {
      final c = build();
      c.restore(_route(), TripWizardStep.summary);

      expect(c.state.step, TripWizardStep.summary);
      expect(c.state.data.arrivalCity, 'Dakar');
      expect(c.isDirty, isFalse);
      c.update((d) => d.copyWith(description: 'x'));
      expect(c.isDirty, isTrue);
      c.close();
    });

    test('restore before opening logs nothing, opened logs that screen', () {
      final c = build();
      c.restore(_route(), TripWizardStep.summary);
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
      c.opened();
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepViewed,
          properties: {
            'step': 9,
            'company': false,
            'gp_pro': false,
            'flow': 'wizard',
          },
        ),
      ).called(1);
      c.restore(_route(), TripWizardStep.when);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepViewed,
          properties: {
            'step': 2,
            'company': false,
            'gp_pro': false,
            'flow': 'wizard',
          },
        ),
      ).called(1);
      c.close();
    });

    test('restore recomputes the default handover deadline', () {
      final c = build();
      final data = _route().copyWith(
        departureDate: DateTime(2026, 12, 19),
        departureTime: const TimeOfDay(hour: 10, minute: 0),
      );
      c.restore(data, TripWizardStep.summary);
      expect(c.state.data.handoverDeadline, isNotNull);
      expect(c.isDirty, isFalse);
      c.close();
    });

    test('restore recomputes a stale default deadline (resumed next day)', () {
      // Brouillon saisi le 17 à 10:00 : défaut = veille du départ, 20:00.
      // Repris le 18 à 21:00 : ce moment est passé, le défaut est refait.
      final now = DateTime(2026, 12, 18, 21);
      final c = TripWizardCubit(
        analytics,
        isCompany: false,
        isGpPro: false,
        now: () => now,
      );
      c.restore(
        _route().copyWith(
          departureDate: DateTime(2026, 12, 19),
          departureTime: const TimeOfDay(hour: 10, minute: 0),
          handoverDeadline: DateTime(2026, 12, 18, 20),
        ),
        TripWizardStep.summary,
      );
      expect(c.state.data.handoverDeadline!.isBefore(now), isFalse);
      expect(c.state.data.handoverDeadline, isNot(DateTime(2026, 12, 18, 20)));
      expect(c.isDirty, isFalse);
      c.close();
    });

    test('restore keeps a deadline chosen by hand and leaves none to edit', () {
      final c = build();
      final chosen = DateTime(2026, 12, 17, 18);
      c.restore(
        _route().copyWith(
          departureDate: DateTime(2026, 12, 19),
          handoverDeadline: chosen,
          handoverEdited: true,
        ),
        TripWizardStep.summary,
      );
      expect(c.state.data.handoverDeadline, chosen);
      c.restore(
        _route().copyWith(
          departureDate: DateTime(2026, 12, 19),
          handoverEdited: true,
        ),
        TripWizardStep.summary,
      );
      expect(c.state.data.handoverDeadline, isNull);
      c.close();
    });

    test('restore leaves item prices open to the default when unsettled', () {
      final c = build(isGpPro: true);
      c.restore(_route(), TripWizardStep.summary, itemPricesSettled: false);
      c.applyItemPricesDefault(hasGrid: true);
      expect(c.state.data.itemPricesOn, isTrue);
      expect(c.isDirty, isFalse);
      c.close();

      final settled = build(isGpPro: true);
      settled.restore(_route(), TripWizardStep.summary);
      settled.applyItemPricesDefault(hasGrid: true);
      expect(settled.state.data.itemPricesOn, isFalse);
      settled.close();
    });

    test('restore without baseline counts as a change', () {
      final c = build();
      c.restore(_route(), TripWizardStep.pickup, asBaseline: false);
      expect(c.state.step, TripWizardStep.pickup);
      expect(c.isDirty, isTrue);
      c.close();
    });

    test('adjust on an intact input keeps it clean', () {
      final c = build();
      c.restore(_route(), TripWizardStep.pickup);
      c.adjust((d) => d.copyWith(pickup: _address));
      expect(c.state.data.pickup, _address);
      expect(c.isDirty, isFalse);
      c.ensureCurrency();
      c.applySuggestedPrice(8);
      expect(c.isDirty, isFalse);
      c.update((d) => d.copyWith(description: 'x'));
      expect(c.isDirty, isTrue);
      // Déjà modifiée : un réglage d'office ne la remet pas à « intacte ».
      c.adjust((d) => d.copyWith(carrierId: null));
      expect(c.isDirty, isTrue);
      c.close();
    });

    test('restore on the current screen logs no view', () {
      final c = build();
      c.restore(_route(), TripWizardStep.route);
      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
      c.close();
    });
  });

  group('analytics', () {
    test('step viewed logged with 1-based index', () {
      final c = build(isCompany: true, isGpPro: true, initial: _route());

      c.opened();
      next(c);

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStarted,
          properties: {'flow': 'wizard'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepViewed,
          properties: {
            'step': 1,
            'company': true,
            'gp_pro': true,
            'flow': 'wizard',
          },
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepViewed,
          properties: {
            'step': 2,
            'company': true,
            'gp_pro': true,
            'flow': 'wizard',
          },
        ),
      ).called(1);
      c.close();
    });

    test('without analytics nothing is logged and nothing throws', () {
      final c = TripWizardCubit(null, isCompany: false, isGpPro: false);
      c.opened();
      c.next(cardUsable: false, mobileMoneyUsable: false);
      c.close();
    });
  });

  group('data', () {
    test('defaults', () {
      const d = TripWizardData();
      expect(d.availableKg, 23);
      expect(d.negotiable, isTrue);
      expect(d.cash, isTrue);
      expect(d.card, isTrue);
      expect(d.mobileMoney, isFalse);
      expect(d.itemPricesOn, isFalse);
      expect(d.priceTouched, isFalse);
      expect(d.handoverEdited, isFalse);
      expect(d.arrivalDayOffset, 0);
      expect(d.description, '');
    });

    test('data json round trip', () {
      final full = TripWizardData(
        departureCity: 'Paris',
        departureCountryCode: 'FR',
        arrivalCity: 'Dakar',
        arrivalCountryCode: 'SN',
        departureDate: DateTime(2026, 12, 19),
        departureTime: const TimeOfDay(hour: 7, minute: 5),
        handoverDeadline: DateTime(2026, 12, 18, 20),
        handoverEdited: true,
        arrivalTime: const TimeOfDay(hour: 22, minute: 40),
        arrivalDayOffset: 1,
        stops: TripStops.one,
        recurrence: TripRecurrenceFrequency.biweekly,
        pickup: _address,
        delivery: _address,
        description: 'Appelez-moi en arrivant',
        availableKg: 32,
        pricePerKg: 8.5,
        priceTouched: true,
        itemPricesOn: true,
        negotiable: false,
        accepted: const ['CLOTHING', 'FOOD'],
        refused: const ['LIQUIDS'],
        otherPrecision: 'livres',
        cash: false,
        mobileMoney: true,
        currency: 'XOF',
        currencyChosen: true,
        carrierId: 'carrier-1',
      );

      final back = TripWizardData.fromJson(full.toJson());

      expect(back, full);
      expect(
        TripWizardData.fromJson(const TripWizardData().toJson()),
        const TripWizardData(),
      );
    });

    test('fromJson is tolerant to missing and wrong values', () {
      final d = TripWizardData.fromJson(const {
        'departureTime': '99:99',
        'arrivalTime': 'abc',
        'departureDate': 'pas une date',
        'pickup': 'x',
        'availableKg': 'beaucoup',
        'accepted': ['A', 3],
        'stops': -1,
        'recurrence': 'daily',
      });
      expect(d.departureTime, isNull);
      expect(d.arrivalTime, isNull);
      expect(d.departureDate, isNull);
      expect(d.pickup, isNull);
      expect(d.availableKg, 23);
      expect(d.accepted, ['A']);
      expect(d.stops, isNull);
      expect(d.recurrence, isNull);
      expect(
        TripWizardData.fromJson(const {
          'pickup': {'label': 1},
        }).pickup,
        isNull,
      );
    });

    test('copyWith keeps omitted values and clears explicit nulls', () {
      final d = _route().copyWith(
        pickup: _address,
        stops: TripStops.direct,
        recurrence: TripRecurrenceFrequency.weekly,
        currency: 'EUR',
        carrierId: 'c',
        pricePerKg: 5.0,
        arrivalTime: const TimeOfDay(hour: 1, minute: 0),
      );
      final cleared = d.copyWith(
        departureCity: null,
        departureCountryCode: null,
        arrivalCity: null,
        arrivalCountryCode: null,
        pickup: null,
        delivery: null,
        stops: null,
        recurrence: null,
        currency: null,
        carrierId: null,
        pricePerKg: null,
        arrivalTime: null,
      );
      expect(cleared.departureCity, isNull);
      expect(cleared.arrivalCountryCode, isNull);
      expect(cleared.pickup, isNull);
      expect(cleared.stops, isNull);
      expect(cleared.recurrence, isNull);
      expect(cleared.currency, isNull);
      expect(cleared.carrierId, isNull);
      expect(cleared.pricePerKg, isNull);
      expect(cleared.arrivalTime, isNull);
      expect(d.copyWith().departureCity, 'Paris');
    });

    test('blank cities count as missing', () {
      expect(
        missingFieldsFor(
          TripWizardStep.route,
          const TripWizardData(departureCity: '  ', arrivalCity: ''),
          cardUsable: false,
          mobileMoneyUsable: false,
        ),
        [TripWizardField.departureCity, TripWizardField.arrivalCity],
      );
    });
    group('date limite de remise à l\'écran 2', () {
      List<TripWizardField> missing(TripWizardData d) => missingFieldsFor(
        TripWizardStep.when,
        d,
        cardUsable: false,
        mobileMoneyUsable: false,
      );

      final base = TripWizardData(
        departureDate: DateTime(2026, 12, 19),
        departureTime: const TimeOfDay(hour: 10, minute: 0),
      );

      test('a missing deadline never blocks', () {
        expect(missing(base), isEmpty);
      });

      test('a deadline before or at departure is fine', () {
        expect(
          missing(base.copyWith(handoverDeadline: DateTime(2026, 12, 18, 20))),
          isEmpty,
        );
        expect(
          missing(base.copyWith(handoverDeadline: DateTime(2026, 12, 19, 10))),
          isEmpty,
        );
      });

      test('a deadline after departure blocks', () {
        expect(
          missing(
            base.copyWith(
              handoverDeadline: DateTime(2026, 12, 19, 10, 1),
              handoverEdited: true,
            ),
          ),
          [TripWizardField.handoverDeadline],
        );
      });

      test(
        'an unset time leaves the whole day open, a midnight time does not',
        () {
          final noTime = TripWizardData(
            departureDate: DateTime(2026, 12, 19),
            departureTime: const TimeOfDay(hour: 0, minute: 0),
            handoverDeadline: DateTime(2026, 12, 19, 8),
          );
          expect(missing(noTime), [TripWizardField.handoverDeadline]);
          expect(
            missing(
              TripWizardData(
                departureDate: DateTime(2026, 12, 19),
                handoverDeadline: DateTime(2026, 12, 19, 8),
              ),
            ),
            [TripWizardField.departureTime],
          );
        },
      );

      test('next blocks, then moving the time clears the highlight', () {
        final c = build(
          initial: _route().copyWith(
            departureDate: DateTime(2026, 12, 19),
            departureTime: const TimeOfDay(hour: 10, minute: 0),
            handoverDeadline: DateTime(2026, 12, 19, 18),
            handoverEdited: true,
          ),
        );
        next(c); // route -> when
        expect(next(c), isFalse);
        expect(c.state.highlighted, {TripWizardField.handoverDeadline});
        // Le départ recule : la date limite choisie reste, et devient valide.
        c.update(
          (d) =>
              d.copyWith(departureTime: const TimeOfDay(hour: 20, minute: 0)),
        );
        expect(c.state.data.handoverDeadline, DateTime(2026, 12, 19, 18));
        expect(c.state.highlighted, isEmpty);
        expect(next(c), isTrue);
        c.close();
      });
    });
  });

  group('adresses liées à la ville', () {
    const dakar = AddressData(
      label: 'Almadies, Dakar',
      lat: 14.74,
      lng: -17.5,
      city: 'Dakar',
    );

    TripWizardData withAddresses() =>
        _route().copyWith(pickup: _address, delivery: dakar);

    test('changing arrival city clears delivery address of the old city', () {
      final c = build(initial: withAddresses());

      c.update((d) => d.copyWith(arrivalCity: 'Abidjan'));

      expect(c.state.data.delivery, isNull);
      expect(c.state.data.pickup, _address);
      c.close();
    });

    test('changing departure city clears pickup address of the old city', () {
      final c = build(initial: withAddresses());

      c.update((d) => d.copyWith(departureCity: 'Lyon'));

      expect(c.state.data.pickup, isNull);
      expect(c.state.data.delivery, dakar);
      c.close();
    });

    test('swapping the cities clears both addresses', () {
      final c = build(initial: withAddresses());

      c.update(
        (d) => d.copyWith(
          departureCity: d.arrivalCity,
          arrivalCity: d.departureCity,
        ),
      );

      expect(c.state.data.pickup, isNull);
      expect(c.state.data.delivery, isNull);
      c.close();
    });

    test('address of the new city is kept', () {
      final c = build(initial: withAddresses());

      c.update((d) => d.copyWith(arrivalCity: 'Dakar, Sénégal'));

      expect(c.state.data.delivery, dakar);
      c.close();
    });

    test('clearing the city keeps the address, picking another clears it', () {
      final c = build(initial: withAddresses());

      c.update((d) => d.copyWith(arrivalCity: null));
      expect(c.state.data.delivery, dakar);

      c.update((d) => d.copyWith(arrivalCity: 'Abidjan'));
      expect(c.state.data.delivery, isNull);
      c.close();
    });

    test('changing the city keeps a locked store side', () {
      final c = build(initial: withAddresses());
      c.setLockedSides(departure: true, arrival: true);

      c.update(
        (d) => d.copyWith(departureCity: 'Lyon', arrivalCity: 'Abidjan'),
      );

      expect(c.state.data.pickup, _address);
      expect(c.state.data.delivery, dakar);
      c.close();
    });

    test('only the locked side is kept, the other still follows its city', () {
      final c = build(initial: withAddresses());
      c.setLockedSides(departure: true, arrival: false);

      c.update(
        (d) => d.copyWith(departureCity: 'Lyon', arrivalCity: 'Abidjan'),
      );

      expect(c.state.data.pickup, _address);
      expect(c.state.data.delivery, isNull);
      c.close();
    });

    test('lifting the lock restores the clearing', () {
      final c = build(initial: withAddresses());
      c.setLockedSides(departure: true, arrival: true);
      c.setLockedSides(departure: false, arrival: false);

      c.update((d) => d.copyWith(departureCity: 'Lyon'));

      expect(c.state.data.pickup, isNull);
      c.close();
    });

    test('an address chosen after the city is not touched', () {
      final c = build(initial: _route());

      c.update((d) => d.copyWith(delivery: dakar));
      c.update((d) => d.copyWith(description: 'Appelez-moi'));

      expect(c.state.data.delivery, dakar);
      c.close();
    });
  });
  group('écran 4 : kilos et prix', () {
    test(
      'itemPricesDefaultOn is on for gp pro or company with a grid only',
      () {
        expect(
          itemPricesDefaultOn(hasGrid: true, isCompany: false, isGpPro: true),
          isTrue,
        );
        expect(
          itemPricesDefaultOn(hasGrid: true, isCompany: true, isGpPro: false),
          isTrue,
        );
        expect(
          itemPricesDefaultOn(hasGrid: true, isCompany: false, isGpPro: false),
          isFalse,
        );
        expect(
          itemPricesDefaultOn(hasGrid: false, isCompany: true, isGpPro: true),
          isFalse,
        );
      },
    );

    test('grid default is applied once and never over a user choice', () {
      final c = build(isGpPro: true);

      c.applyItemPricesDefault(hasGrid: true);
      expect(c.state.data.itemPricesOn, isTrue);

      c.setItemPrices(false);
      c.applyItemPricesDefault(hasGrid: true);
      expect(c.state.data.itemPricesOn, isFalse);
      c.close();
    });

    test('grid default does not overwrite a restored draft', () {
      final c = build(isGpPro: true);

      c.restore(const TripWizardData(), TripWizardStep.summary);
      c.applyItemPricesDefault(hasGrid: true);

      expect(c.state.data.itemPricesOn, isFalse);
      c.close();
    });

    test('user toggle emits trip_item_prices_toggled with flow wizard', () {
      final c = build();

      c.setItemPrices(true);
      c.setItemPrices(true);
      c.setItemPrices(false);

      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': true, 'flow': 'wizard'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': false, 'flow': 'wizard'},
        ),
      ).called(1);
      c.close();
    });

    test('the default value emits no toggle event', () {
      final c = build(isCompany: true);

      c.applyItemPricesDefault(hasGrid: true);

      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: any(named: 'properties'),
        ),
      );
      c.close();
    });

    test('suggested price never overwrites a price the user set', () {
      final c = build();

      c.applySuggestedPrice(8);
      expect(c.state.data.pricePerKg, 8);
      expect(c.state.data.priceTouched, isFalse);

      c.setPrice(9.5);
      c.applySuggestedPrice(7);
      expect(c.state.data.pricePerKg, 9.5);
      expect(c.state.data.priceTouched, isTrue);
      c.close();
    });

    test('reset to suggested makes the price follow the route again', () {
      final c = build();
      c.setPrice(12);

      c.resetPriceToSuggested(8);
      expect(c.state.data.pricePerKg, 8);
      expect(c.state.data.priceTouched, isFalse);

      c.applySuggestedPrice(7.5);
      expect(c.state.data.pricePerKg, 7.5);
      c.close();
    });

    test('currency defaults to the departure country currency', () {
      final fr = build(initial: _route())..ensureCurrency();
      expect(fr.state.data.currency, 'EUR');

      final sn = build(
        initial: const TripWizardData(departureCountryCode: 'SN'),
      )..ensureCurrency();
      expect(sn.state.data.currency, 'XOF');
      fr.close();
      sn.close();
    });

    test('ensureCurrency keeps a currency already chosen', () {
      final c = build(initial: _route().copyWith(currency: 'XOF'))
        ..ensureCurrency();

      expect(c.state.data.currency, 'XOF');
      c.close();
    });

    test('FR → BE keeps a touched price', () {
      final c = build(initial: _route())..ensureCurrency();
      c.setPrice(9);

      c.update((d) => d.copyWith(departureCountryCode: 'BE'));

      expect(c.state.data.currency, 'EUR');
      expect(c.state.data.pricePerKg, 9);
      expect(c.state.data.priceTouched, isTrue);
      c.close();
    });

    test('FR → SN resets the default currency and price', () {
      final c = build(initial: _route())..ensureCurrency();
      c.setPrice(9);

      c.update((d) => d.copyWith(departureCountryCode: 'SN'));

      expect(c.state.data.currency, isNull);
      expect(c.state.data.pricePerKg, isNull);
      expect(c.state.data.priceTouched, isFalse);
      c.close();
    });

    test('a chosen currency survives a country change', () {
      final c = build(
        initial: _route().copyWith(
          currency: 'XOF',
          currencyChosen: true,
          pricePerKg: 1500.0,
          priceTouched: true,
        ),
      );

      c.update((d) => d.copyWith(departureCountryCode: 'CA'));

      expect(c.state.data.currency, 'XOF');
      expect(c.state.data.pricePerKg, 1500);
      c.close();
    });

    test('currencyChosen is saved and defaults to false', () {
      expect(const TripWizardData().currencyChosen, isFalse);
      expect(
        TripWizardData.fromJson(const {'currencyChosen': true}).currencyChosen,
        isTrue,
      );
    });

    test('dropItemPricesWithoutGrid turns the switch off without an event', () {
      final c = build(initial: const TripWizardData(itemPricesOn: true));

      c.dropItemPricesWithoutGrid();
      c.dropItemPricesWithoutGrid();

      expect(c.state.data.itemPricesOn, isFalse);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: any(named: 'properties'),
        ),
      );
      c.close();
    });
  });

  group('contenus (écran 5)', () {
    test('toggleAccepted adds then removes a content', () {
      final c = build();

      c.toggleAccepted('Livres');
      c.toggleAccepted('Chaussures');
      expect(c.state.data.accepted, ['Livres', 'Chaussures']);

      c.toggleAccepted('Livres');
      expect(c.state.data.accepted, ['Chaussures']);
      c.close();
    });

    test('accepting a refused content removes it from the refused', () {
      final c = build(initial: const TripWizardData(refused: ['Livres', 'X']));

      c.toggleAccepted('Livres');

      expect(c.state.data.accepted, ['Livres']);
      expect(c.state.data.refused, ['X']);
      c.close();
    });

    test('unaccepting does not put the content back in the refused', () {
      final c = build(initial: const TripWizardData(accepted: ['Livres']));

      c.toggleAccepted('Livres');

      expect(c.state.data.accepted, isEmpty);
      expect(c.state.data.refused, isEmpty);
      c.close();
    });

    test('toggleRefused adds then removes a content', () {
      final c = build();

      c.toggleRefused('Livres');
      expect(c.state.data.refused, ['Livres']);

      c.toggleRefused('Livres');
      expect(c.state.data.refused, isEmpty);
      c.close();
    });

    test('toggleRefused ignores an accepted content', () {
      final c = build(initial: const TripWizardData(accepted: ['Livres']));

      c.toggleRefused('Livres');

      expect(c.state.data.refused, isEmpty);
      expect(c.state.data.accepted, ['Livres']);
      c.close();
    });

    test('setOtherPrecision keeps the text as typed', () {
      final c = build();

      c.setOtherPrecision(' pièces auto, ');

      expect(c.state.data.otherPrecision, ' pièces auto, ');
      c.close();
    });

    test('next from screen 5 with nothing chosen goes to the summary', () {
      final c = build()..goTo(TripWizardStep.content);

      expect(next(c), isTrue);
      expect(c.state.step, TripWizardStep.summary);
      expect(c.state.highlighted, isEmpty);
      c.close();
    });
  });
}
