import 'package:dony/core/network/api_client.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';

List<Map<String, dynamic>> _maps(Object? data) =>
    (data as List? ?? const []).cast<Map<String, dynamic>>();

/// Routes `/company/stores`, `/company/members`, `/company/invite-links` et
/// `/me/memberships` du back, et le voyageur d'un trajet
/// (`/announcements/{id}/carrier`). Aucune logique : les erreurs remontent en
/// `DioException`, le dépôt s'en charge.
class CompanyStoresDatasource {
  CompanyStoresDatasource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<StoreModel>> listStores() async {
    final r = await _apiClient.dio.get('/company/stores');
    return _maps(r.data).map(StoreModel.fromJson).toList();
  }

  Future<StoreModel> createStore(StoreRequest request) async {
    final r = await _apiClient.dio.post(
      '/company/stores',
      data: request.toJson(),
    );
    return StoreModel.fromJson(r.data as Map<String, dynamic>);
  }

  Future<StoreModel> updateStore(String id, StoreRequest request) async {
    final r = await _apiClient.dio.put(
      '/company/stores/$id',
      data: request.toJson(),
    );
    return StoreModel.fromJson(r.data as Map<String, dynamic>);
  }

  Future<void> archiveStore(String id) async {
    await _apiClient.dio.post('/company/stores/$id/archive');
  }

  Future<List<TeamMemberModel>> listMembers() async {
    final r = await _apiClient.dio.get('/company/members');
    return _maps(r.data).map(TeamMemberModel.fromJson).toList();
  }

  Future<TeamMemberModel> inviteMember({
    required String username,
    required String role,
    String? storeId,
  }) async {
    final r = await _apiClient.dio.post(
      '/company/members',
      data: {'username': username, 'role': role, 'storeId': ?storeId},
    );
    return TeamMemberModel.fromJson(r.data as Map<String, dynamic>);
  }

  Future<TeamMemberModel> changeMemberStore(
    String linkId,
    String storeId,
  ) async {
    final r = await _apiClient.dio.put(
      '/company/members/$linkId/store',
      data: {'storeId': storeId},
    );
    return TeamMemberModel.fromJson(r.data as Map<String, dynamic>);
  }

  Future<void> confirmMember(String linkId) async {
    await _apiClient.dio.post('/company/members/$linkId/confirm');
  }

  Future<void> rejectMember(String linkId) async {
    await _apiClient.dio.post('/company/members/$linkId/reject');
  }

  Future<void> removeMember(String linkId) async {
    await _apiClient.dio.delete('/company/members/$linkId');
  }

  Future<MemberActivityPage> memberActivity(String linkId, int page) async {
    final r = await _apiClient.dio.get(
      '/company/members/$linkId/activity',
      queryParameters: {'page': page},
    );
    return MemberActivityPage.fromJson(r.data as Map<String, dynamic>);
  }

  Future<InviteLinkModel> createInviteLink({
    required String role,
    String? storeId,
  }) async {
    final r = await _apiClient.dio.post(
      '/company/invite-links',
      data: {'role': role, 'storeId': ?storeId},
    );
    return InviteLinkModel.fromJson(r.data as Map<String, dynamic>);
  }

  Future<List<ActiveInviteLinkModel>> listInviteLinks() async {
    final r = await _apiClient.dio.get('/company/invite-links');
    return _maps(r.data).map(ActiveInviteLinkModel.fromJson).toList();
  }

  Future<void> revokeInviteLink(String linkId) async {
    await _apiClient.dio.post('/company/invite-links/$linkId/revoke');
  }

  Future<InvitePreviewModel> previewInvite(String token) async {
    final r = await _apiClient.dio.get('/company/invite-links/by-token/$token');
    return InvitePreviewModel.fromJson(r.data as Map<String, dynamic>);
  }

  Future<void> acceptInvite(String token) async {
    await _apiClient.dio.post('/company/invite-links/by-token/$token/accept');
  }

  /// Refus par la personne invitée : 204, idempotent (le lien ne sert plus).
  Future<void> refuseInvite(String token) async {
    await _apiClient.dio.post('/company/invite-links/by-token/$token/refuse');
  }

  Future<List<MembershipModel>> myMemberships() async {
    final r = await _apiClient.dio.get('/me/memberships');
    return _maps(r.data).map(MembershipModel.fromJson).toList();
  }

  /// Invitations par pseudo reçues, encore sans réponse.
  Future<List<CompanyInvitationModel>> listInvitations() async {
    final r = await _apiClient.dio.get('/company/invitations');
    return _maps(r.data).map(CompanyInvitationModel.fromJson).toList();
  }

  Future<void> acceptInvitation(String linkId) async {
    await _apiClient.dio.post('/company/invitations/$linkId/accept');
  }

  Future<void> refuseInvitation(String linkId) async {
    await _apiClient.dio.post('/company/invitations/$linkId/refuse');
  }

  /// « Voyageur du trajet » : associe, change ou retire (`carrierId` nul,
  /// envoyé tel quel) la personne qui transporte les colis du trajet.
  Future<void> assignCarrier(String announcementId, String? carrierId) async {
    await _apiClient.dio.put(
      '/announcements/$announcementId/carrier',
      data: {'carrierId': carrierId},
    );
  }
}
