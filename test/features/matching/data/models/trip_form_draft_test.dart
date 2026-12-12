import 'dart:convert';

import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/models/trip_stops.dart';
import 'package:flutter_test/flutter_test.dart';

const _pickup = AddressData(label: 'Gare de Lyon', lat: 48.84, lng: 2.37);
const _delivery = AddressData(label: 'Plateau', lat: 14.67, lng: -17.43);

final _leg = TripLegDraft(
  arrivalCity: 'Bamako',
  arrivalCountryCode: 'ML',
  departureDate: DateTime(2026, 11, 5),
  departureTime: '08:30',
  deliveryAddress: _delivery,
  availableKg: 10,
  pricePerKg: 4000,
  stops: TripStops.one,
  currency: 'XOF',
  acceptedPaymentMethods: const ['CASH'],
);

TripFormDraft _full({DateTime? handoverDeadline}) => TripFormDraft(
  step: 2,
  currency: 'EUR',
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  departureDate: DateTime(2026, 11, 2),
  departureTime: '10:15',
  arrivalTime: '06:00',
  arrivalDayOffset: 1,
  handoverDeadline: handoverDeadline ?? DateTime(2026, 11),
  handoverLeadDays: 1,
  transportMode: 'PLANE',
  stops: TripStops.direct,
  pickupAddress: _pickup,
  deliveryAddress: _delivery,
  availableKg: 23,
  capacityUnit: 'SUITCASE_23KG',
  pricingMode: 'KG',
  priceOption: 4,
  customPrice: 9,
  customPriceText: '9',
  acceptedContent: const ['Vêtements'],
  customAccepted: const ['Épices'],
  refusedTypes: const ['Liquides'],
  description: 'Valise rigide',
  cashEnabled: true,
  cardEnabled: false,
  mobileMoneyEnabled: true,
  negotiable: true,
  legs: [_leg],
);

Map<String, dynamic> _viaJson(TripFormDraft d) =>
    jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>;

void main() {
  final now = DateTime(2026, 10, 13);

  test('aller-retour JSON : tous les champs, étapes comprises', () {
    final back = TripFormDraft.fromJson(_viaJson(_full()), now: now);
    expect(back, _full());
    expect(back.legs.single.arrivalCity, 'Bamako');
    expect(back.legs.single.deliveryAddress, _delivery);
    expect(back.pickupAddress, _pickup);
  });

  test('brouillon vide : défauts du formulaire vierge', () {
    final back = TripFormDraft.fromJson(const {}, now: now);
    expect(back.step, 0);
    expect(back.priceOption, -1);
    expect(back.kgPriceEnabled, isTrue);
    expect(back.cardEnabled, isTrue);
    expect(back.legs, isEmpty);
    expect(back, const TripFormDraft());
  });

  test('départ passé : date, date limite et étapes retirées, étape 0', () {
    final back = TripFormDraft.fromJson(
      _viaJson(_full()),
      now: DateTime(2026, 12),
    );
    expect(back.departureDate, isNull);
    expect(back.handoverDeadline, isNull);
    expect(back.legs, isEmpty);
    expect(back.step, 0);
    expect(back.departureCity, 'Paris');
  });

  test('lecture tolérante : valeurs illisibles écartées', () {
    final back = TripFormDraft.fromJson(const {
      'step': -3,
      'departureTime': '10h',
      'arrivalDayOffset': 7,
      'pickupAddress': {'label': 'sans coordonnées'},
      'deliveryAddress': 'texte',
      'legs': [
        {'arrivalCity': 'X'},
        'pas une étape',
      ],
      'acceptedContent': ['A', 2],
    }, now: now);
    expect(back.step, 0);
    expect(back.departureTime, isNull);
    expect(back.arrivalDayOffset, 2);
    expect(back.pickupAddress, isNull);
    expect(back.deliveryAddress, isNull);
    expect(back.legs, isEmpty);
    expect(back.acceptedContent, ['A']);
  });

  test('date limite avec heure : aller-retour du jour et de l\'heure', () {
    final draft = _full(handoverDeadline: DateTime(2026, 11, 1, 18, 30));
    final json = _viaJson(draft);
    expect(json['handoverDeadline'], '2026-11-01T18:30:00');
    final back = TripFormDraft.fromJson(json, now: now);
    expect(back.handoverDeadline, DateTime(2026, 11, 1, 18, 30));
  });

  test('ancien brouillon (jour seul) : relu à minuit', () {
    final json = _viaJson(_full())..['handoverDeadline'] = '2026-11-01';
    final back = TripFormDraft.fromJson(json, now: now);
    expect(back.handoverDeadline, DateTime(2026, 11));
  });

  test('étape sans moyens de paiement mémorisés : null conservé', () {
    final json = _viaJson(_full());
    (json['legs'] as List).first['acceptedPaymentMethods'] = null;
    final back = TripFormDraft.fromJson(json, now: now);
    expect(back.legs.single.acceptedPaymentMethods, isNull);
  });

  test('récurrence : relue telle quelle, éteinte par défaut', () {
    const draft = TripFormDraft(
      recurrenceEnabled: true,
      recurrenceFrequency: 'weekly',
    );
    final back = TripFormDraft.fromJson(
      jsonDecode(jsonEncode(draft.toJson())) as Map<String, dynamic>,
    );
    expect(back.recurrenceEnabled, isTrue);
    expect(back.recurrenceFrequency, 'weekly');
    final old = TripFormDraft.fromJson(const {});
    expect(old.recurrenceEnabled, isFalse);
    expect(old.recurrenceFrequency, isNull);
  });

  test('draft step clamped 0..8 for wizard and 0..2 otherwise', () {
    expect(TripFormDraft.fromJson(const {'step': 4}, now: now).step, 2);
    expect(TripFormDraft.fromJson(const {'step': 9}, now: now).step, 2);
    final wizard = TripFormDraft.fromJson(const {
      'step': 4,
      'wizard': true,
      'wizardVersion': 2,
      'wizardData': {'departureCity': 'Paris'},
    }, now: now);
    expect(wizard.wizard, isTrue);
    expect(wizard.legacyWizardSteps, isFalse);
    expect(wizard.step, 4);
    expect(wizard.wizardData, {'departureCity': 'Paris'});
    expect(
      TripFormDraft.fromJson(const {
        'step': 12,
        'wizard': true,
        'wizardVersion': 2,
      }, now: now).step,
      8,
    );
    expect(
      TripFormDraft.fromJson(const {
        'step': -1,
        'wizard': true,
        'wizardVersion': 2,
      }, now: now).step,
      0,
    );
  });

  group('brouillon du parcours en six écrans (avant la version 2)', () {
    test('each old screen maps to the same place in nine screens', () {
      // Ancien index → nouvel index : trajet, départ, lieux → adresse de
      // départ, kilos et prix → kilos, contenu, récapitulatif.
      const expected = {0: 0, 1: 1, 2: 2, 3: 4, 4: 7, 5: 8};
      for (final e in expected.entries) {
        final old = TripFormDraft.fromJson({
          'step': e.key,
          'wizard': true,
          'wizardData': const {'departureCity': 'Paris'},
        }, now: now);
        expect(old.step, e.value, reason: 'ancien écran ${e.key}');
        expect(old.legacyWizardSteps, isTrue);
        expect(
          TripFormDraft.resumeStepOf({'step': e.key, 'wizard': true}),
          e.value,
        );
      }
    });

    test('out of range old steps stay within the old screens', () {
      expect(
        TripFormDraft.fromJson(const {
          'step': 9,
          'wizard': true,
        }, now: now).step,
        8,
      );
      expect(
        TripFormDraft.fromJson(const {
          'step': -3,
          'wizard': true,
        }, now: now).step,
        0,
      );
      expect(TripFormDraft.resumeStepOf(const {'wizard': true}), 0);
    });

    test('an old version number is read as six screens', () {
      expect(
        TripFormDraft.fromJson(const {
          'step': 3,
          'wizard': true,
          'wizardVersion': 1,
        }, now: now).step,
        4,
      );
    });

    test('saved again, it takes the current numbering', () {
      final old = TripFormDraft.fromJson(const {
        'step': 4,
        'wizard': true,
        'wizardData': {'departureCity': 'Paris'},
      }, now: now);
      final json = _viaJson(old);
      expect(json['wizardVersion'], 2);
      expect(json['step'], 7);
      final back = TripFormDraft.fromJson(json, now: now);
      expect(back.step, 7);
      expect(back.legacyWizardSteps, isFalse);
    });

    test('a past departure still reopens the date screen', () {
      final back = TripFormDraft.fromJson({
        ..._viaJson(_full()),
        'step': 5,
        'wizard': true,
        'wizardData': const {'departureDate': '2026-11-02T00:00:00.000'},
      }, now: DateTime(2026, 12));
      expect(back.step, 1);
      expect(back.legacyWizardSteps, isTrue);
    });
  });

  test('a step or version of another type is ignored, never a crash', () {
    // Étape illisible : 0, pour l'ancien formulaire comme pour le parcours.
    expect(TripFormDraft.fromJson(const {'step': 'deux'}, now: now).step, 0);
    expect(TripFormDraft.resumeStepOf(const {'step': '2'}), 0);
    expect(
      TripFormDraft.fromJson(const {
        'step': true,
        'wizard': true,
        'wizardVersion': 2,
      }, now: now).step,
      0,
    );
    // Version illisible : lue comme absente, donc six écrans (3 → 4).
    final oddVersion = TripFormDraft.fromJson(const {
      'step': 3,
      'wizard': true,
      'wizardVersion': '2',
    }, now: now);
    expect(oddVersion.step, 4);
    expect(oddVersion.legacyWizardSteps, isTrue);
    expect(
      TripFormDraft.resumeStepOf(const {
        'step': 3,
        'wizard': true,
        'wizardVersion': [2],
      }),
      4,
    );
    // Une version en nombre décimal reste lue.
    expect(
      TripFormDraft.fromJson(const {
        'step': 3,
        'wizard': true,
        'wizardVersion': 2.0,
      }, now: now).step,
      3,
    );
  });

  test('resumeStepOf leaves the old form and package drafts as saved', () {
    expect(TripFormDraft.resumeStepOf(const {'step': 2}), 2);
    expect(TripFormDraft.resumeStepOf(const {'step': 1}), 1);
    expect(TripFormDraft.resumeStepOf(const {}), 0);
    expect(
      TripFormDraft.resumeStepOf(const {
        'step': 6,
        'wizard': true,
        'wizardVersion': 2,
      }),
      6,
    );
  });

  test('classicFormStep: where the old form reopens a wizard draft', () {
    // Trajet et départ → Trajet ; adresses et kilos → Lieux et capacité ;
    // prix, articles, contenu et récapitulatif → Prix et conditions.
    const expected = [0, 0, 1, 1, 1, 2, 2, 2, 2];
    for (var i = 0; i < expected.length; i++) {
      expect(
        TripFormDraft(step: i, wizard: true).classicFormStep,
        expected[i],
        reason: 'écran ${i + 1}',
      );
    }
    expect(const TripFormDraft(step: 1).classicFormStep, 1);
  });

  test('wizard keys written only for a wizard draft', () {
    expect(_full().toJson().containsKey('wizard'), isFalse);
    expect(_full().toJson().containsKey('wizardData'), isFalse);
    expect(_full().toJson().containsKey('wizardVersion'), isFalse);
    const wizard = TripFormDraft(
      step: 3,
      wizard: true,
      wizardData: {'departureCity': 'Paris'},
    );
    expect(wizard.toJson()['wizardVersion'], 2);
    final back = TripFormDraft.fromJson(_viaJson(wizard), now: now);
    expect(back.wizard, isTrue);
    expect(back.legacyWizardSteps, isFalse);
    expect(back.step, 3);
    expect(back.wizardData, {'departureCity': 'Paris'});
    expect(back, wizard);
  });

  test('wizard draft with a past departure: dates cleared, screen 2', () {
    final json = {
      ..._viaJson(_full()),
      'step': 5,
      'wizard': true,
      'wizardData': {
        'departureCity': 'Paris',
        'departureDate': '2026-11-02T00:00:00.000',
        'handoverDeadline': '2026-11-01T18:00:00.000',
        'handoverEdited': true,
      },
    };
    final back = TripFormDraft.fromJson(json, now: DateTime(2026, 12));
    expect(back.step, 1);
    expect(back.wizardData?['departureCity'], 'Paris');
    expect(back.wizardData?['departureDate'], isNull);
    expect(back.wizardData?['handoverDeadline'], isNull);
    expect(back.wizardData?['handoverEdited'], isFalse);
  });

  test('wizard flag without readable data keeps no data', () {
    final back = TripFormDraft.fromJson(const {
      'wizard': true,
      'wizardData': 'texte',
    }, now: now);
    expect(back.wizard, isTrue);
    expect(back.wizardData, isNull);
  });
}
