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

List<int> _u32be(int v) => [
  v >> 24 & 0xFF,
  v >> 16 & 0xFF,
  v >> 8 & 0xFF,
  v & 0xFF,
];

List<int> _u24le(int v) => [v & 0xFF, v >> 8 & 0xFF, v >> 16 & 0xFF];

/// JPEG minuscule construit à la main : SOI, APP0 (JFIF), SOF0 aux
/// dimensions données, EOI. Jamais décodé : seul l'en-tête compte.
List<int> _jpegOf(int width, int height, {int sof = 0xC0}) => [
  0xFF, 0xD8, //
  0xFF, 0xE0, 0x00, 0x10, ...'JFIF'.codeUnits, 0, 1, 1, 0, 0, 1, 0, 1, 0, 0,
  0xFF, sof, 0x00, 0x11, 0x08, height >> 8, height & 0xFF, //
  width >> 8, width & 0xFF, 3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
  0xFF, 0xD9,
];

/// PNG minuscule : signature puis bloc `IHDR` aux dimensions données (CRC
/// nul, jamais vérifié : l'image n'est pas décodée).
List<int> _pngOf(int width, int height) => [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  ..._u32be(13), ...'IHDR'.codeUnits, ..._u32be(width), ..._u32be(height),
  8, 6, 0, 0, 0, 0, 0, 0, 0,
];

List<int> _riff(String chunk, List<int> data) => [
  ...'RIFF'.codeUnits, ..._u24le(12 + data.length), 0, //
  ...'WEBP'.codeUnits, ...chunk.codeUnits, ..._u24le(data.length), 0,
  ...data,
];

/// WebP avec pertes (`VP8 `, trame clé, 14 bits par côté).
List<int> _webpLossyOf(int width, int height) => _riff('VP8 ', [
  0x00, 0x00, 0x00, 0x9D, 0x01, 0x2A, //
  width & 0xFF, width >> 8 & 0x3F, height & 0xFF, height >> 8 & 0x3F,
]);

/// WebP sans perte (`VP8L`, largeur - 1 et hauteur - 1 sur 14 bits).
List<int> _webpLosslessOf(int width, int height) {
  final bits = (width - 1) | (height - 1) << 14;
  return _riff('VP8L', [
    0x2F,
    bits & 0xFF,
    bits >> 8 & 0xFF,
    bits >> 16 & 0xFF,
    bits >> 24 & 0xFF,
  ]);
}

/// WebP étendu (`VP8X`, toile de largeur - 1 et hauteur - 1 sur 24 bits).
List<int> _webpExtendedOf(int width, int height) =>
    _riff('VP8X', [0, 0, 0, 0, ..._u24le(width - 1), ..._u24le(height - 1)]);

final _jpeg = _jpegOf(800, 600);
final _png = _pngOf(800, 600);
final _webp = _webpLossyOf(800, 600);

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
      ShoppingImageFetcher(dio: dio, root: () async => root);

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
        root: () async => root,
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
      root: () async => root,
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
    final down = ShoppingImageFetcher(dio: failing, root: () async => root);
    expect(
      failure(await down.fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.network,
    );
    final slow = ShoppingImageFetcher(
      dio: Dio()
        ..httpClientAdapter = _ThrowingAdapter(DioExceptionType.receiveTimeout),
      root: () async => root,
    );
    expect(
      failure(await slow.fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.timeout,
    );
    expect(leftFiles(), isEmpty);
  });

  test('duplicate header (Headers.value throws) : network, never throws, '
      'no file', () async {
    adapter.replies[_image] = _Reply(
      200,
      headers: {
        'content-type': ['image/jpeg', 'image/png'],
      },
      body: [Uint8List.fromList(_jpeg)],
    );
    expect(
      failure(await fetcher().fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.network,
    );
    adapter.replies[_image] = _Reply(
      302,
      headers: {
        'location': [
          'https://cdn1.zara.net/r.jpg',
          'https://cdn2.zara.net/r.jpg',
        ],
      },
    );
    expect(
      failure(await fetcher().fetch(Uri.parse(_image), localId: 'a')),
      ShoppingImageFailure.network,
    );
    expect(leftFiles(), isEmpty);
  });

  group('dimensions read in the header', () {
    Future<ShoppingImageFetch> serve(String type, List<int> bytes) {
      adapter.replies[_image] = _Reply.image(type, bytes);
      return fetcher().fetch(Uri.parse(_image), localId: 'a');
    }

    test('PNG with an IHDR of 20000 x 20000 (a tiny file) : refused, the '
        'folder stays empty', () async {
      final bomb = _pngOf(20000, 20000);
      expect(bomb.length, lessThan(64));
      final result = await serve('image/png', bomb);
      expect(failure(result), ShoppingImageFailure.tooManyPixels);
      expect(leftFiles(), isEmpty);
    });

    test('JPEG with a SOF of 9000 x 100 : refused (side over 8000)', () async {
      final result = await serve('image/jpeg', _jpegOf(9000, 100));
      expect(failure(result), ShoppingImageFailure.tooManyPixels);
      expect(leftFiles(), isEmpty);
    });

    test('WebP VP8X of 10000 x 10000 : refused', () async {
      final result = await serve('image/webp', _webpExtendedOf(10000, 10000));
      expect(failure(result), ShoppingImageFailure.tooManyPixels);
      expect(leftFiles(), isEmpty);
    });

    test('7000 x 7000 : each side fits, 49 megapixels do not', () async {
      final result = await serve('image/png', _pngOf(7000, 7000));
      expect(failure(result), ShoppingImageFailure.tooManyPixels);
      expect(leftFiles(), isEmpty);
    });

    test('800 x 600 in every format : accepted', () async {
      for (final (type, bytes) in [
        ('image/jpeg', _jpegOf(800, 600)),
        ('image/png', _pngOf(800, 600)),
        ('image/webp', _webpLossyOf(800, 600)),
        ('image/webp', _webpLosslessOf(800, 600)),
        ('image/webp', _webpExtendedOf(800, 600)),
      ]) {
        final result = await serve(type, bytes);
        expect(result, isA<ShoppingImageFetched>(), reason: '$type $bytes');
        expect((result as ShoppingImageFetched).bytes, bytes.length);
      }
    });

    test('8000 x 5000 (exactly 40 megapixels) : accepted', () async {
      final result = await serve('image/jpeg', _jpegOf(8000, 5000));
      expect(result, isA<ShoppingImageFetched>());
    });

    test('truncated or unreadable header : refused, no file', () async {
      final png = _pngOf(800, 600);
      final jpeg = _jpegOf(800, 600);
      for (final (type, bytes) in [
        // Signature et longueur du bloc, sans les dimensions.
        ('image/png', png.sublist(0, 18)),
        // Premier bloc autre que IHDR.
        ('image/png', [...png.sublist(0, 12), ...'IDAT'.codeUnits, ...png]),
        // SOI et APP0, puis la fin du fichier avant toute trame.
        ('image/jpeg', jpeg.sublist(0, 20)),
        // SOF coupé au milieu des dimensions.
        ('image/jpeg', jpeg.sublist(0, 26)),
        // Début des données (SOS) avant toute trame.
        ('image/jpeg', [0xFF, 0xD8, 0xFF, 0xDA, 0x00, 0x08, ...jpeg]),
        // VP8 sans code de départ.
        ('image/webp', _webpLossyOf(800, 600)..[23] = 0),
        // Bloc inconnu.
        ('image/webp', _riff('ALPH', List.filled(20, 1))),
      ]) {
        expect(
          failure(await serve(type, bytes)),
          ShoppingImageFailure.notImage,
          reason: '$type $bytes',
        );
      }
      // Dimension nulle.
      expect(
        failure(await serve('image/png', _pngOf(0, 600))),
        ShoppingImageFailure.notImage,
      );
      expect(leftFiles(), isEmpty);
    });

    test('shoppingImagePixelSize skips fill bytes, RST markers, DHT and a '
        'large APP1 before the frame', () {
      final exif = List.filled(70000, 0x45);
      final jpeg = [
        0xFF, 0xD8, //
        0xFF, 0xE1, 0xFF, 0xFF, ...exif.sublist(0, 0xFFFF - 2),
        0xFF, 0xFF, 0xFF, 0xD0, // remplissage puis RST0
        0xFF, 0xC4, 0x00, 0x04, 0x00, 0x00, // DHT : pas une trame
        0xFF, 0xC2, 0x00, 0x11, 0x08, 0x02, 0x58, 0x03, 0x20, //
        3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1, //
      ];
      expect(shoppingImagePixelSize(jpeg), (width: 800, height: 600));
      expect(shoppingImagePixelSize(_jpegOf(800, 600, sof: 0xCC)), isNull);
      expect(shoppingImagePixelSize(_pngOf(20000, 20000)), (
        width: 20000,
        height: 20000,
      ));
      expect(shoppingImagePixelSize(_webpLosslessOf(16384, 1)), (
        width: 16384,
        height: 1,
      ));
      expect(shoppingImagePixelSize(_webpExtendedOf(10000, 10000)), (
        width: 10000,
        height: 10000,
      ));
      expect(shoppingImagePixelSize('GIF89a......'.codeUnits), isNull);
    });

    /// Table de quantification (DQT) d'une image plausible.
    final dqt = [0xFF, 0xDB, 0x00, 0x43, 0x00, ...List.filled(64, 0x01)];

    test('forged JPEG : FF 00 is a stuffed byte for libjpeg, never a '
        'segment, so the parser cannot read another frame : refused', () async {
      final forged = [
        // 0-5 : SOI, puis FF 00 (bourrage jeté par libjpeg) et 00 1A, que
        // l'ancien parseur lisait comme une longueur de 26 (saut à 30).
        0xFF, 0xD8, 0xFF, 0x00, 0x00, 0x1A,
        // 6-18 : SOF0 de 40000 x 40000, la trame que libjpeg décoderait.
        0xFF, 0xC0, 0x00, 0x0B, 0x08, 0x9C, 0x40, 0x9C, 0x40, //
        0x01, 0x01, 0x11, 0x00,
        // 19-42 : COM de 22 octets qui couvre l'octet 30.
        0xFF, 0xFE, 0x00, 0x16, ...List.filled(7, 0x20),
        // 30-42 : SOF0 de 800 x 600 caché dans le commentaire.
        0xFF, 0xC0, 0x00, 0x0B, 0x08, 0x02, 0x58, 0x03, 0x20, //
        0x01, 0x01, 0x11, 0x00,
        // Suite plausible : table de quantification, fin de l'image.
        ...dqt,
        0xFF, 0xD9,
      ];
      expect(forged.sublist(30, 32), [0xFF, 0xC0]);
      expect(shoppingImagePixelSize(forged), isNull);
      adapter.replies[_image] = _Reply.image('image/jpeg', forged);
      final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
      expect(failure(result), ShoppingImageFailure.notImage);
      expect(leftFiles(), isEmpty);
    });

    test('markers libjpeg does not know (00, 02, F0, FD) : unreadable', () {
      for (final marker in [0x00, 0x02, 0xBF, 0xF0, 0xFD]) {
        final jpeg = [
          0xFF, 0xD8, 0xFF, marker, 0x00, 0x04, 0x00, 0x00, //
          ..._jpegOf(800, 600).sublist(2),
        ];
        expect(shoppingImagePixelSize(jpeg), isNull, reason: '$marker');
      }
    });

    test('JPEG 800 x 600 with APP0, COM, DQT, DRI, APP1 and SOF0 : '
        'accepted', () async {
      final jpeg = [
        0xFF, 0xD8, //
        0xFF, 0xE0, 0x00, 0x10, ...'JFIF'.codeUnits, 0, 1, 1, 0, 0, 1, 0, 1, //
        0, 0,
        0xFF, 0xFE, 0x00, 0x08, ...'Yadony'.codeUnits,
        ...dqt,
        0xFF, 0xDD, 0x00, 0x04, 0x00, 0x10, // DRI
        0xFF, 0xE1, 0x00, 0x06, ...'Exif'.codeUnits,
        0xFF, 0xC0, 0x00, 0x11, 0x08, 0x02, 0x58, 0x03, 0x20, //
        3, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1, //
        0xFF, 0xD9,
      ];
      expect(shoppingImagePixelSize(jpeg), (width: 800, height: 600));
      adapter.replies[_image] = _Reply.image('image/jpeg', jpeg);
      final result = await fetcher().fetch(Uri.parse(_image), localId: 'a');
      expect(result, isA<ShoppingImageFetched>());
    });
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

    test(
      '20000 x 20000 photo : refused by its header, nothing copied',
      () async {
        final bomb = File('${root.path}/bomb.png')
          ..writeAsBytesSync(_pngOf(20000, 20000));
        expect(
          failure(await fetcher().adoptPhoto(bomb.path, localId: 'm1')),
          ShoppingImageFailure.tooManyPixels,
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

        await deleteShoppingSelectionFiles(root: () async => root);
        expect(selectionDir().existsSync(), isFalse);
        // Déjà vide, ou dossier temporaire illisible : rien ne remonte.
        await expectLater(
          deleteShoppingSelectionFiles(root: () async => root),
          completes,
        );
        await expectLater(
          deleteShoppingSelectionFiles(
            root: () async => throw const FileSystemException('refusé'),
          ),
          completes,
        );
      },
    );

    test(
      'deleteUnusedShoppingImages : seules les photos citées restent',
      () async {
        selectionDir().createSync(recursive: true);
        for (final name in ['a.jpg', 'b.png', 'c.0.part']) {
          File('${selectionDir().path}/$name').writeAsBytesSync(_jpeg);
        }

        await deleteUnusedShoppingImages({'a.jpg'}, root: () async => root);

        expect(selectionDir().listSync().map((f) => f.path.split('/').last), [
          'a.jpg',
        ]);

        // Plus aucun article : le dossier part avec.
        await deleteUnusedShoppingImages(const {}, root: () async => root);
        expect(selectionDir().existsSync(), isFalse);
        await expectLater(
          deleteUnusedShoppingImages(const {
            'a.jpg',
          }, root: () async => throw const FileSystemException('refusé')),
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
