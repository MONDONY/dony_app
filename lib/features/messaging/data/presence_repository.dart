import 'package:dio/dio.dart';
import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/messaging/data/models/conversation_presence.dart';

/// Présence dans la messagerie : signal de l'utilisateur courant et lecture de
/// celle de ses interlocuteurs.
///
/// Un confort, jamais un incident : aucun échec n'est rapporté. Un back sans
/// ces routes n'est interrogé qu'une fois par lancement de l'app.
class PresenceRepository {
  PresenceRepository(this._api, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final ApiClient _api;
  final DateTime Function() _now;

  bool _signalUnsupported = false;
  bool _readUnsupported = false;

  /// Le back ne sait pas lire la présence : inutile d'insister.
  bool get readUnsupported => _readUnsupported;

  Options get _options =>
      Options(extra: const {ApiClient.skipErrorReportKey: true});

  /// « Je suis là. » N'échoue jamais.
  Future<void> sendSignal() async {
    if (_signalUnsupported) return;
    try {
      await _api.dio.post<dynamic>('/auth/me/presence', options: _options);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 405) _signalUnsupported = true;
    } catch (_) {
      // Session en cours de fermeture, jeton indisponible : signal suivant.
    }
  }

  /// Présences par identifiant de conversation : tous les fils actifs, ou
  /// [conversationId] seul. Un fil absent n'a pas de présence à montrer.
  /// Un échec passager remonte à l'appelant.
  Future<Map<String, ConversationPresence>> fetch({
    String? conversationId,
  }) async {
    if (_readUnsupported) return const {};
    try {
      final response = await _api.dio.get<dynamic>(
        '/conversations/presence',
        queryParameters: {'conversationId': ?conversationId},
        options: _options,
      );
      return _parse(response.data);
    } on DioException catch (e) {
      // Un back antérieur prend « presence » pour un identifiant de
      // conversation et répond 400.
      final status = e.response?.statusCode;
      if (status != 400 && status != 404 && status != 405) rethrow;
      _readUnsupported = true;
      return const {};
    }
  }

  Map<String, ConversationPresence> _parse(dynamic data) {
    final items = data is Map ? data['items'] : null;
    if (items is! List) return const {};
    final now = _now();
    final presences = <String, ConversationPresence>{};
    for (final item in items) {
      if (item is! Map<String, dynamic>) continue;
      final id = item['conversationId'];
      final presence = ConversationPresence.tryParse(item, now: now);
      if (id is String && presence != null) presences[id] = presence;
    }
    return presences;
  }
}
