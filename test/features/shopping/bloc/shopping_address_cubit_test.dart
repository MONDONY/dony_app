// Adresse du voyageur dans la discussion d'un achat réservé : lue après le
// paiement ou la confirmation en espèces, relue au retour du site du marchand.
import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_address_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockBids extends Mock implements BidRepository {}

const _bid = 'bid-shop-1';

ShoppingView _view({
  ShoppingReceptionAddress? address = shoppingTestAddress,
  List<ShoppingOrder> orders = const [],
}) => shoppingTestView(
  receptionAddress: address,
  orders: orders,
  items: [shoppingTestItem()],
);

final _order = shoppingTestOrder();

void main() {
  late _MockBids bids;

  setUp(() => bids = _MockBids());

  void answer(List<BidModel> Function() queue) {
    final list = queue();
    var i = 0;
    when(() => bids.getBidById(_bid)).thenAnswer(
      (_) async => list[i < list.length - 1 ? i++ : list.length - 1],
    );
  }

  ShoppingAddressCubit cubit() =>
      ShoppingAddressCubit(bids, retryDelay: Duration.zero);

  blocTest<ShoppingAddressCubit, ShoppingAddressState>(
    'juste payé, adresse pas encore servie : relue, puis montrée',
    setUp: () => answer(
      () => [
        shoppingTestBid(
          status: 'AWAITING_PAYMENT',
          shopping: _view(address: null),
        ),
        shoppingTestBid(shopping: _view()),
      ],
    ),
    build: cubit,
    act: (c) => c.load(_bid),
    expect: () => [isA<ShoppingAddressReady>()],
    verify: (_) => verify(() => bids.getBidById(_bid)).called(2),
  );

  blocTest<ShoppingAddressCubit, ShoppingAddressState>(
    'adresse jamais servie : la fiche, après trois relectures',
    setUp: () =>
        answer(() => [shoppingTestBid(shopping: _view(address: null))]),
    build: cubit,
    act: (c) => c.load(_bid),
    expect: () => [isA<ShoppingAddressMoved>()],
    verify: (_) => verify(() => bids.getBidById(_bid)).called(4),
  );

  for (final status in ['CANCELLED', 'IN_TRANSIT', 'DELIVERED']) {
    blocTest<ShoppingAddressCubit, ShoppingAddressState>(
      '$status : la fiche, sans relire',
      setUp: () => answer(
        () => [shoppingTestBid(status: status, shopping: _view(address: null))],
      ),
      build: cubit,
      act: (c) => c.load(_bid),
      expect: () => [isA<ShoppingAddressMoved>()],
      verify: (_) => verify(() => bids.getBidById(_bid)).called(1),
    );
  }

  blocTest<ShoppingAddressCubit, ShoppingAddressState>(
    'colis ordinaire : la fiche',
    setUp: () => answer(
      () => [shoppingTestBid(withShopping: false, parcelKind: 'STANDARD')],
    ),
    build: cubit,
    act: (c) => c.load(_bid),
    expect: () => [isA<ShoppingAddressMoved>()],
  );

  test('relecture en échec : l adresse affichée reste', () async {
    var down = false;
    when(() => bids.getBidById(_bid)).thenAnswer((_) async {
      if (down) throw const NetworkException('hors ligne');
      return shoppingTestBid(shopping: _view());
    });
    final c = cubit();
    await c.load(_bid);
    down = true;
    await c.load(_bid);
    expect(c.state, isA<ShoppingAddressReady>());
    await c.close();
  });

  blocTest<ShoppingAddressCubit, ShoppingAddressState>(
    'colis plus loin : ce qui est servi de l adresse reste',
    setUp: () => answer(
      () => [
        shoppingTestBid(shopping: _view(orders: [_order])),
      ],
    ),
    build: cubit,
    act: (c) => c.load(_bid),
    expect: () => [
      isA<ShoppingAddressMoved>().having(
        (s) => s.bid.shopping?.receptionAddress,
        'adresse',
        shoppingTestAddress,
      ),
    ],
  );

  blocTest<ShoppingAddressCubit, ShoppingAddressState>(
    'commande enregistrée depuis la discussion : plus rien à commander, sans '
    'relire',
    build: cubit,
    act: (c) => c
      ..replace(shoppingTestBid(shopping: _view()))
      ..replace(shoppingTestBid(shopping: _view(orders: [_order]))),
    expect: () => [isA<ShoppingAddressReady>(), isA<ShoppingAddressMoved>()],
    verify: (_) => verifyNever(() => bids.getBidById(any())),
  );

  test('lecture en échec : dite, puis un nouvel essai', () async {
    var down = true;
    when(() => bids.getBidById(_bid)).thenAnswer((_) async {
      if (down) throw const NetworkException('hors ligne');
      return shoppingTestBid(shopping: _view());
    });
    final c = cubit();
    await c.load(_bid);
    expect(c.state, isA<ShoppingAddressFailed>());
    down = false;
    await c.load(_bid);
    expect(c.state, isA<ShoppingAddressReady>());
    await c.close();
  });
}
