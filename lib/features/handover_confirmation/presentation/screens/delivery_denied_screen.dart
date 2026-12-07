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

/// Écran 8 : l'expéditeur a démenti la livraison ; le voyageur conteste ou
/// retire sa déclaration. Boutons empilés, « Contester » en haut.
class DeliveryDeniedScreen extends StatelessWidget {
  const DeliveryDeniedScreen({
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
    final recipient = item.recipientName;
    void answer(PendingAnswer a) =>
        bloc.add(PendingAnswerSubmitted(a, declarationId: item.declarationId));
    final String? body;
    if (declaredAt == null) {
      body = null;
    } else {
      final moment = formatDeclarationMoment(l.localeName, declaredAt);
      body = recipient == null
          ? l.pendingDeliveryDeniedBodyNoRecipient(moment)
          : l.pendingDeliveryDeniedBody(recipient, moment);
    }
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.sheet,
      badge: l.todoTileBadgeReplyNeeded,
      badgeType: DonyBadgeType.error,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingDeliveryDeniedContest,
            isLoading: busyAnswer == PendingAnswer.contest,
            onPressed: submitting ? null : () => answer(PendingAnswer.contest),
          ),
          DonyButton(
            label: l.pendingDeliveryDeniedWithdraw,
            variant: DonyButtonVariant.secondary,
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
          l.pendingDeliveryDeniedTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        if (body != null) ...[
          const SizedBox(height: DonySpacing.sm),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: DonySpacing.base),
        DonyStatusBanner(
          type: DonyStatusBannerType.warning,
          // Carte et mobile money : le versement attend. Espèces : payé en
          // main propre, rien de bloqué à annoncer. Mode inconnu : neutre.
          message: switch (item.payment) {
            PendingPayment.heldByYadony => l.pendingDeliveryDeniedBlockedPaid,
            PendingPayment.cash => l.pendingDeliveryDeniedBlockedCash,
            PendingPayment.unknown => l.pendingDeliveryDeniedBlocked,
          },
        ),
        const SizedBox(height: DonySpacing.md),
        InfoNote(
          icon: Icons.gavel_rounded,
          title: l.pendingDeliveryDeniedContestTitle,
          body: l.pendingDeliveryDeniedContestBody,
        ),
        const SizedBox(height: DonySpacing.sm),
        InfoNote(
          icon: Icons.inventory_2_outlined,
          title: l.pendingDeliveryDeniedWithdrawTitle,
          body: l.pendingDeliveryDeniedWithdrawBody,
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
