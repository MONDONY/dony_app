import 'dart:convert';
import 'dart:io';

import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lecture d'une enveloppe du script de fiche produit : le choix du nom, du
/// prix, du lien et de l'image se fait ici, en Dart, sur une liste blanche
/// réappliquée (une page hostile peut détourner `JSON` ou `Array`).
///
/// Les fixtures sont écrites à la main d'après la forme publique de chaque
/// site (champ `_note`) : à recaler sur appareil.
void main() {
  Map<String, dynamic> fixture(String name) =>
      jsonDecode(
            File(
              'test/fixtures/shopping/product_pages/$name.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;

  ShoppingProductRead readFixture(String name) {
    final f = fixture(name);
    return parseShoppingProductEnvelope(
      jsonEncode(f['envelope']),
      page: Uri.parse(f['page'] as String),
      title: f['title'] as String?,
    );
  }

  ShoppingProductSnapshot found(ShoppingProductRead read) {
    expect(read, isA<ShoppingProductFound>());
    return (read as ShoppingProductFound).snapshot;
  }

  ShoppingProductReadFailure refused(ShoppingProductRead read) {
    expect(read, isA<ShoppingProductRefused>());
    return (read as ShoppingProductRefused).reason;
  }

  final page = Uri.parse(
    'https://www.zara.com/fr/fr/robe-p1.html?v1=1&session=secret#avis',
  );
  const pageSeen = 'https://www.zara.com/fr/fr/robe-p1.html';

  /// Lien réel de [page] : variante gardée, `session` et fragment retirés.
  const pageLink = 'https://www.zara.com/fr/fr/robe-p1.html?v1=1';

  /// [base] avec une requête qui dépasse 500 caractères une fois nettoyée :
  /// le lien réel est nul, la lecture retombe sur les liens de la fiche.
  Uri longQuery(String base) => Uri.parse('$base?q=${'a' * 500}');

  /// Enveloppe telle que la rendrait le script, en chaîne (iOS).
  String envelope({
    String reported = pageSeen,
    List<Object?> ld = const [],
    Map<String, String> meta = const {},
    String? canonical,
    bool blocked = false,
  }) => jsonEncode({
    'v': 1,
    'blocked': blocked,
    'page': reported,
    'ld': ld,
    'meta': meta,
    'canonical': canonical,
  });

  ShoppingProductRead parse(Object? raw, {String? title}) =>
      parseShoppingProductEnvelope(raw, page: page, title: title);

  /// Lecture sur une page dont le lien réel dépasse 500 caractères.
  ShoppingProductRead parseLong(Object? raw) =>
      parseShoppingProductEnvelope(raw, page: longQuery(pageSeen));

  Map<String, Object?> product({
    Object? name = 'Robe',
    Object? offers,
    Object? image,
    Object? url,
  }) => {
    '@type': 'Product',
    'name': ?name,
    'offers': ?offers,
    'image': ?image,
    'url': ?url,
  };

  group('fixtures', () {
    test('prefers the opened page over the canonical', () {
      final s = found(readFixture('zara'));
      expect(s.name, 'Robe midi satinée');
      expect(s.priceAmount, 39.95);
      expect(s.priceCurrency, 'EUR');
      expect(
        s.imageUrl,
        Uri.parse(
          'https://static.zara.net/assets/public/7a1c/02731170800-e1.jpg',
        ),
      );
      expect(
        s.productUrl,
        Uri.parse(
          'https://www.zara.com/fr/fr/robe-midi-satinee-p02731170.html'
          '?v1=364177',
        ),
      );
    });

    test('asos : ProductGroup, prix de hasVariant[0], ImageObject.url', () {
      final s = found(readFixture('asos'));
      expect(s.name, 'ASOS DESIGN - Sac cabas en toile - Écru');
      expect(s.priceAmount, 22.99);
      expect(s.priceCurrency, 'EUR');
      expect(
        s.imageUrl,
        Uri.parse(
          'https://images.asos-media.com/products/'
          'asos-design-sac-cabas-en-toile/203456789-1-ecru',
        ),
      );
      expect(
        s.productUrl,
        Uri.parse(
          'https://www.asos.com/fr/asos-design/'
          'asos-design-sac-cabas-en-toile/prd/203456789',
        ),
      );
    });

    test('hm : offres en liste, image avec ses paramètres', () {
      final s = found(readFixture('hm'));
      expect(s.name, 'Pull en maille fine');
      expect(s.priceAmount, 24.99);
      expect(s.priceCurrency, 'EUR');
      expect(
        s.imageUrl,
        Uri.parse(
          'https://image.hm.com/assets/hm/3a/4b/3a4b5c6d7e8f.jpg?imwidth=1260',
        ),
      );
      expect(
        s.productUrl,
        Uri.parse('https://www2.hm.com/fr_fr/productpage.1234567001.html'),
      );
    });

    test('zalando : Product dans @graph, entité décodée, espaces '
        'regroupés', () {
      final s = found(readFixture('zalando'));
      expect(s.name, "Levi's® 501® ORIGINAL - Jean droit");
      expect(s.priceAmount, 109.95);
      expect(s.priceCurrency, 'EUR');
      expect(
        s.productUrl,
        Uri.parse(
          'https://www.zalando.fr/levis-501-original-jean-droit-le221n0ok-k11.html'
          '?size=W32',
        ),
      );
    });

    test('shein : og: seulement, sans prix, image //cdn en https', () {
      final s = found(readFixture('shein'));
      expect(s.name, 'Robe à fleurs manches bouffantes | SHEIN FR');
      expect(s.priceAmount, isNull);
      expect(s.priceCurrency, isNull);
      expect(
        s.imageUrl,
        Uri.parse(
          'https://img.ltwebstatic.com/images3_spmp/2024/05/10/ab/1715312345.jpg',
        ),
      );
      expect(
        s.productUrl,
        Uri.parse(
          'https://fr.shein.com/Robe-a-fleurs-manches-bouffantes-p-12345678.html'
          '?mallCode=1',
        ),
      );
    });

    test('amazon read without metadata keeps the real link', () {
      final read = readFixture('amazon');
      expect(read, isA<ShoppingProductManual>());
      final manual = read as ShoppingProductManual;
      expect(
        manual.title,
        'Bouilloire électrique 1,7 L : Amazon.fr: Cuisine et Maison',
      );
      expect(
        manual.productUrl,
        Uri.parse(
          'https://www.amazon.fr/Bouilloire-electrique/dp/B0C1ABCD23'
          '?th=1&psc=1',
        ),
      );
    });

    test('falls back to the canonical when the cleaned page is over 500 '
        'chars', () {
      final f = fixture('zara');
      final s = found(
        parseShoppingProductEnvelope(
          jsonEncode(f['envelope']),
          page: longQuery(
            'https://www.zara.com/fr/fr/robe-midi-satinee-p02731170.html',
          ),
        ),
      );
      expect(
        s.productUrl,
        Uri.parse(
          'https://www.zara.com/fr/fr/robe-midi-satinee-p02731170.html',
        ),
      );
    });

    test('a fallback link (page over 500) is cleaned too : og:url with '
        'utm and sessionid keeps only the variant', () {
      final s = found(
        parseLong(
          envelope(
            meta: {
              'og:title': 'Robe',
              'og:type': 'product',
              'og:url':
                  'https://www.zara.com/fr/fr/robe-p1.html'
                  '?v1=7&utm_source=x&sessionid=y#avis',
            },
          ),
        ),
      );
      expect(
        s.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=7'),
      );
      expect('${s.productUrl}', isNot(contains('utm_source')));
      expect('${s.productUrl}', isNot(contains('sessionid')));
    });

    test('canonical and product url fallbacks are cleaned the same way', () {
      final canonical = found(
        parseLong(
          envelope(
            ld: [product()],
            canonical:
                'https://www.zara.com/fr/fr/robe-p1.html?gclid=1&token=t&v1=3',
          ),
        ),
      );
      expect(
        canonical.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=3'),
      );
      final productUrl = found(
        parseLong(
          envelope(
            ld: [
              product(
                url: 'https://www.zara.com/fr/fr/robe-p1.html?fbclid=2&v1=4',
              ),
            ],
          ),
        ),
      );
      expect(
        productUrl.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=4'),
      );
    });

    test('the real link drops session params of the opened page', () {
      final s = found(parse(envelope(ld: [product()])));
      expect(s.productUrl, Uri.parse(pageLink));
      expect('${s.productUrl}', isNot(contains('secret')));
    });
  });

  group('liste blanche', () {
    test('drops description and reviews', () {
      final full = {
        '@context': 'https://schema.org',
        '@type': 'Product',
        'name': 'Robe',
        'description': 'Texte libre de la page',
        'sku': '123',
        'brand': {'@type': 'Brand', 'name': 'Zara'},
        'aggregateRating': {'ratingValue': 4.5},
        'review': [
          {'@type': 'Review', 'name': 'Avis client', 'reviewBody': 'Super'},
        ],
        'offers': {
          '@type': 'Offer',
          'price': '39.95',
          'priceCurrency': 'EUR',
          'seller': {'name': 'Zara'},
          'availability': 'https://schema.org/InStock',
        },
      };
      final pruned = pruneShoppingProductLd(full)! as Map<String, Object?>;
      expect(pruned.keys, unorderedEquals(['@type', 'name', 'offers']));
      expect(
        (pruned['offers']! as Map<String, Object?>).keys,
        unorderedEquals(['@type', 'price', 'priceCurrency']),
      );
      expect(jsonEncode(pruned), isNot(contains('Super')));
      expect(jsonEncode(pruned), isNot(contains('Texte libre')));

      // Même passée telle quelle dans l'enveloppe, une clé hors liste n'est
      // jamais lue : ni l'avis ni la marque ne deviennent le nom.
      final read = parse(
        envelope(
          ld: [
            {...full}..remove('name'),
          ],
        ),
      );
      expect(read, isA<ShoppingProductManual>());
      expect(found(parse(envelope(ld: [full]))).name, 'Robe');
    });

    test('élagage : profondeur 6, 10 éléments par liste, 500 caractères', () {
      Object? nested = 'feuille';
      for (var i = 0; i < 8; i++) {
        nested = {'offers': nested};
      }
      final deep = pruneShoppingProductLd(nested);
      expect(jsonEncode(deep), isNot(contains('feuille')));

      final list = pruneShoppingProductLd(List.generate(15, (i) => '$i'))!;
      expect(list, hasLength(10));

      final long = pruneShoppingProductLd('x' * 600)! as String;
      expect(long, hasLength(500));

      expect(pruneShoppingProductLd(true), isNull);
    });
  });

  group('enveloppe', () {
    test('decodes an Android double-encoded string', () {
      final once = envelope(ld: [product()]);
      final s = found(parse(jsonEncode(once)));
      expect(s.name, 'Robe');
    });

    test('accepts an already decoded map', () {
      final map = jsonDecode(envelope(ld: [product()]));
      expect(found(parse(map)).name, 'Robe');
    });

    test('refuses an envelope over 65536 chars', () {
      final big = envelope(ld: [product()], meta: {'og:title': 'x' * 70000});
      expect(big.length, greaterThan(65536));
      expect(refused(parse(big)), ShoppingProductReadFailure.invalidResult);
      expect(
        refused(parse(jsonEncode(big))),
        ShoppingProductReadFailure.invalidResult,
      );
    });

    test('blocked envelope gives sensitivePage', () {
      expect(
        refused(parse(envelope(blocked: true))),
        ShoppingProductReadFailure.sensitivePage,
      );
    });

    test('page mismatch gives pageChanged', () {
      expect(
        refused(
          parse(
            envelope(
              reported: 'https://www.zara.com/fr/fr/shop/cart',
              ld: [product()],
            ),
          ),
        ),
        ShoppingProductReadFailure.pageChanged,
      );
      expect(
        refused(
          parse(
            envelope(
              reported: 'https://pirate.example/fr/fr/robe-p1.html',
              ld: [product()],
            ),
          ),
        ),
        ShoppingProductReadFailure.pageChanged,
      );
    });

    test('script error, wrong version, garbage or nothing : invalidResult', () {
      for (final raw in <Object?>[
        jsonEncode({'v': 1, 'error': true}),
        jsonEncode({'v': 2, 'blocked': false, 'page': pageSeen}),
        'pas du json',
        '',
        null,
        42,
        jsonEncode([1, 2]),
      ]) {
        expect(
          refused(parse(raw)),
          ShoppingProductReadFailure.invalidResult,
          reason: '$raw',
        );
      }
    });
  });

  group('valeurs', () {
    test('canonical on another domain falls back to the page without '
        'query', () {
      final s = found(
        parseLong(
          envelope(
            ld: [product()],
            canonical: 'https://pirate.example/robe-p1.html',
          ),
        ),
      );
      expect(s.productUrl, Uri.parse(pageSeen));
    });

    test('canonical relative, on a sub-domain, with a query : kept, fragment '
        'dropped', () {
      expect(
        found(
          parseLong(
            envelope(ld: [product()], canonical: '/fr/fr/robe-p1.html#x'),
          ),
        ).productUrl,
        Uri.parse(pageSeen),
      );
      expect(
        found(
          parseLong(
            envelope(
              ld: [product()],
              canonical: 'https://zara.com/fr/fr/robe-p1.html?v1=2#avis',
            ),
          ),
        ).productUrl,
        Uri.parse('https://zara.com/fr/fr/robe-p1.html?v1=2'),
      );
    });

    test('canonical with credentials, http or too long : product url then '
        'og:url', () {
      final s = found(
        parseLong(
          envelope(
            ld: [
              product(url: 'https://user:pw@www.zara.com/fr/fr/robe-p1.html'),
            ],
            meta: {'og:url': 'https://www.zara.com/fr/fr/robe-p1-og.html'},
            canonical: 'http://www.zara.com/fr/fr/robe-p1.html',
          ),
        ),
      );
      expect(
        s.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1-og.html'),
      );

      final tooLong = found(
        parseLong(
          envelope(
            ld: [product()],
            canonical: 'https://www.zara.com/${'a' * 600}',
          ),
        ),
      );
      expect(tooLong.productUrl, Uri.parse(pageSeen));
    });

    test('resolves //cdn image to https and drops http image', () {
      expect(
        found(
          parse(envelope(ld: [product(image: '//cdn.zara.net/robe.jpg')])),
        ).imageUrl,
        Uri.parse('https://cdn.zara.net/robe.jpg'),
      );
      expect(
        found(
          parse(envelope(ld: [product(image: 'http://cdn.zara.net/robe.jpg')])),
        ).imageUrl,
        isNull,
      );
      expect(
        found(
          parse(
            envelope(
              ld: [
                product(
                  image: [
                    'http://cdn.zara.net/a.jpg',
                    {'@type': 'ImageObject', 'url': '/img/b.jpg'},
                  ],
                ),
              ],
            ),
          ),
        ).imageUrl,
        Uri.parse('https://www.zara.com/img/b.jpg'),
      );
      expect(
        found(
          parse(
            envelope(
              ld: [product()],
              meta: {'og:image': 'https://u:p@cdn.zara.net/robe.jpg'},
            ),
          ),
        ).imageUrl,
        isNull,
      );
    });

    test('parses 1.299,00 and 1,299.00 as 1299', () {
      double? priceOf(Object price) => found(
        parse(
          envelope(
            ld: [
              product(offers: {'price': price, 'priceCurrency': 'EUR'}),
            ],
          ),
        ),
      ).priceAmount;

      expect(priceOf('1.299,00'), 1299.0);
      expect(priceOf('1,299.00'), 1299.0);
      expect(priceOf('1 299,00 €'), 1299.0);
      expect(priceOf('1.299'), 1299.0);
      expect(priceOf('39,95'), 39.95);
      expect(priceOf('39.9'), 39.9);
      expect(priceOf(12), 12.0);
      expect(priceOf('0'), isNull);
      expect(priceOf('-5'), isNull);
      expect(priceOf('100001'), isNull);
      expect(priceOf('100000'), 100000.0);
      expect(priceOf('gratuit'), isNull);
    });

    test('price from lowPrice, priceSpecification (object or list), then '
        'meta', () {
      ShoppingProductSnapshot of(Map<String, Object?> offers) =>
          found(parse(envelope(ld: [product(offers: offers)])));
      expect(
        of({'lowPrice': '19.99', 'priceCurrency': 'EUR'}).priceAmount,
        19.99,
      );
      expect(
        of({
          'priceSpecification': {'price': 15, 'priceCurrency': 'GBP'},
        }).priceCurrency,
        'GBP',
      );
      expect(
        of({
          'priceSpecification': [
            {'price': '9.50', 'priceCurrency': 'usd'},
          ],
        }).priceAmount,
        9.5,
      );
      final meta = found(
        parse(
          envelope(
            ld: [product()],
            meta: {
              'product:price:amount': '49.00',
              'product:price:currency': 'EUR',
            },
          ),
        ),
      );
      expect(meta.priceAmount, 49.0);
      expect(meta.priceCurrency, 'EUR');
      final og = found(
        parse(
          envelope(
            meta: {
              'og:title': 'Robe og',
              'og:price:amount': '29,90',
              'og:price:currency': 'XOF',
            },
          ),
        ),
      );
      expect(og.name, 'Robe og');
      expect(og.priceAmount, 29.9);
      expect(og.priceCurrency, 'XOF');
    });

    test('drops a price without currency', () {
      final s = found(
        parse(
          envelope(
            ld: [
              product(offers: {'price': '39.95'}),
            ],
          ),
        ),
      );
      expect(s.priceAmount, isNull);
      expect(s.priceCurrency, isNull);

      final badCurrency = found(
        parse(
          envelope(
            ld: [
              product(offers: {'price': '39.95', 'priceCurrency': 'EURO'}),
            ],
          ),
        ),
      );
      expect(badCurrency.priceAmount, isNull);
      expect(badCurrency.priceCurrency, isNull);
    });

    test('currency outside ISO 4217 (RMB, NTD, GBX, forged) : the item is '
        'kept without a price', () {
      ShoppingProductSnapshot withCurrency(String currency) => found(
        parse(
          envelope(
            ld: [
              product(offers: {'price': '39.95', 'priceCurrency': currency}),
            ],
          ),
        ),
      );
      for (final currency in ['RMB', 'NTD', 'GBX', 'ABC', 'XXX', 'XAU']) {
        final s = withCurrency(currency);
        expect(s.name, 'Robe', reason: currency);
        expect(s.priceAmount, isNull, reason: currency);
        expect(s.priceCurrency, isNull, reason: currency);
      }
      for (final currency in [
        'EUR',
        'XOF',
        'XAF',
        'USD',
        'MAD',
        'AED',
        'GBP',
      ]) {
        final s = withCurrency(currency);
        expect(s.priceAmount, 39.95, reason: currency);
        expect(s.priceCurrency, currency);
      }
      // Minuscules et espaces normalisés, comme avant.
      expect(withCurrency(' xof ').priceCurrency, 'XOF');
      // Balises og : même règle.
      final og = found(
        parse(
          envelope(
            meta: {
              'og:title': 'Robe og',
              'og:price:amount': '29,90',
              'og:price:currency': 'RMB',
            },
          ),
        ),
      );
      expect(og.name, 'Robe og');
      expect(og.priceAmount, isNull);
    });

    test('canonical on a public suffix (com, co.uk) : refused, the page '
        'link is kept', () {
      ShoppingProductSnapshot withCanonical(Uri on, String canonical) => found(
        parseShoppingProductEnvelope(
          jsonEncode({
            'v': 1,
            'blocked': false,
            'page': 'https://${on.host}${on.path}',
            'ld': [product()],
            'meta': <String, String>{},
            'canonical': canonical,
          }),
          page: longQuery('https://${on.host}${on.path}'),
        ),
      );
      final uk = Uri.parse('https://www.zara.co.uk/robe-p1.html');
      expect(
        withCanonical(page, 'https://com/x').productUrl,
        Uri.parse(pageSeen),
      );
      expect(withCanonical(uk, 'https://co.uk/x').productUrl, uk);
      expect(
        withCanonical(
          Uri.parse('https://www.loja.com.br/p1'),
          'https://com.br/x',
        ).productUrl,
        Uri.parse('https://www.loja.com.br/p1'),
      );
      // Le domaine du site, lui, reste un parent accepté.
      expect(
        withCanonical(uk, 'https://zara.co.uk/robe').productUrl,
        Uri.parse('https://zara.co.uk/robe'),
      );
      expect(
        withCanonical(
          Uri.parse('https://zara.com/fr/robe-p1.html'),
          'https://www.zara.com/fr/robe-p1.html',
        ).productUrl,
        Uri.parse('https://www.zara.com/fr/robe-p1.html'),
      );
    });

    test('truncates a 300-char name to 200', () {
      final s = found(parse(envelope(ld: [product(name: 'a' * 300)])));
      expect(s.name, hasLength(200));
    });

    test('decodes entities and collapses spaces in the name', () {
      final s = found(
        parse(
          envelope(
            ld: [
              product(
                name: '  Jean &amp; veste\n\t&quot;Été&quot; &lt;3&gt;  ',
              ),
            ],
          ),
        ),
      );
      expect(s.name, 'Jean & veste "Été" <3>');
    });

    test('@type as a list or schema.org URI is still a product', () {
      final s = found(
        parse(
          envelope(
            ld: [
              {
                '@type': ['Thing', 'https://schema.org/Product'],
                'name': 'Robe liste',
              },
            ],
          ),
        ),
      );
      expect(s.name, 'Robe liste');
    });

    test('no name anywhere : manual add with the bounded, cleaned title', () {
      final read = parse(
        envelope(
          ld: [
            {'@type': 'BreadcrumbList'},
          ],
        ),
        title: '  ${'t' * 250}  ',
      );
      expect(read, isA<ShoppingProductManual>());
      final manual = read as ShoppingProductManual;
      expect(manual.title, hasLength(200));
      expect(manual.productUrl, Uri.parse(pageLink));

      final noTitle = parse(envelope()) as ShoppingProductManual;
      expect(noTitle.title, isEmpty);
    });

    test('1e999 and a huge integer : no crash, no price', () {
      for (final raw in [
        '{"v":1,"blocked":false,"page":"$pageSeen","ld":[{"@type":"Product",'
            '"name":"Robe","offers":{"price":1e999,"priceCurrency":"EUR"}}],'
            '"meta":{},"canonical":null}',
        '{"v":1,"blocked":false,"page":"$pageSeen","ld":[{"@type":"Product",'
            '"name":"Robe","offers":{"price":123456789012345678901234567890,'
            '"priceCurrency":"EUR"}}],"meta":{},"canonical":null}',
      ]) {
        final s = found(parse(raw));
        expect(s.priceAmount, isNull);
        expect(s.priceCurrency, isNull);
      }
      for (final price in ['1e999', '99999999999999999999999', 'Infinity']) {
        final s = found(
          parse(
            envelope(
              ld: [
                product(offers: {'price': price, 'priceCurrency': 'EUR'}),
              ],
            ),
          ),
        );
        expect(s.priceAmount, isNull, reason: price);
      }
    });

    test('several Product : the first one is taken', () {
      final s = found(
        parse(
          envelope(
            ld: [
              {'@type': 'BreadcrumbList'},
              [
                product(
                  name: 'Première robe',
                  offers: {'price': '10', 'priceCurrency': 'EUR'},
                ),
                product(
                  name: 'Seconde robe',
                  offers: {'price': '20', 'priceCurrency': 'EUR'},
                ),
              ],
            ],
          ),
        ),
      );
      expect(s.name, 'Première robe');
      expect(s.priceAmount, 10);
    });

    test('ProductGroup without a name : the first variant names it', () {
      final s = found(
        parse(
          envelope(
            ld: [
              {
                '@type': 'ProductGroup',
                'hasVariant': [
                  {
                    '@type': 'Product',
                    'name': 'Sac cabas, écru',
                    'offers': {'price': '22.99', 'priceCurrency': 'EUR'},
                  },
                ],
              },
            ],
          ),
        ),
      );
      expect(s.name, 'Sac cabas, écru');
      expect(s.priceAmount, 22.99);
    });
  });

  group('repli og: (relecture B1, round 1)', () {
    test('home page : og:type website without price gives a manual add, '
        'never a ghost item', () {
      final read = parse(
        envelope(
          meta: {
            'og:title': 'ZARA France | Nouvelle collection',
            'og:type': 'website',
            'og:url': 'https://www.zara.com/fr/',
            'og:image': 'https://static.zara.net/accueil.jpg',
          },
        ),
        title: 'ZARA France | Nouvelle collection',
      );
      expect(read, isA<ShoppingProductManual>());
      final manual = read as ShoppingProductManual;
      expect(manual.productUrl, Uri.parse(pageLink));
      expect(manual.title, 'ZARA France | Nouvelle collection');

      // Sans og:type du tout ni prix : même chose.
      expect(
        parse(envelope(meta: {'og:title': 'Nouvelle collection'})),
        isA<ShoppingProductManual>(),
      );
    });

    test('og:type product (any case, product.item) : read', () {
      for (final type in ['product', 'Product', 'product.item', 'og:Product']) {
        final read = parse(
          envelope(meta: {'og:title': 'Robe og', 'og:type': type}),
        );
        if (type == 'og:Product') {
          // Ne commence pas par « product » : rien n'est lu.
          expect(read, isA<ShoppingProductManual>(), reason: type);
        } else {
          expect(found(read).name, 'Robe og', reason: type);
        }
      }
      expect(found(readFixture('shein')).name, contains('Robe à fleurs'));
    });

    test('og: without og:type but with a price tag : read', () {
      for (final key in ['product:price:amount', 'og:price:amount']) {
        final s = found(
          parse(
            envelope(
              meta: {
                'og:title': 'Robe og',
                key: '29.90',
                'og:price:currency': 'EUR',
              },
            ),
          ),
        );
        expect(s.name, 'Robe og', reason: key);
        expect(s.priceAmount, 29.9, reason: key);
      }
    });

    test('category page listing Products : the first product is read (its '
        'link is the opened page, to watch on device)', () {
      final s = found(
        parse(
          envelope(
            ld: [
              [
                product(name: 'Robe A', url: '/fr/fr/robe-a-p1.html'),
                product(name: 'Robe B', url: '/fr/fr/robe-b-p2.html'),
              ],
            ],
            canonical: 'https://www.zara.com/fr/fr/femme-robes-l1066.html',
          ),
        ),
      );
      expect(s.name, 'Robe A');
      expect(s.productUrl, Uri.parse(pageLink));
    });
  });

  group('lien de repli borné (relecture B1, round 1)', () {
    final longPage = Uri.parse(
      'https://www.zara.com/fr/${'a' * 600}.html?v1=2',
    );
    final longSeen = 'https://www.zara.com/fr/${'a' * 600}.html';

    String longEnvelope({List<Object?> ld = const [], String? canonical}) =>
        jsonEncode({
          'v': 1,
          'blocked': false,
          'page': longSeen,
          'ld': ld,
          'meta': <String, String>{},
          'canonical': canonical,
        });

    test('page over 500 chars, no other link : refused, never a longer '
        'URL', () {
      expect(
        refused(
          parseShoppingProductEnvelope(
            longEnvelope(ld: [product()]),
            page: longPage,
          ),
        ),
        ShoppingProductReadFailure.invalidResult,
      );
      expect(
        refused(parseShoppingProductEnvelope(longEnvelope(), page: longPage)),
        ShoppingProductReadFailure.invalidResult,
      );
    });

    test('page over 500 chars with a short canonical : read with it', () {
      final s = found(
        parseShoppingProductEnvelope(
          longEnvelope(
            ld: [product()],
            canonical: 'https://www.zara.com/fr/robe-p1.html',
          ),
          page: longPage,
        ),
      );
      expect(s.productUrl, Uri.parse('https://www.zara.com/fr/robe-p1.html'));
      expect(s.productUrl.toString().length, lessThanOrEqualTo(500));
    });
  });

  group('nettoyage du nom (relecture B1, round 1)', () {
    String? nameOf(String raw) {
      final read = parse(envelope(ld: [product(name: raw)]));
      return read is ShoppingProductFound ? read.snapshot.name : null;
    }

    test('decodes &#039; &#x27; &nbsp; &apos; and numeric references', () {
      expect(nameOf('Levi&#039;s 501'), "Levi's 501");
      expect(nameOf('Levi&#x27;s 501'), "Levi's 501");
      expect(nameOf('Levi&apos;s 501'), "Levi's 501");
      expect(nameOf('Robe&nbsp;&nbsp;midi'), 'Robe midi');
      expect(nameOf('Caf&#233; &#x2764; T&#X2D;shirt'), 'Café ❤ T-shirt');
      // Une seule passe : « &amp;lt; » reste « &lt; ».
      expect(nameOf('A &amp;lt; B'), 'A &lt; B');
      // Références impossibles laissées telles quelles.
      expect(nameOf('Robe &#xD800; &#99999999;'), 'Robe &#xD800; &#99999999;');
    });

    test('strips control, format and bidi characters', () {
      expect(nameOf('Ro\u200Bbe\u200F mi\u202Edi\u2066\uFEFF'), 'Robe midi');
      expect(nameOf('Robe\u0007 midi\u0000'), 'Robe midi');
      expect(nameOf('Robe&#8203; midi&#x202E;'), 'Robe midi');
      expect(nameOf('Robe\tmidi\nsatinée'), 'Robe midi satinée');
    });

    test('a name empty after cleaning is no name', () {
      expect(nameOf('\u200B\uFEFF\u202E'), isNull);
      expect(nameOf('&#8203;&nbsp;'), isNull);
      expect(
        parse(envelope(ld: [product(name: '\u200B')])),
        isA<ShoppingProductManual>(),
      );
    });
  });

  test('toString never shows name nor url', () {
    final s = found(readFixture('zara'));
    expect('$s', isNot(contains('Robe')));
    expect('$s', isNot(contains('zara')));
    final manual = readFixture('amazon');
    expect('$manual', isNot(contains('amazon')));
    expect('$manual', isNot(contains('Bouilloire')));
    expect('${ShoppingProductFound(s)}', isNot(contains('zara')));
  });

  group('même site', () {
    test('shoppingHostsRelated : same host or sub-domain, never a public '
        'suffix as the parent', () {
      expect(shoppingHostsRelated('www.zara.com', 'zara.com'), isTrue);
      expect(shoppingHostsRelated('zara.com', 'www.zara.com'), isTrue);
      expect(shoppingHostsRelated('WWW.Zara.com', 'www.zara.com'), isTrue);
      expect(shoppingHostsRelated('www.amazon.co.uk', 'amazon.co.uk'), isTrue);
      expect(shoppingHostsRelated('www.zara.com', 'com'), isFalse);
      expect(shoppingHostsRelated('com', 'www.zara.com'), isFalse);
      expect(shoppingHostsRelated('www.zara.co.uk', 'co.uk'), isFalse);
      expect(shoppingHostsRelated('www.loja.com.br', 'com.br'), isFalse);
      expect(shoppingHostsRelated('fr.shein.com', 'm.shein.com'), isFalse);
      expect(shoppingHostsRelated('evilzara.com', 'zara.com'), isFalse);
      expect(shoppingHostsRelated('', 'zara.com'), isFalse);
    });

    test('shoppingIsSameSite : siblings under the site parent domain', () {
      expect(shoppingIsSameSite('m.shein.com', 'fr.shein.com'), isTrue);
      expect(shoppingIsSameSite('www.zara.com', 'www.zara.com'), isTrue);
      expect(shoppingIsSameSite('zara.com', 'www.zara.com'), isTrue);
      expect(shoppingIsSameSite('www2.hm.com', 'www2.hm.com'), isTrue);
      expect(shoppingIsSameSite('www.amazon.fr', 'www.zara.com'), isFalse);
      expect(shoppingIsSameSite('www.amazon.com', 'www.amazon.fr'), isFalse);
      // Le parent d'un site sur un suffixe public n'est pas un site.
      expect(shoppingIsSameSite('www.other.co.uk', 'zara.co.uk'), isFalse);
      expect(shoppingIsSameSite('other.com', 'zara.com'), isFalse);
    });

    test('shoppingIsSameSite never widens to a shared hosting parent', () {
      for (final parent in kShoppingSharedHostingDomains) {
        expect(
          shoppingIsSameSite('attaque.$parent', 'maboutique.$parent'),
          isFalse,
          reason: parent,
        );
        expect(
          shoppingIsSameSite('www.maboutique.$parent', 'maboutique.$parent'),
          isTrue,
          reason: parent,
        );
        expect(shoppingHostsRelated('x.$parent', parent), isFalse);
      }
      expect(kShoppingSharedHostingDomains, hasLength(10));
    });

    test('shoppingIsOnOpenSite : vitrine widens, other site never does', () {
      expect(
        shoppingIsOnOpenSite('m.shein.com', 'fr.shein.com', vitrine: true),
        isTrue,
      );
      expect(
        shoppingIsOnOpenSite('m.shein.com', 'fr.shein.com', vitrine: false),
        isFalse,
      );
      expect(
        shoppingIsOnOpenSite(
          'www.maboutique.myshopify.com',
          'maboutique.myshopify.com',
          vitrine: false,
        ),
        isTrue,
      );
      expect(
        shoppingIsOnOpenSite(
          'attaque.myshopify.com',
          'maboutique.myshopify.com',
          vitrine: false,
        ),
        isFalse,
      );
    });
  });
}
