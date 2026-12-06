import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/data/models/pending_confirmation.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/pending_confirmation_host.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_exits.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/counterpart_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/parcel_line.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/features/matching/presentation/widgets/bid_detail/parcel_photo_picker.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Écran 6 : « Avez-vous livré le colis de … ? » (voyageur). Photo de la
/// remise facultative ; chaque ligne d'information se masque quand le back
/// ne la sert pas.
class AskDeliveryScreen extends StatelessWidget {
  const AskDeliveryScreen({
    super.key,
    required this.item,
    this.photoPath,
    required this.submitting,
    this.busyAnswer,
    this.error,
    this.listChanged = false,
  });

  final PendingConfirmation item;
  final String? photoPath;
  final bool submitting;
  final PendingAnswer? busyAnswer;
  final AppException? error;
  final bool listChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bloc = context.read<PendingConfirmationBloc>();
    final exits = context.read<PendingExits>();
    final name = firstNameOf(item.counterpartName);
    final city = item.arrivalCity;
    final day = item.arrivalDate;
    final recipient = item.recipientName;
    final place = item.deliveryPlace;
    final photoFailed = error?.code == kDeliveryPhotoFailedCode;
    void answer(PendingAnswer a) =>
        bloc.add(PendingAnswerSubmitted(a, declarationId: item.declarationId));
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.sheet,
      badge: l.todoTileBadgeReplyNeeded,
      error: error,
      listChanged: listChanged,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingAskDeliveryYes,
            isLoading: busyAnswer == PendingAnswer.delivered,
            onPressed: submitting
                ? null
                : () => answer(PendingAnswer.delivered),
          ),
          DonyButton(
            label: l.pendingAskDeliveryNotYet,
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
          elidesFrenchDe(name)
              ? l.pendingAskDeliveryTitleElided(name)
              : l.pendingAskDeliveryTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        if (city != null && day != null) ...[
          const SizedBox(height: DonySpacing.sm),
          Text(
            l.pendingAskDeliveryArrived(
              city,
              formatDeclarationLongDay(l.localeName, day),
            ),
            style: muted,
          ),
        ],
        const SizedBox(height: DonySpacing.xs),
        Text(l.pendingAskDeliveryNoCode, style: muted),
        if (recipient != null || place != null) ...[
          const SizedBox(height: DonySpacing.base),
          if (recipient != null)
            CounterpartLine(
              name: recipient,
              title: l.pendingDeliveryFor(recipient),
              subtitle: place,
            )
          else
            Row(
              children: [
                Icon(Icons.place_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: DonySpacing.sm),
                Expanded(
                  child: Text(place!, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
        ],
        const SizedBox(height: DonySpacing.md),
        ParcelLine(
          tripLabel: item.tripLabel,
          summary: item.parcelSummary,
          trackingNumber: item.trackingNumber,
        ),
        const SizedBox(height: DonySpacing.base),
        ParcelPhotoPicker(
          title: l.pendingDeliveryPhotoTitle,
          help: l.pendingDeliveryPhotoHelp,
          photoPath: photoPath,
          busy: submitting,
          onTake: () => bloc.add(const PendingPhotoRequested()),
          onRemove: () => bloc.add(const PendingDeliveryPhotoRemoved()),
        ),
        if (photoFailed && photoPath != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const ValueKey('send-without-photo'),
              onPressed: submitting
                  ? null
                  : () {
                      bloc
                        ..add(const PendingDeliveryPhotoRemoved())
                        ..add(
                          PendingAnswerSubmitted(
                            PendingAnswer.delivered,
                            declarationId: item.declarationId,
                          ),
                        );
                    },
              child: Text(
                l.pendingSendWithoutPhoto,
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
      ],
    );
  }
}
