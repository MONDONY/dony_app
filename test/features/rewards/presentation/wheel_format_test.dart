import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/error/error_catalog.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/presentation/wheel_format.dart';
import 'package:dony/features/rewards/presentation/widgets/reward_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final _fr = lookupAppLocalizations(AppL10n.fr);
final _en = lookupAppLocalizations(AppL10n.en);

/// Espaces insécables ramenées à des espaces simples.
String _plain(String s) => s.replaceAll(RegExp('[\u00a0\u202f]'), ' ');

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  test('points de base : décimales seulement si besoin', () {
    expect(_plain(formatBasisPoints(_fr, 200)), '2 %');
    expect(_plain(formatBasisPoints(_fr, 1250)), '12,5 %');
    expect(_plain(formatBasisPoints(_fr, 25)), '0,25 %');
    expect(formatBasisPoints(_en, 1250), '12.5%');
    expect(formatBasisPoints(_en, 6000), '60%');
  });

  test('attente entre deux séries', () {
    expect(_plain(formatCooldown(_fr, 300)), '5 heures');
    expect(_plain(formatCooldown(_fr, 60)), '1 heure');
    expect(_plain(formatCooldown(_fr, 45)), '45 minutes');
    expect(_plain(formatCooldown(_fr, 90)), '1 h 30 min');
    expect(_plain(formatCooldown(_fr, 2880)), '2 jours');
    expect(formatCooldown(_en, 1440), '1 day');
  });

  test('compte à rebours', () {
    String at(Duration d) => _plain(formatCountdown(_fr, d));
    expect(
      at(const Duration(hours: 4, minutes: 59, seconds: 40)),
      '4 h 59 min',
    );
    expect(at(const Duration(minutes: 12, seconds: 5)), '12 min');
    expect(at(const Duration(seconds: 45)), '45 s');
    expect(at(const Duration(seconds: -3)), '0 s');
    expect(at(const Duration(days: 3, hours: 4)), '3 j 4 h');
  });

  test('retour de la roue : heure seule le jour même', () {
    final now = DateTime(2026, 12, 23, 12);
    expect(formatWheelReturn(_fr, DateTime(2026, 12, 23, 17), now), '17:00');
    expect(
      formatWheelReturn(_fr, DateTime(2026, 12, 24, 9, 30), now),
      '24 déc., 09:30',
    );
  });

  test('lots', () {
    expect(_plain(feeDiscountLabel(_fr, 80)), 'Jusqu\'à -80 % sur vos frais');
    expect(feeDiscountLabel(_fr, 100), 'Frais offerts');
    expect(
      _plain(wheelPrizeLabel(_fr, const WheelPrize.wallet(2, 'EUR'))),
      '2 € sur votre solde',
    );
    expect(wheelPrizeLabel(_fr, const WheelPrize.none()), 'Perdu');
    expect(
      _plain(wheelWinTitle(_fr, const WheelPrize.feeCode(80))),
      'Gagné : jusqu\'à -80 % sur vos frais',
    );
    expect(
      wheelWinTitle(_fr, const WheelPrize.feeCode(100)),
      'Gagné : frais offerts',
    );
    expect(
      _plain(wheelWinTitle(_fr, const WheelPrize.wallet(5, 'EUR'))),
      'Gagné : 5 € sur votre solde',
    );
    expect(wheelWinTitle(_en, const WheelPrize.none()), 'No win this time');
    expect(wheelSegmentLabel(_en, const WheelPrize.wallet(1, 'EUR')), '€1');
  });

  test('lot inconnu : une récompense, jamais « perdu »', () {
    const prize = WheelPrize.unknown();
    expect(wheelSegmentLabel(_fr, prize), 'Récompense');
    expect(wheelPrizeLabel(_en, prize), 'Reward');
    expect(wheelWinTitle(_fr, prize), 'Gagné : une récompense');
    expect(
      rewardTitle(_fr, const Reward(id: 'x', type: RewardType.unknown)),
      'Récompense',
    );
  });

  test('fin d\'un code', () {
    final now = DateTime(2026, 12, 23, 22);
    String? end(DateTime? at) => rewardExpiryLabel(
      _fr,
      Reward(id: 'x', type: RewardType.feeCode, expiresAt: at),
      now,
    );
    expect(end(null), isNull);
    expect(end(DateTime(2026, 12, 23, 23)), 'Expire aujourd\'hui.');
    expect(end(DateTime(2026, 12, 24, 1)), 'Expire dans 1 jour.');
    expect(end(DateTime(2027, 1, 5)), 'Expire dans 13 jours.');
    expect(end(DateTime(2027, 6, 22)), 'Valable jusqu\'au 22 juin 2027.');
  });

  test('codes d\'erreur de la roue connus en FR et EN', () {
    for (final error in const <AppException>[
      ConflictException('x', code: 'wheel-not-ready'),
      ConflictException('x', code: 'wheel-key-conflict'),
      ConflictException('x', code: 'wheel-monthly-cap'),
      ConflictException('x', code: 'wheel-suspended'),
      ForbiddenException('x', 'wheel-closed'),
      ForbiddenException('x', 'wheel-age-required'),
    ]) {
      expect(ErrorCatalog.isKnown(error), isTrue, reason: error.code);
      final fr = ErrorCatalog.lookup(error, l10n: _fr);
      final en = ErrorCatalog.lookup(error, l10n: _en);
      expect(fr.title, isNot(en.title));
      expect(fr.message, isNot(en.message));
    }
  });
}
