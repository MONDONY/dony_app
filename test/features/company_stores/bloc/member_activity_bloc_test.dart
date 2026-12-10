import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/member_activity_bloc.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

MemberActivityModel _step(String bidId) => MemberActivityModel(
  bidId: bidId,
  trackingNumber: 'DON-$bidId',
  step: 'STORE_ARRIVAL',
  stepLabel: 'Arrivé au magasin · Cocody',
);

final _a = _step('a');
final _b = _step('b');
final _c = _step('c');

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  MemberActivityBloc build() => MemberActivityBloc(repo, analytics, 'l1');

  group('activity_pages_with_load_more', () {
    blocTest<MemberActivityBloc, MemberActivityState>(
      'première page, puis « Voir plus » ajoute la suivante jusqu’à la fin',
      setUp: () {
        when(() => repo.memberActivity('l1', 0)).thenAnswer(
          (_) async =>
              MemberActivityPage(content: [_a, _b], page: 0, last: false),
        );
        when(() => repo.memberActivity('l1', 1)).thenAnswer(
          (_) async => MemberActivityPage(content: [_c], page: 1, last: true),
        );
      },
      build: build,
      act: (b) async {
        b.add(const MemberActivityRequested(trackView: true));
        await Future<void>.delayed(Duration.zero);
        b.add(const MemberActivityMoreRequested());
        await Future<void>.delayed(Duration.zero);
        // Dernière page atteinte : plus rien n'est demandé.
        b.add(const MemberActivityMoreRequested());
      },
      expect: () => [
        MemberActivityState(
          status: MemberActivityStatus.loaded,
          items: [_a, _b],
        ),
        MemberActivityState(
          status: MemberActivityStatus.loaded,
          items: [_a, _b],
          loadingMore: true,
        ),
        MemberActivityState(
          status: MemberActivityStatus.loaded,
          items: [_a, _b, _c],
          page: 1,
          last: true,
        ),
      ],
      verify: (_) {
        verify(() => repo.memberActivity('l1', 1)).called(1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.companyTeamActivityViewed,
            properties: {'count': 2, 'has_more': true},
          ),
        ).called(1);
      },
    );

    blocTest<MemberActivityBloc, MemberActivityState>(
      'page suivante en échec : la liste reste, un signal pour réessayer',
      setUp: () => when(
        () => repo.memberActivity('l1', 1),
      ).thenThrow(const OfflineException()),
      build: build,
      seed: () =>
          MemberActivityState(status: MemberActivityStatus.loaded, items: [_a]),
      act: (b) => b.add(const MemberActivityMoreRequested()),
      skip: 1,
      expect: () => [
        MemberActivityState(
          status: MemberActivityStatus.loaded,
          items: [_a],
          moreError: const OfflineException(),
        ),
      ],
    );
  });

  blocTest<MemberActivityBloc, MemberActivityState>(
    'aucune activité : liste vide, pas de « Voir plus »',
    setUp: () => when(() => repo.memberActivity('l1', 0)).thenAnswer(
      (_) async => const MemberActivityPage(content: [], page: 0, last: true),
    ),
    build: build,
    act: (b) => b.add(const MemberActivityRequested()),
    expect: () => const [
      MemberActivityState(status: MemberActivityStatus.loaded, last: true),
    ],
  );

  blocTest<MemberActivityBloc, MemberActivityState>(
    'erreur de lecture : code tracé',
    setUp: () => when(
      () => repo.memberActivity('l1', 0),
    ).thenThrow(const NotFoundException(apiCode: 'company-member-not-found')),
    build: build,
    act: (b) => b.add(const MemberActivityRequested(trackView: true)),
    expect: () => const [
      MemberActivityState(
        status: MemberActivityStatus.failure,
        error: NotFoundException(apiCode: 'company-member-not-found'),
      ),
    ],
    verify: (_) => verify(
      () => analytics.logEvent(
        AnalyticsEvents.companyTeamActivityLoadFailed,
        properties: {'error_code': 'company-member-not-found'},
      ),
    ).called(1),
  );

  blocTest<MemberActivityBloc, MemberActivityState>(
    'fonction absente : rien de tracé',
    setUp: () => when(
      () => repo.memberActivity('l1', 0),
    ).thenThrow(const StoresUnavailableException(status: 404)),
    build: build,
    act: (b) => b.add(const MemberActivityRequested(trackView: true)),
    expect: () => const [
      MemberActivityState(status: MemberActivityStatus.unavailable),
    ],
    verify: (_) => verifyNever(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ),
  );
}
