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

  test('refuses password, reset, verification and customer area pages', () {
    for (final u in [
      'https://www.example.com/password',
      'https://www.example.com/fr/reset',
      'https://www.example.com/reset-password/abc',
      'https://www.example.com/forgot',
      'https://www.example.com/forgot-password',
      'https://www.example.com/fr/mot-de-passe',
      'https://www.example.com/fr/motdepasse',
      'https://www.example.com/verify',
      'https://www.example.com/verification',
      'https://www.example.com/activate/xyz',
      'https://www.example.com/activation',
      'https://www.example.com/confirm',
      'https://www.example.com/confirmation',
      'https://www.example.com/2fa',
      'https://www.example.com/otp',
      'https://www.example.com/mfa',
      'https://www.example.com/security',
      'https://www.example.com/securite',
      'https://www.example.com/customer',
      'https://www.example.com/customers/42',
      'https://www.example.com/client',
      'https://www.example.com/fr/espace-client',
      'https://www.example.com/Password',
      'https://www.example.com/RESET.html',
      // Préfixes.
      'https://www.example.com/password-change',
      'https://www.example.com/reset_password',
      'https://www.example.com/verify-email',
      'https://www.example.com/forgot_my_password',
      'https://www.example.com/passwordless/login',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isFalse, reason: u);
    }
  });

  test('new words are exact segments, only password/reset/verify/forgot '
      'are prefixes', () {
    for (final u in [
      'https://www.example.com/confirmed-dress-p1.html',
      'https://www.example.com/confirmation-robe-p1.html',
      'https://www.example.com/client-robe-p1.html',
      'https://www.example.com/clientele-bag-p2.html',
      'https://www.example.com/customer-favorite-p3.html',
      'https://www.example.com/customized-shirt-p3.html',
      'https://www.example.com/security-camera-p4.html',
      'https://www.example.com/securite-enfant-p4.html',
      'https://www.example.com/activated-charcoal-p5.html',
      'https://www.example.com/otpbox-p6.html',
      'https://www.example.com/mfabag-p6.html',
      'https://www.example.com/ordinateur-portable-p7.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
    }
  });

  test('refuses more password and activation pages (round 2)', () {
    for (final u in [
      'https://www.example.com/mot-de-passe-oublie',
      'https://www.example.com/motdepasse',
      'https://www.example.com/confirm-email',
      'https://www.example.com/confirm-account',
      'https://www.example.com/confirm-order-xyz',
      'https://www.example.com/activate-account',
      'https://www.example.com/activate-xyz',
      'https://www.example.com/activation-link',
      'https://www.example.com/activation-kit-p5.html',
      'https://www.example.com/email-confirmation',
      'https://www.example.com/verification-email',
      'https://www.example.com/reset-link',
      'https://www.example.com/fr/mon/Confirm-Email',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isFalse, reason: u);
    }
  });

  test('confirmed-dress, activewear-set and ordinateur stay readable', () {
    for (final u in [
      'https://www.example.com/confirmed-dress-p1.html',
      'https://www.example.com/activewear-set-p2.html',
      'https://www.example.com/activated-charcoal-p3.html',
      'https://www.example.com/ordinateur-p4.html',
      'https://www.example.com/resetting-p5.html',
    ]) {
      expect(
        isShoppingProductPageReadable(Uri.parse(u)),
        u.contains('resetting') ? isFalse : isTrue,
        reason: u,
      );
    }
  });

  test('realistic product pages of the shops stay readable', () {
    for (final u in [
      'https://fr.shein.com/Robe-Longue-Florale-p-123456-cat-1727.html',
      'https://fr.shein.com/SHEIN-Privé-Robe-p-98765.html?src_identifier=on',
      'https://www.amazon.fr/dp/B0C1XYZ123',
      'https://www.amazon.fr/Robe-femme-%C3%A9t%C3%A9/dp/B0C1XYZ123/ref=sr_1_3?th=1&psc=1',
      'https://www.zara.com/fr/fr/robe-midi-p02731.html?v1=364177',
      'https://www.zara.com/fr/fr/robe-p0123.html',
      'https://www.asos.com/fr/asos-design/asos-design-robe-midi/prd/204',
      'https://www.asos.com/fr/marque/robe/prd/123',
      'https://www2.hm.com/fr_fr/productpage.0123.html',
      'https://www.zalando.fr/robe-ab12.html',
      'https://www.zalando.fr/tommy-hilfiger-robe-chemise-th121c0ab-k11.html',
      'https://www.temu.com/fr/robe-femme-g-601099512345678.html',
      'https://www.aliexpress.com/item/1005005123456789.html',
      'https://fr.aliexpress.com/item/1005005123456789.html?spm=a2g0o',
      // Fiches dont le nom contient un mot proche d'un mot refusé.
      'https://www.zara.com/fr/fr/confirmed-dress-p0456.html',
      'https://www.zara.com/fr/fr/reseau-sac-p0457.html',
      'https://www.zara.com/fr/fr/passeport-housse-p0458.html',
      'https://www.zara.com/fr/fr/verre-a-vin-p0459.html',
      'https://www.zara.com/fr/fr/ordinateur-p0460.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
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

  // Recette du 15/12 (E1) : une page de résultats ajoutait une ligne
  // « Moteur de recherche | ZARA France », sans prix.
  group('search results and listing pages', () {
    const listings = [
      // L'adresse exacte de la recette.
      'https://www.zara.com/fr/fr/search?searchTerm=robe%20noire&section=WOMAN',
      'https://www.zara.com/fr/fr/search/home?searchTerm=robe',
      'https://www.zara.com/fr/fr/femme-robes-l1066.html?v1=2420896',
      'https://www.amazon.fr/s?k=robe+noire&crid=2ABC&sprefix=robe',
      'https://www.amazon.fr/s/?k=robe',
      'https://fr.shein.com/pdsearch/robe%20noire/?ici=s1',
      'https://fr.shein.com/Women-Dresses-c-1727.html?ici=fr_tab01',
      'https://www.asos.com/fr/search/?q=robe+noire',
      'https://www.asos.com/fr/femme/robes/cat/?cid=8799',
      'https://www2.hm.com/fr_fr/search-results.html?q=robe',
      'https://www.zalando.fr/catalogue/?q=robe+noire',
      'https://www.temu.com/fr/search_result.html?search_key=robe%20noire',
      'https://fr.aliexpress.com/w/wholesale-robe-noire.html?spm=a2g0o',
      'https://www.aliexpress.com/wholesale?SearchText=robe',
      'https://www.aliexpress.com/category/200000345/dresses.html',
      // Autres sites : mots du chemin seuls, paramètres de recherche.
      'https://boutique.example.com/search?q=robe',
      'https://boutique.example.com/fr/recherche?query=robe',
      'https://boutique.example.com/catalogsearch/result/?q=robe',
      'https://boutique.example.com/collections/robes',
      'https://boutique.example.com/collections',
      'https://boutique.example.com/collection/ete',
      'https://boutique.example.com/catalog/femme',
      'https://boutique.example.com/catalogue',
      'https://boutique.example.com/category/robes',
      'https://boutique.example.com/categorie/robes',
      'https://boutique.example.com/?keyword=robe',
      'https://boutique.example.com/robes?Keywords=robe',
      'https://boutique.example.com/shop?searchTerm=robe',
    ];

    test('are listing pages, never readable', () {
      for (final u in listings) {
        final page = Uri.parse(u);
        expect(isShoppingListingPage(page), isTrue, reason: u);
        expect(isShoppingProductPageReadable(page), isFalse, reason: u);
        expect(
          shoppingPageRefusal(page),
          ShoppingPageRefusal.listing,
          reason: u,
        );
      }
    });

    test('a cart stays a sensitive page, even with a search parameter', () {
      final page = Uri.parse('https://www.example.com/cart?q=robe');
      expect(shoppingPageRefusal(page), ShoppingPageRefusal.sensitive);
    });

    test('an empty search parameter does not make a listing', () {
      expect(
        isShoppingListingPage(
          Uri.parse('https://boutique.example.com/robe?q='),
        ),
        isFalse,
      );
    });

    test('a product word in the path is not a listing word', () {
      for (final u in [
        'https://boutique.example.com/robe-collection-ete',
        'https://boutique.example.com/searchlight-lamp',
        'https://boutique.example.com/category-robe-noire',
        'https://boutique.example.com/s-robe-noire',
        // `s` seul n'est une recherche qu'en fin de chemin (Amazon) :
        // Salesforce Commerce range ses fiches sous `/s/<site>/`.
        'https://www.marque.example/s/marque-fr/robe-noire/123456.html',
      ]) {
        expect(isShoppingListingPage(Uri.parse(u)), isFalse, reason: u);
        expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
      }
    });

    // Un test par boutique : sa fiche produit reste lisible, y compris
    // ouverte depuis la recherche du site (paramètres de recherche gardés).
    void productStaysReadable(String shop, List<String> pages) {
      test('$shop product pages stay readable', () {
        for (final u in pages) {
          final page = Uri.parse(u);
          expect(isShoppingListingPage(page), isFalse, reason: u);
          expect(isShoppingProductPageReadable(page), isTrue, reason: u);
          expect(shoppingPageRefusal(page), isNull, reason: u);
        }
      });
    }

    productStaysReadable('Shein', [
      'https://fr.shein.com/Robe-noire-p-12345678.html',
      'https://fr.shein.com/Robe-Longue-Florale-p-123456-cat-1727.html',
      'https://fr.shein.com/Robe-noire-p-12345678.html?src_identifier=st%3D2'
          '%60sc%3Drobe&src_module=search&src_tab_page_id=page_search',
    ]);
    productStaysReadable('Amazon', [
      'https://www.amazon.fr/dp/B0C1XYZ123',
      'https://www.amazon.fr/gp/product/B0C1XYZ123',
      'https://www.amazon.fr/Robe-Noire/dp/B0C1XYZ123/ref=sr_1_1'
          '?keywords=robe+noire&qid=1700000000&sr=8-1',
      'https://www.amazon.fr/Robe-Noire/dp/B0C1XYZ123?k=robe&th=1',
    ]);
    productStaysReadable('Zara', [
      'https://www.zara.com/fr/fr/robe-mini-manches-plis-p07827777.html',
      'https://www.zara.com/fr/fr/robe-mini-manches-plis-p07827777.html'
          '?v1=609450285',
      'https://www.zara.com/fr/fr/robe-mini-manches-plis-p07827777.html'
          '?v1=609450285&searchTerm=robe%20noire',
    ]);
    productStaysReadable('ASOS', [
      'https://www.asos.com/fr/marque/robe/prd/123',
      'https://www.asos.com/fr/asos-design/robe-midi/prd/204'
          '?clr=noir&colourWayId=204&searchTerm=robe',
    ]);
    productStaysReadable('H&M', [
      'https://www2.hm.com/fr_fr/productpage.0123.html',
      'https://www2.hm.com/fr_fr/productpage.0123456001.html?q=robe',
    ]);
    productStaysReadable('Zalando', [
      'https://www.zalando.fr/robe-ab12.html',
      'https://www.zalando.fr/vero-moda-robe-dete-black-ve121c2xx-q11.html',
      'https://www.zalando.fr/vero-moda-robe-dete-black-ve121c2xx-q11.html'
          '?q=robe+noire',
    ]);
    productStaysReadable('Temu', [
      'https://www.temu.com/fr/robe-femme-g-601099512345678.html',
      'https://www.temu.com/fr/robe-femme-g-601099512345678.html'
          '?refer_page_name=search_result&search_key=robe%20noire',
      'https://www.temu.com/goods.html?goods_id=601099512345678'
          '&search_key=robe',
    ]);
    productStaysReadable('AliExpress', [
      'https://www.aliexpress.com/item/1005005123456789.html',
      'https://fr.aliexpress.com/item/1005005123456789.html'
          '?spm=a2g0o.productlist&SearchText=robe',
    ]);
    // Revue finale (M3) : PrestaShop garde `search_query` sur la fiche ;
    // sa page de résultats reste refusée par son segment.
    productStaysReadable('PrestaShop', [
      'https://boutique.example.com/fr/robes/123-robe-fleurie.html'
          '?search_query=robe&results=12',
    ]);
    test('PrestaShop search results stay a listing page', () {
      for (final u in [
        'https://boutique.example.com/fr/recherche'
            '?controller=search&search_query=robe',
        'https://boutique.example.com/fr/search?search_query=robe',
      ]) {
        expect(isShoppingListingPage(Uri.parse(u)), isTrue, reason: u);
      }
    });
    productStaysReadable('Shopify', [
      'https://boutique.example.com/collections/robes/products/robe-noire',
      'https://boutique.example.com/products/robe-noire?_pos=1&_sid=a&_ss=r',
    ]);
  });

  // Recette du 17/12 (FICHE-09) : « Ajouter » sur l'accueil de
  // Zara ajoutait un article « ZARA France | Nouvelle Collection en ligne ».
  group('home page of a shop', () {
    const homes = [
      // L'adresse exacte de la recette, puis l'adresse de départ de chacune
      // des 8 boutiques de la vitrine.
      'https://www.zara.com/fr/',
      'https://www.zara.com/fr/fr/',
      'https://www.zara.com/',
      'https://www.zara.com',
      'https://fr.shein.com/',
      'https://www.amazon.fr/',
      'https://www.asos.com/fr/',
      'https://www2.hm.com/fr_fr/',
      'https://www.zalando.fr/',
      'https://www.temu.com/fr',
      'https://fr.aliexpress.com/',
      // Codes de langue ou de pays, casse et page index comprises.
      'https://www2.hm.com/fr_fr/index.html',
      'https://boutique.example.com/en-gb/',
      'https://boutique.example.com/fr-fr',
      'https://boutique.example.com/us/',
      'https://boutique.example.com/FR/FR/',
      'https://boutique.example.com/en_GB/index.htm',
      // Paramètres de suivi : toujours l'accueil.
      'https://www.amazon.fr/?ref_=nav_logo',
      'https://www.zara.com/fr/?v1=2&utm_source=x',
    ];

    test('is never an item : refused like a listing, no script', () {
      for (final u in homes) {
        final page = Uri.parse(u);
        expect(isShoppingHomePage(page), isTrue, reason: u);
        expect(isShoppingProductPageReadable(page), isFalse, reason: u);
        expect(
          shoppingPageRefusal(page),
          ShoppingPageRefusal.listing,
          reason: u,
        );
      }
    });

    test('product pages of the 8 shops and of other sites stay readable', () {
      for (final u in [
        'https://www.zara.com/fr/fr/t-shirt-p04424802.html',
        'https://www.zara.com/fr/fr/t-shirt-p04424802.html?v1=622009989',
        'https://www.amazon.fr/dp/B0C1XYZ123',
        'https://www.amazon.fr/Robe-Noire/dp/B0C1XYZ123/ref=sr_1_1',
        'https://fr.shein.com/Robe-noire-p-12345678.html',
        'https://www.asos.com/fr/marque/robe/prd/123',
        'https://www2.hm.com/fr_fr/productpage.0123456001.html',
        'https://www.zalando.fr/vero-moda-robe-dete-black-ve121c2xx-q11.html',
        'https://www.temu.com/fr/robe-femme-g-601099512345678.html',
        'https://www.temu.com/goods.html?goods_id=601099512345678',
        'https://fr.aliexpress.com/item/1005005123456789.html',
        'https://www.aliexpress.com/item/1.html',
        'https://boutique.example.com/p/123',
        'https://boutique.example.com/product/robe-noire',
        'https://boutique.example.com/fr/product/robe-noire',
        // Fiche à la racine désignée par un paramètre (WooCommerce,
        // WordPress, OpenCart).
        'https://boutique.example.com/?product=robe-noire',
        'https://boutique.example.com/?p=123',
        'https://boutique.example.com/index.php?route=product/product'
            '&product_id=42',
      ]) {
        final page = Uri.parse(u);
        expect(isShoppingHomePage(page), isFalse, reason: u);
        expect(shoppingPageRefusal(page), isNull, reason: u);
      }
    });

    test('a two-letter product segment or a deeper path is not a home', () {
      for (final u in [
        'https://boutique.example.com/fr/fr/robe-noire',
        'https://boutique.example.com/fr/fr/fr',
        'https://boutique.example.com/dp',
        'https://boutique.example.com/robe',
      ]) {
        expect(isShoppingHomePage(Uri.parse(u)), isFalse, reason: u);
      }
    });
  });

  // Une page qui déclenche « Attendez avant de payer » ne doit jamais être lue
  // par « Ajouter » (décision D1) : les deux règles ne peuvent pas diverger.
  test('toute page de paiement est aussi une page jamais lue', () {
    for (final u in [
      'https://www.zara.com/fr/fr/shop/54613460109/shipping',
      'https://www.zara.com/fr/fr/shop/54613460109/user/personal-data',
      'https://www.amazon.fr/checkout/entry/cart',
      'https://www.amazon.fr/checkout/p/p-403-1234567-1234567/address',
      'https://www2.hm.com/fr_fr/checkout',
      'https://boutique.exemple.fr/fr/commander/',
      'https://boutique.exemple.fr/caisse.html',
    ]) {
      final page = Uri.parse(u);
      expect(isShoppingPaymentPage(page), isTrue, reason: u);
      expect(
        shoppingPageRefusal(page),
        ShoppingPageRefusal.sensitive,
        reason: u,
      );
    }
  });

  test('panier mobile d’Amazon : jamais lu, sa fiche mobile si', () {
    expect(
      shoppingPageRefusal(
        Uri.parse('https://www.amazon.fr/gp/aw/c?ref_=navm_hdr_cart'),
      ),
      ShoppingPageRefusal.sensitive,
    );
    for (final u in [
      'https://www.amazon.fr/gp/aw/d/B0C1ABCD23',
      // Un segment `c` ailleurs ne dit rien.
      'https://boutique.exemple.fr/gp/aw/c/robe-fleurie-p-123456.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
    }
  });

  test('allows product pages without a sensitive word', () {
    for (final u in [
      'https://www.zalando.fr/levis-501-original-jean-droit-le221n0ok-k11.html',
      'https://www.amazon.fr/dp/B0C1ABCD23?ref=sr_1_1',
      'https://fr.shein.com/Robe-a-fleurs-p-12345678.html',
    ]) {
      expect(isShoppingProductPageReadable(Uri.parse(u)), isTrue, reason: u);
    }
  });

  test('page de paiement : oui pour la caisse, non pour le panier, la '
      'connexion et le compte', () {
    for (final url in [
      'https://www.zalando.fr/checkout/confirm',
      'https://www2.hm.com/fr_fr/checkout',
      'https://www.amazon.fr/gp/buy/spc/handlers/display.html',
      // Relevé dans l'app le 23/12 : entrée de la caisse, puis ses étapes.
      'https://www.amazon.fr/checkout/entry/cart?proceedToCheckout=1',
      'https://www.amazon.fr/checkout/p/p-403-1234567-1234567/address',
      // Relevé dans l'app le 23/12 : « Indiquez les détails de livraison »,
      // atteint sans compte. Ni « checkout » ni « paiement » dans l'adresse.
      'https://www.zara.com/fr/fr/shop/54613460109/user/personal-data',
      'https://www.zara.com/fr/fr/shop/54613460109/shipping',
      'https://secure.asos.com/',
      'https://CHECKOUT.shopify.com/c/123',
      'https://boutique.exemple.fr/checkouts/cn/abc',
      'https://boutique.exemple.fr/caisse.html',
      'https://boutique.exemple.fr/paiement',
      'https://boutique.exemple.fr/fr/commande',
      'https://boutique.exemple.fr/commander/',
      // Le panier est derrière, la caisse est ouverte.
      'https://boutique.exemple.fr/cart/checkout',
    ]) {
      expect(isShoppingPaymentPage(Uri.parse(url)), isTrue, reason: url);
    }
    for (final url in [
      'https://www.zara.com/fr/fr/shop/cart',
      'https://www.zara.com/fr/fr/user/order',
      'https://account.zara.com/login/two-step',
      // `/shop/<nombre>` n'est la caisse que chez Zara.
      'https://boutique.exemple.fr/shop/54613460109/robe-fleurie',
      'https://www.asos.com/fr/bag',
      'https://www.amazon.fr/ap/signin',
      'https://www.amazon.fr/gp/aw/c?ref_=navm_hdr_cart',
      'https://www.amazon.fr/dp/B0C1ABCD23',
      'https://secure.asos.com/fr/identity/login',
      // Panier de Magento, ou panier et connexion sur un hôte sécurisé.
      'https://boutique.exemple.fr/checkout/cart/',
      'https://boutique.exemple.fr/checkout/cart/index.html',
      'https://secure.exemple.com/panier',
      'https://secure.exemple.com/authentification',
      'https://secure.exemple.com/fr/logon',
      'https://secure.exemple.com/user/password',
      'https://secure.exemple.com/mot-de-passe-oublie',
      'https://www.zalando.fr/myaccount',
      'https://boutique.exemple.fr/mon-compte/commande/123',
      'https://www.zara.com/fr/fr/robe-p07827777.html',
      'https://www.exemple.fr/checkout-shirt-p-12345.html',
      'https://www.exemple.fr/buy-one-get-one',
      'https://www.exemple.fr/suivi-commande',
      'http://boutique.exemple.fr/checkout',
      'about:blank',
    ]) {
      expect(isShoppingPaymentPage(Uri.parse(url)), isFalse, reason: url);
    }
  });
}
