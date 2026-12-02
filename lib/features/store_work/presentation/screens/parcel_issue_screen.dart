import 'dart:io';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/store_work/bloc/parcel_issue_cubit.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Signaler un problème » au guichet (maquette 13, spec §9), aux passages
/// 1 et 3 : quatre gros choix à icônes, une photo facultative, aucun texte à
/// écrire, un seul bouton « Envoyer » collé en bas. Signalement créé : la
/// feuille se ferme et un message le confirme. Le même déjà ouvert (200) :
/// la feuille le dit, sans second message de succès.
Future<void> openParcelIssue(
  BuildContext context, {
  required String number,
  required ParcelIssueCubit Function() create,
}) async {
  final l = context.l10n;
  final sent = await DonyBottomSheet.show<bool>(
    context,
    title: l.storeIssueTitle,
    analyticsName: 'store/parcel-issue',
    maskReplay: true,
    wrapper: (child) =>
        BlocProvider<ParcelIssueCubit>(create: (_) => create(), child: child),
    stickyBottom: const _IssueFooter(),
    child: ParcelIssueContent(number: number),
  );
  if (sent == true && context.mounted) {
    DonySnackbar.show(
      context,
      message: l.storeIssueSent,
      type: DonySnackbarType.success,
    );
  }
}

class ParcelIssueContent extends StatelessWidget {
  const ParcelIssueContent({super.key, required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return BlocConsumer<ParcelIssueCubit, ParcelIssueState>(
      listenWhen: (a, b) =>
          a.status != b.status && b.status == ParcelIssueStatus.sent,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) {
        final cubit = context.read<ParcelIssueCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              number.trim().isEmpty
                  ? l.storeIssueQuestionGeneric
                  : l.storeIssueQuestion(number),
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: DonySpacing.md),
            for (final row in const [
              [ParcelIssueReason.damaged, ParcelIssueReason.opened],
              [ParcelIssueReason.wrongParcel, ParcelIssueReason.missing],
            ]) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, reason) in row.indexed) ...[
                      if (i > 0) const SizedBox(width: DonySpacing.sm + 2),
                      Expanded(
                        child: _ReasonTile(
                          reason: reason,
                          selected: state.reason == reason,
                          onTap: () => cubit.selectReason(reason),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: DonySpacing.sm + 2),
            ],
            const SizedBox(height: DonySpacing.xs),
            _PhotoTile(state: state),
            if (state.photoFailed) ...[
              const SizedBox(height: DonySpacing.sm),
              Text(
                l.storeIssuePhotoFailed,
                style: tt.bodyMedium?.copyWith(color: cs.warning),
              ),
            ],
            if (state.status == ParcelIssueStatus.failure) ...[
              const SizedBox(height: DonySpacing.md),
              Text(
                ErrorPresenter.resolve(state.error, l10n: l).message,
                key: const Key('store-issue-error'),
                style: tt.bodyMedium?.copyWith(color: cs.error),
              ),
            ],
            if (state.status == ParcelIssueStatus.alreadyReported) ...[
              const SizedBox(height: DonySpacing.md),
              Container(
                key: const Key('store-issue-already'),
                padding: const EdgeInsets.all(DonySpacing.md),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(DonyRadius.lg),
                ),
                child: Row(
                  children: [
                    DonyIcon('info', size: 20, color: cs.primary),
                    const SizedBox(width: DonySpacing.sm),
                    Expanded(
                      child: Text(
                        l.storeIssueAlready,
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final ParcelIssueReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final (String label, String icon, Color color) = switch (reason) {
      ParcelIssueReason.damaged => (l.storeIssueDamaged, 'package', cs.warning),
      ParcelIssueReason.opened => (l.storeIssueOpened, 'lock-open', cs.error),
      ParcelIssueReason.wrongParcel => (
        l.storeIssueWrongParcel,
        'arrow-left-right',
        cs.tertiary,
      ),
      ParcelIssueReason.missing => (
        l.storeIssueMissing,
        'search-x',
        cs.primary,
      ),
    };
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? cs.primaryContainer : cs.surface,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
        child: InkWell(
          key: Key('store-issue-${reason.wire}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(DonyRadius.lg),
          child: Container(
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.all(DonySpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DonyRadius.lg),
              border: Border.all(
                color: selected ? cs.primary : cs.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(DonyRadius.md),
                  ),
                  child: DonyIcon(icon, size: 22, color: color),
                ),
                const SizedBox(height: DonySpacing.sm),
                Text(
                  label,
                  style: tt.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// « Prendre une photo » (facultatif) ; une fois prise, sa miniature et
/// « Retirer la photo ».
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.state});

  final ParcelIssueState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cubit = context.read<ParcelIssueCubit>();
    final path = state.photoPath;
    final busy = state.status == ParcelIssueStatus.submitting;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(DonyRadius.lg),
      child: InkWell(
        key: const Key('store-issue-photo'),
        onTap: busy ? null : cubit.takePhoto,
        borderRadius: BorderRadius.circular(DonyRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(DonySpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DonyRadius.lg),
            border: Border.all(color: cs.outline),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(DonyRadius.md),
                child: path == null
                    ? Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        color: cs.surfaceContainerHighest,
                        child: DonyIcon(
                          'camera',
                          size: 22,
                          color: cs.onSurfaceVariant,
                        ),
                      )
                    : Image.file(
                        File(path),
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const SizedBox(width: 40, height: 40),
                      ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      path == null ? l.storeIssuePhoto : l.storeIssuePhotoAdded,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l.storeIssuePhotoHint,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (path != null)
                IconButton(
                  key: const Key('store-issue-photo-remove'),
                  tooltip: l.storeIssuePhotoRemove,
                  onPressed: busy ? null : cubit.removePhoto,
                  icon: DonyIcon('x', size: 18, color: cs.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pied collé : « Envoyer », ou « Fermer » une fois le signalement déjà
/// ouvert reconnu.
class _IssueFooter extends StatelessWidget {
  const _IssueFooter();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return BlocBuilder<ParcelIssueCubit, ParcelIssueState>(
      builder: (context, state) {
        if (state.status == ParcelIssueStatus.alreadyReported) {
          return DonyButton(
            key: const Key('store-issue-close'),
            label: l.commonClose,
            variant: DonyButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.storeIssueNotice,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: DonySpacing.sm),
            DonyButton(
              key: const Key('store-issue-send'),
              label: l.commonSend,
              iconAsset: 'flag',
              isLoading: state.status == ParcelIssueStatus.submitting,
              onPressed: state.canSubmit
                  ? context.read<ParcelIssueCubit>().submit
                  : null,
            ),
          ],
        );
      },
    );
  }
}
