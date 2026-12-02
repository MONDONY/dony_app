import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Résumé d'une invitation d'équipe : « {société} vous invite », le rôle
/// (et le magasin d'un magasinier), ce que la personne fera, et au besoin
/// une note (confirmation par la société, identité à vérifier).
///
/// Jamais de téléphone ni de jeton : seulement ce que le back envoie à
/// l'invité.
class InvitationSummary extends StatelessWidget {
  const InvitationSummary({
    super.key,
    required this.companyName,
    required this.isStorekeeper,
    this.storeName,
    this.notes = const [],
  });

  final String companyName;
  final bool isStorekeeper;
  final String? storeName;

  /// Notes affichées sous le résumé, dans l'ordre (encadré bleu).
  final List<InvitationNote> notes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final company = companyName.trim();
    final store = storeName?.trim() ?? '';
    final role = isStorekeeper
        ? (store.isEmpty
              ? l.teamRoleStorekeeper
              : l.inviteRoleStorekeeperAt(store))
        : l.teamRoleTraveler;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DonyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.lg),
                ),
                child: DonyIcon(
                  isStorekeeper ? 'store' : 'users',
                  color: cs.primary,
                ),
              ),
              const SizedBox(height: DonySpacing.md),
              Text(
                company.isEmpty ? l.inviteTitleAnon : l.inviteTitle(company),
                key: const Key('invitation-title'),
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: DonySpacing.sm),
              Container(
                key: const Key('invitation-role'),
                padding: const EdgeInsets.symmetric(
                  horizontal: DonySpacing.md,
                  vertical: DonySpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.full),
                ),
                child: Text(
                  role,
                  style: tt.labelLarge?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: DonySpacing.md),
              Text(
                isStorekeeper ? l.inviteBodyStorekeeper : l.inviteBodyTraveler,
                style: tt.bodyLarge,
              ),
            ],
          ),
        ),
        for (final note in notes) ...[
          const SizedBox(height: DonySpacing.md),
          InvitationNoteBox(note: note),
        ],
      ],
    );
  }
}

/// Note sous le résumé d'une invitation.
class InvitationNote {
  const InvitationNote(
    this.text, {
    this.key,
    this.icon = 'info',
    this.title,
    this.warning = false,
  });

  /// Teinte d'avertissement (ambre) au lieu du bleu.
  final bool warning;

  final String text;

  /// Titre en gras au-dessus du texte.
  final String? title;
  final Key? key;
  final String icon;
}

/// Encadré bleu d'une [InvitationNote], avec un titre facultatif.
class InvitationNoteBox extends StatelessWidget {
  const InvitationNoteBox({super.key, required this.note});

  final InvitationNote note;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      key: note.key,
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.base,
        vertical: DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: note.warning ? cs.warningLight : cs.primaryContainer,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DonyIcon(
            note.icon,
            size: 18,
            color: note.warning ? cs.warning : cs.primary,
          ),
          const SizedBox(width: DonySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note.title != null) ...[
                  Text(
                    note.title!,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: DonySpacing.xxs),
                ],
                Text(
                  note.text,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: cs.onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
