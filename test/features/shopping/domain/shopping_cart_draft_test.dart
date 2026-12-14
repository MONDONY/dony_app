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

  test('brouillon sans lien : permis (page illisible ou page de départ)', () {
    final draft = ShoppingCartDraft(
      merchantCode: 'zara',
      merchantName: 'Zara',
      createdAt: DateTime(2026, 12, 14, 10),
    );
    expect(draft.cartUrl, isNull);
  });

  group('shoppingCartDraftUrl', () {
    final start = Uri.parse('https://www.zara.com/fr/');

    test('schéma, hôte et chemin seulement : ni paramètres, ni fragment, ni '
        'identifiant (jetons de caisse)', () {
      expect(
        shoppingCartDraftUrl(
          Uri.parse(
            'https://user:pass@www.zara.com/fr/panier?session=secret#caisse',
          ),
          startUrl: start,
        ),
        Uri.parse('https://www.zara.com/fr/panier'),
      );
    });

    test('chemin encodé gardé tel quel, port explicite gardé', () {
      expect(
        shoppingCartDraftUrl(
          Uri.parse('https://www.zara.com/fr/caf%C3%A9%20x/?a=1'),
          startUrl: start,
        ),
        Uri.parse('https://www.zara.com/fr/caf%C3%A9%20x/'),
      );
      expect(
        shoppingCartDraftUrl(
          Uri.parse('https://shop.example.com:8443/panier?t=1'),
          startUrl: start,
        ),
        Uri.parse('https://shop.example.com:8443/panier'),
      );
    });

    test('page absente ou pas en https : nul, jamais l adresse de départ', () {
      for (final page in <Uri?>[
        null,
        Uri.parse('http://www.zara.com/fr/panier'),
        Uri.parse('https:///panier'),
        Uri.parse('about:blank'),
      ]) {
        expect(shoppingCartDraftUrl(page, startUrl: start), isNull);
      }
    });

    test('page de départ, comparée sans paramètres, fragment ni barre '
        'finale : nul', () {
      for (final page in [
        'https://www.zara.com/fr/',
        'https://www.zara.com/fr',
        'https://www.zara.com/fr/?utm=1',
        'https://www.zara.com/fr#haut',
        'https://WWW.ZARA.COM/fr/',
      ]) {
        expect(
          shoppingCartDraftUrl(
            Uri.parse(page),
            startUrl: Uri.parse('https://www.zara.com/fr/?ref=app'),
          ),
          isNull,
          reason: page,
        );
      }
      // Site sans chemin : `https://www.amazon.fr` vaut `https://www.amazon.fr/`.
      expect(
        shoppingCartDraftUrl(
          Uri.parse('https://www.amazon.fr'),
          startUrl: Uri.parse('https://www.amazon.fr/'),
        ),
        isNull,
      );
    });

    test('autre page du même site, ou même chemin sur un autre hôte : '
        'gardée', () {
      expect(
        shoppingCartDraftUrl(
          Uri.parse('https://www.zara.com/fr/panier'),
          startUrl: start,
        ),
        Uri.parse('https://www.zara.com/fr/panier'),
      );
      expect(
        shoppingCartDraftUrl(
          Uri.parse('https://m.zara.com/fr/'),
          startUrl: start,
        ),
        Uri.parse('https://m.zara.com/fr/'),
      );
    });

    test('sans adresse de départ connue : lien nettoyé quand même', () {
      expect(
        shoppingCartDraftUrl(
          Uri.parse('https://shop.example.com/panier?t=secret'),
          startUrl: null,
        ),
        Uri.parse('https://shop.example.com/panier'),
      );
    });
  });
}
