import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

/// « Ajouter à ma sélection » : ce qu'une lecture de fiche produit devient
/// (article ajouté, remplacé, sélection pleine, refus), le message affiché et
/// les mesures, qui ne portent jamais un nom ni une adresse.
void main() {
  late _MockAnalytics analytics;
  late FakeShoppingImages images;
  final now = DateTime(2026, 12, 14, 10);

  setUp(() {
    ShoppingSelectionStore.clear();
    ShoppingCartDraftStore.clear();
    images = FakeShoppingImages();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  tearDown(() {
    ShoppingSelectionStore.clear();
    ShoppingCartDraftStore.clear();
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
    expect(c.state.busy, isFalse);
    expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded).single, {
      'merchant': 'zara',
      'source': 'page',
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

  test('refusals and manual page : notice per reason, nothing added', () async {
    final c = cubit();
    final cases = {
      ShoppingProductReadFailure.blockedPage:
          ShoppingSelectionNotice.notProductPage,
      ShoppingProductReadFailure.sensitivePage:
          ShoppingSelectionNotice.paymentPage,
      ShoppingProductReadFailure.pageChanged:
          ShoppingSelectionNotice.pageChanged,
      ShoppingProductReadFailure.invalidResult:
          ShoppingSelectionNotice.readFailed,
    };
    for (final MapEntry(key: reason, value: notice) in cases.entries) {
      expect(await add(c, ShoppingProductRefused(reason)), isNull);
      expect(c.state.notice, notice, reason: reason.name);
    }
    final manual = await add(
      c,
      ShoppingProductManual(
        productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'),
        title: 'Bouilloire électrique',
      ),
      merchantKey: 'amazon',
      merchantCode: 'amazon',
    );
    expect(manual, isNull);
    expect(c.state.notice, ShoppingSelectionNotice.noInfo);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(
      emitted(
        AnalyticsEvents.shoppingSelectionReadFailed,
      ).map((p) => p['reason']),
      [
        'blockedPage',
        'sensitivePage',
        'pageChanged',
        'invalidResult',
        'no_metadata',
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
      'manual',
      'blockedPage',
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
      'with_price': true,
      'with_image': true,
      'count': 1,
    });
    expect(added[1]['with_price'], isFalse);
    expect(added[1]['with_image'], isFalse);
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
      c.findTraveler('amazon.fr');
      expect(ShoppingCartDraftStore.current!.merchantCode, isNull);
      expect(ShoppingCartDraftStore.current!.items, hasLength(1));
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

  group('add by hand', () {
    final link = Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23');

    Future<ShoppingSelectionAdd?> manual(
      ShoppingSelectionCubit c, {
      String name = 'Bouilloire électrique',
      Uri? productUrl,
      double? price,
      String? currency,
      String? photo,
    }) => c.addManual(
      name: name,
      productUrl: productUrl ?? link,
      priceAmount: price,
      priceCurrency: currency,
      photoPath: photo,
      merchantKey: 'amazon',
      merchantCode: 'amazon',
      merchantName: 'Amazon',
    );

    test('a pasted link loses its session and tracking params', () async {
      final c = cubit();
      final result = await manual(
        c,
        productUrl: Uri.parse(
          'https://www.amazon.fr/dp/B0C1ABCD23?th=1&token=abc&sid=9'
          '&utm_source=x#avis',
        ),
      );
      expect(result, ShoppingSelectionAdd.added);
      expect(
        ShoppingSelectionStore.items.single.productUrl,
        Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23?th=1'),
      );
      await c.close();
    });

    test('added with source manual, photo copied under its localId', () async {
      final c = cubit();
      final result = await manual(
        c,
        name: '  Bouilloire   électrique ',
        price: 29.99,
        currency: 'EUR',
        photo: '/tmp/dony_media_photo.jpg',
      );

      expect(result, ShoppingSelectionAdd.added);
      final item = ShoppingSelectionStore.items.single;
      expect(item.source, ShoppingItemSource.manual);
      expect(item.name, 'Bouilloire électrique');
      expect(item.productUrl, link);
      expect(item.priceAmount, 29.99);
      expect(item.priceCurrency, 'EUR');
      expect(item.imageSourceUrl, isNull);
      expect(images.adopted.single.path, '/tmp/dony_media_photo.jpg');
      expect(images.adopted.single.localId, item.localId);
      expect(item.localImagePath, '/selection/${item.localId}.jpg');
      // La photo choisie est rangée dans le dossier de la sélection, puis
      // son original est effacé.
      expect(images.discarded, ['/tmp/dony_media_photo.jpg']);
      expect(c.state.notice, ShoppingSelectionNotice.added);
      expect(emitted(AnalyticsEvents.shoppingSelectionItemAdded).single, {
        'merchant': 'amazon',
        'source': 'manual',
        'with_price': true,
        'with_image': true,
        'count': 1,
      });
      await c.close();
    });

    test('price is optional, fragment dropped', () async {
      final c = cubit();
      final result = await manual(
        c,
        productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23#avis'),
      );
      expect(result, ShoppingSelectionAdd.added);
      final item = ShoppingSelectionStore.items.single;
      expect(item.priceAmount, isNull);
      expect(item.priceCurrency, isNull);
      expect(item.productUrl.hasFragment, isFalse);
      expect(images.adopted, isEmpty);
      await c.close();
    });

    test('bad input : nothing added', () async {
      final c = cubit();
      for (final bad in [
        () => manual(c, name: '   '),
        () => manual(c, productUrl: Uri.parse('http://www.amazon.fr/dp/x')),
        () => manual(c, productUrl: Uri.parse('https://u:p@amazon.fr/dp/x')),
        () => manual(
          c,
          productUrl: Uri.parse('https://www.amazon.fr/${'a' * 500}'),
        ),
        () => manual(c, price: 0, currency: 'EUR'),
        () => manual(c, price: 100001, currency: 'EUR'),
        () => manual(c, price: 10, currency: 'eur'),
        () => manual(c, price: 10),
      ]) {
        expect(await bad(), isNull);
      }
      expect(ShoppingSelectionStore.items, isEmpty);
      await c.close();
    });

    test('currency outside ISO 4217 (RMB) : the item is kept without a '
        'price', () async {
      final c = cubit();
      final result = await manual(c, price: 120, currency: 'RMB');
      expect(result, ShoppingSelectionAdd.added);
      final item = ShoppingSelectionStore.items.single;
      expect(item.name, 'Bouilloire électrique');
      expect(item.priceAmount, isNull);
      expect(item.priceCurrency, isNull);
      expect(
        emitted(
          AnalyticsEvents.shoppingSelectionItemAdded,
        ).single['with_price'],
        isFalse,
      );

      await manual(
        c,
        productUrl: Uri.parse('https://www.amazon.fr/dp/XOF1'),
        price: 15000,
        currency: 'XOF',
      );
      expect(ShoppingSelectionStore.items.last.priceCurrency, 'XOF');
      expect(ShoppingSelectionStore.items.last.priceAmount, 15000);
      await c.close();
    });

    test('a page download still running for the same item never replaces '
        'the photo picked by hand', () async {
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
      expect(images.fetches.single.localId, localId);

      // La page ne se relit pas bien : l'article est repris à la main, avec
      // sa photo, pendant que l'image de la page se télécharge encore.
      expect(
        await manual(c, photo: '/tmp/dony_media_photo.jpg'),
        ShoppingSelectionAdd.replaced,
      );
      final manualPath = '/selection/$localId.jpg';
      expect(ShoppingSelectionStore.items.single.localImagePath, manualPath);

      download.complete(
        ShoppingImageFetched('/selection/$localId-page.jpg', 'image/jpeg', 90),
      );
      await pumpEventQueue();
      expect(ShoppingSelectionStore.items.single.localImagePath, manualPath);
      // La photo choisie n'est pas effacée par l'image de la page arrivée
      // après elle.
      expect(images.discarded, isNot(contains(manualPath)));
      await c.close();
    });

    test('a page download failing after a photo picked by hand : no image '
        'failure measured', () async {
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
      await manual(c, photo: '/tmp/dony_media_photo.jpg');
      download.complete(
        const ShoppingImageFetchFailed(ShoppingImageFailure.httpError),
      );
      await pumpEventQueue();
      expect(ShoppingSelectionStore.items.single.localImagePath, isNotNull);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingSelectionImageFailed,
          properties: any(named: 'properties'),
        ),
      );
      await c.close();
    });

    test('link of another site than the one open : « Autre site » under '
        'its host', () async {
      final c = cubit();
      await c.addManual(
        name: 'Robe midi',
        productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
        merchantKey: 'amazon',
        merchantCode: 'amazon',
        merchantName: 'Amazon',
        siteHost: 'www.amazon.fr',
      );
      final item = ShoppingSelectionStore.items.single;
      expect(item.merchantKey, 'zara.com');
      expect(item.merchantCode, isNull);
      expect(item.merchantName, 'zara.com');
      expect(
        emitted(AnalyticsEvents.shoppingSelectionItemAdded).single,
        isNot(contains('merchant')),
      );
      await c.close();
    });

    test(
      'selection full : full notice, the picked photo is discarded',
      () async {
        final c = cubit();
        for (var i = 0; i < ShoppingSelectionStore.maxItems; i++) {
          await manual(c, productUrl: Uri.parse('https://www.amazon.fr/dp/$i'));
        }
        expect(await manual(c, photo: '/tmp/p.jpg'), ShoppingSelectionAdd.full);
        expect(c.state.notice, ShoppingSelectionNotice.full);
        expect(images.adopted, isEmpty);
        expect(images.discarded, ['/tmp/p.jpg']);
        await c.close();
      },
    );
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

      c.findTraveler('zara');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantKey, 'zara');
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
      expect(draft.items, ShoppingSelectionStore.forMerchant('zara'));
      expect(draft.items, hasLength(2));
      expect(draft.createdAt, now);
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'merchant': 'zara',
        'items': 2,
      });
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
      c.findTraveler('boutique-secrete.example');

      final draft = ShoppingCartDraftStore.current!;
      expect(draft.merchantKey, 'boutique-secrete.example');
      expect(draft.merchantCode, isNull);
      expect(draft.merchantName, isNull);
      expect(draft.items, hasLength(1));
      expect(emitted(AnalyticsEvents.shoppingFindTravelerTapped).single, {
        'items': 1,
      });
      await c.close();
    });
  });

  group('manual prefill after a failed read', () {
    /// Scripts lancés dans la page : seule la lecture en lance un, le
    /// préremplissage de l'ajout à la main aucun.
    late List<String> scripts;

    setUp(() => scripts = []);

    ShoppingProductReader reader(Object envelope, {String? title}) =>
        ShoppingProductReader(
          runScript: (script) async {
            scripts.add(script);
            return envelope;
          },
          currentUrl: () async =>
              Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2#top'),
          title: () async => title,
        );

    test('payment frame : paymentPage with the page link and title', () async {
      final c = cubit();
      await c.addFromPage(
        reader(
          '{"v":1,"blocked":true,"page":"https://www.zara.com/fr/fr/robe-p1.html"}',
          title: 'Robe midi | ZARA',
        ),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
      );
      expect(c.state.notice, ShoppingSelectionNotice.paymentPage);
      // Lien réel : la variante reste, le fragment part (lot 2c).
      expect(
        c.state.manual?.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
      );
      expect(c.state.manual?.title, 'Robe midi | ZARA');
      // Le script de la lecture, et lui seul : le préremplissage n'en lance
      // aucun (il ne lit que l'adresse et le titre de la WebView).
      expect(scripts, [kShoppingProductReaderScript]);
      expect(scripts.skip(1), isEmpty);
      await c.close();
    });

    test('unreadable result : readFailed with the page link', () async {
      final c = cubit();
      await c.addFromPage(
        reader('pas du json'),
        merchantKey: 'zara',
        merchantCode: 'zara',
        merchantName: 'Zara',
      );
      expect(c.state.notice, ShoppingSelectionNotice.readFailed);
      // Lien réel : la variante reste, le fragment part (lot 2c).
      expect(
        c.state.manual?.productUrl,
        Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
      );
      expect(c.state.manual?.title, isEmpty);
      expect(scripts, [kShoppingProductReaderScript]);
      expect(scripts.skip(1), isEmpty);
      await c.close();
    });

    test('page without the item details : noInfo with the read link', () async {
      final c = cubit();
      final manual = ShoppingProductManual(
        productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'),
        title: 'Bouilloire',
      );
      await add(c, manual, merchantKey: 'amazon', merchantCode: 'amazon');
      expect(c.state.notice, ShoppingSelectionNotice.noInfo);
      expect(c.state.manual, same(manual));

      // Le geste suivant efface la proposition.
      await add(c, found());
      expect(c.state.manual, isNull);
      await c.close();
    });

    test('page changed or cart page : no manual proposal', () async {
      final c = cubit();
      await add(
        c,
        const ShoppingProductRefused(ShoppingProductReadFailure.pageChanged),
      );
      expect(c.state.manual, isNull);
      await add(
        c,
        const ShoppingProductRefused(ShoppingProductReadFailure.blockedPage),
      );
      expect(c.state.manual, isNull);
      await c.close();
    });
  });
}
