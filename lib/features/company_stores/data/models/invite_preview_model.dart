import 'package:json_annotation/json_annotation.dart';

part 'invite_preview_model.g.dart';

/// Aperçu d'un lien d'invitation valide (`InviteLinkPreview`). Sans téléphone.
@JsonSerializable()
class InvitePreviewModel {
  const InvitePreviewModel({
    this.companyName = '',
    this.role = 'TRAVELER',
    this.storeName,
  });

  factory InvitePreviewModel.fromJson(Map<String, dynamic> json) =>
      _$InvitePreviewModelFromJson(json);

  @JsonKey(defaultValue: '')
  final String companyName;
  @JsonKey(defaultValue: 'TRAVELER')
  final String role;
  final String? storeName;

  bool get isStorekeeper => role == 'STOREKEEPER';

  Map<String, dynamic> toJson() => _$InvitePreviewModelToJson(this);
}
