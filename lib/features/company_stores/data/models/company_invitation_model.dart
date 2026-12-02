import 'package:equatable/equatable.dart';

/// Invitation par pseudo reçue (`InvitationResponse` de `GET
/// /company/invitations`). Un back ancien n'envoie ni `role` ni `storeName` :
/// l'invitation vaut alors pour un voyageur.
class CompanyInvitationModel extends Equatable {
  const CompanyInvitationModel({
    required this.linkId,
    this.companyId = '',
    this.companyName = '',
    this.role = 'TRAVELER',
    this.storeName,
  });

  factory CompanyInvitationModel.fromJson(Map<String, dynamic> json) {
    String text(String key) => json[key] is String ? json[key] as String : '';
    final role = text('role');
    final store = text('storeName').trim();
    return CompanyInvitationModel(
      linkId: text('id'),
      companyId: text('companyId'),
      companyName: text('companyName').trim(),
      role: role.isEmpty ? 'TRAVELER' : role,
      storeName: store.isEmpty ? null : store,
    );
  }

  /// Identifiant du lien d'équipe (`id` du back), utilisé pour répondre.
  final String linkId;
  final String companyId;
  final String companyName;
  final String role;
  final String? storeName;

  bool get isStorekeeper => role == 'STOREKEEPER';

  @override
  List<Object?> get props => [linkId, companyId, companyName, role, storeName];
}
