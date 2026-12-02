import 'package:dio/dio.dart';
import 'package:dony/features/company_stores/data/datasources/company_stores_datasource.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/models/company_invitation_model.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/invite_preview_model.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';

/// Magasins, équipe et liens d'invitation d'une société.
///
/// Fonction absente ([StoresUnavailableException]) : un back sans la fonction
/// répond 404 sans code ou `not-found` (route inconnue) sur toute route. Un
/// back avec la fonction éteinte répond 404 `store-not-found` ; ce code vaut
/// aussi pour un magasin précis inconnu ou archivé, donc il ne signifie
/// « absente » que sur les routes sans magasin précis (liste, création d'un
/// magasin, liens actifs, lien voyageur). Ailleurs il reste une erreur
/// ordinaire, affichée par le catalogue d'erreurs.
class CompanyStoresRepository {
  CompanyStoresRepository(this._datasource);

  final CompanyStoresDatasource _datasource;

  Future<List<StoreModel>> listStores() =>
      _call(_datasource.listStores, storeNotFoundIsAbsent: true);

  Future<StoreModel> createStore(StoreRequest request) => _call(
    () => _datasource.createStore(request),
    storeNotFoundIsAbsent: true,
  );

  Future<StoreModel> updateStore(String id, StoreRequest request) =>
      _call(() => _datasource.updateStore(id, request));

  Future<void> archiveStore(String id) =>
      _call(() => _datasource.archiveStore(id));

  Future<List<TeamMemberModel>> listMembers() => _call(_datasource.listMembers);

  Future<TeamMemberModel> inviteMember({
    required String username,
    required String role,
    String? storeId,
  }) => _call(
    () => _datasource.inviteMember(
      username: username,
      role: role,
      storeId: storeId,
    ),
  );

  Future<TeamMemberModel> changeMemberStore(String linkId, String storeId) =>
      _call(() => _datasource.changeMemberStore(linkId, storeId));

  Future<void> confirmMember(String linkId) =>
      _call(() => _datasource.confirmMember(linkId));

  Future<void> rejectMember(String linkId) =>
      _call(() => _datasource.rejectMember(linkId));

  Future<void> removeMember(String linkId) =>
      _call(() => _datasource.removeMember(linkId));

  Future<MemberActivityPage> memberActivity(String linkId, int page) =>
      _call(() => _datasource.memberActivity(linkId, page));

  Future<InviteLinkModel> createInviteLink({
    required String role,
    String? storeId,
  }) => _call(
    () => _datasource.createInviteLink(role: role, storeId: storeId),
    storeNotFoundIsAbsent: storeId == null,
  );

  Future<List<ActiveInviteLinkModel>> listInviteLinks() =>
      _call(_datasource.listInviteLinks, storeNotFoundIsAbsent: true);

  Future<void> revokeInviteLink(String linkId) =>
      _call(() => _datasource.revokeInviteLink(linkId));

  Future<InvitePreviewModel> previewInvite(String token) =>
      _call(() => _datasource.previewInvite(token));

  Future<void> acceptInvite(String token) =>
      _call(() => _datasource.acceptInvite(token));

  /// « Refuser » un lien. Route sans magasin précis : un ancien back (404
  /// sans code) comme des magasins éteints (404 `store-not-found`) donnent
  /// [StoresUnavailableException].
  Future<void> refuseInvite(String token) =>
      _call(() => _datasource.refuseInvite(token), storeNotFoundIsAbsent: true);

  Future<List<MembershipModel>> myMemberships() =>
      _call(_datasource.myMemberships);

  /// Invitations par pseudo reçues. Route absente (back ancien) :
  /// [StoresUnavailableException], la bannière de Moi ne s'affiche pas.
  Future<List<CompanyInvitationModel>> listInvitations() =>
      _call(_datasource.listInvitations);

  Future<void> acceptInvitation(String linkId) =>
      _call(() => _datasource.acceptInvitation(linkId));

  Future<void> refuseInvitation(String linkId) =>
      _call(() => _datasource.refuseInvitation(linkId));

  /// Personnes qui peuvent être « Voyageur du trajet » : membres voyageurs
  /// acceptés de l'équipe, dans l'ordre du back.
  Future<List<CarrierCandidateModel>> listCarrierCandidates() async {
    final members = await listMembers();
    return [
      for (final member in members) ?CarrierCandidateModel.fromMember(member),
    ];
  }

  /// Associe ([carrierId]) ou retire (`null`) le voyageur du trajet
  /// [announcementId].
  Future<void> assignCarrier(String announcementId, String? carrierId) =>
      _call(() => _datasource.assignCarrier(announcementId, carrierId));

  Future<T> _call<T>(
    Future<T> Function() call, {
    bool storeNotFoundIsAbsent = false,
  }) => guardFeature(call, storeNotFoundIsAbsent: storeNotFoundIsAbsent);

  /// Traduit un 404 « fonction absente » en [StoresUnavailableException],
  /// même règle pour tous les dépôts des magasins (`store_work` compris) :
  /// route inconnue (code absent ou `not-found`) toujours, `store-not-found`
  /// seulement si [storeNotFoundIsAbsent].
  static Future<T> guardFeature<T>(
    Future<T> Function() call, {
    bool storeNotFoundIsAbsent = false,
  }) async {
    try {
      return await call();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        final code = _problemCode(e.response?.data);
        // Route inconnue du back (code absent ou `not-found`) : fonction absente.
        final routeAbsent = code == null || code == 'not-found';
        if (routeAbsent ||
            (storeNotFoundIsAbsent && code == 'store-not-found')) {
          throw const StoresUnavailableException(status: 404);
        }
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
