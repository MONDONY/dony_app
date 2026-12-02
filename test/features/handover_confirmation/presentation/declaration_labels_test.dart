import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/l10n/l10n.dart';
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

  group('résumé du colis dans la langue de l app (D-5)', () {
    final fr = lookupAppLocalizations(AppL10n.fr);
    final en = lookupAppLocalizations(AppL10n.en);

    test('catégories connues traduites, poids à la langue', () {
      const raw = 'Vêtements & tissus, Chaussures · 2.5 kg';
      expect(
        localizedParcelSummary(en, raw),
        'Clothing & fabrics, Shoes · 2.5 kg',
      );
      expect(
        localizedParcelSummary(fr, raw),
        'Vêtements & tissus, Chaussures · 2,5 kg',
      );
      expect(
        localizedParcelSummary(en, 'Documents & administratif · 5 kg'),
        'Documents & paperwork · 5 kg',
      );
    });

    test('catégorie libre gardée telle quelle', () {
      expect(
        localizedParcelSummary(en, 'Pagnes wax, Livres · 3 kg'),
        'Pagnes wax, Books · 3 kg',
      );
    });

    test('contenu seul ou poids seul', () {
      expect(
        localizedParcelSummary(en, 'Documents & administratif'),
        'Documents & paperwork',
      );
      expect(localizedParcelSummary(fr, '1.5 kg'), '1,5 kg');
      expect(localizedParcelSummary(en, '   '), '');
    });

    test('format inattendu rendu tel quel, jamais vidé', () {
      expect(localizedParcelSummary(en, 'Colis · lourd'), 'Colis · lourd');
    });

    test('déjà traduit : inchangé', () {
      expect(
        localizedParcelSummary(en, 'Clothing & fabrics · 5 kg'),
        'Clothing & fabrics · 5 kg',
      );
    });
  });
}
