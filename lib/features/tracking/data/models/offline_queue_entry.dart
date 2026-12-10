/// Nature d'une entrée de la file hors ligne (Hive `offline_queue`).
///
/// La clé `kind` n'existe que pour les lots : une entrée sans elle (toutes
/// celles écrites avant les magasins, et tout scan d'aujourd'hui) est un
/// scan `POST /tracking/events`, rejoué exactement comme avant.
enum QueueEntryKind {
  /// Étape d'un colis : DEPART, TRANSIT ou STORE_ARRIVAL.
  scan('scan'),

  /// « Remettre les N colis » / « J'ai pris les colis » :
  /// `POST /tracking/announcements/{id}/handover-to-carrier`.
  handoverBatch('handover_batch'),

  /// « Je suis arrivé » / réception groupée :
  /// `POST /tracking/announcements/{id}/arrived`.
  arrivedBatch('arrived_batch');

  const QueueEntryKind(this.wire);

  /// Valeur écrite dans l'entrée (clé `kind`).
  final String wire;

  bool get isBatch => this != scan;

  /// `null` pour une valeur inconnue (entrée d'une version plus récente) :
  /// elle n'est ni envoyée ni retirée.
  static QueueEntryKind? fromWire(Object? raw) {
    if (raw == null) return scan;
    for (final kind in values) {
      if (kind.wire == raw) return kind;
    }
    return null;
  }
}

/// Lecture d'une entrée brute de la file, sans la modifier.
class OfflineQueueEntry {
  const OfflineQueueEntry({
    required this.kind,
    this.bidId,
    this.announcementId,
    this.eventType,
    this.offlineTimestamp,
  });

  /// `null` : nature inconnue (version plus récente de l'app).
  final QueueEntryKind? kind;
  final String? bidId;
  final String? announcementId;
  final String? eventType;
  final String? offlineTimestamp;

  factory OfflineQueueEntry.fromRaw(Map raw) {
    String? text(String key) {
      final value = raw[key];
      return value is String ? value : null;
    }

    return OfflineQueueEntry(
      kind: QueueEntryKind.fromWire(raw[kindField]),
      bidId: text('bidId'),
      announcementId: text(announcementIdField),
      eventType: text('eventType'),
      offlineTimestamp: text('offlineTimestamp'),
    );
  }

  /// Clé de la nature d'un lot, absente pour un scan.
  static const kindField = 'kind';

  /// Clé du trajet d'un lot.
  static const announcementIdField = 'announcementId';
}

/// Pourquoi un geste en file a été refusé pour de bon au rejeu.
enum BlockedReason {
  /// 403 `wrong-store` : le colis n'est plus pour ce magasin.
  wrongStore,

  /// 403 `storekeeper-kyc-required` : identité du magasinier à vérifier.
  kycRequired,

  /// Autre refus (404, lien d'équipe retiré) : l'étape n'est plus possible.
  gone;

  static BlockedReason fromCode(String? code) => switch (code) {
    'wrong-store' => wrongStore,
    'storekeeper-kyc-required' => kycRequired,
    _ => gone,
  };
}

/// Geste de la file retiré parce que le back l'a refusé pour de bon :
/// gardé jusqu'à ce que l'utilisateur ferme le message. Seulement des
/// identifiants techniques, jamais de nom ni de téléphone.
class BlockedQueueEntry {
  const BlockedQueueEntry({
    required this.kind,
    required this.code,
    this.bidId,
    this.announcementId,
    this.eventType,
    this.at,
  });

  final QueueEntryKind kind;

  /// Code du refus (`wrong-store`, `storekeeper-kyc-required`, `NOT_FOUND`…).
  final String code;
  final String? bidId;
  final String? announcementId;
  final String? eventType;
  final String? at;

  BlockedReason get reason => BlockedReason.fromCode(code);

  Map<String, String> toJson() => {
    'kind': kind.wire,
    'code': code,
    'bidId': ?bidId,
    'announcementId': ?announcementId,
    'eventType': ?eventType,
    'at': ?at,
  };

  static BlockedQueueEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final kind = QueueEntryKind.fromWire(raw['kind']);
    final code = raw['code'];
    if (kind == null || code is! String) return null;
    String? text(String key) {
      final value = raw[key];
      return value is String ? value : null;
    }

    return BlockedQueueEntry(
      kind: kind,
      code: code,
      bidId: text('bidId'),
      announcementId: text('announcementId'),
      eventType: text('eventType'),
      at: text('at'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BlockedQueueEntry &&
      other.kind == kind &&
      other.code == code &&
      other.bidId == bidId &&
      other.announcementId == announcementId &&
      other.eventType == eventType &&
      other.at == at;

  @override
  int get hashCode =>
      Object.hash(kind, code, bidId, announcementId, eventType, at);
}
