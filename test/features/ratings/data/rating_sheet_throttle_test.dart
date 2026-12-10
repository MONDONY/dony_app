import 'package:dony/features/ratings/data/rating_sheet_throttle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _MockBox extends Mock implements Box<dynamic> {}

void main() {
  late _MockBox box;
  final stored = <String, dynamic>{};
  final t0 = DateTime.utc(2026, 12, 10, 9);

  setUp(() {
    stored.clear();
    box = _MockBox();
    when(
      () => box.get(any()),
    ).thenAnswer((inv) => stored[inv.positionalArguments.first as String]);
    when(() => box.put(any(), any())).thenAnswer((inv) async {
      stored[inv.positionalArguments[0] as String] = inv.positionalArguments[1];
    });
  });

  test('jamais montrée : la feuille peut s\'ouvrir', () {
    expect(RatingSheetThrottle(box).canShow(t0), isTrue);
  });

  test('23 h après le dernier affichage : non', () {
    final throttle = RatingSheetThrottle(box)..markShown(t0);
    expect(throttle.canShow(t0.add(const Duration(hours: 23))), isFalse);
  });

  test('24 h après le dernier affichage : oui', () {
    final throttle = RatingSheetThrottle(box)..markShown(t0);
    expect(throttle.canShow(t0.add(const Duration(hours: 24))), isTrue);
  });

  test('l\'horodatage vit dans user_prefs sous sa clé', () {
    RatingSheetThrottle(box).markShown(t0);
    expect(RatingSheetThrottle.storageKey, 'rating_queue_sheet_shown_at');
    expect(stored[RatingSheetThrottle.storageKey], isNotNull);
    // Nouvelle instance (relance de l'app) : la mémoire tient.
    expect(
      RatingSheetThrottle(box).canShow(t0.add(const Duration(hours: 1))),
      isFalse,
    );
  });

  test('valeur illisible : la feuille peut s\'ouvrir', () {
    stored[RatingSheetThrottle.storageKey] = 'pas une date';
    expect(RatingSheetThrottle(box).canShow(t0), isTrue);
  });

  test('stockage en panne : la feuille ne s\'ouvre pas', () {
    when(() => box.get(any())).thenThrow(StateError('box fermée'));
    expect(RatingSheetThrottle(box).canShow(t0), isFalse);
  });

  test('horodatage dans le futur (horloge changée) : ne bloque pas', () {
    final throttle = RatingSheetThrottle(box)
      ..markShown(t0.add(const Duration(days: 3)));
    expect(throttle.canShow(t0), isTrue);
  });
}
