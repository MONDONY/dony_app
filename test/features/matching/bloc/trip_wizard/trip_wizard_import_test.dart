import 'dart:convert';

import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_import.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _pickup = AddressData(label: 'Gare de Lyon', lat: 48.84, lng: 2.37);
const _delivery = AddressData(label: 'Plateau', lat: 14.67, lng: -17.43);

TripTemplate _template({
  String transportMode = 'PLANE',
  String capacityUnit = 'KG_FREE',
  int availableKg = 20,
  double? pricePerKg = 9,
  String pricingMode = 'KG',
  bool withAddresses = true,
  String? currency = 'EUR',
}) => TripTemplate(
  id: 't1',
  label: 'Paris Dakar',
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  transportMode: transportMode,
  capacityUnit: capacityUnit,
  availableKg: availableKg,
  pricePerKg: pricePerKg,
  pricingMode: pricingMode,
  acceptedCategories: const ['Vêtements', 'Épices'],
  refusedTypes: const ['Liquides'],
  description: 'Valise rigide',
  departureTime: '10:15',
  arrivalTime: '06:00',
  arrivalDayOffset: 1,
  acceptedPaymentMethods: const ['STRIPE', 'CASH'],
  negotiable: true,
  pickupAddress: withAddresses ? _pickup : null,
  deliveryAddress: withAddresses ? _delivery : null,
  currency: currency,
);

TripFormDraft _oldDraft({
  int step = 2,
  String capacityUnit = 'SUITCASE_23KG',
  double? availableKg = 23,
  int priceOption = 1,
  bool withAddresses = true,
  String? pricingMode = 'KG',
}) => TripFormDraft(
  step: step,
  currency: 'EUR',
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  departureDate: DateTime(2026, 12, 19),
  departureTime: '10:15',
  transportMode: 'BOAT',
  stops: TripStops.direct,
  pickupAddress: withAddresses ? _pickup : null,
  deliveryAddress: withAddresses ? _delivery : null,
  availableKg: availableKg,
  capacityUnit: capacityUnit,
  pricingMode: pricingMode,
  priceOption: priceOption,
  acceptedContent: const ['Vêtements'],
  customAccepted: const ['Épices'],
  refusedTypes: const ['Liquides'],
  description: 'Valise rigide',
  cashEnabled: true,
  cardEnabled: false,
  negotiable: true,
  recurrenceEnabled: true,
  recurrenceFrequency: 'biweekly',
);

TripWizardData _complete() => TripWizardData(
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  departureDate: DateTime(2026, 12, 19),
  departureTime: const TimeOfDay(hour: 10, minute: 0),
  handoverDeadline: DateTime(2026, 12, 18, 20),
  pickup: _pickup,
  delivery: _delivery,
  pricePerKg: 8,
  currency: 'EUR',
);

Map<String, dynamic> _viaJson(TripFormDraft d) =>
    jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>;

void main() {
  group('importTemplate', () {
    test('boat template becomes plane', () {
      final imported = importTemplate(
        _template(transportMode: 'BOAT'),
        suggestedPricePerKg: 8,
      );
      final data = imported.data.copyWith(
        departureDate: DateTime(2026, 12, 19),
      );
      final request = buildWizardCreateRequest(
        data,
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: true,
        mobileMoneyUsable: false,
        now: DateTime(2026, 12, 11),
        fallbackPricePerKg: 8,
      );
      expect(request.transportMode, TransportMode.plane);
      expect(request.capacityUnit, 'KG_EXACT');
    });

    test('suitcase 32 becomes 32 kg', () {
      final imported = importTemplate(
        _template(capacityUnit: 'SUITCASE_32KG', availableKg: 32),
        suggestedPricePerKg: 8,
      );
      expect(imported.data.availableKg, 32);
    });

    test('suitcase without kilos gets the suitcase weight', () {
      final imported = importTemplate(
        _template(capacityUnit: 'SUITCASE_23KG', availableKg: 0),
        suggestedPricePerKg: 8,
      );
      expect(imported.data.availableKg, 23);
    });

    test('template without kg price gets suggestion and item prices on', () {
      final imported = importTemplate(
        _template(pricePerKg: null, pricingMode: 'MIXED'),
        suggestedPricePerKg: 8.5,
      );
      expect(imported.data.pricePerKg, 8.5);
      expect(imported.data.priceTouched, isFalse);
      expect(imported.data.itemPricesOn, isTrue);
    });

    test('template kg price is kept as the traveler choice', () {
      final imported = importTemplate(_template(), suggestedPricePerKg: 8);
      expect(imported.data.pricePerKg, 9);
      expect(imported.data.priceTouched, isTrue);
      expect(imported.data.itemPricesOn, isFalse);
    });

    test('complete template opens summary', () {
      // Un modèle n'a jamais de date : complet sauf la date, il s'ouvre sur
      // l'écran 2 ; daté, il s'ouvre sur le récapitulatif.
      final imported = importTemplate(_template(), suggestedPricePerKg: 8);
      final dated = imported.data.copyWith(
        departureDate: DateTime(2026, 12, 19),
      );
      expect(openingStepFor(dated), TripWizardStep.summary);
    });

    test('incomplete opens first missing step', () {
      final imported = importTemplate(_template(), suggestedPricePerKg: 8);
      expect(imported.step, TripWizardStep.when);
      final noAddress = importTemplate(
        _template(withAddresses: false),
        suggestedPricePerKg: 8,
      );
      expect(
        openingStepFor(
          noAddress.data.copyWith(departureDate: DateTime(2026, 12, 19)),
        ),
        TripWizardStep.pickup,
      );
    });

    test('copies the rest of the template', () {
      final d = importTemplate(_template(), suggestedPricePerKg: 8).data;
      expect(d.departureCity, 'Paris');
      expect(d.arrivalCountryCode, 'SN');
      expect(d.departureTime, const TimeOfDay(hour: 10, minute: 15));
      expect(d.arrivalTime, const TimeOfDay(hour: 6, minute: 0));
      expect(d.arrivalDayOffset, 1);
      expect(d.pickup, _pickup);
      expect(d.delivery, _delivery);
      expect(d.description, 'Valise rigide');
      expect(d.accepted, ['Vêtements', 'Épices']);
      expect(d.refused, ['Liquides']);
      expect(d.cash, isTrue);
      expect(d.card, isTrue);
      expect(d.mobileMoney, isFalse);
      expect(d.negotiable, isTrue);
      expect(d.currency, 'EUR');
      expect(d.currencyChosen, isFalse);
    });

    test('a currency other than the departure one stays chosen', () {
      final d = importTemplate(
        _template(currency: 'XOF'),
        suggestedPricePerKg: 8,
      ).data;
      expect(d.currencyChosen, isTrue);
    });
  });

  group('importLocalDraft', () {
    test('old draft step 2 opens summary', () {
      final imported = importLocalDraft(_oldDraft());
      expect(imported.step, TripWizardStep.summary);
    });

    test('old draft step 2 missing addresses opens the departure address', () {
      final imported = importLocalDraft(_oldDraft(withAddresses: false));
      expect(imported.step, TripWizardStep.pickup);
    });

    test('old draft converts suitcase, price, content and recurrence', () {
      final d = importLocalDraft(_oldDraft(capacityUnit: 'SUITCASE_32KG')).data;
      expect(d.availableKg, 23);
      // Puce 1 des prix en euros.
      expect(d.pricePerKg, KgPriceReference.eur.presets[1]);
      expect(d.priceTouched, isTrue);
      expect(d.itemPricesOn, isFalse);
      expect(d.accepted, ['Vêtements', 'Épices']);
      expect(d.refused, ['Liquides']);
      expect(d.cash, isTrue);
      expect(d.card, isFalse);
      expect(d.recurrence, TripRecurrenceFrequency.biweekly);
      expect(d.departureTime, const TimeOfDay(hour: 10, minute: 15));
      expect(d.stops, TripStops.direct);
    });

    test('old draft suitcase without kilos gets 32 kg', () {
      final d = importLocalDraft(
        _oldDraft(capacityUnit: 'SUITCASE_32KG', availableKg: null),
      ).data;
      expect(d.availableKg, 32);
    });

    test('old draft custom price is kept', () {
      final d = importLocalDraft(
        TripFormDraft(
          currency: 'EUR',
          priceOption: KgPriceReference.eur.presets.length,
          customPrice: 11.5,
        ),
      ).data;
      expect(d.pricePerKg, 11.5);
    });

    test('old draft without kg price gets the suggestion', () {
      final d = importLocalDraft(
        _oldDraft(priceOption: -1),
        suggestedPricePerKg: 7.5,
      ).data;
      expect(d.pricePerKg, 7.5);
      expect(d.priceTouched, isFalse);
      final fallback = importLocalDraft(_oldDraft(priceOption: -1)).data;
      expect(
        fallback.pricePerKg,
        fallbackSuggestedPrice(SupportedCurrency.eur),
      );
    });

    test('old grid-only draft turns item prices on', () {
      final d = importLocalDraft(
        const TripFormDraft(kgPriceEnabled: false, pricingMode: 'MIXED'),
      ).data;
      expect(d.itemPricesOn, isTrue);
      expect(d.priceTouched, isFalse);
    });

    test('the draft numbering follows the wizard screens', () {
      expect(TripFormDraft.wizardLastStep, kTripWizardStepCount - 1);
      expect(TripWizardStep.values, hasLength(kTripWizardStepCount));
      // Chaque ancien écran tombe sur l'écran qui porte sa saisie.
      expect(
        [
          for (final i in TripFormDraft.legacyWizardStepMapping)
            TripWizardStep.values[i],
        ],
        [
          TripWizardStep.route,
          TripWizardStep.when,
          TripWizardStep.pickup,
          TripWizardStep.kilos,
          TripWizardStep.content,
          TripWizardStep.summary,
        ],
      );
    });

    /// Brouillon enregistré par le parcours en six écrans (sans
    /// `wizardVersion`), à l'ancien écran [oldStep].
    TripFormDraft legacyDraft(int oldStep, TripWizardData data) {
      final json = _viaJson(wizardDraftFrom(data, TripWizardStep.route))
        ..remove(TripFormDraft.wizardVersionKey)
        ..['step'] = oldStep;
      return TripFormDraft.fromJson(json, now: DateTime(2026, 12, 11));
    }

    test('a six-screen draft reopens on the matching screen', () {
      const expected = {
        0: TripWizardStep.route,
        1: TripWizardStep.when,
        2: TripWizardStep.pickup,
        3: TripWizardStep.kilos,
        4: TripWizardStep.content,
        5: TripWizardStep.summary,
      };
      for (final e in expected.entries) {
        final imported = importLocalDraft(legacyDraft(e.key, _complete()));
        expect(imported.step, e.value, reason: 'ancien écran ${e.key}');
        expect(imported.data, _complete());
      }
    });

    test('a six-screen draft never opens past a now missing address', () {
      final imported = importLocalDraft(
        legacyDraft(5, _complete().copyWith(delivery: null)),
      );
      expect(imported.step, TripWizardStep.delivery);
    });

    test('a six-screen draft settles item prices once its screen 4 was '
        'reached', () {
      // L'ancien écran 4 portait l'interrupteur des prix par article.
      expect(
        importLocalDraft(legacyDraft(2, _complete())).itemPricesSettled,
        isFalse,
      );
      expect(
        importLocalDraft(legacyDraft(3, _complete())).itemPricesSettled,
        isTrue,
      );
      expect(
        importLocalDraft(legacyDraft(5, _complete())).itemPricesSettled,
        isTrue,
      );
    });

    test('wizard draft keeps step 4', () {
      final saved = wizardDraftFrom(_complete(), TripWizardStep.content);
      final draft = TripFormDraft.fromJson(
        _viaJson(saved),
        now: DateTime(2026, 12, 11),
      );
      final imported = importLocalDraft(draft);
      expect(imported.step, TripWizardStep.content);
      expect(imported.data, _complete());
    });

    test('wizard draft never opens past its first incomplete step', () {
      final saved = wizardDraftFrom(
        _complete().copyWith(pickup: null),
        TripWizardStep.summary,
      );
      final draft = TripFormDraft.fromJson(
        _viaJson(saved),
        now: DateTime(2026, 12, 11),
      );
      expect(importLocalDraft(draft).step, TripWizardStep.pickup);
    });

    test('wizard draft with a past departure reopens on step 2', () {
      final saved = wizardDraftFrom(_complete(), TripWizardStep.summary);
      final draft = TripFormDraft.fromJson(
        _viaJson(saved),
        now: DateTime(2027, 1, 5),
      );
      final imported = importLocalDraft(draft);
      expect(imported.data.departureDate, isNull);
      expect(imported.data.handoverDeadline, isNull);
      expect(imported.step, TripWizardStep.when);
    });
  });

  group('wizardDraftFrom', () {
    test('fills the old form fields too', () {
      final leg = TripLegDraft(
        arrivalCity: 'Bamako',
        departureDate: DateTime(2026, 12, 22),
        departureTime: '08:30',
        deliveryAddress: _delivery,
        availableKg: 10,
      );
      final d = wizardDraftFrom(
        _complete().copyWith(
          itemPricesOn: true,
          recurrence: TripRecurrenceFrequency.monthly,
          accepted: ['Vêtements'],
          arrivalTime: const TimeOfDay(hour: 6, minute: 5),
        ),
        TripWizardStep.kilos,
        legs: [leg],
      );
      expect(d.wizard, isTrue);
      expect(d.step, 4);
      expect(d.transportMode, 'PLANE');
      expect(d.capacityUnit, 'KG_EXACT');
      expect(d.pricingMode, 'MIXED');
      expect(d.customPrice, 8);
      expect(d.customPriceText, '8');
      expect(d.priceOption, KgPriceReference.eur.presets.length);
      expect(d.departureTime, '10:00');
      expect(d.arrivalTime, '06:05');
      // « Vêtements » n'est pas dans le catalogue embarqué : contenu libre.
      expect(d.acceptedContent, isEmpty);
      expect(d.customAccepted, ['Vêtements']);
      expect(d.recurrenceEnabled, isTrue);
      expect(d.recurrenceFrequency, 'monthly');
      expect(d.legs, [leg]);
      expect(d.toJson()['wizard'], isTrue);
    });

    test('without price the old form has no price chip', () {
      final d = wizardDraftFrom(
        const TripWizardData(departureCity: 'Paris'),
        TripWizardStep.route,
      );
      expect(d.priceOption, -1);
      expect(d.customPriceText, '');
      expect(d.departureTime, isNull);
    });
  });

  test('openingStepFor walks the screens in order', () {
    expect(openingStepFor(const TripWizardData()), TripWizardStep.route);
    expect(
      openingStepFor(_complete().copyWith(departureTime: null)),
      TripWizardStep.when,
    );
    expect(
      openingStepFor(_complete().copyWith(availableKg: 0)),
      TripWizardStep.kilos,
    );
    expect(openingStepFor(_complete()), TripWizardStep.summary);
  });

  group('prix par article tranchés à la reprise', () {
    test('template without price or MIXED settles them', () {
      expect(
        importTemplate(
          _template(pricePerKg: null),
          suggestedPricePerKg: 8,
        ).itemPricesSettled,
        isTrue,
      );
      expect(
        importTemplate(
          _template(pricingMode: 'MIXED'),
          suggestedPricePerKg: 8,
        ).itemPricesSettled,
        isTrue,
      );
      expect(
        importTemplate(_template(), suggestedPricePerKg: 8).itemPricesSettled,
        isFalse,
      );
    });

    test('old draft settles them only for MIXED or grid only', () {
      expect(importLocalDraft(_oldDraft()).itemPricesSettled, isFalse);
      expect(
        importLocalDraft(_oldDraft(pricingMode: 'MIXED')).itemPricesSettled,
        isTrue,
      );
      expect(
        importLocalDraft(
          const TripFormDraft(kgPriceEnabled: false),
        ).itemPricesSettled,
        isTrue,
      );
    });

    test('wizard draft settles them once the item prices screen was '
        'reached', () {
      TripFormDraft at(TripWizardStep step) => TripFormDraft.fromJson(
        _viaJson(wizardDraftFrom(_complete(), step)),
        now: DateTime(2026, 12, 11),
      );
      expect(
        importLocalDraft(at(TripWizardStep.delivery)).itemPricesSettled,
        isFalse,
      );
      // Kilos et prix au kilo vus, prix par article pas encore : la valeur
      // d'office (GP Pro ou société avec une grille) s'applique encore.
      expect(
        importLocalDraft(at(TripWizardStep.price)).itemPricesSettled,
        isFalse,
      );
      expect(
        importLocalDraft(at(TripWizardStep.itemPrices)).itemPricesSettled,
        isTrue,
      );
      expect(
        importLocalDraft(at(TripWizardStep.summary)).itemPricesSettled,
        isTrue,
      );
    });
  });

  test('ai draft is imported like an old draft and marked fromAi', () {
    final imported = importAiDraft(_oldDraft(pricingMode: 'MIXED'));
    expect(imported.data.fromAi, isTrue);
    expect(imported.data.itemPricesOn, isTrue);
    expect(imported.itemPricesSettled, isTrue);
    expect(imported.step, TripWizardStep.summary);
  });

  test('wizard draft splits catalog and free contents for the old form', () {
    final d = wizardDraftFrom(
      _complete().copyWith(accepted: ['Vêtements', 'Épices maison']),
      TripWizardStep.content,
      catalogLabels: const ['Vêtements', 'Documents'],
    );
    expect(d.acceptedContent, ['Vêtements']);
    expect(d.customAccepted, ['Épices maison']);
    // Relu par le parcours : les deux reviennent dans `accepted`.
    final back = importLocalDraft(
      TripFormDraft.fromJson(_viaJson(d), now: DateTime(2026, 12, 11)),
    );
    expect(back.data.accepted, ['Vêtements', 'Épices maison']);
  });

  test('without a catalog the embedded one sorts the contents', () {
    final d = wizardDraftFrom(
      _complete().copyWith(accepted: ['Texte libre']),
      TripWizardStep.content,
    );
    expect(d.acceptedContent, isEmpty);
    expect(d.customAccepted, ['Texte libre']);
  });

  test('buildWizardCreateRequest carries fromAi', () {
    final request = buildWizardCreateRequest(
      _complete().copyWith(fromAi: true),
      idempotencyKey: 'k',
      saveAsDraft: false,
      hasGrid: false,
      cardUsable: true,
      mobileMoneyUsable: false,
      now: DateTime(2026, 12, 11),
    );
    expect(request.fromAi, isTrue);
    expect(
      TripWizardData.fromJson(
        _complete().copyWith(fromAi: true).toJson(),
      ).fromAi,
      isTrue,
    );
  });
}
