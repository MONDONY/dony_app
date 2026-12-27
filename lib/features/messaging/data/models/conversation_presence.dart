import 'package:flutter/foundation.dart';

/// Présence de l'interlocuteur d'une conversation, telle que lue à [readAt].
///
/// Le back sert une durée écoulée et non une date : [lastSeenAt] est déduite
/// de l'horloge du téléphone, donc juste même si celle-ci est mal réglée.
@immutable
class ConversationPresence {
  const ConversationPresence({
    required this.online,
    required this.lastSeenAt,
    required this.readAt,
  });

  /// Nul si la ligne est illisible : elle est alors ignorée.
  static ConversationPresence? tryParse(
    Map<String, dynamic> json, {
    required DateTime now,
  }) {
    final seconds = json['lastSeenSecondsAgo'];
    if (seconds is! num) return null;
    return ConversationPresence(
      online: json['online'] == true,
      lastSeenAt: now.subtract(
        Duration(seconds: seconds < 0 ? 0 : seconds.toInt()),
      ),
      readAt: now,
    );
  }

  final bool online;
  final DateTime lastSeenAt;

  /// Instant de la lecture. Il fait partie de l'égalité : à chaque relecture,
  /// « il y a 12 min » est redessiné même si la personne n'a pas bougé.
  final DateTime readAt;

  @override
  bool operator ==(Object other) =>
      other is ConversationPresence &&
      other.online == online &&
      other.lastSeenAt == lastSeenAt &&
      other.readAt == readAt;

  @override
  int get hashCode => Object.hash(online, lastSeenAt, readAt);
}
