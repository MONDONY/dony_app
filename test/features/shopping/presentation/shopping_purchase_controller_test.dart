import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

ShoppingSelectionItem _item(String key) => ShoppingSelectionItem(
  localId: 'item-1',
  merchantKey: key,
  merchantCode: key == 'zara' ? 'zara' : null,
  merchantName: 'Zara',
  name: 'Robe midi satinée',
  priceAmount: 39.95,
  priceCurrency: 'EUR',
  productUrl: Uri.parse('https://www.zara.com/fr/fr/robe-p1.html'),
  imageSourceUrl: null,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 14, 10),
);

ShoppingCartDraft _draft({
  String? code = 'zara',
  String? name = 'Zara',
  String key = 'zara',
  bool withItem = true,
}) => ShoppingCartDraft(
  merchantKey: key,
  merchantCode: code,
  merchantName: name,
  items: [if (withItem) _item(key)],
  createdAt: DateTime(2026, 12, 14, 10),
);

void main() {
  late _MockBidRepository repo;
  late _MockAnalytics analytics;

  setUp(() {
    repo = _MockBidRepository();
    when(
      () => repo.uploadBidPhoto(any()),
    ).thenAnswer((_) async => 'bids/sender-1/panier.jpg');
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  tearDown(ShoppingCartDraftStore.clear);

  /// Contrôleur neuf, disposé à la fin du test sauf si [autoDispose] est
  /// faux (le test le ferme lui-même pour vérifier ce qui suit).
  ShoppingPurchaseController controller({bool autoDispose = true}) {
    final c = ShoppingPurchaseController(
      capture: BidPhotosCubit(repo, analytics),
    );
    if (autoDispose) addTearDown(c.dispose);
    return c;
  }

  /// Saisie complète hors boutique et lien : date et capture prête.
  Future<void> complete(ShoppingPurchaseController c) async {
    c.deliveryDate.value = DateTime(2026, 12, 20);
    await c.attachCapture('/tmp/panier.png');
    // L'état de la capture arrive par le flux du cubit, au tour suivant.
    await Future<void>.delayed(Duration.zero);
    expect(c.captureKey, 'bids/sender-1/panier.jpg');
  }

  group('applyPendingDraft', () {
    test('sans brouillon : rien ne change', () {
      final c = controller()..applyPendingDraft();
      expect(c.online.value, isFalse);
      expect(c.merchant.value, isNull);
      expect(c.cartUrlCtrl.text, isEmpty);
    });

    test('boutique de la liste : « Je l achète en ligne », puce de la '
        'boutique, jamais de lien de panier', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();

      expect(c.online.value, isTrue);
      expect(c.merchant.value, 'zara');
      expect(c.merchantName, 'Zara');
      expect(c.merchantCode, 'zara');
      expect(c.cartUrlCtrl.text, isEmpty);
      // La capture reste à joindre : rien n'est prêt sans elle.
      expect(c.captureKey, isNull);
      expect(c.details(), isNull);
    });

    test('saisie complète : jamais de lien du brouillon dans '
        'shopping.cartUrl', () async {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();
      await complete(c);

      expect(
        c.details(),
        ShoppingDetails(
          merchantCode: 'zara',
          merchantName: 'Zara',
          expectedDeliveryDate: DateTime(2026, 12, 20),
          cartCaptureKey: 'bids/sender-1/panier.jpg',
        ),
      );
    });

    test('brouillon sans article : boutique préremplie, champ du lien vide '
        'et modifiable', () async {
      ShoppingCartDraftStore.set(_draft(withItem: false));
      final c = controller()..applyPendingDraft();
      await complete(c);

      expect(c.online.value, isTrue);
      expect(c.merchant.value, 'zara');
      expect(c.cartUrlCtrl.text, isEmpty);
      expect(c.details()!.cartUrl, isNull);

      // L'expéditeur colle lui-même le lien de son panier.
      c.cartUrlCtrl.text = 'https://www.zara.com/fr/panier';
      expect(c.details()!.cartUrl, 'https://www.zara.com/fr/panier');
    });

    test(
      'les liens des articles ne deviennent jamais un lien de panier',
      () async {
        ShoppingCartDraftStore.set(_draft());
        final c = controller()..applyPendingDraft();
        await complete(c);

        expect(c.cartUrlCtrl.text, isEmpty);
        expect(c.details()!.cartUrl, isNull);
      },
    );

    test('boutique servie par le back (hors des puces) : « Autre » avec son '
        'nom, et son code part tant que le nom n est pas changé', () async {
      ShoppingCartDraftStore.set(_draft(code: 'decathlon', name: 'Decathlon'));
      final c = controller()..applyPendingDraft();
      await complete(c);

      expect(c.merchant.value, kShoppingOtherMerchant);
      expect(c.otherMerchantCtrl.text, 'Decathlon');
      expect(c.merchantCode, 'decathlon');
      expect(c.details()!.merchantCode, 'decathlon');
      expect(c.details()!.merchantName, 'Decathlon');

      // L'expéditeur écrit une autre boutique : plus de code.
      c.otherMerchantCtrl.text = 'Decathlon Lyon';
      expect(c.merchantCode, isNull);
      expect(c.details()!.merchantName, 'Decathlon Lyon');

      // Puis choisit une boutique de la liste : son code.
      c.merchant.value = 'shein';
      expect(c.merchantCode, 'shein');
    });

    test('autre site : aucune boutique choisie, aucun lien', () {
      ShoppingCartDraftStore.set(
        _draft(code: null, name: null, key: 'shop.example.com'),
      );
      final c = controller()..applyPendingDraft();

      expect(c.online.value, isTrue);
      expect(c.merchant.value, isNull);
      expect(c.merchantCode, isNull);
      expect(c.cartUrlCtrl.text, isEmpty);
    });

    test('code qui n a pas la forme d un code : jamais envoyé', () async {
      ShoppingCartDraftStore.set(
        _draft(code: 'https://shop.example.com', name: 'Shop'),
      );
      final c = controller()..applyPendingDraft();
      await complete(c);
      expect(c.merchant.value, kShoppingOtherMerchant);
      expect(c.merchantCode, isNull);
      expect(c.details()!.merchantCode, isNull);
    });

    test('nom trop long : coupé à la limite du back', () {
      ShoppingCartDraftStore.set(_draft(code: 'longue', name: 'N' * 120));
      final c = controller()..applyPendingDraft();
      expect(c.otherMerchantCtrl.text.length, kShoppingMerchantNameMaxLength);
      expect(c.merchantCode, 'longue');
    });
  });

  group('fin de la demande', () {
    test('demande partie : brouillon vidé', () {
      ShoppingCartDraftStore.set(_draft());
      controller()
        ..applyPendingDraft()
        ..requestSent();
      expect(ShoppingCartDraftStore.current, isNull);
    });

    test('« J ai déjà le colis » puis fermeture : brouillon vidé', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller(autoDispose: false)..applyPendingDraft();
      c.online.value = false;
      // Le choix seul ne l'efface pas : l'expéditeur peut revenir en arrière.
      expect(ShoppingCartDraftStore.current, isNotNull);
      c.dispose();
      expect(ShoppingCartDraftStore.current, isNull);
    });

    test('achat en ligne abandonné (fermeture sans envoi) : brouillon gardé '
        'pour un autre voyageur', () {
      final draft = _draft();
      ShoppingCartDraftStore.set(draft);
      controller(autoDispose: false)
        ..applyPendingDraft()
        ..dispose();
      expect(ShoppingCartDraftStore.current, same(draft));
    });

    test('brouillon jamais appliqué : jamais effacé, même après un envoi', () {
      final draft = _draft();
      ShoppingCartDraftStore.set(draft);
      controller(autoDispose: false)
        ..requestSent()
        ..dispose();
      expect(ShoppingCartDraftStore.current, same(draft));
    });

    test('brouillon remplacé entre-temps (autre boutique) : le nouveau '
        'reste', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();
      final shein = _draft(code: 'shein', name: 'Shein');
      ShoppingCartDraftStore.set(shein);
      c.requestSent();
      expect(ShoppingCartDraftStore.current, same(shein));
    });
  });
}
