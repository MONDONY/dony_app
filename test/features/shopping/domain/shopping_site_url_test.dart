import 'package:dony/features/shopping/domain/shopping_site_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseShoppingSiteUrl : liens acceptés', () {
    test('sans schéma : https ajouté', () {
      expect(
        parseShoppingSiteUrl('zara.com/fr'),
        Uri.parse('https://zara.com/fr'),
      );
      expect(
        parseShoppingSiteUrl('www.amazon.fr'),
        Uri.parse('https://www.amazon.fr'),
      );
    });

    test('espaces de bord ignorés', () {
      expect(
        parseShoppingSiteUrl('  https://www.zara.com/fr/  '),
        Uri.parse('https://www.zara.com/fr/'),
      );
    });

    test('https explicite, schéma en majuscules', () {
      expect(
        parseShoppingSiteUrl('HTTPS://www.Zara.com/fr/'),
        Uri.parse('https://www.zara.com/fr/'),
      );
    });

    test('chemin et paramètres gardés', () {
      final url = parseShoppingSiteUrl(
        'https://www.asos.com/fr/robe/prd/123?clr=noir&size=38',
      );
      expect(url, isNotNull);
      expect(url!.path, '/fr/robe/prd/123');
      expect(url.queryParameters, {'clr': 'noir', 'size': '38'});
    });

    test('port explicite accepté, avec ou sans schéma', () {
      expect(
        parseShoppingSiteUrl('https://shop.example.com:8443/panier'),
        Uri.parse('https://shop.example.com:8443/panier'),
      );
      expect(
        parseShoppingSiteUrl('shop.example.com:8443/panier'),
        Uri.parse('https://shop.example.com:8443/panier'),
      );
    });

    test('lien sans schéma commençant par //', () {
      expect(
        parseShoppingSiteUrl('//www.zalando.fr/'),
        Uri.parse('https://www.zalando.fr/'),
      );
    });

    test('500 caractères : accepté', () {
      const base = 'https://www.zara.com/';
      final link = base + 'a' * (500 - base.length);
      expect(link.length, 500);
      expect(parseShoppingSiteUrl(link), isNotNull);
    });
  });

  group('parseShoppingSiteUrl : liens refusés', () {
    for (final input in [
      '',
      '   ',
      'http://x.com',
      'HTTP://www.zara.com/fr/',
      'javascript:alert(1)',
      'JavaScript:alert(document.cookie)',
      'data:text/html,<script>alert(1)</script>',
      'intent://scan/#Intent;scheme=zxing;end',
      'mailto:contact@zara.com',
      'tel:+33600000000',
      'file:///etc/passwd',
      'ftp://zara.com/',
      'market://details?id=com.zara',
      'https://',
      'https:///chemin',
      'https://u:p@x.com',
      'https://user@x.com/',
      'u:p@x.com',
      'https://www.zara.com/fr/robe #taille',
      'www.zara.com/fr/ robe',
      'https://www.zara.com/fr/\trobe',
      'https://www.zara.com/fr/\nrobe',
      'https://www.zara.com/fr/\u0000',
      'https://www.zara.com/fr/#panier',
      'https://www.zara.com\\@evil.com/',
      'localhost',
      'https://localhost:8080/',
      'a',
      'https://a/',
      'https://192.168.1.1/',
      '10.0.0.1',
      'https://127.1/',
      'https://[::1]/',
      'https://.zara.com/',
      'https://zara..com/',
      'https://zara.com./',
      'https://zara.com:99999/',
      'zara',
    ]) {
      test('« ${input.replaceAll('\n', r'\n').replaceAll('\t', r'\t')} »', () {
        expect(parseShoppingSiteUrl(input), isNull);
      });
    }

    test('501 caractères : refusé', () {
      const base = 'https://www.zara.com/';
      final link = base + 'a' * (501 - base.length);
      expect(link.length, 501);
      expect(parseShoppingSiteUrl(link), isNull);
    });

    test('sans schéma : la limite compte le https ajouté', () {
      final link = 'www.zara.com/${'a' * (500 - 'www.zara.com/'.length)}';
      expect(link.length, 500);
      expect(parseShoppingSiteUrl(link), isNull);
    });
  });

  group('parseShoppingSiteUrl : cas de la relecture', () {
    test(
      '« :// » dans les paramètres d un lien sans schéma : pas un schéma',
      () {
        expect(
          parseShoppingSiteUrl('zara.com/fr?redirect=https://x.com'),
          Uri.parse('https://zara.com/fr?redirect=https://x.com'),
        );
      },
    );

    test('hôte qui commence comme une boutique : accepté comme autre site', () {
      expect(
        parseShoppingSiteUrl('www.zara.com.evil.io'),
        Uri.parse('https://www.zara.com.evil.io'),
      );
    });

    test('nom de domaine accentué refusé, sa forme xn-- acceptée', () {
      expect(parseShoppingSiteUrl('https://café.fr/'), isNull);
      expect(parseShoppingSiteUrl('boutique.café'), isNull);
      expect(
        parseShoppingSiteUrl('https://xn--caf-dma.fr/'),
        Uri.parse('https://xn--caf-dma.fr/'),
      );
    });

    for (final input in [
      'https:evil.com',
      'https:/evil.com',
      'javascript://https://x.com',
      'https://zara.com:0/',
      'https://@zara.com/',
      'https://zara.com@evil.com/',
    ]) {
      test('« $input » refusé', () {
        expect(parseShoppingSiteUrl(input), isNull);
      });
    }
  });

  group('checkShoppingSiteUrl : la raison du refus', () {
    ShoppingSiteUrlIssue? issueOf(String input) =>
        checkShoppingSiteUrl(input).issue;

    test('lien accepté : adresse, aucune raison', () {
      final check = checkShoppingSiteUrl('zara.com/fr');
      expect(check.url, Uri.parse('https://zara.com/fr'));
      expect(check.issue, isNull);
    });

    test('pas https', () {
      for (final input in [
        'http://www.zara.com/fr/',
        'HTTP://x.com',
        'javascript:alert(1)',
        'javascript://https://x.com',
        'data:text/html,x',
        'intent://scan/#Intent;end',
        'mailto:contact@zara.com',
        'ftp://zara.com/',
      ]) {
        expect(issueOf(input), ShoppingSiteUrlIssue.notHttps, reason: input);
      }
    });

    test('trop long, même déjà en https', () {
      const base = 'https://www.amazon.fr/dp/B0?';
      final link = base + 'x' * (501 - base.length);
      expect(issueOf(link), ShoppingSiteUrlIssue.tooLong);
    });

    test('trop long une fois normalisé : les accents s écrivent %XX', () {
      const base = 'https://www.zara.com/';
      final link = '$base${'a' * (498 - base.length - 2)}éé';
      expect(link.length, 498);
      expect(issueOf(link), ShoppingSiteUrlIssue.tooLong);
    });

    test('identifiants ou @ avant l hôte', () {
      for (final input in [
        'https://u:p@x.com',
        'https://user@x.com/',
        'https://@zara.com/',
        'https://zara.com@evil.com/',
        'zara.com@evil.com',
      ]) {
        expect(
          issueOf(input),
          ShoppingSiteUrlIssue.hasCredentials,
          reason: input,
        );
      }
    });

    test('identifiants saisis sans schéma : pas lus comme un schéma', () {
      for (final input in ['user:pass@zara.com', 'u:p@www.zara.com/fr/']) {
        expect(
          issueOf(input),
          ShoppingSiteUrlIssue.hasCredentials,
          reason: input,
        );
      }
      // Un vrai schéma connu reste « pas https ».
      expect(issueOf('mailto:contact@zara.com'), ShoppingSiteUrlIssue.notHttps);
    });

    test('un @ dans les paramètres n est pas un identifiant', () {
      expect(
        parseShoppingSiteUrl('https://www.zara.com/fr/?x=a@b'),
        Uri.parse('https://www.zara.com/fr/?x=a@b'),
      );
    });

    test('@ encodé dans l hôte : pas un site', () {
      expect(parseShoppingSiteUrl('https://zara.com%40evil.com'), isNull);
      expect(
        issueOf('https://zara.com%40evil.com'),
        ShoppingSiteUrlIssue.notAWebsite,
      );
    });

    test('un @ dans le chemin n est pas un identifiant', () {
      expect(
        parseShoppingSiteUrl('https://www.zara.com/fr/@collection'),
        isNotNull,
      );
    });

    test('fragment', () {
      expect(
        issueOf('https://www.zara.com/fr/#panier'),
        ShoppingSiteUrlIssue.hasFragment,
      );
      expect(issueOf('zara.com/fr#'), ShoppingSiteUrlIssue.hasFragment);
    });

    test('espaces : texte de partage collé avec le lien', () {
      for (final input in [
        'Regardez https://www.zara.com/fr/',
        'https://www.zara.com/fr/\trobe',
        'www.zara.com/fr/\nrobe',
      ]) {
        expect(issueOf(input), ShoppingSiteUrlIssue.hasSpaces, reason: input);
      }
    });

    test('pas un site', () {
      for (final input in [
        '',
        'localhost',
        'https://localhost:8080/',
        'https://192.168.1.1/',
        'https://[::1]/',
        'https:evil.com',
        'https://zara.com:0/',
        'https://café.fr/',
        'https://www.zara.com\\@evil.com/',
        'https://www.zara.com/\u0000',
        'zara',
      ]) {
        expect(issueOf(input), ShoppingSiteUrlIssue.notAWebsite, reason: input);
      }
    });
  });
}
