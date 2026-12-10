/// Rôle de la personne qui donne l'avis : l'expéditeur note le voyageur, le
/// voyageur note l'expéditeur.
enum RaterRole { sender, traveler }

/// Un avis à donner (`GET /ratings/requests`, yadony-back #833) : l'autre
/// partie, le trajet, ce qui a été livré et jusqu'à quand l'avis est ouvert.
class RatingRequest {
  const RatingRequest({
    required this.id,
    required this.raterRole,
    required this.otherPartyId,
    required this.otherPartyName,
    required this.identityVerified,
    required this.departureCity,
    required this.arrivalCity,
    required this.departureDate,
    required this.parcelCount,
    required this.totalWeightKg,
    required this.lastDeliveredAt,
    required this.expiresAt,
    required this.bidIds,
    this.otherPartyAvatarUrl,
    this.photoUrl,
  });

  final String id;
  final RaterRole raterRole;
  final String otherPartyId;
  final String otherPartyName;
  final String? otherPartyAvatarUrl;
  final bool identityVerified;
  final String departureCity;
  final String arrivalCity;
  final DateTime departureDate;
  final int parcelCount;
  final double totalWeightKg;
  final DateTime lastDeliveredAt;
  final DateTime expiresAt;
  final String? photoUrl;
  final List<String> bidIds;

  /// Lève une [FormatException] ou une [TypeError] sur un corps illisible ou
  /// un rôle inconnu : l'appelant écarte la ligne.
  factory RatingRequest.fromJson(Map<String, dynamic> json) {
    final other = json['otherParty'] as Map<String, dynamic>;
    final trip = json['trip'] as Map<String, dynamic>;
    return RatingRequest(
      id: json['id'] as String,
      raterRole: _parseRole(json['raterRole'] as String),
      otherPartyId: other['id'] as String,
      otherPartyName: other['displayName'] as String,
      otherPartyAvatarUrl: other['avatarUrl'] as String?,
      identityVerified: other['identityVerified'] as bool? ?? false,
      departureCity: trip['departureCity'] as String,
      arrivalCity: trip['arrivalCity'] as String,
      departureDate: _parseUtc(trip['departureDate'] as String),
      parcelCount: (json['parcelCount'] as num).toInt(),
      totalWeightKg: (json['totalWeightKg'] as num).toDouble(),
      lastDeliveredAt: _parseUtc(json['lastDeliveredAt'] as String),
      expiresAt: _parseUtc(json['expiresAt'] as String),
      photoUrl: json['photoUrl'] as String?,
      bidIds: [for (final id in json['bidIds'] as List<dynamic>) id as String],
    );
  }

  static RaterRole _parseRole(String wire) => switch (wire) {
    'SENDER' => RaterRole.sender,
    'TRAVELER' => RaterRole.traveler,
    _ => throw FormatException('Rôle d\'avis inconnu', wire), // i18n-ignore
  };

  /// Le back envoie des dates UTC, parfois sans suffixe de fuseau.
  static DateTime _parseUtc(String raw) {
    final parsed = DateTime.parse(raw);
    if (parsed.isUtc) return parsed;
    return DateTime.utc(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
      parsed.millisecond,
      parsed.microsecond,
    );
  }
}
