import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_datasource.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:dony/features/shopping/domain/shopping_parcel_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

const _path = '/config/shopping-merchants';

Response<dynamic> _ok(Object? data) => Response(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: _path),
);

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: _path),
  response: Response(
    statusCode: code,
    requestOptions: RequestOptions(path: _path),
  ),
  type: DioExceptionType.badResponse,
);

Map<String, Object?> _merchant(
  String code, {
  String? name,
  Object? startUrl,
  Object? categories = const ['fashion'],
  Object? deliveryDays,
  Object? order = 1,
}) => {
  'code': code,
  'name': name ?? code.toUpperCase(),
  'startUrl': startUrl ?? 'https://www.$code.com/fr/',
  'categories': ?categories,
  'deliveryDays': ?deliveryDays,
  'order': ?order,
};

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late ShoppingMerchantsDatasource datasource;
  late ShoppingMerchantsRepository repository;

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    datasource = ShoppingMerchantsDatasource(apiClient);
    repository = ShoppingMerchantsRepository(datasource);
  });

  void answer(Object? body) =>
      when(() => dio.get(_path)).thenAnswer((_) async => _ok(body));

  group('ShoppingMerchantsDatasource', () {
    test('lit le contrat du back, champs nuls absents tolérés', () async {
      answer({
        'merchants': [
          {
            'code': 'zara',
            'name': 'Zara',
            'startUrl': 'https://www.zara.com/fr/',
            'categories': ['fashion'],
            'deliveryDays': 5,
            'order': 3,
          },
          {
            'code': 'nike',
            'name': 'Nike',
            'startUrl': 'https://www.nike.com/fr/',
            'order': 1,
          },
        ],
      });

      final merchants = await datasource.getMerchants();

      expect(merchants.map((m) => m.code), ['nike', 'zara']);
      final nike = merchants.first;
      expect(nike.categories, isEmpty);
      expect(nike.deliveryDays, isNull);
      final zara = merchants.last;
      expect(zara.name, 'Zara');
      expect(zara.startUrl, Uri.parse('https://www.zara.com/fr/'));
      expect(zara.categories, ['fashion']);
      expect(zara.deliveryDays, 5);
      expect(zara.order, 3);
    });

    test('trie par ordre, à égalité l\'ordre du corps est gardé', () async {
      answer({
        'merchants': [
          _merchant('c', order: 2),
          _merchant('b'),
          _merchant('a', order: 2),
        ],
      });

      final merchants = await datasource.getMerchants();

      expect(merchants.map((m) => m.code), ['b', 'c', 'a']);
    });

    test('ignore une boutique dont l\'adresse n\'est pas sûre', () async {
      answer({
        'merchants': [
          _merchant('ok'),
          _merchant('http', startUrl: 'http://www.http.com/'),
          _merchant('js', startUrl: 'javascript:alert(1)'),
          _merchant('intent', startUrl: 'intent://scan#Intent;end'),
          _merchant('user', startUrl: 'https://user:pass@www.user.com/'),
          _merchant('fragment', startUrl: 'https://www.fragment.com/#panier'),
          _merchant('nohost', startUrl: 'https:///chemin'),
          _merchant('space', startUrl: 'https://www.sp ace.com/'),
          _merchant('nonstring', startUrl: 42),
        ],
      });

      final merchants = await datasource.getMerchants();

      expect(merchants.map((m) => m.code), ['ok']);
    });

    test('ignore une adresse refusée par la règle des liens de la vitrine '
        '(IP, localhost, barre inverse, trop longue, sans schéma)', () async {
      answer({
        'merchants': [
          _merchant('ok'),
          _merchant('ipv4', startUrl: 'https://192.168.1.10/boutique'),
          _merchant('ipv6', startUrl: 'https://[::1]/boutique'),
          _merchant('local', startUrl: 'https://localhost/boutique'),
          _merchant('sanspoint', startUrl: 'https://intranet/boutique'),
          _merchant('inverse', startUrl: r'https://www.zara.com\@evil.com/'),
          _merchant('arobase', startUrl: 'https://@www.arobase.com/'),
          _merchant('long', startUrl: 'https://www.long.com/${'a' * 500}'),
          _merchant('sansschema', startUrl: 'www.sansschema.com/fr/'),
          _merchant('port', startUrl: 'https://www.port.com:0/'),
        ],
      });

      final merchants = await datasource.getMerchants();

      expect(merchants.map((m) => m.code), ['ok']);
    });

    test(
      'garde une adresse publique avec chemin, paramètres ou port',
      () async {
        answer({
          'merchants': [
            _merchant('chemin', startUrl: 'https://www.chemin.com/fr/femme'),
            _merchant('params', startUrl: 'https://www.params.com/?lang=fr'),
            _merchant('port', startUrl: 'https://www.port.com:8443/', order: 2),
          ],
        });

        final merchants = await datasource.getMerchants();

        expect(merchants.map((m) => m.code), ['chemin', 'params', 'port']);
        expect(
          merchants.first.startUrl,
          Uri.parse('https://www.chemin.com/fr/femme'),
        );
      },
    );

    test('ignore un code en double (le premier est gardé)', () async {
      answer({
        'merchants': [
          _merchant('zara', name: 'Zara'),
          _merchant('zara', name: 'Zara bis', order: 2),
          _merchant('asos', name: 'ASOS', order: 3),
        ],
      });

      final merchants = await datasource.getMerchants();

      expect(merchants.map((m) => m.name), ['Zara', 'ASOS']);
    });

    test('ignore une boutique sans code ni nom, ou mal formée', () async {
      answer({
        'merchants': [
          _merchant('ok'),
          {'name': 'Sans code', 'startUrl': 'https://a.com/'},
          {'code': 'sansnom', 'startUrl': 'https://b.com/'},
          {'code': '  ', 'name': 'Vide', 'startUrl': 'https://c.com/'},
          'pas un objet',
          null,
        ],
      });

      final merchants = await datasource.getMerchants();

      expect(merchants.map((m) => m.code), ['ok']);
    });

    test(
      'tolère des champs du mauvais type sans rejeter la boutique',
      () async {
        answer({
          'merchants': [
            _merchant(
              'zara',
              categories: ['fashion', 7, null, 'beauty'],
              deliveryDays: 'cinq',
              order: 'premier',
            ),
            _merchant('asos', categories: 'fashion', deliveryDays: 0),
            _merchant('hm', deliveryDays: 4.0),
          ],
        });

        final merchants = await datasource.getMerchants();

        final zara = merchants.firstWhere((m) => m.code == 'zara');
        expect(zara.categories, ['fashion', 'beauty']);
        expect(zara.deliveryDays, isNull);
        final asos = merchants.firstWhere((m) => m.code == 'asos');
        expect(asos.categories, isEmpty);
        expect(asos.deliveryDays, isNull);
        expect(merchants.firstWhere((m) => m.code == 'hm').deliveryDays, 4);
      },
    );

    test(
      'un corps invalide lève une erreur (le dépôt rend le repli)',
      () async {
        for (final body in <Object?>[null, 'texte', 42, <Object?>[], {}]) {
          answer(body);
          await expectLater(datasource.getMerchants(), throwsFormatException);
        }
        answer({'merchants': 'pas une liste'});
        await expectLater(datasource.getMerchants(), throwsFormatException);
      },
    );
  });

  group('ShoppingMerchantsRepository', () {
    test('rend les boutiques du back', () async {
      answer({
        'merchants': [_merchant('nike'), _merchant('zara', order: 2)],
      });

      final merchants = await repository.merchants();

      expect(merchants.map((m) => m.code), ['nike', 'zara']);
    });

    test('met en cache : un seul appel par session', () async {
      answer({
        'merchants': [_merchant('nike')],
      });

      final first = await repository.merchants();
      final second = await repository.merchants();

      expect(second, same(first));
      verify(() => dio.get(_path)).called(1);
    });

    test('404 (back sans la route) : repli embarqué, sans exception', () async {
      when(() => dio.get(_path)).thenThrow(_status(404));

      final merchants = await repository.merchants();

      expect(merchants, kEmbeddedShoppingMerchants);
    });

    test('erreur réseau : repli embarqué, sans exception', () async {
      when(() => dio.get(_path)).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: _path),
          type: DioExceptionType.connectionError,
        ),
      );

      expect(await repository.merchants(), kEmbeddedShoppingMerchants);
    });

    test('corps invalide : repli embarqué', () async {
      answer('<html>502</html>');

      expect(await repository.merchants(), kEmbeddedShoppingMerchants);
    });

    test('toutes les boutiques ignorées : repli embarqué', () async {
      answer({
        'merchants': [_merchant('http', startUrl: 'http://x.com/')],
      });

      expect(await repository.merchants(), kEmbeddedShoppingMerchants);
    });

    test('liste vide : repli embarqué', () async {
      answer({'merchants': <Object?>[]});

      expect(await repository.merchants(), kEmbeddedShoppingMerchants);
    });

    test(
      'le repli n\'est pas mis en cache : l\'appel suivant réessaie',
      () async {
        when(() => dio.get(_path)).thenThrow(_status(500));
        expect(await repository.merchants(), kEmbeddedShoppingMerchants);

        answer({
          'merchants': [_merchant('nike')],
        });
        final merchants = await repository.merchants();

        expect(merchants.map((m) => m.code), ['nike']);
        verify(() => dio.get(_path)).called(2);
      },
    );
  });

  group('kEmbeddedShoppingMerchants', () {
    test('contient les boutiques du lot 1 puis Temu et AliExpress (lot 3), '
        'dans l\'ordre', () {
      expect(
        [for (final m in kEmbeddedShoppingMerchants) '${m.code}:${m.name}'],
        [
          'shein:Shein',
          'zara:Zara',
          'amazon:Amazon',
          'asos:ASOS',
          'hm:H&M',
          'zalando:Zalando',
          'temu:Temu',
          'aliexpress:AliExpress',
        ],
      );
    });

    test('adresses du lot 1 inchangées, toutes en https sans identifiant', () {
      expect(
        {for (final m in kEmbeddedShoppingMerchants) m.code: '${m.startUrl}'},
        {
          'shein': 'https://fr.shein.com/',
          'zara': 'https://www.zara.com/fr/',
          'amazon': 'https://www.amazon.fr/',
          'asos': 'https://www.asos.com/fr/',
          'hm': 'https://www2.hm.com/fr_fr/',
          'zalando': 'https://www.zalando.fr/',
          'temu': 'https://www.temu.com/fr',
          'aliexpress': 'https://fr.aliexpress.com/',
        },
      );
      for (final m in kEmbeddedShoppingMerchants) {
        expect(m.startUrl.scheme, 'https');
        expect(m.startUrl.userInfo, isEmpty);
        expect(m.startUrl.hasFragment, isFalse);
      }
    });

    test('catégories : mode partout, Amazon aussi électronique et maison', () {
      for (final m in kEmbeddedShoppingMerchants) {
        expect(m.categories, contains('fashion'));
      }
      expect(
        shoppingMerchantByCode(
          kEmbeddedShoppingMerchants,
          'amazon',
        )!.categories,
        ['fashion', 'electronics', 'home'],
      );
    });

    test('ordres strictement croissants', () {
      final orders = [for (final m in kEmbeddedShoppingMerchants) m.order];
      expect(orders, [...orders]..sort());
      expect(orders.toSet(), hasLength(orders.length));
    });

    test(
      'vues du lot 1 dérivées de la liste embarquée, valeurs inchangées',
      () {
        expect(
          [for (final m in kShoppingMerchants) '${m.code}:${m.name}'],
          [for (final m in kEmbeddedShoppingMerchants) '${m.code}:${m.name}'],
        );
        expect(kShoppingMerchantSites, {
          'shein': 'https://fr.shein.com/',
          'zara': 'https://www.zara.com/fr/',
          'amazon': 'https://www.amazon.fr/',
          'asos': 'https://www.asos.com/fr/',
          'hm': 'https://www2.hm.com/fr_fr/',
          'zalando': 'https://www.zalando.fr/',
          'temu': 'https://www.temu.com/fr',
          'aliexpress': 'https://fr.aliexpress.com/',
        });
      },
    );
  });

  group('shoppingMerchantByCode', () {
    test('trouve une boutique par son code, nul sinon', () {
      expect(
        shoppingMerchantByCode(kEmbeddedShoppingMerchants, 'zara')?.name,
        'Zara',
      );
      expect(
        shoppingMerchantByCode(kEmbeddedShoppingMerchants, 'nike'),
        isNull,
      );
      expect(shoppingMerchantByCode(const [], 'zara'), isNull);
    });
  });

  group('ShoppingMerchant', () {
    test('égalité par valeur', () {
      ShoppingMerchant build({int order = 1}) => ShoppingMerchant(
        code: 'zara',
        name: 'Zara',
        startUrl: Uri.parse('https://www.zara.com/fr/'),
        categories: const ['fashion'],
        order: order,
      );
      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build(), isNot(build(order: 2)));
    });
  });
}
