import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:flutter_test/flutter_test.dart';

ShoppingCartDraft _draft({String? code = 'zara', String? name = 'Zara'}) =>
    ShoppingCartDraft(
      merchantCode: code,
      merchantName: name,
      cartUrl: Uri.parse('https://www.zara.com/fr/panier?session=secret'),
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
    final shein = _draft(code: 'shein', name: 'Shein');
    ShoppingCartDraftStore.set(shein);
    expect(ShoppingCartDraftStore.current, same(shein));
  });

  test('clear : plus de brouillon', () {
    ShoppingCartDraftStore.set(_draft());
    ShoppingCartDraftStore.clear();
    expect(ShoppingCartDraftStore.current, isNull);
  });

  test('toString : jamais l adresse du panier', () {
    final text = '${_draft()} ${_draft(code: null, name: null)}';
    for (final leak in ['http', 'zara.com', 'panier', 'secret']) {
      expect(text, isNot(contains(leak)), reason: text);
    }
  });
}
