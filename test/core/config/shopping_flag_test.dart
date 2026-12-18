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

  group('visibilité par compte (drapeau PostHog shopping-achat-en-ligne)', () {
    test('par défaut : drapeau du compte éteint, Shopping invisible', () {
      expect(shoppingAccountFlag(), isFalse);
      expect(shoppingVisible(), isFalse);
    });

    test('visible si ET SEULEMENT SI le back annonce enabled ET le drapeau '
        'du compte est vrai', () {
      for (final (back, account, visible) in [
        (true, true, true),
        (true, false, false),
        (false, true, false),
        (false, false, false),
      ]) {
        setShoppingConfig(ShoppingConfig(enabled: back));
        setShoppingAccountFlag(account);
        expect(
          shoppingVisible(),
          visible,
          reason: 'back=$back, compte=$account',
        );
      }
    });

    test('le drapeau du compte ne change pas l’interrupteur du back', () {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(false);
      expect(shoppingEnabled(), isTrue);
      expect(shoppingConfig().enabled, isTrue);
    });

    test('l’écouteur de visibilité est prévenu par l’un ou l’autre', () {
      var notified = 0;
      void listener() => notified++;
      shoppingVisibilityListenable.addListener(listener);
      addTearDown(() => shoppingVisibilityListenable.removeListener(listener));

      setShoppingConfig(const ShoppingConfig(enabled: true));
      expect(notified, 1);
      setShoppingAccountFlag(true);
      expect(notified, 2);
      // Même valeur : personne n'est réveillé.
      setShoppingAccountFlag(true);
      expect(notified, 2);
      setShoppingAccountFlag(false);
      expect(notified, 3);
    });

    test('un seul écouteur partagé, jamais recréé', () {
      expect(
        identical(shoppingVisibilityListenable, shoppingVisibilityListenable),
        isTrue,
      );
    });

    test('reset éteint aussi le drapeau du compte', () {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
      resetShoppingFlagForTest();
      expect(shoppingAccountFlag(), isFalse);
      expect(shoppingVisible(), isFalse);
    });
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
