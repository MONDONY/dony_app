// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_activity_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberActivityModel _$MemberActivityModelFromJson(Map<String, dynamic> json) =>
    MemberActivityModel(
      bidId: json['bidId'] as String,
      trackingNumber: json['trackingNumber'] as String? ?? '',
      step: json['step'] as String? ?? '',
      stepLabel: json['stepLabel'] as String? ?? '',
      scannedAt: json['scannedAt'] == null
          ? null
          : DateTime.parse(json['scannedAt'] as String),
      storeName: json['storeName'] as String?,
    );

Map<String, dynamic> _$MemberActivityModelToJson(
  MemberActivityModel instance,
) => <String, dynamic>{
  'bidId': instance.bidId,
  'trackingNumber': instance.trackingNumber,
  'step': instance.step,
  'stepLabel': instance.stepLabel,
  'scannedAt': instance.scannedAt?.toIso8601String(),
  'storeName': instance.storeName,
};
