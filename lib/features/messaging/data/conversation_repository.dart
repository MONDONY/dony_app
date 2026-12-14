import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/messaging/data/models/conversation_model.dart';

class ConversationRepository {
  final ApiClient _api;
  ConversationRepository(this._api);

  /// Taille de la page demandée : la liste n'est pas paginée côté écran, elle
  /// doit tenir en un appel pour un utilisateur ordinaire.
  static const pageSize = 100;

  /// Conversations actives, la plus récente en tête.
  ///
  /// Le tri est refait ici : un serveur antérieur rend les fils dans l'ordre
  /// physique de sa table, et seulement 20 par défaut. [ConversationPage.isComplete]
  /// dit si le serveur a tout rendu (`last`), condition pour que l'app puisse
  /// traiter un fil absent comme supprimé.
  Future<ConversationPage> getConversationPage() async {
    final response = await _api.dio.get(
      '/conversations',
      queryParameters: {'size': pageSize},
    );
    final data = response.data;
    final page = data is Map<String, dynamic>
        ? data
        : const <String, dynamic>{};
    final content = page['content'] as List<dynamic>? ?? const <dynamic>[];
    final items = content
        .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return ConversationPage(
      sortByLastMessage(items),
      isComplete: page['last'] == true,
    );
  }

  /// Dernier message en tête, fils sans date en fin, ordre d'origine conservé
  /// à égalité.
  static List<ConversationModel> sortByLastMessage(
    List<ConversationModel> conversations,
  ) {
    final indexed = conversations.indexed.toList()
      ..sort((a, b) {
        final at = a.$2.lastMessageAt;
        final bt = b.$2.lastMessageAt;
        if (at == null && bt == null) return a.$1.compareTo(b.$1);
        if (at == null) return 1;
        if (bt == null) return -1;
        final byDate = bt.compareTo(at);
        return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
      });
    return [for (final (_, c) in indexed) c];
  }

  Future<ConversationModel> getConversation(String id) async {
    final response = await _api.dio.get('/conversations/$id');
    return ConversationModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ConversationModel> getByBidId(String bidId) async {
    final response = await _api.dio.get('/conversations/bid/$bidId');
    return ConversationModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Conversation voyageur ↔ destinataire du bid (lot 3C), créée au premier
  /// appel. Réservée au voyageur de l'annonce et au destinataire au lien
  /// `CONFIRMED` : 403 `recipient-conversation-forbidden` sinon, 404 si le bid
  /// n'existe pas (ou sur un back antérieur, sans la route).
  Future<ConversationModel> getRecipientConversation(String bidId) async {
    final response = await _api.dio.get('/conversations/bid/$bidId/recipient');
    return ConversationModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Passe à `true` quand le back ne connaît pas `POST /conversations/inquiry`
  /// (back pas encore déployé) : la tuile « Poser une question » se masque,
  /// sans message, pour le reste de la session, et plus aucun appel ne part.
  bool get inquiryUnsupported => _inquiryUnsupported;
  bool _inquiryUnsupported = false;

  /// Ouvre (ou rouvre) la conversation de question de l'utilisateur courant
  /// sur l'annonce [announcementId], avant toute réservation
  /// (`POST /conversations/inquiry`, idempotent côté back).
  ///
  /// Erreurs : 403 `kyc-required` → [InquiryKycRequiredException] ; 404
  /// [kAnnouncementNotFound] (annonce absente, bloquée ou brouillon) et 422
  /// [kInquiryAnnouncementClosed] → [InquiryUnavailableException] ; 405 (un
  /// back antérieur fait tomber la requête sur `/{id}`, qui n'accepte que GET
  /// et DELETE) ou 404 sans ce code (route inconnue) →
  /// [InquiryUnsupportedException], mémorisé dans [inquiryUnsupported]. Les
  /// autres (403 `messaging-muted`, `inquiry-own-announcement`, réseau, 5xx)
  /// gardent leur [DioException], déjà convertie en `AppException` par
  /// `ApiClient`.
  Future<ConversationModel> openInquiry(String announcementId) async {
    if (_inquiryUnsupported) throw const InquiryUnsupportedException();
    try {
      final response = await _api.dio.post(
        '/conversations/inquiry',
        data: {'announcementId': announcementId},
      );
      return ConversationModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final code = _problemCode(e);
      if (status == 403 && code == 'kyc-required') {
        throw const InquiryKycRequiredException();
      }
      if (status == 404 && code == kAnnouncementNotFound) {
        throw const InquiryUnavailableException(kAnnouncementNotFound);
      }
      // Une route inconnue ne porte pas de code ; un 404 avec code (fil
      // masqué par un blocage, interlocuteur supprimé…) vient du nouveau back.
      if (status == 405 || (status == 404 && code == null)) {
        _inquiryUnsupported = true;
        throw const InquiryUnsupportedException();
      }
      if (status == 422 && code == kInquiryAnnouncementClosed) {
        throw const InquiryUnavailableException(kInquiryAnnouncementClosed);
      }
      rethrow;
    }
  }

  /// Le back ne connaît pas encore la question à un GP Pro sans trajet
  /// (`{travelerId}`) : la vitrine retombe sur la feuille « pas de départ
  /// ouvert », sans plus d'appel. Distinct de [inquiryUnsupported] : un back
  /// qui ne connaît que la question sur un trajet garde celle-ci.
  bool get travelerInquiryUnsupported => _travelerInquiryUnsupported;
  bool _travelerInquiryUnsupported = false;

  /// Ouvre (ou rouvre) la question de l'utilisateur courant à un GP Pro
  /// [travelerId], hors de tout trajet (`POST /conversations/inquiry`
  /// `{travelerId}`, idempotent côté back). La conversation rendue n'a pas
  /// d'`announcementId`.
  ///
  /// Erreurs : 403 `kyc-required` → [InquiryKycRequiredException] ; 422
  /// [kInquiryTravelerNotGpPro] et 404 [kUserNotFound] →
  /// [InquiryUnavailableException] ; 400 sans [kInquiryTargetInvalid] ou 422
  /// d'un autre code (un ancien back exige `announcementId`), 405, ou 404
  /// sans code →
  /// [InquiryUnsupportedException], mémorisé dans
  /// [travelerInquiryUnsupported]. Les autres gardent leur [DioException].
  Future<ConversationModel> openTravelerInquiry(String travelerId) async {
    if (_travelerInquiryUnsupported || _inquiryUnsupported) {
      throw const InquiryUnsupportedException();
    }
    try {
      final response = await _api.dio.post(
        '/conversations/inquiry',
        data: {'travelerId': travelerId},
      );
      return ConversationModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final code = _problemCode(e);
      if (status == 403 && code == 'kyc-required') {
        throw const InquiryKycRequiredException();
      }
      if ((status == 422 && code == kInquiryTravelerNotGpPro) ||
          (status == 404 && code == kUserNotFound)) {
        throw InquiryUnavailableException(code!);
      }
      if ((status == 400 && code != kInquiryTargetInvalid) ||
          status == 422 ||
          status == 405 ||
          (status == 404 && code == null)) {
        _travelerInquiryUnsupported = true;
        throw const InquiryUnsupportedException();
      }
      rethrow;
    }
  }

  /// Code métier du problem+json : lu sur l'exception déjà convertie par
  /// `ApiClient`, à défaut dans le corps de la réponse.
  static String? _problemCode(DioException e) {
    final inner = e.error;
    if (inner is AppException && inner.code != null) return inner.code;
    final data = e.response?.data;
    return data is Map ? data['code'] as String? : null;
  }

  Future<void> updateLastMessage(String id, String preview) async {
    await _api.dio.post(
      '/conversations/$id/last-message',
      data: {'preview': preview},
    );
  }

  Future<void> deleteConversation(String id) async {
    await _api.dio.delete('/conversations/$id');
  }

  Future<ConversationModel> restoreConversation(String id) async {
    final response = await _api.dio.post('/conversations/$id/restore');
    return ConversationModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<ConversationModel>> getArchivedConversations() async {
    final response = await _api.dio.get('/conversations/archived');
    // Le serveur renvoie une page ({content: [...]}) comme pour la liste
    // active ; un serveur antérieur renvoie la liste nue. Les deux formes
    // sont lues : un cast en Map sur une liste faisait planter l'écran des
    // conversations archivées face à un serveur en retard.
    final data = response.data;
    final list = switch (data) {
      final List<dynamic> raw => raw,
      final Map<String, dynamic> page =>
        page['content'] as List<dynamic>? ?? const <dynamic>[],
      _ => const <dynamic>[],
    };
    return list
        .map((e) => ConversationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> archiveConversation(String id) async {
    await _api.dio.post('/conversations/$id/archive');
  }

  Future<void> unarchiveConversation(String id) async {
    await _api.dio.post('/conversations/$id/unarchive');
  }

  /// Taille maximale d'un lot accepté par `POST /conversations/batch/*`.
  static const batchMaxIds = 100;

  /// Appels unitaires simultanés au plus quand le back n'a pas les routes
  /// groupées.
  static const fallbackConcurrency = 4;

  /// Passe à `true` au premier refus d'une route groupée (back antérieur) :
  /// les lots suivants vont directement aux appels unitaires.
  bool _batchUnsupported = false;

  /// Archive un lot de conversations (sélection multiple, FLUTTER-M4).
  Future<BatchConversationResult> archiveConversations(List<String> ids) =>
      _runBatch('archive', ids, archiveConversation);

  /// Désarchive un lot de conversations.
  Future<BatchConversationResult> unarchiveConversations(List<String> ids) =>
      _runBatch('unarchive', ids, unarchiveConversation);

  /// Supprime (suppression douce, propre à l'utilisateur) un lot de
  /// conversations.
  Future<BatchConversationResult> deleteConversations(List<String> ids) =>
      _runBatch('delete', ids, deleteConversation);

  /// Découpe [ids] en lots de [batchMaxIds] et appelle la route groupée
  /// `POST /conversations/batch/<action>`, qui rend un résultat par id.
  ///
  /// Repli sur les appels unitaires, au plus [fallbackConcurrency] à la fois,
  /// quand le back ne connaît pas la route : 404 (`batch/delete`), 400
  /// (`batch/archive` tombe sur `/{id}/archive` et « batch » n'est pas un
  /// UUID) ou 405. Toute autre erreur (réseau, 5xx) remonte à l'appelant.
  Future<BatchConversationResult> _runBatch(
    String action,
    List<String> ids,
    Future<void> Function(String id) single,
  ) async {
    final unique = ids.toSet().toList();
    final succeeded = <String>[];
    final failed = <String>[];
    for (var start = 0; start < unique.length; start += batchMaxIds) {
      final chunk = unique.sublist(
        start,
        math.min(start + batchMaxIds, unique.length),
      );
      final result = _batchUnsupported
          ? await _runSingles(chunk, single)
          : await _postBatch(action, chunk, single);
      succeeded.addAll(result.succeeded);
      failed.addAll(result.failed);
    }
    return BatchConversationResult(succeeded: succeeded, failed: failed);
  }

  Future<BatchConversationResult> _postBatch(
    String action,
    List<String> chunk,
    Future<void> Function(String id) single,
  ) async {
    try {
      final response = await _api.dio.post(
        '/conversations/batch/$action',
        data: {'ids': chunk},
      );
      return BatchConversationResult.fromJson(response.data, chunk);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 404 || status == 405) {
        _batchUnsupported = true;
        return _runSingles(chunk, single);
      }
      rethrow;
    }
  }

  /// Appels unitaires, [fallbackConcurrency] en parallèle au plus : un échec
  /// sur un fil n'empêche pas les autres.
  static Future<BatchConversationResult> _runSingles(
    List<String> ids,
    Future<void> Function(String id) single,
  ) async {
    final succeeded = <String>{};
    final failed = <String>{};
    var next = 0;
    Future<void> worker() async {
      while (next < ids.length) {
        final id = ids[next++];
        try {
          await single(id);
          succeeded.add(id);
        } catch (_) {
          failed.add(id);
        }
      }
    }

    await Future.wait([
      for (var i = 0; i < math.min(fallbackConcurrency, ids.length); i++)
        worker(),
    ]);
    // Ordre d'origine conservé.
    return BatchConversationResult(
      succeeded: [
        for (final id in ids)
          if (succeeded.contains(id)) id,
      ],
      failed: [
        for (final id in ids)
          if (failed.contains(id)) id,
      ],
    );
  }

  /// Coupe les notifications push des nouveaux messages de ce fil pour
  /// l'utilisateur courant (204, idempotent ; 403 hors participant). Un back
  /// antérieur, sans la route, répond 404 ou 405 : l'appelant annule alors sa
  /// mise à jour optimiste.
  Future<void> muteConversationNotifications(String id) async {
    await _api.dio.post('/conversations/$id/mute');
  }

  /// Réactive les notifications push de ce fil (204, idempotent).
  Future<void> unmuteConversationNotifications(String id) async {
    await _api.dio.post('/conversations/$id/unmute');
  }

  /// Envoie une photo dans le fil (FLUTTER-B4). Le back la redimensionne,
  /// retire ses métadonnées, la stocke puis écrit lui-même le message IMAGE
  /// dans Firestore : le client n'écrit plus jamais de message image. Rend
  /// l'id du message Firestore créé (201 `{messageId}`), qui permet de
  /// retirer la bulle locale à l'arrivée du vrai message.
  ///
  /// Erreurs : 403 `media-not-allowed` (photos pas ou plus permises), 422
  /// (format), 429 `media-rate-limited`. Une requête multipart ne se rejoue
  /// pas : aucun retry automatique ne la renvoie (cf.
  /// `RetryOnRateLimitInterceptor`).
  Future<String> sendImage(
    String conversationId,
    Uint8List bytes, {
    String? replyToId,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: 'photo.jpg',
        contentType: DioMediaType('image', 'jpeg'),
      ),
      'replyToId': ?replyToId,
    });
    final response = await _api.dio.post(
      '/conversations/$conversationId/images',
      data: formData,
    );
    final data = response.data;
    final id = data is Map ? data['messageId'] : null;
    return id is String ? id : '';
  }

  /// Envoie un message vocal (YADO-2249) : le back valide le fichier M4A, le
  /// range dans R2 puis écrit lui-même le message `VOICE` dans Firestore (le
  /// client n'écrit jamais ce type). Rend l'id du message Firestore créé (201
  /// `{messageId}`), qui permet de retirer la bulle locale à l'arrivée du vrai
  /// message. [durationMs] est la durée enregistrée, de 1000 à 60000.
  ///
  /// Erreurs : 403 `media-not-allowed` (vocaux pas ou plus permis), 422
  /// (`invalid-voice`, `invalid-voice-duration`), 429 `media-rate-limited`.
  /// Une requête multipart ne se rejoue pas : aucun retry automatique ne la
  /// renvoie (cf. `RetryOnRateLimitInterceptor`).
  Future<String> sendVoice(
    String conversationId,
    Uint8List bytes,
    int durationMs, {
    String? replyToId,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: 'voice.m4a',
        contentType: DioMediaType('audio', 'mp4'),
      ),
      'durationMs': durationMs,
      'replyToId': ?replyToId,
    });
    final response = await _api.dio.post(
      '/conversations/$conversationId/voice',
      data: formData,
    );
    final data = response.data;
    final id = data is Map ? data['messageId'] : null;
    return id is String ? id : '';
  }

  /// Octets d'un message vocal du fil. Passe par le Dio d'[ApiClient] : le jeton
  /// Firebase est injecté et rafraîchi par l'intercepteur, jamais d'URL publique
  /// ni signée. 410 = vocal supprimé ou purgé.
  Future<Uint8List> fetchVoice(String conversationId, String messageId) async {
    final response = await _api.dio.get<List<int>>(
      '/conversations/$conversationId/messages/$messageId/voice',
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data ?? const <int>[];
    return data is Uint8List ? data : Uint8List.fromList(data);
  }

  /// Octets d'une photo du fil, variante `thumb` (miniature carrée) ou
  /// `full`. Passe par le Dio d'[ApiClient] : le jeton Firebase est injecté
  /// et rafraîchi par l'intercepteur. 410 = photo supprimée ou purgée.
  Future<Uint8List> fetchImage(
    String conversationId,
    String messageId, {
    required ChatImageVariant variant,
  }) async {
    final response = await _api.dio.get<List<int>>(
      '/conversations/$conversationId/messages/$messageId/image',
      queryParameters: {'variant': variant.apiValue},
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data ?? const <int>[];
    return data is Uint8List ? data : Uint8List.fromList(data);
  }
}

/// Poser une question exige une identité vérifiée (403 `kyc-required`).
class InquiryKycRequiredException implements Exception {
  const InquiryKycRequiredException();

  @override
  String toString() => 'InquiryKycRequiredException';
}

/// Code métier d'une annonce introuvable, bloquée ou en brouillon (404).
const kAnnouncementNotFound = 'announcement-not-found';

/// Code métier d'une annonce qui n'accepte plus de question (422).
const kInquiryAnnouncementClosed = 'inquiry-announcement-closed';

/// Code du 422 : le voyageur n'est pas GP Pro, il ne prend de question que
/// sur un trajet ouvert.
const kInquiryTravelerNotGpPro = 'inquiry-traveler-not-gp-pro';

/// Code du 404 : voyageur inconnu, supprimé ou bloqué.
const kUserNotFound = 'user-not-found';

/// Code du 400 du nouveau back : ni trajet ni voyageur, ou les deux.
const kInquiryTargetInvalid = 'inquiry-target-invalid';

/// L'annonce n'accepte plus de question : introuvable, bloquée, brouillon
/// (404 [kAnnouncementNotFound]) ou fermée (422 [kInquiryAnnouncementClosed]).
class InquiryUnavailableException implements Exception {
  const InquiryUnavailableException(this.code);

  /// Code métier du refus, repris tel quel par l'analytics.
  final String code;

  @override
  String toString() => 'InquiryUnavailableException($code)';
}

/// Le back ne connaît pas encore les questions avant réservation (405, ou 404
/// sans [kAnnouncementNotFound]) : back antérieur, pas encore déployé.
class InquiryUnsupportedException implements Exception {
  const InquiryUnsupportedException();

  /// Code d'échec repris par l'analytics.
  static const code = 'inquiry-unsupported';

  @override
  String toString() => 'InquiryUnsupportedException';
}

/// Variante d'une photo du chat servie par le back.
enum ChatImageVariant {
  thumb('thumb'),
  full('full');

  const ChatImageVariant(this.apiValue);
  final String apiValue;
}

/// Issue d'une action groupée : les ids traités et ceux refusés ou en échec.
class BatchConversationResult {
  final List<String> succeeded;
  final List<String> failed;

  const BatchConversationResult({
    this.succeeded = const [],
    this.failed = const [],
  });

  bool get hasFailures => failed.isNotEmpty;

  /// Lit `{results: [{id, success}]}`. Un id envoyé sans ligne de résultat
  /// compte comme un échec : on ne le croit pas traité.
  factory BatchConversationResult.fromJson(dynamic data, List<String> sent) {
    final ok = <String>{};
    final results = data is Map ? data['results'] : null;
    if (results is List) {
      for (final r in results) {
        if (r is Map && r['success'] == true && r['id'] is String) {
          ok.add(r['id'] as String);
        }
      }
    }
    return BatchConversationResult(
      succeeded: [
        for (final id in sent)
          if (ok.contains(id)) id,
      ],
      failed: [
        for (final id in sent)
          if (!ok.contains(id)) id,
      ],
    );
  }
}

/// Liste active telle que rendue par le serveur.
class ConversationPage {
  final List<ConversationModel> items;

  /// `true` quand aucune autre page n'existe. Tant qu'elle est incomplète, un
  /// fil absent de [items] n'est pas un fil supprimé.
  final bool isComplete;

  const ConversationPage(this.items, {this.isComplete = true});
}
