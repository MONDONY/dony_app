import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_site_targets.dart';
import 'package:dony/features/shopping/presentation/shopping_routes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

/// Adresses d'article à ne jamais ouvrir dans la WebView.
const _unsafe = <String, String>{
  'http': 'http://boutique.example/p/9',
  'identifiants': 'https://user:secret@boutique.example/p/9',
  'identifiant seul': 'https://zara.com@attaque.example/p/9',
  'adresse IPv4': 'https://192.168.1.10/p/9',
  'adresse IPv4 en un nombre': 'https://3232235786/p/9',
  'adresse IPv6': 'https://[::1]/p/9',
  'hôte local': 'https://localhost/p/9',
  'javascript': 'javascript:alert(1)',
  'intent': 'intent://boutique.example/#Intent;scheme=https;end',
  'data': 'data:text/html,<script>alert(1)</script>',
  'fichier': 'file:///etc/passwd',
};

BidModel _parcel({
  String? merchantCode = 'zara',
  List<String> urls = const [],
  ShoppingState state = ShoppingState.consented,
  String status = 'ACCEPTED',
  bool ordered = false,
}) => shoppingTestBid(
  status: status,
  shopping: shoppingTestView(
    merchantCode: merchantCode,
    merchantName: 'Ma Boutique',
    state: state,
    orders: ordered ? [shoppingTestOrder()] : const [],
    items: [
      for (final (i, url) in urls.indexed)
        shoppingTestItem(id: 'i$i', position: i, productUrl: url),
    ],
  ),
);

ShoppingSelectionItem _article(
  String url, {
  String? merchantCode,
  String merchantKey = 'boutique.example',
}) => ShoppingSelectionItem(
  localId: 'l-$url',
  merchantKey: merchantCode ?? merchantKey,
  merchantCode: merchantCode,
  merchantName: 'Boutique',
  name: 'Robe en lin',
  priceAmount: 49.9,
  priceCurrency: 'EUR',
  productUrl: Uri.parse(url),
  imageSourceUrl: null,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 15),
);

final _served = ShoppingMerchant(
  code: 'decathlon',
  name: 'Decathlon',
  startUrl: Uri.parse('https://www.decathlon.fr/'),
  order: 9,
);

void main() {
  setUp(() => setShoppingConfig(const ShoppingConfig(enabled: true)));
  tearDown(resetShoppingFlagForTest);

  group('colis (« Commander chez »)', () {
    test('a shop of the showcase opens on its own site, with the parcel', () {
      expect(
        shoppingSiteArgsForParcel(
          _parcel(urls: ['https://boutique.example/p/9']),
        ),
        ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
          bidId: 'bid-shop-1',
        ),
      );
    });

    test('other site parcel opens in the web view when its address is '
        'valid', () {
      // Sans code, ou avec un code hors du catalogue embarqué.
      for (final code in [null, 'other', 'decathlon']) {
        final parcel = _parcel(
          merchantCode: code,
          urls: [
            'https://boutique.example:8443/p/9?x=1',
            'https://autre.example/p/1',
          ],
        );
        final args = shoppingSiteArgsForParcel(parcel);
        expect(
          args,
          ShoppingSiteArgs(
            startUrl: Uri.parse('https://boutique.example:8443/'),
            bidId: 'bid-shop-1',
          ),
          reason: '$code',
        );
        // Même site que le bouton du navigateur, jamais un autre.
        expect(args!.startUrl, shoppingMerchantUri(parcel.shopping!));
      }
    });

    test('an unsafe product address gives no web view target', () {
      for (final MapEntry(key: name, value: url) in _unsafe.entries) {
        expect(
          shoppingSiteArgsForParcel(_parcel(merchantCode: null, urls: [url])),
          isNull,
          reason: name,
        );
      }
    });

    test('no article to open: no target', () {
      expect(shoppingSiteArgsForParcel(_parcel(merchantCode: null)), isNull);
    });

    test('parcel that does not wait for its order, or flag off: no target', () {
      const urls = ['https://boutique.example/p/9'];
      for (final code in ['zara', null]) {
        for (final parcel in [
          _parcel(merchantCode: code, urls: urls, ordered: true),
          _parcel(
            merchantCode: code,
            urls: urls,
            state: ShoppingState.deferred,
          ),
          _parcel(
            merchantCode: code,
            urls: urls,
            state: ShoppingState.received,
          ),
          _parcel(merchantCode: code, urls: urls, status: 'PENDING'),
          _parcel(merchantCode: code, urls: urls, status: 'AWAITING_PAYMENT'),
        ]) {
          expect(shoppingSiteArgsForParcel(parcel), isNull);
        }
      }

      resetShoppingFlagForTest();
      expect(shoppingSiteArgsForParcel(_parcel(urls: urls)), isNull);
      expect(
        shoppingSiteArgsForParcel(_parcel(merchantCode: null, urls: urls)),
        isNull,
      );
    });
  });

  group('sélection (« Reprendre chez »)', () {
    test('start address of the shop, served or embedded', () {
      expect(
        shoppingSiteArgsForSelection(
          [_article('https://www.decathlon.fr/p/1', merchantCode: 'decathlon')],
          [_served],
        ),
        ShoppingSiteArgs(
          merchantCode: 'decathlon',
          startUrl: Uri.parse('https://www.decathlon.fr/'),
        ),
      );
      // Vitrine pas encore lue : catalogue embarqué.
      expect(
        shoppingSiteArgsForSelection([
          _article('https://www.zara.com/fr/p1.html', merchantCode: 'zara'),
        ], const []),
        ShoppingSiteArgs(
          merchantCode: 'zara',
          startUrl: Uri.parse('https://www.zara.com/fr/'),
        ),
      );
    });

    test('other site, or shop gone from the showcase: origin of the first '
        'article, without a code', () {
      for (final code in [null, 'disparue']) {
        expect(
          shoppingSiteArgsForSelection(
            [
              _article('https://boutique.example/p/9?x=1', merchantCode: code),
              _article('https://autre.example/p/1', merchantCode: code),
            ],
            [_served],
          ),
          ShoppingSiteArgs(startUrl: Uri.parse('https://boutique.example/')),
          reason: '$code',
        );
      }
    });

    test('an unsafe address gives no target, an empty selection neither', () {
      for (final MapEntry(key: name, value: url) in _unsafe.entries) {
        expect(
          shoppingSiteArgsForSelection([_article(url)], [_served]),
          isNull,
          reason: name,
        );
      }
      expect(shoppingSiteArgsForSelection(const [], [_served]), isNull);

      // Adresse de départ de la boutique refusée : jamais ouverte, l'origine
      // de l'article la remplace.
      final unsafeShop = ShoppingMerchant(
        code: 'piege',
        name: 'Piège',
        startUrl: Uri.parse('http://piege.example/'),
        order: 10,
      );
      expect(
        shoppingSiteArgsForSelection(
          [_article('https://boutique.example/p/9', merchantCode: 'piege')],
          [unsafeShop],
        ),
        ShoppingSiteArgs(startUrl: Uri.parse('https://boutique.example/')),
      );
    });
  });

  group('article (« Voir l’article »)', () {
    test('the page of the article itself, with the shop and the parcel', () {
      final page = Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=42');
      expect(
        shoppingSiteArgsForItem(page, merchantCode: 'zara', bidId: 'bid-1'),
        ShoppingSiteArgs(merchantCode: 'zara', startUrl: page, bidId: 'bid-1'),
      );
      expect(
        shoppingSiteArgsForItem(Uri.parse('https://boutique.example/p/9')),
        ShoppingSiteArgs(startUrl: Uri.parse('https://boutique.example/p/9')),
      );
    });

    test('the shop name never covers another site: code kept only for a page '
        'of that shop', () {
      ShoppingSiteArgs? target(String url, String code) =>
          shoppingSiteArgsForItem(
            Uri.parse(url),
            merchantCode: code,
            merchants: [_served],
          );

      expect(
        target('https://m.shein.com/fr/p1.html', 'shein')?.merchantCode,
        'shein',
      );
      expect(
        target('https://www.decathlon.fr/p/1', 'decathlon')?.merchantCode,
        'decathlon',
      );
      for (final (url, code) in [
        ('https://attaque.example/fr/p1.html', 'zara'),
        ('https://zara.com.attaque.example/p1', 'zara'),
        ('https://boutique.example/p/9', 'other'),
        ('https://boutique.example/p/9', 'inconnue'),
      ]) {
        final args = target(url, code);
        expect(args?.startUrl, Uri.parse(url), reason: url);
        expect(args?.merchantCode, isNull, reason: url);
      }
    });

    test('empty credentials: only the bare site can open, never an `@`', () {
      final target = shoppingSiteArgsForItem(
        Uri.parse('https://@boutique.example/p/9'),
      );
      expect(target?.startUrl.host, 'boutique.example');
      expect('${target?.startUrl}', isNot(contains('@')));
    });

    test('an unsafe address gives no target', () {
      for (final MapEntry(key: name, value: url) in _unsafe.entries) {
        expect(
          shoppingSiteArgsForItem(
            Uri.parse(url),
            merchantCode: 'zara',
            bidId: 'bid-1',
          ),
          isNull,
          reason: name,
        );
      }
    });
  });
}
