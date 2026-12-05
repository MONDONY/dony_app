import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/utils/share_position.dart';
import 'package:dony/features/company_stores/bloc/invite_links_cubit.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/choice_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Issue de la feuille « Ajouter une personne ».
enum AddMemberResult {
  /// Lien créé et partagé (WhatsApp ou feuille de partage).
  shared,

  /// Invitation par pseudo envoyée.
  invited,

  /// Le back ne propose pas la fonction : l'écran appelant se referme.
  unavailable,
}

/// Feuille « Ajouter une personne » (maquette 5) : rôle en deux gros blocs,
/// magasin obligatoire pour un magasinier, puis **« Envoyer par WhatsApp »**
/// (bouton principal : crée le lien et ouvre WhatsApp avec le message prêt)
/// et « Chercher par pseudo » en dessous. Les boutons vivent dans le pied
/// collant, empilés en pleine largeur.
///
/// Rend `null` si la feuille est fermée sans rien envoyer.
abstract final class AddMemberSheet {
  static Future<AddMemberResult?> show(
    BuildContext context, {
    required List<StoreModel> stores,
    String? companyName,
    @visibleForTesting InviteLinksCubit Function()? createCubit,
  }) {
    return DonyBottomSheet.show<AddMemberResult>(
      context,
      title: context.l10n.companyTeamAdd,
      analyticsName: 'team/add-member',
      // Le cubit vit avec la feuille : il partage son état entre le contenu
      // et le pied collant, et se ferme avec la route.
      wrapper: (child) => BlocProvider<InviteLinksCubit>(
        create: (_) =>
            (createCubit ?? () => getIt<InviteLinksCubit>(param1: stores))(),
        child: child,
      ),
      stickyBottom: _AddMemberFooter(companyName: companyName?.trim()),
      child: const _AddMemberContent(),
    );
  }
}

class _AddMemberFooter extends StatelessWidget {
  const _AddMemberFooter({this.companyName});

  final String? companyName;

  /// Message WhatsApp prêt à envoyer : société, rôle, magasin et lien.
  String Function(String url, String? store) _message(AppLocalizations l) {
    final company = companyName ?? '';
    return (url, store) => switch ((company.isEmpty, store)) {
      (false, final s?) => l.teamInviteMessageStorekeeper(company, s, url),
      (false, null) => l.teamInviteMessageTraveler(company, url),
      (true, final s?) => l.teamInviteMessageStorekeeperAnon(s, url),
      (true, null) => l.teamInviteMessageTravelerAnon(url),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BlocBuilder<InviteLinksCubit, InviteLinksState>(
      builder: (context, state) {
        final cubit = context.read<InviteLinksCubit>();
        if (state.mode == AddMemberMode.username) {
          return DonyButton(
            label: l.teamAddInvite,
            iconAsset: 'send',
            flat: true,
            isLoading: state.sending,
            onPressed: state.canInviteByUsername
                ? () => unawaited(cubit.inviteByUsername())
                : null,
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Builder : le contexte du bouton lui-même, pour ancrer la
            // feuille de partage de repli au bon endroit (iPad).
            Builder(
              builder: (buttonContext) => DonyButton(
                label: l.teamAddWhatsApp,
                iconAsset: 'message-circle',
                variant: DonyButtonVariant.success,
                isLoading: state.sending,
                onPressed: () => unawaited(
                  cubit.shareByWhatsApp(
                    _message(l),
                    // Lu avant tout await : le bouton peut avoir disparu
                    // quand le lien revient du serveur.
                    origin: sharePositionOriginFor(buttonContext),
                  ),
                ),
              ),
            ),
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              label: l.teamAddByUsername,
              iconAsset: 'at-sign',
              variant: DonyButtonVariant.secondary,
              onPressed: state.sending ? null : cubit.showUsername,
            ),
          ],
        );
      },
    );
  }
}

class _AddMemberContent extends StatefulWidget {
  const _AddMemberContent();

  @override
  State<_AddMemberContent> createState() => _AddMemberContentState();
}

class _AddMemberContentState extends State<_AddMemberContent> {
  // Le contrôleur vit dans le State du contenu, jamais dans `show()` : la
  // feuille reste affichée pendant son animation de sortie.
  final _usernameCtrl = TextEditingController();

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  void _onStatus(BuildContext context, InviteLinksState state) {
    switch (state.status) {
      case InviteStatus.shared:
        Navigator.of(context).pop(AddMemberResult.shared);
      case InviteStatus.invited:
        Navigator.of(context).pop(AddMemberResult.invited);
      case InviteStatus.unavailable:
        Navigator.of(context).pop(AddMemberResult.unavailable);
      case InviteStatus.failure:
        unawaited(ErrorPresenter.show(context, state.error));
      case InviteStatus.idle || InviteStatus.sending:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cubit = context.read<InviteLinksCubit>();

    return BlocConsumer<InviteLinksCubit, InviteLinksState>(
      listenWhen: (p, c) => p.status != c.status,
      listener: _onStatus,
      builder: (context, state) {
        final storekeeper = state.role == TeamRole.storekeeper;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Heading(l.teamAddRoleTitle),
            ChoiceBlock(
              key: const Key('team-add-role-traveler'),
              title: l.teamRoleTraveler,
              subtitle: l.teamAddRoleTravelerHint,
              selected: !storekeeper,
              onTap: () => cubit.selectRole(TeamRole.traveler),
            ),
            const SizedBox(height: DonySpacing.sm),
            ChoiceBlock(
              key: const Key('team-add-role-storekeeper'),
              title: l.teamRoleStorekeeper,
              subtitle: state.canChooseStorekeeper
                  ? l.teamAddRoleStorekeeperHint
                  : l.teamAddNoStoreHint,
              selected: storekeeper,
              enabled: state.canChooseStorekeeper,
              onTap: () => cubit.selectRole(TeamRole.storekeeper),
            ),
            if (storekeeper) ...[
              const SizedBox(height: DonySpacing.lg),
              _Heading(l.teamAddStoreTitle),
              for (final (i, store) in state.stores.indexed) ...[
                if (i > 0) const SizedBox(height: DonySpacing.sm),
                ChoiceBlock(
                  key: ValueKey('team-add-store-${store.id}'),
                  title: store.name,
                  selected: state.storeId == store.id,
                  onTap: () => cubit.selectStore(store.id),
                ),
              ],
              if (state.storeMissing) ...[
                const SizedBox(height: DonySpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l.teamAddStoreMissing,
                    style: tt.bodyMedium?.copyWith(color: cs.error),
                  ),
                ),
              ],
            ],
            const SizedBox(height: DonySpacing.lg),
            if (state.mode == AddMemberMode.whatsapp)
              const _HowItWorks()
            else
              ..._usernameField(context, state, cubit),
            const SizedBox(height: DonySpacing.sm),
          ],
        );
      },
    );
  }

  List<Widget> _usernameField(
    BuildContext context,
    InviteLinksState state,
    InviteLinksCubit cubit,
  ) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return [
      DonyTextField(
        key: const Key('team-add-username'),
        controller: _usernameCtrl,
        label: l.teamAddUsernameLabel,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => unawaited(cubit.inviteByUsername()),
        prefixWidget: Padding(
          padding: const EdgeInsetsDirectional.only(start: DonySpacing.base),
          child: Center(widthFactor: 1, child: Text('@', style: tt.bodyLarge)),
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._@]')),
        ],
        onChanged: cubit.usernameChanged,
        errorText: state.usernameNotFound ? l.teamAddUsernameNotFound : null,
        errorMaxLines: 3,
      ),
      const SizedBox(height: DonySpacing.sm),
      Text(
        l.teamAddUsernameHelp,
        style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: state.sending ? null : cubit.showWhatsApp,
          child: Text(
            l.teamAddBackToWhatsApp,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: DonySpacing.sm),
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

/// « Comment ça marche » : les trois temps du lien WhatsApp, en clair.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final steps = [l.teamAddHowStep1, l.teamAddHowStep2, l.teamAddHowStep3];
    return Container(
      padding: const EdgeInsets.all(DonySpacing.md + 2),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Heading(l.teamAddHowTitle),
          for (final (i, step) in steps.indexed) ...[
            if (i > 0) const SizedBox(height: DonySpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cs.success,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: tt.labelLarge?.copyWith(color: cs.onPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: DonySpacing.sm + 2),
                Expanded(
                  child: Text(
                    step,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
