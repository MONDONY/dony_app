import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/counterpart_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/detail_rows.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 2a : « Vous certifiez avoir reçu ces colis ? ». Envoie la liste
/// exacte affichée, tout ou rien.
class CertifyAllScreen extends StatelessWidget {
  const CertifyAllScreen({
    super.key,
    required this.screen,
    required this.submitting,
    this.error,
    this.listChanged = false,
  });

  final HandoverGroupScreen screen;
  final bool submitting;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final bloc = context.read<PendingConfirmationBloc>();
    final exits = context.read<PendingExits>();
    final items = screen.items;
    final weights = [for (final i in items) i.weightKg];
    final count = l.pendingCertifyCount(items.length);
    // Un poids manque : le nombre de colis seul, jamais un total faux.
    final total = weights.contains(null)
        ? count
        : '$count · ${formatWeightKg(l, weights.fold<double>(0, (a, w) => a + w!))}';
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.page,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingCertifyYes,
            isLoading: submitting,
            onPressed: () => bloc.add(
              const PendingAnswerSubmitted(PendingAnswer.certifyAll),
            ),
          ),
          DonyButton(
            label: l.commonBack,
            variant: DonyButtonVariant.ghost,
            onPressed: submitting
                ? null
                : () => bloc.add(const PendingStepRequested(PendingOverview())),
          ),
        ],
      ),
      exits: ConfirmationExits(
        toMessages: true,
        onWrite: exits.openMessages,
        onSupport: exits.openSupport,
      ),
      children: [
        Text(
          l.pendingCertifyTitle(items.length),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.pendingCertifyBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        for (final item in items) ...[
          CounterpartLine(
            name: item.counterpartName,
            avatarUrl: item.counterpartAvatarUrl,
            subtitle: localizedParcelSummary(l, item.parcelSummary),
          ),
          const SizedBox(height: DonySpacing.md),
        ],
        DetailRows(rows: [(l.pendingCertifyTotal, total)]),
        const SizedBox(height: DonySpacing.md),
        Text(
          l.pendingCertifyMissing,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
