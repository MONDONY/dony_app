import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/domain/shopping_delivery_window.dart';
import 'package:flutter_test/flutter_test.dart';

ShoppingMerchant _embedded(String code) =>
    shoppingMerchantByCode(kEmbeddedShoppingMerchants, code)!;

void main() {
  final today = DateTime(2026, 12, 15);
  final amazon = _embedded('amazon');
  final shein = _embedded('shein');
  final zara = _embedded('zara');
  final temu = _embedded('temu');
  final aliexpress = _embedded('aliexpress');

  test('slowest merchant gives the range, fixed when slow', () {
    final w = shoppingDeliveryWindowFor([amazon, shein], today: today);
    expect(
      (w.min, w.max, w.slow),
      (DateTime(2026, 12, 22), DateTime(2026, 12, 29), false),
    );
    expect(w.slowestCode, 'shein');
    expect(w.deliveryCountry, 'FR');
    expect(shoppingDeliveryWindowFor([zara, temu], today: today).slow, isTrue);
  });

  test('embedded ranges follow the 15/12 decision', () {
    final ranges = {
      for (final m in kEmbeddedShoppingMerchants)
        m.code: (m.deliveryDaysMin, m.deliveryDaysMax, m.slowDelivery),
    };
    expect(ranges, {
      'shein': (7, 14, false),
      'zara': (3, 7, false),
      'amazon': (2, 5, false),
      'asos': (4, 8, false),
      'hm': (3, 7, false),
      'zalando': (2, 5, false),
      'temu': (10, 25, true),
      'aliexpress': (15, 35, true),
    });
  });

  test('unknown site uses 10..25 and is slow', () {
    final w = shoppingDeliveryWindowFor([null], today: today);
    expect(w.min, DateTime(2026, 12, 25));
    expect(w.max, DateTime(2027, 1, 9));
    expect(w.slow, isTrue);
    expect(w.slowestCode, isNull);
    expect(w.deliveryCountry, 'FR');
    // Liste vide : même fourchette.
    expect(shoppingDeliveryWindowFor(const [], today: today), w);
  });

  test('a merchant without range counts as unknown site', () {
    final bare = ShoppingMerchant(
      code: 'nike',
      name: 'Nike',
      startUrl: Uri.parse('https://www.nike.com/fr/'),
      order: 9,
    );
    final w = shoppingDeliveryWindowFor([amazon, bare], today: today);
    expect(w.max, DateTime(2027, 1, 9));
    expect(w.slow, isTrue);
    expect(w.slowestCode, isNull);
  });

  test('legacy merchant with deliveryDays only gives min = max', () {
    final legacy = ShoppingMerchant(
      code: 'zara',
      name: 'Zara',
      startUrl: Uri.parse('https://www.zara.com/fr/'),
      deliveryDays: 5,
      order: 2,
    );
    expect(legacy.deliveryDaysMin, 5);
    expect(legacy.deliveryDaysMax, 5);
    expect(legacy.slowDelivery, isFalse);
    final w = shoppingDeliveryWindowFor([legacy], today: today);
    expect(w.min, w.max);
    expect(w.max, DateTime(2026, 12, 20));
  });

  test('slow only when the end of range reaches 15, like the back', () {
    final flagged = ShoppingMerchant(
      code: 'slow',
      name: 'Slow',
      startUrl: Uri.parse('https://slow.example.com/'),
      deliveryDaysMin: 3,
      deliveryDaysMax: 6,
      slowDelivery: true,
      order: 1,
    );
    // Un drapeau incohérent (fin à 6 jours) ne rend pas la fenêtre lente :
    // le back ne regarde que la fin de fourchette.
    expect(shoppingDeliveryWindowFor([flagged], today: today).slow, isFalse);
    final fifteen = ShoppingMerchant(
      code: 'f',
      name: 'F',
      startUrl: Uri.parse('https://f.example.com/'),
      deliveryDaysMin: 5,
      deliveryDaysMax: 15,
      order: 1,
    );
    expect(fifteen.slowDelivery, isTrue);
    expect(shoppingDeliveryWindowFor([fifteen], today: today).slow, isTrue);
  });

  test(
    'today is read from its own fields: a UTC instant gives the UTC day',
    () {
      final w = shoppingDeliveryWindowFor([
        zara,
      ], today: DateTime.utc(2026, 12, 14, 23, 30));
      expect(w.min, DateTime(2026, 12, 17));
      expect(w.max, DateTime(2026, 12, 21));
    },
  );

  test('ties on the end of range pick the top of the vitrine', () {
    final other = ShoppingMerchant(
      code: 'de-shop',
      name: 'DE',
      startUrl: Uri.parse('https://de.example.com/'),
      deliveryDaysMin: 1,
      deliveryDaysMax: 35,
      deliveryCountry: 'DE',
      order: 1,
    );
    final w = shoppingDeliveryWindowFor([aliexpress, other], today: today);
    expect(w.slowestCode, 'de-shop');
    expect(w.deliveryCountry, 'DE');
    expect(w.min, DateTime(2026, 12, 30));
  });

  test('deliveryDateFor: default end, fixed when slow, floor otherwise', () {
    final fast = shoppingDeliveryWindowFor([zara], today: today);
    expect(fast.deliveryDateFor(null), fast.max);
    expect(fast.deliveryDateFor(DateTime(2026, 12, 16)), fast.min);
    expect(
      fast.deliveryDateFor(DateTime(2026, 12, 19, 14)),
      DateTime(2026, 12, 19),
    );
    final slow = shoppingDeliveryWindowFor([temu], today: today);
    expect(slow.deliveryDateFor(slow.min), slow.max);
    expect(slow.deliveryDateFor(DateTime(2027, 2, 3)), DateTime(2027, 2, 3));
  });

  test('merchants for codes: other and unknown are null', () {
    expect(
      shoppingMerchantsForCodes([
        'zara',
        kShoppingOtherMerchantCode,
        'nike',
        ' ',
      ], kEmbeddedShoppingMerchants),
      [zara, null, null, null],
    );
  });

  test('earliest departure adds the configured margin', () {
    const cfg = ShoppingConfig(enabled: true);
    expect(
      shoppingEarliestDeparture(DateTime(2026, 12, 31, 18), cfg),
      DateTime(2027, 1, 2),
    );
    expect(
      shoppingEarliestDeparture(
        DateTime(2026, 12, 30),
        const ShoppingConfig(enabled: true, minDaysBeforeDeparture: -3),
      ),
      DateTime(2026, 12, 30),
    );
  });

  test('toString carries no name', () {
    final w = shoppingDeliveryWindowFor([zara], today: today);
    expect(w.toString(), isNot(contains('Zara')));
  });
}
