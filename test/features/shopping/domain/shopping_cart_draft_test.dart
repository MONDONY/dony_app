import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter_test/flutter_test.dart';

ShoppingSelectionItem _item(String id, {String path = '/fr/robe-p1.html'}) =>
    ShoppingSelectionItem(
      localId: id,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      name: 'Robe midi satinée',
      priceAmount: 39.95,
      priceCurrency: 'EUR',
      productUrl: Uri.parse('https://www.zara.com$path?v1=secret'),
      imageSourceUrl: Uri.parse('https://static.zara.net/robe.jpg'),
      source: ShoppingItemSource.page,
      addedAt: DateTime(2026, 12, 14, 10),
    );

ShoppingCartDraft _draft({
  String? code = 'zara',
  String? name = 'Zara',
  String key = 'zara',
  List<ShoppingSelectionItem>? items,
}) => ShoppingCartDraft(
  merchantKey: key,
  merchantCode: code,
  merchantName: name,
  items: items ?? [_item('a'), _item('b', path: '/fr/jupe-p2.html')],
  createdAt: DateTime(2026, 12, 14, 10),
);

void main() {
  tearDown(ShoppingCartDraftStore.clear);

  test('vide au départ', () {
    expect(ShoppingCartDraftStore.current, isNull);
    expect(ShoppingCartDraftStore.listenable.value, isNull);
  });

  test('set : le brouillon devient courant et les écouteurs sont prévenus', () {
    var calls = 0;
    void listener() => calls++;
    ShoppingCartDraftStore.listenable.addListener(listener);
    addTearDown(
      () => ShoppingCartDraftStore.listenable.removeListener(listener),
    );

    final draft = _draft();
    ShoppingCartDraftStore.set(draft);

    expect(ShoppingCartDraftStore.current, same(draft));
    expect(ShoppingCartDraftStore.listenable.value, same(draft));
    expect(calls, 1);
  });

  test('un nouveau brouillon remplace le précédent (autre boutique)', () {
    ShoppingCartDraftStore.set(_draft());
    final shein = _draft(code: 'shein', name: 'Shein', key: 'shein');
    ShoppingCartDraftStore.set(shein);
    expect(ShoppingCartDraftStore.current, same(shein));
  });

  test('clear : plus de brouillon', () {
    ShoppingCartDraftStore.set(_draft());
    ShoppingCartDraftStore.clear();
    expect(ShoppingCartDraftStore.current, isNull);
  });

  test('draft never carries a cart url', () {
    final draft = _draft();
    // Le champ du lien de panier n'existe plus : un lien de panier menait
    // à l'accueil du site, jamais au panier de l'expéditeur.
    expect(() => (draft as dynamic).cartUrl, throwsNoSuchMethodError);
    // Seuls les articles de la boutique portent un lien : celui de leur
    // fiche produit.
    expect(draft.merchantKey, 'zara');
    expect(draft.items.map((i) => i.localId), ['a', 'b']);
  });

  test('items : une copie figée, la sélection peut changer ensuite', () {
    final items = [_item('a')];
    final draft = _draft(items: items);
    items.add(_item('b', path: '/fr/jupe-p2.html'));
    expect(draft.items, hasLength(1));
    expect(() => draft.items.add(_item('c')), throwsUnsupportedError);
  });

  test('sans article : permis (la capture du panier reste la preuve)', () {
    final draft = _draft(items: const []);
    expect(draft.items, isEmpty);
  });

  test('toString shows neither name nor url', () {
    final text =
        '${_draft()} '
        '${_draft(code: null, name: null, key: 'boutique-secrete.example')}';
    for (final leak in [
      'http',
      'zara.com',
      'robe',
      'Robe',
      'secret',
      'Zara',
      'boutique',
    ]) {
      expect(text, isNot(contains(leak)), reason: text);
    }
    expect(text, contains('2'));
  });

  test(
    'merchantCodes: the one shop of the proposal, other for a free site',
    () {
      expect(_draft().merchantCodes, ['zara']);
      expect(
        _draft(code: null, name: null, key: 'boutique.example').merchantCodes,
        ['other'],
      );
    },
  );
}
