import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

StoreParcelModel _p(String id) =>
    StoreParcelModel(bidId: id, trackingNumber: 'DON-$id', status: 'ACCEPTED');

StoreParcelPage _page(
  List<String> ids, {
  int page = 0,
  bool last = true,
  int total = 0,
}) => StoreParcelPage(
  content: ids.map(_p).toList(),
  page: page,
  last: last,
  totalElements: total,
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;

  setUpAll(() => registerFallbackValue(StoreParcelTab.toReceive));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => repo.parcelCount(any(), any())).thenAnswer((_) async => 2);
  });

  void stubList(
    StoreParcelPage Function(StoreParcelTab tab, String? q, int page) answer,
  ) {
    when(
      () => repo.listStoreParcels(
        's1',
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer(
      (i) async => answer(
        i.namedArguments[#tab] as StoreParcelTab,
        i.namedArguments[#query] as String?,
        i.namedArguments[#page] as int,
      ),
    );
  }

  StoreParcelsBloc build({StoreParcelTab tab = StoreParcelTab.toReceive}) =>
      StoreParcelsBloc(repo, analytics, 's1', initialTab: tab);

  group('parcels_pagination_reads_content_and_last', () {
    blocTest<StoreParcelsBloc, StoreParcelsState>(
      'première page puis « Voir plus » jusqu’à la dernière',
      setUp: () => stubList(
        (tab, q, page) => page == 0
            ? _page(['a', 'b'], last: false, total: 3)
            : _page(['c'], page: 1, total: 3),
      ),
      build: build,
      act: (b) async {
        b.add(const StoreParcelsRequested(trackView: true));
        await Future<void>.delayed(Duration.zero);
        b.add(const StoreParcelsMoreRequested());
        await Future<void>.delayed(Duration.zero);
        b.add(const StoreParcelsMoreRequested());
        await Future<void>.delayed(Duration.zero);
      },
      verify: (b) {
        expect(b.state.status, StoreParcelsStatus.loaded);
        expect(b.state.items.map((p) => p.bidId), ['a', 'b', 'c']);
        expect(b.state.last, isTrue);
        expect(b.state.totals, {
          StoreParcelTab.toReceive: 3,
          StoreParcelTab.toDeliver: 2,
        });
        verify(
          () => repo.listStoreParcels(
            's1',
            tab: StoreParcelTab.toReceive,
            query: any(named: 'query'),
            page: 1,
            size: any(named: 'size'),
          ),
        ).called(1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelsViewed,
            properties: {'tab': 'to_receive', 'count': 2, 'has_more': true},
          ),
        ).called(1);
      },
    );

    blocTest<StoreParcelsBloc, StoreParcelsState>(
      'page suivante en échec : la liste reste, moreError posé',
      setUp: () {
        when(
          () => repo.listStoreParcels(
            's1',
            tab: any(named: 'tab'),
            query: any(named: 'query'),
            page: any(named: 'page'),
            size: any(named: 'size'),
          ),
        ).thenAnswer((i) async {
          if (i.namedArguments[#page] == 1) throw Exception('offline');
          return _page(['a'], last: false, total: 2);
        });
      },
      build: build,
      act: (b) async {
        b.add(const StoreParcelsRequested());
        await Future<void>.delayed(Duration.zero);
        b.add(const StoreParcelsMoreRequested());
        await Future<void>.delayed(Duration.zero);
      },
      verify: (b) {
        expect(b.state.items.map((p) => p.bidId), ['a']);
        expect(b.state.moreError, isNotNull);
        expect(b.state.loadingMore, isFalse);
      },
    );
  });

  group('parcels_tabs_and_search_debounce', () {
    blocTest<StoreParcelsBloc, StoreParcelsState>(
      'changer d’onglet relit la liste de cet onglet',
      setUp: () => stubList(
        (tab, q, page) => tab == StoreParcelTab.toDeliver
            ? _page(['d'], total: 1)
            : _page(['a'], total: 1),
      ),
      build: build,
      act: (b) async {
        b.add(const StoreParcelsRequested());
        await Future<void>.delayed(Duration.zero);
        b.add(const StoreParcelsTabChanged(StoreParcelTab.toDeliver));
        await Future<void>.delayed(Duration.zero);
      },
      verify: (b) {
        expect(b.state.tab, StoreParcelTab.toDeliver);
        expect(b.state.items.map((p) => p.bidId), ['d']);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelsTabChanged,
            properties: {'tab': 'to_deliver'},
          ),
        ).called(1);
      },
    );

    blocTest<StoreParcelsBloc, StoreParcelsState>(
      'frappe rapide : une seule recherche, 400 ms après la dernière touche',
      setUp: () => stubList(
        (tab, q, page) =>
            (q ?? '').isEmpty ? _page(['a', 'b']) : _page(['b'], total: 1),
      ),
      build: build,
      act: (b) async {
        b.add(const StoreParcelsRequested());
        await Future<void>.delayed(Duration.zero);
        b
          ..add(const StoreParcelsQueryChanged('a'))
          ..add(const StoreParcelsQueryChanged('aw'))
          ..add(const StoreParcelsQueryChanged('awa'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
        // Avant 400 ms : rien n'est encore parti.
        verifyNever(
          () => repo.listStoreParcels(
            's1',
            tab: any(named: 'tab'),
            query: 'awa',
            page: any(named: 'page'),
            size: any(named: 'size'),
          ),
        );
      },
      wait: const Duration(milliseconds: 500),
      verify: (b) {
        expect(b.state.query, 'awa');
        expect(b.state.items.map((p) => p.bidId), ['b']);
        for (final q in ['a', 'aw']) {
          verifyNever(
            () => repo.listStoreParcels(
              's1',
              tab: any(named: 'tab'),
              query: q,
              page: any(named: 'page'),
              size: any(named: 'size'),
            ),
          );
        }
        verify(
          () => repo.listStoreParcels(
            's1',
            tab: any(named: 'tab'),
            query: 'awa',
            size: any(named: 'size'),
          ),
        ).called(1);
        // Les compteurs des onglets restent ceux sans recherche.
        expect(b.state.totals[StoreParcelTab.toReceive], 0);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.storeParcelsSearched,
            properties: {'matches': 1},
          ),
        ).called(1);
      },
    );
  });

  blocTest<StoreParcelsBloc, StoreParcelsState>(
    'unavailable_404_hides_everything : fonction absente → unavailable',
    setUp: () => when(
      () => repo.listStoreParcels(
        's1',
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenThrow(const StoresUnavailableException(status: 404)),
    build: build,
    act: (b) => b.add(const StoreParcelsRequested()),
    expect: () => [
      isA<StoreParcelsState>().having(
        (s) => s.status,
        'status',
        StoreParcelsStatus.unavailable,
      ),
    ],
  );

  blocTest<StoreParcelsBloc, StoreParcelsState>(
    'erreur : failure avec erreur typée et événement d’échec',
    setUp: () => when(
      () => repo.listStoreParcels(
        's1',
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenThrow(const ForbiddenException('x', 'wrong-store')),
    build: build,
    act: (b) => b.add(const StoreParcelsRequested()),
    verify: (b) {
      expect(b.state.status, StoreParcelsStatus.failure);
      expect(b.state.error?.code, 'wrong-store');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.storeParcelsLoadFailed,
          properties: {'error_code': 'wrong-store'},
        ),
      ).called(1);
    },
  );

  blocTest<StoreParcelsBloc, StoreParcelsState>(
    'réponse arrivée après un changement d’onglet : ignorée',
    setUp: () {
      final slow = Completer<StoreParcelPage>();
      when(
        () => repo.listStoreParcels(
          's1',
          tab: any(named: 'tab'),
          query: any(named: 'query'),
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer(
        (i) => i.namedArguments[#tab] == StoreParcelTab.toReceive
            ? slow.future
            : Future.value(_page(['d'], total: 1)),
      );
      addTearDown(() {
        if (!slow.isCompleted) slow.complete(_page(['old'], total: 9));
      });
      // La réponse lente de « À recevoir » arrive après l'onglet À livrer.
      Future<void>.delayed(
        const Duration(milliseconds: 50),
        () => slow.complete(_page(['old'], total: 9)),
      );
    },
    build: build,
    act: (b) async {
      b.add(const StoreParcelsRequested());
      await Future<void>.delayed(Duration.zero);
      b.add(const StoreParcelsTabChanged(StoreParcelTab.toDeliver));
    },
    wait: const Duration(milliseconds: 100),
    verify: (b) {
      expect(b.state.tab, StoreParcelTab.toDeliver);
      expect(b.state.items.map((p) => p.bidId), ['d']);
      expect(b.state.totals[StoreParcelTab.toReceive], isNot(9));
    },
  );

  // T8 (report de T7) : un « fonction absente » arrivé après un changement
  // d'onglet est périmé, comme une page : l'écran ne se referme pas.
  blocTest<StoreParcelsBloc, StoreParcelsState>(
    'StoresUnavailableException arrivée après un changement d’onglet : '
    'ignorée',
    setUp: () {
      final slow = Completer<StoreParcelPage>();
      when(
        () => repo.listStoreParcels(
          's1',
          tab: any(named: 'tab'),
          query: any(named: 'query'),
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer(
        (i) => i.namedArguments[#tab] == StoreParcelTab.toReceive
            ? slow.future
            : Future.value(_page(['d'], total: 1)),
      );
      addTearDown(() {
        if (!slow.isCompleted) slow.complete(_page(['old']));
      });
      Future<void>.delayed(
        const Duration(milliseconds: 50),
        () => slow.completeError(const StoresUnavailableException(status: 404)),
      );
    },
    build: build,
    act: (b) async {
      b.add(const StoreParcelsRequested());
      await Future<void>.delayed(Duration.zero);
      b.add(const StoreParcelsTabChanged(StoreParcelTab.toDeliver));
    },
    wait: const Duration(milliseconds: 100),
    verify: (b) {
      expect(b.state.tab, StoreParcelTab.toDeliver);
      expect(b.state.status, StoreParcelsStatus.loaded);
      expect(b.state.items.map((p) => p.bidId), ['d']);
    },
  );
}
