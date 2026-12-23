import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/rewards_routes.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/features/rewards/presentation/widgets/reward_copy.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Feuille du gain. Rend l'écran à ouvrir quand la personne choisit d'en
/// profiter tout de suite (envoyer un colis, voir son solde), `null` sinon.
Future<String?> showWheelWinSheet(
  BuildContext context, {
  required WheelSpin spin,
  WheelRules? rules,
}) async {
  final l = context.l10n;
  final (label, route) = switch (spin.prize.type) {
    WheelPrizeType.wallet => (l.wheelWinWalletAction, '/payments/wallet'),
    WheelPrizeType.unknown ||
    WheelPrizeType.none => (l.wheelWinRewardAction, kRewardsRoute),
    WheelPrizeType.feeCode => (l.wheelWinSendAction, '/parcels/send-intro'),
  };
  final used = await DonyBottomSheet.show<bool>(
    context,
    analyticsName: 'wheel/win',
    stickyBottom: Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DonyButton(
            key: const Key('wheel-win-use'),
            label: label,
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: DonySpacing.sm),
          DonyButton(
            key: const Key('wheel-win-later'),
            label: l.commonLater,
            variant: DonyButtonVariant.secondary,
            onPressed: () => Navigator.of(sheet).pop(false),
          ),
        ],
      ),
    ),
    child: _WinContent(spin: spin, rules: rules),
  );
  return (used ?? false) ? route : null;
}

class _WinContent extends StatelessWidget {
  const _WinContent({required this.spin, this.rules});

  final WheelSpin spin;
  final WheelRules? rules;

  /// « À utiliser avant le…, une seule fois. Frais minimum de 1 € par envoi. »
  String _terms(AppLocalizations l) {
    final expiresAt = spin.expiresAt;
    final use = expiresAt == null
        ? l.wheelWinOnce
        : l.wheelWinExpiry(formatRewardDate(l, expiresAt));
    // « Frais offerts » efface aussi le minimum.
    if (spin.prize.percent >= 100) return use;
    final minimum = rules?.minimumFeeAmount;
    final fee = minimum == null
        ? l.wheelMinimumFeeUnknown
        : l.wheelMinimumFee(
            formatRewardAmount(l, minimum, rules?.minimumFeeCurrency),
          );
    return '$use $fee';
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isWallet = spin.prize.type == WheelPrizeType.wallet;
    final isCode = spin.prize.type == WheelPrizeType.feeCode;
    final code = spin.code;
    final muted = tt.bodyMedium?.copyWith(
      color: cs.onSurfaceVariant,
      height: 1.45,
    );
    return Column(
      children: [
        const SizedBox(height: DonySpacing.sm),
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isWallet ? cs.secondaryContainer : cs.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: DonyIcon(
            isWallet
                ? 'wallet'
                : isCode
                ? 'ticket'
                : 'gift',
            size: 26,
            color: isWallet ? cs.secondary : cs.primary,
          ),
        ),
        const SizedBox(height: DonySpacing.base),
        Text(
          wheelWinTitle(l, spin.prize),
          key: const Key('wheel-win-title'),
          textAlign: TextAlign.center,
          style: tt.displaySmall?.copyWith(height: 1.2),
        ),
        const SizedBox(height: DonySpacing.sm),
        Text(
          isWallet
              ? l.wheelWinWalletBody
              : isCode
              ? l.wheelWinCodeBody
              : l.wheelWinRewardBody,
          textAlign: TextAlign.center,
          style: muted,
        ),
        if (code != null) ...[
          const SizedBox(height: DonySpacing.base),
          _CodeRow(code: code),
        ],
        if (isCode) ...[
          const SizedBox(height: DonySpacing.base),
          Text(
            _terms(l),
            key: const Key('wheel-win-terms'),
            textAlign: TextAlign.center,
            style: muted,
          ),
        ],
      ],
    );
  }
}

class _CodeRow extends StatelessWidget {
  const _CodeRow({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Rayons concentriques : 14 (bouton) + 6 (marge) = 20.
    return Container(
      padding: const EdgeInsets.fromLTRB(DonySpacing.base, 6, 6, 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(DonyRadius.field),
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                code,
                maxLines: 1,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(letterSpacing: 0.4),
              ),
            ),
          ),
          const SizedBox(width: DonySpacing.sm),
          Semantics(
            button: true,
            label: context.l10n.wheelCopyCodeSemantics(code),
            excludeSemantics: true,
            child: DonyPressable(
              key: const Key('wheel-win-copy'),
              onTap: () => copyRewardCode(context, code, source: 'win_sheet'),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(DonyRadius.lg),
                ),
                child: DonyIcon('copy', size: 18, color: cs.primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
