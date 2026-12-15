import 'package:dony/core/config/shopping_flag.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(resetShoppingFlagForTest);

  test('defaults to off, avec les réglages par défaut du back', () {
    expect(shoppingEnabled(), isFalse);
    final c = shoppingConfig();
    expect(c.enabled, isFalse);
    expect(c.minDaysBeforeDeparture, 2);
    expect(c.deferralMaxDays, 60);
    expect(c.strayPickupDays, 30);
    expect(c.cashAllowed, isFalse);
    expect(shoppingConfigListenable.value, c);
  });

  test('setShoppingConfig notifies listeners', () {
    var notified = 0;
    void listener() => notified++;
    shoppingConfigListenable.addListener(listener);
    addTearDown(() => shoppingConfigListenable.removeListener(listener));

    setShoppingConfig(
      const ShoppingConfig(enabled: true, minDaysBeforeDeparture: 3),
    );

    expect(notified, 1);
    expect(shoppingEnabled(), isTrue);
    expect(shoppingConfig().minDaysBeforeDeparture, 3);
  });

  test('reset restores off', () {
    setShoppingConfig(const ShoppingConfig(enabled: true));
    resetShoppingFlagForTest();
    expect(shoppingEnabled(), isFalse);
  });

  test('ShoppingConfig.off() est éteint avec les défauts', () {
    const off = ShoppingConfig.off();
    expect(off.enabled, isFalse);
    expect(off.minDaysBeforeDeparture, 2);
    expect(off.deferralMaxDays, 60);
    expect(off.strayPickupDays, 30);
    expect(off, const ShoppingConfig(enabled: false));
    expect(off.hashCode, const ShoppingConfig(enabled: false).hashCode);
  });

  test('cashAllowed is off by default and part of equality', () {
    const without = ShoppingConfig(enabled: true);
    const withCash = ShoppingConfig(enabled: true, cashAllowed: true);
    expect(without.cashAllowed, isFalse);
    expect(const ShoppingConfig.off().cashAllowed, isFalse);
    expect(withCash, isNot(without));
    expect(withCash.hashCode, isNot(without.hashCode));
    expect(withCash, const ShoppingConfig(enabled: true, cashAllowed: true));

    // Un changement du seul interrupteur des espèces prévient les écouteurs.
    setShoppingConfig(without);
    var notified = 0;
    void listener() => notified++;
    shoppingConfigListenable.addListener(listener);
    addTearDown(() => shoppingConfigListenable.removeListener(listener));
    setShoppingConfig(withCash);
    expect(notified, 1);
  });
}
