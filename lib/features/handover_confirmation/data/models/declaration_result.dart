import 'package:dony/core/utils/server_date_time.dart';
import 'package:equatable/equatable.dart';

/// État d'une déclaration après une action. `autoConfirmAt` (UTC) n'est
/// renseigné que pour une livraison déclarée, en attente de validation.
class DeclarationResult extends Equatable {
  const DeclarationResult({
    required this.id,
    this.bidId = '',
    this.stage = '',
    this.status = '',
    this.autoConfirmAt,
  });

  final String id;
  final String bidId;

  /// `HANDOVER` ou `DELIVERY`.
  final String stage;

  /// `ASKED`, `PENDING`, `CONFIRMED`, `DENIED`…
  final String status;
  final DateTime? autoConfirmAt;

  factory DeclarationResult.fromJson(Map<String, dynamic> json) {
    final rawAuto = json['autoConfirmAt'];
    DateTime? autoConfirmAt;
    if (rawAuto is String && rawAuto.isNotEmpty) {
      try {
        autoConfirmAt = parseServerDateTime(rawAuto).toUtc();
      } on FormatException {
        autoConfirmAt = null;
      }
    }
    return DeclarationResult(
      id: json['id'] as String? ?? '',
      bidId: json['bidId'] as String? ?? '',
      stage: json['stage'] as String? ?? '',
      status: json['status'] as String? ?? '',
      autoConfirmAt: autoConfirmAt,
    );
  }

  @override
  List<Object?> get props => [id, bidId, stage, status, autoConfirmAt];
}
