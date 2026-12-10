import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/company_stores/bloc/member_activity_bloc.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Activités d'un membre de l'équipe : les étapes du suivi qu'il a faites
/// sur les trajets de la société (colis reçu, remis, arrivé, livré), les
/// plus récentes d'abord, avec le libellé du back, le numéro du colis,
/// l'heure et le magasin. Jamais de nom de client, de téléphone ni de
/// montant.
///
/// Écran de lecture : pas d'action principale ; « Voir plus » en bas de la
/// liste tant qu'il reste des étapes. Back sans la fonction : l'écran se
/// referme.
class MemberActivityScreen extends StatelessWidget {
  const MemberActivityScreen({super.key, this.memberName});

  /// Prénom (ou pseudo) du membre, quand l'écran est ouvert depuis l'équipe.
  final String? memberName;

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile/team');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final name = memberName?.trim() ?? '';
    return BlocConsumer<MemberActivityBloc, MemberActivityState>(
      listenWhen: (p, c) =>
          (c.status == MemberActivityStatus.unavailable &&
              p.status != MemberActivityStatus.unavailable) ||
          (c.moreError != null && p.moreError == null),
      listener: (context, state) {
        if (state.status == MemberActivityStatus.unavailable) {
          _leave(context);
          return;
        }
        DonySnackbar.show(
          context,
          message: l.teamActivityMoreFailed,
          type: DonySnackbarType.warning,
        );
      },
      builder: (context, state) => DonyPageScaffold(
        title: name.isEmpty
            ? l.teamActivityTitle
            : l.teamActivityTitleNamed(name),
        scrollable: false,
        padding: EdgeInsets.zero,
        body: switch (state.status) {
          MemberActivityStatus.loading || MemberActivityStatus.unavailable =>
            const DonyEmptyState(type: DonyEmptyStateType.loading, title: ''),
          MemberActivityStatus.failure => DonyEmptyState(
            mascotte: DonyMascotteType.erreurLegere,
            type: DonyEmptyStateType.error,
            iconAsset: 'circle-alert',
            title: l.commonLoadError,
            description: ErrorPresenter.resolve(state.error, l10n: l).message,
            actionLabel: l.commonRetry,
            onAction: () => context.read<MemberActivityBloc>().add(
              const MemberActivityRequested(),
            ),
          ),
          MemberActivityStatus.loaded when state.items.isEmpty =>
            DonyEmptyState(
              mascotte: DonyMascotteType.assis,
              title: l.teamActivityEmptyTitle,
              description: l.teamActivityEmptyDescription,
            ),
          MemberActivityStatus.loaded => _ActivityList(state: state),
        },
      ),
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.state});

  final MemberActivityState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final items = state.items;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.xl,
      ),
      children: [
        Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(DonyRadius.card),
            border: donyCardBorder(context),
            boxShadow: DonyShadow.sm,
          ),
          child: Column(
            children: [
              for (final (i, item) in items.indexed) ...[
                _ActivityRow(
                  item: item,
                ).animate().fadeIn(delay: ((i % 20) * 30).ms, duration: 240.ms),
                if (i < items.length - 1) Divider(height: 1, color: cs.outline),
              ],
            ],
          ),
        ),
        if (!state.last) ...[
          const SizedBox(height: DonySpacing.base),
          DonyButton(
            label: l.teamActivityMore,
            variant: DonyButtonVariant.secondary,
            isLoading: state.loadingMore,
            onPressed: () => context.read<MemberActivityBloc>().add(
              const MemberActivityMoreRequested(),
            ),
          ),
        ],
      ],
    );
  }
}

/// Une étape : icône selon l'étape, libellé du back (« Arrivé au magasin ·
/// Cocody »), numéro du colis, heure et magasin.
class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item});

  final MemberActivityModel item;

  /// Icône de l'étape ; une étape inconnue (back plus récent) garde une
  /// icône neutre.
  static String _icon(String step) => switch (step) {
    'DEPART' => 'package',
    'TRANSIT' => 'plane',
    'STORE_ARRIVAL' => 'store',
    'ARRIVEE' => 'circle-check',
    _ => 'circle-dot',
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final label = item.stepLabel.trim().isEmpty
        ? l.teamActivityStepFallback
        : item.stepLabel.trim();
    final at = item.scannedAt;
    final when = at == null
        ? null
        : DateFormat.MMMd(l.localeName).add_Hm().format(at.toLocal());
    final number = item.trackingNumber.trim();
    final store = item.storeName?.trim() ?? '';
    final muted = tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DonySpacing.md + 2,
          vertical: DonySpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DonyIconContainer(
              iconAsset: _icon(item.step),
              backgroundColor: cs.primaryContainer,
              iconColor: cs.primary,
              borderRadius: DonyRadius.sm,
            ),
            const SizedBox(width: DonySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (number.isNotEmpty)
                    Text(l.teamActivityParcel(number), style: muted),
                  if (store.isNotEmpty) Text(store, style: muted),
                ],
              ),
            ),
            if (when != null) ...[
              const SizedBox(width: DonySpacing.sm),
              Text(when, style: muted, maxLines: 1, softWrap: false),
            ],
          ],
        ),
      ),
    );
  }
}
