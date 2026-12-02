// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StoreModel _$StoreModelFromJson(Map<String, dynamic> json) => StoreModel(
  id: json['id'] as String,
  name: json['name'] as String,
  addressLabel: json['addressLabel'] as String? ?? '',
  city: json['city'] as String? ?? '',
  country: json['country'] as String? ?? '',
  lat: (json['lat'] as num?)?.toDouble() ?? 0,
  lng: (json['lng'] as num?)?.toDouble() ?? 0,
  timezone: json['timezone'] as String? ?? 'UTC',
  openingHours: json['openingHours'] == null
      ? const StoreHoursModel()
      : _hoursFromJson(json['openingHours']),
  openNow: json['openNow'] as bool? ?? false,
  nextChangeLabel: json['nextChangeLabel'] as String?,
  phoneE164: json['phoneE164'] as String?,
  status: json['status'] as String? ?? 'ACTIVE',
  storekeeperCount: (json['storekeeperCount'] as num?)?.toInt(),
);

Map<String, dynamic> _$StoreModelToJson(StoreModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'addressLabel': instance.addressLabel,
      'city': instance.city,
      'country': instance.country,
      'lat': instance.lat,
      'lng': instance.lng,
      'timezone': instance.timezone,
      'openingHours': _hoursToJson(instance.openingHours),
      'openNow': instance.openNow,
      'nextChangeLabel': instance.nextChangeLabel,
      'phoneE164': instance.phoneE164,
      'status': instance.status,
      'storekeeperCount': instance.storekeeperCount,
    };
