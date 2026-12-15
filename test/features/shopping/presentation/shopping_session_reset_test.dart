import 'dart:async';
import 'dart:io';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../../helpers/fake_web_view_platform.dart';

/// Dossier temporaire du téléphone, pointé sur un dossier de test.
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getTemporaryPath() async => root;
}

/// Ce que la partie Shopping garde pour le compte qui part s'oublie à la
/// déconnexion (revue finale du lot 2, I1) : sans le vidage des cookies, un
/// deuxième compte sur le même téléphone ouvrait Amazon ou Shein déjà
/// connecté comme le premier.
void main() {
  late ShoppingSiteBannerMemory memory;
  late Directory temp;
  late PathProviderPlatform originalPaths;

  setUpAll(() => WebViewPlatform.instance = FakeWebViewPlatform());

  setUp(() async {
    FakeWebViewPlatform.reset();
    temp = await Directory.systemTemp.createTemp('shopping_reset_test');
    originalPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _FakePathProvider(temp.path);
    memory = ShoppingSiteBannerMemory()..markSeen();
    final item = ShoppingSelectionItem(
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
    );
    ShoppingCartDraftStore.set(
      ShoppingCartDraft(
        merchantKey: 'amazon',
        merchantCode: 'amazon',
        merchantName: 'Amazon',
        items: [item],
        createdAt: DateTime(2026, 12, 14, 10),
      ),
    );
    ShoppingSelectionStore.add(item);
  });

  tearDown(() async {
    ShoppingCartDraftStore.clear();
    ShoppingSelectionStore.clear();
    PathProviderPlatform.instance = originalPaths;
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  test('reset clears the selection and deletes its folder', () async {
    final folder = Directory('${temp.path}/$kShoppingSelectionFolderName')
      ..createSync(recursive: true);
    final image = File('${folder.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);

    resetShoppingSessionMemory(bannerMemory: memory);

    expect(ShoppingSelectionStore.items, isEmpty);
    expect(ShoppingCartDraftStore.current, isNull);
    // Vidage du dossier sans attente : il finit sans rien lever.
    for (var i = 0; i < 100 && folder.existsSync(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(image.existsSync(), isFalse);
    expect(folder.existsSync(), isFalse);
    // Le reste du dossier temporaire du téléphone n'est pas touché.
    expect(temp.existsSync(), isTrue);
  });

  test('logout clears the reminder memory : panier gardé vidé, sélection '
      'vidée, rappel de paiement à revoir, cookies des sites marchands '
      'vidés', () async {
    resetShoppingSessionMemory(bannerMemory: memory);
    await pumpEventQueue();

    expect(ShoppingCartDraftStore.current, isNull);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(memory.seen, isFalse);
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
    expect(memory.seen, isFalse);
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
    expect(memory.seen, isFalse);
  });

  test('mémoire du bandeau non enregistrée : panier et cookies vidés quand '
      'même', () async {
    resetShoppingSessionMemory();
    await pumpEventQueue();

    expect(ShoppingCartDraftStore.current, isNull);
    expect(FakeWebViewPlatform.cookieClears, 1);
  });

  group('lancement de l app', () {
    test('images laissées par une session arrêtée sans déconnexion : le '
        'dossier est vidé, le reste du dossier temporaire gardé', () async {
      // Lancement : la sélection, en mémoire, est vide.
      ShoppingSelectionStore.clear();
      ShoppingCartDraftStore.clear();
      final folder = Directory('${temp.path}/$kShoppingSelectionFolderName')
        ..createSync(recursive: true);
      final orphan = File('${folder.path}/1765700000-1.jpg')
        ..writeAsBytesSync([1, 2, 3]);
      final other = File('${temp.path}/autre.tmp')..writeAsBytesSync([4]);

      await deleteShoppingFilesOfPreviousRun();

      expect(orphan.existsSync(), isFalse);
      expect(folder.existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
    });

    test('la sélection compte déjà un article : rien n est effacé', () async {
      expect(ShoppingSelectionStore.items, isNotEmpty);
      final folder = Directory('${temp.path}/$kShoppingSelectionFolderName')
        ..createSync(recursive: true);
      final image = File('${folder.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);

      await deleteShoppingFilesOfPreviousRun();

      expect(image.existsSync(), isTrue);
    });

    group('premier chargement du drapeau', () {
      tearDown(resetShoppingFlagForTest);

      test('le drapeau ne s allume qu une fois le dossier vidé', () async {
        ShoppingSelectionStore.clear();
        final folder = Directory('${temp.path}/$kShoppingSelectionFolderName')
          ..createSync(recursive: true);
        final orphan = File('${folder.path}/1765700000-1.jpg')
          ..writeAsBytesSync([1, 2, 3]);
        final root = Completer<Directory>();

        final launch = loadShoppingConfigAtLaunch(
          () async => const ShoppingConfig(enabled: true),
          tempRoot: () => root.future,
        );
        await pumpEventQueue();
        // Drapeau lu, nettoyage pas fini : toujours éteint.
        expect(shoppingEnabled(), isFalse);
        expect(orphan.existsSync(), isTrue);

        root.complete(temp);
        await launch;
        expect(orphan.existsSync(), isFalse);
        expect(shoppingEnabled(), isTrue);
      });

      test('nettoyage trop lent : le drapeau s allume après le délai, sans '
          'attendre davantage', () async {
        ShoppingSelectionStore.clear();
        await loadShoppingConfigAtLaunch(
          () async => const ShoppingConfig(enabled: true),
          cleanupTimeout: const Duration(milliseconds: 20),
          tempRoot: () => Completer<Directory>().future,
        );
        expect(shoppingEnabled(), isTrue);
      });

      test('lecture du drapeau en échec : éteint, rien ne remonte, le '
          'dossier est quand même vidé', () async {
        ShoppingSelectionStore.clear();
        final folder = Directory('${temp.path}/$kShoppingSelectionFolderName')
          ..createSync(recursive: true);
        await expectLater(
          loadShoppingConfigAtLaunch(() async => throw StateError('404')),
          completes,
        );
        expect(shoppingEnabled(), isFalse);
        for (var i = 0; i < 100 && folder.existsSync(); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(folder.existsSync(), isFalse);
      });
    });

    test('dossier absent ou dossier temporaire illisible : rien ne '
        'remonte', () async {
      ShoppingSelectionStore.clear();
      await expectLater(deleteShoppingFilesOfPreviousRun(), completes);
      await expectLater(
        deleteShoppingFilesOfPreviousRun(
          tempRoot: () async => throw const FileSystemException('refusé'),
        ),
        completes,
      );
    });
  });

  test('clearShoppingSiteCookies ne lève jamais', () async {
    FakeWebViewPlatform.clearCookiesThrows = true;
    await expectLater(clearShoppingSiteCookies(), completes);

    FakeWebViewPlatform.clearCookiesThrows = false;
    FakeWebViewPlatform.cookieManagerUnavailable = true;
    await expectLater(clearShoppingSiteCookies(), completes);
  });
}
