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
    test('zara : nom, 39.95 EUR, image static.zara.net, URL canonique', () {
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
          'https://www.zara.com/fr/fr/robe-midi-satinee-p02731170.html',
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
          'https://www.zalando.fr/levis-501-original-jean-droit-le221n0ok-k11.html',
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
          'https://fr.shein.com/Robe-a-fleurs-manches-bouffantes-p-12345678.html',
        ),
      );
    });

    test('amazon : rien de lisible, ajout à la main avec le titre et la '
        'page sans ?ref=…', () {
      final read = readFixture('amazon');
      expect(read, isA<ShoppingProductManual>());
      final manual = read as ShoppingProductManual;
      expect(
        manual.title,
        'Bouilloire électrique 1,7 L : Amazon.fr: Cuisine et Maison',
      );
      expect(
        manual.productUrl,
        Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'),
      );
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
        parse(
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
          parse(envelope(ld: [product()], canonical: '/fr/fr/robe-p1.html#x')),
        ).productUrl,
        Uri.parse(pageSeen),
      );
      expect(
        found(
          parse(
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
        parse(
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
        parse(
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
      expect(manual.productUrl, Uri.parse(pageSeen));

      final noTitle = parse(envelope()) as ShoppingProductManual;
      expect(noTitle.title, isEmpty);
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
}
