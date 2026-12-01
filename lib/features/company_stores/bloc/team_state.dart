part of 'team_bloc.dart';

/// `unavailable` : back sans la fonction, rien à montrer.
enum TeamStatus { loading, loaded, unavailable, failure }

/// Geste en cours ou dernier geste fait sur l'équipe.
enum TeamAction {
  confirm('confirm'),
  reject('reject'),
  remove('remove'),
  changeStore('change_store'),
  revokeLink('revoke_link');

  const TeamAction(this.wire);

  /// Valeur de la propriété `action` des événements d'échec.
  final String wire;
}

/// Sections de « Mon équipe », dans l'ordre d'affichage.
enum TeamSection { pendingConfirmation, travelers, storekeepers, links }

class TeamState extends Equatable {
  const TeamState({
    this.status = TeamStatus.loading,
    this.members = const [],
    this.stores = const [],
    this.links = const [],
    this.error,
    this.busyId,
    this.action,
    this.actionError,
    this.refreshError,
  });

  final TeamStatus status;

  /// Liens d'équipe vivants (invités, à confirmer, acceptés), dans l'ordre
  /// du back.
  final List<TeamMemberModel> members;

  /// Magasins actifs de la société (choix du magasin d'un magasinier).
  final List<StoreModel> stores;

  /// Liens d'invitation encore valables (jamais d'URL).
  final List<ActiveInviteLinkModel> links;

  /// Erreur de lecture ([TeamStatus.failure]).
  final AppException? error;

  /// Membre ou lien concerné par le geste en cours, `null` sinon.
  final String? busyId;

  /// Geste en cours ([busyId] non nul) ou dernier geste terminé.
  final TeamAction? action;

  /// Refus du dernier geste, la liste restant affichée. Remis à nul par tout
  /// nouveau geste.
  final AppException? actionError;

  /// Relecture d'une équipe déjà affichée en échec : la liste reste, l'écran
  /// propose de réessayer.
  final AppException? refreshError;

  /// Ont accepté un lien, attendent la confirmation : toujours en haut.
  List<TeamMemberModel> get pendingConfirmation =>
      members.where((m) => m.isPendingConfirmation).toList();

  List<TeamMemberModel> get travelers => members
      .where((m) => !m.isPendingConfirmation && !m.isStorekeeper)
      .toList();

  List<TeamMemberModel> get storekeepers => members
      .where((m) => !m.isPendingConfirmation && m.isStorekeeper)
      .toList();

  /// Sections non vides, « À confirmer » d'abord.
  List<TeamSection> get sections => [
    if (pendingConfirmation.isNotEmpty) TeamSection.pendingConfirmation,
    if (travelers.isNotEmpty) TeamSection.travelers,
    if (storekeepers.isNotEmpty) TeamSection.storekeepers,
    if (links.isNotEmpty) TeamSection.links,
  ];

  /// Le magasin de ce magasinier n'est plus parmi les magasins actifs.
  bool storeInactive(TeamMemberModel member) =>
      member.isStorekeeper &&
      status == TeamStatus.loaded &&
      !stores.any((s) => s.id == member.storeId);

  TeamState copyWith({
    TeamStatus? status,
    List<TeamMemberModel>? members,
    List<ActiveInviteLinkModel>? links,
    String? busyId,
    TeamAction? action,
    bool clearBusy = false,
    AppException? actionError,
    AppException? refreshError,
  }) => TeamState(
    status: status ?? this.status,
    members: members ?? this.members,
    stores: stores,
    links: links ?? this.links,
    error: error,
    busyId: clearBusy ? null : (busyId ?? this.busyId),
    action: action ?? this.action,
    actionError: actionError,
    refreshError: refreshError,
  );

  @override
  List<Object?> get props => [
    status,
    members,
    stores,
    links,
    error,
    busyId,
    action,
    actionError,
    refreshError,
  ];
}
