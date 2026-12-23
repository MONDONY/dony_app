import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/features/rewards/bloc/reward_codes_cubit.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/presentation/widgets/reward_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Codes à utiliser proposés sous une saisie de code promo. Rien sans code :
/// ni chargement ni erreur, la saisie n'en dépend pas.
class RewardCodeSuggestions extends StatelessWidget {
  const RewardCodeSuggestions({super.key, required this.onSelected});

  final ValueChanged<String> onSelected;

  static const _max = 3;

  @override
  Widget build(BuildContext context) {
    if (!getIt.isRegistered<RewardCodesCubit>()) return const SizedBox.shrink();
    return BlocProvider(
      create: (_) {
        final cubit = getIt<RewardCodesCubit>();
        unawaited(cubit.load());
        return cubit;
      },
      child: BlocBuilder<RewardCodesCubit, List<Reward>>(
        builder: (context, codes) {
          if (codes.isEmpty) return const SizedBox.shrink();
          final l = context.l10n;
          final cs = Theme.of(context).colorScheme;
          final shown = codes.take(_max).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: DonySpacing.base),
              Text(
                l.rewardCodesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: DonySpacing.xs),
              for (final (i, reward) in shown.indexed)
                DonyListTile(
                  key: Key('reward-code-${reward.code}'),
                  iconAsset: 'ticket',
                  iconColor: cs.primary,
                  iconBgColor: cs.primaryContainer,
                  label: rewardTitle(l, reward),
                  subtitle: [
                    reward.code!,
                    ?rewardExpiryLabel(l, reward, DateTime.now()),
                  ].join(' · '),
                  showDivider: i < shown.length - 1,
                  onTap: () => onSelected(reward.code!),
                ),
            ],
          );
        },
      ),
    );
  }
}
