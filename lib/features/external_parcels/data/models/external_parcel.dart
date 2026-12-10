import 'package:dony/core/utils/server_date_time.dart';
import 'package:equatable/equatable.dart';

/// Statut d'un colis hors Yadony (`ExternalParcelStatus` du back).
enum ExternalParcelStatus {
  atDepartureStore('AT_DEPARTURE_STORE'),
  withTraveler('WITH_TRAVELER'),
  arrived('ARRIVED'),
  delivered('DELIVERED'),
  returned('RETURNED'),
  cancelled('CANCELLED'),

  /// Statut inconnu de cette version de l'app (back plus récent).
  unknown('');

  const ExternalParcelStatus(this.wire);

  /// Valeur échangée avec le back.
  final String wire;

  /// Statut d'une réponse du back ; inconnu ou absent : [unknown].
  static ExternalParcelStatus fromWire(String? raw) {
    for (final s in values) {
      if (s != unknown && s.wire == raw) return s;
    }
    return unknown;
  }

  /// Colis encore en cours de route (des actions restent possibles).
  bool get isOpen =>
      this == atDepartureStore || this == withTraveler || this == arrived;

  /// Colis terminé : remis, rendu ou annulé.
  bool get isClosed =>
      this == delivered || this == returned || this == cancelled;
}

/// Action du voyageur sur un colis hors Yadony
/// (`POST /external-parcels/{id}/{path}`).
enum ExternalParcelAction {
  handover('handover'),
  arrive('arrive'),
  deliver('deliver'),
  returnToSender('return'),
  cancel('cancel');

  const ExternalParcelAction(this.path);

  /// Dernier segment de la route.
  final String path;
}

/// Réponse à « le colis est-il bien arrivé ? »
/// (`POST /external-parcels/{id}/delivery-answer`).
enum ExternalDeliveryAnswer {
  delivered('DELIVERED'),
  notYet('NOT_YET'),
  returned('RETURNED');

  const ExternalDeliveryAnswer(this.wire);

  final String wire;
}

/// Un colis hors Yadony vu par le voyageur (`ExternalParcelResponse`).
class ExternalParcel extends Equatable {
  const ExternalParcel({
    required this.id,
    required this.announcementId,
    required this.trackingNumber,
    required this.status,
    required this.weightKg,
    required this.contentCategory,
    required this.photoUrl,
    required this.senderName,
    required this.senderPhone,
    required this.recipientName,
    required this.recipientPhone,
    required this.createdAt,
    this.arrivedAt,
    this.deliveredAt,
  });

  /// Décodage tolérant ; `null` si `id` ou `trackingNumber` manquent (la
  /// ligne n'est alors pas exploitable). Dates en UTC.
  static ExternalParcel? fromJson(Map<String, dynamic> json) {
    final id = parcelText(json['id']);
    final trackingNumber = parcelText(json['trackingNumber']);
    if (id == null || trackingNumber == null) return null;
    return ExternalParcel(
      id: id,
      announcementId: parcelText(json['announcementId']) ?? '',
      trackingNumber: trackingNumber,
      status: ExternalParcelStatus.fromWire(parcelText(json['status'])),
      weightKg: parcelWeight(json['weightKg']),
      contentCategory: parcelText(json['contentCategory']) ?? '',
      photoUrl: parcelText(json['photoUrl']),
      senderName: parcelText(json['senderName']) ?? '',
      senderPhone: parcelText(json['senderPhone']) ?? '',
      recipientName: parcelText(json['recipientName']) ?? '',
      recipientPhone: parcelText(json['recipientPhone']) ?? '',
      createdAt:
          parcelDate(json['createdAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      arrivedAt: parcelDate(json['arrivedAt']),
      deliveredAt: parcelDate(json['deliveredAt']),
    );
  }

  final String id;
  final String announcementId;
  final String trackingNumber;
  final ExternalParcelStatus status;
  final double weightKg;
  final String contentCategory;
  final String? photoUrl;
  final String senderName;
  final String senderPhone;
  final String recipientName;
  final String recipientPhone;
  final DateTime createdAt;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;

  @override
  List<Object?> get props => [
    id,
    announcementId,
    trackingNumber,
    status,
    weightKg,
    contentCategory,
    photoUrl,
    senderName,
    senderPhone,
    recipientName,
    recipientPhone,
    createdAt,
    arrivedAt,
    deliveredAt,
  ];
}

/// Texte non vide et rogné, sinon `null`.
String? parcelText(Object? raw) {
  if (raw is! String) return null;
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Poids en kilos : nombre ou chaîne (`"12.50"`) ; illisible : 0.
double parcelWeight(Object? raw) {
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim()) ?? 0;
  return 0;
}

/// Date du back (UTC, avec ou sans fuseau) ; absente ou illisible : `null`.
DateTime? parcelDate(Object? raw) {
  final text = parcelText(raw);
  if (text == null) return null;
  try {
    return parseServerDateTime(text).toUtc();
  } on FormatException {
    return null;
  }
}
