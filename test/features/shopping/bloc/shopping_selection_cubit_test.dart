import 'dart:async';

import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

/// « Ajouter à ma sélection » : ce qu'une lecture de fiche produit devient
/// (article ajouté, remplacé, sélection pleine, refus), le message affiché et
/// les mesures, qui ne portent jamais un nom ni une adresse.
void main() {
  late _MockAnalytics analytics;
  final now = DateTime(2026, 12, 14, 10);

  setUp(() {
    ShoppingSelectionStore.clear();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  tearDown(ShoppingSelectionStore.clear);

  ShoppingSelectionCubit cubit() =>
      ShoppingSelectionCubit(analytics, clock: () => now);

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
          ShoppingSelectionNotice.notProductPage,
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
}
