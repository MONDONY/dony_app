// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bid_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

BidModel _$BidModelFromJson(Map<String, dynamic> json) => BidModel(
  id: json['id'] as String,
  announcementId: json['announcementId'] as String,
  senderId: json['senderId'] as String,
  senderName: json['senderName'] as String?,
  senderPhoneAvailable: json['senderPhoneAvailable'] as bool? ?? false,
  contactWindowOpen: json['contactWindowOpen'] as bool?,
  senderTotalShipments: (json['senderTotalShipments'] as num?)?.toInt(),
  senderKycVerified: json['senderKycVerified'] as bool? ?? false,
  senderIsProAccount: json['senderIsProAccount'] as bool? ?? false,
  senderGpPro: json['senderGpPro'] as bool? ?? false,
  weightKg: (json['weightKg'] as num?)?.toDouble(),
  description: json['description'] as String?,
  contentCategory: json['contentCategory'] as String?,
  recipientName: json['recipientName'] as String?,
  recipientPhone: json['recipientPhone'] as String?,
  recipientAppStatus: json['recipientAppStatus'] as String?,
  recipientPhoneHidden: json['recipientPhoneHidden'] as bool? ?? false,
  recipientDesignatedByUsername:
      json['recipientDesignatedByUsername'] as bool? ?? false,
  recipientUsername: json['recipientUsername'] as String?,
  recipientDeclined: json['recipientDeclined'] as bool? ?? false,
  recipientIsSender: json['recipientIsSender'] as bool? ?? false,
  pickupCodeRenewalNeeded: json['pickupCodeRenewalNeeded'] as bool? ?? false,
  recipientReplacementRequestedAt:
      json['recipientReplacementRequestedAt'] == null
      ? null
      : DateTime.parse(json['recipientReplacementRequestedAt'] as String),
  status: json['status'] as String,
  rejectionReason: json['rejectionReason'] as String?,
  handoverLocation: json['handoverLocation'] as String?,
  handoverDeadline: json['handoverDeadline'] == null
      ? null
      : DateTime.parse(json['handoverDeadline'] as String),
  voyageurConfirmed: json['voyageurConfirmed'] as bool? ?? false,
  disclaimerSignedAt: json['disclaimerSignedAt'] == null
      ? null
      : DateTime.parse(json['disclaimerSignedAt'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  departureCity: json['departureCity'] as String?,
  arrivalCity: json['arrivalCity'] as String?,
  arrivalInstructions: json['arrivalInstructions'] as String?,
  departureDate: json['departureDate'] == null
      ? null
      : DateTime.parse(json['departureDate'] as String),
  departureTime: json['departureTime'] as String?,
  departureAt: json['departureAt'] == null
      ? null
      : DateTime.parse(json['departureAt'] as String),
  arrivalTime: json['arrivalTime'] as String?,
  arrivalDate: json['arrivalDate'] == null
      ? null
      : DateTime.parse(json['arrivalDate'] as String),
  pricePerKg: (json['pricePerKg'] as num?)?.toDouble(),
  pricePerKgSenderEur: (json['pricePerKgSenderEur'] as num?)?.toDouble(),
  trackingNumber: json['trackingNumber'] as String?,
  trackingToken: json['trackingToken'] as String?,
  confirmationCode: json['confirmationCode'] as String?,
  confirmationCodePublicEnabled:
      json['confirmationCodePublicEnabled'] as bool? ?? false,
  travelerId: json['travelerId'] as String?,
  travelerName: json['travelerName'] as String?,
  travelerPhoneAvailable: json['travelerPhoneAvailable'] as bool? ?? false,
  travelerKycVerified: json['travelerKycVerified'] as bool? ?? false,
  travelerIsProAccount: json['travelerIsProAccount'] as bool? ?? false,
  travelerGpPro: json['travelerGpPro'] as bool? ?? false,
  travelerTotalTrips: (json['travelerTotalTrips'] as num?)?.toInt(),
  travelerAverageRating: (json['travelerAverageRating'] as num?)?.toDouble(),
  senderHasRated: json['senderHasRated'] as bool? ?? false,
  travelerHasRated: json['travelerHasRated'] as bool? ?? false,
  confirmationCodeRefreshCount:
      (json['confirmationCodeRefreshCount'] as num?)?.toInt() ?? 0,
  confirmationCodeRefreshWindowStart:
      json['confirmationCodeRefreshWindowStart'] == null
      ? null
      : DateTime.parse(json['confirmationCodeRefreshWindowStart'] as String),
  paymentMethod:
      $enumDecodeNullable(
        _$BidPaymentMethodEnumMap,
        json['paymentMethod'],
        unknownValue: BidPaymentMethod.stripe,
      ) ??
      BidPaymentMethod.stripe,
  commissionStatus: $enumDecodeNullable(
    _$CommissionStatusEnumMap,
    json['commissionStatus'],
  ),
  cancellationNoShowStatus: json['cancellationNoShowStatus'] as String?,
  contestationDeadline: json['contestationDeadline'] == null
      ? null
      : DateTime.parse(json['contestationDeadline'] as String),
  tripCancellationId: json['tripCancellationId'] as String?,
  tripCancellationRematchStatus:
      json['tripCancellationRematchStatus'] as String?,
  deliveryNoShowStatus: json['deliveryNoShowStatus'] as String?,
  deliveryNoShowContestationDeadline:
      json['deliveryNoShowContestationDeadline'] == null
      ? null
      : DateTime.parse(json['deliveryNoShowContestationDeadline'] as String),
  deliveryNoShowReportedByTraveler:
      json['deliveryNoShowReportedByTraveler'] as bool?,
  returnCode: json['returnCode'] as String?,
  returnDeadline: json['returnDeadline'] == null
      ? null
      : DateTime.parse(json['returnDeadline'] as String),
  returnedAt: json['returnedAt'] == null
      ? null
      : DateTime.parse(json['returnedAt'] as String),
  pricingMode:
      $enumDecodeNullable(_$BidPricingModeEnumMap, json['pricingMode']) ??
      BidPricingMode.kg,
  totalAmountEur: (json['totalNetAmountEur'] as num?)?.toDouble(),
  totalSenderAmountEur: (json['totalSenderAmountEur'] as num?)?.toDouble(),
  promoCode: json['promoCode'] as String?,
  promoCodeId: json['promoCodeId'] as String?,
  senderAvatarUrl: json['senderAvatarUrl'] as String?,
  travelerAvatarUrl: json['travelerAvatarUrl'] as String?,
  photos:
      (json['photos'] as List<dynamic>?)
          ?.map((e) => BidPhoto.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  currency: json['currency'] as String? ?? 'EUR',
  reschedule: json['reschedule'] == null
      ? null
      : TripRescheduleInfo.fromJson(json['reschedule'] as Map<String, dynamic>),
  handoverAddress: json['handoverAddress'] == null
      ? null
      : AddressData.fromJson(json['handoverAddress'] as Map<String, dynamic>),
  deliveryAddress: json['deliveryAddress'] == null
      ? null
      : AddressData.fromJson(json['deliveryAddress'] as Map<String, dynamic>),
  supplement: json['supplement'] == null
      ? null
      : BidSupplement.fromJson(json['supplement'] as Map<String, dynamic>),
  supplementRequestAllowed: json['supplementRequestAllowed'] as bool? ?? false,
  totalSenderAmountWithSupplementEur:
      (json['totalSenderAmountWithSupplementEur'] as num?)?.toDouble(),
  totalNetAmountWithSupplementEur:
      (json['totalNetAmountWithSupplementEur'] as num?)?.toDouble(),
  amendments:
      (json['amendments'] as List<dynamic>?)
          ?.map((e) => BidAmendment.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
  amendmentAllowed: json['amendmentAllowed'] as bool? ?? false,
  totalWeightKg: (json['totalWeightKg'] as num?)?.toDouble(),
  moneyBreakdown: json['moneyBreakdown'] == null
      ? null
      : BidMoneyBreakdown.fromJson(
          json['moneyBreakdown'] as Map<String, dynamic>,
        ),
  travelerTracking: TravelerTrackingModel.fromJsonOrNull(
    json['travelerTracking'],
  ),
  departureStore: storeFromJson(json['departureStore']),
  arrivalStore: storeFromJson(json['arrivalStore']),
  declarations: json['declarations'] == null
      ? const []
      : BidDeclaration.listFromJson(json['declarations']),
  parcelValue: (json['parcelValue'] as num?)?.toDouble(),
  parcelValueCurrency: json['parcelValueCurrency'] as String?,
  highValueParcel: json['highValueParcel'] as bool? ?? false,
  parcelKind: json['parcelKind'] as String? ?? 'STANDARD',
  shopping: ShoppingView.fromJsonOrNull(json['shopping']),
);

Map<String, dynamic> _$BidModelToJson(BidModel instance) => <String, dynamic>{
  'id': instance.id,
  'announcementId': instance.announcementId,
  'senderId': instance.senderId,
  'senderName': instance.senderName,
  'senderPhoneAvailable': instance.senderPhoneAvailable,
  'contactWindowOpen': instance.contactWindowOpen,
  'senderTotalShipments': instance.senderTotalShipments,
  'senderKycVerified': instance.senderKycVerified,
  'senderIsProAccount': instance.senderIsProAccount,
  'senderGpPro': instance.senderGpPro,
  'weightKg': instance.weightKg,
  'description': instance.description,
  'contentCategory': instance.contentCategory,
  'recipientName': instance.recipientName,
  'recipientPhone': instance.recipientPhone,
  'recipientAppStatus': instance.recipientAppStatus,
  'recipientPhoneHidden': instance.recipientPhoneHidden,
  'recipientDesignatedByUsername': instance.recipientDesignatedByUsername,
  'recipientUsername': instance.recipientUsername,
  'recipientDeclined': instance.recipientDeclined,
  'recipientIsSender': instance.recipientIsSender,
  'pickupCodeRenewalNeeded': instance.pickupCodeRenewalNeeded,
  'recipientReplacementRequestedAt': instance.recipientReplacementRequestedAt
      ?.toIso8601String(),
  'status': instance.status,
  'rejectionReason': instance.rejectionReason,
  'handoverLocation': instance.handoverLocation,
  'handoverDeadline': instance.handoverDeadline?.toIso8601String(),
  'voyageurConfirmed': instance.voyageurConfirmed,
  'disclaimerSignedAt': instance.disclaimerSignedAt?.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'departureCity': instance.departureCity,
  'arrivalCity': instance.arrivalCity,
  'arrivalInstructions': instance.arrivalInstructions,
  'departureDate': instance.departureDate?.toIso8601String(),
  'departureTime': instance.departureTime,
  'departureAt': instance.departureAt?.toIso8601String(),
  'arrivalTime': instance.arrivalTime,
  'arrivalDate': instance.arrivalDate?.toIso8601String(),
  'pricePerKg': instance.pricePerKg,
  'pricePerKgSenderEur': instance.pricePerKgSenderEur,
  'trackingNumber': instance.trackingNumber,
  'trackingToken': instance.trackingToken,
  'confirmationCode': instance.confirmationCode,
  'confirmationCodePublicEnabled': instance.confirmationCodePublicEnabled,
  'travelerId': instance.travelerId,
  'travelerName': instance.travelerName,
  'travelerPhoneAvailable': instance.travelerPhoneAvailable,
  'travelerKycVerified': instance.travelerKycVerified,
  'travelerIsProAccount': instance.travelerIsProAccount,
  'travelerGpPro': instance.travelerGpPro,
  'travelerTotalTrips': instance.travelerTotalTrips,
  'travelerAverageRating': instance.travelerAverageRating,
  'senderHasRated': instance.senderHasRated,
  'travelerHasRated': instance.travelerHasRated,
  'confirmationCodeRefreshCount': instance.confirmationCodeRefreshCount,
  'confirmationCodeRefreshWindowStart': instance
      .confirmationCodeRefreshWindowStart
      ?.toIso8601String(),
  'paymentMethod': _$BidPaymentMethodEnumMap[instance.paymentMethod]!,
  'commissionStatus': _$CommissionStatusEnumMap[instance.commissionStatus],
  'cancellationNoShowStatus': instance.cancellationNoShowStatus,
  'contestationDeadline': instance.contestationDeadline?.toIso8601String(),
  'tripCancellationId': instance.tripCancellationId,
  'tripCancellationRematchStatus': instance.tripCancellationRematchStatus,
  'deliveryNoShowStatus': instance.deliveryNoShowStatus,
  'deliveryNoShowContestationDeadline': instance
      .deliveryNoShowContestationDeadline
      ?.toIso8601String(),
  'deliveryNoShowReportedByTraveler': instance.deliveryNoShowReportedByTraveler,
  'returnCode': instance.returnCode,
  'returnDeadline': instance.returnDeadline?.toIso8601String(),
  'returnedAt': instance.returnedAt?.toIso8601String(),
  'pricingMode': _$BidPricingModeEnumMap[instance.pricingMode]!,
  'totalNetAmountEur': instance.totalAmountEur,
  'totalSenderAmountEur': instance.totalSenderAmountEur,
  'promoCode': instance.promoCode,
  'promoCodeId': instance.promoCodeId,
  'senderAvatarUrl': instance.senderAvatarUrl,
  'travelerAvatarUrl': instance.travelerAvatarUrl,
  'photos': instance.photos,
  'currency': instance.currency,
  'reschedule': instance.reschedule,
  'handoverAddress': instance.handoverAddress,
  'deliveryAddress': instance.deliveryAddress,
  'supplement': instance.supplement,
  'supplementRequestAllowed': instance.supplementRequestAllowed,
  'totalSenderAmountWithSupplementEur':
      instance.totalSenderAmountWithSupplementEur,
  'totalNetAmountWithSupplementEur': instance.totalNetAmountWithSupplementEur,
  'amendments': instance.amendments,
  'amendmentAllowed': instance.amendmentAllowed,
  'totalWeightKg': instance.totalWeightKg,
  'moneyBreakdown': instance.moneyBreakdown,
  'travelerTracking': _travelerTrackingToJson(instance.travelerTracking),
  'departureStore': storeToJson(instance.departureStore),
  'arrivalStore': storeToJson(instance.arrivalStore),
  'declarations': _declarationsToJson(instance.declarations),
  'parcelValue': instance.parcelValue,
  'parcelValueCurrency': instance.parcelValueCurrency,
  'highValueParcel': instance.highValueParcel,
  'parcelKind': instance.parcelKind,
  'shopping': _shoppingToJson(instance.shopping),
};

const _$BidPaymentMethodEnumMap = {
  BidPaymentMethod.stripe: 'STRIPE',
  BidPaymentMethod.cash: 'CASH',
  BidPaymentMethod.wave: 'WAVE',
  BidPaymentMethod.orangeMoney: 'ORANGE_MONEY',
  BidPaymentMethod.mobileMoney: 'MOBILE_MONEY',
};

const _$CommissionStatusEnumMap = {
  CommissionStatus.pending: 'PENDING',
  CommissionStatus.requires3ds: 'REQUIRES_3DS',
  CommissionStatus.charged: 'CHARGED',
  CommissionStatus.failed: 'FAILED',
  CommissionStatus.refunded: 'REFUNDED',
  CommissionStatus.refundFailed: 'REFUND_FAILED',
};

const _$BidPricingModeEnumMap = {
  BidPricingMode.kg: 'KG',
  BidPricingMode.grid: 'GRID',
  BidPricingMode.mixed: 'MIXED',
};
