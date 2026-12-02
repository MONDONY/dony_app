import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/company_stores/presentation/widgets/invitation_summary.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Lien d'invitation expiré, déjà utilisé ou annulé (écran 25) : un seul
/// écran pour tous les cas (le back donne la même réponse), qui dit quoi
/// faire : « Demandez un nouveau lien à la société. »
class InviteInvalidScreen extends StatelessWidget {
  const InviteInvalidScreen({super.key, this.unavailable = false});

  /// Le back ne propose pas la fonction (404 sans code) : texte neutre, pas
  /// « Demandez un nouveau lien ».
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyPageScaffold(
      title: l.inviteScreenTitle,
      onBack: () => context.go('/home'),
      // Maquette Lien-expire : « Fermer » puis « Contacter le support »,
      // empilés.
      stickyBottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonyButton(
            key: const Key('invite-invalid-home'),
            label: l.commonClose,
            onPressed: () => context.go('/home'),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('invite-invalid-support'),
            label: l.profileHelpContactSupport,
            variant: DonyButtonVariant.secondary,
            onPressed: () => context.push<void>('/support'),
          ),
        ],
      ),
      body: Column(
        children: [
          DonyEmptyState(
            mascotte: DonyMascotteType.assis,
            iconAsset: 'link',
            title: unavailable
                ? l.inviteUnavailableTitle
                : l.inviteInvalidTitle,
            description: unavailable
                ? l.inviteUnavailableBody
                : l.inviteInvalidBody,
          ),
          if (!unavailable) ...[
            const SizedBox(height: DonySpacing.md),
            InvitationNoteBox(
              note: InvitationNote(
                l.inviteInvalidUsernameNote,
                key: const Key('invite-invalid-username-note'),
                icon: 'user',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
