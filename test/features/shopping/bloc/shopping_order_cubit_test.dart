import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

const _input = ShoppingOrderInput(
  orderNumber: 'ZR48201937',
  amount: 79.9,
  currency: 'EUR',
);

void main() {
  late _MockShoppingRepository repository;
  final updated = shoppingTestBid(
    shopping: shoppingTestView(orders: [shoppingTestOrder()]),
  );

  setUpAll(() => registerFallbackValue(_input));

  setUp(() => repository = _MockShoppingRepository());

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    'commande sans capture : envoi direct, puis done avec la fiche du back',
    setUp: () => when(
      () => repository.addOrder(any(), any()),
    ).thenAnswer((_) async => updated),
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) => cubit.addOrder('bid-shop-1', _input),
    expect: () => [
      isA<ShoppingOrderSubmitting>(),
      isA<ShoppingOrderDone>().having((s) => s.bid, 'bid', updated),
    ],
    verify: (_) {
      verify(() => repository.addOrder('bid-shop-1', _input)).called(1);
      verifyNever(() => repository.uploadOrderCapture(any()));
    },
  );

  test('capture : téléversée d’abord, sa clé part dans captureKey', () async {
    final calls = <String>[];
    when(() => repository.uploadOrderCapture(any())).thenAnswer((_) async {
      calls.add('upload');
      return 'bids/sender-1/capture.jpg';
    });
    when(() => repository.addOrder(any(), any())).thenAnswer((_) async {
      calls.add('order');
      return updated;
    });
    final cubit = ShoppingOrderCubit(repository);
    final states = <ShoppingOrderState>[];
    final sub = cubit.stream.listen(states.add);

    await cubit.addOrder(
      'bid-shop-1',
      _input,
      capturePath: '/tmp/confirmation.png',
    );
    await Future<void>.delayed(Duration.zero);

    expect(calls, ['upload', 'order']);
    verify(
      () => repository.uploadOrderCapture('/tmp/confirmation.png'),
    ).called(1);
    final sent =
        verify(
              () => repository.addOrder('bid-shop-1', captureAny()),
            ).captured.single
            as ShoppingOrderInput;
    expect(sent.captureKey, 'bids/sender-1/capture.jpg');
    expect(sent.orderNumber, 'ZR48201937');
    expect(sent.amount, 79.9);
    expect(sent.currency, 'EUR');
    expect(states.map((s) => s.runtimeType), [
      ShoppingOrderUploading,
      ShoppingOrderSubmitting,
      ShoppingOrderDone,
    ]);
    await sub.cancel();
    await cubit.close();
  });

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    'montant 0 refusé sans appel réseau',
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) => cubit.addOrder(
      'bid-shop-1',
      const ShoppingOrderInput(
        orderNumber: 'ZR48201937',
        amount: 0,
        currency: 'EUR',
      ),
      capturePath: '/tmp/confirmation.png',
    ),
    expect: () => [isA<ShoppingOrderFailure>()],
    verify: (_) {
      verifyNever(() => repository.addOrder(any(), any()));
      verifyNever(() => repository.uploadOrderCapture(any()));
    },
  );

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    'numéro vide ou devise invalide refusés sans appel réseau',
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) async {
      await cubit.addOrder(
        'bid-shop-1',
        const ShoppingOrderInput(orderNumber: '  ', amount: 5, currency: 'EUR'),
      );
      await cubit.addOrder(
        'bid-shop-1',
        const ShoppingOrderInput(orderNumber: 'A1', amount: 5, currency: 'EU'),
      );
    },
    expect: () => [isA<ShoppingOrderFailure>(), isA<ShoppingOrderFailure>()],
    verify: (_) => verifyNever(() => repository.addOrder(any(), any())),
  );

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    '409 shopping-orders-locked : failure avec le code du back',
    setUp: () => when(() => repository.addOrder(any(), any())).thenThrow(
      const ConflictException('locked', code: 'shopping-orders-locked'),
    ),
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) => cubit.addOrder('bid-shop-1', _input),
    expect: () => [
      isA<ShoppingOrderSubmitting>(),
      isA<ShoppingOrderFailure>().having(
        (s) => s.error.code,
        'code',
        'shopping-orders-locked',
      ),
    ],
  );

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    'capture refusée au téléversement : failure, aucune commande envoyée',
    setUp: () => when(
      () => repository.uploadOrderCapture(any()),
    ).thenThrow(const NetworkException('down')),
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) =>
        cubit.addOrder('bid-shop-1', _input, capturePath: '/tmp/c.png'),
    expect: () => [isA<ShoppingOrderUploading>(), isA<ShoppingOrderFailure>()],
    verify: (_) => verifyNever(() => repository.addOrder(any(), any())),
  );

  test('double tap pendant l’envoi : un seul appel au back', () async {
    final pending = Completer<BidModel>();
    when(
      () => repository.addOrder(any(), any()),
    ).thenAnswer((_) => pending.future);
    final cubit = ShoppingOrderCubit(repository);
    unawaited(cubit.addOrder('bid-shop-1', _input));
    unawaited(cubit.addOrder('bid-shop-1', _input));
    await Future<void>.delayed(Duration.zero);
    verify(() => repository.addOrder(any(), any())).called(1);
    await cubit.close();
  });

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    'modification : updateOrder avec l’identifiant de la commande',
    setUp: () => when(
      () => repository.updateOrder(any(), any(), any()),
    ).thenAnswer((_) async => updated),
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) => cubit.updateOrder('bid-shop-1', 'order-1', _input),
    expect: () => [isA<ShoppingOrderSubmitting>(), isA<ShoppingOrderDone>()],
    verify: (_) => verify(
      () => repository.updateOrder('bid-shop-1', 'order-1', _input),
    ).called(1),
  );

  blocTest<ShoppingOrderCubit, ShoppingOrderState>(
    'suppression : deleteOrder, puis done avec la fiche du back',
    setUp: () => when(
      () => repository.deleteOrder(any(), any()),
    ).thenAnswer((_) async => updated),
    build: () => ShoppingOrderCubit(repository),
    act: (cubit) => cubit.deleteOrder('bid-shop-1', 'order-1'),
    expect: () => [
      isA<ShoppingOrderSubmitting>(),
      isA<ShoppingOrderDone>().having((s) => s.deleted, 'deleted', isTrue),
    ],
    verify: (_) =>
        verify(() => repository.deleteOrder('bid-shop-1', 'order-1')).called(1),
  );
}
