import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_merchant_search.dart';
import 'package:flutter_test/flutter_test.dart';

ShoppingMerchant _m(
  String code,
  String name, {
  List<String> categories = const ['fashion'],
  String? url,
  int order = 1,
}) => ShoppingMerchant(
  code: code,
  name: name,
  startUrl: Uri.parse(url ?? 'https://www.$code.fr/'),
  categories: categories,
  order: order,
);

void main() {
  final merchants = [
    _m('shein', 'Shein', url: 'https://fr.shein.com/'),
    _m('zara', 'Zara', url: 'https://www.zara.com/fr/'),
    _m(
      'amazon',
      'Amazon',
      categories: const ['fashion', 'electronics', 'home'],
      url: 'https://www.amazon.fr/',
    ),
    _m('hm', 'H&M', url: 'https://www2.hm.com/fr_fr/'),
    _m('sephora', 'Séphora', categories: const ['beauty', 'gaming']),
  ];

  group('filterShoppingMerchants', () {
    test('sans recherche ni catégorie : toutes, dans l ordre', () {
      expect(filterShoppingMerchants(merchants), merchants);
    });

    test('recherche par nom, sans casse ni accents', () {
      expect(
        filterShoppingMerchants(merchants, query: 'ZAR').map((m) => m.code),
        ['zara'],
      );
      expect(
        filterShoppingMerchants(merchants, query: 'sephora').map((m) => m.code),
        ['sephora'],
      );
      expect(
        filterShoppingMerchants(merchants, query: '  am ').map((m) => m.code),
        ['amazon'],
      );
    });

    test('« h&m », « hm » et « h m » trouvent H&M', () {
      for (final q in ['h&m', 'hm', 'h m', 'H & M']) {
        expect(
          filterShoppingMerchants(merchants, query: q).map((m) => m.code),
          ['hm'],
          reason: q,
        );
      }
    });

    test('aucune correspondance : liste vide', () {
      expect(filterShoppingMerchants(merchants, query: 'decathlon'), isEmpty);
    });

    test('catégorie : seules les boutiques qui la portent', () {
      expect(
        filterShoppingMerchants(
          merchants,
          category: 'electronics',
        ).map((m) => m.code),
        ['amazon'],
      );
    });

    test('catégorie et recherche se combinent', () {
      expect(
        filterShoppingMerchants(
          merchants,
          query: 'z',
          category: 'fashion',
        ).map((m) => m.code),
        ['zara', 'amazon'],
      );
      expect(
        filterShoppingMerchants(merchants, query: 'zara', category: 'beauty'),
        isEmpty,
      );
    });

    test('recherche faite seulement de signes : toutes', () {
      expect(filterShoppingMerchants(merchants, query: '&'), merchants);
    });
  });

  group('shoppingCategoriesOf', () {
    test('catégories connues dans l ordre fixe, inconnues ensuite', () {
      expect(shoppingCategoriesOf(merchants), [
        'fashion',
        'electronics',
        'beauty',
        'home',
        'gaming',
      ]);
    });

    test('vitrine embarquée : mode, électronique, maison, autre', () {
      expect(shoppingCategoriesOf(kEmbeddedShoppingMerchants), [
        'fashion',
        'electronics',
        'home',
        'other',
      ]);
    });

    test('liste vide', () {
      expect(shoppingCategoriesOf(const []), isEmpty);
    });
  });

  group('looksLikeShoppingLink', () {
    test('un nom de boutique n est pas un lien', () {
      for (final q in ['zara', 'h&m', 'H & M', '', '  ', 'la redoute']) {
        expect(looksLikeShoppingLink(q), isFalse, reason: q);
      }
    });

    test('adresse, schéma ou chemin : lien', () {
      for (final q in [
        'zara.com',
        'https://www.zara.com/fr/',
        'http://x.com',
        'javascript:alert(1)',
        'www.asos.com/fr',
      ]) {
        expect(looksLikeShoppingLink(q), isTrue, reason: q);
      }
    });

    // Recette du 17/12 (LIEN-03) : un texte de partage collé n'est pas un
    // nom de boutique.
    test('texte avec espaces qui porte un lien : lien', () {
      for (final q in [
        'Regarde ça https://zara.com/fr/x',
        'voir http://x.com',
        'HTTPS://www.zara.com/fr/ à voir',
        'Regarde zara.com/fr/x',
        'ma robe www.asos.com/fr',
        'boutique shop.example.com:8443/panier',
      ]) {
        expect(looksLikeShoppingLink(q), isTrue, reason: q);
      }
    });

    test('nom avec espaces, sans lien : pas un lien', () {
      for (final q in [
        'h m',
        'la redoute',
        'Mr. Price',
        'E.Leclerc drive',
        'robe 2.0',
        'H.M boutique',
      ]) {
        expect(looksLikeShoppingLink(q), isFalse, reason: q);
      }
    });
  });

  group('shoppingMerchantForUrl', () {
    test('même hôte, avec ou sans www', () {
      expect(
        shoppingMerchantForUrl(
          merchants,
          Uri.parse('https://zara.com/fr/robe-p123.html'),
        )?.code,
        'zara',
      );
      expect(
        shoppingMerchantForUrl(
          merchants,
          Uri.parse('https://www.amazon.fr/dp/B0123'),
        )?.code,
        'amazon',
      );
      expect(
        shoppingMerchantForUrl(
          merchants,
          Uri.parse('https://hm.com/fr_fr/'),
        )?.code,
        'hm',
      );
      expect(
        shoppingMerchantForUrl(
          merchants,
          Uri.parse('https://fr.shein.com/x'),
        )?.code,
        'shein',
      );
    });

    test('autre hôte : aucune boutique', () {
      expect(
        shoppingMerchantForUrl(
          merchants,
          Uri.parse('https://www.decathlon.fr/'),
        ),
        isNull,
      );
      expect(
        shoppingMerchantForUrl(
          merchants,
          Uri.parse('https://zara.com.evil.fr/'),
        ),
        isNull,
      );
    });
  });
}
