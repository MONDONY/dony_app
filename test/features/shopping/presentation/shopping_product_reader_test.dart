import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dony/features/shopping/domain/shopping_product_snapshot.dart';
import 'package:dony/features/shopping/presentation/shopping_product_reader.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lecteur de fiche produit : contrôle de la page AVANT le script, script
/// constant lancé une fois, délai de 3 s, toute erreur en `invalidResult`.
void main() {
  final product = Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2');

  String envelopeFor(Uri page, {Map<String, Object?>? ld}) => jsonEncode({
    'v': 1,
    'blocked': false,
    'page': 'https://${page.host}${page.path}',
    'ld': [?ld],
    'meta': <String, String>{},
    'canonical': null,
  });

  late List<String> scripts;
  late int titleReads;

  setUp(() {
    scripts = [];
    titleReads = 0;
  });

  ShoppingProductReader reader({
    Uri? page,
    bool noPage = false,
    FutureOr<Object> Function()? result,
    String? title = 'Titre de la page',
  }) => ShoppingProductReader(
    runScript: (script) async {
      scripts.add(script);
      return result == null
          ? envelopeFor(
              page ?? product,
              ld: {'@type': 'Product', 'name': 'Robe'},
            )
          : await result();
    },
    currentUrl: () async => noPage ? null : page ?? product,
    title: () async {
      titleReads++;
      return title;
    },
  );

  ShoppingProductReadFailure refused(ShoppingProductRead read) {
    expect(read, isA<ShoppingProductRefused>());
    return (read as ShoppingProductRefused).reason;
  }

  test('runs the constant script once and returns the product', () async {
    final read = await reader().read();
    expect(read, isA<ShoppingProductFound>());
    expect((read as ShoppingProductFound).snapshot.name, 'Robe');
    expect(scripts, [kShoppingProductReaderScript]);
    // Le titre ne sert qu'à l'ajout à la main.
    expect(titleReads, 0);
  });

  test('never runs the script on a refused page', () async {
    for (final page in [
      'https://www.zara.com/fr/fr/shop/cart',
      'https://www.amazon.fr/ap/signin',
      'https://secure.asos.com/fr/identity/login',
    ]) {
      final read = await reader(page: Uri.parse(page)).read();
      expect(refused(read), ShoppingProductReadFailure.blockedPage);
    }
    expect(scripts, isEmpty);
    expect(titleReads, 0);
  });

  // Recette du 15/12 (E1) : la page de résultats de Zara donnait un article
  // au titre de la page (« Moteur de recherche | ZARA France »).
  test(
    'search results and listings : listingPage, no script, no prefill',
    () async {
      for (final page in [
        'https://www.zara.com/fr/fr/search?searchTerm=robe%20noire&section=WOMAN',
        'https://www.amazon.fr/s?k=robe',
        'https://boutique.example.com/collections/robes',
      ]) {
        final r = reader(page: Uri.parse(page));
        expect(refused(await r.read()), ShoppingProductReadFailure.listingPage);
        expect(await r.manualPrefill(), isNull, reason: page);
      }
      expect(scripts, isEmpty);
      expect(titleReads, 0);
    },
  );

  test('a cart with a search parameter stays a blockedPage', () async {
    final read = await reader(
      page: Uri.parse('https://www.zara.com/fr/fr/shop/cart?searchTerm=robe'),
    ).read();
    expect(refused(read), ShoppingProductReadFailure.blockedPage);
  });

  test('no readable page : invalidResult without script', () async {
    expect(
      refused(await reader(noPage: true).read()),
      ShoppingProductReadFailure.invalidResult,
    );
    final throwing = ShoppingProductReader(
      runScript: (script) async {
        scripts.add(script);
        return '';
      },
      currentUrl: () async => throw StateError('WebView détruite'),
      title: () async => null,
    );
    expect(
      refused(await throwing.read()),
      ShoppingProductReadFailure.invalidResult,
    );
    expect(scripts, isEmpty);
  });

  test('script error gives invalidResult', () async {
    final read = await reader(
      result: () => throw Exception('JavaScript error'),
    ).read();
    expect(refused(read), ShoppingProductReadFailure.invalidResult);
  });

  test('timeout after 3 s gives invalidResult', () {
    fakeAsync((async) {
      final never = Completer<Object>();
      ShoppingProductRead? read;
      unawaited(
        reader(result: () => never.future).read().then((r) => read = r),
      );
      async.elapse(const Duration(milliseconds: 2900));
      expect(read, isNull);
      async.elapse(const Duration(milliseconds: 200));
      expect(read, isA<ShoppingProductRefused>());
      expect(
        (read! as ShoppingProductRefused).reason,
        ShoppingProductReadFailure.invalidResult,
      );
    });
    expect(ShoppingProductReader.timeout, const Duration(seconds: 3));
  });

  test('no name : the page title is read for the manual add', () async {
    final read = await reader(
      result: () => envelopeFor(product),
      title: '  Robe   midi  ',
    ).read();
    expect(read, isA<ShoppingProductManual>());
    expect((read as ShoppingProductManual).title, 'Robe midi');
    expect(
      read.productUrl,
      Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
    );
    expect(titleReads, 1);
  });

  test('title that fails to read : manual add with an empty title', () async {
    final failing = ShoppingProductReader(
      runScript: (_) async => envelopeFor(product),
      currentUrl: () async => product,
      title: () async => throw StateError('pas de titre'),
    );
    final read = await failing.read();
    expect(read, isA<ShoppingProductManual>());
    expect((read as ShoppingProductManual).title, isEmpty);
  });

  test('reader script is byte-identical to lot 2b', () {
    // Empreinte du plan (30fe28c1…, 1 712 octets) : calculée sur le texte
    // source, qui garde le saut de ligne qui suit `r'''` ; Dart retire ce
    // premier saut de ligne de la valeur de la constante (1 711 octets).
    expect(
      sha256.convert(utf8.encode('\n$kShoppingProductReaderScript')).toString(),
      '30fe28c12902839677c99e86980691ac94c12dcf76ec243ceeb4c8e63d4356c3',
    );
    expect(
      sha256.convert(utf8.encode(kShoppingProductReaderScript)).toString(),
      'c45010e58a473b8e6c09de0873b2b6c652f45ca7599cc5280c99aa9d471335ad',
    );
    expect(utf8.encode(kShoppingProductReaderScript), hasLength(1711));
  });

  test('manualPrefill gives the cleaned real link', () async {
    final prefill = await reader(
      page: Uri.parse(
        'https://www.zara.com/fr/fr/robe-p1.html?v1=2&utm_source=ig&sid=9#avis',
      ),
    ).manualPrefill();
    expect(
      prefill!.productUrl,
      Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
    );
  });

  test('manualPrefill : real link and title, never a script', () async {
    final prefill = await reader(title: '  Robe   midi ').manualPrefill();
    expect(prefill, isNotNull);
    expect(
      prefill!.productUrl,
      Uri.parse('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
    );
    expect(prefill.title, 'Robe midi');
    expect(scripts, isEmpty);
  });

  test('manualPrefill on a refused page, an http page or no page : null, '
      'never a script', () async {
    for (final page in [
      'https://www.zara.com/fr/fr/shop/cart',
      'https://www.amazon.fr/ap/signin',
      'http://www.zara.com/fr/fr/robe-p1.html',
    ]) {
      expect(
        await reader(page: Uri.parse(page)).manualPrefill(),
        isNull,
        reason: page,
      );
    }
    expect(await reader(noPage: true).manualPrefill(), isNull);
    final throwing = ShoppingProductReader(
      runScript: (script) async {
        scripts.add(script);
        return '';
      },
      currentUrl: () async => throw StateError('WebView détruite'),
      title: () async => 'Titre',
    );
    expect(await throwing.manualPrefill(), isNull);
    expect(scripts, isEmpty);
    expect(titleReads, 0);
  });

  test('the script stays the closed reader of D1', () {
    // Jamais de canal ni d'envoi : seul un retour de valeur.
    for (final forbidden in [
      'postMessage',
      'fetch(',
      'XMLHttpRequest',
      'document.cookie',
      'localStorage',
      'sessionStorage',
      '.value',
      'innerText',
      'src=',
      'eval(',
    ]) {
      expect(
        kShoppingProductReaderScript,
        isNot(contains(forbidden)),
        reason: forbidden,
      );
    }
    expect(kShoppingProductReaderScript, contains('input[type=password]'));
    expect(kShoppingProductReaderScript, contains('out.length>65536'));
  });

  test('the script and the parser read exactly the same keys', () {
    // Tableaux `K` (JSON-LD) et `M` (balises meta) du script.
    Set<String> jsArray(String name) {
      final match = RegExp(
        'var $name=\\[([^\\]]*)\\]',
      ).firstMatch(kShoppingProductReaderScript);
      expect(match, isNotNull, reason: name);
      return {
        for (final raw in match!.group(1)!.split(','))
          raw.trim().replaceAll("'", ''),
      };
    }

    expect(jsArray('K'), kShoppingProductLdKeys.toSet());
    expect(kShoppingProductLdKeys.toSet(), hasLength(11));
    expect(jsArray('M'), kShoppingProductMetaKeys.toSet());
    expect(kShoppingProductMetaKeys.toSet(), hasLength(8));
  });
}
