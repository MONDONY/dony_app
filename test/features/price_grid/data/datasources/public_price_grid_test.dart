import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/price_grid/data/datasources/price_grid_datasource.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

const _path = '/travelers/t1/price-grid';

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: _path),
  response: Response(
    statusCode: code,
    requestOptions: RequestOptions(path: _path),
  ),
);

void main() {
  late _MockDio dio;
  late PriceGridDatasource datasource;

  setUp(() {
    dio = _MockDio();
    final client = _MockApiClient();
    when(() => client.dio).thenReturn(dio);
    datasource = PriceGridDatasource(client);
  });

  test('lit la devise, le drapeau hors frais et les prix affichés', () async {
    when(() => dio.get(_path)).thenAnswer(
      (_) async => Response(
        statusCode: 200,
        requestOptions: RequestOptions(path: _path),
        data: {
          'currency': 'EUR',
          'priceBeforeServiceFee': true,
          'items': [
            {'label': 'Téléphone', 'unitPriceDisplay': 42},
            {'label': 'Document', 'unitPriceDisplay': 10.5},
          ],
        },
      ),
    );

    final grid = await datasource.getPublicGrid('t1');

    expect(grid, isNotNull);
    expect(grid!.currency, 'EUR');
    expect(grid.priceBeforeServiceFee, isTrue);
    expect(grid.items.map((i) => i.label), ['Téléphone', 'Document']);
    expect(grid.items.map((i) => i.unitPriceDisplay), [42.0, 10.5]);
  });

  test(
    '404 (pas GP Pro, bloqué) ou 405 (ancien back) : aucune grille',
    () async {
      for (final code in [404, 405]) {
        when(() => dio.get(_path)).thenThrow(_status(code));
        expect(await datasource.getPublicGrid('t1'), isNull, reason: '$code');
      }
    },
  );

  test('autre erreur : remontée telle quelle', () async {
    when(() => dio.get(_path)).thenThrow(_status(500));
    expect(datasource.getPublicGrid('t1'), throwsA(isA<DioException>()));
  });

  test('PublicPriceGrid.find compare les libellés sans casse ni espaces', () {
    const grid = PublicPriceGrid(
      currency: 'EUR',
      priceBeforeServiceFee: false,
      items: [PublicPriceGridItem(label: 'Téléphone ', unitPriceDisplay: 42)],
    );
    expect(grid.find(' téléphone')?.unitPriceDisplay, 42);
    expect(grid.find('Ordinateur'), isNull);
  });
}
