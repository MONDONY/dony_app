import 'package:dony/core/utils/server_date_time.dart';
import 'package:equatable/equatable.dart';

/// Déclaration de remise ou de livraison vue depuis la fiche du colis
/// (`GET /bids/{id}` → `declarations`, yadony-back #809). Ouvertes, contestées,
/// ou closes depuis moins de 7 jours ; `[]` interrupteur éteint ou back
/// ancien.
class BidDeclaration extends Equatable {
  const BidDeclaration({
    required this.id,
    required this.stage,
    required this.status,
    required this.declaredBy,
    this.autoConfirmAt,
  });

  static const stageHandover = 'HANDOVER';
  static const stageDelivery = 'DELIVERY';
  static const bySender = 'SENDER';
  static const byTraveler = 'TRAVELER';

  final String id;

  /// `HANDOVER` ou `DELIVERY`.
  final String stage;

  /// `ASKED`, `PENDING`, `DENIED`, `CONTESTED`, `CONFIRMED`,
  /// `AUTO_CONFIRMED`, `WITHDRAWN` ou `SUPERSEDED`.
  final String status;

  /// `SENDER` ou `TRAVELER`.
  final String declaredBy;

  /// Validation d'office (UTC) d'une livraison déclarée.
  final DateTime? autoConfirmAt;

  bool get isHandover => stage == stageHandover;
  bool get isDelivery => stage == stageDelivery;

  /// `null` pour une ligne illisible (identifiant, étape ou statut absents).
  static BidDeclaration? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final stage = json['stage'];
    final status = json['status'];
    if (id is! String || stage is! String || status is! String) return null;
    final rawAuto = json['autoConfirmAt'];
    DateTime? autoConfirmAt;
    if (rawAuto is String && rawAuto.isNotEmpty) {
      try {
        autoConfirmAt = parseServerDateTime(rawAuto).toUtc();
      } on FormatException {
        autoConfirmAt = null;
      }
    }
    return BidDeclaration(
      id: id,
      stage: stage,
      status: status,
      declaredBy: json['declaredBy'] as String? ?? '',
      autoConfirmAt: autoConfirmAt,
    );
  }

  /// Liste tolérante : absente ou illisible → `[]`, lignes illisibles
  /// ignorées.
  static List<BidDeclaration> listFromJson(Object? json) => [
    if (json is List)
      for (final row in json) ?BidDeclaration.fromJson(row),
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'stage': stage,
    'status': status,
    'declaredBy': declaredBy,
    if (autoConfirmAt != null)
      'autoConfirmAt': autoConfirmAt!.toIso8601String(),
  };

  @override
  List<Object?> get props => [id, stage, status, declaredBy, autoConfirmAt];
}
