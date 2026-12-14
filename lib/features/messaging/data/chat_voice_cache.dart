import 'dart:collection';

import 'package:dony/features/messaging/data/chat_image_cache.dart';
import 'package:dony/features/messaging/data/conversation_repository.dart';
import 'package:flutter/foundation.dart';

/// Résultat du chargement d'un message vocal (YADO-2249).
sealed class ChatVoiceLoad {
  const ChatVoiceLoad();
}

class ChatVoiceReady extends ChatVoiceLoad {
  const ChatVoiceReady(this.bytes);

  final Uint8List bytes;
}

/// Vocal supprimé ou purgé par le back (410), ou introuvable (404) : le
/// message reste, la bulle affiche « Message vocal expiré ». Définitif.
class ChatVoiceExpired extends ChatVoiceLoad {
  const ChatVoiceExpired();
}

/// Échec réseau ou serveur : un nouveau tap relance la lecture.
class ChatVoiceFailed extends ChatVoiceLoad {
  const ChatVoiceFailed();
}

/// Messages vocaux du chat en mémoire, par identifiant de message.
///
/// Un vocal ne se lit que par l'API du back, avec le jeton Firebase
/// ([ConversationRepository.fetchVoice]), jamais par une URL publique. Il n'est
/// téléchargé **qu'au tap sur lecture** (pas à l'affichage de la bulle : une
/// conversation peut en porter beaucoup).
///
/// Mémoire seulement, délibérément, comme [ChatImageCache] : un vocal purgé
/// côté serveur ne doit pas survivre sur le disque du téléphone. Les octets
/// sont immuables pour un identifiant donné : aucune revalidation. Un échec
/// n'est pas gardé (le tap suivant retente) ; un vocal expiré l'est (inutile de
/// reposer la question).
class ChatVoiceCache {
  ChatVoiceCache(this._repository, {this.maxEntries = 30});

  final ConversationRepository _repository;

  /// Vocaux gardés (une minute pèse ~0,5 Mo). Au-delà, le plus anciennement
  /// consulté est oublié.
  final int maxEntries;

  final LinkedHashMap<String, ChatVoiceLoad> _entries = LinkedHashMap();
  final Map<String, Future<ChatVoiceLoad>> _inFlight = {};

  /// Octets du vocal, téléchargés au premier appel. Deux demandes simultanées
  /// du même vocal ne font qu'un téléchargement.
  Future<ChatVoiceLoad> load({
    required String conversationId,
    required String messageId,
  }) {
    final cached = _entries.remove(messageId);
    if (cached != null) {
      _entries[messageId] = cached; // plus récemment consulté
      return Future.value(cached);
    }
    // Bloc et non flèche : `Map.remove` rend le futur lui-même, que
    // `whenComplete` attendrait indéfiniment.
    return _inFlight[messageId] ??= _fetch(conversationId, messageId)
        .whenComplete(() {
          _inFlight.remove(messageId);
        });
  }

  Future<ChatVoiceLoad> _fetch(String conversationId, String messageId) async {
    ChatVoiceLoad result;
    try {
      final bytes = await _repository.fetchVoice(conversationId, messageId);
      result = bytes.isEmpty ? const ChatVoiceFailed() : ChatVoiceReady(bytes);
    } catch (e) {
      result = ChatImageCache.isUnavailable(e)
          ? const ChatVoiceExpired()
          : const ChatVoiceFailed();
    }
    if (result is! ChatVoiceFailed) {
      _entries[messageId] = result;
      while (_entries.length > maxEntries) {
        _entries.remove(_entries.keys.first);
      }
    }
    return result;
  }

  /// Oublie tous les vocaux (déconnexion).
  void clear() => _entries.clear();

  @visibleForTesting
  int get length => _entries.length;
}
