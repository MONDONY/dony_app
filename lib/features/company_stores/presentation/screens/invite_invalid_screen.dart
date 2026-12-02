import 'package:dony/core/design/design_system.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Lien d'invitation expiré, déjà utilisé ou annulé (écran 25) : un seul
/// écran pour tous les cas (le back donne la même réponse), qui dit quoi
/// faire : « Demandez un nouveau lien à la société. »
class InviteInvalidScreen extends StatelessWidget {
  const InviteInvalidScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DonyPageScaffold(
      title: l.inviteScreenTitle,
      onBack: () => context.go('/home'),
      stickyBottom: DonyButton(
        key: const Key('invite-invalid-home'),
        label: l.inviteInvalidButton,
        onPressed: () => context.go('/home'),
      ),
      body: DonyEmptyState(
        mascotte: DonyMascotteType.assis,
        iconAsset: 'link',
        title: l.inviteInvalidTitle,
        description: l.inviteInvalidBody,
      ),
    );
  }
}
