import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/info_note.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 5 : l'expéditeur apprend que le voyageur dit « pas reçu ».
class HandoverDeniedNoticeScreen extends StatelessWidget {
  const HandoverDeniedNoticeScreen({
    super.key,
    required this.item,
    required this.submitting,
    this.busyAnswer,
    this.error,
    this.listChanged = false,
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
    final bloc = context.read<PendingConfirmationBloc>();
    final exits = context.read<PendingExits>();
    final name = firstNameOf(item.counterpartName);
    final declaredAt = item.declaredAt;
    void answer(PendingAnswer a) =>
        bloc.add(PendingAnswerSubmitted(a, declarationId: item.declarationId));
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.sheet,
      badge: l.pendingDeniedNoticeBadge,
      badgeType: DonyBadgeType.error,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingDeniedNoticeOk,
            isLoading: busyAnswer == PendingAnswer.acknowledge,
            onPressed: submitting
                ? null
                : () => answer(PendingAnswer.acknowledge),
          ),
          DonyButton(
            label: l.pendingDeniedNoticeMistake,
            variant: DonyButtonVariant.ghost,
            isLoading: busyAnswer == PendingAnswer.withdraw,
            onPressed: submitting ? null : () => answer(PendingAnswer.withdraw),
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
          l.pendingDeniedNoticeTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          declaredAt == null
              ? l.pendingDeniedNoticeBodyNoMoment
              : l.pendingDeniedNoticeBody(
                  formatDeclarationMoment(l.localeName, declaredAt),
                ),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        InfoNote(
          icon: Icons.photo_library_outlined,
          title: l.pendingDeniedNoticeProofTitle,
          body: l.pendingDeniedNoticeProofBody,
        ),
        const SizedBox(height: DonySpacing.sm),
        InfoNote(
          icon: Icons.verified_user_outlined,
          title: l.pendingDeniedNoticeSafeTitle,
          body: l.pendingDeniedNoticeSafeBody,
        ),
        const SizedBox(height: DonySpacing.md),
        ParcelLine(
          tripLabel: item.tripLabel,
          summary: item.parcelSummary,
          trackingNumber: item.trackingNumber,
        ),
      ],
    );
  }
}
