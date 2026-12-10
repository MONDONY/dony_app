import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/maybe_read.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/company_stores/bloc/team_bloc.dart';
import 'package:dony/features/company_stores/data/models/invite_link_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/presentation/screens/add_member_sheet.dart';
import 'package:dony/features/company_stores/presentation/widgets/choice_block.dart';
import 'package:dony/features/company_stores/presentation/widgets/member_tile.dart';
import 'package:dony/features/company_stores/presentation/widgets/pending_confirmation_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

enum _MemberOption { activity, changeStore, remove }

/// « Mon équipe » (maquette 4) : « À confirmer » en haut (personnes qui ont
/// accepté un lien), puis les voyageurs, les magasiniers et les liens encore
/// valables. Une seule action principale collée en bas, « Ajouter une
/// personne ».
///
/// Back sans la fonction : l'écran se referme sans rien afficher.
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  Future<void> _add(BuildContext context, TeamState state) async {
    final bloc = context.read<TeamBloc>();
    final l = context.l10n;
    final company = maybeRead<AuthBloc>(
      context,
    )?.state.currentUser?.businessName?.trim();
    final result = await AddMemberSheet.show(
      context,
      stores: state.stores,
      companyName: company,
    );
    if (result == null || !context.mounted) return;
    if (result == AddMemberResult.unavailable) {
      _leave(context);
      return;
    }
    DonySnackbar.show(
      context,
      message: result == AddMemberResult.invited
          ? l.teamMemberInvited
          : l.teamSharedDone,
      type: DonySnackbarType.success,
    );
    if (!bloc.isClosed) {
      bloc.add(const TeamListRequested(signalRefreshFailure: true));
    }
  }

  Future<void> _openMember(
    BuildContext context,
    TeamState state,
    TeamMemberModel member,
  ) async {
    final l = context.l10n;
    final name = memberDisplayName(member, l);
    final option = await DonyBottomSheet.show<_MemberOption>(
      context,
      title: name,
      child: _MemberOptions(member: member, stores: state.stores),
    );
    if (option == null || !context.mounted) return;
    switch (option) {
      case _MemberOption.activity:
        unawaited(
          context.push('/profile/team/${member.id}/activity', extra: member),
        );
      case _MemberOption.changeStore:
        await _changeStore(context, state, member);
      case _MemberOption.remove:
        await _confirmRemove(context, member);
    }
  }

  Future<void> _changeStore(
    BuildContext context,
    TeamState state,
    TeamMemberModel member,
  ) async {
    final bloc = context.read<TeamBloc>();
    final storeId = await DonyBottomSheet.show<String>(
      context,
      title: context.l10n.teamStorePickerTitle,
      child: _StorePicker(stores: state.stores, selectedId: member.storeId),
    );
    if (storeId == null || storeId == member.storeId || bloc.isClosed) return;
    bloc.add(TeamMemberStoreChangeRequested(member.id, storeId));
  }

  Future<void> _confirmRemove(
    BuildContext context,
    TeamMemberModel member,
  ) async {
    final l = context.l10n;
    final bloc = context.read<TeamBloc>();
    final name = memberDisplayName(member, l);
    final invited = member.isInvited;
    final confirmed = await DonyDialog.show(
      context,
      title: invited ? l.teamCancelInviteTitle(name) : l.teamRemoveTitle(name),
      message: invited ? l.teamCancelInviteMessage : l.teamRemoveMessage,
      iconAsset: 'user-x',
      confirmLabel: invited ? l.teamCancelInviteConfirm : l.teamRemoveConfirm,
      variant: DonyDialogVariant.destructive,
    );
    if ((confirmed ?? false) && !bloc.isClosed) {
      bloc.add(TeamMemberRemoveRequested(member.id));
    }
  }

  void _onGestureDone(BuildContext context, TeamState state) {
    final l = context.l10n;
    final error = state.actionError;
    if (error != null) {
      unawaited(ErrorPresenter.show(context, error));
      return;
    }
    final message = switch (state.action) {
      TeamAction.confirm => l.teamDoneConfirmed,
      TeamAction.reject => l.teamDoneRejected,
      TeamAction.remove => l.teamDoneRemoved,
      TeamAction.changeStore => l.teamDoneStoreChanged,
      TeamAction.revokeLink => l.teamDoneLinkRevoked,
      null => null,
    };
    if (message == null) return;
    DonySnackbar.show(
      context,
      message: message,
      type: DonySnackbarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocConsumer<TeamBloc, TeamState>(
      listenWhen: (prev, curr) =>
          (curr.status == TeamStatus.unavailable &&
              prev.status != TeamStatus.unavailable) ||
          (prev.busyId != null && curr.busyId == null) ||
          (curr.refreshError != null && prev.refreshError == null),
      listener: (context, state) {
        if (state.status == TeamStatus.unavailable) {
          _leave(context);
          return;
        }
        if (state.refreshError != null && state.busyId == null) {
          final bloc = context.read<TeamBloc>();
          DonySnackbar.show(
            context,
            message: l.companyListRefreshFailed,
            type: DonySnackbarType.warning,
            actionLabel: l.commonRetry,
            onAction: () =>
                bloc.add(const TeamListRequested(signalRefreshFailure: true)),
          );
          return;
        }
        _onGestureDone(context, state);
      },
      builder: (context, state) {
        final loaded = state.status == TeamStatus.loaded;
        return DonyPageScaffold(
          title: l.companyTeamTitle,
          scrollable: false,
          padding: EdgeInsets.zero,
          stickyBottom: DonyButton(
            label: l.companyTeamAdd,
            iconAsset: 'user-plus',
            flat: true,
            onPressed: loaded ? () => _add(context, state) : null,
          ),
          body: switch (state.status) {
            TeamStatus.loading || TeamStatus.unavailable =>
              const DonyEmptyState(type: DonyEmptyStateType.loading, title: ''),
            TeamStatus.failure => DonyEmptyState(
              mascotte: DonyMascotteType.erreurLegere,
              type: DonyEmptyStateType.error,
              iconAsset: 'circle-alert',
              title: l.commonLoadError,
              description: ErrorPresenter.resolve(state.error, l10n: l).message,
              actionLabel: l.commonRetry,
              onAction: () => context.read<TeamBloc>().add(
                const TeamListRequested(trackView: true),
              ),
            ),
            TeamStatus.loaded when state.sections.isEmpty => DonyEmptyState(
              mascotte: DonyMascotteType.assis,
              title: l.companyTeamEmptyTitle,
              description: l.companyTeamEmptyDescription,
            ),
            TeamStatus.loaded => _TeamList(
              state: state,
              onMember: (m) => _openMember(context, state, m),
              onChangeStore: (m) => _changeStore(context, state, m),
            ),
          },
        );
      },
    );
  }
}

class _TeamList extends StatelessWidget {
  const _TeamList({
    required this.state,
    required this.onMember,
    required this.onChangeStore,
  });

  final TeamState state;
  final ValueChanged<TeamMemberModel> onMember;
  final ValueChanged<TeamMemberModel> onChangeStore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final bloc = context.read<TeamBloc>();
    final busy = state.busyId != null;

    Widget card(List<Widget> rows) => Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );

    List<Widget> members(List<TeamMemberModel> list) => [
      for (final (i, m) in list.indexed)
        MemberTile(
          key: ValueKey('member-${m.id}'),
          member: m,
          busy: state.busyId == m.id,
          showDivider: i < list.length - 1,
          onTap: busy ? null : () => onMember(m),
        ),
    ];

    final children = <Widget>[];
    for (final section in state.sections) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: DonySpacing.lg));
      }
      switch (section) {
        case TeamSection.pendingConfirmation:
          final pending = state.pendingConfirmation;
          children
            ..add(_SectionLabel(l.companyTeamSectionPending(pending.length)))
            ..addAll([
              for (final (i, m) in pending.indexed) ...[
                if (i > 0) const SizedBox(height: DonySpacing.md),
                PendingConfirmationCard(
                  key: ValueKey('pending-${m.id}'),
                  member: m,
                  storeInactive: state.storeInactive(m),
                  confirming:
                      state.busyId == m.id &&
                      state.action == TeamAction.confirm,
                  rejecting:
                      state.busyId == m.id && state.action == TeamAction.reject,
                  enabled: !busy,
                  onConfirm: () => bloc.add(TeamMemberConfirmRequested(m.id)),
                  onReject: () => bloc.add(TeamMemberRejectRequested(m.id)),
                  onChangeStore: () => onChangeStore(m),
                ),
              ],
            ]);
        case TeamSection.travelers:
          final travelers = state.travelers;
          children
            ..add(
              _SectionLabel(l.companyTeamSectionTravelers(travelers.length)),
            )
            ..add(card(members(travelers)));
        case TeamSection.storekeepers:
          final storekeepers = state.storekeepers;
          children
            ..add(
              _SectionLabel(
                l.companyTeamSectionStorekeepers(storekeepers.length),
              ),
            )
            ..add(card(members(storekeepers)));
        case TeamSection.links:
          children
            ..add(_SectionLabel(l.companyTeamSectionLinks(state.links.length)))
            ..add(
              card([
                for (final (i, link) in state.links.indexed)
                  _LinkRow(
                    key: ValueKey('link-${link.id}'),
                    link: link,
                    busy: state.busyId == link.id,
                    enabled: !busy,
                    showDivider: i < state.links.length - 1,
                    onRevoke: () =>
                        bloc.add(TeamInviteLinkRevokeRequested(link.id)),
                  ),
              ]),
            );
      }
    }
    children
      ..add(const SizedBox(height: DonySpacing.lg))
      ..add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
          child: Text(
            l.companyTeamFooter,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      children: children,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.xs,
        0,
        DonySpacing.xs,
        DonySpacing.sm,
      ),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: cs.onSurfaceVariant,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

/// Un lien d'invitation encore valable : rôle, magasin, fin de validité, et
/// « Annuler » (le lien ne marchera plus). Jamais d'URL : le back ne la rend
/// qu'une fois, à la création.
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    super.key,
    required this.link,
    required this.onRevoke,
    this.busy = false,
    this.enabled = true,
    this.showDivider = false,
  });

  final ActiveInviteLinkModel link;
  final VoidCallback onRevoke;
  final bool busy;
  final bool enabled;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final store = link.storeName?.trim() ?? '';
    final title = link.role == 'STOREKEEPER' && store.isNotEmpty
        ? l.teamLinkStorekeeper(store)
        : l.teamLinkTraveler;
    final expires = link.expiresAt;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              DonySpacing.md + 2,
              DonySpacing.sm,
              DonySpacing.xs,
              DonySpacing.sm,
            ),
            child: Row(
              children: [
                DonyIconContainer(
                  iconAsset: 'link',
                  backgroundColor: cs.primaryContainer,
                  iconColor: cs.primary,
                  borderRadius: DonyRadius.sm,
                ),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (expires != null)
                        Text(
                          l.teamLinkExpires(
                            DateFormat.MMMd(
                              l.localeName,
                            ).format(expires.toLocal()),
                          ),
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (busy)
                  const SizedBox(
                    width: kDonyMinTapTarget,
                    height: kDonyMinTapTarget,
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else
                  TextButton(
                    onPressed: enabled ? onRevoke : null,
                    // Zone tactile d'au moins 48 × 48 px (Material, HIG).
                    style: TextButton.styleFrom(
                      minimumSize: const Size.square(kMinInteractiveDimension),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: Text(l.teamLinkRevoke, maxLines: 1, softWrap: false),
                  ),
              ],
            ),
          ),
        ),
        if (showDivider) Divider(height: 1, color: cs.outline),
      ],
    );
  }
}

/// Choix d'un membre : activités (personne entrée dans l'équipe), magasin
/// (magasinier), retrait ou annulation de l'invitation. Gros choix à
/// toucher, sans bouton à valider.
class _MemberOptions extends StatelessWidget {
  const _MemberOptions({required this.member, required this.stores});

  final TeamMemberModel member;
  final List<StoreModel> stores;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    // Un autre magasin à proposer, ou le sien n'est plus actif.
    final canChangeStore =
        member.isStorekeeper && stores.any((s) => s.id != member.storeId);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!member.isInvited)
          _OptionRow(
            iconAsset: 'history',
            label: l.teamOptionActivity,
            color: cs.onSurface,
            onTap: () => Navigator.of(context).pop(_MemberOption.activity),
          ),
        if (canChangeStore)
          _OptionRow(
            iconAsset: 'store',
            label: l.teamOptionChangeStore,
            color: cs.onSurface,
            onTap: () => Navigator.of(context).pop(_MemberOption.changeStore),
          ),
        _OptionRow(
          iconAsset: 'user-x',
          label: member.isInvited
              ? l.teamOptionCancelInvite
              : l.teamOptionRemove,
          color: cs.error,
          onTap: () => Navigator.of(context).pop(_MemberOption.remove),
        ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.iconAsset,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String iconAsset;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DonyRadius.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.xs),
          child: Row(
            children: [
              DonyIcon(iconAsset, size: 22, color: color),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Choix du magasin d'un magasinier : toucher un magasin le choisit.
class _StorePicker extends StatelessWidget {
  const _StorePicker({required this.stores, this.selectedId});

  final List<StoreModel> stores;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, store) in stores.indexed) ...[
          if (i > 0) const SizedBox(height: DonySpacing.sm),
          ChoiceBlock(
            title: store.name,
            selected: store.id == selectedId,
            onTap: () => Navigator.of(context).pop(store.id),
          ),
        ],
      ],
    );
  }
}
