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
}
