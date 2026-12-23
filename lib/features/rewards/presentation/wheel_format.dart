import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:intl/intl.dart';

/// « 2 € », « €2 » : montant d'un gain, sans décimales quand il est rond.
String formatRewardAmount(
  AppLocalizations l,
  double amount,
  String? currency,
) => CurrencyFormatter.format(
  amount,
  SupportedCurrency.fromCodeOrDefault(currency),
  locale: l.localeName,
  compact: true,
);

/// Libellé court écrit sur une case de la roue.
String wheelSegmentLabel(AppLocalizations l, WheelPrize prize) =>
    switch (prize.type) {
      WheelPrizeType.unknown => l.wheelSegmentReward,
      WheelPrizeType.none => l.wheelSegmentLost,
      WheelPrizeType.feeCode when prize.percent >= 100 => l.wheelSegmentFree,
      WheelPrizeType.feeCode => l.wheelSegmentPercent(prize.percent),
      WheelPrizeType.wallet => formatRewardAmount(
        l,
        prize.amount,
        prize.currency,
      ),
    };

/// « Jusqu'à -80 % sur vos frais », « Frais offerts ».
String feeDiscountLabel(AppLocalizations l, int percent) =>
    percent >= 100 ? l.rewardFeeFree : l.rewardFeePercent(percent);

/// Lot écrit en entier (chances de gain).
String wheelPrizeLabel(AppLocalizations l, WheelPrize prize) =>
    switch (prize.type) {
      WheelPrizeType.unknown => l.wheelSegmentReward,
      WheelPrizeType.none => l.wheelSegmentLost,
      WheelPrizeType.feeCode => feeDiscountLabel(l, prize.percent),
      WheelPrizeType.wallet => l.rewardWalletPrize(
        formatRewardAmount(l, prize.amount, prize.currency),
      ),
    };

/// Points de base en pourcentage : 200 → « 2 % », 1250 → « 12,5 % ».
String formatBasisPoints(AppLocalizations l, int basisPoints) =>
    l.wheelOddsPercent(
      NumberFormat('0.##', l.localeName).format(basisPoints / 100),
    );

/// Durée de l'attente entre deux séries : « 5 heures », « 1 h 30 », « 2 jours ».
String formatCooldown(AppLocalizations l, int minutes) {
  if (minutes >= 1440 && minutes % 1440 == 0) {
    return l.wheelDurationDays(minutes ~/ 1440);
  }
  if (minutes % 60 == 0) return l.wheelDurationHours(minutes ~/ 60);
  if (minutes < 60) return l.wheelDurationMinutes(minutes);
  return l.wheelCountdownHours(minutes ~/ 60, minutes % 60);
}

/// Compte à rebours : « 2 j 4 h », « 4 h 59 min », « 12 min », « 45 s ».
/// Arrondi à la minute du dessous, comme une montre.
String formatCountdown(AppLocalizations l, Duration remaining) {
  final seconds = remaining.inSeconds < 0 ? 0 : remaining.inSeconds;
  if (seconds < 60) return l.wheelCountdownSeconds(seconds);
  final minutes = seconds ~/ 60;
  if (minutes < 60) return l.wheelCountdownMinutes(minutes);
  final hours = minutes ~/ 60;
  if (hours < 48) return l.wheelCountdownHours(hours, minutes % 60);
  return l.wheelCountdownDays(hours ~/ 24, hours % 24);
}

/// « 5 janvier 2027 » / « January 5, 2027 ».
String formatRewardDate(AppLocalizations l, DateTime date) =>
    _ordinal(l, date, DateFormat.yMMMMd(l.localeName));

/// « 1er janvier » / « January 1 » : retour de la roue, à moins d'un mois.
String formatRewardDay(AppLocalizations l, DateTime date) =>
    _ordinal(l, date, DateFormat.MMMMd(l.localeName));

/// Le premier du mois s'écrit « 1er » en français, ce qu'`intl` ne fait pas ;
/// le plafond de gains se remet à zéro ce jour-là.
String _ordinal(AppLocalizations l, DateTime date, DateFormat format) {
  final local = date.toLocal();
  final text = format.format(local);
  return l.localeName == 'fr' && local.day == 1
      ? text.replaceFirst('1 ', '1er ')
      : text;
}

/// Heure de retour de la roue : « 17:00 » le jour même, sinon avec la date.
String formatWheelReturn(AppLocalizations l, DateTime at, DateTime now) {
  final local = at.toLocal();
  final today = now.toLocal();
  final time = DateFormat.jm(l.localeName).format(local);
  final sameDay =
      local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
  return sameDay
      ? time
      : '${DateFormat.MMMd(l.localeName).format(local)}, $time';
}

/// « Gagné : jusqu'à -80 % sur vos frais ».
String wheelWinTitle(AppLocalizations l, WheelPrize prize) =>
    switch (prize.type) {
      WheelPrizeType.unknown => l.wheelWinReward,
      WheelPrizeType.none => l.wheelLostTitle,
      WheelPrizeType.feeCode when prize.percent >= 100 => l.wheelWinFeeFree,
      WheelPrizeType.feeCode => l.wheelWinFeePercent(prize.percent),
      WheelPrizeType.wallet => l.wheelWinWallet(
        formatRewardAmount(l, prize.amount, prize.currency),
      ),
    };
