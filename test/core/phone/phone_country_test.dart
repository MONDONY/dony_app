import 'package:dony/core/phone/phone_country.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('kPhoneCountries', () {
    test('couvre tout le catalogue pays, plus la RD Congo', () {
      expect(kPhoneCountries.length, greaterThanOrEqualTo(38));
      expect(
        kPhoneCountries.map((c) => c.dialCode),
        containsAll(<String>['+33', '+44', '+225', '+32', '+39', '+351']),
      );
    });

    test('la France est le choix par défaut du sélecteur', () {
      // Elle n'ouvre plus la liste, qui suit l'ordre du catalogue par zone,
      // mais reste le pays présélectionné : c'est le départ le plus fréquent.
      expect(kDefaultPhoneCountry.dialCode, '+33');
      expect(kDefaultPhoneCountry.code, 'FR');
    });

    test('le Canada et les États-Unis partagent un indicatif', () {
      // D'où l'identification par code ISO plutôt que par indicatif.
      final plusUn = kPhoneCountries.where((c) => c.dialCode == '+1');
      expect(plusUn.map((c) => c.code).toSet(), {'CA', 'US'});
    });

    test('phoneCountryFor retrouve un pays par son indicatif', () {
      expect(phoneCountryFor('+225')?.name, 'Côte d\'Ivoire');
      expect(phoneCountryFor('+33')?.name, 'France');
      expect(phoneCountryFor('+999'), isNull);
    });

    test('phoneCountryForCode retrouve un pays par son code ISO', () {
      expect(phoneCountryForCode('CI')?.dialCode, '+225');
      expect(phoneCountryForCode('ci')?.dialCode, '+225');
      expect(phoneCountryForCode('ZZ'), isNull);
    });

    test('chaque pays porte un exemple de saisie non vide', () {
      for (final country in kPhoneCountries) {
        expect(country.hint, isNotEmpty, reason: country.name);
      }
    });
  });

  group('toE164', () {
    test('France : le zéro initial est un préfixe interurbain, il saute', () {
      expect(toE164('+33', '0612345678'), '+33612345678');
    });

    test('France : un numéro déjà sans zéro est inchangé', () {
      expect(toE164('+33', '612345678'), '+33612345678');
    });

    test('Royaume-Uni : le zéro initial saute aussi', () {
      expect(toE164('+44', '07911123456'), '+447911123456');
    });

    test('RD Congo : le zéro initial saute aussi', () {
      expect(toE164('+243', '0812345678'), '+243812345678');
    });

    test('Côte d\'Ivoire : le zéro fait partie du numéro, il reste', () {
      // Depuis le passage à dix chiffres (2021) les numéros ivoiriens
      // commencent par 01, 05, 07, 25 ou 27 — le zéro est significatif.
      expect(toE164('+225', '0712345678'), '+2250712345678');
    });

    test('Sénégal : numéro sans zéro, rien n\'est retiré', () {
      expect(toE164('+221', '771234567'), '+221771234567');
    });

    test('Cameroun : numéro sans zéro, rien n\'est retiré', () {
      expect(toE164('+237', '671234567'), '+237671234567');
    });

    test('Gabon : le zéro fait partie du numéro, il reste', () {
      expect(toE164('+241', '06031234'), '+24106031234');
    });

    test('Congo : le zéro fait partie du numéro, il reste', () {
      expect(toE164('+242', '061234567'), '+242061234567');
    });

    test('espaces, points et tirets de saisie sont ignorés', () {
      expect(toE164('+225', '07 12 34 56 78'), '+2250712345678');
      expect(toE164('+33', '06-12.34 56 78'), '+33612345678');
    });

    test('un indicatif inconnu ne retire jamais le zéro', () {
      // Prudence : sans métadonnée, supprimer un chiffre est le choix qui
      // fabrique un faux numéro. On préfère transmettre la saisie telle quelle.
      expect(toE164('+999', '0123456'), '+9990123456');
    });

    test('un indicatif déjà présent dans la saisie n\'est pas doublé', () {
      expect(toE164('+225', '+2250712345678'), '+2250712345678');
      expect(toE164('+33', '+33612345678'), '+33612345678');
    });

    test('un préfixe international 00 est traité comme un plus', () {
      expect(toE164('+225', '002250712345678'), '+2250712345678');
      expect(toE164('+33', '0033612345678'), '+33612345678');
    });

    group('plan nord-américain (+1)', () {
      test(
        'numéro à 10 chiffres : inchangé, pour les États-Unis et le Canada',
        () {
          expect(toE164('+1', '7135550100'), '+17135550100');
          expect(toE164('+1', '5145550123'), '+15145550123');
        },
      );

      test('le « 1 » d\'appel national tapé en tête est retiré', () {
        expect(toE164('+1', '1 713 555 0100'), '+17135550100');
        expect(toE164('+1', '1-514-555-0123'), '+15145550123');
      });

      test('un numéro collé avec +1, devenu chiffres seuls par la saisie, '
          'n\'est pas doublé', () {
        // `digitsOnly` retire le « + » : « +1 (713) 555-0100 » arrive ici en
        // « 17135550100 ». Avant le correctif : +117135550100.
        expect(toE164('+1', '17135550100'), '+17135550100');
      });

      test('parenthèses, espaces, points et tirets sont ignorés', () {
        expect(toE164('+1', '(713) 555-0100'), '+17135550100');
        expect(toE164('+1', '1 (713) 555.0100'), '+17135550100');
      });

      test('un numéro déjà international est repris tel quel', () {
        expect(toE164('+1', '+1 (713) 555-0100'), '+17135550100');
        expect(toE164('+1', '0017135550100'), '+17135550100');
      });

      test('un numéro trop court ou trop long n\'est pas amputé', () {
        // Seul un 11e chiffre « 1 » est un indicatif ; le reste est fautif et
        // doit rester lisible dans l'erreur plutôt qu'être arrangé.
        expect(toE164('+1', '713555010'), '+1713555010');
        expect(toE164('+1', '271355501000'), '+1271355501000');
        expect(toE164('+1', '27135550100'), '+127135550100');
      });

      test('les autres indicatifs ne perdent jamais un « 1 » initial', () {
        expect(toE164('+33', '1234567890'), '+331234567890');
        expect(toE164('+221', '17135550100'), '+22117135550100');
        expect(toE164('+44', '17135550100'), '+4417135550100');
      });
    });

    test('un seul zéro est retiré, jamais deux', () {
      // « 00 » suivi d'autre chose que l'indicatif choisi n'est pas un préfixe
      // international : la saisie est fautive. Elle reste reconnaissable dans
      // les journaux plutôt que d'être silencieusement amputée de deux chiffres.
      expect(toE164('+44', '007911123456'), '+4407911123456');
    });
  });
}
