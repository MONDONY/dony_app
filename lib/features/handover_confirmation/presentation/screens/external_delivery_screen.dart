import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran HY8 : « Avez-vous livré ce colis ? » (voyageur, colis hors Yadony
/// arrivé). Trois réponses empilées : « Livré », « Pas encore » (la question
/// revient à `snoozedUntil`), « Rendu à l'expéditeur ». Aucun montant ni
/// paiement : le colis est hors Yadony. Pas de conversation (aucune offre) :
/// seule la sortie Support est offerte.
class ExternalDeliveryScreen extends StatelessWidget {
  const ExternalDeliveryScreen({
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
    // La ligne n'a pas de déclaration : le bloc répond sur l'écran seul.
    void answer(PendingAnswer a) => bloc.add(PendingAnswerSubmitted(a));
    final recipient = item.recipientName;
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.sheet,
      badge: l.todoTileBadgeReplyNeeded,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.externalDeliveryYes,
            isLoading: busyAnswer == PendingAnswer.delivered,
            onPressed: submitting
                ? null
                : () => answer(PendingAnswer.delivered),
          ),
          DonyButton(
            label: l.externalDeliveryNotYet,
            variant: DonyButtonVariant.secondary,
            isLoading: busyAnswer == PendingAnswer.notYet,
            onPressed: submitting ? null : () => answer(PendingAnswer.notYet),
          ),
          DonyButton(
            label: l.externalDeliveryReturned,
            variant: DonyButtonVariant.secondary,
            isLoading: busyAnswer == PendingAnswer.returned,
            onPressed: submitting ? null : () => answer(PendingAnswer.returned),
          ),
        ],
      ),
      exits: Center(
        child: ExitLink(
          key: const ValueKey('pending-exit-support'),
          icon: Icons.support_agent_rounded,
          label: l.pendingExitSupport,
          onTap: exits.openSupport,
        ),
      ),
      children: [
        Text(l.externalDeliveryTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: DonySpacing.base),
        ParcelLine(
          badge: const ExternalBadge(),
          tripLabel: item.tripLabel,
          summary: item.parcelSummary,
          recipient: recipient,
          trackingNumber: item.trackingNumber,
        ),
      ],
    );
  }
}
