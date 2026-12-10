import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/member_tile.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Carte « À confirmer » (maquette 4) : une personne a accepté un lien
/// d'invitation et attend la confirmation de la société. Prénom, rôle et
/// magasin, puis « Confirmer » et « Refuser » empilés en pleine largeur.
///
/// Magasin archivé entre-temps ([storeInactive]) : la carte le dit et
/// propose d'en changer, la confirmation serait refusée sinon.
class PendingConfirmationCard extends StatelessWidget {
  const PendingConfirmationCard({
    super.key,
    required this.member,
    required this.onConfirm,
    required this.onReject,
    required this.onChangeStore,
    this.storeInactive = false,
    this.confirming = false,
    this.rejecting = false,
    this.enabled = true,
  });

  final TeamMemberModel member;
  final VoidCallback onConfirm;
  final VoidCallback onReject;
  final VoidCallback onChangeStore;
  final bool storeInactive;

  /// Confirmation ou refus de cette personne en cours : indicateur sur le
  /// bouton touché, carte inerte.
  final bool confirming;
  final bool rejecting;

  /// Un geste est en cours ailleurs : boutons inertes.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final role = memberRoleLabel(member, l);
    final store = member.storeName?.trim() ?? '';
    final subtitle = member.isStorekeeper && store.isNotEmpty
        ? l.teamPendingAcceptedStore(role, store)
        : l.teamPendingAccepted(role);
    final active = enabled && !confirming && !rejecting;

    return DonyCard(
      padding: const EdgeInsets.all(DonySpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MemberInitial(member: member),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memberDisplayName(member, l),
                      style: tt.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (storeInactive) ...[
            const SizedBox(height: DonySpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DonyIcon('triangle-alert', size: 18, color: cs.warning),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(
                    l.teamPendingStoreInactive,
                    style: tt.bodyMedium?.copyWith(color: cs.onSurface),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: active ? onChangeStore : null,
                icon: DonyIcon('store', size: 18, color: cs.primary),
                label: Text(
                  l.teamOptionChangeStore,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ],
          const SizedBox(height: DonySpacing.md),
          DonyButton(
            label: l.teamConfirm,
            iconAsset: 'check',
            flat: true,
            isLoading: confirming,
            onPressed: active ? onConfirm : null,
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            label: l.teamReject,
            variant: DonyButtonVariant.secondary,
            flat: true,
            isLoading: rejecting,
            onPressed: active ? onReject : null,
          ),
        ],
      ),
    );
  }
}
