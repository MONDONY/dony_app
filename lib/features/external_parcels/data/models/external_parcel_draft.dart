import 'package:equatable/equatable.dart';

/// Corps de `POST /announcements/{id}/external-parcels`. Les sept champs sont
/// obligatoires ; les téléphones sont déjà en E.164.
class ExternalParcelDraft extends Equatable {
  const ExternalParcelDraft({
    required this.photoKey,
    required this.weightKg,
    required this.contentCategory,
    required this.senderName,
    required this.senderPhone,
    required this.recipientName,
    required this.recipientPhone,
  });

  final String photoKey;
  final double weightKg;
  final String contentCategory;
  final String senderName;
  final String senderPhone;
  final String recipientName;
  final String recipientPhone;

  Map<String, dynamic> toJson() => {
    'photoKey': photoKey,
    'weightKg': weightKg,
    'contentCategory': contentCategory,
    'senderName': senderName,
    'senderPhone': senderPhone,
    'recipientName': recipientName,
    'recipientPhone': recipientPhone,
  };

  @override
  List<Object?> get props => [
    photoKey,
    weightKg,
    contentCategory,
    senderName,
    senderPhone,
    recipientName,
    recipientPhone,
  ];
}
