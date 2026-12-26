import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';

/// Carte bleu nuit d'une roue en attente : compte à rebours, ou jour de retour
/// quand le plafond du mois est atteint, et interrupteur du rappel.
class WheelWaitingCard extends StatelessWidget {
  const WheelWaitingCard({
    super.key,
    required this.wheel,
    required this.serverNow,
    required this.onElapsed,
    required this.reminderEnabled,
    required this.onReminderChanged,
  });

  final Wheel wheel;
  final DateTime Function() serverNow;

  /// Attente finie : l'état se relit.
  final VoidCallback onElapsed;
  final bool reminderEnabled;

  /// `null` pendant l'enregistrement.
  final ValueChanged<bool>? onReminderChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    final capped = wheel.status == WheelStatus.monthlyCap;
    final at = capped ? wheel.capResetsAt : wheel.nextAt;
    final big = tt.displayLarge?.copyWith(
      color: DonyColors.neutral0,
      fontSize: 40,
      fontWeight: FontWeight.w800,
      height: 1.15,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Bleu nuit et blanc fixes dans les deux thèmes : carte de marque.
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DonySpacing.lg,
        DonySpacing.lg,
        DonySpacing.base,
        DonySpacing.md,
      ),
      decoration: BoxDecoration(
        color: DonyColors.ink800,
        borderRadius: BorderRadius.circular(DonyRadius.card),
        border: donyCardBorder(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            capped
                ? l.wheelCapReachedLabel
                : l.wheelNextChancesIn(wheel.chancesTotal),
            style: tt.bodyMedium?.copyWith(color: DonyColors.ink100),
          ),
          if (at != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: capped
                  ? Text(formatRewardDay(l, at), style: big)
                  : _Countdown(
                      until: at,
                      serverNow: serverNow,
                      onElapsed: onElapsed,
                      style: big,
                    ),
            ),
          const SizedBox(height: DonySpacing.md),
          const Divider(height: 1, color: DonyColors.ink500),
          const SizedBox(height: DonySpacing.xs),
          MergeSemantics(
            child: Row(
              children: [
                const DonyIcon('bell', size: 20, color: DonyColors.neutral0),
                const SizedBox(width: DonySpacing.md),
                Expanded(
                  child: Text(
                    l.wheelReminderLabel,
                    style: tt.bodyMedium?.copyWith(color: DonyColors.neutral0),
                  ),
                ),
                Switch(
                  key: const Key('wheel-reminder-switch'),
                  value: reminderEnabled,
                  activeTrackColor: DonyColors.blue500,
                  activeThumbColor: DonyColors.neutral0,
                  inactiveTrackColor: DonyColors.ink400,
                  inactiveThumbColor: DonyColors.neutral0,
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  onChanged: onReminderChanged,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Temps restant, calé sur l'heure du serveur.
class _Countdown extends StatefulWidget {
  const _Countdown({
    required this.until,
    required this.serverNow,
    required this.onElapsed,
    this.style,
  });

  final DateTime until;
  final DateTime Function() serverNow;
  final VoidCallback onElapsed;
  final TextStyle? style;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  /// Entre deux relectures quand le serveur répond encore « en attente ».
  static const _retryTicks = 15;

  late final ValueNotifier<Duration> _remaining = ValueNotifier(_read());
  late final Timer _timer;
  int _ticksToRetry = 0;

  Duration _read() => widget.until.difference(widget.serverNow());

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    _remaining.value = _read();
    if (_remaining.value > Duration.zero) return;
    if (_ticksToRetry-- > 0) return;
    _ticksToRetry = _retryTicks;
    widget.onElapsed();
  }

  @override
  void didUpdateWidget(_Countdown old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _ticksToRetry = 0;
  }

  @override
  void dispose() {
    _timer.cancel();
    _remaining.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Duration>(
    valueListenable: _remaining,
    builder: (context, remaining, _) => Text(
      formatCountdown(context.l10n, remaining),
      key: const Key('wheel-countdown'),
      style: widget.style,
    ),
  );
}

/// Objectifs qui donnent des chances tout de suite.
class WheelObjectivesCard extends StatelessWidget {
  const WheelObjectivesCard({
    super.key,
    required this.objectives,
    required this.onTap,
  });

  final List<WheelObjective> objectives;
  final ValueChanged<WheelObjectiveType> onTap;

  static (String icon, String label) _title(
    AppLocalizations l,
    WheelObjectiveType type,
  ) => switch (type) {
    WheelObjectiveType.parcelSent => ('package', l.wheelWinSendAction),
    WheelObjectiveType.tripFirstParcel => ('send', l.wheelObjectiveTrip),
    WheelObjectiveType.accountCompleted => ('user', l.wheelObjectiveAccount),
    WheelObjectiveType.paymentMethodAdded => (
      'credit-card',
      l.wheelObjectivePayment,
    ),
  };

  static String _reward(AppLocalizations l, WheelObjective objective) {
    if (objective.done) return l.wheelObjectiveDone;
    final chances = objective.chances;
    return switch (objective.type) {
      WheelObjectiveType.parcelSent => l.wheelObjectiveParcelReward(chances),
      WheelObjectiveType.tripFirstParcel => l.wheelObjectiveTripReward(chances),
      WheelObjectiveType.accountCompleted ||
      WheelObjectiveType.paymentMethodAdded => l.wheelObjectiveOnceReward(
        chances,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return DonyCard(
      padding: const EdgeInsets.symmetric(
        horizontal: DonySpacing.md,
        vertical: DonySpacing.sm,
      ),
      child: Column(
        children: [
          for (final (i, objective) in objectives.indexed)
            DonyListTile(
              key: Key('wheel-objective-${objective.type.wire}'),
              iconAsset: _title(l, objective.type).$1,
              iconColor: cs.primary,
              iconBgColor: cs.primaryContainer,
              label: _title(l, objective.type).$2,
              subtitle: _reward(l, objective),
              showDivider: i < objectives.length - 1,
              trailing: objective.done
                  ? DonyIcon('check', size: 18, color: cs.success)
                  : null,
              onTap: objective.done ? null : () => onTap(objective.type),
            ),
        ],
      ),
    );
  }
}

/// Entrée vers la roue en or, fermée ou prête.
class WheelGoldCard extends StatelessWidget {
  const WheelGoldCard({super.key, required this.gold, required this.onTap});

  final Wheel gold;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: DonyPressable(
        key: const Key('wheel-gold-card'),
        scale: 0.98,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(DonySpacing.base),
          decoration: BoxDecoration(
            color: DonyColors.ink800,
            borderRadius: BorderRadius.circular(DonyRadius.card),
            border: donyCardBorder(context),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: DonyColors.terra600,
                  shape: BoxShape.circle,
                ),
                child: const DonyIcon(
                  'gift',
                  size: 20,
                  color: DonyColors.neutral0,
                ),
              ),
              const SizedBox(width: DonySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.wheelGoldCardTitle,
                      style: tt.titleLarge?.copyWith(
                        color: DonyColors.neutral0,
                      ),
                    ),
                    const SizedBox(height: DonySpacing.xxs),
                    Text(
                      gold.isReady
                          ? l.wheelChancesToWin(gold.chancesLeft)
                          : l.wheelGoldCardBody,
                      style: tt.bodySmall?.copyWith(color: DonyColors.ink100),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DonySpacing.sm),
              const DonyIcon(
                'chevron-right',
                size: 18,
                color: DonyColors.ink100,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
