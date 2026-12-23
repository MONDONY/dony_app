import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_departures_test_helpers.dart';

class _MockHive extends Mock implements HiveService {}

class _MockBox extends Mock implements Box<dynamic> {}

/// Dernière ville de livraison, gardée sur le téléphone.
void main() {
  late _MockHive hive;
  late Map<Object?, Object?> stored;

  setUp(() {
    hive = _MockHive();
    final box = _MockBox();
    stored = {};
    when(() => hive.userPrefs).thenReturn(box);
    when(
      () => box.get(any<dynamic>()),
    ).thenAnswer((i) => stored[i.positionalArguments.first]);
    when(() => box.put(any<dynamic>(), any<dynamic>())).thenAnswer((i) async {
      stored[i.positionalArguments[0]] = i.positionalArguments[1];
    });
    when(() => box.delete(any<dynamic>())).thenAnswer((i) async {
      stored.remove(i.positionalArguments.first);
    });
  });

  test('retrouvée au lancement suivant, oubliée à la déconnexion', () {
    ShoppingDestinationMemory(hive: hive).remember(abidjan);
    final next = ShoppingDestinationMemory(hive: hive);
    expect(next.last, abidjan);
    next.reset();
    expect(next.last, isNull);
    expect(ShoppingDestinationMemory(hive: hive).last, isNull);
  });

  test('ville affichée sans être choisie : pour la session seulement', () {
    final memory = ShoppingDestinationMemory(hive: hive)..use(abidjan);
    expect(memory.last, abidjan);
    expect(ShoppingDestinationMemory(hive: hive).last, isNull);
  });

  test('stockage en panne : la session suffit, rien ne lève', () {
    when(() => hive.userPrefs).thenThrow(HiveError('fermé'));
    final memory = ShoppingDestinationMemory(hive: hive);
    expect(memory.last, isNull);
    memory.remember(dakar);
    expect(memory.last, dakar);
    memory.reset();
    expect(memory.last, isNull);
  });
}
