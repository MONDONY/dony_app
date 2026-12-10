import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_screen.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/counterpart_line.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 2 : remises à confirmer par le voyageur pour un trajet, une ligne
/// par colis avec « Pas reçu » / « Reçu ».
class ConfirmHandoverListScreen extends StatelessWidget {
  const ConfirmHandoverListScreen({
    super.key,
    required this.screen,
    this.error,
    this.listChanged = false,
  });

  final HandoverGroupScreen screen;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final items = screen.items;
    final count = items.length;
    final exits = context.read<PendingExits>();
    final bloc = context.read<PendingConfirmationBloc>();
    final single = count == 1 ? items.single : null;
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.page,
      badge: l.pendingConfirmHandoverBadge(count),
      error: error,
      listChanged: listChanged,
      actions: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // « J'ai tout reçu » n'a de sens qu'à partir de deux colis.
          if (count > 1) ...[
            DonyButton(
              label: l.pendingReceivedAll,
              onPressed: () =>
                  bloc.add(const PendingStepRequested(PendingCertifyAll())),
            ),
            const SizedBox(height: DonySpacing.sm),
          ],
          Text(
            l.pendingConfirmHandoverFootnote,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      exits: ConfirmationExits(
        firstName: single?.counterpartName,
        toMessages: single == null,
        onWrite: single == null
            ? exits.openMessages
            : () => exits.writeTo(single.bidId!),
        onSupport: exits.openSupport,
      ),
      children: [
        Text(
          l.pendingConfirmHandoverTitle(count),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.pendingConfirmHandoverBody(count, items.first.tripLabel),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        for (final item in items) ...[
          _ParcelToConfirm(
            item: item,
            onDenied: () => bloc.add(
              PendingStepRequested(PendingDenyOne(item.declarationId!)),
            ),
            onReceived: () => bloc.add(
              PendingStepRequested(PendingConfirmOne(item.declarationId!)),
            ),
          ),
          const SizedBox(height: DonySpacing.md),
        ],
      ],
    );
  }
}

class _ParcelToConfirm extends StatelessWidget {
  const _ParcelToConfirm({
    required this.item,
    required this.onDenied,
    required this.onReceived,
  });

  final PendingConfirmation item;
  final VoidCallback onDenied;
  final VoidCallback onReceived;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final declaredAt = item.declaredAt;
    final summary = localizedParcelSummary(l, item.parcelSummary);
    final subtitle = declaredAt == null
        ? summary
        : l.pendingParcelDeclaredOn(
            summary,
            formatDeclarationDay(l.localeName, declaredAt),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
        boxShadow: DonyShadow.sm,
      ),
      child: Padding(
        padding: const EdgeInsets.all(DonySpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CounterpartLine(
              name: item.counterpartName,
              avatarUrl: item.counterpartAvatarUrl,
              subtitle: subtitle,
            ),
            const SizedBox(height: DonySpacing.md),
            Row(
              children: [
                Expanded(
                  child: DonyButton(
                    label: l.pendingNotReceived,
                    variant: DonyButtonVariant.secondary,
                    flat: true,
                    onPressed: onDenied,
                  ),
                ),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: DonyButton(
                    label: l.pendingReceived,
                    flat: true,
                    onPressed: onReceived,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
