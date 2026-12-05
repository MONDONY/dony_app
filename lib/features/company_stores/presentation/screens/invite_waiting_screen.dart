import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// « En attente de la société » (écran 24) : le lien est accepté, la
/// société doit confirmer. Trois étapes : compte et identité faits,
/// confirmation en attente. Une seule action : « Compris ».
class InviteWaitingScreen extends StatelessWidget {
  const InviteWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return DonyPageScaffold(
      title: l.inviteScreenTitle,
      onBack: () => context.go('/home'),
      stickyBottom: DonyButton(
        key: const Key('invite-waiting-done'),
        label: l.inviteWaitingButton,
        onPressed: () => context.go('/home'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: DonySpacing.base),
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cs.warningLight,
              borderRadius: BorderRadius.circular(DonyRadius.full),
            ),
            child: DonyIcon('hourglass', size: 28, color: cs.warning),
          ),
          const SizedBox(height: DonySpacing.base),
          Text(
            l.inviteWaitingTitle,
            style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.inviteWaitingBody,
            style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: DonySpacing.lg),
          DonyCard(
            child: Column(
              children: [
                _Step(label: l.inviteStepAccount, done: true),
                const SizedBox(height: DonySpacing.md),
                _Step(label: l.inviteStepIdentity, done: true),
                const SizedBox(height: DonySpacing.md),
                _Step(
                  key: const Key('invite-step-confirmation'),
                  label: l.inviteStepConfirmation,
                  done: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({super.key, required this.label, required this.done});

  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final color = done ? cs.success : cs.warning;
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done ? cs.successLight : cs.warningLight,
            shape: BoxShape.circle,
          ),
          child: DonyIcon(done ? 'check' : 'clock', size: 18, color: color),
        ),
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Text(
            label,
            style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          done ? l.inviteStepDone : l.inviteStepPending,
          style: tt.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
