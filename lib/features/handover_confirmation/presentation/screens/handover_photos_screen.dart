import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_bloc.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_event.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/confirmation_frame.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/photo_slot.dart';
import 'package:dony/features/handover_confirmation/presentation/widgets/stacked_actions.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Photos facultatives après une remise confirmée : écran 4 pour un colis,
/// écran 2b pour plusieurs. La remise est déjà acquise : une photo qui
/// échoue n'empêche pas de terminer.
class HandoverPhotosScreen extends StatelessWidget {
  const HandoverPhotosScreen({super.key, required this.step});

  final PendingPhotos step;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final bloc = context.read<PendingConfirmationBloc>();
    void finish() => bloc.add(const PendingPhotosFinished());
    void take(String id) => bloc.add(PendingPhotoRequested(declarationId: id));
    final skip = TextButton(
      onPressed: step.busy ? null : finish,
      child: Text(l.pendingPhotoSkip, maxLines: 1, softWrap: false),
    );
    final targets = step.targets;
    if (targets.length == 1) {
      return _SinglePhoto(
        target: targets.single,
        skip: skip,
        onTake: () => take(targets.single.declarationId),
        onFinish: finish,
      );
    }
    final theme = Theme.of(context);
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.page,
      badge: l.pendingPhotosBadge(targets.length),
      badgeType: DonyBadgeType.success,
      topAction: skip,
      actions: StackedActions(
        children: [
          DonyButton(
            label: l.pendingPhotoDone,
            onPressed: step.busy ? null : finish,
          ),
          DonyButton(
            label: l.pendingPhotosSkipAll,
            variant: DonyButtonVariant.ghost,
            onPressed: step.busy ? null : finish,
          ),
        ],
      ),
      children: [
        Text(l.pendingPhotosTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.pendingPhotosBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        for (final target in targets) ...[
          PhotoSlot(target: target, onTap: () => take(target.declarationId)),
          const SizedBox(height: DonySpacing.md),
        ],
      ],
    );
  }
}

class _SinglePhoto extends StatelessWidget {
  const _SinglePhoto({
    required this.target,
    required this.skip,
    required this.onTake,
    required this.onFinish,
  });

  final PhotoTarget target;
  final Widget skip;
  final VoidCallback onTake;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final name = firstNameOf(target.counterpartName);
    final status = target.status;
    final path = target.localPath;
    return ConfirmationFrame(
      style: ConfirmationFrameStyle.page,
      badge: l.pendingPhotoOptional,
      badgeType: DonyBadgeType.info,
      topAction: skip,
      actions: status == PhotoSlotStatus.done
          ? DonyButton(label: l.pendingPhotoDone, onPressed: onFinish)
          : DonyButton(
              label: l.pendingPhotoTake,
              icon: Icons.photo_camera_outlined,
              isLoading: status == PhotoSlotStatus.uploading,
              onPressed: onTake,
            ),
      children: [
        Text(
          elidesFrenchDe(name)
              ? l.pendingPhotoTitleElided(name)
              : l.pendingPhotoTitle(name),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          l.pendingPhotoHelp,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        // Cadre de visée : l'appareil photo est celui du système.
        AspectRatio(
          aspectRatio: 4 / 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(DonyRadius.card),
              border: Border.all(color: cs.outlineVariant, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(DonyRadius.card),
              child: switch (status) {
                PhotoSlotStatus.done when path != null => Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.check_circle_rounded,
                    color: cs.success,
                    size: 48,
                  ),
                ),
                PhotoSlotStatus.uploading => const Center(
                  child: CircularProgressIndicator(),
                ),
                _ => Icon(
                  Icons.inventory_2_outlined,
                  color: cs.onSurfaceVariant,
                  size: 48,
                ),
              },
            ),
          ),
        ),
        const SizedBox(height: DonySpacing.md),
        if (status == PhotoSlotStatus.done)
          Row(
            children: [
              Icon(Icons.check_circle_rounded, color: cs.success, size: 18),
              const SizedBox(width: DonySpacing.xs),
              Text(
                l.pendingPhotoTaken,
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.success),
              ),
            ],
          )
        else if (status == PhotoSlotStatus.failed)
          Text(
            l.pendingPhotoFailed,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.error),
          ),
      ],
    );
  }
}
