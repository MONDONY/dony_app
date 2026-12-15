import 'package:dony/features/shopping/domain/shopping_product_link.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lien réel d'un article (C1, lot 2c) : l'adresse ouverte, variante
/// comprise, sans paramètres de suivi ni de session, sans fragment.
void main() {
  String? link(String u) => shoppingProductLink(Uri.parse(u))?.toString();

  test(
    'keeps the variant and drops tracking params',
    () => expect(
      link(
        'https://www.zara.com/fr/fr/robe-midi-p02731.html?v1=364177&utm_source=ig&gclid=1&fbclid=2#avis',
      ),
      'https://www.zara.com/fr/fr/robe-midi-p02731.html?v1=364177',
    ),
  );

  test(
    'keeps Amazon th and psc and drops the ref segment',
    () => expect(
      link(
        'https://www.amazon.fr/Robe/dp/B0C1XYZ/ref=sr_1_3?th=1&psc=1&qid=17&sr=8-3&pd_rd_w=a&keywords=robe',
      ),
      'https://www.amazon.fr/Robe/dp/B0C1XYZ?th=1&psc=1',
    ),
  );

  test(
    'drops Shein src_ params',
    () => expect(
      link(
        'https://fr.shein.com/Robe-p-12345.html?src_identifier=a&src_module=b&mallCode=1',
      ),
      'https://fr.shein.com/Robe-p-12345.html?mallCode=1',
    ),
  );

  test(
    'drops session params and ;jsessionid',
    () => expect(
      link('https://exemple.fr/p/1;jsessionid=AB12?sid=9&color=red&token=x'),
      'https://exemple.fr/p/1?color=red',
    ),
  );

  test(
    'prefix match ignores case',
    () => expect(
      link('https://exemple.fr/p?UTM_Source=x&AFF_id=2&size=M'),
      'https://exemple.fr/p?size=M',
    ),
  );

  test(
    'keeps order, duplicates and encoding',
    () => expect(
      link('https://exemple.fr/p?size=M&size=L&q=a%20b'),
      'https://exemple.fr/p?size=M&size=L&q=a%20b',
    ),
  );

  test(
    'no pair left gives no question mark',
    () => expect(
      link('https://exemple.fr/p?utm_source=x'),
      'https://exemple.fr/p',
    ),
  );

  test('refuses http, user info, and over 500 chars after cleaning', () {
    expect(link('http://exemple.fr/p'), isNull);
    expect(link('https://u:p@exemple.fr/p'), isNull);
    expect(link('https://exemple.fr/p?v=${'a' * 480}'), isNull);
  });

  test('an encoded tracking name is still dropped, other params kept '
      'byte for byte', () {
    expect(
      link('https://exemple.fr/p?utm%5Fsource=x&Color=Bleu%2FNoir&ref=1'),
      'https://exemple.fr/p?Color=Bleu%2FNoir',
    );
    // Tout paramètre de chemin `;nom=valeur` part, sensible ou non.
    expect(
      link('https://exemple.fr/p;v=2;jsessionid=x/q'),
      'https://exemple.fr/p/q',
    );
  });

  group('sensitive families (fix round 1)', () {
    String? kept(String name) => link('https://exemple.fr/p?$name=x&size=M');

    test('credential, session and contact params are dropped by family', () {
      for (final name in [
        'id_token',
        'refresh_token',
        'api_key',
        'X-Api-Key',
        'jwt',
        'sig',
        'signature',
        'csrf_token',
        'phone',
        'user_email',
        'sessionId',
        'PHPSESSID',
        'my_sid',
        'access-key',
        'otp',
        'user.uid',
        'auth_code',
        'oauth_state',
        'client_secret',
        'Password',
        'tel',
        'xsrf',
      ]) {
        expect(kept(name), 'https://exemple.fr/p?size=M', reason: name);
      }
    });

    test('variant and ordinary params are kept', () {
      for (final name in [
        'size',
        'color',
        'v1',
        'th',
        'psc',
        'mallCode',
        'hotel',
        'stelle',
        'keyword',
        'hotpink',
        'colorCode',
      ]) {
        expect(kept(name), 'https://exemple.fr/p?$name=x&size=M', reason: name);
      }
    });

    test('final wave : cookie, bearer, credential, nonce, hmac families, '
        'pass and ticket segments, account ids and bracketed names', () {
      for (final name in [
        'cookie',
        'session_cookie',
        'bearer',
        'BearerToken',
        'credential',
        'user_credentials',
        'nonce',
        'cnonce',
        'hmac',
        'hmac_sha256',
        'pass',
        'day-pass',
        'ticket',
        'sso_ticket',
        'user_id',
        'customer_id',
        'customerId',
        'client_id',
        'user[sid]',
        'session[id]',
        'a[key]',
      ]) {
        expect(kept(name), 'https://exemple.fr/p?size=M', reason: name);
      }
    });

    test('final wave non-regression : pass and ticket are segments only', () {
      for (final name in [
        'size',
        'color',
        'v1',
        'th',
        'psc',
        'mallCode',
        'passport_cover',
        'compass',
        'tickets_count',
        'id',
        'product_id',
      ]) {
        expect(kept(name), 'https://exemple.fr/p?$name=x&size=M', reason: name);
      }
      // Nom entre crochets ordinaire : gardé (encodé par `Uri.parse`).
      expect(isShoppingSensitiveParam('variant[size]'), isFalse);
    });

    test('a sensitive ;param in a path segment is dropped too', () {
      expect(
        link('https://exemple.fr/p;auth_token=x;v=2/q'),
        'https://exemple.fr/p/q',
      );
    });

    test('isShoppingSensitiveParam reads segments on _ - . [ ] only', () {
      expect(isShoppingSensitiveParam('user_sid'), isTrue);
      expect(isShoppingSensitiveParam('sidebar'), isFalse);
      expect(isShoppingSensitiveParam('keyword'), isFalse);
      expect(isShoppingSensitiveParam('promo-code'), isTrue);
      expect(isShoppingSensitiveParam('mallcode'), isFalse);
      expect(isShoppingSensitiveParam('user[sid]'), isTrue);
      expect(isShoppingSensitiveParam('sidebar[open]'), isFalse);
    });
  });

  test('a raw link over 500 chars that drops under 500 once cleaned is '
      'kept', () {
    final raw = 'https://exemple.fr/p?utm_source=${'a' * 600}&size=M';
    expect(raw.length, greaterThan(500));
    expect(link(raw), 'https://exemple.fr/p?size=M');
  });

  test('an explicit port is kept', () {
    expect(
      link('https://exemple.fr:8443/p?utm_source=x&v=1'),
      'https://exemple.fr:8443/p?v=1',
    );
  });

  group('sensitive values (security hardening)', () {
    String? kept(String pair) => link('https://exemple.fr/p?$pair&size=M');

    test('nested URLs are dropped whatever the param name', () {
      for (final pair in [
        'next=https://evil.example/x?token=1',
        'redirect=http%3A%2F%2Fevil.example',
        'u=HTTPS%3A%2F%2Fx.example%2Fa',
        'back=//evil.example://x',
        'r=httpfoo',
        'x=a%3A%2F%2Fb',
      ]) {
        expect(kept(pair), 'https://exemple.fr/p?size=M', reason: pair);
      }
    });

    test('JWT values are dropped, even encoded', () {
      for (final pair in [
        'x=eyJhbGciOiJIUzI1NiJ9.e30.abc',
        'x=eyJ',
        'x=%65yJhbGciOiJIUzI1NiJ9',
      ]) {
        expect(kept(pair), 'https://exemple.fr/p?size=M', reason: pair);
      }
    });

    test('long mixed tokens are dropped', () {
      const token = 'a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P6'; // 32 caractères
      expect(token.length, 32);
      for (final pair in [
        'x=$token',
        'x=${token}_-.~+/=',
        'x=${'Ab1' * 20}',
        // `+` en base64 : le décodage le change en espace, pas le jeton brut.
        'x=a1B2c3D4e5F6g7H8+i9J0k1L2m3N4o5P6',
      ]) {
        expect(kept(pair), 'https://exemple.fr/p?size=M', reason: pair);
      }
    });

    test('an undecodable value is dropped', () {
      // Octets qui ne forment pas de l'UTF-8 : décodage impossible.
      expect(kept('x=%FF%FE'), 'https://exemple.fr/p?size=M');
      expect(kept('x=%E0%A4'), 'https://exemple.fr/p?size=M');
    });

    test('short variant values stay byte for byte', () {
      for (final pair in [
        'color=noir',
        'size=M',
        'v1=B0ABC12345',
        'th=1',
        'psc=1',
        'sku=1234567890123',
        'v1=364177',
        'color=Bleu%2FNoir',
        'taille=',
        'flag',
        // 31 caractères : sous le seuil.
        'x=a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P',
        // 32 caractères sans chiffre ou sans lettre : pas un jeton.
        'x=${'robe' * 8}',
        'x=${'1' * 32}',
      ]) {
        expect(kept(pair), 'https://exemple.fr/p?$pair&size=M', reason: pair);
      }
    });

    test('isShoppingSensitiveValue on its own', () {
      expect(isShoppingSensitiveValue(''), isFalse);
      expect(isShoppingSensitiveValue('M'), isFalse);
      expect(isShoppingSensitiveValue('https://x.example'), isTrue);
      expect(isShoppingSensitiveValue('eyJabc'), isTrue);
      expect(isShoppingSensitiveValue('%'), isTrue);
      expect(isShoppingSensitiveValue('%ZZ'), isTrue);
    });
  });

  group('sensitive values, round 2', () {
    String? kept(String pair) => link('https://exemple.fr/p?$pair&size=M');
    const dropped = 'https://exemple.fr/p?size=M';

    test('nested relative paths, queries and pairs are dropped', () {
      for (final pair in [
        'next=/account?token=abc',
        'next=%2Faccount%3Ftoken%3Dabc',
        'next=/account',
        'x=a%3Fb',
        'x=a%26b',
        'x=a%3Bb',
        'x=token%3Dabc',
        'x=a=b',
        'x==abc',
      ]) {
        expect(kept(pair), dropped, reason: pair);
      }
    });

    test('semicolons split pairs like ampersands', () {
      expect(
        link('https://exemple.fr/p?color=noir;token=abc;size=M&v1=1'),
        'https://exemple.fr/p?color=noir&size=M&v1=1',
      );
      expect(
        link('https://exemple.fr/p?a=1;;b=2'),
        'https://exemple.fr/p?a=1&b=2',
      );
    });

    test('eyJ anywhere and long tokens as a substring are dropped', () {
      const token = 'a1B2c3D4e5F6g7H8i9J0k1L2m3N4o5P6';
      for (final pair in [
        'x=abc.eyJhbGciOiJIUzI1NiJ9',
        'x=bearer%20eyJhbGci',
        'x=Bearer%20$token',
        'x=id:$token',
        'x=a,$token,b',
      ]) {
        expect(kept(pair), dropped, reason: pair);
      }
    });

    test('base64 padding alone is not a nested pair', () {
      expect(isShoppingSensitiveValue('abc='), isFalse);
      expect(isShoppingSensitiveValue('abc=='), isFalse);
      expect(isShoppingSensitiveValue('a=b'), isTrue);
      expect(isShoppingSensitiveValue('/x'), isTrue);
      expect(isShoppingSensitiveValue('a;b'), isTrue);
      expect(isShoppingSensitiveValue('a/b'), isFalse);
    });

    test(
      'a long hyphenated slug with a digit is now dropped as a substring',
      () {
        // Faux positif accepté (tour 2) : le jeton long se cherche en
        // sous-chaîne, un caractère hors classe à la fin ne l'en sauve plus.
        expect(kept('x=robe-longue-en-coton-bio-t42-noir*'), dropped);
      },
    );

    test('short variant values still pass', () {
      for (final pair in [
        'color=Bleu%2FNoir',
        'v1=B0ABC12345',
        'th=1',
        'psc=1',
        'x=robe%20longue%20noir%20taille%2042',
      ]) {
        expect(kept(pair), 'https://exemple.fr/p?$pair&size=M', reason: pair);
      }
    });
  });

  group('path segments with tokens', () {
    const token = 'AbC123dEf456GhI789jKl012MnO345pQr678StU9'; // 40

    test('opaque tokens and JWT in a segment give null', () {
      expect(token.length, 40);
      for (final u in [
        'https://exemple.fr/reset/$token',
        'https://exemple.fr/x/eyJhbGciOiJIUzI1NiJ9.e30.abc',
        'https://exemple.fr/p/abc-eyJhbGci',
        'https://exemple.fr/p/%65yJhbGciOiJIUzI1NiJ9',
        'https://exemple.fr/p/$token.html',
        'https://exemple.fr/p/$token;jsessionid=1',
      ]) {
        expect(shoppingProductLink(Uri.parse(u)), isNull, reason: u);
        expect(shoppingProductPageLink(Uri.parse(u)), isNull, reason: u);
      }
    });

    test('long hyphenated slugs and numeric ids stay valid', () {
      for (final u in [
        'https://exemple.fr/robe-longue-imprimee-fleurie-2024-noir-123456',
        'https://exemple.fr/p/robe-longue-imprimee-fleurie-2024-noir-123456.html',
        'https://exemple.fr/item/${'1' * 40}',
        'https://exemple.fr/p/${'robe' * 10}',
      ]) {
        expect(shoppingProductLink(Uri.parse(u)), isNotNull, reason: u);
        expect(shoppingProductPageLink(Uri.parse(u)), isNotNull, reason: u);
      }
    });

    test('realistic product pages of the shops stay valid', () {
      for (final u in [
        'https://fr.shein.com/Robe-Longue-Florale-p-123456-cat-1727.html',
        'https://fr.shein.com/SHEIN-Privé-Robe-p-98765.html?src_identifier=on',
        'https://www.amazon.fr/dp/B0C1XYZ123',
        'https://www.amazon.fr/Robe-femme-%C3%A9t%C3%A9/dp/B0C1XYZ123/ref=sr_1_3?th=1&psc=1',
        'https://www.zara.com/fr/fr/robe-midi-p02731.html?v1=364177',
        'https://www.asos.com/fr/asos-design/asos-design-robe-midi/prd/204',
        'https://www2.hm.com/fr_fr/productpage.0123.html',
        'https://www.zalando.fr/tommy-hilfiger-robe-chemise-th121c0ab-k11.html',
        'https://www.temu.com/fr/robe-femme-g-601099512345678.html',
        'https://fr.aliexpress.com/item/1005005123456789.html?spm=a2g0o',
      ]) {
        expect(shoppingProductLink(Uri.parse(u)), isNotNull, reason: u);
        expect(shoppingProductPageLink(Uri.parse(u)), isNotNull, reason: u);
      }
    });
  });

  group('path params (security hardening)', () {
    test('every segment is cut at the first semicolon', () {
      expect(
        link('https://exemple.fr/p/robe;jsessionid=ABC?color=red'),
        'https://exemple.fr/p/robe?color=red',
      );
      expect(
        link('https://exemple.fr/a;x=1/b;y=2;z=3/c'),
        'https://exemple.fr/a/b/c',
      );
      expect(link('https://exemple.fr/p;'), 'https://exemple.fr/p');
    });

    test('the page-only fallback drops them too', () {
      expect(
        shoppingProductPageLink(
          Uri.parse('https://exemple.fr/p/robe;jsessionid=ABC/x;v=1?a=b#c'),
        )?.toString(),
        'https://exemple.fr/p/robe/x',
      );
      expect(
        shoppingProductPageLink(
          Uri.parse('https://exemple.fr:8443/p;sid=1'),
        )?.toString(),
        'https://exemple.fr:8443/p',
      );
    });
  });

  test('the lists are lower case and closed', () {
    for (final name in [
      ...kShoppingTrackingParams,
      ...kShoppingSessionParams,
      ...kShoppingTrackingParamPrefixes,
    ]) {
      expect(name, name.toLowerCase());
    }
    expect(kShoppingTrackingParamPrefixes, [
      'utm_',
      'aff_',
      'pd_rd_',
      'pf_rd_',
      'src_',
      '_hs',
    ]);
    expect(kShoppingSessionParams, containsAll(['jsessionid', 'token']));
    expect(kShoppingTrackingParams, containsAll(['gclid', 'srsltid']));
  });

  test('a token in the NAME of a pair is dropped, with or without "="', () {
    const jwt = 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.abc';
    const opaque = 'AbC123dEf456GhI789jKl012MnO345pQr678StU9';
    expect(link('https://shop.com/p/robe?$jwt'), 'https://shop.com/p/robe');
    expect(link('https://shop.com/p/robe?$opaque='), 'https://shop.com/p/robe');
    expect(
      link('https://shop.com/p/robe?x=a;$jwt'),
      'https://shop.com/p/robe?x=a',
    );
    expect(
      link('https://shop.com/p?th=1&psc=1'),
      'https://shop.com/p?th=1&psc=1',
    );
    expect(
      link('https://shop.com/p?color=noir&size=M'),
      'https://shop.com/p?color=noir&size=M',
    );
  });

  test('double encoding is sensitive, a single encoding is not', () {
    expect(
      link('https://shop.com/p/robe?next=%252Faccount%253Ftoken%253Dabc&v=1'),
      'https://shop.com/p/robe?v=1',
    );
    expect(isShoppingSensitiveValue('%252F'), isTrue);
    expect(isShoppingSensitiveValue('robe%20noire'), isFalse);
    expect(link('https://shop.com/p/%2565yJhbGciOi.x'), isNull);
    expect(shoppingPathHasSensitiveSegment('/p/%2565yJ'), isTrue);
    expect(
      link('https://shop.com/p/robe%20noire?v=1'),
      'https://shop.com/p/robe%20noire?v=1',
    );
  });

  test('shoppingProductLinkKey : case of scheme and host, trailing slash '
      'and fragment ignored', () {
    expect(
      shoppingProductLinkKey(Uri.parse('https://WWW.Zara.com/p/1/?v=2#x')),
      shoppingProductLinkKey(Uri.parse('https://www.zara.com/p/1?v=2')),
    );
    expect(
      shoppingProductLinkKey(Uri.parse('https://www.zara.com/p/1?v=2')),
      isNot(shoppingProductLinkKey(Uri.parse('https://www.zara.com/p/1?v=3'))),
    );
  });

  test('shoppingOptionsKey : lower case, spaces collapsed, trimmed', () {
    expect(shoppingOptionsKey(null), '');
    expect(shoppingOptionsKey('   '), '');
    expect(shoppingOptionsKey(' M,  Bleu\n'), 'm, bleu');
    expect(shoppingOptionsKey('M, Bleu'), shoppingOptionsKey(' m,  bleu '));
  });
}
