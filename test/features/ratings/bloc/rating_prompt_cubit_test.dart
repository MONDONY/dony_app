import 'package:dony/core/error/app_exception.dart';
import 'package:dony/features/ratings/bloc/rating_prompt_cubit.dart';
import 'package:dony/features/ratings/data/models/rating_request.dart';
import 'package:dony/features/ratings/data/rating_queue_repository.dart';
import 'package:dony/features/ratings/data/rating_sheet_throttle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements RatingQueueRepository {}

class _MockBox extends Mock implements Box<dynamic> {}

RatingRequest _request(String id) => RatingRequest(
  id: id,
  raterRole: RaterRole.traveler,
  otherPartyId: 'u-$id',
  otherPartyName: 'Fatou',
  identityVerified: true,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime.utc(2026, 12, 12),
  parcelCount: 1,
  totalWeightKg: 4,
  lastDeliveredAt: DateTime.utc(2026, 12, 14),
  expiresAt: DateTime.utc(2026, 12, 28),
  bidIds: ['b-$id'],
);

void main() {
  late _MockRepo repo;
  late RatingSheetThrottle throttle;
  late DateTime now;
  final stored = <String, dynamic>{};

  setUp(() {
    stored.clear();
    final box = _MockBox();
    when(
      () => box.get(any()),
    ).thenAnswer((inv) => stored[inv.positionalArguments.first as String]);
    when(() => box.put(any(), any())).thenAnswer((inv) async {
      stored[inv.positionalArguments[0] as String] = inv.positionalArguments[1];
    });
    repo = _MockRepo();
    throttle = RatingSheetThrottle(box);
    now = DateTime.utc(2026, 12, 15, 9);
  });

  RatingPromptCubit build() =>
      RatingPromptCubit(repo, throttle, now: () => now);

  test(
    'file de 2 : la feuille est demandée, une fois dans la journée',
    () async {
      when(() => repo.fetchQueue()).thenAnswer(
        (_) async => RatingQueueLoaded([_request('1'), _request('2')]),
      );
      final cubit = build();

      await cubit.check();
      final state = cubit.state;
      expect(state, isA<RatingPromptSheet>());
      expect((state as RatingPromptSheet).requests, hasLength(2));

      cubit.shown();
      // Retour au premier plan une heure plus tard : rien, pas même la lecture.
      now = now.add(const Duration(hours: 1));
      await cubit.check();
      expect(cubit.state, isA<RatingPromptIdle>());
      verify(() => repo.fetchQueue()).called(1);

      // Le lendemain, la feuille revient.
      now = now.add(const Duration(hours: 23));
      await cubit.check();
      expect(cubit.state, isA<RatingPromptSheet>());
      await cubit.close();
    },
  );

  test('feuille non montrée (garde du shell) : redemandée au retour', () async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => RatingQueueLoaded([_request('1')]));
    final cubit = build();

    expect(cubit.isBusy, isFalse);
    final checking = cubit.check();
    expect(cubit.isBusy, isTrue);
    await checking;
    expect(cubit.isBusy, isTrue);
    cubit.skipped();
    expect(cubit.isBusy, isFalse);
    expect(cubit.state, isA<RatingPromptIdle>());
    await cubit.check();
    expect(cubit.state, isA<RatingPromptSheet>());
    await cubit.close();
  });

  test('file vide : rien', () async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => const RatingQueueLoaded([]));
    final cubit = build();
    await cubit.check();
    expect(cubit.state, isA<RatingPromptIdle>());
    await cubit.close();
  });

  test('ancien back : l\'ancien chemin, une seule fois', () async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => const RatingQueueNotSupported());
    final cubit = build();
    final states = <RatingPromptState>[];
    final sub = cubit.stream.listen(states.add);

    await cubit.check();
    await cubit.check();
    await Future<void>.delayed(Duration.zero);

    expect(states.whereType<RatingPromptLegacy>(), hasLength(1));
    // Le back ne servira pas la file pendant cette session : plus de lecture.
    verify(() => repo.fetchQueue()).called(1);
    await sub.cancel();
    await cubit.close();
  });

  test('erreur réseau : rien, ni feuille ni ancien chemin', () async {
    when(
      () => repo.fetchQueue(),
    ).thenThrow(const NetworkException('hors ligne'));
    final cubit = build();
    await cubit.check();
    expect(cubit.state, isA<RatingPromptIdle>());
    await cubit.close();
  });

  test('deux vérifications simultanées : une seule lecture', () async {
    when(
      () => repo.fetchQueue(),
    ).thenAnswer((_) async => RatingQueueLoaded([_request('1')]));
    final cubit = build();
    await Future.wait<void>([cubit.check(), cubit.check()]);
    verify(() => repo.fetchQueue()).called(1);
    await cubit.close();
  });

  test('erreur inattendue (hors AppException) : avalée, rien', () async {
    when(() => repo.fetchQueue()).thenThrow(StateError('inattendu'));
    final cubit = build();
    await cubit.check();
    expect(cubit.state, isA<RatingPromptIdle>());
    await cubit.close();
  });
}
