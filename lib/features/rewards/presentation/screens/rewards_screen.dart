import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/features/rewards/bloc/rewards_cubit.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/presentation/widgets/reward_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// « Mes récompenses » : codes à utiliser, utilisés et expirés.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  static String _tab(AppLocalizations l, RewardStatusFilter filter) =>
      switch (filter) {
        RewardStatusFilter.toUse => l.rewardsTabToUse,
        RewardStatusFilter.used => l.rewardsTabUsed,
        RewardStatusFilter.expired => l.rewardsTabExpired,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<RewardsCubit>();
    return Scaffold(
      appBar: DonyAppBar(title: l.rewardsTitle),
      body: BlocBuilder<RewardsCubit, RewardsState>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                DonySpacing.base,
                DonySpacing.md,
                DonySpacing.base,
                DonySpacing.sm,
              ),
              child: Row(
                spacing: DonySpacing.sm,
                children: [
                  for (final filter in RewardStatusFilter.values)
                    DonyChip(
                      key: Key('rewards-tab-${filter.wire}'),
                      label: _tab(l, filter),
                      singleLine: true,
                      selected: state.filter == filter,
                      onTap: () => unawaited(cubit.select(filter)),
                    ),
                ],
              ),
            ),
            Expanded(child: _RewardsList(state: state)),
          ],
        ),
      ),
    );
  }
}

class _RewardsList extends StatelessWidget {
  const _RewardsList({required this.state});

  final RewardsState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<RewardsCubit>();
    final rewards = state.rewards;
    if (rewards == null) {
      final error = state.error;
      if (error == null) {
        return ListView(
          padding: const EdgeInsets.all(DonySpacing.base),
          physics: const NeverScrollableScrollPhysics(),
          children: const [
            DonyListCardSkeleton(),
            SizedBox(height: DonySpacing.md),
            DonyListCardSkeleton(),
          ],
        );
      }
      return Center(
        child: DonyEmptyState(
          type: DonyEmptyStateType.error,
          title: l.commonSomethingWentWrong,
          description: ErrorPresenter.resolve(error, l10n: l).message,
          actionLabel: l.commonRetry,
          onAction: () => unawaited(cubit.select(state.filter)),
        ),
      );
    }
    if (rewards.isEmpty) {
      return Center(
        child: DonyEmptyState(
          iconAsset: 'gift',
          title: switch (state.filter) {
            RewardStatusFilter.toUse => l.rewardsEmptyToUse,
            RewardStatusFilter.used => l.rewardsEmptyUsed,
            RewardStatusFilter.expired => l.rewardsEmptyExpired,
          },
          description: state.filter == RewardStatusFilter.toUse
              ? l.rewardsEmptyToUseBody
              : null,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        final failure = await cubit.select(state.filter);
        if (failure != null && context.mounted) {
          unawaited(ErrorPresenter.show(context, failure));
        }
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.extentAfter < 300) unawaited(cubit.loadMore());
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            DonySpacing.base,
            DonySpacing.sm,
            DonySpacing.base,
            DonySpacing.xxl,
          ),
          itemCount: rewards.length + (state.loadingMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: DonySpacing.md),
          itemBuilder: (_, i) => i < rewards.length
              ? RewardCard(
                  key: ValueKey(rewards[i].id),
                  reward: rewards[i],
                  filter: state.filter,
                )
              : const DonyListCardSkeleton(),
        ),
      ),
    );
  }
}
