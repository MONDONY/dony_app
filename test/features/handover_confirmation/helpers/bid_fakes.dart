import 'package:dony/features/handover_confirmation/data/models/bid_declaration.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';

/// Colis minimal pour les tests de déclaration.
BidModel fakeBid({
  String status = 'ACCEPTED',
  String? cancellationNoShowStatus,
  String? deliveryNoShowStatus,
  DateTime? departureAt,
  String travelerName = 'Moussa D.',
  String senderName = 'Awa S.',
  String? recipientName,
  AddressData? deliveryAddress,
  List<BidDeclaration> declarations = const [],
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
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
  recipientName: recipientName,
  deliveryAddress: deliveryAddress,
  declarations: declarations,
  paymentMethod: paymentMethod,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);
