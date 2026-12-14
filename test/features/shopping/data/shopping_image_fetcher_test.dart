import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Réponse programmée pour une adresse.
class _Reply {
  _Reply(this.status, {this.headers = const {}, this.body = const []});

  /// Redirection vers [location].
  _Reply.redirect(String location, {int status = 302})
    : this(
        status,
        headers: {
          'location': [location],
        },
      );

  /// Image servie en 200 avec son type annoncé.
  _Reply.image(String type, List<int> bytes)
    : this(
        200,
        headers: {
          'content-type': [type],
        },
        body: [Uint8List.fromList(bytes)],
      );

  final int status;
  final Map<String, List<String>> headers;
  final List<Uint8List> body;
}

/// Adaptateur Dio factice : enregistre chaque requête (adresse, en-têtes) et
/// rend la réponse programmée pour son adresse ; [hang] : aucune réponse.
class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final replies = <String, _Reply>{};
  bool hang = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    if (hang) return Completer<ResponseBody>().future;
    final reply = replies['${options.uri}'];
    if (reply == null) {
      return Future.value(ResponseBody.fromString('', 404));
    }
    return Future.value(
      ResponseBody(
        Stream.fromIterable(reply.body),
        reply.status,
        headers: reply.headers,
      ),
    );
  }

  @override
  void close({bool force = false}) {}
}

List<int> _padded(List<int> head, [int length = 64]) => [
  ...head,
  ...List.filled(length - head.length, 0x11),
];

final _jpeg = _padded([0xFF, 0xD8, 0xFF, 0xE0]);
final _png = _padded([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
final _webp = _padded([
  ...'RIFF'.codeUnits,
  0x24,
  0,
  0,
  0,
  ...'WEBP'.codeUnits,
]);

const _image = 'https://static.zara.net/photos/robe.jpg';

void main() {
  late Directory root;
  late _Adapter adapter;
  late Dio dio;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('shopping_fetcher_test');
    adapter = _Adapter();
    dio = Dio()..httpClientAdapter = adapter;
  });

  tearDown(() async {
    if (root.existsSync()) await root.delete(recursive: true);
  });

  ShoppingImageFetcher fetcher() =>
      ShoppingImageFetcher(dio: dio, tempRoot: () async => root);

  Directory selectionDir() =>
      Directory('${root.path}/$kShoppingSelectionFolderName');

  /// Fichiers laissés dans le dossier de la sélection.
  List<String> leftFiles() => selectionDir().existsSync()
      ? [for (final f in selectionDir().listSync()) f.path]
      : const [];

  ShoppingImageFailure? failure(ShoppingImageFetch result) =>
      result is ShoppingImageFetchFailed ? result.reason : null;

  test('refuses an http url without any request', () async {
    for (final url in [
      'http://static.zara.net/robe.jpg',
      // Identifiants : `HttpClient` en ferait un en-tête `Authorization`.
      // (Un `@` seul est effacé par `Uri.parse` : rien ne part avec.)
      'https://user:secret@static.zara.net/robe.jpg',
      'ftp://static.zara.net/robe.jpg',
      'https:///robe.jpg',
    ]) {
      final result = await fetcher().fetch(Uri.parse(url), localId: 'a');
      expect(failure(result), ShoppingImageFailure.notHttps, reason: url);
    }
    expect(adapter.requests, isEmpty);
    expect(leftFiles(), isEmpty);
  });

  test('refuses a redirect to http', () async {
    adapter.replies[_image] = _Reply.redirect('http://cdn.zara.net/robe.jpg');
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.redirectNotHttps);
    expect(adapter.requests, hasLength(1));
    expect(leftFiles(), isEmpty);
  });

  test('a redirect carrying credentials is refused like http', () async {
    adapter.replies[_image] = _Reply.redirect(
      'https://user:pass@cdn.zara.net/robe.jpg',
    );
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.redirectNotHttps);
    expect(adapter.requests, hasLength(1));
  });

  test('stops after 3 redirects', () async {
    adapter.replies
      ..[_image] = _Reply.redirect('https://cdn1.zara.net/r.jpg')
      ..['https://cdn1.zara.net/r.jpg'] = _Reply.redirect(
        'https://cdn2.zara.net/r.jpg',
        status: 301,
      )
      ..['https://cdn2.zara.net/r.jpg'] = _Reply.redirect(
        'https://cdn3.zara.net/r.jpg',
        status: 307,
      )
      ..['https://cdn3.zara.net/r.jpg'] = _Reply.redirect(
        'https://cdn4.zara.net/r.jpg',
        status: 308,
      )
      ..['https://cdn4.zara.net/r.jpg'] = _Reply.image('image/jpeg', _jpeg);
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.tooManyRedirects);
    // Le départ et trois sauts : le quatrième n'est jamais demandé.
    expect(adapter.requests, hasLength(4));
    expect(leftFiles(), isEmpty);
  });

  test(
    '3 redirects, relative ones included, then the image : fetched',
    () async {
      adapter.replies
        ..[_image] = _Reply.redirect('/r1.jpg')
        ..['https://static.zara.net/r1.jpg'] = _Reply.redirect(
          'https://cdn.zara.net/r2.jpg',
          status: 303,
        )
        ..['https://cdn.zara.net/r2.jpg'] = _Reply.redirect('r3.jpg')
        ..['https://cdn.zara.net/r3.jpg'] = _Reply.image('image/jpeg', _jpeg);
      final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
      expect(result, isA<ShoppingImageFetched>());
      expect(adapter.requests, hasLength(4));
    },
  );

  test('aborts beyond 5 MB without leaving a file', () async {
    const chunk = 256 * 1024;
    final big = <Uint8List>[
      Uint8List.fromList(_padded([0xFF, 0xD8, 0xFF, 0xE0], chunk)),
      for (var i = 1; i < 24; i++) Uint8List(chunk),
    ];
    expect(
      big.fold<int>(0, (n, c) => n + c.length),
      greaterThan(kShoppingItemImageMaxBytes),
    );
    adapter.replies[_image] = _Reply(
      200,
      headers: {
        'content-type': ['image/jpeg'],
      },
      body: big,
    );
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.tooLarge);
    expect(leftFiles(), isEmpty);
  });

  test('announced beyond 5 MB : refused before reading', () async {
    adapter.replies[_image] = _Reply(
      200,
      headers: {
        'content-type': ['image/jpeg'],
        'content-length': ['${kShoppingItemImageMaxBytes + 1}'],
      },
      body: [Uint8List.fromList(_jpeg)],
    );
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.tooLarge);
    expect(leftFiles(), isEmpty);
  });

  test('refuses text/html served with 200', () async {
    adapter.replies[_image] = _Reply.image(
      'text/html; charset=utf-8',
      '<html><body>Robe</body></html>'.codeUnits,
    );
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.notImage);
    expect(leftFiles(), isEmpty);
  });

  test('refuses image/png with wrong magic bytes', () async {
    adapter.replies[_image] = _Reply.image(
      'image/png',
      _padded('<html>'.codeUnits),
    );
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.notImage);
    expect(leftFiles(), isEmpty);
  });

  test('refuses image/avif', () async {
    adapter.replies[_image] = _Reply.image('image/avif', _jpeg);
    final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
    expect(failure(result), ShoppingImageFailure.notImage);
  });

  test('without a type, or under 12 bytes : not an image', () async {
    adapter.replies[_image] = _Reply(200, body: [Uint8List.fromList(_jpeg)]);
    expect(
      failure(await fetcher().fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.notImage,
    );
    adapter.replies[_image] = _Reply.image('image/jpeg', [0xFF, 0xD8, 0xFF]);
    expect(
      failure(await fetcher().fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.notImage,
    );
    expect(leftFiles(), isEmpty);
  });

  test('times out after 10 s', () {
    fakeAsync((async) {
      final hanging = _Adapter()..hang = true;
      final f = ShoppingImageFetcher(
        dio: Dio()..httpClientAdapter = hanging,
        tempRoot: () async => root,
      );
      ShoppingImageFetch? result;
      unawaited(
        f.fetch(Uri.parse(_image), localId: 'a').then((r) => result = r),
      );
      async.elapse(const Duration(seconds: 9));
      expect(result, isNull);
      async.elapse(const Duration(seconds: 1));
      expect(failure(result!), ShoppingImageFailure.timeout);
      expect(hanging.requests, hasLength(1));
    });
  });

  test('never sends Authorization nor Cookie', () async {
    // Un Dio qui porterait le jeton de l'app (en-têtes de base, intercepteur)
    // : rien de tout ça ne part chez le marchand.
    final appLike =
        Dio(
            BaseOptions(
              headers: {'Authorization': 'Bearer secret', 'Cookie': 'sid=1'},
            ),
          )
          ..httpClientAdapter = adapter
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) {
                options.headers['Authorization'] = 'Bearer intercepted';
                options.headers['cookie'] = 'session=2';
                handler.next(options);
              },
            ),
          );
    adapter.replies
      ..[_image] = _Reply.redirect('https://cdn.zara.net/robe.jpg')
      ..['https://cdn.zara.net/robe.jpg'] = _Reply.image('image/jpeg', _jpeg);
    final result = await ShoppingImageFetcher(
      dio: appLike,
      tempRoot: () async => root,
    ).fetch(Uri.parse(_image), localId: 'a');

    expect(result, isA<ShoppingImageFetched>());
    expect(adapter.requests, hasLength(2));
    for (final request in adapter.requests) {
      final names = request.headers.keys.map((k) => k.toLowerCase()).toSet();
      expect(names, isNot(contains('authorization')));
      expect(names, isNot(contains('cookie')));
      expect(request.headers['accept'] ?? request.headers['Accept'], isNotNull);
      expect(request.followRedirects, isFalse);
    }
  });

  test('writes <localId>.jpg under shopping_selection', () async {
    adapter.replies[_image] = _Reply.image('image/jpeg', _jpeg);
    final result = await fetcher().fetch(
      Uri.parse(_image),
      localId: '1765700000-1',
    );

    expect(result, isA<ShoppingImageFetched>());
    final fetched = result as ShoppingImageFetched;
    expect(fetched.path, '${selectionDir().path}/1765700000-1.jpg');
    expect(fetched.mimeType, 'image/jpeg');
    expect(fetched.bytes, _jpeg.length);
    expect(File(fetched.path).readAsBytesSync(), _jpeg);
    // Aucun fichier partiel laissé à côté.
    expect(leftFiles(), [fetched.path]);
    // Jamais l'adresse du marchand dans ce qui peut finir dans un journal.
    expect('$result', isNot(contains('zara')));
  });

  test('png and webp : extension from the bytes', () async {
    adapter.replies[_image] = _Reply.image('image/png', _png);
    final png = await fetcher().fetch(Uri.parse(_image), localId: 'p');
    expect((png as ShoppingImageFetched).path, endsWith('/p.png'));
    expect(png.mimeType, 'image/png');

    adapter.replies[_image] = _Reply.image('image/webp', _webp);
    final webp = await fetcher().fetch(Uri.parse(_image), localId: 'w');
    expect((webp as ShoppingImageFetched).path, endsWith('/w.webp'));
    expect(webp.mimeType, 'image/webp');
  });

  test('http error and network failure', () async {
    adapter.replies[_image] = _Reply(403);
    expect(
      failure(await fetcher().fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.httpError,
    );
    adapter.replies[_image] = _Reply(302);
    expect(
      failure(await fetcher().fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.httpError,
      reason: 'redirection sans adresse',
    );

    final failing = Dio()
      ..httpClientAdapter = _ThrowingAdapter(DioExceptionType.connectionError);
    final down = ShoppingImageFetcher(dio: failing, tempRoot: () async => root);
    expect(
      failure(await down.fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.network,
    );
    final slow = ShoppingImageFetcher(
      dio: Dio()
        ..httpClientAdapter = _ThrowingAdapter(DioExceptionType.receiveTimeout),
      tempRoot: () async => root,
    );
    expect(
      failure(await slow.fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.timeout,
    );
    expect(leftFiles(), isEmpty);
  });

  group('photo joined by hand', () {
    test('copied under <localId> in the selection folder', () async {
      final picked = File('${root.path}/picked.jpg')..writeAsBytesSync(_jpeg);
      final result = await fetcher().adoptPhoto(picked.path, localId: 'm1');
      expect(result, isA<ShoppingImageFetched>());
      final path = (result as ShoppingImageFetched).path;
      expect(path, '${selectionDir().path}/m1.jpg');
      expect(File(path).readAsBytesSync(), _jpeg);
    });

    test(
      'not an image, missing or too large : refused, nothing copied',
      () async {
        final text = File('${root.path}/note.jpg')
          ..writeAsStringSync('bonjour');
        expect(
          failure(await fetcher().adoptPhoto(text.path, localId: 'm1')),
          ShoppingImageFailure.notImage,
        );
        expect(
          failure(
            await fetcher().adoptPhoto(
              '${root.path}/absent.jpg',
              localId: 'm1',
            ),
          ),
          isNotNull,
        );
        final big = File('${root.path}/big.jpg')
          ..writeAsBytesSync(
            _padded([0xFF, 0xD8, 0xFF, 0xE0], kShoppingItemImageMaxBytes + 1),
          );
        expect(
          failure(await fetcher().adoptPhoto(big.path, localId: 'm1')),
          ShoppingImageFailure.tooLarge,
        );
        expect(leftFiles(), isEmpty);
      },
    );
  });

  group('cleanup', () {
    test('discard deletes a file and never throws', () async {
      final file = File('${root.path}/x.jpg')..writeAsBytesSync(_jpeg);
      await fetcher().discard(file.path);
      expect(file.existsSync(), isFalse);
      await expectLater(fetcher().discard(file.path), completes);
    });

    test(
      'deleteShoppingSelectionFiles removes the folder, never throws',
      () async {
        selectionDir().createSync(recursive: true);
        File('${selectionDir().path}/a.jpg').writeAsBytesSync(_jpeg);

        await deleteShoppingSelectionFiles(tempRoot: () async => root);
        expect(selectionDir().existsSync(), isFalse);
        // Déjà vide, ou dossier temporaire illisible : rien ne remonte.
        await expectLater(
          deleteShoppingSelectionFiles(tempRoot: () async => root),
          completes,
        );
        await expectLater(
          deleteShoppingSelectionFiles(
            tempRoot: () async => throw const FileSystemException('refusé'),
          ),
          completes,
        );
      },
    );
  });
}

/// Adaptateur qui échoue toujours, sans réponse HTTP.
class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.type);

  final DioExceptionType type;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => Future.error(DioException(requestOptions: options, type: type));

  @override
  void close({bool force = false}) {}
}
