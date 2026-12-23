import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/profile/bloc/profile_refresh_signal.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/rewards_routes.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Lignes « Roue des récompenses » et « Mes récompenses » de Moi › Mes
/// avantages. La première demande une roue ouverte, la seconde survit à sa
/// fermeture. L'écran Profil n'attend jamais cette lecture et n'en montre pas
/// l'échec.
class ProfileRewardsTiles extends StatefulWidget {
  const ProfileRewardsTiles({super.key});

  @override
  State<ProfileRewardsTiles> createState() => _ProfileRewardsTilesState();
}

class _ProfileRewardsTilesState extends State<ProfileRewardsTiles> {
  late final WheelsCubit _wheels = context.read<WheelsCubit>();

  @override
  void initState() {
    super.initState();
    profileRefreshRequested.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    profileRefreshRequested.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => unawaited(_wheels.load());

  Future<void> _open(String location) async {
    await context.push<Object?>(location);
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<WheelsCubit, WheelsState>(
    builder: (context, state) {
      final overview = state.overview;
      if (overview == null || !state.rewardsVisible) {
        return const SizedBox.shrink();
      }
      final l = context.l10n;
      final cs = Theme.of(context).colorScheme;
      // La roue prête d'abord ; à défaut, la roue normale si elle est ouverte.
      final kind =
          overview.normal.isClosed ||
              (!overview.normal.isReady && overview.gold.isReady)
          ? WheelKind.gold
          : WheelKind.normal;
      final wheel = overview.wheel(kind);
      return Column(
        children: [
          if (state.wheelVisible)
            DonyListTile(
              key: const Key('profile-wheel'),
              iconAsset: 'wheel',
              iconColor: cs.primary,
              iconBgColor: cs.primaryContainer,
              label: kind == WheelKind.gold ? l.wheelGoldTitle : l.wheelTitle,
              subtitle: _subtitle(l, wheel, _wheels.serverNow()),
              trailing: wheel.isReady ? const _PlayPill() : null,
              onTap: () => unawaited(_open(wheelLocation(kind))),
            ),
          DonyListTile(
            key: const Key('profile-rewards'),
            iconAsset: 'gift',
            iconColor: cs.secondary,
            iconBgColor: cs.secondaryContainer,
            label: l.rewardsTitle,
            subtitle: l.rewardsToUseCount(overview.rewardsToUse),
            onTap: () => unawaited(_open(kRewardsRoute)),
          ),
        ],
      );
    },
  );

  static String? _subtitle(AppLocalizations l, Wheel wheel, DateTime now) =>
      switch (wheel.status) {
        WheelStatus.ready => l.wheelChancesToWin(wheel.chancesLeft),
        WheelStatus.waiting when wheel.nextAt != null => l.wheelBackAt(
          formatWheelReturn(l, wheel.nextAt!, now),
        ),
        WheelStatus.monthlyCap when wheel.capResetsAt != null => l.wheelBackOn(
          formatRewardDay(l, wheel.capResetsAt!),
        ),
        WheelStatus.ageRequired => l.wheelAgeTitle,
        WheelStatus.locked => l.wheelGoldCardBody,
        WheelStatus.suspended => l.wheelPausedShort,
        _ => null,
      };
}

class _PlayPill extends StatelessWidget {
  const _PlayPill();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(DonyRadius.full),
      ),
      child: Text(
        context.l10n.wheelPlayAction,
        maxLines: 1,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: cs.onPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
