import 'package:dony/core/utils/server_date_time.dart';
import 'package:equatable/equatable.dart';

DateTime? parseRewardDate(Object? raw) =>
    raw is String && raw.isNotEmpty ? parseServerDateTime(raw) : null;

List<Map<String, dynamic>> _objects(Object? raw) => raw is List
    ? raw.whereType<Map<String, dynamic>>().toList()
    : const <Map<String, dynamic>>[];

/// Les deux roues du contrat (`/me/wheels/{normal|gold}`).
enum WheelKind {
  normal('normal'),
  gold('gold');

  const WheelKind(this.wire);

  final String wire;

  /// `?kind=gold` d'une route ; tout le reste vaut la roue normale.
  static WheelKind fromQuery(String? raw) => raw == gold.wire ? gold : normal;
}

enum WheelStatus {
  closed('CLOSED'),
  ageRequired('AGE_REQUIRED'),
  ready('READY'),
  waiting('WAITING'),
  monthlyCap('MONTHLY_CAP'),
  locked('LOCKED'),
  suspended('SUSPENDED');

  const WheelStatus(this.wire);

  final String wire;

  /// Un statut inconnu masque la roue, comme `CLOSED`.
  static WheelStatus fromWire(Object? raw) =>
      values.firstWhere((s) => s.wire == raw, orElse: () => closed);
}

enum WheelPrizeType {
  none('NONE'),
  feeCode('FEE_CODE'),
  wallet('WALLET'),

  /// Lot d'une version plus récente du serveur : un gain, sans détail.
  unknown('');

  const WheelPrizeType(this.wire);

  final String wire;

  static WheelPrizeType fromWire(Object? raw) =>
      values.firstWhere((t) => t.wire == raw, orElse: () => unknown);
}

/// Lot d'une case, d'un tirage ou d'une ligne des chances de gain.
class WheelPrize extends Equatable {
  const WheelPrize.none()
    : type = WheelPrizeType.none,
      percent = 0,
      amount = 0,
      currency = null;

  const WheelPrize.unknown()
    : type = WheelPrizeType.unknown,
      percent = 0,
      amount = 0,
      currency = null;

  const WheelPrize.feeCode(this.percent)
    : type = WheelPrizeType.feeCode,
      amount = 0,
      currency = null;

  const WheelPrize.wallet(this.amount, [this.currency])
    : type = WheelPrizeType.wallet,
      percent = 0;

  factory WheelPrize.fromJson(Map<String, dynamic> json) =>
      switch (WheelPrizeType.fromWire(json['type'])) {
        WheelPrizeType.none => const WheelPrize.none(),
        WheelPrizeType.unknown => const WheelPrize.unknown(),
        WheelPrizeType.feeCode => WheelPrize.feeCode(
          (json['percent'] as num?)?.round() ?? 0,
        ),
        WheelPrizeType.wallet => WheelPrize.wallet(
          (json['amount'] as num?)?.toDouble() ?? 0,
          json['currency'] as String?,
        ),
      };

  final WheelPrizeType type;

  /// Part des frais offerte (`FEE_CODE`) : 100 = frais offerts.
  final int percent;

  /// Montant du solde offert (`WALLET`).
  final double amount;
  final String? currency;

  bool get isWin => type != WheelPrizeType.none;

  /// Même lot, devise non comparée : la réponse d'un tour peut l'omettre.
  bool isSameLot(WheelPrize other) =>
      type == other.type && percent == other.percent && amount == other.amount;

  @override
  List<Object?> get props => [type, percent, amount, currency];
}

enum WheelObjectiveType {
  accountCompleted('ACCOUNT_COMPLETED'),
  paymentMethodAdded('PAYMENT_METHOD_ADDED'),
  parcelSent('PARCEL_SENT'),
  tripFirstParcel('TRIP_FIRST_PARCEL');

  const WheelObjectiveType(this.wire);

  final String wire;
}

class WheelObjective extends Equatable {
  const WheelObjective({
    required this.type,
    required this.chances,
    this.done = false,
  });

  final WheelObjectiveType type;
  final int chances;

  /// Vrai pour un objectif `ONCE` déjà donné.
  final bool done;

  /// `null` pour un type que cette version de l'app ne connaît pas.
  static WheelObjective? tryParse(Map<String, dynamic> json) {
    for (final type in WheelObjectiveType.values) {
      if (type.wire == json['type']) {
        return WheelObjective(
          type: type,
          chances: (json['chances'] as num?)?.toInt() ?? 0,
          done: json['done'] == true,
        );
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [type, chances, done];
}

/// État d'une roue pour la personne connectée.
class Wheel extends Equatable {
  const Wheel({
    required this.status,
    this.chancesLeft = 0,
    this.chancesTotal = 0,
    this.seriesSource,
    this.nextAt,
    this.capResetsAt,
    this.segments = const [],
    this.objectives = const [],
  });

  const Wheel.closed() : this(status: WheelStatus.closed);

  factory Wheel.fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return const Wheel.closed();
    return Wheel(
      status: WheelStatus.fromWire(raw['status']),
      chancesLeft: (raw['chancesLeft'] as num?)?.toInt() ?? 0,
      chancesTotal: (raw['chancesTotal'] as num?)?.toInt() ?? 0,
      seriesSource: raw['seriesSource'] as String?,
      nextAt: parseRewardDate(raw['nextAt']),
      capResetsAt: parseRewardDate(raw['capResetsAt']),
      segments: _objects(raw['segments']).map(WheelPrize.fromJson).toList(),
      objectives: _objects(
        raw['objectives'],
      ).map(WheelObjective.tryParse).nonNulls.toList(),
    );
  }

  final WheelStatus status;
  final int chancesLeft;
  final int chancesTotal;

  /// D'où vient la série : `COOLDOWN` (attente finie), un objectif, ou une
  /// valeur que cette version ne connaît pas.
  final String? seriesSource;

  /// Chances obtenues par une action, et non par l'attente.
  bool get isEarned => seriesSource != null && seriesSource != 'COOLDOWN';

  /// Fin de l'attente (`WAITING`).
  final DateTime? nextAt;

  /// Remise à zéro du plafond de gains (`MONTHLY_CAP`).
  final DateTime? capResetsAt;

  /// Dix cases, dans l'ordre stable du serveur.
  final List<WheelPrize> segments;
  final List<WheelObjective> objectives;

  bool get isClosed => status == WheelStatus.closed;
  bool get isReady =>
      status == WheelStatus.ready && chancesLeft > 0 && segments.isNotEmpty;

  @override
  List<Object?> get props => [
    status,
    chancesLeft,
    chancesTotal,
    seriesSource,
    nextAt,
    capResetsAt,
    segments,
    objectives,
  ];
}

/// Moment d'ouverture de la roue réglé dans l'admin, calculé par le serveur
/// pour cette personne. Valeurs brutes du contrat.
class WheelMoment extends Equatable {
  const WheelMoment({
    required this.moment,
    required this.content,
    required this.frequency,
    this.delaySeconds = 0,
  });

  factory WheelMoment.fromJson(Map<String, dynamic> json) => WheelMoment(
    moment: json['moment'] as String? ?? '',
    content: json['content'] as String? ?? '',
    frequency: json['frequency'] as String? ?? '',
    delaySeconds: (json['delaySeconds'] as num?)?.toInt() ?? 0,
  );

  final String moment;
  final String content;
  final String frequency;
  final int delaySeconds;

  @override
  List<Object?> get props => [moment, content, frequency, delaySeconds];
}

/// Réponse de `GET /me/wheels`.
class WheelsOverview extends Equatable {
  const WheelsOverview({
    required this.normal,
    required this.gold,
    this.serverTime,
    this.reminderEnabled = false,
    this.rewardsToUse = 0,
    this.hasRewards = false,
    this.modalAllowed = false,
    this.moments = const [],
  });

  factory WheelsOverview.fromJson(Map<String, dynamic> json) => WheelsOverview(
    serverTime: parseRewardDate(json['serverTime']),
    reminderEnabled: json['reminderEnabled'] == true,
    rewardsToUse: (json['rewardsToUse'] as num?)?.toInt() ?? 0,
    hasRewards: json['hasRewards'] == true,
    modalAllowed: json['modalAllowed'] == true,
    moments: _objects(json['moments']).map(WheelMoment.fromJson).toList(),
    normal: Wheel.fromJson(json['normal']),
    gold: Wheel.fromJson(json['gold']),
  );

  final DateTime? serverTime;
  final bool reminderEnabled;
  final int rewardsToUse;

  /// Au moins un gain dans l'historique, utilisé ou non.
  final bool hasRewards;
  final bool modalAllowed;
  final List<WheelMoment> moments;
  final Wheel normal;
  final Wheel gold;

  Wheel wheel(WheelKind kind) => switch (kind) {
    WheelKind.normal => normal,
    WheelKind.gold => gold,
  };

  bool get allClosed => normal.isClosed && gold.isClosed;

  WheelsOverview copyWith({
    bool? reminderEnabled,
    int? rewardsToUse,
    Wheel? normal,
    Wheel? gold,
  }) => WheelsOverview(
    serverTime: serverTime,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    rewardsToUse: rewardsToUse ?? this.rewardsToUse,
    hasRewards: hasRewards,
    modalAllowed: modalAllowed,
    moments: moments,
    normal: normal ?? this.normal,
    gold: gold ?? this.gold,
  );

  @override
  List<Object?> get props => [
    serverTime,
    reminderEnabled,
    rewardsToUse,
    hasRewards,
    modalAllowed,
    moments,
    normal,
    gold,
  ];
}

/// Réponse d'un tour (`POST /me/wheels/{kind}/spins`), tirée par le serveur.
class WheelSpin extends Equatable {
  const WheelSpin({
    required this.segmentIndex,
    required this.won,
    required this.prize,
    required this.wheel,
    this.segments = const [],
    this.code,
    this.expiresAt,
  });

  factory WheelSpin.fromJson(Map<String, dynamic> json) {
    final reward = json['reward'];
    final fields = reward is Map<String, dynamic>
        ? reward
        : const <String, dynamic>{};
    final rawPrize = json['prize'];
    final won = json['won'] == true;
    final prize = rawPrize is Map<String, dynamic>
        ? WheelPrize.fromJson(rawPrize)
        : const WheelPrize.none();
    return WheelSpin(
      segmentIndex: (json['segmentIndex'] as num?)?.toInt() ?? -1,
      won: won,
      segments: _objects(json['segments']).map(WheelPrize.fromJson).toList(),
      // Gagné sans lot lisible : un gain quand même, jamais « perdu ».
      prize: won && !prize.isWin ? const WheelPrize.unknown() : prize,
      code: fields['code'] as String?,
      expiresAt: parseRewardDate(fields['expiresAt']),
      wheel: Wheel.fromJson(json['wheel']),
    );
  }

  /// Les cases qui ont servi au tirage ; vide avec un back antérieur.
  final List<WheelPrize> segments;

  /// Case tirée, dans [segments].
  final int segmentIndex;
  final bool won;
  final WheelPrize prize;

  /// Code personnel gagné (`FEE_CODE`), absent pour un gain de solde.
  final String? code;
  final DateTime? expiresAt;

  /// La roue après ce tour.
  final Wheel wheel;

  @override
  List<Object?> get props => [
    segments,
    segmentIndex,
    won,
    prize,
    code,
    expiresAt,
    wheel,
  ];
}

class WheelOdds extends Equatable {
  const WheelOdds({required this.prize, required this.probabilityBp});

  factory WheelOdds.fromJson(Map<String, dynamic> json) => WheelOdds(
    prize: WheelPrize.fromJson(json),
    probabilityBp: (json['probabilityBp'] as num?)?.toInt() ?? 0,
  );

  final WheelPrize prize;

  /// Probabilité en points de base (200 = 2 %).
  final int probabilityBp;

  @override
  List<Object?> get props => [prize, probabilityBp];
}

/// Règles et chances de gain d'une roue. Un champ absent reste `null` : la
/// ligne correspondante n'est pas affichée.
class WheelRules extends Equatable {
  const WheelRules({
    this.chances,
    this.cooldownMinutes,
    this.monthlyWinCap,
    this.minAge,
    this.codeValidityDays,
    this.chancesExpiryDays,
    this.minimumFeeAmount,
    this.minimumFeeCurrency,
    this.odds = const [],
  });

  factory WheelRules.fromJson(Map<String, dynamic> json) {
    int? integer(String key) => (json[key] as num?)?.toInt();
    final fee = json['minimumFee'];
    final odds = _objects(json['odds']).map(WheelOdds.fromJson).toList();
    return WheelRules(
      chances: integer('chances'),
      cooldownMinutes: integer('cooldownMinutes'),
      monthlyWinCap: integer('monthlyWinCap'),
      minAge: integer('minAge'),
      codeValidityDays: integer('codeValidityDays'),
      chancesExpiryDays: integer('chancesExpiryDays'),
      minimumFeeAmount: fee is Map<String, dynamic>
          ? (fee['amount'] as num?)?.toDouble()
          : null,
      minimumFeeCurrency: fee is Map<String, dynamic>
          ? fee['currency'] as String?
          : null,
      // « Perdu » en dernier, les lots dans l'ordre du serveur.
      odds: [
        ...odds.where((o) => o.prize.isWin),
        ...odds.where((o) => !o.prize.isWin),
      ],
    );
  }

  final int? chances;
  final int? cooldownMinutes;
  final int? monthlyWinCap;
  final int? minAge;
  final int? codeValidityDays;
  final int? chancesExpiryDays;
  final double? minimumFeeAmount;
  final String? minimumFeeCurrency;
  final List<WheelOdds> odds;

  @override
  List<Object?> get props => [
    chances,
    cooldownMinutes,
    monthlyWinCap,
    minAge,
    codeValidityDays,
    chancesExpiryDays,
    minimumFeeAmount,
    minimumFeeCurrency,
    odds,
  ];
}
