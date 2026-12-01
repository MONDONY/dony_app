import 'package:dio/dio.dart';
import 'package:dony/features/company_stores/data/datasources/company_stores_datasource.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';

/// Magasins, équipe et liens d'invitation d'une société.
///
/// Le back répond 404 `store-not-found` à TOUTE route des magasins quand la
/// fonction est éteinte, mais aussi à une route qui vise un magasin précis
/// inconnu ou archivé. Seules les routes sans magasin précis (liste, création
/// d'un magasin, liens actifs, lien voyageur) lisent donc ce 404 comme « fonction
/// absente » ([StoresUnavailableException]). Sur les autres, il reste une
/// erreur ordinaire, que les écrans affichent par le catalogue d'erreurs.
class CompanyStoresRepository {
  CompanyStoresRepository(this._datasource);

  final CompanyStoresDatasource _datasource;

  Future<List<StoreModel>> listStores() => _probe(_datasource.listStores);

  Future<StoreModel> createStore(StoreRequest request) =>
      _probe(() => _datasource.createStore(request));

  Future<StoreModel> updateStore(String id, StoreRequest request) =>
      _datasource.updateStore(id, request);

  Future<void> archiveStore(String id) => _datasource.archiveStore(id);

  Future<List<TeamMemberModel>> listMembers() => _datasource.listMembers();

  Future<TeamMemberModel> inviteMember({
    required String username,
    required String role,
    String? storeId,
  }) => _datasource.inviteMember(
    username: username,
    role: role,
    storeId: storeId,
  );

  Future<TeamMemberModel> changeMemberStore(String linkId, String storeId) =>
      _datasource.changeMemberStore(linkId, storeId);

  Future<void> confirmMember(String linkId) =>
      _datasource.confirmMember(linkId);

  Future<void> rejectMember(String linkId) => _datasource.rejectMember(linkId);

  Future<void> removeMember(String linkId) => _datasource.removeMember(linkId);

  Future<MemberActivityPage> memberActivity(String linkId, int page) =>
      _datasource.memberActivity(linkId, page);

  Future<InviteLinkModel> createInviteLink({
    required String role,
    String? storeId,
  }) {
    Future<InviteLinkModel> call() =>
        _datasource.createInviteLink(role: role, storeId: storeId);
    return storeId == null ? _probe(call) : call();
  }

  Future<List<ActiveInviteLinkModel>> listInviteLinks() =>
      _probe(_datasource.listInviteLinks);

  Future<void> revokeInviteLink(String linkId) =>
      _datasource.revokeInviteLink(linkId);

  Future<InvitePreviewModel> previewInvite(String token) =>
      _datasource.previewInvite(token);

  Future<void> acceptInvite(String token) => _datasource.acceptInvite(token);

  Future<List<MembershipModel>> myMemberships() => _datasource.myMemberships();

  Future<T> _probe<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 &&
          _problemCode(e.response?.data) == 'store-not-found') {
        throw StoresUnavailableException(status: status);
      }
      rethrow;
    }
  }

  /// `code` (champ d'extension du ProblemDetail), sinon dernier segment du
  /// `type` RFC 7807.
  static String? _problemCode(Object? data) {
    if (data is! Map) return null;
    final code = data['code'];
    if (code is String && code.isNotEmpty) return code;
    final type = data['type'];
    if (type is String && type.isNotEmpty) {
      final segment = type.split('/').last;
      if (segment.isNotEmpty) return segment;
    }
    return null;
  }
}
