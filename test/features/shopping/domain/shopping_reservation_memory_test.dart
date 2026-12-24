import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/shopping/domain/shopping_reservation_memory.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(ShoppingReservationMemory.clear);

  const awa = ShoppingRecipient.person(name: 'Awa Koné', phone: '+2250708');

  test('chaque boutique garde ses choix ; un changement garde les autres', () {
    ShoppingReservationMemory.update('zara', (c) => c.copyWith(weightKg: 3));
    ShoppingReservationMemory.update('zara', (c) => c.copyWith(recipient: awa));
    ShoppingReservationMemory.update(
      'amazon',
      (c) => c.copyWith(method: BidPaymentMethod.cash),
    );

    final zara = ShoppingReservationMemory.of('zara');
    expect((zara.weightKg, zara.recipient, zara.method), (3, awa, null));
    expect(ShoppingReservationMemory.of('amazon').weightKg, isNull);
    expect(ShoppingReservationMemory.of('asos').recipient, isNull);

    ShoppingReservationMemory.forget('zara');
    expect(ShoppingReservationMemory.of('zara').weightKg, isNull);
    expect(
      ShoppingReservationMemory.of('amazon').method,
      BidPaymentMethod.cash,
    );
  });

  test('vidée au changement de compte', () {
    ShoppingReservationMemory.update('zara', (c) => c.copyWith(recipient: awa));
    resetShoppingSessionMemory();
    expect(ShoppingReservationMemory.of('zara').recipient, isNull);
  });

  test('ni nom, ni numéro, ni compte dans un journal', () {
    const account = ShoppingRecipient.account('awa225');
    expect(account.label, '@awa225');
    expect(awa.label, 'Awa Koné');
    final logs =
        '$awa $account ${const ShoppingReservationChoices(recipient: awa)}';
    for (final secret in ['Awa', '0708', 'awa225']) {
      expect(logs, isNot(contains(secret)));
    }
  });
}
