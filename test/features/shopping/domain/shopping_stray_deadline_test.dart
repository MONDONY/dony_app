import 'package:dony/features/shopping/domain/shopping_stray_deadline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final arrival = DateTime(2026, 12, 20, 15, 30);

  ShoppingStrayDeadline at(DateTime now, {int days = 30, DateTime? from}) =>
      shoppingStrayDeadline(
        arrivalAt: from ?? arrival,
        pickupDays: days,
        now: now,
      );

  test('le jour de l\'arrivée : tout le délai reste', () {
    final d = at(DateTime(2026, 12, 20, 23, 59));
    expect(d.daysLeft, 30);
    expect(d.expired, isFalse);
    expect(d.deadline, DateTime(2027, 1, 19));
  });

  test('décompte en jours calendaires depuis l\'arrivée', () {
    expect(at(DateTime(2026, 12, 21)).daysLeft, 29);
    expect(at(DateTime(2027, 1, 18)).daysLeft, 1);
    // Heure sans effet : seul le jour compte.
    expect(at(DateTime(2027, 1, 18, 0, 1)).daysLeft, 1);
    expect(at(DateTime(2027, 1, 18, 23, 59)).daysLeft, 1);
  });

  test('dernier jour : il reste 0 jour, le délai est écoulé', () {
    final d = at(DateTime(2027, 1, 19));
    expect(d.daysLeft, 0);
    expect(d.expired, isTrue);
  });

  test('jamais négatif une fois le délai dépassé', () {
    final d = at(DateTime(2027, 3));
    expect(d.daysLeft, 0);
    expect(d.expired, isTrue);
  });

  test(
    'arrivée dans le futur (horloge en retard) : jamais plus que le délai',
    () {
      expect(at(DateTime(2026, 12, 10)).daysLeft, 30);
    },
  );

  test('suit le réglage du back', () {
    expect(at(DateTime(2026, 12, 22), days: 14).daysLeft, 12);
    expect(at(DateTime(2026, 12, 22), days: 14).deadline, DateTime(2027, 1, 3));
    expect(at(DateTime(2026, 12, 22), days: 1).expired, isTrue);
  });

  test(
    'réglage du back négatif ou nul : délai écoulé, jamais d\'exception',
    () {
      for (final days in [-3, -1, 0]) {
        final d = at(DateTime(2026, 12, 20), days: days);
        expect(d.daysLeft, 0, reason: '$days');
        expect(d.expired, isTrue, reason: '$days');
        expect(d.deadline, DateTime(2026, 12, 20), reason: '$days');
      }
    },
  );

  test('changement d\'heure : pas de jour perdu', () {
    // 25/03 -> 31/03/2027 traverse le passage à l'heure d'été en Europe.
    final d = shoppingStrayDeadline(
      arrivalAt: DateTime(2027, 3, 20),
      pickupDays: 30,
      now: DateTime(2027, 4),
    );
    expect(d.daysLeft, 18);
  });
}
