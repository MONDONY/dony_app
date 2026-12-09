import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/vitrine/bloc/my_vitrine_cubit.dart';
import 'package:dony/features/vitrine/data/models/my_vitrine.dart';
import 'package:dony/features/vitrine/data/repositories/vitrine_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements VitrineRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _empty = MyVitrine();
const _pending = MyVitrine(pendingPoster: VitrinePoster(url: 'u', focalY: 0.4));

DioException _problem(int status, String code) => DioException(
  requestOptions: RequestOptions(path: '/me/vitrine/tagline'),
  response: Response(
    statusCode: status,
    data: {'code': code},
    requestOptions: RequestOptions(path: '/me/vitrine/tagline'),
  ),
);

void main() {
  late _MockRepo repo;
  late _MockAnalytics analytics;

  setUp(() {
    repo = _MockRepo();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  blocTest<MyVitrineCubit, MyVitrineState>(
    'charge la vitrine',
    setUp: () => when(repo.get).thenAnswer((_) async => _empty),
    build: () => MyVitrineCubit(repo, analytics),
    act: (c) => c.load(),
    expect: () => [const MyVitrineLoading(), const MyVitrineLoaded(_empty)],
  );

  blocTest<MyVitrineCubit, MyVitrineState>(
    'serveur sans la fonction : indisponible ; autre erreur : échec',
    setUp: () => when(repo.get).thenThrow(const VitrineUnavailableException()),
    build: () => MyVitrineCubit(repo, analytics),
    act: (c) async {
      await c.load();
      when(repo.get).thenThrow(Exception('réseau'));
      await c.load();
    },
    expect: () => [
      const MyVitrineLoading(),
      const MyVitrineUnavailable(),
      const MyVitrineLoading(),
      isA<MyVitrineFailed>(),
    ],
  );

  test('envoi d une affiche : nouvelle vitrine, mesure, vrai', () async {
    when(
      () => repo.uploadPoster('/p.jpg', 0.4),
    ).thenAnswer((_) async => _pending);
    final c = MyVitrineCubit(repo, analytics)
      ..emit(const MyVitrineLoaded(_empty));
    expect(await c.submitPoster('/p.jpg', 0.4), isTrue);
    expect(c.state, const MyVitrineLoaded(_pending));
    verify(
      () => analytics.logEvent(AnalyticsEvents.vitrinePosterSubmitted),
    ).called(1);
  });

  test('envoi refusé : faux, mesure de l échec avec le code', () async {
    when(
      () => repo.uploadPoster(any(), any()),
    ).thenThrow(_problem(413, 'file-too-large'));
    final c = MyVitrineCubit(repo, analytics)
      ..emit(const MyVitrineLoaded(_empty));
    expect(await c.submitPoster('/p.jpg', 0.5), isFalse);
    expect(c.state, const MyVitrineLoaded(_empty));
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.vitrinePosterSubmitFailed,
        properties: {'error_code': 'file-too-large'},
      ),
    ).called(1);
  });

  test('phrase : refusée sur place si numéro, sans appel au serveur', () async {
    final c = MyVitrineCubit(repo, analytics)
      ..emit(const MyVitrineLoaded(_empty));
    expect(await c.saveTagline('Appelez le 0612345678'), TaglineSave.contact);
    verifyNever(() => repo.setTagline(any()));
  });

  test('phrase : enregistrée, ou refusée par le serveur', () async {
    when(() => repo.setTagline('Un départ par semaine')).thenAnswer(
      (_) async => const MyVitrine(tagline: 'Un départ par semaine'),
    );
    final c = MyVitrineCubit(repo, analytics)
      ..emit(const MyVitrineLoaded(_empty));
    expect(await c.saveTagline('Un départ par semaine'), TaglineSave.saved);
    expect(
      (c.state as MyVitrineLoaded).vitrine.tagline,
      'Un départ par semaine',
    );
    verify(
      () => analytics.logEvent(AnalyticsEvents.vitrineTaglineSaved),
    ).called(1);

    when(
      () => repo.setTagline(any()),
    ).thenThrow(_problem(422, 'vitrine-tagline-contact'));
    expect(await c.saveTagline('Sans piège'), TaglineSave.contact);
    when(
      () => repo.setTagline(any()),
    ).thenThrow(_problem(422, 'vitrine-tagline-too-long'));
    expect(await c.saveTagline('Sans piège'), TaglineSave.tooLong);
    when(() => repo.setTagline(any())).thenThrow(Exception('réseau'));
    expect(await c.saveTagline('Sans piège'), TaglineSave.failed);
  });

  blocTest<MyVitrineCubit, MyVitrineState>(
    'compte qui n est plus GP Pro (403) : état dédié, pas un échec à réessayer',
    setUp: () => when(repo.get).thenThrow(_problem(403, 'vitrine-gp-pro-only')),
    build: () => MyVitrineCubit(repo, analytics),
    act: (c) => c.load(),
    expect: () => [const MyVitrineLoading(), const MyVitrineNotGpPro()],
  );

  test(
    'refresh : relit sans repasser par le chargement ; échec silencieux',
    () async {
      const online = MyVitrine(
        livePoster: VitrinePoster(url: 'u', focalY: 0.5),
      );
      when(repo.get).thenAnswer((_) async => online);
      final c = MyVitrineCubit(repo, analytics)
        ..emit(const MyVitrineLoaded(_pending));
      final states = <MyVitrineState>[];
      final sub = c.stream.listen(states.add);
      await c.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(states, [const MyVitrineLoaded(online)]);

      when(repo.get).thenThrow(Exception('réseau'));
      await c.refresh();
      expect(c.state, const MyVitrineLoaded(online));
      await sub.cancel();
    },
  );
}
