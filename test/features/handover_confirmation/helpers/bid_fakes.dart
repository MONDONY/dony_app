import 'package:dony/features/matching/data/models/bid_model.dart';

/// Colis minimal pour les tests de déclaration.
BidModel fakeBid({
  String status = 'ACCEPTED',
  String? cancellationNoShowStatus,
  String? deliveryNoShowStatus,
  DateTime? departureAt,
  String travelerName = 'Moussa D.',
  String senderName = 'Awa S.',
}) => BidModel(
  id: 'b1',
  announcementId: 'a1',
  senderId: 's1',
  travelerId: 't1',
  status: status,
  travelerName: travelerName,
  senderName: senderName,
  cancellationNoShowStatus: cancellationNoShowStatus,
  deliveryNoShowStatus: deliveryNoShowStatus,
  departureAt: departureAt,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);
