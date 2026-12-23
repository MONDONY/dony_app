import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:equatable/equatable.dart';

enum RewardOrigin {
  wheel('WHEEL'),
  wheelGold('WHEEL_GOLD'),
  referral('REFERRAL'),
  referralWelcome('REFERRAL_WELCOME');

  const RewardOrigin(this.wire);

  final String wire;
}

enum RewardType {
  feeCode('FEE_CODE'),
  priceCode('PRICE_CODE'),
  wallet('WALLET'),

  /// Récompense d'une version plus récente du serveur.
  unknown('');

  const RewardType(this.wire);

  final String wire;
}

enum RewardStatusFilter {
  toUse('TO_USE'),
  used('USED'),
  expired('EXPIRED');

  const RewardStatusFilter(this.wire);

  final String wire;
}

/// Récompense de la personne connectée (`GET /me/rewards`).
class Reward extends Equatable {
  const Reward({
    required this.id,
    required this.type,
    this.origin,
    this.code,
    this.percent = 0,
    this.amount = 0,
    this.currency,
    this.obtainedAt,
    this.expiresAt,
    this.usedAt,
  });

  final String id;
  final RewardType type;

  /// `null` pour une origine que cette version de l'app ne connaît pas.
  final RewardOrigin? origin;
  final String? code;

  /// Part des frais (`FEE_CODE`) ou du prix (`PRICE_CODE`).
  final int percent;
  final double amount;
  final String? currency;
  final DateTime? obtainedAt;
  final DateTime? expiresAt;
  final DateTime? usedAt;

  static Reward? tryParse(Map<String, dynamic> json) {
    final type = RewardType.values.firstWhere(
      (t) => t.wire == json['type'],
      orElse: () => RewardType.unknown,
    );
    final id = json['id'];
    if (id is! String) return null;
    final percent = type == RewardType.priceCode
        ? json['pricePercent']
        : json['feePercent'];
    return Reward(
      id: id,
      type: type,
      origin: RewardOrigin.values
          .where((o) => o.wire == json['origin'])
          .firstOrNull,
      code: json['code'] as String?,
      percent: (percent as num?)?.round() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String?,
      obtainedAt: parseRewardDate(json['obtainedAt']),
      expiresAt: parseRewardDate(json['expiresAt']),
      usedAt: parseRewardDate(json['usedAt']),
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    origin,
    code,
    percent,
    amount,
    currency,
    obtainedAt,
    expiresAt,
    usedAt,
  ];
}

class RewardPage {
  const RewardPage({required this.content, this.page = 0, this.last = true});

  factory RewardPage.fromJson(Map<String, dynamic> json) => RewardPage(
    content: (json['content'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Reward.tryParse)
        .nonNulls
        .toList(),
    page: ((json['page'] ?? json['number']) as num?)?.toInt() ?? 0,
    last: json['last'] as bool? ?? true,
  );

  final List<Reward> content;
  final int page;
  final bool last;
}
