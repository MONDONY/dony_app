import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _m(String code, Map<String, Object?> extra) => {
  'code': code,
  'name': code.toUpperCase(),
  'startUrl': 'https://www.$code.fr/',
  'order': 1,
  ...extra,
};

ShoppingMerchant _parseOne(Map<String, Object?> raw) => parseShoppingMerchants({
  'merchants': [raw],
}).single;

void main() {
  group('lot 3 catalogue', () {
    test('reads range, slow flag and delivery country', () {
      final temu = _parseOne(
        _m('temu', {
          'deliveryDaysMin': 10,
          'deliveryDaysMax': 25,
          'slowDelivery': true,
          'deliveryCountry': 'fr',
          'deliveryDays': 25,
        }),
      );
      expect(temu.deliveryDaysMin, 10);
      expect(temu.deliveryDaysMax, 25);
      expect(temu.slowDelivery, isTrue);
      expect(temu.deliveryCountry, 'FR');
      expect(temu.deliveryDays, 25);
      expect(temu.hasDeliveryRange, isTrue);
    });

    test('legacy catalogue: deliveryDays alone gives min = max', () {
      final zara = _parseOne(_m('zara', {'deliveryDays': 5}));
      expect(zara.deliveryDaysMin, 5);
      expect(zara.deliveryDaysMax, 5);
      expect(zara.slowDelivery, isFalse);
      expect(zara.deliveryCountry, 'FR');
    });

    test('slowDelivery absent: max >= 15', () {
      final slow = _parseOne(
        _m('ali', {'deliveryDaysMin': 15, 'deliveryDaysMax': 35}),
      );
      expect(slow.slowDelivery, isTrue);
      final fast = _parseOne(
        _m('shein', {'deliveryDaysMin': 7, 'deliveryDaysMax': 14}),
      );
      expect(fast.slowDelivery, isFalse);
    });

    test('no range at all: null, not slow, counts as unknown', () {
      final bare = _parseOne(_m('nike', const {}));
      expect(bare.deliveryDaysMin, isNull);
      expect(bare.deliveryDaysMax, isNull);
      expect(bare.hasDeliveryRange, isFalse);
      expect(bare.slowDelivery, isFalse);
    });

    test('invalid values are ignored, inverted range is swapped', () {
      final odd = _parseOne(
        _m('odd', {
          'deliveryDaysMin': 9,
          'deliveryDaysMax': 3,
          'slowDelivery': 'yes',
          'deliveryCountry': 'France',
        }),
      );
      expect((odd.deliveryDaysMin, odd.deliveryDaysMax), (3, 9));
      expect(odd.slowDelivery, isFalse);
      expect(odd.deliveryCountry, 'FR');
      final zero = _parseOne(
        _m('zero', {'deliveryDaysMin': 0, 'deliveryDaysMax': 'cinq'}),
      );
      expect(zero.hasDeliveryRange, isFalse);
    });

    test('only one bound: the other takes its value', () {
      final onlyMax = _parseOne(_m('m', {'deliveryDaysMax': 6}));
      expect((onlyMax.deliveryDaysMin, onlyMax.deliveryDaysMax), (6, 6));
    });

    test('range and country count in equality', () {
      ShoppingMerchant m({String country = 'FR', int max = 5}) =>
          ShoppingMerchant(
            code: 'x',
            name: 'X',
            startUrl: Uri.parse('https://x.example.com/'),
            deliveryDaysMin: 2,
            deliveryDaysMax: max,
            deliveryCountry: country,
            order: 1,
          );
      expect(m(), m());
      expect(m().hashCode, m().hashCode);
      expect(m(), isNot(m(country: 'DE')));
      expect(m(), isNot(m(max: 6)));
    });

    test('embedded catalogue gains Temu and AliExpress, slow', () {
      final codes = [for (final m in kEmbeddedShoppingMerchants) m.code];
      expect(codes, containsAllInOrder(['temu', 'aliexpress']));
      for (final code in ['temu', 'aliexpress']) {
        final m = shoppingMerchantByCode(kEmbeddedShoppingMerchants, code)!;
        expect(m.slowDelivery, isTrue);
        expect(m.deliveryDaysMax, greaterThanOrEqualTo(15));
        expect(m.startUrl.scheme, 'https');
      }
    });
  });
}
