import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/bloc/shopping_order_cubit.dart';
import 'package:dony/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/shopping_fiche_test_helpers.dart';

class _MockShoppingRepository extends Mock implements ShoppingRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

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
  group('mesure', () {
    late _MockAnalytics analytics;

    setUp(() {
      analytics = _MockAnalytics();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
    });

    Map<String, Object> captured(String event) =>
        verify(
              () => analytics.logEvent(
                event,
                properties: captureAny(named: 'properties'),
              ),
            ).captured.single
            as Map<String, Object>;

    test('commande enregistrée : merchant seulement', () async {
      when(
        () => repository.addOrder(any(), any()),
      ).thenAnswer((_) async => updated);
      final cubit = ShoppingOrderCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.addOrder('bid-shop-1', _input, merchant: 'zara');

      final props = captured(AnalyticsEvents.shoppingOrderRecorded);
      expect(props, {'merchant': 'zara'});
      // Ni numéro, ni montant, ni lien.
      expect(props.values.join(), isNot(contains('ZR48201937')));
      expect(props.values.join(), isNot(contains('79.9')));
    });

    test(
      'modification et suppression ne comptent pas comme une commande',
      () async {
        when(
          () => repository.updateOrder(any(), any(), any()),
        ).thenAnswer((_) async => updated);
        when(
          () => repository.deleteOrder(any(), any()),
        ).thenAnswer((_) async => updated);
        final cubit = ShoppingOrderCubit(repository, analytics: analytics);
        addTearDown(cubit.close);

        await cubit.updateOrder(
          'bid-shop-1',
          'order-1',
          _input,
          merchant: 'zara',
        );
        await cubit.deleteOrder('bid-shop-1', 'order-1', merchant: 'zara');

        verifyNever(
          () => analytics.logEvent(any(), properties: any(named: 'properties')),
        );
      },
    );

    test('refus du back : error_code et action, jamais la saisie', () async {
      when(() => repository.addOrder(any(), any())).thenThrow(
        const ConflictException('locked', code: 'shopping-orders-locked'),
      );
      final cubit = ShoppingOrderCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.addOrder('bid-shop-1', _input, merchant: 'zara');

      expect(captured(AnalyticsEvents.shoppingOrderFailed), {
        'merchant': 'zara',
        'action': 'add',
        'error_code': 'shopping-orders-locked',
      });
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingOrderRecorded,
          properties: any(named: 'properties'),
        ),
      );
    });

    test('échec d une modification et d une suppression : action', () async {
      when(
        () => repository.updateOrder(any(), any(), any()),
      ).thenThrow(const NetworkException('offline'));
      when(
        () => repository.deleteOrder(any(), any()),
      ).thenThrow(const NetworkException('offline'));
      final cubit = ShoppingOrderCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.updateOrder('bid-shop-1', 'order-1', _input);
      await cubit.deleteOrder('bid-shop-1', 'order-1');

      final all = verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingOrderFailed,
          properties: captureAny(named: 'properties'),
        ),
      ).captured.cast<Map<String, Object>>();
      expect(all.map((p) => p['action']), ['update', 'delete']);
      expect(all.every((p) => p['error_code'] == 'unknown'), isTrue);
    });

    test('saisie refusée sans appel réseau : rien n est mesuré', () async {
      final cubit = ShoppingOrderCubit(repository, analytics: analytics);
      addTearDown(cubit.close);

      await cubit.addOrder(
        'bid-shop-1',
        const ShoppingOrderInput(orderNumber: ' ', amount: 5, currency: 'EUR'),
      );

      verifyNever(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      );
    });
  });
}
