enum MessageType { text, image, location, system, voice }

/// Délai pendant lequel l'auteur peut modifier ou supprimer son message texte
/// (FLUTTER-MG). Miroir de `EDIT_WINDOW_MS` (dony-functions), seul juge : le
/// serveur compte depuis la création du document, l'app ne fait que masquer
/// le menu une fois le délai passé.
const kMessageEditWindow = Duration(minutes: 15);

/// Valeur de `deletedBy` pour un message retiré par son auteur. Absente pour
/// une suppression par la modération (le back ne pose que `deletedAt`).
const kDeletedByAuthor = 'author';

class MessageModel {
  final String id;
  final String senderId;
  final String? body;

  /// Message système (lu par les deux participants) : son texte par code de
  /// langue, `fr` et `en`. Vide pour tout autre message et pour les messages
  /// système d'avant le 25/12/2026, qui n'ont que [body]. Voir [bodyIn].
  final Map<String, String> bodyByLanguage;
  final String? imageUrl;
  final MessageType type;
  final DateTime sentAt;
  final DateTime? readAt;
  final String? deletedAt;

  /// `author` si l'auteur a supprimé son message, `null` pour la modération.
  final String? deletedBy;

  /// Dernière modification par l'auteur (FLUTTER-MG), `null` sinon.
  final DateTime? editedAt;
  // Location message fields
  final double? latitude;
  final double? longitude;

  /// Id Firestore du message cité (même conversation), `null` hors réponse
  /// (FLUTTER-86). Seule la référence est stockée, jamais d'extrait : la
  /// citation est reconstituée à l'affichage, et suit donc une suppression.
  final String? replyToId;

  /// Photo stockée par le back (FLUTTER-B4) : clés R2 écrites par le serveur,
  /// jamais par un client. Leur seule présence dit que l'image se charge par
  /// l'API (`GET /conversations/{id}/messages/{messageId}/image`) ; un ancien
  /// message image n'a que [imageUrl], une URL signée lue telle quelle.
  final String? imageKey;
  final String? thumbKey;

  /// Photo purgée par le back (conservation dépassée) : le message reste,
  /// l'image s'affiche « Photo expirée » sans requête.
  final bool imageExpired;

  /// Message vocal (YADO-2249), écrit par le back seulement : clé R2 du
  /// fichier (sa seule présence dit que l'audio se charge par l'API,
  /// `GET /conversations/{id}/messages/{messageId}/voice`), durée déclarée en
  /// millisecondes (affichage seulement). Le `body` du document est un texte de
  /// repli pour les anciennes versions de l'app : l'écran ne l'affiche jamais.
  final String? voiceKey;
  final int? voiceDurationMs;

  /// Vocal purgé par le back (conservation dépassée) : le message reste, la
  /// bulle affiche « Message vocal expiré » sans requête.
  final bool voiceExpired;

  const MessageModel({
    required this.id,
    required this.senderId,
    this.body,
    this.bodyByLanguage = const {},
    this.imageUrl,
    required this.type,
    required this.sentAt,
    this.readAt,
    this.deletedAt,
    this.deletedBy,
    this.editedAt,
    this.latitude,
    this.longitude,
    this.replyToId,
    this.imageKey,
    this.thumbKey,
    this.imageExpired = false,
    this.voiceKey,
    this.voiceDurationMs,
    this.voiceExpired = false,
  });

  /// Texte à afficher à un lecteur dont l'app est en [languageCode].
  String? bodyIn(String languageCode) => bodyByLanguage[languageCode] ?? body;

  /// Photo servie par l'API du back (et non par une URL signée historique).
  bool get isServerImage => type == MessageType.image && imageKey != null;

  /// Vocal servi par l'API du back.
  bool get isServerVoice => type == MessageType.voice && voiceKey != null;

  bool get isDeleted => deletedAt != null;

  /// Supprimé par son auteur (« Message supprimé »), et non par la modération.
  bool get isDeletedByAuthor => isDeleted && deletedBy == kDeletedByAuthor;

  /// Modifié par son auteur : la bulle affiche « modifié ».
  bool get isEdited => editedAt != null && !isDeleted;

  /// Fin du délai de modification, comptée depuis l'envoi.
  DateTime get editableUntil => sentAt.add(kMessageEditWindow);

  /// [uid] peut-il encore modifier ou supprimer ce message à [now] ? Texte
  /// seulement, jamais un message supprimé, système, photo ou position.
  bool isEditableBy(String uid, DateTime now) =>
      uid.isNotEmpty &&
      senderId == uid &&
      type == MessageType.text &&
      !isDeleted &&
      now.isBefore(editableUntil);

  factory MessageModel.fromFirestore(String id, Map<String, dynamic> data) {
    final typeStr = data['type'] as String? ?? 'TEXT';
    final type = switch (typeStr) {
      'IMAGE' => MessageType.image,
      'VOICE' => MessageType.voice,
      'LOCATION' => MessageType.location,
      'SYSTEM' => MessageType.system,
      _ => MessageType.text,
    };
    return MessageModel(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      body: data['body'] as String?,
      bodyByLanguage: _textByLanguage(data['bodyByLanguage']),
      imageUrl: data['imageUrl'] as String?,
      type: type,
      sentAt: _parseTs(data['sentAt']),
      readAt: data['readAt'] != null ? _parseTs(data['readAt']) : null,
      deletedAt: data['deletedAt'] as String?,
      deletedBy: _nonBlank(data['deletedBy']),
      editedAt: data['editedAt'] is String ? _parseTs(data['editedAt']) : null,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      replyToId: _replyToId(data['replyToId']),
      imageKey: _nonBlank(data['imageKey']),
      thumbKey: _nonBlank(data['thumbKey']),
      imageExpired: data['imageExpired'] == true,
      voiceKey: _nonBlank(data['voiceKey']),
      voiceDurationMs: data['voiceDurationMs'] is num
          ? (data['voiceDurationMs'] as num).toInt()
          : null,
      voiceExpired: data['voiceExpired'] == true,
    );
  }

  static Map<String, String> _textByLanguage(dynamic val) => {
    if (val is Map)
      for (final MapEntry(:key, :value) in val.entries)
        if (key is String) key: ?_nonBlank(value),
  };

  static String? _nonBlank(dynamic val) =>
      val is String && val.trim().isNotEmpty ? val : null;

  /// Les règles Firestore n'acceptent qu'un id `[A-Za-z0-9]{1,40}` : toute
  /// autre valeur (document ancien ou altéré) est ignorée plutôt que de
  /// faire échouer la lecture de tout le fil.
  static String? _replyToId(dynamic val) =>
      val is String && validReplyToId.hasMatch(val) ? val : null;

  /// Forme d'un id de message citable (miroir des règles Firestore).
  static final validReplyToId = RegExp(r'^[A-Za-z0-9]{1,40}$');

  static DateTime _parseTs(dynamic val) {
    if (val == null) return DateTime.now().toUtc();
    if (val is String) {
      final parsed = DateTime.tryParse(val);
      if (parsed == null) return DateTime.now().toUtc();
      return parsed.isUtc ? parsed : parsed.toUtc();
    }
    return DateTime.now().toUtc();
  }
}
