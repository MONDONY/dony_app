import 'dart:async';
import 'dart:io';

import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_details.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingOtherMerchantCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

ShoppingSelectionItem _item(
  String key, {
  String localId = 'item-1',
  String name = 'Robe midi satinée',
  double? price = 39.95,
  String? currency = 'EUR',
  String? image,
  String url = 'https://www.zara.com/fr/fr/robe-p1.html',
  int quantity = 1,
}) => ShoppingSelectionItem(
  localId: localId,
  merchantKey: key,
  merchantCode: key == 'zara' ? 'zara' : null,
  merchantName: 'Zara',
  name: name,
  priceAmount: price,
  priceCurrency: currency,
  productUrl: Uri.parse(url),
  imageSourceUrl: null,
  localImagePath: image,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 14, 10),
  quantity: quantity,
);

ShoppingCartDraft _draft({
  String? code = 'zara',
  String? name = 'Zara',
  String key = 'zara',
  bool withItem = true,
  List<ShoppingSelectionItem>? items,
}) => ShoppingCartDraft(
  merchantKey: key,
  merchantCode: code,
  merchantName: name,
  items: items ?? [if (withItem) _item(key)],
  createdAt: DateTime(2026, 12, 14, 10),
);

void main() {
  late _MockBidRepository repo;
  late _MockAnalytics analytics;
  late Directory tmp;

  setUp(() {
    repo = _MockBidRepository();
    when(
      () => repo.uploadBidPhoto(any()),
    ).thenAnswer((_) async => 'bids/sender-1/panier.jpg');
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    tmp = Directory.systemTemp.createTempSync('shopping_purchase_ctrl_');
  });

  tearDown(() {
    ShoppingCartDraftStore.clear();
    ShoppingSelectionStore.clear();
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  /// Image d'article gardée sur le téléphone (fichier réel du dossier
  /// temporaire du test).
  String image(String localId) {
    final file = File('${tmp.path}/$localId.jpg')
      ..writeAsBytesSync(const [0xFF, 0xD8, 0xFF, 0xE0]);
    return file.path;
  }

  /// Contrôleur neuf, disposé à la fin du test sauf si [autoDispose] est
  /// faux (le test le ferme lui-même pour vérifier ce qui suit).
  ShoppingPurchaseController controller({bool autoDispose = true}) {
    final c = ShoppingPurchaseController(
      capture: BidPhotosCubit(repo, analytics),
      repository: repo,
      analytics: analytics,
    );
    if (autoDispose) addTearDown(c.dispose);
    return c;
  }

  /// Saisie complète hors boutique et articles : date et capture prête.
  Future<void> complete(ShoppingPurchaseController c) async {
    c.deliveryDate.value = DateTime(2026, 12, 20);
    await c.attachCapture('/tmp/panier.png');
    // L'état de la capture arrive par le flux du cubit, au tour suivant.
    await Future<void>.delayed(Duration.zero);
    expect(c.captureKey, 'bids/sender-1/panier.jpg');
  }

  /// Laisse passer les envois en attente (microtâches et tours suivants).
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  group('applyPendingDraft', () {
    test('sans brouillon : rien ne change', () {
      final c = controller()..applyPendingDraft();
      expect(c.online.value, isFalse);
      expect(c.merchant.value, isNull);
      expect(c.items.value, isEmpty);
    });

    test('applyPendingDraft loads items and never prefills a cart link', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();

      expect(c.online.value, isTrue);
      expect(c.merchant.value, 'zara');
      expect(c.merchantName, 'Zara');
      expect(c.merchantCode, 'zara');
      expect(c.items.value.map((i) => i.localId), ['item-1']);
      // Ni capture ni date : rien ne part encore.
      expect(c.captureKey, isNull);
      expect(c.details(), isNull);

      c.deliveryDate.value = DateTime(2026, 12, 20);
      final json = c.details()!.toJson();
      expect(json, isNot(contains('cartUrl')));
      expect(c.details()!.cartUrl, isNull);
    });

    test('saisie complète : articles et capture partent, jamais de lien de '
        'panier', () async {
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
          items: const [
            ShoppingItemDetails(
              name: 'Robe midi satinée',
              priceAmount: 39.95,
              priceCurrency: 'EUR',
              productUrl: 'https://www.zara.com/fr/fr/robe-p1.html',
              merchantCode: 'zara',
            ),
          ],
        ),
      );
    });

    test('brouillon sans article : boutique préremplie, la capture reste la '
        'seule preuve', () async {
      ShoppingCartDraftStore.set(_draft(withItem: false));
      final c = controller()..applyPendingDraft();
      expect(c.online.value, isTrue);
      expect(c.merchant.value, 'zara');
      expect(c.items.value, isEmpty);

      c.deliveryDate.value = DateTime(2026, 12, 20);
      expect(c.details(), isNull);

      await complete(c);
      expect(c.details()!.items, isEmpty);
      expect(c.details()!.cartCaptureKey, 'bids/sender-1/panier.jpg');
      expect(c.details()!.cartUrl, isNull);
    });

    test('les liens des articles ne deviennent jamais un lien de panier', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);

      final details = c.details()!;
      expect(details.cartUrl, isNull);
      expect(
        details.items.single.productUrl,
        'https://www.zara.com/fr/fr/robe-p1.html',
      );
    });

    test('article qui ne peut pas partir (lien http) : jamais chargé', () {
      ShoppingCartDraftStore.set(
        _draft(
          items: [
            _item('zara'),
            _item(
              'zara',
              localId: 'item-2',
              url: 'http://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      final c = controller()..applyPendingDraft();
      expect(c.items.value.map((i) => i.localId), ['item-1']);
    });

    test('boutique servie par le back (hors des puces) : « Autre » avec son '
        'nom, et son code part tant que le nom n est pas changé', () async {
      ShoppingCartDraftStore.set(_draft(code: 'decathlon', name: 'Decathlon'));
      final c = controller()..applyPendingDraft();
      await complete(c);

      expect(c.merchant.value, kShoppingOtherMerchantCode);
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

    test('autre site : aucune boutique choisie, articles chargés', () {
      ShoppingCartDraftStore.set(
        _draft(code: null, name: null, key: 'shop.example.com'),
      );
      final c = controller()..applyPendingDraft();

      expect(c.online.value, isTrue);
      expect(c.merchant.value, isNull);
      expect(c.merchantCode, isNull);
      expect(c.items.value, hasLength(1));
    });

    test('code qui n a pas la forme d un code : jamais envoyé', () async {
      ShoppingCartDraftStore.set(
        _draft(code: 'https://shop.example.com', name: 'Shop'),
      );
      final c = controller()..applyPendingDraft();
      await complete(c);
      expect(c.merchant.value, kShoppingOtherMerchantCode);
      expect(c.merchantCode, isNull);
      expect(c.details()!.merchantCode, isNull);
    });

    test(
      'appelé deux fois : un seul chargement, un seul lot d envois',
      () async {
        final path = image('item-1');
        ShoppingCartDraftStore.set(_draft(items: [_item('zara', image: path)]));
        final c = controller()
          ..applyPendingDraft()
          ..applyPendingDraft();
        await settle();

        verify(() => repo.uploadBidPhoto(path)).called(1);
        expect(c.items.value, hasLength(1));
      },
    );

    test('nom trop long : coupé à la limite du back', () {
      ShoppingCartDraftStore.set(_draft(code: 'longue', name: 'N' * 120));
      final c = controller()..applyPendingDraft();
      expect(c.otherMerchantCtrl.text.length, kShoppingMerchantNameMaxLength);
      expect(c.merchantCode, 'longue');
    });
  });

  group('images des articles', () {
    test('uploads three at a time and keeps keys by localId', () async {
      final ids = [for (var i = 1; i <= 5; i++) 'item-$i'];
      final paths = {for (final id in ids) id: image(id)};
      final uploads = {for (final id in ids) paths[id]!: Completer<String>()};
      when(
        () => repo.uploadBidPhoto(any()),
      ).thenAnswer((inv) => uploads[inv.positionalArguments.first]!.future);
      ShoppingCartDraftStore.set(
        _draft(
          items: [
            for (final id in ids)
              _item(
                'zara',
                localId: id,
                name: 'Article $id',
                url: 'https://www.zara.com/fr/fr/$id.html',
                image: paths[id],
              ),
          ],
        ),
      );
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      await settle();

      // Trois envois à la fois, dans l'ordre de la sélection.
      verify(() => repo.uploadBidPhoto(paths['item-1']!)).called(1);
      verify(() => repo.uploadBidPhoto(paths['item-2']!)).called(1);
      verify(() => repo.uploadBidPhoto(paths['item-3']!)).called(1);
      verifyNoMoreInteractions(repo);
      expect(c.itemImagesUploading, isTrue);

      // Le deuxième finit d'abord : le quatrième part.
      uploads[paths['item-2']!]!.complete('bids/sender-1/k2.jpg');
      await settle();
      verify(() => repo.uploadBidPhoto(paths['item-4']!)).called(1);
      verifyNoMoreInteractions(repo);

      // Les autres finissent dans le désordre.
      uploads[paths['item-4']!]!.complete('bids/sender-1/k4.jpg');
      uploads[paths['item-1']!]!.complete('bids/sender-1/k1.jpg');
      await settle();
      verify(() => repo.uploadBidPhoto(paths['item-5']!)).called(1);
      uploads[paths['item-5']!]!.complete('bids/sender-1/k5.jpg');
      uploads[paths['item-3']!]!.complete('bids/sender-1/k3.jpg');
      await settle();

      expect(c.itemImagesUploading, isFalse);
      // Chaque clé suit son article, quel que soit l'ordre d'arrivée.
      expect(c.details()!.items.map((i) => i.imageKey), [
        'bids/sender-1/k1.jpg',
        'bids/sender-1/k2.jpg',
        'bids/sender-1/k3.jpg',
        'bids/sender-1/k4.jpg',
        'bids/sender-1/k5.jpg',
      ]);
    });

    test('quota error keeps the item without image', () async {
      final path = image('item-1');
      when(() => repo.uploadBidPhoto(path)).thenAnswer(
        (_) async => throw const RateLimitException(
          'Quota',
          'photo-upload-quota-exceeded',
        ),
      );
      ShoppingCartDraftStore.set(_draft(items: [_item('zara', image: path)]));
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      await settle();

      expect(c.itemImagesUploading, isFalse);
      final item = c.details()!.items.single;
      expect(item.imageKey, isNull);
      expect(item.name, 'Robe midi satinée');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingSelectionImageFailed,
          properties: {'merchant': 'zara', 'reason': 'upload'},
        ),
      ).called(1);
    });

    test('réseau coupé : article sans image, la demande peut partir', () async {
      final path = image('item-1');
      when(
        () => repo.uploadBidPhoto(path),
      ).thenAnswer((_) async => throw const OfflineException());
      ShoppingCartDraftStore.set(_draft(items: [_item('zara', image: path)]));
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      await settle();

      expect(c.itemImagesUploading, isFalse);
      expect(c.details(), isNotNull);
      expect(c.details()!.items.single.imageKey, isNull);
    });

    test('image arrivée après « Trouver un voyageur » : la demande prend '
        'celle que la sélection garde maintenant', () async {
      // Copie figée du brouillon : l'image n'était pas encore téléchargée.
      final frozen = _item('zara');
      ShoppingSelectionStore.add(frozen);
      ShoppingCartDraftStore.set(_draft(items: [frozen]));
      // Elle arrive ensuite dans la sélection.
      final path = image('item-1');
      ShoppingSelectionStore.update(frozen.copyWith(localImagePath: path));

      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      await settle();

      expect(c.items.value.single.localImagePath, path);
      verify(() => repo.uploadBidPhoto(path)).called(1);
      expect(c.details()!.items.single.imageKey, 'bids/sender-1/panier.jpg');
    });

    test('fichier déjà effacé (« Retirer », déconnexion) : aucun envoi, '
        'article sans image, jamais d exception', () async {
      final gone = '${tmp.path}/disparu.jpg';
      ShoppingCartDraftStore.set(_draft(items: [_item('zara', image: gone)]));
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      await settle();

      verifyNever(() => repo.uploadBidPhoto(any()));
      expect(c.itemImagesUploading, isFalse);
      expect(c.details()!.items.single.imageKey, isNull);
    });

    test('article retiré pendant son envoi : la demande ne l attend plus et '
        'ne le porte pas', () async {
      final path = image('item-1');
      final upload = Completer<String>();
      when(() => repo.uploadBidPhoto(path)).thenAnswer((_) => upload.future);
      ShoppingCartDraftStore.set(
        _draft(
          items: [
            _item('zara', image: path),
            _item(
              'zara',
              localId: 'item-2',
              name: 'Sac cabas',
              url: 'https://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      await settle();
      expect(c.itemImagesUploading, isTrue);

      c.removeItem('item-1');
      expect(c.itemImagesUploading, isFalse);
      upload.complete('bids/sender-1/k1.jpg');
      await settle();

      expect(c.details()!.items.map((i) => i.name), ['Sac cabas']);
      // Retiré de la demande, pas de la sélection.
    });

    test('sans dépôt (tests d écran) : aucun envoi, articles gardés', () {
      ShoppingCartDraftStore.set(
        _draft(items: [_item('zara', image: image('item-1'))]),
      );
      final c = ShoppingPurchaseController(
        capture: BidPhotosCubit(repo, analytics),
      );
      addTearDown(c.dispose);
      c.applyPendingDraft();
      expect(c.itemImagesUploading, isFalse);
      expect(c.items.value, hasLength(1));
    });
  });

  group('preuve du panier (D2)', () {
    test('details() with items and no capture is complete', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);

      final details = c.details()!;
      expect(details.cartCaptureKey, isNull);
      expect(details.items, hasLength(1));
    });

    test('details() without items nor capture is null', () {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      c.removeItem('item-1');

      expect(c.items.value, isEmpty);
      expect(c.details(), isNull);
    });

    test('capture exigée après un refus du back : sans capture, plus rien '
        'ne part ; avec, articles et capture partent', () async {
      ShoppingCartDraftStore.set(_draft());
      final c = controller()..applyPendingDraft();
      c.deliveryDate.value = DateTime(2026, 12, 20);
      expect(c.details(), isNotNull);
      expect(c.captureRequired.value, isFalse);

      c.requireCapture();
      expect(c.captureRequired.value, isTrue);
      expect(c.details(), isNull);
      final snapshot = c.applyTo(const CreateBidSnapshot.empty());
      expect(snapshot.captureRequired, isTrue);
      expect(snapshot.itemCount, 1);

      await complete(c);
      final details = c.details()!;
      expect(details.items, hasLength(1));
      expect(details.cartCaptureKey, 'bids/sender-1/panier.jpg');
    });

    test('instantané : nombre d articles et envois en cours', () async {
      final path = image('item-1');
      final upload = Completer<String>();
      when(() => repo.uploadBidPhoto(path)).thenAnswer((_) => upload.future);
      ShoppingCartDraftStore.set(_draft(items: [_item('zara', image: path)]));
      final c = controller()..applyPendingDraft();
      await settle();

      final during = c.applyTo(const CreateBidSnapshot.empty());
      expect(during.itemCount, 1);
      expect(during.itemImagesUploading, isTrue);

      upload.complete('bids/sender-1/k1.jpg');
      await settle();
      final after = c.applyTo(const CreateBidSnapshot.empty());
      expect(after.itemImagesUploading, isFalse);
    });
  });

  group('valeur suggérée', () {
    test('suggestedParcelValue sums same-currency prices and is null when '
        'one price is missing', () {
      ShoppingCartDraftStore.set(
        _draft(
          items: [
            _item('zara'),
            _item(
              'zara',
              localId: 'item-2',
              price: 20.05,
              url: 'https://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      final c = controller()..applyPendingDraft();
      expect(c.suggestedParcelValue('EUR'), 60.0);
      // Autre devise que celle du trajet : rien de suggéré.
      expect(c.suggestedParcelValue('XOF'), isNull);

      ShoppingCartDraftStore.set(
        _draft(
          items: [
            _item('zara'),
            _item(
              'zara',
              localId: 'item-2',
              price: null,
              currency: null,
              url: 'https://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      final missing = controller()..applyPendingDraft();
      expect(missing.suggestedParcelValue('EUR'), isNull);
    });

    test('suggestedParcelValue multiplies each price by its quantity', () {
      ShoppingCartDraftStore.set(
        _draft(
          items: [
            _item('zara', quantity: 2),
            _item(
              'zara',
              localId: 'item-2',
              price: 10,
              url: 'https://www.zara.com/fr/fr/sac-p2.html',
            ),
          ],
        ),
      );
      final c = controller()..applyPendingDraft();
      expect(c.suggestedParcelValue('EUR'), 89.9);
    });

    test('sans article : rien de suggéré', () {
      expect(controller().suggestedParcelValue('EUR'), isNull);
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

    test('requestSent removes sent items from the selection only', () {
      final robe = _item('zara');
      final sac = _item(
        'zara',
        localId: 'item-2',
        name: 'Sac cabas',
        url: 'https://www.zara.com/fr/fr/sac-p2.html',
      );
      final pull = _item(
        'zara',
        localId: 'item-3',
        name: 'Pull',
        url: 'https://www.zara.com/fr/fr/pull-p3.html',
      );
      final shein = ShoppingSelectionItem(
        localId: 'item-4',
        merchantKey: 'shein',
        merchantCode: 'shein',
        merchantName: 'Shein',
        name: 'Jupe',
        priceAmount: null,
        priceCurrency: null,
        productUrl: Uri.parse('https://fr.shein.com/jupe-p4.html'),
        imageSourceUrl: null,
        source: ShoppingItemSource.page,
        addedAt: DateTime(2026, 12, 14, 11),
      );
      for (final i in [robe, sac, pull, shein]) {
        ShoppingSelectionStore.add(i);
      }
      // « Trouver un voyageur » sur Zara : robe, sac et pull.
      ShoppingCartDraftStore.set(_draft(items: [robe, sac, pull]));
      final c = controller()..applyPendingDraft();
      // Le pull est retiré de la demande : il reste dans la sélection.
      c.removeItem('item-3');

      c.requestSent();

      expect(ShoppingSelectionStore.items.map((i) => i.localId), [
        'item-3',
        'item-4',
      ]);
      expect(ShoppingCartDraftStore.current, isNull);
    });

    test('requestSent efface les images des articles partis, jamais celles '
        'des articles retirés de la demande', () {
      final robePath = image('item-1');
      final sacPath = image('item-2');
      final robe = _item('zara', image: robePath);
      final sac = _item(
        'zara',
        localId: 'item-2',
        name: 'Sac cabas',
        url: 'https://www.zara.com/fr/fr/sac-p2.html',
        image: sacPath,
      );
      // Image déjà effacée : jamais d'exception.
      final pull = _item(
        'zara',
        localId: 'item-3',
        name: 'Pull',
        url: 'https://www.zara.com/fr/fr/pull-p3.html',
        image: '${tmp.path}/disparu.jpg',
      );
      for (final i in [robe, sac, pull]) {
        ShoppingSelectionStore.add(i);
      }
      ShoppingCartDraftStore.set(_draft(items: [robe, sac, pull]));
      final c = controller()..applyPendingDraft();
      c.removeItem('item-2');

      c.requestSent();

      expect(File(robePath).existsSync(), isFalse);
      // Le sac reste dans la sélection, avec son image.
      expect(File(sacPath).existsSync(), isTrue);
      expect(ShoppingSelectionStore.items.map((i) => i.localId), ['item-2']);
      expect(c.captureRequired.value, isFalse);
    });

    test('« J ai déjà le colis » puis fermeture : brouillon vidé, sélection '
        'intacte', () {
      ShoppingSelectionStore.add(_item('zara'));
      ShoppingCartDraftStore.set(_draft());
      final c = controller(autoDispose: false)..applyPendingDraft();
      c.online.value = false;
      // Le choix seul ne l'efface pas : l'expéditeur peut revenir en arrière.
      expect(ShoppingCartDraftStore.current, isNotNull);
      c.dispose();
      expect(ShoppingCartDraftStore.current, isNull);
      expect(ShoppingSelectionStore.items, hasLength(1));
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
      ShoppingSelectionStore.add(_item('zara'));
      controller(autoDispose: false)
        ..requestSent()
        ..dispose();
      expect(ShoppingCartDraftStore.current, same(draft));
      expect(ShoppingSelectionStore.items, hasLength(1));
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

    test('fermé pendant un envoi : rien n est écrit après', () async {
      final path = image('item-1');
      final upload = Completer<String>();
      when(() => repo.uploadBidPhoto(path)).thenAnswer((_) => upload.future);
      ShoppingCartDraftStore.set(_draft(items: [_item('zara', image: path)]));
      final c = controller(autoDispose: false)..applyPendingDraft();
      await settle();
      c.dispose();
      upload.completeError(const OfflineException());
      await settle();
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.shoppingSelectionImageFailed,
          properties: any(named: 'properties'),
        ),
      );
    });
  });
}
