import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/bloc/trip_create_request.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('defaultHandoverDeadline', () {
    test('default deadline is eve at 20:00', () {
      final result = defaultHandoverDeadline(
        departureDate: DateTime(2026, 12, 19),
        departureTime: const TimeOfDay(hour: 14, minute: 30),
        now: DateTime(2026, 12, 11, 9),
      );
      expect(result, DateTime(2026, 12, 18, 20));
    });

    test('eve at 20:00 even without a departure time', () {
      final result = defaultHandoverDeadline(
        departureDate: DateTime(2026, 12, 19),
        now: DateTime(2026, 12, 11, 9),
      );
      expect(result, DateTime(2026, 12, 18, 20));
    });

    test('a departure date carrying a time of day is read by its day', () {
      final result = defaultHandoverDeadline(
        departureDate: DateTime(2026, 12, 19, 14, 30),
        departureTime: const TimeOfDay(hour: 14, minute: 30),
        now: DateTime(2026, 12, 11),
      );
      expect(result, DateTime(2026, 12, 18, 20));
    });

    test('departure tomorrow morning and now is 21:00 falls back to '
        'departure time', () {
      final result = defaultHandoverDeadline(
        departureDate: DateTime(2026, 12, 12),
        departureTime: const TimeOfDay(hour: 8, minute: 0),
        now: DateTime(2026, 12, 11, 21),
      );
      expect(result, DateTime(2026, 12, 12, 8));
    });

    test('departure tomorrow without time falls back to 23:59 of that day', () {
      final result = defaultHandoverDeadline(
        departureDate: DateTime(2026, 12, 12),
        now: DateTime(2026, 12, 11, 21),
      );
      expect(result, DateTime(2026, 12, 12, 23, 59));
    });

    test('departure today falls back and never before now', () {
      // Départ aujourd'hui à 18:00, il est 10:00 : la veille est passée, le
      // repli est l'heure de départ, encore devant nous.
      expect(
        defaultHandoverDeadline(
          departureDate: DateTime(2026, 12, 11),
          departureTime: const TimeOfDay(hour: 18, minute: 0),
          now: DateTime(2026, 12, 11, 10),
        ),
        DateTime(2026, 12, 11, 18),
      );
      // Départ aujourd'hui à 08:00, il est 10:00 : même le repli est passé,
      // on rend maintenant arrondi à la minute suivante (la date reste
      // signalée invalide par isHandoverDeadlineInvalid, jamais corrigée).
      expect(
        defaultHandoverDeadline(
          departureDate: DateTime(2026, 12, 11),
          departureTime: const TimeOfDay(hour: 8, minute: 0),
          now: DateTime(2026, 12, 11, 10, 0, 30),
        ),
        DateTime(2026, 12, 11, 10, 1),
      );
    });

    test('now already on a whole minute is kept as is', () {
      expect(
        defaultHandoverDeadline(
          departureDate: DateTime(2026, 12, 11),
          departureTime: const TimeOfDay(hour: 8, minute: 0),
          now: DateTime(2026, 12, 11, 10),
        ),
        DateTime(2026, 12, 11, 10),
      );
    });

    test('early morning departure keeps the eve at 20:00 when still ahead', () {
      expect(
        defaultHandoverDeadline(
          departureDate: DateTime(2026, 12, 12),
          departureTime: const TimeOfDay(hour: 7, minute: 0),
          now: DateTime(2026, 12, 11, 19),
        ),
        DateTime(2026, 12, 11, 20),
      );
    });
  });

  group('fallbackHandoverDeadline', () {
    test('same day as departure with a time: departure time', () {
      expect(
        fallbackHandoverDeadline(
          DateTime(2026, 12, 19),
          departureDate: DateTime(2026, 12, 19),
          departureTime: const TimeOfDay(hour: 14, minute: 30),
        ),
        DateTime(2026, 12, 19, 14, 30),
      );
    });

    test('same day as departure without a time: 23:59', () {
      expect(
        fallbackHandoverDeadline(
          DateTime(2026, 12, 19),
          departureDate: DateTime(2026, 12, 19),
        ),
        DateTime(2026, 12, 19, 23, 59),
      );
    });

    test('another day: 23:59 of that day', () {
      expect(
        fallbackHandoverDeadline(
          DateTime(2026, 12, 18),
          departureDate: DateTime(2026, 12, 19),
          departureTime: const TimeOfDay(hour: 14, minute: 30),
        ),
        DateTime(2026, 12, 18, 23, 59),
      );
    });

    test('no departure known: 23:59 of the day', () {
      expect(
        fallbackHandoverDeadline(DateTime(2026, 12, 18)),
        DateTime(2026, 12, 18, 23, 59),
      );
    });
  });

  group('isHandoverDeadlineInvalid', () {
    final departure = DateTime(2026, 12, 19);
    const time = TimeOfDay(hour: 14, minute: 30);

    test('after the departure instant is invalid', () {
      expect(
        isHandoverDeadlineInvalid(
          DateTime(2026, 12, 19, 14, 31),
          departureDate: departure,
          departureTime: time,
        ),
        isTrue,
      );
    });

    test('exactly at departure and before are valid', () {
      expect(
        isHandoverDeadlineInvalid(
          DateTime(2026, 12, 19, 14, 30),
          departureDate: departure,
          departureTime: time,
        ),
        isFalse,
      );
      expect(
        isHandoverDeadlineInvalid(
          DateTime(2026, 12, 18, 20),
          departureDate: departure,
          departureTime: time,
        ),
        isFalse,
      );
    });

    test('without departure time the whole departure day is valid', () {
      expect(
        isHandoverDeadlineInvalid(
          DateTime(2026, 12, 19, 23, 59),
          departureDate: departure,
        ),
        isFalse,
      );
      expect(
        isHandoverDeadlineInvalid(
          DateTime(2026, 12, 20),
          departureDate: departure,
        ),
        isTrue,
      );
    });
  });

  group('acceptedPaymentMethods', () {
    test('payment methods: card only when usable', () {
      expect(
        acceptedPaymentMethods(
          cash: true,
          card: true,
          cardUsable: true,
          mobileMoney: true,
        ),
        ['STRIPE', 'CASH', 'MOBILE_MONEY'],
      );
      expect(
        acceptedPaymentMethods(
          cash: true,
          card: true,
          cardUsable: false,
          mobileMoney: false,
        ),
        ['CASH'],
      );
      expect(
        acceptedPaymentMethods(
          cash: false,
          card: false,
          cardUsable: true,
          mobileMoney: false,
        ),
        isEmpty,
      );
    });

    test('empty list when all off', () {
      expect(
        acceptedPaymentMethods(
          cash: false,
          card: false,
          cardUsable: false,
          mobileMoney: false,
        ),
        isEmpty,
      );
    });

    test('mobile money alone', () {
      expect(
        acceptedPaymentMethods(
          cash: false,
          card: false,
          cardUsable: false,
          mobileMoney: true,
        ),
        ['MOBILE_MONEY'],
      );
    });
  });

  group('buildTripCreateRequest', () {
    const pickup = AddressData(label: '12 rue A, Paris', lat: 48.8, lng: 2.3);
    const delivery = AddressData(label: 'Cocody', lat: 5.3, lng: -4.0);

    TripCreateInput input({
      AddressData pickupAddress = pickup,
      AddressData deliveryAddress = delivery,
      TransportMode transportMode = TransportMode.plane,
      TripStops? stops = TripStops.direct,
      PricingMode pricingMode = PricingMode.kg,
      int arrivalDayOffset = 0,
      String? arrivalTime,
      String? carrierId,
    }) => TripCreateInput(
      idempotencyKey: 'key-1',
      departureCity: 'Paris',
      arrivalCity: 'Abidjan',
      departureCountryCode: 'FR',
      arrivalCountryCode: 'CI',
      departureDate: DateTime(2026, 12, 19),
      departureTime: '14:30',
      arrivalTime: arrivalTime,
      arrivalDayOffset: arrivalDayOffset,
      pickupAddress: pickupAddress,
      deliveryAddress: deliveryAddress,
      availableKg: 23,
      pricePerKg: 9.5,
      transportMode: transportMode,
      stops: stops,
      description: 'rien de fragile',
      acceptedContentTypes: const ['CLOTHES'],
      refusedTypes: const ['LIQUIDS'],
      acceptedPaymentMethods: const ['CASH'],
      capacityUnit: CapacityUnit.kgFree,
      pricingMode: pricingMode,
      handoverDeadline: DateTime(2026, 12, 18, 20),
      negotiable: true,
      currency: 'EUR',
      fromAi: true,
      carrierId: carrierId,
    );

    test('request carries every field of the input', () {
      final e = buildTripCreateRequest(input(carrierId: 'car-1'));
      expect(e.idempotencyKey, 'key-1');
      expect(e.departureCity, 'Paris');
      expect(e.arrivalCity, 'Abidjan');
      expect(e.departureCountryCode, 'FR');
      expect(e.arrivalCountryCode, 'CI');
      expect(e.departureDate, DateTime(2026, 12, 19));
      expect(e.departureTime, '14:30');
      expect(e.arrivalTime, isNull);
      expect(e.pickupAddress, pickup);
      expect(e.deliveryAddress, delivery);
      expect(e.availableKg, 23);
      expect(e.pricePerKg, 9.5);
      expect(e.description, 'rien de fragile');
      expect(e.acceptedContentTypes, ['CLOTHES']);
      expect(e.refusedTypes, ['LIQUIDS']);
      expect(e.acceptedPaymentMethods, ['CASH']);
      expect(e.handoverDeadline, DateTime(2026, 12, 18, 20));
      expect(e.negotiable, isTrue);
      expect(e.saveAsDraft, isFalse);
      expect(e.currency, 'EUR');
      expect(e.fromAi, isTrue);
      expect(e.carrierId, 'car-1');
    });

    test('request carries store ids, KG_FREE, PLANE, MIXED when grid '
        'included', () {
      final departureStore = StoreAddressData(
        const StoreModel(id: 'store-dep', name: 'Paris 18', city: 'Paris'),
      );
      final arrivalStore = StoreAddressData(
        const StoreModel(id: 'store-arr', name: 'Cocody', city: 'Abidjan'),
      );
      final e = buildTripCreateRequest(
        input(
          pickupAddress: departureStore,
          deliveryAddress: arrivalStore,
          pricingMode: PricingMode.mixed,
        ),
      );
      expect(e.departureStoreId, 'store-dep');
      expect(e.arrivalStoreId, 'store-arr');
      expect(e.capacityUnit, 'KG_FREE');
      expect(e.transportMode, TransportMode.plane);
      expect(e.pricingMode, 'MIXED');
    });

    test('free addresses carry no store id, per-kg pricing is KG', () {
      final e = buildTripCreateRequest(input());
      expect(e.departureStoreId, isNull);
      expect(e.arrivalStoreId, isNull);
      expect(e.pricingMode, 'KG');
      expect(e.carrierId, isNull);
    });

    test('arrivalDate set when offset > 0', () {
      final e = buildTripCreateRequest(
        input(arrivalTime: '06:10', arrivalDayOffset: 1),
      );
      expect(e.arrivalTime, '06:10');
      expect(e.arrivalDate, '2026-12-20');
    });

    test('arrivalDate absent when offset is 0 or arrival time unknown', () {
      expect(
        buildTripCreateRequest(input(arrivalTime: '06:10')).arrivalDate,
        isNull,
      );
      expect(
        buildTripCreateRequest(input(arrivalDayOffset: 2)).arrivalDate,
        isNull,
      );
    });

    test('arrivalDate crosses a month end', () {
      final e = buildTripCreateRequest(
        TripCreateInput(
          idempotencyKey: 'k',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 12, 31, 22),
          departureTime: '22:00',
          arrivalTime: '05:00',
          arrivalDayOffset: 1,
          pickupAddress: pickup,
          deliveryAddress: delivery,
          availableKg: 10,
          pricePerKg: 8,
          transportMode: TransportMode.plane,
          acceptedContentTypes: const [],
          refusedTypes: const [],
          acceptedPaymentMethods: const ['CASH'],
          capacityUnit: CapacityUnit.kgFree,
          pricingMode: PricingMode.kg,
          handoverDeadline: DateTime(2026, 12, 31, 20),
          currency: 'EUR',
        ),
      );
      expect(e.arrivalDate, '2027-01-01');
    });

    test('stops only travel for a plane', () {
      expect(
        buildTripCreateRequest(input(stops: TripStops.one)).stops,
        TripStops.one,
      );
      expect(
        buildTripCreateRequest(
          input(transportMode: TransportMode.car, stops: TripStops.one),
        ).stops,
        isNull,
      );
      expect(buildTripCreateRequest(input(stops: null)).stops, isNull);
    });

    test('capacity unit is written in its wire form', () {
      final e = buildTripCreateRequest(
        TripCreateInput(
          idempotencyKey: 'k',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 12, 19),
          departureTime: '10:00',
          pickupAddress: pickup,
          deliveryAddress: delivery,
          availableKg: 23,
          pricePerKg: 8,
          transportMode: TransportMode.plane,
          acceptedContentTypes: const [],
          refusedTypes: const [],
          acceptedPaymentMethods: const ['CASH'],
          capacityUnit: CapacityUnit.suitcase23kg,
          pricingMode: PricingMode.kg,
          handoverDeadline: DateTime(2026, 12, 18, 20),
          currency: 'EUR',
        ),
      );
      expect(e.capacityUnit, 'SUITCASE_23KG');
      expect(e.saveAsDraft, isFalse);
      expect(e.negotiable, isFalse);
      expect(e.fromAi, isFalse);
      expect(e.description, isNull);
    });
  });
}
