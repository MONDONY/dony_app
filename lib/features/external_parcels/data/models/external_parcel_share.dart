import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:equatable/equatable.dart';

/// Messages et liens à envoyer à l'expéditeur et au destinataire
/// (`GET /external-parcels/{id}/share`). Yadony n'envoie aucun SMS : le
/// voyageur les envoie depuis son téléphone.
class ExternalParcelShare extends Equatable {
  const ExternalParcelShare({
    required this.trackingUrl,
    required this.appUrl,
    required this.senderMessage,
    required this.recipientArrivalMessage,
    required this.senderPhone,
    required this.recipientPhone,
  });

  factory ExternalParcelShare.fromJson(Map<String, dynamic> json) =>
      ExternalParcelShare(
        trackingUrl: parcelText(json['trackingUrl']) ?? '',
        appUrl: parcelText(json['appUrl']) ?? '',
        senderMessage: parcelText(json['senderMessage']) ?? '',
        recipientArrivalMessage:
            parcelText(json['recipientArrivalMessage']) ?? '',
        senderPhone: parcelText(json['senderPhone']) ?? '',
        recipientPhone: parcelText(json['recipientPhone']) ?? '',
      );

  final String trackingUrl;
  final String appUrl;
  final String senderMessage;
  final String recipientArrivalMessage;
  final String senderPhone;
  final String recipientPhone;

  @override
  List<Object?> get props => [
    trackingUrl,
    appUrl,
    senderMessage,
    recipientArrivalMessage,
    senderPhone,
    recipientPhone,
  ];
}
