import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/counterpart_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 3 : « Avez-vous bien reçu le colis de … ? » (voyageur, « Reçu »).
class ConfirmHandoverOneScreen extends StatelessWidget {
  const ConfirmHandoverOneScreen({
    super.key,
    required this.item,
    required this.submitting,
    this.error,
    this.listChanged = false,
  });

  final PendingConfirmation item;
  final bool submitting;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final name = firstNameOf(item.counterpartName);
    final bloc = context.read<PendingConfirmationBloc>();
    final exits = context.read<PendingExits>();
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.page,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingConfirmOneYes,
            isLoading: submitting,
            onPressed: () => bloc.add(
              PendingAnswerSubmitted(
                PendingAnswer.received,
                declarationId: item.declarationId,
              ),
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
        firstName: item.counterpartName,
        onWrite: () => exits.writeTo(item.bidId!),
        onSupport: exits.openSupport,
      ),
      children: [
        Text(
          elidesFrenchDe(name)
              ? l.pendingConfirmOneTitleElided(name)
              : l.pendingConfirmOneTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: DonySpacing.base),
        CounterpartLine(
          name: item.counterpartName,
          avatarUrl: item.counterpartAvatarUrl,
          subtitle: l.pendingDenySenderRole,
        ),
        const SizedBox(height: DonySpacing.md),
        ParcelLine(
          tripLabel: item.tripLabel,
          summary: item.parcelSummary,
          trackingNumber: item.trackingNumber,
        ),
        const SizedBox(height: DonySpacing.base),
        Text(l.pendingConfirmOnePhotoNote, style: muted),
        const SizedBox(height: DonySpacing.sm),
        Text(l.pendingConfirmOneResponsibility, style: muted),
      ],
    );
  }
}
