import 'package:dony/features/shopping/domain/shopping_product_page.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pages où le lecteur de fiche produit a le droit de lancer son script :
/// jamais un panier, une caisse, un paiement, une connexion ou un compte
/// (Review Focus 1, décision D1 du propriétaire).
void main() {
  test('refuses cart, checkout, payment, login and account pages', () {
    for (final u in [
      'https://www.zara.com/fr/fr/shop/cart',
      'https://www.amazon.fr/gp/cart/view.html',
      'https://www.amazon.fr/ap/signin',
      'https://www.amazon.fr/gp/buy/spc/handlers/display.html',
      'https://fr.shein.com/cart',
      'https://fr.shein.com/checkout',
      'https://www.asos.com/fr/bag',
      'https://secure.asos.com/fr/identity/login',
      'https://www2.hm.com/fr_fr/cart',
      'https://www2.hm.com/fr_fr/checkout',
      'https://www.zalando.fr/cart/',
      'https://www.zalando.fr/myaccount/',
      'https://exemple.fr/mon-compte',
      'https://exemple.fr/paiement/carte',
      // Relecture B1, round 1 : vraies pages de compte et de commandes.
      'https://www.amazon.fr/gp/css/order-history',
      'https://www.amazon.fr/gp/css/homepage.html',
      'https://www.amazon.fr/your-account',
      'https://www.amazon.fr/gp/your-account/order-history',
      'https://fr.shein.com/user/index',
      'https://www.zara.com/fr/fr/logon',
      'https://www.zara.com/fr/fr/user/orders',
      'https://www.zara.com/fr/fr/user/personal-data',
      'https://my.asos.com/identity/register',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isFalse, reason: u);
    }
  });

  test('allows product pages that only contain a refused word', () {
    for (final u in [
      'https://www.zara.com/fr/fr/ordinateur-portable-p123.html',
      'https://www.example.com/fr/orderly-dress-p1.html',
      'https://www.example.com/fr/users-guide-book-p2.html',
      'https://www.example.com/fr/user-manual-p3.html',
      'https://www.example.com/fr/logon-bag-p4.html',
      'https://www.asos.com/fr/asos-design/asos-design-robe-midi/prd/204',
      'https://www.example.com/fr/css-grid-book-p5.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
    }
    expect(
      isShoppingProductPageReadable(
        Uri.parse(
          'https://www.asos.com/fr/asos-design/asos-design-tote-bag/prd/203',
        ),
      ),
      isTrue,
    );
    expect(
      isShoppingProductPageReadable(
        Uri.parse('https://www.zara.com/fr/fr/sac-cartable-p16220.html'),
      ),
      isTrue,
    );
  });

  test('refuses sensitive sub-domains whatever the path', () {
    for (final u in [
      'https://checkout.shopify.com/c/123',
      'https://pay.amazon.fr/robe',
      'https://payment.zalando.fr/robe',
      'https://login.example.com/robe',
      'https://account.example.com/robe',
      'https://accounts.example.com/robe',
      'https://auth.example.com/robe',
      'https://SECURE.example.com/robe',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isFalse, reason: u);
    }
  });

  test('refuses segments that start with a sensitive word, any case', () {
    for (final u in [
      'https://www.example.com/checkoutv2/step1',
      'https://www.example.com/SignIn',
      'https://www.example.com/login-form',
      'https://www.example.com/payment-methods',
      'https://www.example.com/paiement-securise',
      'https://www.example.com/fr/Panier',
      'https://www.example.com/fr/sign-in',
      'https://www.example.com/fr/my-account/orders',
      'https://www.example.com/fr/commande/123',
      'https://www.example.com/fr/wallet',
      'https://www.example.com/order',
      'https://www.example.com/orders',
      'https://www.example.com/order-status/123',
      'https://www.example.com/order_detail',
      'https://www.example.com/order.html',
      'https://www.example.com/ordersummary',
      'https://www.example.com/Order-History',
      'https://www.example.com/account-settings',
      'https://www.example.com/accountsettings',
      'https://www.example.com/fr/youraccount',
      'https://www.example.com/fr/users/42',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isFalse, reason: u);
    }
  });

  test('order rule : refused when followed by nothing, -, _, . or s', () {
    bool readable(String segment) =>
        isShoppingProductPageReadable(Uri.parse('https://x.example/$segment'));
    for (final refused in [
      'order',
      'order-1',
      'order_1',
      'order.html',
      'orders',
      'orderstatus',
    ]) {
      expect(readable(refused), isFalse, reason: refused);
    }
    for (final kept in [
      'ordinateur',
      'orderly',
      'ordre',
      'border',
      'reorder',
    ]) {
      expect(readable(kept), isTrue, reason: kept);
    }
  });

  test('refuses a refused word followed by a file extension', () {
    expect(
      isShoppingProductPageReadable(
        Uri.parse('https://www.example.com/fr/cart.html'),
      ),
      isFalse,
    );
    expect(
      isShoppingProductPageReadable(
        Uri.parse('https://www.example.com/fr/account.aspx'),
      ),
      isFalse,
    );
  });

  test('refuses anything but https with a host', () {
    for (final u in [
      'http://www.zara.com/fr/fr/robe-p1.html',
      'file:///etc/passwd',
      'https:///robe',
      'https://user:pass@www.zara.com/fr/fr/robe-p1.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isFalse, reason: u);
    }
  });

  test('allows home and category pages (no sensitive word)', () {
    for (final u in [
      'https://www.zara.com/fr/',
      'https://www.zalando.fr/levis-501-original-jean-droit-le221n0ok-k11.html',
      'https://www.amazon.fr/dp/B0C1ABCD23?ref=sr_1_1',
      'https://fr.shein.com/Robe-a-fleurs-p-12345678.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
    }
  });
}
