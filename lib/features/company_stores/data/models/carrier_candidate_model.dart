import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:equatable/equatable.dart';

/// Une personne qui peut être « Voyageur du trajet » : membre voyageur de
/// l'équipe, accepté. Lu dans `GET /company/members` ; le back ne donne ni
/// l'état de la vérification d'identité ni les trajets de la semaine : il
/// refuse lui-même un voyageur non vérifié (`carrier-kyc-required`) ou à son
/// plafond (`weekly-limit-reached`). Jamais de téléphone.
class CarrierCandidateModel extends Equatable {
  const CarrierCandidateModel({
    required this.id,
    required this.name,
    this.username = '',
  });

  /// Le membre convient-il ? `null` sinon (magasinier, invitation en cours,
  /// demande à confirmer, compte sans identifiant).
  static CarrierCandidateModel? fromMember(TeamMemberModel member) {
    if (member.isStorekeeper ||
        member.status != 'ACCEPTED' ||
        member.memberId.isEmpty) {
      return null;
    }
    final first = member.firstName.trim();
    final username = member.username.trim();
    return CarrierCandidateModel(
      id: member.memberId,
      name: first.isNotEmpty ? first : '@$username',
      username: username,
    );
  }

  /// Identifiant de la personne (`carrierId` envoyé au back).
  final String id;

  /// Prénom, à défaut le pseudo précédé de `@`.
  final String name;
  final String username;

  String get initials => initialsOf(name);

  @override
  List<Object?> get props => [id, name, username];
}
