import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Taille maximale d'une image d'article gardée sur le téléphone.
const kShoppingItemImageMaxBytes = 5 * 1024 * 1024;

/// Côté maximal d'une image d'article, en pixels.
const kShoppingItemImageMaxSide = 8000;

/// Pixels au plus d'une image d'article (largeur × hauteur), la borne du
/// back (`ImageProcessingService.MAX_PIXELS`). La borne de 5 Mo porte sur
/// le fichier compressé : un PNG uni de 20 000 × 20 000 tient en 2 Mo et
/// prendrait ~1,6 Go une fois décodé, `cacheWidth` ou non.
const kShoppingItemImageMaxPixels = 40000000;

/// Redirections suivies au plus pour une image d'article.
const kShoppingItemImageMaxRedirects = 3;

/// Dossier des images de la sélection, sous le dossier de l'app
/// ([shoppingSelectionDirectory]) ; vidé à la déconnexion
/// ([deleteShoppingSelectionFiles]).
const kShoppingSelectionFolderName = 'shopping_selection';

/// Types d'image acceptés, annoncés par le marchand ET reconnus aux octets.
const _acceptHeader = 'image/webp,image/jpeg,image/png';

/// Octets lus avant d'écrire quoi que ce soit : de quoi reconnaître JPEG,
/// PNG et WebP.
const _headLength = 12;

/// Raison d'une image refusée.
enum ShoppingImageFailure {
  /// Adresse de départ hors `https`, sans hôte ou avec des identifiants :
  /// aucune requête.
  notHttps,

  /// Une redirection mène hors `https` (ou porte des identifiants).
  redirectNotHttps,

  /// Plus de [kShoppingItemImageMaxRedirects] redirections.
  tooManyRedirects,

  /// Réponse autre que 2xx (ou redirection sans adresse).
  httpError,

  /// Type annoncé ou octets de tête autres que JPEG, PNG ou WebP, ou
  /// dimensions illisibles ou nulles dans l'en-tête.
  notImage,

  /// Plus de [kShoppingItemImageMaxBytes] octets.
  tooLarge,

  /// Dimensions lues dans l'en-tête au-delà de [kShoppingItemImageMaxSide]
  /// pixels de côté ou de [kShoppingItemImageMaxPixels] pixels.
  tooManyPixels,

  /// Délai total dépassé.
  timeout,

  /// Réseau, ou lecture et écriture du fichier impossibles.
  network,
}

/// Résultat d'un téléchargement (ou d'une photo jointe dans les précisions).
sealed class ShoppingImageFetch {
  const ShoppingImageFetch();
}

/// Image gardée dans le dossier de la sélection.
final class ShoppingImageFetched extends ShoppingImageFetch {
  const ShoppingImageFetched(this.path, this.mimeType, this.bytes);

  /// `<app>/shopping_selection/<localId>.<jpg|png|webp>`.
  final String path;

  /// Type reconnu aux octets : `image/jpeg`, `image/png` ou `image/webp`.
  final String mimeType;

  final int bytes;

  /// Jamais l'adresse du marchand : elle n'est pas gardée ici.
  @override
  String toString() => 'ShoppingImageFetched($mimeType, $bytes)';
}

/// Image refusée : l'article reste sans image.
final class ShoppingImageFetchFailed extends ShoppingImageFetch {
  const ShoppingImageFetchFailed(this.reason);

  final ShoppingImageFailure reason;

  @override
  String toString() => 'ShoppingImageFetchFailed(${reason.name})';
}

/// Télécharge l'image d'un article de la sélection chez le marchand, en
/// bornant tout (décision C3 de la spec du lot 2b) :
///
/// - un `Dio` à lui, sans aucun intercepteur ni en-tête de l'app : jamais le
///   jeton Yadony (`Authorization`) ni un cookie ; un `Dio` fourni (tests)
///   est vidé de ses intercepteurs et de ses en-têtes ;
/// - `https` exigé au départ et à chaque saut, sans identifiants dans
///   l'adresse (`user:pass@` ferait partir un `Authorization`) ;
///   redirections suivies à la main, [kShoppingItemImageMaxRedirects] au
///   plus ;
/// - type annoncé `image/jpeg`, `image/png` ou `image/webp`, ET octets de
///   tête reconnus (JPEG `FF D8 FF`, PNG `89 50 4E 47`, WebP `RIFF????WEBP`)
///   avant d'écrire quoi que ce soit ; l'extension suit les octets ;
/// - [kShoppingItemImageMaxBytes] au plus : lecture coupée et fichier
///   partiel supprimé au-delà ;
/// - dimensions lues dans l'en-tête, sans décoder l'image
///   ([shoppingImagePixelSize] : PNG `IHDR`, JPEG `SOF`, WebP `VP8`, `VP8L`,
///   `VP8X`) : [kShoppingItemImageMaxSide] pixels de côté et
///   [kShoppingItemImageMaxPixels] pixels au plus, sinon le fichier est
///   supprimé avant d'être rendu ;
/// - [timeout] au total, requêtes et écriture comprises.
///
/// L'image n'est écrite que dans `<app>/shopping_selection/<localId>.<ext>`
/// (d'abord un fichier partiel, renommé une fois complet), jamais ailleurs ;
/// l'adresse du marchand n'est ni gardée ni journalisée.
class ShoppingImageFetcher {
  ShoppingImageFetcher({
    Dio? dio,
    Future<Directory> Function()? root,
    Duration timeout = const Duration(seconds: 10),
  }) : _dio = dio ?? Dio(),
       _root = root ?? getApplicationSupportDirectory,
       _timeout = timeout {
    // Aucun intercepteur (jeton, journal, Sentry) ni en-tête de base : la
    // requête part nue chez le marchand.
    _dio.interceptors.clear();
    _dio.options
      ..headers = <String, dynamic>{}
      ..followRedirects = false
      ..responseType = ResponseType.stream
      ..connectTimeout = timeout
      ..receiveTimeout = timeout;
  }

  final Dio _dio;
  final Future<Directory> Function() _root;
  final Duration _timeout;

  /// Numéro du fichier partiel suivant : deux téléchargements du même
  /// article n'écrivent jamais le même fichier.
  static int _partSequence = 0;

  /// Télécharge [url] sous `<localId>.<ext>` dans le dossier de la
  /// sélection. Ne lève jamais : une erreur imprévue (`Headers.value` sur un
  /// en-tête en double, dossier illisible) donne
  /// [ShoppingImageFailure.network].
  Future<ShoppingImageFetch> fetch(Uri url, {required String localId}) async {
    if (!_isSafe(url)) {
      return const ShoppingImageFetchFailed(ShoppingImageFailure.notHttps);
    }
    final job = _Job();
    try {
      return await _download(url, _fileStem(localId), job).timeout(_timeout);
    } on TimeoutException {
      job.abandon();
      await job.discardPart();
      return const ShoppingImageFetchFailed(ShoppingImageFailure.timeout);
    } on Object {
      job.abandon();
      await job.discardPart();
      return const ShoppingImageFetchFailed(ShoppingImageFailure.network);
    }
  }

  /// Range la photo [sourcePath] (jointe dans la feuille de précisions)
  /// sous `<localId>.<ext>` dans le dossier de la sélection, mêmes bornes
  /// que [fetch] (5 Mo, JPEG, PNG ou WebP reconnu aux octets, dimensions
  /// lues dans l'en-tête). La photo d'origine n'est pas touchée. Ne lève
  /// jamais.
  Future<ShoppingImageFetch> adoptPhoto(
    String sourcePath, {
    required String localId,
  }) async {
    try {
      final source = File(sourcePath);
      final length = await source.length();
      if (length > kShoppingItemImageMaxBytes) {
        return const ShoppingImageFetchFailed(ShoppingImageFailure.tooLarge);
      }
      final head = await _readHead(source);
      final kind = _sniff(head);
      if (kind == null) {
        return const ShoppingImageFetchFailed(ShoppingImageFailure.notImage);
      }
      final pixels = _checkPixels(await source.readAsBytes());
      if (pixels != null) return ShoppingImageFetchFailed(pixels);
      final dir = await _selectionDir();
      final target = '${dir.path}/${_fileStem(localId)}.${kind.extension}';
      await source.copy(target);
      return ShoppingImageFetched(target, kind.mimeType, length);
    } catch (_) {
      return const ShoppingImageFetchFailed(ShoppingImageFailure.network);
    }
  }

  /// Supprime le fichier [path] s'il existe. Ne lève jamais.
  Future<void> discard(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Fichier déjà parti, ou dossier vidé entre-temps : rien à faire.
    }
  }

  Future<Directory> _selectionDir() async =>
      (await shoppingSelectionDirectory(root: _root)).create(recursive: true);

  Future<ShoppingImageFetch> _download(Uri url, String stem, _Job job) async {
    var current = url;
    late Response<ResponseBody> response;
    for (var hop = 0; ; hop++) {
      try {
        response = await _dio.getUri<ResponseBody>(
          current,
          cancelToken: job.cancel,
          options: Options(
            headers: {'Accept': _acceptHeader},
            followRedirects: false,
            responseType: ResponseType.stream,
            validateStatus: (_) => true,
          ),
        );
      } on DioException catch (e) {
        return ShoppingImageFetchFailed(_reasonOf(e));
      } catch (_) {
        return const ShoppingImageFetchFailed(ShoppingImageFailure.network);
      }
      if (job.abandoned) {
        unawaited(_drain(response));
        return const ShoppingImageFetchFailed(ShoppingImageFailure.timeout);
      }
      final status = response.statusCode ?? 0;
      if (!_isRedirect(status)) break;
      unawaited(_drain(response));
      if (hop >= kShoppingItemImageMaxRedirects) {
        return const ShoppingImageFetchFailed(
          ShoppingImageFailure.tooManyRedirects,
        );
      }
      final location = response.headers.value('location')?.trim() ?? '';
      if (location.isEmpty) {
        return const ShoppingImageFetchFailed(ShoppingImageFailure.httpError);
      }
      final next = Uri.tryParse(location);
      final resolved = next == null ? null : current.resolveUri(next);
      if (resolved == null || !_isSafe(resolved) || _hasAt(location)) {
        return const ShoppingImageFetchFailed(
          ShoppingImageFailure.redirectNotHttps,
        );
      }
      current = resolved;
    }

    final status = response.statusCode ?? 0;
    if (status < 200 || status > 299) {
      unawaited(_drain(response));
      return const ShoppingImageFetchFailed(ShoppingImageFailure.httpError);
    }
    final declared = _mimeOf(response.headers.value(Headers.contentTypeHeader));
    if (!_ImageKind.mimeTypes.contains(declared)) {
      unawaited(_drain(response));
      return const ShoppingImageFetchFailed(ShoppingImageFailure.notImage);
    }
    final announced = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    if (announced != null && announced > kShoppingItemImageMaxBytes) {
      unawaited(_drain(response));
      return const ShoppingImageFetchFailed(ShoppingImageFailure.tooLarge);
    }
    final body = response.data;
    if (body == null) {
      return const ShoppingImageFetchFailed(ShoppingImageFailure.notImage);
    }
    return _write(body.stream, stem, job);
  }

  /// Écrit le flux [stream] : octets de tête vérifiés avant toute écriture,
  /// borne de taille, fichier partiel renommé une fois complet, supprimé
  /// sinon.
  Future<ShoppingImageFetch> _write(
    Stream<Uint8List> stream,
    String stem,
    _Job job,
  ) async {
    final head = BytesBuilder(copy: false);
    _ImageKind? kind;
    IOSink? sink;
    var total = 0;
    var done = false;
    try {
      await for (final chunk in stream) {
        if (job.abandoned) {
          return const ShoppingImageFetchFailed(ShoppingImageFailure.timeout);
        }
        total += chunk.length;
        if (total > kShoppingItemImageMaxBytes) {
          return const ShoppingImageFetchFailed(ShoppingImageFailure.tooLarge);
        }
        if (sink != null) {
          sink.add(chunk);
          continue;
        }
        head.add(chunk);
        if (head.length < _headLength) continue;
        final bytes = head.takeBytes();
        kind = _sniff(bytes);
        if (kind == null) {
          return const ShoppingImageFetchFailed(ShoppingImageFailure.notImage);
        }
        final dir = await _selectionDir();
        final part = File('${dir.path}/$stem.${_partSequence++}.part');
        job.part = part;
        sink = part.openWrite()..add(bytes);
      }
      final open = sink;
      final part = job.part;
      if (open == null || part == null || kind == null) {
        // Moins de 12 octets : pas une image.
        return const ShoppingImageFetchFailed(ShoppingImageFailure.notImage);
      }
      await open.flush();
      await open.close();
      sink = null;
      if (job.abandoned) {
        return const ShoppingImageFetchFailed(ShoppingImageFailure.timeout);
      }
      // Dimensions lues dans l'en-tête avant de rendre le fichier : refusé,
      // le fichier partiel est supprimé (`finally`).
      final pixels = _checkPixels(await part.readAsBytes());
      if (pixels != null) return ShoppingImageFetchFailed(pixels);
      if (job.abandoned) {
        return const ShoppingImageFetchFailed(ShoppingImageFailure.timeout);
      }
      final target = '${part.parent.path}/$stem.${kind.extension}';
      await part.rename(target);
      job.part = null;
      done = true;
      return ShoppingImageFetched(target, kind.mimeType, total);
    } on DioException catch (e) {
      return ShoppingImageFetchFailed(_reasonOf(e));
    } catch (_) {
      return const ShoppingImageFetchFailed(ShoppingImageFailure.network);
    } finally {
      if (!done) {
        try {
          await sink?.close();
        } catch (_) {
          // Flux déjà fermé : le fichier partiel est supprimé ci-dessous.
        }
        await job.discardPart();
      }
    }
  }

  static Future<void> _drain(Response<ResponseBody>? response) async {
    try {
      await response?.data?.stream.listen(null).cancel();
    } catch (_) {
      // Connexion déjà fermée.
    }
  }

  static ShoppingImageFailure _reasonOf(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.cancel => ShoppingImageFailure.timeout,
    DioExceptionType.badResponse => ShoppingImageFailure.httpError,
    _ => ShoppingImageFailure.network,
  };

  static bool _isRedirect(int status) =>
      status == 301 ||
      status == 302 ||
      status == 303 ||
      status == 307 ||
      status == 308;

  /// `https`, un hôte, aucun identifiant.
  static bool _isSafe(Uri url) =>
      url.scheme == 'https' &&
      url.host.isNotEmpty &&
      url.userInfo.isEmpty &&
      !_hasAt(url.toString());

  /// Un `@` dans l'autorité : `Uri` oublie un identifiant vide
  /// (`https://@cdn.example`).
  static bool _hasAt(String url) {
    final start = url.indexOf('//');
    if (start < 0) return false;
    final rest = url.substring(start + 2);
    final end = rest.indexOf(RegExp('[/?#]'));
    return (end < 0 ? rest : rest.substring(0, end)).contains('@');
  }

  static String? _mimeOf(String? contentType) {
    if (contentType == null) return null;
    return contentType.split(';').first.trim().toLowerCase();
  }

  static Future<Uint8List> _readHead(File file) async {
    final raf = await file.open();
    try {
      return await raf.read(_headLength);
    } finally {
      await raf.close();
    }
  }

  static _ImageKind? _sniff(List<int> b) {
    if (b.length < _headLength) return null;
    if (b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return _ImageKind.jpeg;
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
      return _ImageKind.png;
    }
    if (String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
      return _ImageKind.webp;
    }
    return null;
  }

  /// Raison du refus d'une image d'octets [bytes] par ses dimensions, nulle
  /// si elle passe : en-tête illisible ou dimension nulle
  /// ([ShoppingImageFailure.notImage]), plus de [kShoppingItemImageMaxSide]
  /// pixels de côté ou de [kShoppingItemImageMaxPixels] pixels
  /// ([ShoppingImageFailure.tooManyPixels]).
  static ShoppingImageFailure? _checkPixels(Uint8List bytes) {
    final size = shoppingImagePixelSize(bytes);
    if (size == null || size.width <= 0 || size.height <= 0) {
      return ShoppingImageFailure.notImage;
    }
    if (size.width > kShoppingItemImageMaxSide ||
        size.height > kShoppingItemImageMaxSide ||
        size.width * size.height > kShoppingItemImageMaxPixels) {
      return ShoppingImageFailure.tooManyPixels;
    }
    return null;
  }

  /// Nom de fichier sûr tiré de l'identifiant local (généré par l'app).
  static String _fileStem(String localId) {
    final stem = localId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');
    return stem.isEmpty ? '_' : stem;
  }
}

/// Largeur et hauteur d'une image JPEG, PNG ou WebP lues dans son en-tête,
/// sans la décoder ; nulles si l'en-tête est illisible ou tronqué, ou si le
/// format n'est pas l'un des trois.
///
/// - PNG : bloc `IHDR`, premier bloc après la signature (octets 16 à 24) ;
/// - JPEG : premier segment `SOF0` à `SOF15` (hors `DHT` C4, `JPG` C8 et
///   `DAC` CC), segments parcourus par leur longueur depuis `SOI`, octets de
///   remplissage `FF` et marqueurs sans longueur (`RST`, `TEM`) sautés ;
///   `SOS` ou `EOI` avant lui, octet parasite entre deux segments, ou
///   marqueur que libjpeg ne lit pas comme un segment (`FF 00`, `FF 02`,
///   `FF F0`…) : illisible ;
/// - WebP : premier bloc après `RIFF????WEBP` : `VP8 ` (trame clé, code de
///   départ `9D 01 2A`, 14 bits par côté), `VP8L` (signature `2F`, 14 bits
///   par côté moins un) ou `VP8X` (toile, 24 bits par côté moins un).
@visibleForTesting
({int width, int height})? shoppingImagePixelSize(List<int> bytes) {
  final b = bytes;
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
    return _jpegPixelSize(b);
  }
  if (b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47) {
    // Signature (8), longueur du bloc (4), « IHDR » (4), largeur, hauteur.
    if (b.length < 24 || String.fromCharCodes(b.sublist(12, 16)) != 'IHDR') {
      return null;
    }
    return (width: _uint32be(b, 16), height: _uint32be(b, 20));
  }
  if (b.length >= 16 &&
      String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
    return _webpPixelSize(b);
  }
  return null;
}

({int width, int height})? _jpegPixelSize(List<int> b) {
  var i = 2;
  while (i < b.length) {
    if (b[i] != 0xFF) return null;
    // Octets de remplissage avant le marqueur.
    while (i < b.length && b[i] == 0xFF) {
      i++;
    }
    if (i >= b.length) return null;
    final marker = b[i++];
    // Marqueurs sans longueur : SOI, TEM, RST0 à RST7.
    if (marker == 0xD8 ||
        marker == 0x01 ||
        (marker >= 0xD0 && marker <= 0xD7)) {
      continue;
    }
    // Fin de l'image ou début des données avant toute trame : illisible.
    if (marker == 0xD9 || marker == 0xDA) return null;
    // Seuls les segments à longueur que libjpeg lit : SOF, DHT, JPG et DAC
    // (C0 à CF), DQT, DNL, DRI, DHP et EXP (DB à DF), APPn (E0 à EF), COM
    // (FE). Tout autre octet après FF, `00` compris, libjpeg le jette sans
    // lire de longueur : le suivre ici ferait lire une autre trame que la
    // sienne (une trame de 40 000 px cachée derrière une de 800).
    final knownSegment =
        (marker >= 0xC0 && marker <= 0xCF) ||
        (marker >= 0xDB && marker <= 0xDF) ||
        (marker >= 0xE0 && marker <= 0xEF) ||
        marker == 0xFE;
    if (!knownSegment) return null;
    if (i + 2 > b.length) return null;
    final length = (b[i] << 8) | b[i + 1];
    if (length < 2) return null;
    final isFrame =
        marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC;
    if (isFrame) {
      // Longueur (2), précision (1), hauteur (2), largeur (2).
      if (length < 8 || i + 7 > b.length) return null;
      return (
        width: (b[i + 5] << 8) | b[i + 6],
        height: (b[i + 3] << 8) | b[i + 4],
      );
    }
    i += length;
  }
  return null;
}

({int width, int height})? _webpPixelSize(List<int> b) {
  switch (String.fromCharCodes(b.sublist(12, 16))) {
    case 'VP8 ':
      // Étiquette de trame (3), code de départ 9D 01 2A, puis 14 bits par
      // côté (les 2 bits hauts portent l'échelle). Trame clé seulement.
      if (b.length < 30 || (b[20] & 0x01) != 0) return null;
      if (b[23] != 0x9D || b[24] != 0x01 || b[25] != 0x2A) return null;
      return (
        width: (b[26] | (b[27] << 8)) & 0x3FFF,
        height: (b[28] | (b[29] << 8)) & 0x3FFF,
      );
    case 'VP8L':
      // Signature 2F, puis largeur - 1 et hauteur - 1 sur 14 bits chacune.
      if (b.length < 25 || b[20] != 0x2F) return null;
      final bits = b[21] | (b[22] << 8) | (b[23] << 16) | (b[24] << 24);
      return (width: (bits & 0x3FFF) + 1, height: ((bits >> 14) & 0x3FFF) + 1);
    case 'VP8X':
      // Drapeaux (1), réservé (3), puis largeur - 1 et hauteur - 1 de la
      // toile sur 24 bits chacune.
      if (b.length < 30) return null;
      return (
        width: 1 + (b[24] | (b[25] << 8) | (b[26] << 16)),
        height: 1 + (b[27] | (b[28] << 8) | (b[29] << 16)),
      );
  }
  return null;
}

int _uint32be(List<int> b, int at) =>
    (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3];

/// Dossier des images de la sélection, sous le dossier de l'app (jamais
/// vidé par le système, contrairement au dossier temporaire : la liste est
/// gardée 7 jours). Pas créé ici.
Future<Directory> shoppingSelectionDirectory({
  Future<Directory> Function()? root,
}) async {
  final base = await (root ?? getApplicationSupportDirectory)();
  return Directory('${base.path}/$kShoppingSelectionFolderName');
}

/// Vide le dossier des images de la sélection (déconnexion, changement de
/// compte : `resetShoppingSessionMemory`), et celui des versions d'avant,
/// sous le dossier temporaire. Ne lève jamais.
Future<void> deleteShoppingSelectionFiles({
  Future<Directory> Function()? root,
}) async {
  await _deleteFolder(root);
  if (root == null) await _deleteFolder(getTemporaryDirectory);
}

/// Lancement de l'app : supprime les images qu'aucun article gardé n'utilise
/// ([keptFileNames] : noms de fichiers), et le dossier temporaire des
/// versions d'avant. Ne lève jamais.
Future<void> deleteUnusedShoppingImages(
  Set<String> keptFileNames, {
  Future<Directory> Function()? root,
}) async {
  if (root == null) await _deleteFolder(getTemporaryDirectory);
  if (keptFileNames.isEmpty) return _deleteFolder(root);
  try {
    final dir = await shoppingSelectionDirectory(root: root);
    if (!await dir.exists()) return;
    await for (final entry in dir.list()) {
      if (keptFileNames.contains(entry.uri.pathSegments.last)) continue;
      await entry.delete(recursive: true);
    }
  } catch (_) {
    // Dossier illisible : une image de trop reste jusqu'au prochain passage.
  }
}

Future<void> _deleteFolder(Future<Directory> Function()? root) async {
  try {
    final dir = await shoppingSelectionDirectory(root: root);
    if (await dir.exists()) await dir.delete(recursive: true);
  } catch (_) {
    // Dossier illisible : la session se ferme quand même.
  }
}

enum _ImageKind {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp');

  const _ImageKind(this.mimeType, this.extension);

  final String mimeType;
  final String extension;

  static final mimeTypes = {for (final k in values) k.mimeType};
}

/// Un téléchargement : son annulation et son fichier partiel.
class _Job {
  final cancel = CancelToken();
  File? part;
  bool abandoned = false;

  void abandon() {
    abandoned = true;
    cancel.cancel();
  }

  /// Supprime le fichier partiel, s'il y en a un. Ne lève jamais.
  Future<void> discardPart() async {
    final file = part;
    part = null;
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Déjà supprimé.
    }
  }
}
