// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'team_member_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TeamMemberModel _$TeamMemberModelFromJson(Map<String, dynamic> json) =>
    TeamMemberModel(
      id: json['id'] as String,
      memberId: json['memberId'] as String? ?? '',
      username: json['username'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      status: json['status'] as String? ?? 'INVITED',
      invitedAt: json['invitedAt'] == null
          ? null
          : DateTime.parse(json['invitedAt'] as String),
      respondedAt: json['respondedAt'] == null
          ? null
          : DateTime.parse(json['respondedAt'] as String),
      role: json['role'] as String? ?? 'TRAVELER',
      storeId: json['storeId'] as String?,
      storeName: json['storeName'] as String?,
    );

Map<String, dynamic> _$TeamMemberModelToJson(TeamMemberModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'memberId': instance.memberId,
      'username': instance.username,
      'firstName': instance.firstName,
      'status': instance.status,
      'invitedAt': instance.invitedAt?.toIso8601String(),
      'respondedAt': instance.respondedAt?.toIso8601String(),
      'role': instance.role,
      'storeId': instance.storeId,
      'storeName': instance.storeName,
    };

MembershipModel _$MembershipModelFromJson(Map<String, dynamic> json) =>
    MembershipModel(
      linkId: json['linkId'] as String,
      companyId: json['companyId'] as String? ?? '',
      companyName: json['companyName'] as String? ?? '',
      role: json['role'] as String? ?? 'TRAVELER',
      storeId: json['storeId'] as String?,
      storeName: json['storeName'] as String?,
    );

Map<String, dynamic> _$MembershipModelToJson(MembershipModel instance) =>
    <String, dynamic>{
      'linkId': instance.linkId,
      'companyId': instance.companyId,
      'companyName': instance.companyName,
      'role': instance.role,
      'storeId': instance.storeId,
      'storeName': instance.storeName,
    };
