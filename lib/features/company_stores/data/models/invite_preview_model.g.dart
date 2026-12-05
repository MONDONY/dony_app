// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_preview_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InvitePreviewModel _$InvitePreviewModelFromJson(Map<String, dynamic> json) =>
    InvitePreviewModel(
      companyName: json['companyName'] as String? ?? '',
      role: json['role'] as String? ?? 'TRAVELER',
      storeName: json['storeName'] as String?,
    );

Map<String, dynamic> _$InvitePreviewModelToJson(InvitePreviewModel instance) =>
    <String, dynamic>{
      'companyName': instance.companyName,
      'role': instance.role,
      'storeName': instance.storeName,
    };
