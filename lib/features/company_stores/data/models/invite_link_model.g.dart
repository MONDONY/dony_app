// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_link_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InviteLinkModel _$InviteLinkModelFromJson(Map<String, dynamic> json) =>
    InviteLinkModel(
      url: json['url'] as String,
      linkId: json['linkId'] as String,
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
    );

Map<String, dynamic> _$InviteLinkModelToJson(InviteLinkModel instance) =>
    <String, dynamic>{
      'url': instance.url,
      'linkId': instance.linkId,
      'expiresAt': instance.expiresAt?.toIso8601String(),
    };

ActiveInviteLinkModel _$ActiveInviteLinkModelFromJson(
  Map<String, dynamic> json,
) => ActiveInviteLinkModel(
  id: json['id'] as String,
  role: json['role'] as String? ?? 'TRAVELER',
  storeId: json['storeId'] as String?,
  storeName: json['storeName'] as String?,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  expiresAt: json['expiresAt'] == null
      ? null
      : DateTime.parse(json['expiresAt'] as String),
);

Map<String, dynamic> _$ActiveInviteLinkModelToJson(
  ActiveInviteLinkModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'role': instance.role,
  'storeId': instance.storeId,
  'storeName': instance.storeName,
  'createdAt': instance.createdAt?.toIso8601String(),
  'expiresAt': instance.expiresAt?.toIso8601String(),
};
