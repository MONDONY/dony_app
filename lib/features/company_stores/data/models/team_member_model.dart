import 'package:json_annotation/json_annotation.dart';

part 'team_member_model.g.dart';

/// Une ligne de l'équipe côté société (`CompanyMemberResponse`).
/// `role` : `TRAVELER` ou `STOREKEEPER` ; un back sans magasiniers n'envoie
/// pas `role`, c'est alors un voyageur.
@JsonSerializable()
class TeamMemberModel {
  const TeamMemberModel({
    required this.id,
    this.memberId = '',
    this.username = '',
    this.firstName = '',
    this.status = 'INVITED',
    this.invitedAt,
    this.respondedAt,
    this.role = 'TRAVELER',
    this.storeId,
    this.storeName,
  });

  factory TeamMemberModel.fromJson(Map<String, dynamic> json) =>
      _$TeamMemberModelFromJson(json);

  /// Identifiant du lien d'équipe (`linkId` des routes).
  final String id;
  @JsonKey(defaultValue: '')
  final String memberId;
  @JsonKey(defaultValue: '')
  final String username;
  @JsonKey(defaultValue: '')
  final String firstName;
  @JsonKey(defaultValue: 'INVITED')
  final String status;
  final DateTime? invitedAt;
  final DateTime? respondedAt;
  @JsonKey(defaultValue: 'TRAVELER')
  final String role;
  final String? storeId;
  final String? storeName;

  bool get isStorekeeper => role == 'STOREKEEPER';

  /// A accepté un lien d'invitation : attend la confirmation de la société.
  bool get isPendingConfirmation => status == 'PENDING_CONFIRMATION';

  /// Invité par pseudo, n'a pas encore répondu.
  bool get isInvited => status == 'INVITED';

  TeamMemberModel copyWith({
    String? status,
    String? storeId,
    String? storeName,
  }) => TeamMemberModel(
    id: id,
    memberId: memberId,
    username: username,
    firstName: firstName,
    status: status ?? this.status,
    invitedAt: invitedAt,
    respondedAt: respondedAt,
    role: role,
    storeId: storeId ?? this.storeId,
    storeName: storeName ?? this.storeName,
  );

  Map<String, dynamic> toJson() => _$TeamMemberModelToJson(this);
}

/// Une appartenance acceptée de l'utilisateur (`MembershipResponse`).
@JsonSerializable()
class MembershipModel {
  const MembershipModel({
    required this.linkId,
    this.companyId = '',
    this.companyName = '',
    this.role = 'TRAVELER',
    this.storeId,
    this.storeName,
  });

  factory MembershipModel.fromJson(Map<String, dynamic> json) =>
      _$MembershipModelFromJson(json);

  final String linkId;
  @JsonKey(defaultValue: '')
  final String companyId;
  @JsonKey(defaultValue: '')
  final String companyName;
  @JsonKey(defaultValue: 'TRAVELER')
  final String role;
  final String? storeId;
  final String? storeName;

  bool get isStorekeeper => role == 'STOREKEEPER';

  Map<String, dynamic> toJson() => _$MembershipModelToJson(this);
}
