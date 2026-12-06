import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 1 : « Avez-vous remis votre colis à … ? » (expéditeur).
class AskHandoverScreen extends StatelessWidget {
  const AskHandoverScreen({
    super.key,
    required this.item,
    required this.submitting,
    this.busyAnswer,
    this.error,
    required this.listChanged,
  });

  final PendingConfirmation item;
  final bool submitting;
  final PendingAnswer? busyAnswer;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final name = firstNameOf(item.counterpartName);
    final deadline = item.handoverDeadline;
    final exits = context.read<PendingExits>();
    void answer(PendingAnswer a) => context.read<PendingConfirmationBloc>().add(
      PendingAnswerSubmitted(a, declarationId: item.declarationId),
    );
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.sheet,
      badge: l.todoTileBadgeReplyNeeded,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingAskHandoverYes,
            isLoading: busyAnswer == PendingAnswer.handedOver,
            onPressed: submitting
                ? null
                : () => answer(PendingAnswer.handedOver),
          ),
          DonyButton(
            label: l.pendingAskHandoverNotYet,
            variant: DonyButtonVariant.secondary,
            isLoading: busyAnswer == PendingAnswer.notYet,
            onPressed: submitting ? null : () => answer(PendingAnswer.notYet),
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
          l.pendingAskHandoverTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        if (deadline != null) ...[
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.pendingAskHandoverDeadline(
              formatDeclarationMoment(l.localeName, deadline),
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.pendingAskHandoverBody(name),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        ParcelLine(
          tripLabel: item.tripLabel,
          summary: item.parcelSummary,
          trackingNumber: item.trackingNumber,
        ),
      ],
    );
  }
}
