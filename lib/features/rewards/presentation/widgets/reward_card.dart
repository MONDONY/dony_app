import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/features/rewards/presentation/widgets/reward_copy.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// « Jusqu'à -80 % sur vos frais », « -5 % sur votre envoi », « 2 € sur votre
/// solde ».
String rewardTitle(AppLocalizations l, Reward reward) => switch (reward.type) {
  RewardType.feeCode => feeDiscountLabel(l, reward.percent),
  RewardType.unknown => l.wheelSegmentReward,
  RewardType.priceCode => l.rewardPricePercent(reward.percent),
  RewardType.wallet => l.rewardWalletPrize(
    formatRewardAmount(l, reward.amount, reward.currency),
  ),
};

/// Fin d'un code : en jours quand elle approche, sinon la date.
String? rewardExpiryLabel(AppLocalizations l, Reward reward, DateTime now) {
  final expiresAt = reward.expiresAt;
  if (expiresAt == null) return null;
  final end = expiresAt.toLocal();
  final today = now.toLocal();
  // Jours du calendrier (UTC : insensible au changement d'heure).
  final days = DateTime.utc(
    end.year,
    end.month,
    end.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  if (days > 30) return l.rewardValidUntil(formatRewardDate(l, expiresAt));
  return l.rewardExpiresIn(days < 0 ? 0 : days);
}

class RewardCard extends StatelessWidget {
  const RewardCard({super.key, required this.reward, required this.filter});

  final Reward reward;
  final RewardStatusFilter filter;

  String? _origin(AppLocalizations l) => switch (reward.origin) {
    RewardOrigin.wheel => l.rewardOriginWheel,
    RewardOrigin.wheelGold => l.rewardOriginGold,
    RewardOrigin.referral => l.rewardOriginReferral,
    RewardOrigin.referralWelcome => l.rewardOriginWelcome,
    null => null,
  };

  /// « Gagné à la roue. Expire dans 13 jours. »
  String _detail(AppLocalizations l) {
    final origin = _origin(l);
    if (reward.type == RewardType.wallet) {
      final obtainedAt = reward.obtainedAt;
      return [
        if (origin != null && obtainedAt != null)
          l.rewardObtainedOn(origin, formatRewardDate(l, obtainedAt))
        else if (origin != null)
          '$origin.',
        l.rewardWalletUse,
      ].join(' ');
    }
    final date = switch (filter) {
      RewardStatusFilter.toUse => rewardExpiryLabel(l, reward, DateTime.now()),
      RewardStatusFilter.used when reward.usedAt != null => l.rewardUsedOn(
        formatRewardDate(l, reward.usedAt!),
      ),
      RewardStatusFilter.expired when reward.expiresAt != null =>
        l.rewardExpiredOn(formatRewardDate(l, reward.expiresAt!)),
      _ => null,
    };
    return [if (origin != null) '$origin.', ?date].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final code = reward.code;
    final usable = filter == RewardStatusFilter.toUse;
    final (String icon, Color color, Color background) = switch (reward) {
      Reward(type: RewardType.wallet) => (
        'wallet',
        cs.secondary,
        cs.secondaryContainer,
      ),
      Reward(origin: RewardOrigin.referral || RewardOrigin.referralWelcome) => (
        'user-plus',
        cs.success,
        cs.successLight,
      ),
      _ => ('ticket', cs.primary, cs.primaryContainer),
    };
    return DonyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: usable || code == null
                      ? background
                      : cs.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: DonyIcon(
                  icon,
                  size: 20,
                  color: usable || code == null ? color : cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rewardTitle(l, reward), style: tt.titleLarge),
                    const SizedBox(height: DonySpacing.xxs),
                    Text(
                      _detail(l),
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (code != null) ...[
            const SizedBox(height: DonySpacing.md),
            const Divider(height: 1),
            const SizedBox(height: DonySpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      color: usable ? cs.onSurface : cs.onSurfaceVariant,
                    ),
                  ),
                ),
                if (usable) ...[
                  const SizedBox(width: DonySpacing.sm),
                  Semantics(
                    label: l.wheelCopyCodeSemantics(code),
                    excludeSemantics: true,
                    button: true,
                    onTap: () =>
                        copyRewardCode(context, code, source: 'rewards'),
                    child: DonyButton(
                      key: Key('reward-copy-$code'),
                      label: l.commonCopy,
                      variant: DonyButtonVariant.secondary,
                      compact: true,
                      fullWidth: false,
                      onPressed: () =>
                          copyRewardCode(context, code, source: 'rewards'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
