import 'dart:async';
import 'dart:io';

import 'package:dony/features/shopping/data/shopping_image_fetcher.dart';

/// Faux téléchargeur d'images de la sélection : enregistre chaque appel.
///
/// Sans [onFetch], un téléchargement ne se termine jamais (l'article reste
/// sans image, aucune mesure d'échec). [discard] supprime vraiment le
/// fichier s'il existe, comme le vrai.
class FakeShoppingImages implements ShoppingImageFetcher {
  final fetches = <({Uri url, String localId})>[];
  final adopted = <({String path, String localId})>[];
  final discarded = <String>[];

  /// Réponse d'un téléchargement ; nul : téléchargement sans fin.
  FutureOr<ShoppingImageFetch> Function(Uri url, String localId)? onFetch;

  /// Réponse d'une photo jointe à la main ; nul : rangée sous
  /// `/selection/<localId>.jpg`.
  ShoppingImageFetch Function(String path, String localId)? onAdopt;

  @override
  Future<ShoppingImageFetch> fetch(Uri url, {required String localId}) {
    fetches.add((url: url, localId: localId));
    final answer = onFetch;
    if (answer == null) return Completer<ShoppingImageFetch>().future;
    return Future.value(answer(url, localId));
  }

  @override
  Future<ShoppingImageFetch> adoptPhoto(
    String path, {
    required String localId,
  }) async {
    adopted.add((path: path, localId: localId));
    final answer = onAdopt;
    if (answer != null) return answer(path, localId);
    return ShoppingImageFetched('/selection/$localId.jpg', 'image/jpeg', 10);
  }

  @override
  Future<void> discard(String path) async {
    discarded.add(path);
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } catch (_) {
      // Chemin factice : rien à supprimer.
    }
  }
}
