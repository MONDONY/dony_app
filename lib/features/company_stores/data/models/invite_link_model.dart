import 'package:json_annotation/json_annotation.dart';

part 'invite_link_model.g.dart';

/// Lien d'invitation tout juste créé (`InviteLinkResponse`). L'URL porte le
/// jeton, rendu une seule fois : elle ne doit jamais finir dans un journal.
@JsonSerializable()
class InviteLinkModel {
  const InviteLinkModel({
    required this.url,
    required this.linkId,
    this.expiresAt,
  });

  factory InviteLinkModel.fromJson(Map<String, dynamic> json) =>
      _$InviteLinkModelFromJson(json);

  final String url;
  final String linkId;
  final DateTime? expiresAt;

  Map<String, dynamic> toJson() => _$InviteLinkModelToJson(this);

  @override
  String toString() =>
      'InviteLinkModel(linkId: $linkId, expiresAt: $expiresAt)';
}

/// Un lien actif de la liste (`ActiveInviteLinkResponse`) : jamais d'URL.
@JsonSerializable()
class ActiveInviteLinkModel {
  const ActiveInviteLinkModel({
    required this.id,
    this.role = 'TRAVELER',
    this.storeId,
    this.storeName,
    this.createdAt,
    this.expiresAt,
  });

  factory ActiveInviteLinkModel.fromJson(Map<String, dynamic> json) =>
      _$ActiveInviteLinkModelFromJson(json);

  final String id;
  @JsonKey(defaultValue: 'TRAVELER')
  final String role;
  final String? storeId;
  final String? storeName;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  Map<String, dynamic> toJson() => _$ActiveInviteLinkModelToJson(this);
}
