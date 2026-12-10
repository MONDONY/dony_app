part of 'team_bloc.dart';

sealed class TeamEvent extends Equatable {
  const TeamEvent();

  @override
  List<Object?> get props => [];
}

/// Lit l'équipe. [trackView] : l'écran « Mon équipe » s'ouvre (vue et échec
/// tracés). [membersOnly] : la ligne « Mon équipe » de Moi n'a besoin que des
/// membres (ni magasins ni liens). [signalRefreshFailure] : une relecture
/// ratée d'une équipe affichée pose [TeamState.refreshError] pour proposer
/// de réessayer.
class TeamListRequested extends TeamEvent {
  const TeamListRequested({
    this.trackView = false,
    this.membersOnly = false,
    this.signalRefreshFailure = false,
  });

  final bool trackView;
  final bool membersOnly;
  final bool signalRefreshFailure;

  @override
  List<Object?> get props => [trackView, membersOnly, signalRefreshFailure];
}

/// Confirme une personne qui a accepté un lien d'invitation.
class TeamMemberConfirmRequested extends TeamEvent {
  const TeamMemberConfirmRequested(this.linkId);

  final String linkId;

  @override
  List<Object?> get props => [linkId];
}

/// Refuse une personne qui a accepté un lien d'invitation.
class TeamMemberRejectRequested extends TeamEvent {
  const TeamMemberRejectRequested(this.linkId);

  final String linkId;

  @override
  List<Object?> get props => [linkId];
}

/// Retire un membre, ou annule une invitation par pseudo, après confirmation
/// par l'utilisateur.
class TeamMemberRemoveRequested extends TeamEvent {
  const TeamMemberRemoveRequested(this.linkId);

  final String linkId;

  @override
  List<Object?> get props => [linkId];
}

/// Change le magasin d'un magasinier (accepté ou à confirmer).
class TeamMemberStoreChangeRequested extends TeamEvent {
  const TeamMemberStoreChangeRequested(this.linkId, this.storeId);

  final String linkId;
  final String storeId;

  @override
  List<Object?> get props => [linkId, storeId];
}

/// Annule un lien d'invitation encore valable.
class TeamInviteLinkRevokeRequested extends TeamEvent {
  const TeamInviteLinkRevokeRequested(this.linkId);

  final String linkId;

  @override
  List<Object?> get props => [linkId];
}
