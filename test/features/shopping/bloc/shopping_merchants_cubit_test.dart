import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/bloc/shopping_merchants_cubit.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart';
import 'package:dony/features/shopping/data/shopping_merchants_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements IShoppingMerchantsRepository {}

ShoppingMerchant _nike() => ShoppingMerchant(
  code: 'nike',
  name: 'Nike',
  startUrl: Uri.parse('https://www.nike.com/fr/'),
  categories: const ['sport'],
  order: 1,
);

void main() {
  late _MockRepository repository;

  setUp(() {
    repository = _MockRepository();
    setShoppingConfig(const ShoppingConfig(enabled: true));
  });
  tearDown(resetShoppingFlagForTest);

  test('démarre sur le repli embarqué, sans attendre le réseau', () {
    final cubit = ShoppingMerchantsCubit(repository);
    addTearDown(cubit.close);

    expect(cubit.state, kEmbeddedShoppingMerchants);
    verifyNever(() => repository.merchants());
  });

  test('load remplace la liste par celle du back, une seule fois', () async {
    when(() => repository.merchants()).thenAnswer((_) async => [_nike()]);
    final cubit = ShoppingMerchantsCubit(repository);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.load();

    expect(cubit.state.map((m) => m.code), ['nike']);
    verify(() => repository.merchants()).called(1);
  });

  test('drapeau éteint : le back n\'est pas appelé, le repli reste', () async {
    resetShoppingFlagForTest();
    final cubit = ShoppingMerchantsCubit(repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, kEmbeddedShoppingMerchants);
    verifyNever(() => repository.merchants());
  });

  test(
    'drapeau éteint puis allumé : le premier load utile lit le back',
    () async {
      when(() => repository.merchants()).thenAnswer((_) async => [_nike()]);
      resetShoppingFlagForTest();
      final cubit = ShoppingMerchantsCubit(repository);
      addTearDown(cubit.close);

      await cubit.load();
      setShoppingConfig(const ShoppingConfig(enabled: true));
      await cubit.load();

      expect(cubit.state.map((m) => m.code), ['nike']);
      verify(() => repository.merchants()).called(1);
    },
  );

  test('une liste vide garde le repli', () async {
    when(() => repository.merchants()).thenAnswer((_) async => const []);
    final cubit = ShoppingMerchantsCubit(repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, kEmbeddedShoppingMerchants);
  });

  test('une lecture qui échoue garde le repli et ne lève pas', () async {
    when(() => repository.merchants()).thenThrow(Exception('boom'));
    final cubit = ShoppingMerchantsCubit(repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, kEmbeddedShoppingMerchants);
  });

  test('une lecture qui se termine après close n\'émet rien', () async {
    when(() => repository.merchants()).thenAnswer((_) async => [_nike()]);
    final cubit = ShoppingMerchantsCubit(repository);

    final loading = cubit.load();
    await cubit.close();
    await loading;

    expect(cubit.state, kEmbeddedShoppingMerchants);
  });
}
