import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/shopping/domain/shopping_request_items.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter_test/flutter_test.dart';

ShoppingSelectionItem _item({
  String name = 'Robe midi satinée',
  double? price = 39.95,
  String? currency = 'EUR',
  String url = 'https://www.zara.com/fr/fr/robe-p1.html',
  int quantity = 1,
  String? options,
}) => ShoppingSelectionItem(
  localId: 'item-1',
  merchantKey: 'zara',
  merchantCode: 'zara',
  merchantName: 'Zara',
  name: name,
  priceAmount: price,
  priceCurrency: currency,
  productUrl: Uri.parse(url),
  imageSourceUrl: Uri.parse('https://static.zara.net/robe.jpg'),
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 14, 10),
  quantity: quantity,
  options: options,
);

void main() {
  group('shoppingItemDetailsOf', () {
    test('article lu : nom, prix, devise, lien et clé d image', () {
      final d = shoppingItemDetailsOf(_item(), imageKey: 'bids/s-1/robe.jpg')!;
      expect(d.toJson(), {
        'name': 'Robe midi satinée',
        'priceAmount': 39.95,
        'priceCurrency': 'EUR',
        'productUrl': 'https://www.zara.com/fr/fr/robe-p1.html',
        'imageKey': 'bids/s-1/robe.jpg',
        'quantity': 1,
        // Lot 3 : code de la boutique de l'article.
        'merchantCode': 'zara',
      });
    });

    test('shoppingItemDetailsOf clamps quantity to 1..99 and cuts options '
        'at 120', () {
      expect(shoppingItemDetailsOf(_item(quantity: 0))!.quantity, 1);
      expect(shoppingItemDetailsOf(_item(quantity: -4))!.quantity, 1);
      expect(shoppingItemDetailsOf(_item(quantity: 100))!.quantity, 99);
      expect(shoppingItemDetailsOf(_item(quantity: 7))!.quantity, 7);
      final long = shoppingItemDetailsOf(
        _item(options: '  M,\n  bleu ${'x' * 200}'),
      )!;
      expect(long.options!.length, lessThanOrEqualTo(120));
      expect(long.options, startsWith('M, bleu x'));
      expect(shoppingItemDetailsOf(_item(options: '  '))!.options, isNull);
      expect(
        shoppingItemDetailsOf(_item(options: 'L, noir'))!.toJson(),
        containsPair('options', 'L, noir'),
      );
    });

    test('l adresse de l image du marchand ne part jamais', () {
      final json = shoppingItemDetailsOf(_item())!.toJson();
      expect('$json', isNot(contains('static.zara.net')));
      expect(json, isNot(contains('imageKey')));
    });

    test('prix arrondi à deux décimales avant l envoi', () {
      expect(shoppingItemDetailsOf(_item(price: 19.996))!.priceAmount, 20.0);
      expect(shoppingItemDetailsOf(_item(price: 9.994))!.priceAmount, 9.99);
    });

    test('prix arrondi à zéro : ni prix ni devise', () {
      final d = shoppingItemDetailsOf(_item(price: 0.004))!;
      expect(d.priceAmount, isNull);
      expect(d.priceCurrency, isNull);
    });

    test('devise hors de la forme ISO : ni prix ni devise ; minuscules '
        'remises en majuscules', () {
      for (final bad in ['EURO', 'E1R', '€']) {
        final d = shoppingItemDetailsOf(_item(currency: bad))!;
        expect(d.priceAmount, isNull, reason: bad);
        expect(d.priceCurrency, isNull, reason: bad);
      }
      expect(
        shoppingItemDetailsOf(_item(currency: 'eur'))!.priceCurrency,
        'EUR',
      );
    });

    test('devise hors ISO 4217 (RMB, NTD, GBX) : l article part sans prix, '
        'jamais un 422 sur toute la demande', () {
      for (final bad in ['RMB', 'NTD', 'GBX', 'rmb', 'XTS']) {
        final d = shoppingItemDetailsOf(_item(currency: bad));
        expect(d, isNotNull, reason: bad);
        expect(d!.name, 'Robe midi satinée');
        expect(d.priceAmount, isNull, reason: bad);
        expect(d.priceCurrency, isNull, reason: bad);
      }
      for (final ok in ['EUR', 'XOF', 'XAF', 'USD', 'MAD', 'AED', 'GBP']) {
        final d = shoppingItemDetailsOf(_item(currency: ok))!;
        expect(d.priceAmount, 39.95, reason: ok);
        expect(d.priceCurrency, ok);
      }
    });

    test('prix sans devise (ou l inverse) : ni l un ni l autre', () {
      final noCurrency = shoppingItemDetailsOf(_item(currency: null))!;
      expect(noCurrency.priceAmount, isNull);
      final noPrice = shoppingItemDetailsOf(_item(price: null))!;
      expect(noPrice.priceCurrency, isNull);
    });

    test('lien : le fragment est retiré', () {
      final d = shoppingItemDetailsOf(
        _item(url: 'https://www.zara.com/fr/fr/robe-p1.html?v=2#avis'),
      )!;
      expect(d.productUrl, 'https://www.zara.com/fr/fr/robe-p1.html?v=2');
    });

    test('lien de plus de 500 caractères sans fragment : article écarté', () {
      final long = 'https://www.zara.com/${'a' * 490}';
      expect(shoppingItemDetailsOf(_item(url: long)), isNull);
      // Un fragment qui seul dépasse est retiré : l'article part.
      final ok = 'https://www.zara.com/p1.html#${'a' * 490}';
      expect(
        shoppingItemDetailsOf(_item(url: ok))!.productUrl,
        'https://www.zara.com/p1.html',
      );
    });

    test('lien qui n est pas https ou porte des identifiants : écarté', () {
      for (final bad in [
        'http://www.zara.com/p1.html',
        'https://moi:secret@www.zara.com/p1.html',
      ]) {
        expect(shoppingItemDetailsOf(_item(url: bad)), isNull, reason: bad);
      }
    });

    test('nom : espaces regroupés, 200 caractères au plus, vide écarté', () {
      expect(
        shoppingItemDetailsOf(_item(name: '  Robe \n  midi  '))!.name,
        'Robe midi',
      );
      expect(shoppingItemDetailsOf(_item(name: 'N' * 250))!.name.length, 200);
      expect(shoppingItemDetailsOf(_item(name: '   ')), isNull);
    });

    test('clé d image vide : absente', () {
      final d = shoppingItemDetailsOf(_item(), imageKey: '  ')!;
      expect(d.imageKey, isNull);
    });
  });

  group('shoppingRequestRefusalOf', () {
    test('codes des articles : items', () {
      for (final code in [
        'shopping-invalid-item',
        'shopping-invalid-item-url',
        'shopping-too-many-items',
      ]) {
        expect(
          shoppingRequestRefusalOf(ValidationException('détail', code: code)),
          ShoppingRequestRefusal.items,
          reason: code,
        );
      }
    });

    test('preuve manquante : proof', () {
      expect(
        shoppingRequestRefusalOf(
          const ValidationException(
            'détail',
            code: 'shopping-cart-proof-required',
          ),
        ),
        ShoppingRequestRefusal.proof,
      );
    });

    test('422 générique sur un champ d un article : items', () {
      expect(
        shoppingRequestRefusalOf(
          const ValidationException(
            'Validation failed',
            code: 'validation',
            errors: {
              'shopping.items[0].name': ['size must be between 1 and 200'],
            },
          ),
        ),
        ShoppingRequestRefusal.items,
      );
    });

    test('422 générique sur un autre champ de l achat : incomplete', () {
      expect(
        shoppingRequestRefusalOf(
          const ValidationException(
            'Validation failed',
            code: 'validation',
            errors: {
              'shopping.merchantName': ['must not be blank'],
            },
          ),
        ),
        ShoppingRequestRefusal.incomplete,
      );
    });

    test('autres erreurs : rien (catalogue habituel)', () {
      for (final error in <Object>[
        const ValidationException(
          'Validation failed',
          code: 'validation',
          errors: {
            'recipientPhone': ['invalid'],
          },
        ),
        const ValidationException('x', code: 'invalid-photo-key'),
        const ValidationException('x', code: 'shopping-delivery-too-late'),
        const ConflictException('x', code: 'announcement-not-active'),
        const OfflineException(),
        StateError('x'),
      ]) {
        expect(shoppingRequestRefusalOf(error), isNull, reason: '$error');
      }
    });
  });
}
