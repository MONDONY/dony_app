import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sélection Yadony de la session : en mémoire, 20 articles au plus, un
/// même article remplacé plutôt que doublé.
void main() {
  setUp(ShoppingSelectionStore.clear);
  tearDown(ShoppingSelectionStore.clear);

  ShoppingSelectionItem item(
    String id, {
    String url = 'https://www.zara.com/fr/fr/robe-p1.html',
    String merchantKey = 'zara',
    String? merchantCode = 'zara',
    String name = 'Robe midi satinée',
  }) => ShoppingSelectionItem(
    localId: id,
    merchantKey: merchantKey,
    merchantCode: merchantCode,
    merchantName: 'Zara',
    name: name,
    priceAmount: 39.95,
    priceCurrency: 'EUR',
    productUrl: Uri.parse(url),
    imageSourceUrl: Uri.parse('https://static.zara.net/robe.jpg'),
    source: ShoppingItemSource.page,
    addedAt: DateTime(2026, 12, 14, 10),
  );

  test('21st item is refused as full', () {
    for (var i = 0; i < ShoppingSelectionStore.maxItems; i++) {
      expect(
        ShoppingSelectionStore.add(
          item('$i', url: 'https://www.zara.com/fr/fr/robe-p$i.html'),
        ),
        ShoppingSelectionAdd.added,
      );
    }
    expect(
      ShoppingSelectionStore.add(
        item('21', url: 'https://www.zara.com/fr/fr/robe-p21.html'),
      ),
      ShoppingSelectionAdd.full,
    );
    expect(ShoppingSelectionStore.items, hasLength(20));
    expect(ShoppingSelectionStore.maxItems, 20);

    // Plein, un article déjà présent se remplace quand même.
    expect(
      ShoppingSelectionStore.add(
        item('again', url: 'https://www.zara.com/fr/fr/robe-p3.html'),
      ),
      ShoppingSelectionAdd.replaced,
    );
    expect(ShoppingSelectionStore.items, hasLength(20));
  });

  test('same product url replaces', () {
    ShoppingSelectionStore.add(
      item('a', url: 'https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
    );
    ShoppingSelectionStore.add(
      item('b', url: 'https://www.zara.com/fr/fr/jupe-p2.html'),
    );
    final result = ShoppingSelectionStore.add(
      item(
        'c',
        url: 'https://WWW.zara.com/fr/fr/robe-p1.html/?v1=2#avis',
        name: 'Robe mise à jour',
      ),
    );
    expect(result, ShoppingSelectionAdd.replaced);
    // Remplacé à sa place, sous son ANCIEN identifiant local (l'image
    // téléchargée est rangée sous ce nom).
    expect(ShoppingSelectionStore.items.map((i) => i.localId), ['a', 'b']);
    expect(ShoppingSelectionStore.items.first.name, 'Robe mise à jour');

    // Une autre variante (paramètre différent) est un autre article.
    expect(
      ShoppingSelectionStore.add(
        item('d', url: 'https://www.zara.com/fr/fr/robe-p1.html?v1=3'),
      ),
      ShoppingSelectionAdd.added,
    );
  });

  test('toString never shows name nor url', () {
    final known = item('a');
    expect('$known', 'ShoppingSelectionItem(zara)');
    final other = item(
      'b',
      merchantKey: 'boutique-secrete.example',
      merchantCode: null,
      url: 'https://boutique-secrete.example/robe?token=abc',
    );
    for (final text in ['$known', '$other']) {
      expect(text, isNot(contains('Robe')));
      expect(text, isNot(contains('http')));
      expect(text, isNot(contains('static.zara.net')));
      expect(text, isNot(contains('secrete')));
    }
  });

  test('update, remove, removeAll, forMerchant, merchantKeys and clear', () {
    ShoppingSelectionStore.add(item('a', url: 'https://www.zara.com/a'));
    ShoppingSelectionStore.add(
      item(
        'b',
        url: 'https://www.asos.com/b',
        merchantKey: 'asos',
        merchantCode: 'asos',
      ),
    );
    ShoppingSelectionStore.add(item('c', url: 'https://www.zara.com/c'));
    ShoppingSelectionStore.add(
      item(
        'd',
        url: 'https://shop.example.com/d',
        merchantKey: 'shop.example.com',
        merchantCode: null,
      ),
    );

    expect(ShoppingSelectionStore.merchantKeys, [
      'zara',
      'asos',
      'shop.example.com',
    ]);
    expect(ShoppingSelectionStore.forMerchant('zara').map((i) => i.localId), [
      'a',
      'c',
    ]);

    final updated = ShoppingSelectionStore.items.first.copyWith(
      localImagePath: '/tmp/a.jpg',
    );
    ShoppingSelectionStore.update(updated);
    expect(ShoppingSelectionStore.items.first.localImagePath, '/tmp/a.jpg');
    expect(ShoppingSelectionStore.items.first.name, 'Robe midi satinée');

    // Un article inconnu ne s'ajoute pas par update.
    ShoppingSelectionStore.update(item('zz', url: 'https://www.zara.com/zz'));
    expect(ShoppingSelectionStore.items, hasLength(4));

    ShoppingSelectionStore.remove('a');
    expect(ShoppingSelectionStore.items.map((i) => i.localId), ['b', 'c', 'd']);

    ShoppingSelectionStore.removeAll(['b', 'd']);
    expect(ShoppingSelectionStore.items.map((i) => i.localId), ['c']);
    expect(ShoppingSelectionStore.merchantKeys, ['zara']);

    var notified = 0;
    void listener() => notified++;
    ShoppingSelectionStore.listenable.addListener(listener);
    ShoppingSelectionStore.clear();
    ShoppingSelectionStore.listenable.removeListener(listener);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(notified, 1);
  });

  test('items is a read-only view', () {
    ShoppingSelectionStore.add(item('a'));
    expect(
      () => ShoppingSelectionStore.items.add(item('b')),
      throwsUnsupportedError,
    );
  });

  test('copyWith keeps every field it is not given', () {
    final original = item('a');
    final copy = original.copyWith(name: 'Autre');
    expect(copy.name, 'Autre');
    expect(copy.localId, 'a');
    expect(copy.priceAmount, 39.95);
    expect(copy.source, ShoppingItemSource.page);
    expect(copy, isNot(original));
    expect(original.copyWith(), original);
  });
}
