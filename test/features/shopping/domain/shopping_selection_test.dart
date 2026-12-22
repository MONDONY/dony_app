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
    int quantity = 1,
    String? options,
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
    quantity: quantity,
    options: options,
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

  test('same link, different options are two lines', () {
    expect(
      ShoppingSelectionStore.add(item('a', options: 'M, Bleu')),
      ShoppingSelectionAdd.added,
    );
    expect(
      ShoppingSelectionStore.add(item('b', options: 'L, Bleu')),
      ShoppingSelectionAdd.added,
    );
    expect(ShoppingSelectionStore.add(item('c')), ShoppingSelectionAdd.added);
    expect(ShoppingSelectionStore.items, hasLength(3));
  });

  test('same link and options differing by case and spaces is one line', () {
    ShoppingSelectionStore.add(item('a', options: 'M, Bleu', quantity: 3));
    final result = ShoppingSelectionStore.add(
      item('b', options: ' m,  bleu ', name: 'Robe relue'),
    );
    expect(result, ShoppingSelectionAdd.replaced);
    expect(ShoppingSelectionStore.items, hasLength(1));
    final line = ShoppingSelectionStore.items.single;
    expect(line.localId, 'a');
    expect(line.name, 'Robe relue');
    // La ligne garde sa quantité et ses précisions.
    expect(line.quantity, 3);
    expect(line.options, 'M, Bleu');
    expect(
      ShoppingSelectionStore.byLineKey(item('x', options: 'm, bleu').lineKey),
      line,
    );
  });

  test('asNewLine appends even when the key exists', () {
    ShoppingSelectionStore.add(item('a'));
    expect(
      ShoppingSelectionStore.add(item('b'), asNewLine: true),
      ShoppingSelectionAdd.added,
    );
    expect(ShoppingSelectionStore.items.map((i) => i.localId), ['a', 'b']);

    // Pleine, même une nouvelle ligne est refusée.
    ShoppingSelectionStore.clear();
    for (var i = 0; i < ShoppingSelectionStore.maxItems; i++) {
      ShoppingSelectionStore.add(
        item('$i', url: 'https://www.zara.com/fr/fr/robe-p$i.html'),
      );
    }
    expect(
      ShoppingSelectionStore.add(
        item('new', url: 'https://www.zara.com/fr/fr/robe-p5.html'),
        asNewLine: true,
      ),
      ShoppingSelectionAdd.full,
    );
  });

  test('linesForPage matches the cleaned page', () {
    ShoppingSelectionStore.add(
      item('a', url: 'https://www.zara.com/fr/fr/robe-p1.html?v1=1'),
    );
    ShoppingSelectionStore.add(
      item(
        'b',
        url: 'https://www.zara.com/fr/fr/robe-p1.html?v1=1',
        options: 'L',
      ),
    );
    ShoppingSelectionStore.add(
      item('c', url: 'https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
    );
    expect(
      ShoppingSelectionStore.linesForPage(
        Uri.parse(
          'https://www.zara.com/fr/fr/robe-p1.html?v1=1&utm_source=x#avis',
        ),
      ).map((i) => i.localId),
      ['a', 'b'],
    );
    expect(ShoppingSelectionStore.linesForPage(null), isEmpty);
    expect(
      ShoppingSelectionStore.linesForPage(
        Uri.parse('http://www.zara.com/fr/fr/robe-p1.html?v1=1'),
      ),
      isEmpty,
    );
  });

  test('updateDetails merging sums quantities capped at 99 and returns the '
      'line merged away', () {
    ShoppingSelectionStore.add(item('a', options: 'M', quantity: 60));
    ShoppingSelectionStore.add(item('b', options: 'L', quantity: 50));
    final result = ShoppingSelectionStore.updateDetails(
      'b',
      quantity: 50,
      options: ' m ',
    );
    expect(result, isNotNull);
    expect(result!.keptId, 'a');
    expect(result.mergedAway?.localId, 'b');
    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(ShoppingSelectionStore.items.single.quantity, 99);
    expect(ShoppingSelectionStore.items.single.localId, 'a');
  });

  test('updateDetails merge keeps the older line even when it is the one '
      'edited', () {
    ShoppingSelectionStore.add(item('a', options: 'L', quantity: 2));
    ShoppingSelectionStore.add(item('b', options: 'M', quantity: 3));
    final result = ShoppingSelectionStore.updateDetails(
      'a',
      quantity: 2,
      options: 'm',
    );
    expect(result!.keptId, 'a');
    expect(result.mergedAway?.localId, 'b');
    final line = ShoppingSelectionStore.items.single;
    expect(line.localId, 'a');
    expect(line.quantity, 5);
    expect(line.options, 'm');
  });

  test('merge into the older line takes the name and price entered when it '
      'has none', () {
    final titled = ShoppingSelectionItem(
      localId: 'a',
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      name: 'Robe midi | ZARA',
      priceAmount: null,
      priceCurrency: null,
      productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
      imageSourceUrl: null,
      source: ShoppingItemSource.title,
      addedAt: DateTime(2026, 12, 14, 10),
      options: 'M',
    );
    ShoppingSelectionStore.add(titled);
    ShoppingSelectionStore.add(
      titled.copyWith(localId: 'b', options: () => null),
      asNewLine: true,
    );
    final result = ShoppingSelectionStore.updateDetails(
      'b',
      quantity: 1,
      options: 'M',
      name: 'Robe midi satinée',
      priceAmount: 29.99,
      priceCurrency: 'EUR',
    );
    expect(result!.keptId, 'a');
    final line = ShoppingSelectionStore.items.single;
    expect(line.quantity, 2);
    expect(line.name, 'Robe midi satinée');
    expect(line.priceAmount, 29.99);
    expect(line.priceCurrency, 'EUR');

    // Ligne gardée lue sur sa fiche : son nom et son prix restent.
    ShoppingSelectionStore.clear();
    ShoppingSelectionStore.add(item('c', options: 'L'));
    ShoppingSelectionStore.add(item('d'), asNewLine: true);
    ShoppingSelectionStore.updateDetails(
      'd',
      quantity: 1,
      options: 'L',
      name: 'Autre nom',
      priceAmount: 5,
      priceCurrency: 'USD',
    );
    final kept = ShoppingSelectionStore.items.single;
    expect(kept.name, 'Robe midi satinée');
    expect(kept.priceAmount, 39.95);
    expect(kept.priceCurrency, 'EUR');
  });

  test('updateDetails bounds quantity, cleans options, sets name and price, '
      'and is null for a line gone', () {
    ShoppingSelectionStore.add(item('a'));
    final result = ShoppingSelectionStore.updateDetails(
      'a',
      quantity: 150,
      options: '  Taille\u200B M ${'x' * 200}',
      name: 'Robe renommée',
      priceAmount: 12.5,
      priceCurrency: 'USD',
    );
    expect(result!.keptId, 'a');
    expect(result.mergedAway, isNull);
    final line = ShoppingSelectionStore.items.single;
    expect(line.quantity, 99);
    expect(line.options!.length, lessThanOrEqualTo(120));
    expect(line.options, startsWith('Taille M x'));
    expect(line.name, 'Robe renommée');
    expect(line.priceAmount, 12.5);
    expect(line.priceCurrency, 'USD');

    ShoppingSelectionStore.updateDetails('a', quantity: 0, options: '   ');
    final cleared = ShoppingSelectionStore.items.single;
    expect(cleared.quantity, 1);
    expect(cleared.options, isNull);
    // Sans nom ni prix donnés, ils restent.
    expect(cleared.name, 'Robe renommée');
    expect(cleared.priceAmount, 12.5);

    expect(
      ShoppingSelectionStore.updateDetails('zz', quantity: 1, options: null),
      isNull,
    );
  });

  test('toString never shows name, options nor url', () {
    final line = item('a', options: 'M, bleu, pour Awa', quantity: 2);
    for (final text in ['$line', line.toString()]) {
      expect(text, isNot(contains('Awa')));
      expect(text, isNot(contains('bleu')));
      expect(text, isNot(contains('Robe')));
      expect(text, isNot(contains('http')));
    }
    expect(kShoppingItemQuantityMax, 99);
    expect(kShoppingItemOptionsMaxChars, 120);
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
    expect(copy.quantity, 1);
    expect(copy, isNot(original));
    expect(original.copyWith(), original);

    final detailed = original.copyWith(quantity: 3, options: () => 'M');
    expect(detailed.quantity, 3);
    expect(detailed.options, 'M');
    expect(detailed.copyWith().options, 'M');
    expect(detailed.copyWith(options: () => null).options, isNull);
    expect(detailed, isNot(original));
  });

  group('article gardé sur le téléphone', () {
    final full = item(
      'a',
      quantity: 2,
      options: 'M',
    ).copyWith(localImagePath: '/data/app/shopping_selection/a.jpg');

    ShoppingSelectionItem? read(Object? json) =>
        ShoppingSelectionItem.fromJsonOrNull(json, imageDirectory: '/neuf');

    test(
      'aller et retour : tout revient, la photo dans le dossier du jour',
      () {
        expect(
          read(full.toJson()),
          full.copyWith(localImagePath: '/neuf/a.jpg'),
        );
        final bare = ShoppingSelectionItem(
          localId: 'b',
          merchantKey: 'shop.example.com',
          merchantCode: null,
          merchantName: 'shop.example.com',
          name: 'Bracelet',
          priceAmount: null,
          priceCurrency: null,
          productUrl: Uri.parse('https://shop.example.com/b'),
          imageSourceUrl: null,
          source: ShoppingItemSource.title,
          addedAt: DateTime(2026, 12, 14, 10),
        );
        expect(read(bare.toJson()), bare);
      },
    );

    test('la photo se garde par son nom de fichier, jamais son chemin', () {
      expect(full.toJson()['image'], 'a.jpg');
    });

    test('champ obligatoire absent ou lien non sûr : article refusé', () {
      for (final key in [
        'localId',
        'merchantKey',
        'merchantName',
        'name',
        'productUrl',
        'source',
        'addedAt',
      ]) {
        expect(read({...full.toJson()}..remove(key)), isNull, reason: key);
        expect(read({...full.toJson(), key: ''}), isNull, reason: '$key vide');
      }
      for (final url in [
        'http://www.zara.com/robe',
        'https://moi@zara.com/robe',
        'javascript:alert(1)',
      ]) {
        expect(read({...full.toJson(), 'productUrl': url}), isNull);
      }
      expect(read({...full.toJson(), 'source': 'parcel'}), isNull);
      expect(read('robe'), isNull);
      expect(read(null), isNull);
    });

    test('valeurs hors bornes : ramenées ou écartées, l’article reste', () {
      ShoppingSelectionItem? withValue(String key, Object? value) =>
          read({...full.toJson(), key: value});

      expect(withValue('quantity', 0)?.quantity, 1);
      expect(withValue('quantity', 500)?.quantity, 99);
      expect(withValue('quantity', 'deux')?.quantity, 1);
      expect(withValue('options', 'x' * 300)?.options?.length, 120);
      expect(withValue('options', '  ')?.options, isNull);
      // Prix et devise vont ensemble.
      expect(withValue('priceAmount', -3)?.priceAmount, isNull);
      expect(withValue('priceAmount', -3)?.priceCurrency, isNull);
      expect(withValue('priceCurrency', null)?.priceAmount, isNull);
      expect(
        withValue('imageSourceUrl', 'http://x.fr/a.jpg')?.imageSourceUrl,
        isNull,
      );
      // Un nom de fichier ne sort jamais du dossier des photos.
      expect(withValue('image', '../../secret')?.localImagePath, isNull);
      expect(withValue('image', '/etc/passwd')?.localImagePath, isNull);
    });
  });

  test('restore remplace la liste, 20 articles au plus', () {
    ShoppingSelectionStore.restore([
      for (var i = 0; i < 25; i++)
        item('$i', url: 'https://www.zara.com/fr/fr/robe-p$i.html'),
    ]);
    expect(ShoppingSelectionStore.items, hasLength(20));
  });
}
