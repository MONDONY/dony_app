import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/error_presenter.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/rewards/bloc/wheel_rules_cubit.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Règles et chances de gain d'une roue, telles que réglées par le serveur.
class WheelRulesScreen extends StatelessWidget {
  const WheelRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cubit = context.read<WheelRulesCubit>();
    return Scaffold(
      appBar: DonyAppBar(
        title: cubit.kind == WheelKind.gold
            ? l.wheelRulesGoldTitle
            : l.wheelRulesTitle,
      ),
      body: BlocBuilder<WheelRulesCubit, WheelRulesState>(
        builder: (context, state) {
          final rules = state.rules;
          if (rules != null) return _Rules(rules: rules, kind: cubit.kind);
          final error = state.error;
          if (error == null) return const DonyDetailSkeleton();
          return Center(
            child: DonyEmptyState(
              type: DonyEmptyStateType.error,
              title: l.commonSomethingWentWrong,
              description: ErrorPresenter.resolve(error, l10n: l).message,
              actionLabel: l.commonRetry,
              onAction: () => unawaited(cubit.load()),
            ),
          );
        },
      ),
    );
  }
}

class _Rules extends StatelessWidget {
  const _Rules({required this.rules, required this.kind});

  final WheelRules rules;
  final WheelKind kind;

  /// Une phrase par règle connue ; un réglage absent n'est pas inventé.
  List<String> _lines(AppLocalizations l) {
    final minimum = rules.minimumFeeAmount;
    return [
      kind == WheelKind.gold ? l.wheelRuleGoldFree : l.wheelRuleFree,
      if (rules.chances case final n?) l.wheelRuleChances(n),
      if (rules.cooldownMinutes case final minutes?)
        l.wheelRuleCooldown(formatCooldown(l, minutes)),
      if (rules.chancesExpiryDays case final days?) l.wheelRuleExpiry(days),
      if (rules.monthlyWinCap case final cap?) l.wheelRuleCap(cap),
      if (minimum != null)
        l.wheelRuleMinimumFee(
          formatRewardAmount(l, minimum, rules.minimumFeeCurrency),
        ),
      if (rules.codeValidityDays case final days?)
        l.wheelRuleCodeValidity(days),
      if (rules.minAge case final age?) l.wheelRuleAge(age),
      l.wheelRulePersonal,
      l.wheelRuleOneAccount,
      l.wheelRuleServer,
      l.wheelRuleStores,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.base,
        DonySpacing.xxl,
      ),
      children: [
        Text(l.wheelRulesOdds, style: tt.titleLarge),
        const SizedBox(height: DonySpacing.md),
        DonyCard(
          padding: const EdgeInsets.symmetric(horizontal: DonySpacing.base),
          child: Column(
            children: [
              for (final (i, odds) in rules.odds.indexed) ...[
                if (i > 0) const Divider(height: 1),
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: DonySpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            wheelPrizeLabel(l, odds.prize),
                            style: tt.bodyMedium,
                          ),
                        ),
                        const SizedBox(width: DonySpacing.md),
                        Text(
                          formatBasisPoints(l, odds.probabilityBp),
                          style: tt.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.xl),
        Text(l.wheelRulesHow, style: tt.titleLarge),
        const SizedBox(height: DonySpacing.md),
        DonyCard(
          child: Column(
            children: [
              for (final (i, line) in _lines(l).indexed) ...[
                if (i > 0) const SizedBox(height: DonySpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: DonySpacing.xxs),
                      child: DonyIcon('check', size: 18, color: cs.primary),
                    ),
                    const SizedBox(width: DonySpacing.md),
                    Expanded(
                      child: Text(
                        line,
                        style: tt.bodyMedium?.copyWith(height: 1.45),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        Text(
          l.wheelRuleOrganizer,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('wheel-rules-terms'),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, kDonyMinTapTarget),
            ),
            onPressed: () => unawaited(context.push('/legal/terms')),
            child: Text(l.wheelRuleTermsLink, maxLines: 1),
          ),
        ),
      ],
    );
  }
}
