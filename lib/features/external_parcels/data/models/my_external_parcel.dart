import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:equatable/equatable.dart';

/// Rôle du lecteur sur un colis hors Yadony qu'il a rattaché à son compte.
enum ExternalParcelRole {
  sender('SENDER'),
  recipient('RECIPIENT');

  const ExternalParcelRole(this.wire);

  final String wire;

  /// Rôle inconnu : destinataire, le moins privilégié des deux.
  static ExternalParcelRole fromWire(String? raw) =>
      raw == sender.wire ? sender : recipient;
}

/// Une étape de la frise de suivi (`steps[]`).
class ExternalParcelStep extends Equatable {
  const ExternalParcelStep({
    required this.type,
    required this.label,
    required this.occurredAt,
  });

  final String type;
  final String label;
  final DateTime occurredAt;

  @override
  List<Object?> get props => [type, label, occurredAt];
}

/// Un colis hors Yadony rattaché au compte de l'expéditeur ou du
/// destinataire (`MyExternalParcelResponse`).
class MyExternalParcel extends Equatable {
  const MyExternalParcel({
    required this.id,
    required this.trackingNumber,
    required this.role,
    required this.status,
    required this.departureCity,
    required this.arrivalCity,
    required this.departureAt,
    required this.weightKg,
    required this.contentCategory,
    required this.photoUrl,
    required this.counterpartFirstName,
    required this.travelerFirstName,
    required this.trackingUrl,
    required this.steps,
  });

  /// Décodage tolérant ; `null` si `id` ou `trackingNumber` manquent.
  /// Étapes triées par date, celles sans date lisible sont écartées.
  static MyExternalParcel? fromJson(Map<String, dynamic> json) {
    final id = parcelText(json['id']);
    final trackingNumber = parcelText(json['trackingNumber']);
    if (id == null || trackingNumber == null) return null;
    final rawSteps = json['steps'];
    final steps = <ExternalParcelStep>[
      if (rawSteps is List)
        for (final raw in rawSteps)
          if (raw is Map) ?_step(Map<String, dynamic>.from(raw)),
    ]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    return MyExternalParcel(
      id: id,
      trackingNumber: trackingNumber,
      role: ExternalParcelRole.fromWire(parcelText(json['role'])),
      status: ExternalParcelStatus.fromWire(parcelText(json['status'])),
      departureCity: parcelText(json['departureCity']) ?? '',
      arrivalCity: parcelText(json['arrivalCity']) ?? '',
      departureAt: parcelDate(json['departureAt']),
      weightKg: parcelWeight(json['weightKg']),
      contentCategory: parcelText(json['contentCategory']) ?? '',
      photoUrl: parcelText(json['photoUrl']),
      counterpartFirstName: parcelText(json['counterpartFirstName']),
      travelerFirstName: parcelText(json['travelerFirstName']),
      trackingUrl: parcelText(json['trackingUrl']),
      steps: steps,
    );
  }

  static ExternalParcelStep? _step(Map<String, dynamic> json) {
    final at = parcelDate(json['occurredAt']);
    if (at == null) return null;
    return ExternalParcelStep(
      type: parcelText(json['type']) ?? '',
      label: parcelText(json['label']) ?? '',
      occurredAt: at,
    );
  }

  final String id;
  final String trackingNumber;
  final ExternalParcelRole role;
  final ExternalParcelStatus status;
  final String departureCity;
  final String arrivalCity;
  final DateTime? departureAt;
  final double weightKg;
  final String contentCategory;
  final String? photoUrl;

  /// Prénom de l'autre partie (destinataire si [role] est expéditeur, et
  /// inversement).
  final String? counterpartFirstName;
  final String? travelerFirstName;
  final String? trackingUrl;
  final List<ExternalParcelStep> steps;

  @override
  List<Object?> get props => [
    id,
    trackingNumber,
    role,
    status,
    departureCity,
    arrivalCity,
    departureAt,
    weightKg,
    contentCategory,
    photoUrl,
    counterpartFirstName,
    travelerFirstName,
    trackingUrl,
    steps,
  ];
}
