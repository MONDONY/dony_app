import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/rewards/data/datasources/rewards_datasource.dart';
import 'package:dony/features/rewards/data/models/reward.dart';
import 'package:dony/features/rewards/data/models/wheel.dart';
import 'package:dony/features/rewards/data/repositories/rewards_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/recording_dio.dart';

void main() {
  late RecordingApi api;
  late RewardsRepository repository;

  setUp(() {
    api = RecordingApi();
    repository = RewardsRepository(RewardsDatasource(api.client));
  });

  test('GET /me/wheels : exemple du contrat', () async {
    api.on('GET', '/me/wheels', {
      'serverTime': '2026-12-23T10:00:00Z',
      'reminderEnabled': true,
      'rewardsToUse': 2,
      'modalAllowed': true,
      'moments': [
        {
          'moment': 'APP_OPEN',
          'content': 'NORMAL',
          'delaySeconds': 3,
          'frequency': 'DAILY',
        },
      ],
      'normal': {
        'status': 'READY',
        'chancesLeft': 3,
        'chancesTotal': 3,
        'seriesSource': 'COOLDOWN',
        'nextAt': '2026-12-23T15:00:00Z',
        'capResetsAt': '2026-12-31T23:00:00Z',
        'segments': [
          {'type': 'NONE'},
          {'type': 'FEE_CODE', 'percent': 20},
          {'type': 'WALLET', 'amount': 1.00, 'currency': 'EUR'},
        ],
        'objectives': [
          {
            'type': 'PARCEL_SENT',
            'chances': 3,
            'repeat': 'EACH_PARCEL',
            'done': false,
          },
          {'type': 'NOUVEAU', 'chances': 1},
        ],
      },
      'gold': {
        'status': 'LOCKED',
        'chancesLeft': 0,
        'chancesTotal': 0,
        'segments': <Object>[],
        'objectives': <Object>[],
      },
    });

    final overview = await repository.getWheels();

    expect(overview.serverTime, DateTime.utc(2026, 12, 23, 10));
    expect(overview.reminderEnabled, isTrue);
    expect(overview.rewardsToUse, 2);
    expect(overview.modalAllowed, isTrue);
    expect(
      overview.moments.single,
      const WheelMoment(
        moment: 'APP_OPEN',
        content: 'NORMAL',
        frequency: 'DAILY',
        delaySeconds: 3,
      ),
    );
    final normal = overview.wheel(WheelKind.normal);
    expect(normal.isReady, isTrue);
    expect(normal.nextAt, DateTime.utc(2026, 12, 23, 15));
    expect(normal.isEarned, isFalse);
    expect(
      Wheel.fromJson(const {'seriesSource': 'PARCEL_SENT'}).isEarned,
      isTrue,
    );
    expect(normal.capResetsAt, DateTime.utc(2026, 12, 31, 23));
    expect(normal.segments, const [
      WheelPrize.none(),
      WheelPrize.feeCode(20),
      WheelPrize.wallet(1, 'EUR'),
    ]);
    // Un objectif d'une version plus récente est ignoré.
    expect(normal.objectives, const [
      WheelObjective(type: WheelObjectiveType.parcelSent, chances: 3),
    ]);
    expect(overview.wheel(WheelKind.gold).status, WheelStatus.locked);
    expect(overview.allClosed, isFalse);
  });

  test('roue absente ou statut inconnu : fermée', () async {
    api.on('GET', '/me/wheels', {
      'normal': {'status': 'DEMAIN'},
    });
    final overview = await repository.getWheels();
    expect(overview.allClosed, isTrue);
  });

  test('un tour envoie la clé une seule fois, sans relance auto', () async {
    api.on('POST', '/me/wheels/gold/spins', {
      'spinId': 's1',
      'segmentIndex': 7,
      'won': true,
      'prize': {'type': 'FEE_CODE', 'percent': 80},
      'reward': {
        'id': 'r1',
        'code': 'ROUE-AISS-7K2F',
        'feePercent': 80,
        'expiresAt': '2027-01-06T10:00:00Z',
      },
      'wheel': {'status': 'WAITING', 'nextAt': '2026-12-23T15:00:00Z'},
    });

    final spin = await repository.spin(WheelKind.gold, 'cle-1');

    expect(api.last.data, {'idempotencyKey': 'cle-1'});
    expect(api.last.headers.keys, isNot(contains('Idempotency-Key')));
    expect(
      spin,
      WheelSpin(
        segmentIndex: 7,
        won: true,
        prize: const WheelPrize.feeCode(80),
        code: 'ROUE-AISS-7K2F',
        expiresAt: DateTime.utc(2027, 1, 6, 10),
        wheel: Wheel(
          status: WheelStatus.waiting,
          nextAt: DateTime.utc(2026, 12, 23, 15),
        ),
      ),
    );
  });

  test('gain de solde : cases du tirage, ni code ni date', () async {
    api.on('POST', '/me/wheels/gold/spins', {
      'segments': [
        {'type': 'NONE'},
        {'type': 'WALLET', 'amount': 2.0, 'currency': 'EUR'},
      ],
      'segmentIndex': 1,
      'won': true,
      'prize': {'type': 'WALLET', 'amount': 2.0, 'currency': 'EUR'},
      'reward': {'id': 'r', 'amount': 2.0, 'currency': 'EUR'},
      'wheel': {'status': 'LOCKED'},
    });
    final spin = await repository.spin(WheelKind.gold, 'k');
    expect(spin.segments, const [
      WheelPrize.none(),
      WheelPrize.wallet(2, 'EUR'),
    ]);
    expect(spin.prize, const WheelPrize.wallet(2, 'EUR'));
    expect(spin.code, isNull);
    expect(spin.expiresAt, isNull);
  });

  test('tour perdu : ni lot ni code', () async {
    api.on('POST', '/me/wheels/normal/spins', {
      'segmentIndex': 0,
      'won': false,
      'wheel': {'status': 'READY', 'chancesLeft': 2},
    });
    final spin = await repository.spin(WheelKind.normal, 'k');
    expect(spin.prize, const WheelPrize.none());
    expect(spin.code, isNull);
  });

  test('lot inconnu ou absent mais gagné : jamais lu comme perdu', () async {
    for (final prize in [
      {'type': 'BILLET'},
      null,
      {'type': 'NONE'},
    ]) {
      api.on('POST', '/me/wheels/normal/spins', {
        'won': true,
        'prize': ?prize,
        'wheel': {'status': 'WAITING'},
      });
      final spin = await repository.spin(WheelKind.normal, 'k');
      expect(spin.won, isTrue);
      expect(spin.prize, const WheelPrize.unknown());
      expect(spin.prize.isWin, isTrue);
      expect(spin.segmentIndex, -1);
    }
  });

  test('règles : « perdu » en dernier, réglages absents à null', () async {
    api.on('GET', '/me/wheels/gold/rules', {
      'chances': 3,
      'monthlyWinCap': 4,
      'minimumFee': {'amount': 1.00, 'currency': 'EUR'},
      'odds': [
        {'type': 'NONE', 'probabilityBp': 6000},
        {'type': 'FEE_CODE', 'percent': 100, 'probabilityBp': 200},
        {'type': 'BILLET', 'probabilityBp': 100},
      ],
    });
    final rules = await repository.getRules(WheelKind.gold);
    expect(rules.cooldownMinutes, isNull);
    expect(rules.minimumFeeAmount, 1);
    expect(rules.odds, const [
      WheelOdds(prize: WheelPrize.feeCode(100), probabilityBp: 200),
      WheelOdds(prize: WheelPrize.unknown(), probabilityBp: 100),
      WheelOdds(prize: WheelPrize.none(), probabilityBp: 6000),
    ]);
  });

  test('récompenses : page, types et origines', () async {
    api.on('GET', '/me/rewards', {
      'content': [
        {
          'id': 'a',
          'origin': 'WHEEL',
          'type': 'FEE_CODE',
          'code': 'C1',
          'feePercent': 80,
          'obtainedAt': '2026-12-23T10:00:00Z',
          'expiresAt': '2027-01-06T10:00:00Z',
          'status': 'TO_USE',
        },
        {'id': 'b', 'origin': 'X', 'type': 'PRICE_CODE', 'pricePercent': 5},
        {
          'id': 'c',
          'origin': 'WHEEL_GOLD',
          'type': 'WALLET',
          'amount': 2.5,
          'currency': 'EUR',
        },
        {'id': 'd', 'type': 'INCONNU'},
        {'type': 'FEE_CODE'},
      ],
      'number': 1,
      'last': false,
    });

    final page = await repository.getRewards(RewardStatusFilter.toUse, page: 1);

    expect(api.last.queryParameters, {
      'status': 'TO_USE',
      'page': 1,
      'size': 20,
    });
    expect(page.page, 1);
    expect(page.last, isFalse);
    expect(page.content.map((r) => r.id), ['a', 'b', 'c', 'd']);
    expect(page.content[3].type, RewardType.unknown);
    expect(page.content[0].percent, 80);
    expect(page.content[1].percent, 5);
    expect(page.content[1].origin, isNull);
    expect(page.content[2].amount, 2.5);
    expect(page.content[2], isNot(page.content[0]));
  });

  test('rappel : PUT avec enabled, 204', () async {
    await repository.setReminder(enabled: true);
    expect(api.last.method, 'PUT');
    expect(api.last.path, '/me/wheels/reminder');
    expect(api.last.data, {'enabled': true});
  });

  test('majorité : PUT avec adult, sans date', () async {
    await repository.confirmAdult();
    expect(api.last.method, 'PUT');
    expect(api.last.path, '/me/wheels/age-confirmation');
    expect(api.last.data, {'adult': true});
  });

  test('fenêtre montrée : POST avec le moment et l\'action', () async {
    await repository.recordDisplay('APP_OPEN', 'SHOWN');
    expect(api.last.method, 'POST');
    expect(api.last.path, '/me/wheels/displays');
    expect(api.last.data, {'moment': 'APP_OPEN', 'action': 'SHOWN'});
  });

  test('kind de la route', () {
    expect(WheelKind.fromQuery('gold'), WheelKind.gold);
    expect(WheelKind.fromQuery('autre'), WheelKind.normal);
    expect(WheelKind.fromQuery(null), WheelKind.normal);
  });

  test('une route absente remonte en erreur', () async {
    api.on('GET', '/me/wheels', {'status': 404}, status: 404);
    await expectLater(
      repository.getWheels().onError((e, _) => throw unwrapDioError(e!)),
      throwsA(isA<AppException>()),
    );
  });
}
