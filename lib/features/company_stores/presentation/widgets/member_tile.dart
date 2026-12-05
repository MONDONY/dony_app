import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Nom affiché d'un membre : son prénom (le back ne le donne qu'une fois la
/// personne entrée dans l'équipe), sinon son pseudo, jamais de nom complet ni
/// de téléphone.
String memberDisplayName(TeamMemberModel member, AppLocalizations l) {
  final first = member.firstName.trim();
  if (first.isNotEmpty) return first;
  final username = member.username.trim();
  if (username.isNotEmpty) return '@$username';
  return l.teamMemberUnknown;
}

/// Rôle lisible d'un membre.
String memberRoleLabel(TeamMemberModel member, AppLocalizations l) =>
    member.isStorekeeper ? l.teamRoleStorekeeper : l.teamRoleTraveler;

/// Pastille ronde de l'initiale d'un membre : bleu pour un voyageur,
/// terracotta pour un magasinier, neutre pour une invitation sans réponse.
class MemberInitial extends StatelessWidget {
  const MemberInitial({super.key, required this.member});

  final TeamMemberModel member;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final source = member.firstName.trim().isNotEmpty
        ? member.firstName.trim()
        : member.username.trim();
    final initial = source.isEmpty
        ? '?'
        : source.characters.first.toUpperCase();
    final (background, foreground) = member.isInvited
        ? (cs.surfaceContainerHighest, cs.onSurfaceVariant)
        : member.isStorekeeper
        ? (cs.secondary.withValues(alpha: 0.12), cs.secondary)
        : (cs.primaryContainer, cs.primary);
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Text(initial, style: tt.labelLarge?.copyWith(color: foreground)),
      ),
    );
  }
}

/// Une ligne de « Mon équipe » (maquette 4) : initiale, prénom, puis le pseudo
/// (voyageur) ou le magasin (magasinier). Une invitation sans réponse montre
/// le pseudo, « Invitation envoyée » et la pastille « En attente ». Toucher la
/// ligne ouvre ses choix (activités, magasin, retrait).
class MemberTile extends StatelessWidget {
  const MemberTile({
    super.key,
    required this.member,
    required this.onTap,
    this.busy = false,
    this.showDivider = false,
  });

  final TeamMemberModel member;
  final VoidCallback? onTap;

  /// Un geste sur ce membre est en cours : indicateur, ligne inerte.
  final bool busy;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final name = memberDisplayName(member, l);
    final subtitle = member.isInvited
        ? l.teamMemberInvited
        : member.isStorekeeper
        ? (member.storeName ?? _username)
        : _username;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: busy ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DonySpacing.md + 2,
                vertical: DonySpacing.sm + 2,
              ),
              child: Row(
                children: [
                  MemberInitial(member: member),
                  const SizedBox(width: DonySpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (subtitle != null && subtitle != name)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (member.isInvited) ...[
                    const SizedBox(width: DonySpacing.sm),
                    _Pill(
                      label: l.teamMemberPendingPill,
                      background: cs.warningLight,
                      foreground: cs.warning,
                    ),
                  ],
                  const SizedBox(width: DonySpacing.xs),
                  if (busy)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    DonyIcon(
                      'chevron-right',
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider) Divider(height: 1, color: cs.outline),
      ],
    );
  }

  String? get _username {
    final u = member.username.trim();
    return u.isEmpty ? null : '@$u';
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.sm,
        vertical: DonySpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        // Texte utile : 14 px au moins.
        style: Theme.of(
          context,
        ).textTheme.labelLarge?.copyWith(color: foreground),
      ),
    );
  }
}
