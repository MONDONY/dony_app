import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/utils/format_weight.dart';
import 'package:dony/features/content_categories/presentation/content_category_labels.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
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

/// Écran 3b : « Êtes-vous sûr de ne pas avoir reçu ce colis ? » (voyageur,
/// « Pas reçu »). Chaque ligne de détail se masque quand le back ne la sert
/// pas.
class DenyHandoverScreen extends StatelessWidget {
  const DenyHandoverScreen({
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
    final bloc = context.read<PendingConfirmationBloc>();
    final exits = context.read<PendingExits>();
    final content = item.contentCategory;
    final weight = item.weightKg;
    final declaredAt = item.declaredAt;
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.page,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingDenyYes,
            variant: DonyButtonVariant.destructive,
            isLoading: submitting,
            onPressed: () => bloc.add(
              PendingAnswerSubmitted(
                PendingAnswer.notReceived,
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
        Text(l.pendingDenyTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.pendingDenyBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        CounterpartLine(
          name: item.counterpartName,
          avatarUrl: item.counterpartAvatarUrl,
          subtitle: l.pendingDenySenderRole,
        ),
        const SizedBox(height: DonySpacing.md),
        DetailRows(
          rows: [
            if (content != null)
              (l.pendingDenyContent, contentCategoriesDisplayName(l, content)),
            if (weight != null)
              (l.pendingDenyWeight, formatWeightKg(l, weight)),
            if (item.tripLabel.isNotEmpty) (l.pendingDenyTrip, item.tripLabel),
            if (declaredAt != null)
              (
                l.pendingDenyDeclaredAt,
                formatDeclarationMoment(l.localeName, declaredAt),
              ),
            if (item.trackingNumber != null)
              (l.pendingDenyTrackingNumber, item.trackingNumber!),
          ],
        ),
        const SizedBox(height: DonySpacing.base),
        Text(
          l.pendingDenyNotice(firstNameOf(item.counterpartName)),
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
