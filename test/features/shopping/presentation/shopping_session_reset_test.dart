import 'dart:async';
import 'dart:io';

import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/features/shopping/bloc/shopping_site_cubit.dart';
import 'package:dony/features/shopping/data/shopping_destination_memory.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:dony/features/shopping/data/shopping_selection_vault.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/domain/shopping_trip_choice.dart';
import 'package:dony/features/shopping/presentation/shopping_session_reset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import '../../../helpers/fake_web_view_platform.dart';
import '../../../helpers/form_draft_test_doubles.dart';
import '../../../helpers/shopping_departures_test_helpers.dart';

/// Dossiers du téléphone, pointés sur des dossiers de test.
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider({required this.support, required this.temporary});

  final String support;
  final String temporary;

  @override
  Future<String?> getApplicationSupportPath() async => support;

  @override
  Future<String?> getTemporaryPath() async => temporary;
}

/// Ce que la partie Shopping garde pour le compte qui part s'oublie à la
/// déconnexion (revue finale du lot 2, I1) : sans le vidage des cookies, un
/// deuxième compte sur le même téléphone ouvrait Amazon ou Shein déjà
/// connecté comme le premier.
void main() {
  late ShoppingSiteBannerMemory memory;

  /// Dossier de l'app : les photos des articles y restent d'un lancement à
  /// l'autre.
  late Directory support;

  /// Dossier temporaire : les photos y étaient avant la liste gardée 7 jours.
  late Directory temp;
  late InMemoryFormDraftStorage storage;
  late ShoppingSelectionItem article;
  late PathProviderPlatform originalPaths;

  setUpAll(() => WebViewPlatform.instance = FakeWebViewPlatform());

  setUp(() async {
    FakeWebViewPlatform.reset();
    support = await Directory.systemTemp.createTemp('shopping_reset_app');
    temp = await Directory.systemTemp.createTemp('shopping_reset_temp');
    storage = InMemoryFormDraftStorage();
    originalPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _FakePathProvider(
      support: support.path,
      temporary: temp.path,
    );
    memory = ShoppingSiteBannerMemory()..markSeen();
    article = ShoppingSelectionItem(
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
    ShoppingSelectionStore.add(article);
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    PathProviderPlatform.instance = originalPaths;
    for (final d in [support, temp]) {
      if (d.existsSync()) await d.delete(recursive: true);
    }
  });

  Directory folder([Directory? root]) =>
      Directory('${(root ?? support).path}/$kShoppingSelectionFolderName');

  File photo(String name, {Directory? root}) =>
      File('${folder(root).path}/$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3]);

  ShoppingSelectionVault vault({String? uid = 'uid-1'}) {
    final v = ShoppingSelectionVault(
      storage: storage,
      currentUid: () => uid,
      imageDirectory: shoppingSelectionDirectory,
      writeDelay: Duration.zero,
    );
    addTearDown(v.dispose);
    return v;
  }

  Future<void> eventually(bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue);
  }

  test('déconnexion : liste, photos et liste gardée effacées', () async {
    final image = photo('a.jpg');
    // Photo laissée par une version d'avant dans le dossier temporaire.
    final legacy = photo('b.jpg', root: temp);
    final v = vault()..start();
    ShoppingSelectionStore.update(
      ShoppingSelectionStore.items.single.copyWith(quantity: 2),
    );
    await eventually(() => storage.values.isNotEmpty);

    ShoppingTripChoiceStore.choose(ShoppingTripChoice.of(moussa(), abidjan));
    final city = ShoppingDestinationMemory()..remember(abidjan);

    resetShoppingSessionMemory(
      bannerMemory: memory,
      selectionVault: v,
      destinationMemory: city,
    );

    expect(ShoppingTripChoiceStore.value, isNull);
    expect(city.last, isNull);
    expect(ShoppingSelectionStore.items, isEmpty);
    await eventually(
      () =>
          storage.values.isEmpty && !image.existsSync() && !legacy.existsSync(),
    );
    expect(folder().existsSync(), isFalse);
    // Le reste des dossiers du téléphone n'est pas touché.
    expect(support.existsSync(), isTrue);
    expect(temp.existsSync(), isTrue);
  });

  test(
    'logout clears the reminder memory : sélection vidée, rappel de paiement à revoir, cookies des sites marchands '
    'vidés',
    () async {
      resetShoppingSessionMemory(bannerMemory: memory);
      await pumpEventQueue();

      expect(ShoppingSelectionStore.items, isEmpty);
      expect(memory.seen, isFalse);
      expect(FakeWebViewPlatform.cookieClears, 1);
    },
  );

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
    expect(memory.seen, isFalse);
  });

  test(
    'mémoire du bandeau non enregistrée : cookies vidés quand même',
    () async {
      resetShoppingSessionMemory();
      await pumpEventQueue();

      expect(FakeWebViewPlatform.cookieClears, 1);
    },
  );

  group('lancement de l app', () {
    test('la liste revient ; photo utilisée gardée, photo orpheline et '
        'ancien dossier temporaire effacés', () async {
      final used = photo('a.jpg');
      final first = vault()..start();
      ShoppingSelectionStore.update(
        ShoppingSelectionStore.items.single.copyWith(localImagePath: used.path),
      );
      await eventually(() => storage.values.isNotEmpty);
      // L'app est tuée sans déconnexion.
      await first.dispose();
      ShoppingSelectionStore.clear();
      final orphan = photo('1765700000-1.jpg');
      final legacy = photo('vieux.jpg', root: temp);
      final other = File('${temp.path}/autre.tmp')..writeAsBytesSync([4]);

      await restoreShoppingSelectionAtLaunch(vault: vault());

      expect(ShoppingSelectionStore.items.single.localImagePath, used.path);
      expect(used.existsSync(), isTrue);
      expect(orphan.existsSync(), isFalse);
      expect(legacy.existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
    });

    test('trousseau illisible : aucune photo n est effacée', () async {
      ShoppingSelectionStore.clear();
      final image = photo('a.jpg');
      storage.failReads = true;

      await restoreShoppingSelectionAtLaunch(vault: vault());

      expect(image.existsSync(), isTrue);
    });

    test('après le lancement, un ajout se garde', () async {
      ShoppingSelectionStore.clear();
      await restoreShoppingSelectionAtLaunch(vault: vault());
      ShoppingSelectionStore.add(article);
      await eventually(() => storage.values.isNotEmpty);
    });

    group('premier chargement du drapeau', () {
      tearDown(resetShoppingFlagForTest);

      test('le drapeau ne s allume qu une fois le dossier vidé', () async {
        ShoppingSelectionStore.clear();
        final orphan = photo('1765700000-1.jpg');
        final root = Completer<Directory>();

        final launch = loadShoppingConfigAtLaunch(
          () async => const ShoppingConfig(enabled: true),
          root: () => root.future,
        );
        await pumpEventQueue();
        // Drapeau lu, nettoyage pas fini : toujours éteint.
        expect(shoppingEnabled(), isFalse);
        expect(orphan.existsSync(), isTrue);

        root.complete(support);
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
          root: () => Completer<Directory>().future,
        );
        expect(shoppingEnabled(), isTrue);
      });

      test('lecture du drapeau en échec : éteint, rien ne remonte, le '
          'dossier est quand même vidé', () async {
        ShoppingSelectionStore.clear();
        photo('1765700000-1.jpg');
        await expectLater(
          loadShoppingConfigAtLaunch(() async => throw StateError('404')),
          completes,
        );
        expect(shoppingEnabled(), isFalse);
        await eventually(() => !folder().existsSync());
      });
    });

    test('dossier absent ou dossier de l app illisible : rien ne '
        'remonte', () async {
      ShoppingSelectionStore.clear();
      await expectLater(restoreShoppingSelectionAtLaunch(), completes);
      await expectLater(
        restoreShoppingSelectionAtLaunch(
          root: () async => throw const FileSystemException('refusé'),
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
