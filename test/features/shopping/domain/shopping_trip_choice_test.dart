import 'dart:convert';

import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_departures_test_helpers.dart';

/// Ville de livraison et voyageur choisis sur l'accueil Shopping.
void main() {
  group('ShoppingDestination.fromProfile', () {
    test('ville du profil hors du pays de départ', () {
      expect(
        ShoppingDestination.fromProfile(city: ' Abidjan ', country: 'ci'),
        abidjan,
      );
    });

    test('diaspora en France, pays ou ville inconnus : à choisir', () {
      expect(
        ShoppingDestination.fromProfile(city: 'Paris', country: 'FR'),
        isNull,
      );
      expect(ShoppingDestination.fromProfile(city: 'Abidjan'), isNull);
      expect(ShoppingDestination.fromProfile(city: ' ', country: 'CI'), isNull);
      expect(ShoppingDestination.fromProfile(), isNull);
    });

    test('valeur gardée illisible : écartée', () {
      expect(ShoppingDestination.fromJsonOrNull('Abidjan'), isNull);
      expect(ShoppingDestination.fromJsonOrNull({'city': ''}), isNull);
      expect(
        ShoppingDestination.fromJsonOrNull({'city': 'Abidjan', 'country': 3}),
        const ShoppingDestination(city: 'Abidjan'),
      );
    });
  });

  group('timingOf', () {
    final choice = ShoppingTripChoice.of(moussa(), abidjan);

    test('à temps jusqu au dernier jour compris, trop tard le lendemain', () {
      ShoppingShopTiming? on(DateTime day) =>
          choice.timingOf('zara', today: day);

      expect(
        on(DateTime.utc(2026, 12, 22)),
        ShoppingShopOnTime(DateTime(2026, 12, 27)),
      );
      expect(
        on(DateTime.utc(2026, 12, 27, 23)),
        ShoppingShopOnTime(DateTime(2026, 12, 27)),
      );
      expect(on(DateTime.utc(2026, 12, 28)), const ShoppingShopLate());
    });

    test('boutique en retard, autre site, boutique inconnue', () {
      final today = DateTime.utc(2026, 12, 22);
      expect(choice.timingOf('shein', today: today), const ShoppingShopLate());
      expect(choice.timingOf(null, today: today), const ShoppingShopLate());
      expect(choice.timingOf('neuve', today: today), isNull);
      expect(
        ShoppingTripChoice.of(fanta(), abidjan).timingOf(null, today: today),
        ShoppingShopOnTime(DateTime(2026, 12, 23)),
      );
    });
  });

  test('gardé puis relu à l identique', () {
    final choice = ShoppingTripChoice.of(moussa(), abidjan);
    final raw = jsonDecode(jsonEncode(choice.toJson()));
    expect(ShoppingTripChoice.fromJsonOrNull(raw), choice);
  });

  test('champ obligatoire absent : rien', () {
    final json = ShoppingTripChoice.of(moussa(), abidjan).toJson();
    for (final key in ['tripId', 'departure', 'destination']) {
      expect(
        ShoppingTripChoice.fromJsonOrNull({...json}..remove(key)),
        isNull,
        reason: key,
      );
    }
    expect(ShoppingTripChoice.fromJsonOrNull(null), isNull);
  });

  test('ni le prénom ni la ville dans un journal', () {
    final text = '${ShoppingTripChoice.of(moussa(), abidjan)} ${moussa()}';
    expect(text, isNot(contains('Moussa')));
    expect(text, isNot(contains('Abidjan')));
  });
}
