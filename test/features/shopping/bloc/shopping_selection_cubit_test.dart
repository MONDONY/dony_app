import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

/// « Ajouter à ma sélection » : ce qu'une lecture de fiche produit devient
/// (article ajouté, au titre de la page, remplacé, sélection pleine, refus),
/// les précisions de chaque ligne (quantité, taille, fusion), le message
/// affiché et les mesures, qui ne portent jamais un nom, des précisions ni
/// une adresse.
void main() {
  late _MockAnalytics analytics;
  late FakeShoppingImages images;
  final now = DateTime(2026, 12, 14, 10);

  setUp(() {
    ShoppingSelectionStore.clear();
    images = FakeShoppingImages();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  tearDown(() {
    ShoppingSelectionStore.clear();
  });

  ShoppingSelectionCubit cubit() =>
      ShoppingSelectionCubit(analytics, images, clock: () => now);

  ShoppingProductFound found({
    String url = 'https://www.zara.com/fr/fr/robe-p1.html',
    String name = 'Robe midi satinée',
    double? price = 39.95,
    Uri? image,
  }) => ShoppingProductFound(
    ShoppingProductSnapshot(
      name: name,
      priceAmount: price,
      priceCurrency: price == null ? null : 'EUR',
      productUrl: Uri.parse(url),
      imageUrl: image,
    ),
  );

  Future<ShoppingSelectionAdd?> add(
    ShoppingSelectionCubit c,
    ShoppingProductRead read, {
    String merchantKey = 'zara',
    String? merchantCode = 'zara',
  }) => c.addFromRead(
    read,
    merchantKey: merchantKey,
    merchantCode: merchantCode,
    merchantName: 'Zara',
  );

  List<Map<String, Object>> emitted(String event) {
    final calls = verify(
      () => analytics.logEvent(
        event,
        properties: captureAny(named: 'properties'),
      ),
    );
    return calls.captured.cast<Map<String, Object>>();
  }

  test('found : the item enters the selection with its page data', () async {
    final c = cubit();
    final result = await add(
      c,
      found(image: Uri.parse('https://static.zara.net/robe.jpg')),
    );

    expect(result, ShoppingSelectionAdd.added);
    final item = ShoppingSelectionStore.items.single;
    expect(item.merchantKey, 'zara');
    expect(item.merchantCode, 'zara');
    expect(item.merchantName, 'Zara');
    expect(item.name, 'Robe midi satinée');
    expect(item.priceAmount, 39.95);
    expect(item.priceCurrency, 'EUR');
    expect(item.imageSourceUrl, Uri.parse('https://static.zara.net/robe.jpg'));
    expect(item.localImagePath, isNull);
    expect(item.source, ShoppingItemSource.page);
    expect(item.addedAt, now);
    expect(item.localId, isNotEmpty);
    expect(c.state.items, hasLength(1));
    expect(c.state.notice, ShoppingSelectionNotice.added);
    expect(c.state.addedLocalId, item.localId);
    expect(c.state.busy, isFalse);
    expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded).single, {
      'merchant': 'zara',
      'source': 'page',
      'variant': false,
      'with_price': true,
      'with_image': true,
      'count': 1,
    });
    await c.close();
  });

  test('same product again : replaced, no second item, no add event', () async {
    final c = cubit();
    await add(c, found());
    final result = await add(c, found(name: 'Robe midi satinée, noire'));
    expect(result, ShoppingSelectionAdd.replaced);
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(
      ShoppingSelectionStore.items.single.name,
      'Robe midi satinée, noire',
    );
    expect(c.state.notice, ShoppingSelectionNotice.replaced);
    expect(c.state.addedLocalId, ShoppingSelectionStore.items.single.localId);
    expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded), hasLength(1));
    await c.close();
  });

  test('21st item : full notice, read_failed with reason full', () async {
    final c = cubit();
    for (var i = 0; i < ShoppingSelectionStore.maxItems; i++) {
      await add(c, found(url: 'https://www.zara.com/fr/fr/robe-p$i.html'));
    }
    final result = await add(
      c,
      found(url: 'https://www.zara.com/fr/fr/robe-p99.html'),
    );
    expect(result, ShoppingSelectionAdd.full);
    expect(ShoppingSelectionStore.items, hasLength(20));
    expect(c.state.notice, ShoppingSelectionNotice.full);
    expect(emitted(AnalyticsEvents.shoppingSelectionReadFailed).single, {
      'merchant': 'zara',
      'reason': 'full',
    });
    await c.close();
  });

  test('refusals : notice per reason, nothing added', () async {
    final c = cubit();
    final cases = {
      ShoppingProductReadFailure.blockedPage:
          ShoppingSelectionNotice.notProductPage,
      // Recette du 15/12 (E1) : résultats de recherche, liste, catégorie.
      ShoppingProductReadFailure.listingPage:
          ShoppingSelectionNotice.listingPage,
      ShoppingProductReadFailure.pageChanged:
          ShoppingSelectionNotice.pageChanged,
      // Sans lien ni titre de la page (adresse illisible) : rien à ajouter.
      ShoppingProductReadFailure.sensitivePage:
          ShoppingSelectionNotice.readFailed,
      ShoppingProductReadFailure.invalidResult:
          ShoppingSelectionNotice.readFailed,
    };
    for (final MapEntry(key: reason, value: notice) in cases.entries) {
      expect(await add(c, ShoppingProductRefused(reason)), isNull);
      expect(c.state.notice, notice, reason: reason.name);
      expect(c.state.addedLocalId, isNull);
    }
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(
      emitted(
        AnalyticsEvents.shoppingSelectionReadFailed,
      ).map((p) => p['reason']),
      [
        'blockedPage',
        'listingPage',
        'pageChanged',
        'invalidResult',
        'invalidResult',
      ],
    );
    await c.close();
  });

  test('analytics carry neither name nor url', () async {
    final c = cubit();
    // Un « Autre site » : sa clé est un hôte, jamais mesuré.
    await add(
      c,
      found(
        url: 'https://boutique-secrete.example/robe?token=abc',
        name: 'Robe secrète',
        image: Uri.parse('https://cdn.boutique-secrete.example/robe.jpg'),
      ),
      merchantKey: 'boutique-secrete.example',
      merchantCode: null,
    );
    await add(c, found(price: null));
    await add(
      c,
      ShoppingProductManual(
        productUrl: Uri.parse('https://boutique-secrete.example/robe'),
        title: 'Robe secrète',
      ),
      merchantKey: 'boutique-secrete.example',
      merchantCode: null,
    );
    for (final reason in ShoppingProductReadFailure.values) {
      await add(c, ShoppingProductRefused(reason));
    }
    for (var i = 0; i < ShoppingSelectionStore.maxItems; i++) {
      await add(c, found(url: 'https://www.zara.com/p$i'));
    }
    // Une boutique servie par le back mais d'une forme inconnue : rien.
    await add(
      c,
      found(url: 'https://www.zara.com/autre'),
      merchantCode: 'https://pirate.example',
    );

    // Une seule vérification : mocktail ne revoit pas un appel déjà vérifié.
    final calls = verify(
      () => analytics.logEvent(
        captureAny(),
        properties: captureAny(named: 'properties'),
      ),
    ).captured;
    final names = [for (var i = 0; i < calls.length; i += 2) calls[i]];
    final captured = [
      for (var i = 1; i < calls.length; i += 2) calls[i] as Map<String, Object>,
    ];
    expect(captured, isNotEmpty);
    expect(names.toSet(), {
      AnalyticsEvents.shoppingSelectionItemAdded,
      AnalyticsEvents.shoppingSelectionReadFailed,
    });
    const allowedText = {
      'page',
      'title',
      'blockedPage',
      'listingPage',
      'sensitivePage',
      'pageChanged',
      'invalidResult',
      'no_metadata',
      'full',
      'zara',
    };
    for (final properties in captured) {
      for (final value in properties.values) {
        if (value is num || value is bool) continue;
        expect(allowedText, contains(value), reason: '$properties');
      }
      for (final text in properties.values.map((v) => '$v')) {
        expect(text, isNot(contains('secr')));
        expect(text, isNot(contains('http')));
        expect(text, isNot(contains('Robe')));
      }
    }
    final added = [
      for (var i = 0; i < names.length; i++)
        if (names[i] == AnalyticsEvents.shoppingSelectionItemAdded) captured[i],
    ];
    expect(added.first, {
      'source': 'page',
      'variant': false,
      'with_price': true,
      'with_image': true,
      'count': 1,
    });
    expect(added[1]['with_price'], isFalse);
    expect(added[1]['with_image'], isFalse);
    // Article au titre de la page : `read` dit pourquoi, jamais le titre.
    expect(added[2], {
      'source': 'title',
      'read': 'no_metadata',
      'variant': false,
      'with_price': false,
      'with_image': false,
      'count': 3,
    });
    await c.close();
  });

  test('addFromPage : busy while reading, a second tap is ignored', () async {
    final c = cubit();
    final pending = Completer<Object>();
    var scripts = 0;
    final reader = ShoppingProductReader(
      runScript: (_) {
        scripts++;
        return pending.future;
      },
      currentUrl: () async =>
          Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
      title: () async => null,
    );

    final first = c.addFromPage(
      reader,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
    );
    await pumpEventQueue();
    expect(c.state.busy, isTrue);
    expect(c.state.notice, isNull);
    expect(
      await c.addFromPage(
        reader,
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
      ),
      isNull,
    );

    pending.complete(
      '{"v":1,"blocked":false,"page":"https://www.zara.com/fr/fr/robe-p1.html",'
      '"ld":[{"@type":"Product","name":"Robe"}],"meta":{},"canonical":null}',
    );
    expect(await first, ShoppingSelectionAdd.added);
    expect(scripts, 1);
    expect(c.state.busy, isFalse);
    expect(c.state.notice, ShoppingSelectionNotice.added);
    await c.close();
  });

  group('page of another site than the one open', () {
    test('a product read on another shop is an « Autre site » under its '
        'host, never the open shop', () async {
      final c = cubit();
      await c.addFromRead(
        found(url: 'https://www.amazon.fr/dp/B0C1ABCD23'),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        siteHost: 'www.zara.com',
      );
      final item = ShoppingSelectionStore.items.single;
      expect(item.merchantKey, 'amazon.fr');
      expect(item.merchantCode, isNull);
      expect(item.merchantName, 'amazon.fr');
      // L'hôte ne sort jamais dans une mesure : pas de `merchant` du tout.
      final added = emitted(AnalyticsEvents.shoppingSelectionItemAdded).single;
      expect(added, isNot(contains('merchant')));
      expect(added.values.join('|'), isNot(contains('amazon')));

      // « Trouver un voyageur » pour cette boutique : ni code ni nom.
      final draft = c.findTraveler('amazon.fr');
      expect(draft.merchantCode, isNull);
      expect(draft.items, hasLength(1));
      await c.close();
    });

    test('same site : the host, a sub-domain, the parent domain or a '
        'sibling under it keep the open shop', () async {
      final c = cubit();
      for (final (site, url) in [
        ('www.zara.com', 'https://www.zara.com/fr/fr/robe-p1.html'),
        ('www.zara.com', 'https://zara.com/fr/fr/robe-p2.html'),
        ('zara.com', 'https://static.zara.com/fr/robe-p3.html'),
        ('fr.shein.com', 'https://m.shein.com/fr/robe-p4.html'),
      ]) {
        await c.addFromRead(
          found(url: url),
          merchantKey: 'zara',
          merchantCode: 'zara',
          merchantName: 'Zara',
          siteHost: site,
        );
      }
      expect(ShoppingSelectionStore.items, hasLength(4));
      for (final item in ShoppingSelectionStore.items) {
        expect(item.merchantKey, 'zara', reason: '${item.productUrl}');
        expect(item.merchantCode, 'zara');
      }
      await c.close();
    });

    test('another site open (« Autre site ») then a third site : filed under '
        'the third site', () async {
      final c = cubit();
      await c.addFromRead(
        found(url: 'https://boutique-b.example/robe'),
        merchantKey: 'boutique-a.example',
        merchantName: 'boutique-a.example',
        siteHost: 'www.boutique-a.example',
      );
      expect(
        ShoppingSelectionStore.items.single.merchantKey,
        'boutique-b.example',
      );
      await c.close();
    });

    test('« Autre site » on a shared host : a neighbour sub-domain is its '
        'own shop, a sub-domain of the open one stays under it', () async {
      final c = cubit();
      for (final url in [
        'https://attaque.myshopify.com/products/robe',
        'https://www.maboutique.myshopify.com/products/sac',
      ]) {
        await c.addFromRead(
          found(url: url),
          merchantKey: 'maboutique.myshopify.com',
          merchantName: 'maboutique.myshopify.com',
          siteHost: 'maboutique.myshopify.com',
        );
      }
      final keys = [
        for (final i in ShoppingSelectionStore.items) i.merchantKey,
      ];
      expect(keys, ['attaque.myshopify.com', 'maboutique.myshopify.com']);
      for (final i in ShoppingSelectionStore.items) {
        expect(i.merchantCode, isNull);
      }
      await c.close();
    });
  });

  test('a second read without a price keeps the price of the existing '
      'line', () async {
    final c = cubit();
    await add(c, found());
    expect(ShoppingSelectionStore.items.single.priceAmount, 39.95);
    final result = await add(c, found(price: null, name: 'Robe relue'));
    expect(result, ShoppingSelectionAdd.replaced);
    final item = ShoppingSelectionStore.items.single;
    expect(item.name, 'Robe relue');
    expect(item.priceAmount, 39.95);
    expect(item.priceCurrency, 'EUR');
    await c.close();
  });

  test('items follow the store, also when changed elsewhere', () async {
    final c = cubit();
    await add(c, found());
    ShoppingSelectionStore.clear();
    await pumpEventQueue();
    expect(c.state.items, isEmpty);
    await c.close();

    // Fermé : plus d'écoute, plus d'émission.
    final other = cubit();
    await add(other, found());
    expect(c.state.items, isEmpty);
    expect(other.state.items, hasLength(1));
    await other.close();
  });
  group('images', () {
    final image = Uri.parse('https://static.zara.net/robe.jpg');

    test('image fetched then item gets its local path', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      await add(c, found(image: image));
      await pumpEventQueue();

      final item = ShoppingSelectionStore.items.single;
      expect(images.fetches.single.url, image);
      expect(images.fetches.single.localId, item.localId);
      expect(item.localImagePath, '/selection/${item.localId}.jpg');
      expect(c.state.items.single.localImagePath, item.localImagePath);
      await c.close();
    });

    test('image failure keeps the item and logs the reason', () async {
      images.onFetch = (_, _) =>
          const ShoppingImageFetchFailed(ShoppingImageFailure.notImage);
      final c = cubit();
      await add(c, found(image: image));
      await pumpEventQueue();

      final item = ShoppingSelectionStore.items.single;
      expect(item.localImagePath, isNull);
      expect(item.name, 'Robe midi satinée');
      expect(emitted(AnalyticsEvents.shoppingSelectionImageFailed).single, {
        'merchant': 'zara',
        'reason': 'notImage',
      });
      await c.close();
    });

    test('no image on the page : nothing downloaded', () async {
      final c = cubit();
      await add(c, found());
      await pumpEventQueue();
      expect(images.fetches, isEmpty);
      await c.close();
    });

    test('replaced item : downloaded under the kept localId, the old file '
        'is discarded', () async {
      images.onFetch = (url, localId) => ShoppingImageFetched(
        '/selection/$localId${url.path.endsWith('png') ? '.png' : '.jpg'}',
        'image/jpeg',
        120,
      );
      final c = cubit();
      await add(c, found(image: image));
      await pumpEventQueue();
      final first = ShoppingSelectionStore.items.single;

      await add(
        c,
        found(
          name: 'Robe midi satinée, noire',
          image: Uri.parse('https://static.zara.net/robe-noire.png'),
        ),
      );
      await pumpEventQueue();

      final replaced = ShoppingSelectionStore.items.single;
      expect(replaced.localId, first.localId);
      expect(images.fetches.last.localId, first.localId);
      expect(replaced.localImagePath, '/selection/${first.localId}.png');
      expect(images.discarded, [first.localImagePath]);
      await c.close();
    });

    test('same image again : the downloaded file is kept, nothing '
        'downloaded twice', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      await add(c, found(image: image));
      await pumpEventQueue();
      await add(c, found(name: 'Robe midi', image: image));
      await pumpEventQueue();

      expect(images.fetches, hasLength(1));
      final item = ShoppingSelectionStore.items.single;
      expect(item.name, 'Robe midi');
      expect(item.localImagePath, '/selection/${item.localId}.jpg');
      await c.close();
    });

    test('item removed or selection cleared during the download : the file '
        'is discarded', () async {
      final pending = Completer<ShoppingImageFetch>();
      images.onFetch = (_, _) => pending.future;
      final c = cubit();
      await add(c, found(image: image));
      ShoppingSelectionStore.clear();
      pending.complete(
        const ShoppingImageFetched('/selection/late.jpg', 'image/jpeg', 120),
      );
      await pumpEventQueue();

      expect(ShoppingSelectionStore.items, isEmpty);
      expect(images.discarded, ['/selection/late.jpg']);
      await c.close();
    });

    test('screen closed during the download : the item still gets its '
        'image', () async {
      final pending = Completer<ShoppingImageFetch>();
      images.onFetch = (_, _) => pending.future;
      final c = cubit();
      await add(c, found(image: image));
      await c.close();
      pending.complete(
        const ShoppingImageFetched('/selection/x.jpg', 'image/jpeg', 120),
      );
      await pumpEventQueue();
      expect(ShoppingSelectionStore.items.single.localImagePath, isNotNull);
    });
  });

  group('details', () {
    test(
      'updateDetails stores quantity, options, name, price and photo',
      () async {
        final c = cubit();
        await add(
          c,
          ShoppingProductManual(
            productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'),
            title: 'Bouilloire',
          ),
          merchantKey: 'amazon',
          merchantCode: 'amazon',
        );
        final localId = ShoppingSelectionStore.items.single.localId;

        final merged = await c.updateDetails(
          localId,
          quantity: 3,
          options: '  Noire,   1,7 L ',
          name: 'Bouilloire électrique',
          priceAmount: 29.99,
          priceCurrency: 'EUR',
          photoPath: '/tmp/dony_media_photo.jpg',
        );

        expect(merged, isFalse);
        final item = ShoppingSelectionStore.items.single;
        expect(item.localId, localId);
        expect(item.quantity, 3);
        expect(item.options, 'Noire, 1,7 L');
        expect(item.name, 'Bouilloire électrique');
        expect(item.priceAmount, 29.99);
        expect(item.priceCurrency, 'EUR');
        expect(images.adopted.single, (
          path: '/tmp/dony_media_photo.jpg',
          localId: localId,
        ));
        expect(item.localImagePath, '/selection/$localId.jpg');
        // La photo choisie est rangée dans le dossier de la sélection, puis
        // son original est effacé.
        expect(images.discarded, ['/tmp/dony_media_photo.jpg']);
        expect(emitted(AnalyticsEvents.shoppingSelectionDetailsSaved).single, {
          'merchant': 'amazon',
          'quantity': 3,
          'with_options': true,
          'with_price': true,
          'merged': false,
        });
        await c.close();
      },
    );

    test('a price out of bounds or outside ISO 4217 is not kept', () async {
      final c = cubit();
      await add(c, found(price: null));
      final localId = ShoppingSelectionStore.items.single.localId;
      for (final (amount, currency) in [
        (0.0, 'EUR'),
        (100001.0, 'EUR'),
        (10.0, 'XYZ'),
        (120.0, 'RMB'),
      ]) {
        await c.updateDetails(
          localId,
          quantity: 1,
          options: null,
          priceAmount: amount,
          priceCurrency: currency,
        );
        expect(ShoppingSelectionStore.items.single.priceAmount, isNull);
      }
      await c.updateDetails(
        localId,
        quantity: 1,
        options: null,
        priceAmount: 15000,
        priceCurrency: 'XOF',
      );
      expect(ShoppingSelectionStore.items.single.priceAmount, 15000);
      expect(ShoppingSelectionStore.items.single.priceCurrency, 'XOF');
      await c.close();
    });

    test(
      'a line gone : nothing saved, the picked photo is discarded',
      () async {
        final c = cubit();
        expect(
          await c.updateDetails(
            'gone',
            quantity: 2,
            options: 'M',
            photoPath: '/tmp/p.jpg',
          ),
          isFalse,
        );
        expect(images.adopted, isEmpty);
        expect(images.discarded, ['/tmp/p.jpg']);
        expect(await c.detailsSkipped('gone'), isFalse);
        await c.close();
      },
    );

    test('asNewLine appends a second line with its own image file', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      final image = Uri.parse('https://static.zara.net/robe.jpg');
      await add(c, found(image: image));
      await pumpEventQueue();
      final first = ShoppingSelectionStore.items.single;
      await c.updateDetails(first.localId, quantity: 1, options: 'M');

      final result = await c.addFromRead(
        found(image: image),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        asNewLine: true,
      );
      await pumpEventQueue();

      expect(result, ShoppingSelectionAdd.added);
      expect(ShoppingSelectionStore.items, hasLength(2));
      final second = ShoppingSelectionStore.items.last;
      expect(second.localId, isNot(first.localId));
      expect(second.options, isNull);
      expect(c.state.addedLocalId, second.localId);
      expect(second.localImagePath, '/selection/${second.localId}.jpg');
      expect(
        ShoppingSelectionStore.items.first.localImagePath,
        '/selection/${first.localId}.jpg',
      );
      expect(
        emitted(AnalyticsEvents.shoppingSelectionItemAdded).last['variant'],
        isTrue,
      );
      await c.close();
    });

    test(
      'Passer after Ajouter une autre taille merges into quantity 2',
      () async {
        images.onFetch = (_, localId) =>
            ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
        final c = cubit();
        final image = Uri.parse('https://static.zara.net/robe.jpg');
        await add(c, found(image: image));
        await pumpEventQueue();
        final first = ShoppingSelectionStore.items.single;
        expect(await c.detailsSkipped(first.localId), isFalse);

        await c.addFromRead(
          found(image: image),
          merchantKey: 'zara',
          merchantCode: 'zara',
          merchantName: 'Zara',
          asNewLine: true,
        );
        await pumpEventQueue();
        final second = ShoppingSelectionStore.items.last;

        expect(await c.detailsSkipped(second.localId), isTrue);
        final kept = ShoppingSelectionStore.items.single;
        expect(kept.localId, first.localId);
        expect(kept.quantity, 2);
        expect(kept.localImagePath, '/selection/${first.localId}.jpg');
        expect(images.discarded, ['/selection/${second.localId}.jpg']);
        expect(c.state.notice, ShoppingSelectionNotice.merged);
        expect(emitted(AnalyticsEvents.shoppingSelectionDetailsSkipped), [
          {'merchant': 'zara', 'merged': false},
          {'merchant': 'zara', 'merged': true},
        ]);
        await c.close();
      },
    );

    test('updateDetails to the options of another line merges and deletes '
        'the merged image', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      final image = Uri.parse('https://static.zara.net/robe.jpg');
      await add(c, found(image: image));
      await pumpEventQueue();
      final first = ShoppingSelectionStore.items.single;
      await c.updateDetails(first.localId, quantity: 2, options: 'M');
      await c.addFromRead(
        found(image: image),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        asNewLine: true,
      );
      await pumpEventQueue();
      final second = ShoppingSelectionStore.items.last;

      // « m » : même précision une fois normalisée.
      expect(
        await c.updateDetails(second.localId, quantity: 3, options: ' m '),
        isTrue,
      );
      final kept = ShoppingSelectionStore.items.single;
      expect(kept.localId, first.localId);
      expect(kept.quantity, 5);
      expect(kept.localImagePath, '/selection/${first.localId}.jpg');
      expect(images.discarded, ['/selection/${second.localId}.jpg']);
      expect(c.state.notice, ShoppingSelectionNotice.merged);
      expect(emitted(AnalyticsEvents.shoppingSelectionDetailsSaved).last, {
        'merchant': 'zara',
        'quantity': 5,
        'with_options': true,
        'with_price': true,
        'merged': true,
      });
      await c.close();
    });

    test(
      'a photo picked on a line that merges goes to the kept line',
      () async {
        final c = cubit();
        await add(c, found());
        final first = ShoppingSelectionStore.items.single;
        await c.addFromRead(
          found(),
          merchantKey: 'zara',
          merchantCode: 'zara',
          merchantName: 'Zara',
          asNewLine: true,
        );
        final second = ShoppingSelectionStore.items.last;
        await c.updateDetails(
          second.localId,
          quantity: 1,
          options: null,
          photoPath: '/tmp/p.jpg',
        );
        expect(ShoppingSelectionStore.items, hasLength(1));
        expect(images.adopted.single.localId, first.localId);
        expect(
          ShoppingSelectionStore.items.single.localImagePath,
          '/selection/${first.localId}.jpg',
        );
        await c.close();
      },
    );

    test('the kept line without an image takes the merged one', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      await add(c, found());
      final first = ShoppingSelectionStore.items.single;
      await c.addFromRead(
        found(image: Uri.parse('https://static.zara.net/robe.jpg')),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        asNewLine: true,
      );
      await pumpEventQueue();
      final second = ShoppingSelectionStore.items.last;
      expect(await c.detailsSkipped(second.localId), isTrue);
      expect(
        ShoppingSelectionStore.items.single.localImagePath,
        '/selection/${second.localId}.jpg',
      );
      expect(ShoppingSelectionStore.items.single.localId, first.localId);
      expect(images.discarded, isEmpty);
      await c.close();
    });

    test("removing one of two lines of the same product keeps the other's "
        'image', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      final image = Uri.parse('https://static.zara.net/robe.jpg');
      await add(c, found(image: image));
      await pumpEventQueue();
      final first = ShoppingSelectionStore.items.single;
      await c.updateDetails(first.localId, quantity: 1, options: 'M');
      await c.addFromRead(
        found(image: image),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
        asNewLine: true,
      );
      await pumpEventQueue();
      final second = ShoppingSelectionStore.items.last;
      await c.updateDetails(second.localId, quantity: 1, options: 'L');

      await c.remove(second.localId);

      expect(images.discarded, ['/selection/${second.localId}.jpg']);
      expect(
        ShoppingSelectionStore.items.single.localImagePath,
        '/selection/${first.localId}.jpg',
      );
      await c.close();
    });

    test('a page download still running for the same line never replaces '
        'the photo picked in the details sheet', () async {
      final download = Completer<ShoppingImageFetch>();
      images.onFetch = (_, _) => download.future;
      final c = cubit();
      await add(
        c,
        found(
          url: 'https://www.amazon.fr/dp/B0C1ABCD23',
          image: Uri.parse('https://m.media-amazon.com/bouilloire.jpg'),
        ),
        merchantKey: 'amazon',
        merchantCode: 'amazon',
      );
      final localId = ShoppingSelectionStore.items.single.localId;
      await c.updateDetails(
        localId,
        quantity: 1,
        options: null,
        photoPath: '/tmp/dony_media_photo.jpg',
      );
      final photoPath = '/selection/$localId.jpg';
      expect(ShoppingSelectionStore.items.single.localImagePath, photoPath);

      download.complete(
        ShoppingImageFetched('/selection/$localId-page.jpg', 'image/jpeg', 90),
      );
      await pumpEventQueue();
      expect(ShoppingSelectionStore.items.single.localImagePath, photoPath);
      expect(images.discarded, isNot(contains(photoPath)));
      await c.close();
    });

    test('details analytics carry only numbers, booleans and codes', () async {
      final c = cubit();
      await add(
        c,
        found(
          url: 'https://boutique-secrete.example/robe',
          name: 'Robe secrète',
        ),
        merchantKey: 'boutique-secrete.example',
        merchantCode: null,
      );
      await add(c, found());
      for (final item in ShoppingSelectionStore.items) {
        await c.updateDetails(
          item.localId,
          quantity: 2,
          options: 'M, bleu, pour Awa',
          name: 'Robe secrète de Awa',
          priceAmount: 12,
          priceCurrency: 'EUR',
        );
        await c.detailsSkipped(item.localId);
      }
      final calls = verify(
        () => analytics.logEvent(
          captureAny(),
          properties: captureAny(named: 'properties'),
        ),
      ).captured;
      final details = [
        for (var i = 0; i < calls.length; i += 2)
          if (calls[i] == AnalyticsEvents.shoppingSelectionDetailsSaved ||
              calls[i] == AnalyticsEvents.shoppingSelectionDetailsSkipped)
            calls[i + 1] as Map<String, Object>,
      ];
      expect(details, hasLength(4));
      for (final properties in details) {
        for (final MapEntry(:key, :value) in properties.entries) {
          if (key == 'merchant') {
            expect(value, 'zara');
            continue;
          }
          expect(value is num || value is bool, isTrue, reason: key);
        }
        final text = properties.values.join('|');
        expect(text, isNot(contains('Awa')));
        expect(text, isNot(contains('bleu')));
        expect(text, isNot(contains('secr')));
        expect(text, isNot(contains('http')));
      }
      await c.close();
    });
  });

  group('remove', () {
    test('removes the item, discards its file, logs the count', () async {
      images.onFetch = (_, localId) =>
          ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 120);
      final c = cubit();
      await add(c, found(image: Uri.parse('https://static.zara.net/robe.jpg')));
      await add(c, found(url: 'https://www.zara.com/fr/fr/jupe-p2.html'));
      await pumpEventQueue();
      final robe = ShoppingSelectionStore.items.first;

      await c.remove(robe.localId);

      expect(ShoppingSelectionStore.items, hasLength(1));
      expect(images.discarded, [robe.localImagePath]);
      expect(emitted(AnalyticsEvents.shoppingSelectionItemRemoved).single, {
        'merchant': 'zara',
        'count': 1,
      });
      // Déjà retiré : rien de plus.
      await c.remove(robe.localId);
      expect(images.discarded, hasLength(1));
      await c.close();
    });
  });

  test('selectionOpened : counts only, never a shop name nor a host', () async {
    final c = cubit();
    await add(c, found());
    await add(c, found(url: 'https://www.zara.com/fr/fr/jupe-p2.html'));
    await add(
      c,
      found(url: 'https://boutique-secrete.example/robe'),
      merchantKey: 'boutique-secrete.example',
      merchantCode: null,
    );
    c.selectionOpened();
    expect(emitted(AnalyticsEvents.shoppingSelectionOpened).single, {
      'count': 3,
      'merchants': 2,
    });
    await c.close();
  });

  test('merchantSwitched logs the target code and the count only', () async {
    final c = cubit();
    await add(c, found());
    c.merchantSwitched('shein');
    expect(emitted(AnalyticsEvents.shoppingSelectionMerchantSwitched).single, {
      'merchant': 'shein',
      'count': 1,
    });
    await c.close();
  });

  test('merchantSwitched : a malformed code is never sent', () async {
    final c = cubit();
    c.merchantSwitched('https://boutique.example/?token=abc');
    expect(emitted(AnalyticsEvents.shoppingSelectionMerchantSwitched).single, {
      'count': 0,
    });
    await c.close();
  });

  group('find a traveler', () {
    test('findTraveler drafts only that merchant\'s items', () async {
      final c = cubit();
      await add(c, found());
      await add(c, found(url: 'https://www.zara.com/fr/fr/jupe-p2.html'));
      await add(
        c,
        found(url: 'https://www.amazon.fr/dp/B0C1ABCD23'),
        merchantKey: 'amazon',
        merchantCode: 'amazon',
      );

      final draft = c.findTraveler('zara');
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.items, ShoppingSelectionStore.forMerchant('zara'));
      expect(draft.items, hasLength(2));
      expect(draft.createdAt, now);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'merchant': 'zara',
        'items': 2,
        'surface': 'sheet',
      });
      await c.close();
    });

    test('draft carries one shop : the other shop stays in the selection, '
        'merchantCodes is its single code', () async {
      final c = cubit();
      await add(c, found());
      await add(
        c,
        found(url: 'https://www.amazon.fr/dp/B0C1ABCD23'),
        merchantKey: 'amazon',
        merchantCode: 'amazon',
      );

      final draft = c.findTraveler('amazon');
      expect(draft.merchantCodes, ['amazon']);
      expect({for (final i in draft.items) i.merchantKey}, {'amazon'});
      // La boutique Zara reste dans la sélection, à proposer ensuite.
      expect(ShoppingSelectionStore.forMerchant('zara'), hasLength(1));
      await c.close();
    });

    test('without items : the site merchant code and name are drafted, '
        'items 0', () async {
      final c = cubit();
      final draft = c.findTraveler(
        'zara',
        siteMerchantCode: 'zara',
        siteMerchantName: 'Zara',
      );
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.items, isEmpty);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'merchant': 'zara',
        'items': 0,
        'surface': 'sheet',
      });
      await c.close();
    });

    test('site code that is not a code shape : neither drafted nor '
        'measured', () async {
      final c = cubit();
      final draft = c.findTraveler(
        'shop.example.com',
        siteMerchantCode: 'https://shop.example.com',
        siteMerchantName: 'shop.example.com',
      );
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'items': 0,
        'surface': 'sheet',
      });
      await c.close();
    });

    test('drafted from the home: measured with its surface', () async {
      final c = cubit();
      await add(c, found());
      c.findTraveler('zara', surface: 'home');
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'merchant': 'zara',
        'items': 1,
        'surface': 'home',
      });
      await c.close();
    });

    test('items win over the site : code and name of the first line', () async {
      final c = cubit();
      await add(c, found());
      final draft = c.findTraveler(
        'zara',
        siteMerchantCode: 'decathlon',
        siteMerchantName: 'Decathlon',
      );
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      await c.close();
    });

    test('other site : no shop code nor name in the draft, the host is '
        'never measured', () async {
      final c = cubit();
      await add(
        c,
        found(url: 'https://boutique-secrete.example/robe'),
        merchantKey: 'boutique-secrete.example',
        merchantCode: null,
      );
      final draft = c.findTraveler('boutique-secrete.example');
      expect(draft.merchantKey, 'boutique-secrete.example');
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(draft.items, hasLength(1));
      expect(draft.merchantCodes, ['other']);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'items': 1,
        'surface': 'sheet',
      });
      await c.close();
    });
  });

  group('added under the page title', () {
    /// Scripts lancés dans la page : seule la lecture en lance un, le
    /// lien et le titre de la page aucun.
    late List<String> scripts;
    late Uri? page;

    setUp(() {
      scripts = [];
      page = Uri.parse(
        'https://www.zara.com/fr/fr/robe-p1.html?v1=2&utm_source=x#top',
      );
    });

    ShoppingProductReader reader(Object envelope, {String? title}) =>
        ShoppingProductReader(
          runScript: (script) async {
            scripts.add(script);
            return envelope;
          },
          currentUrl: () async => page,
          title: () async => title,
        );

    Future<ShoppingSelectionAdd?> addPage(
      ShoppingSelectionCubit c,
      ShoppingProductReader r,
    ) => c.addFromPage(
      r,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
    );

    test('page without metadata is added under the page title with the real '
        'link', () async {
      final c = cubit();
      final result = await add(
        c,
        ShoppingProductManual(
          productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23?th=1'),
          title: 'Bouilloire électrique 1,7 L',
        ),
        merchantKey: 'amazon',
        merchantCode: 'amazon',
      );
      expect(result, ShoppingSelectionAdd.added);
      final item = ShoppingSelectionStore.items.single;
      expect(item.source, ShoppingItemSource.title);
      expect(item.name, 'Bouilloire électrique 1,7 L');
      expect(
        item.productUrl,
        Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23?th=1'),
      );
      expect(item.priceAmount, isNull);
      expect(item.priceCurrency, isNull);
      expect(item.imageSourceUrl, isNull);
      expect(c.state.notice, ShoppingSelectionNotice.added);
      expect(c.state.addedLocalId, item.localId);
      expect(images.fetches, isEmpty);
      expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded).single, {
        'merchant': 'amazon',
        'source': 'title',
        'read': 'no_metadata',
        'variant': false,
        'with_price': false,
        'with_image': false,
        'count': 1,
      });
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingSelectionReadFailed,
          properties: any(named: 'properties'),
        ),
      );
      await c.close();
    });

    test('payment frame and unreadable answer add from the title', () async {
      final c = cubit();
      await addPage(
        c,
        reader(
          '{"v":1,"blocked":true,"page":"https://www.zara.com/fr/fr/robe-p1.html"}',
          title: 'Robe midi | ZARA',
        ),
      );
      var item = ShoppingSelectionStore.items.single;
      expect(item.source, ShoppingItemSource.title);
      expect(item.name, 'Robe midi | ZARA');
      // Lien réel : la variante reste, suivi et fragment partent.
      expect(
        item.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
      );
      expect(c.state.notice, ShoppingSelectionNotice.added);
      // Le script de la lecture, et lui seul.
      expect(scripts, [kShoppingProductReaderScript]);

      page = Uri.parse('https://www.zara.com/fr/fr/jupe-p2.html');
      await addPage(c, reader('pas du json'));
      item = ShoppingSelectionStore.items.last;
      expect(ShoppingSelectionStore.items, hasLength(2));
      expect(item.source, ShoppingItemSource.title);
      expect(
        item.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/jupe-p2.html'),
      );
      expect(scripts, hasLength(2));
      expect(
        emitted(
          AnalyticsEvents.shoppingSelectionItemAdded,
        ).map((p) => p['read']),
        ['sensitivePage', 'invalidResult'],
      );
      await c.close();
    });

    test('sensitive page under a refused path adds nothing', () async {
      final c = cubit();
      page = Uri.parse('https://www.zara.com/fr/fr/account/reset-password');
      final r = reader('pas du json');
      // Le lecteur lui-même refuse le chemin (aucun script lancé).
      expect(await r.manualPrefill(), isNull);
      expect(
        await c.addFromRead(
          const ShoppingProductRefused(
            ShoppingProductReadFailure.sensitivePage,
          ),
          merchantKey: 'zara',
          merchantCode: 'zara',
          merchantName: 'Zara',
          fallback: await r.manualPrefill(),
        ),
        isNull,
      );
      expect(await addPage(c, r), isNull);
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(c.state.notice, isNot(ShoppingSelectionNotice.added));
      expect(scripts, isEmpty);
      await c.close();
    });

    test('empty title falls back to the shop name', () async {
      final c = cubit();
      await addPage(c, reader('pas du json'));
      expect(ShoppingSelectionStore.items.single.name, 'Zara');
      await c.close();
    });

    test('unreadable address gives readFailed and adds nothing', () async {
      final c = cubit();
      page = null;
      expect(await addPage(c, reader('pas du json')), isNull);
      expect(c.state.notice, ShoppingSelectionNotice.readFailed);
      expect(ShoppingSelectionStore.items, isEmpty);
      expect(scripts, isEmpty);
      expect(emitted(AnalyticsEvents.shoppingSelectionReadFailed).single, {
        'merchant': 'zara',
        'reason': 'invalidResult',
      });
      await c.close();
    });

    test('a second tap on a page with its details set never adds a line', () async {
      final c = cubit();
      const envelope =
          '{"v":1,"blocked":false,"page":"https://www.zara.com/fr/fr/robe-p1.html",'
          '"ld":[{"@type":"Product","name":"Robe"}],"meta":{},"canonical":null}';
      await addPage(c, reader(envelope));
      final first = ShoppingSelectionStore.items.single;
      await c.updateDetails(first.localId, quantity: 2, options: 'M');

      expect(await addPage(c, reader(envelope)), ShoppingSelectionAdd.replaced);
      final kept = ShoppingSelectionStore.items.single;
      expect(kept.localId, first.localId);
      expect(kept.quantity, 2);
      expect(kept.options, 'M');
      expect(c.state.notice, ShoppingSelectionNotice.replaced);
      expect(c.state.addedLocalId, first.localId);

      // Relue au titre seulement : la ligne gardée ne perd rien.
      await addPage(c, reader('pas du json', title: 'Autre titre'));
      expect(ShoppingSelectionStore.items.single.name, 'Robe');
      expect(c.state.notice, ShoppingSelectionNotice.replaced);
      expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded), hasLength(1));
      await c.close();
    });
  });
}
