import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/utils/button_first_name.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Les deux sorties toujours offertes par la fenêtre : écrire à l'autre
/// partie (ou ouvrir Messages quand plusieurs colis sont listés) et le
/// support. Chaque lien tient sur une ligne, icône comprise ; ils passent
/// l'un sous l'autre plutôt que de couper un libellé.
class ConfirmationExits extends StatelessWidget {
  const ConfirmationExits({
    super.key,
    this.firstName,
    required this.onWrite,
    required this.onSupport,
    this.toMessages = false,
  });

  final String? firstName;
  final VoidCallback onWrite;
  final VoidCallback onSupport;

  /// Le premier lien ouvre Messages au lieu d'une conversation.
  final bool toMessages;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final name = buttonFirstName(firstName);
    final writeLabel = toMessages
        ? l.pendingExitMessages
        : name.isEmpty
        ? l.pendingExitWriteFallback
        : l.pendingExitWrite(name);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: DonySpacing.xl,
      children: [
        ExitLink(
          key: const ValueKey('pending-exit-write'),
          icon: Icons.chat_bubble_outline_rounded,
          label: writeLabel,
          onTap: onWrite,
        ),
        ExitLink(
          key: const ValueKey('pending-exit-support'),
          icon: Icons.support_agent_rounded,
          label: l.pendingExitSupport,
          onTap: onSupport,
        ),
      ],
    );
  }
}

/// Lien texte avec icône, sur une ligne, cible de 44 pt.
class ExitLink extends StatelessWidget {
  const ExitLink({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = onTap == null
        ? theme.colorScheme.onSurface.withValues(alpha: 0.38)
        : theme.colorScheme.primary;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DonyRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kDonyMinTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DonySpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: DonySpacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
