// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'announcement_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TravelerProfile _$TravelerProfileFromJson(Map<String, dynamic> json) =>
    TravelerProfile(
      id: json['id'] as String,
      displayName: json['displayName'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      averageRating: (json['averageRating'] as num?)?.toDouble(),
      totalTrips: (json['totalTrips'] as num?)?.toInt(),
      gpPro: json['gpPro'] as bool? ?? false,
      isProAccount: json['isProAccount'] as bool? ?? false,
      kycVerified: json['kycVerified'] as bool? ?? false,
      avatarUrl: json['avatarUrl'] as String?,
      acceptsUnverified: json['acceptsUnverified'] as bool? ?? false,
      travelerStatus: TravelerStatus.parse(json['travelerStatus'] as String?),
      businessName: json['businessName'] as String?,
      businessRegistrationNumber: json['businessRegistrationNumber'] as String?,
      businessCountry: json['businessCountry'] as String?,
    );

Map<String, dynamic> _$TravelerProfileToJson(TravelerProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'displayName': instance.displayName,
      'phoneNumber': instance.phoneNumber,
      'averageRating': instance.averageRating,
      'totalTrips': instance.totalTrips,
      'gpPro': instance.gpPro,
      'isProAccount': instance.isProAccount,
      'kycVerified': instance.kycVerified,
      'avatarUrl': instance.avatarUrl,
      'acceptsUnverified': instance.acceptsUnverified,
      'travelerStatus': travelerStatusToJson(instance.travelerStatus),
      'businessName': instance.businessName,
      'businessRegistrationNumber': instance.businessRegistrationNumber,
      'businessCountry': instance.businessCountry,
    };

AnnouncementModel _$AnnouncementModelFromJson(
  Map<String, dynamic> json,
) => AnnouncementModel(
  id: json['id'] as String,
  travelerId: json['travelerId'] as String,
  departureCity: json['departureCity'] as String,
  arrivalCity: json['arrivalCity'] as String,
  departureCountryCode: json['departureCountryCode'] as String?,
  arrivalCountryCode: json['arrivalCountryCode'] as String?,
  departureFlag: json['departureFlag'] as String?,
  arrivalFlag: json['arrivalFlag'] as String?,
  departureDate: DateTime.parse(json['departureDate'] as String),
  departureTime: json['departureTime'] as String?,
  arrivalTime: json['arrivalTime'] as String?,
  arrivalDate: json['arrivalDate'] == null
      ? null
      : DateTime.parse(json['arrivalDate'] as String),
  pickupAddress: json['pickupAddress'] == null
      ? null
      : AddressData.fromJson(json['pickupAddress'] as Map<String, dynamic>),
  deliveryAddress: json['deliveryAddress'] == null
      ? null
      : AddressData.fromJson(json['deliveryAddress'] as Map<String, dynamic>),
  availableKg: (json['availableKg'] as num).toDouble(),
  totalKg: (json['totalKg'] as num).toDouble(),
  pricePerKg: (json['pricePerKg'] as num?)?.toDouble(),
  pricePerKgDisplay: (json['pricePerKgDisplay'] as num?)?.toDouble(),
  transportMode: transportModeFromWire(json['transportMode'] as String?),
  stops: tripStopsFromWire(json['stopsCount']),
  status: json['status'] as String,
  bidsCount: (json['bidsCount'] as num?)?.toInt(),
  uniqueViewerCount: (json['uniqueViewerCount'] as num?)?.toInt(),
  pendingBidCount: (json['pendingBidCount'] as num?)?.toInt() ?? 0,
  confirmedParcelCount: (json['confirmedParcelCount'] as num?)?.toInt() ?? 0,
  externalParcelCount: (json['externalParcelCount'] as num?)?.toInt(),
  externalParcelKg: (json['externalParcelKg'] as num?)?.toDouble(),
  traveler: json['traveler'] == null
      ? null
      : TravelerProfile.fromJson(json['traveler'] as Map<String, dynamic>),
  description: json['description'] as String?,
  arrivalInstructions: json['arrivalInstructions'] as String?,
  remainingReschedules: (json['remainingReschedules'] as num?)?.toInt(),
  acceptedContentTypes: (json['acceptedContentTypes'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  refusedTypes: (json['refusedTypes'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  acceptedPaymentMethods: json['acceptedPaymentMethods'] == null
      ? const {BidPaymentMethod.stripe}
      : acceptedPaymentMethodsFromJson(json['acceptedPaymentMethods']),
  acceptedMobileMoneyNetworks: json['acceptedMobileMoneyNetworks'] == null
      ? const []
      : mobileMoneyNetworksFromJson(json['acceptedMobileMoneyNetworks']),
  capacityUnit: json['capacityUnit'] as String?,
  pricingMode: json['pricingMode'] as String? ?? 'KG',
  priceGridItems: json['priceGridItems'] == null
      ? const []
      : _gridItemsFromJson(json['priceGridItems'] as List?),
  reservedKg: (json['reservedKg'] as num?)?.toDouble() ?? 0,
  surplusPublished: json['surplusPublished'] as bool? ?? false,
  handoverDeadline: json['handoverDeadline'] == null
      ? null
      : DateTime.parse(json['handoverDeadline'] as String),
  isFavorite: json['isFavorite'] as bool? ?? false,
  likeCount: json['likeCount'] == null
      ? 0
      : _likeCountFromJson(json['likeCount']),
  likedByMe: json['likedByMe'] as bool? ?? false,
  urgent: json['urgent'] as bool?,
  currency: json['currency'] as String? ?? 'EUR',
  negotiable: json['negotiable'] as bool? ?? false,
  convertedPricePerKg: (json['convertedPricePerKg'] as num?)?.toDouble(),
  convertedCurrency: json['convertedCurrency'] as String?,
  pricePerKgDisplayConverted: (json['pricePerKgDisplayConverted'] as num?)
      ?.toDouble(),
  tripGroupId: json['tripGroupId'] as String?,
  tripLegIndex: (json['tripLegIndex'] as num?)?.toInt(),
  tripLegCount: (json['tripLegCount'] as num?)?.toInt(),
  seriesId: json['seriesId'] as String?,
  currencyEditable: json['currencyEditable'] as bool?,
  departureTimezone: json['departureTimezone'] as String?,
  trackingActive: json['trackingActive'] as bool? ?? false,
  hidden: json['hidden'] as bool? ?? false,
  parcelsSummary: TripParcelsSummary.fromJsonOrNull(json['parcelsSummary']),
  otherDates: json['otherDates'] == null
      ? const []
      : seriesDatesFromJson(json['otherDates']),
  departureStore: storeFromJson(json['departureStore']),
  arrivalStore: storeFromJson(json['arrivalStore']),
  carrier: _carrierFromJson(json['carrier']),
  carrierState: json['carrierState'] as String?,
);

Map<String, dynamic> _$AnnouncementModelToJson(AnnouncementModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'travelerId': instance.travelerId,
      'departureCity': instance.departureCity,
      'arrivalCity': instance.arrivalCity,
      'departureCountryCode': instance.departureCountryCode,
      'arrivalCountryCode': instance.arrivalCountryCode,
      'departureFlag': instance.departureFlag,
      'arrivalFlag': instance.arrivalFlag,
      'departureDate': instance.departureDate.toIso8601String(),
      'departureTime': instance.departureTime,
      'arrivalTime': instance.arrivalTime,
      'arrivalDate': instance.arrivalDate?.toIso8601String(),
      'pickupAddress': instance.pickupAddress,
      'deliveryAddress': instance.deliveryAddress,
      'availableKg': instance.availableKg,
      'totalKg': instance.totalKg,
      'pricePerKg': instance.pricePerKg,
      'pricePerKgDisplay': instance.pricePerKgDisplay,
      'transportMode': _transportModeToWireOrNull(instance.transportMode),
      'stopsCount': tripStopsToWire(instance.stops),
      'status': instance.status,
      'bidsCount': instance.bidsCount,
      'uniqueViewerCount': instance.uniqueViewerCount,
      'pendingBidCount': instance.pendingBidCount,
      'confirmedParcelCount': instance.confirmedParcelCount,
      'externalParcelCount': instance.externalParcelCount,
      'externalParcelKg': instance.externalParcelKg,
      'traveler': instance.traveler,
      'description': instance.description,
      'arrivalInstructions': instance.arrivalInstructions,
      'remainingReschedules': instance.remainingReschedules,
      'acceptedContentTypes': instance.acceptedContentTypes,
      'refusedTypes': instance.refusedTypes,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'acceptedPaymentMethods': instance.acceptedPaymentMethods
          .map((e) => _$BidPaymentMethodEnumMap[e]!)
          .toList(),
      'acceptedMobileMoneyNetworks': mobileMoneyNetworksToJson(
        instance.acceptedMobileMoneyNetworks,
      ),
      'capacityUnit': instance.capacityUnit,
      'pricingMode': instance.pricingMode,
      'priceGridItems': _gridItemsToJson(instance.priceGridItems),
      'reservedKg': instance.reservedKg,
      'surplusPublished': instance.surplusPublished,
      'handoverDeadline': instance.handoverDeadline?.toIso8601String(),
      'isFavorite': instance.isFavorite,
      'likeCount': instance.likeCount,
      'likedByMe': instance.likedByMe,
      'urgent': instance.urgent,
      'currency': instance.currency,
      'negotiable': instance.negotiable,
      'convertedPricePerKg': instance.convertedPricePerKg,
      'convertedCurrency': instance.convertedCurrency,
      'pricePerKgDisplayConverted': instance.pricePerKgDisplayConverted,
      'tripGroupId': instance.tripGroupId,
      'tripLegIndex': instance.tripLegIndex,
      'tripLegCount': instance.tripLegCount,
      'seriesId': instance.seriesId,
      'currencyEditable': instance.currencyEditable,
      'departureTimezone': instance.departureTimezone,
      'trackingActive': instance.trackingActive,
      'hidden': instance.hidden,
      'parcelsSummary': _parcelsSummaryToJson(instance.parcelsSummary),
      'otherDates': seriesDatesToJson(instance.otherDates),
      'departureStore': storeToJson(instance.departureStore),
      'arrivalStore': storeToJson(instance.arrivalStore),
      'carrier': _carrierToJson(instance.carrier),
      'carrierState': instance.carrierState,
    };

const _$BidPaymentMethodEnumMap = {
  BidPaymentMethod.stripe: 'STRIPE',
  BidPaymentMethod.cash: 'CASH',
  BidPaymentMethod.wave: 'WAVE',
  BidPaymentMethod.orangeMoney: 'ORANGE_MONEY',
  BidPaymentMethod.mobileMoney: 'MOBILE_MONEY',
};
