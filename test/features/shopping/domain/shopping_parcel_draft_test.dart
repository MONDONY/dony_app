import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:flutter_test/flutter_test.dart';

ShoppingItem _item({
  String? merchantCode = 'zara',
  String url = 'https://www.zara.com/fr/robe-p1.html',
  String? imageUrl = 'https://cdn.test/bids/s1/robe.jpg?X-Amz-Signature=a',
  int quantity = 1,
  String? options,
}) => ShoppingItem(
  id: 'i',
  position: 0,
  name: 'Robe en lin',
  priceAmount: 49.9,
  priceCurrency: 'EUR',
  productUrl: Uri.parse(url),
  imageUrl: imageUrl,
  quantity: quantity,
  options: options,
  merchantCode: merchantCode,
);

final _now = DateTime(2026, 12, 15, 10);

void main() {
  tearDown(ShoppingSelectionStore.clear);

  test('boutique de la vitrine : code, nom, prix, quantité et précisions '
      'gardés, hors de la sélection', () {
    final draft = shoppingDraftFromParcel(
      parcelId: 'bid-1',
      merchantCode: 'zara',
      merchantName: 'Zara',
      items: [
        _item(quantity: 3, options: 'Taille M'),
        _item(imageUrl: null),
      ],
      now: _now,
    )!;

    expect(draft.merchantKey, 'zara');
    expect(draft.merchantCode, 'zara');
    expect(draft.merchantName, 'Zara');
    expect(draft.merchantCodes, ['zara']);
    expect(draft.createdAt, _now);
    expect(draft.items.map((i) => i.localId), [
      'refait-bid-1-0',
      'refait-bid-1-1',
    ]);
    final first = draft.items.first;
    expect(first.name, 'Robe en lin');
    expect((first.priceAmount, first.priceCurrency), (49.9, 'EUR'));
    expect((first.quantity, first.options), (3, 'Taille M'));
    expect(first.productUrl.host, 'www.zara.com');
    expect(first.source, ShoppingItemSource.parcel);
    // Adresse signée à retélécharger, jamais un fichier local.
    expect(first.imageSourceUrl?.host, 'cdn.test');
    expect(first.localImagePath, isNull);
    expect(ShoppingSelectionStore.items, isEmpty);
  });

  test(
    'fil : sans code au niveau de la commande, celui du premier article',
    () {
      final draft = shoppingDraftFromParcel(
        parcelId: 'bid-1',
        merchantName: 'Zara',
        items: [_item()],
        now: _now,
      )!;
      expect(draft.merchantCode, 'zara');
      expect(draft.merchantName, 'Zara');
    },
  );

  test('autre site : hôte du lien, code « other », nom gardé sur les '
      'articles seulement', () {
    final draft = shoppingDraftFromParcel(
      parcelId: 'bid-1',
      merchantName: 'Ma Boutique',
      items: [_item(merchantCode: null, url: 'https://www.shop.example/p/1')],
      now: _now,
    )!;
    expect(draft.merchantKey, 'shop.example');
    expect(draft.merchantCode, isNull);
    expect(draft.merchantName, isNull);
    expect(draft.merchantCodes, ['other']);
    expect(draft.items.single.merchantName, 'Ma Boutique');
    expect(draft.toString(), isNot(contains('shop.example')));
  });

  test('aucun article exploitable : pas de brouillon', () {
    expect(
      shoppingDraftFromParcel(parcelId: 'b', items: const [], now: _now),
      isNull,
    );
    expect(
      shoppingDraftFromParcel(
        parcelId: 'b',
        items: [_item(url: 'http://www.zara.com/p1')],
        now: _now,
      ),
      isNull,
    );
  });
}
