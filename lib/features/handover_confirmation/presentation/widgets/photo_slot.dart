import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/handover_confirmation/bloc/pending_confirmation_state.dart';
import 'package:dony/features/handover_confirmation/presentation/declaration_labels.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Emplacement photo d'un colis : vide, envoi en cours, miniature envoyée, ou
/// échec avec « Réessayer ».
class PhotoSlot extends StatelessWidget {
  const PhotoSlot({super.key, required this.target, required this.onTap});

  final PhotoTarget target;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final status = target.status;
    final tappable =
        status == PhotoSlotStatus.empty || status == PhotoSlotStatus.failed;
    final path = target.localPath;
    final Widget thumb = switch (status) {
      PhotoSlotStatus.uploading => const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      PhotoSlotStatus.done when path != null => Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            Icon(Icons.check_circle_rounded, color: cs.success),
      ),
      PhotoSlotStatus.done => Icon(
        Icons.check_circle_rounded,
        color: cs.success,
      ),
      PhotoSlotStatus.failed => Icon(
        Icons.error_outline_rounded,
        color: cs.error,
      ),
      PhotoSlotStatus.empty => Icon(
        Icons.photo_camera_outlined,
        color: cs.primary,
        semanticLabel: l.pendingPhotoSlot,
      ),
    };
    final statusLine = switch (status) {
      PhotoSlotStatus.done => Text(
        l.pendingPhotoTaken,
        style: theme.textTheme.bodySmall?.copyWith(color: cs.success),
      ),
      PhotoSlotStatus.failed => Text(
        '${l.pendingPhotoFailed} · ${l.commonRetry}',
        style: theme.textTheme.bodySmall?.copyWith(color: cs.error),
      ),
      _ => null,
    };
    return InkWell(
      onTap: tappable ? onTap : null,
      borderRadius: BorderRadius.circular(DonyRadius.card),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DonyRadius.card),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DonySpacing.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(DonyRadius.md),
                child: ColoredBox(
                  color: cs.surfaceContainerHighest,
                  child: SizedBox(width: 64, height: 64, child: thumb),
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target.counterpartName,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (target.parcelSummary.isNotEmpty)
                      Text(
                        localizedParcelSummary(l, target.parcelSummary),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ?statusLine,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
