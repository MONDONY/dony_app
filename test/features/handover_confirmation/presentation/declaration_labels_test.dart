import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('date_locale_et_heure', () {
    final utc = DateTime.utc(2026, 11, 28, 16, 40);
    expect(formatDeclarationMoment('fr', utc), contains('28 nov.'));
    expect(formatDeclarationMoment('en', utc), contains('Nov 28'));
    expect(formatDeclarationDay('fr', utc), '28 nov.');
  });

  test('jour calendaire jamais décalé', () {
    expect(formatDeclarationDay('fr', DateTime(2026, 12, 3)), '3 déc.');
    expect(formatDeclarationDay('en', DateTime(2026, 12, 3)), 'Dec 3');
  });

  test('jour en toutes lettres pour une fin de phrase', () {
    expect(formatDeclarationLongDay('fr', DateTime(2026, 12, 3)), '3 décembre');
    expect(formatDeclarationLongDay('en', DateTime(2026, 12, 3)), 'December 3');
  });

  test('elision_voyelles', () {
    expect(elidesFrenchDe('Awa'), isTrue);
    expect(elidesFrenchDe('Élodie'), isTrue);
    expect(elidesFrenchDe(' ousmane'), isTrue);
    expect(elidesFrenchDe('Moussa'), isFalse);
    expect(elidesFrenchDe(''), isFalse);
  });

  test('heures_restantes_jamais_negatives', () {
    final now = DateTime.utc(2026, 11, 28, 12);
    expect(
      autoConfirmHoursLeft(
        now.add(const Duration(hours: 47, minutes: 20)),
        now,
      ),
      47,
    );
    expect(autoConfirmHoursLeft(now.add(const Duration(minutes: 20)), now), 0);
    expect(
      autoConfirmHoursLeft(now.subtract(const Duration(hours: 3)), now),
      0,
    );
  });
}
