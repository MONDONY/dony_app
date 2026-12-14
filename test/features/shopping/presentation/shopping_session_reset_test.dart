import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../../helpers/fake_web_view_platform.dart';

/// Ce que la partie Shopping garde pour le compte qui part s'oublie à la
/// déconnexion (revue finale du lot 2, I1) : sans le vidage des cookies, un
/// deuxième compte sur le même téléphone ouvrait Amazon ou Shein déjà
/// connecté comme le premier.
void main() {
  late ShoppingSiteBannerMemory memory;

  setUpAll(() => WebViewPlatform.instance = FakeWebViewPlatform());

  setUp(() {
    FakeWebViewPlatform.reset();
    memory = ShoppingSiteBannerMemory()..collapsed = true;
    ShoppingCartDraftStore.set(
      ShoppingCartDraft(
        merchantCode: 'amazon',
        merchantName: 'Amazon',
        cartUrl: Uri.parse('https://www.amazon.fr/gp/cart/view.html'),
        createdAt: DateTime(2026, 12, 14, 10),
      ),
    );
    ShoppingSelectionStore.add(
      ShoppingSelectionItem(
        localId: 'a',
        merchantKey: 'amazon',
        merchantCode: 'amazon',
        merchantName: 'Amazon',
        name: 'Bouilloire électrique',
        priceAmount: 29.99,
        priceCurrency: 'EUR',
        productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'),
        imageSourceUrl: null,
        source: ShoppingItemSource.page,
        addedAt: DateTime(2026, 12, 14, 10),
      ),
    );
  });

  tearDown(() {
    ShoppingCartDraftStore.clear();
    ShoppingSelectionStore.clear();
  });

  test('déconnexion : panier gardé vidé, sélection vidée, rappel de paiement '
      'déplié, cookies des sites marchands vidés', () async {
    resetShoppingSessionMemory(bannerMemory: memory);
    await pumpEventQueue();

    expect(ShoppingCartDraftStore.current, isNull);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(memory.collapsed, isFalse);
    expect(FakeWebViewPlatform.cookieClears, 1);
  });

  test('vidage des cookies refusé par le système : le reste est remis à '
      'zéro, rien ne remonte', () async {
    FakeWebViewPlatform.clearCookiesThrows = true;

    expect(
      () => resetShoppingSessionMemory(bannerMemory: memory),
      returnsNormally,
    );
    // Une erreur non attrapée du vidage ferait échouer le test ici.
    await pumpEventQueue();

    expect(FakeWebViewPlatform.cookieClears, 1);
    expect(ShoppingCartDraftStore.current, isNull);
    expect(memory.collapsed, isFalse);
  });

  test('plateforme sans gestionnaire de cookies : le reste est remis à '
      'zéro, rien ne remonte', () async {
    FakeWebViewPlatform.cookieManagerUnavailable = true;

    expect(
      () => resetShoppingSessionMemory(bannerMemory: memory),
      returnsNormally,
    );
    await pumpEventQueue();

    expect(FakeWebViewPlatform.cookieClears, 0);
    expect(ShoppingCartDraftStore.current, isNull);
    expect(memory.collapsed, isFalse);
  });

  test('mémoire du bandeau non enregistrée : panier et cookies vidés quand '
      'même', () async {
    resetShoppingSessionMemory();
    await pumpEventQueue();

    expect(ShoppingCartDraftStore.current, isNull);
    expect(FakeWebViewPlatform.cookieClears, 1);
  });

  test('clearShoppingSiteCookies ne lève jamais', () async {
    FakeWebViewPlatform.clearCookiesThrows = true;
    await expectLater(clearShoppingSiteCookies(), completes);

    FakeWebViewPlatform.clearCookiesThrows = false;
    FakeWebViewPlatform.cookieManagerUnavailable = true;
    await expectLater(clearShoppingSiteCookies(), completes);
  });
}
