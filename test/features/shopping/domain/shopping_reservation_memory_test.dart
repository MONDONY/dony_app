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
    ShoppingReservationMemory.rememberSent(
      'CI',
      recipient: awa,
      method: BidPaymentMethod.cash,
    );
    resetShoppingSessionMemory();
    expect(ShoppingReservationMemory.of('zara').recipient, isNull);
    expect(ShoppingReservationMemory.sentTo('CI'), isNull);
  });

  test('demande partie : la personne et le moyen, par pays d arrivée', () {
    expect(ShoppingReservationMemory.sentTo('CI'), isNull);
    ShoppingReservationMemory.rememberSent(
      'ci',
      recipient: awa,
      method: BidPaymentMethod.cash,
    );
    // Oublier une liste ne touche pas à ce qui sert aux suivantes.
    ShoppingReservationMemory.forget('zara');
    final sent = ShoppingReservationMemory.sentTo('CI');
    expect((sent?.recipient, sent?.method), (awa, BidPaymentMethod.cash));
    expect(ShoppingReservationMemory.sentTo('SN'), isNull);
    // Pays d'arrivée inconnu : rien à retenir.
    ShoppingReservationMemory.rememberSent(
      null,
      recipient: awa,
      method: BidPaymentMethod.cash,
    );
    expect(ShoppingReservationMemory.sentTo(null), isNull);
    expect('$sent', isNot(contains('Awa')));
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
