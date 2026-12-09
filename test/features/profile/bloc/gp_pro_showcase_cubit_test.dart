import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/profile/bloc/gp_pro_showcase_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements PriceGridRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _grid = PublicPriceGrid(
  currency: 'EUR',
  priceBeforeServiceFee: false,
  items: [
    PublicPriceGridItem(label: 'Téléphone', unitPriceDisplay: 42),
    PublicPriceGridItem(label: 'Document', unitPriceDisplay: 10.5),
  ],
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

  blocTest<GpProShowcaseCubit, GpProShowcaseState>(
    'charge la grille publique',
    setUp: () =>
        when(() => repo.getPublicGrid('t1')).thenAnswer((_) async => _grid),
    build: () => GpProShowcaseCubit(repo, analytics),
    act: (c) => c.load('t1'),
    expect: () => [
      const GpProShowcaseState(gridStatus: GpProGridStatus.loading),
      const GpProShowcaseState(gridStatus: GpProGridStatus.loaded, grid: _grid),
    ],
  );

  blocTest<GpProShowcaseCubit, GpProShowcaseState>(
    'sans grille (404, ancien back) ou en erreur : absente, sans bruit',
    setUp: () =>
        when(() => repo.getPublicGrid(any())).thenAnswer((_) async => null),
    build: () => GpProShowcaseCubit(repo, analytics),
    act: (c) async {
      await c.load('t1');
      when(() => repo.getPublicGrid(any())).thenThrow(Exception('réseau'));
      await c.load('t1');
    },
    skip: 1,
    expect: () => [
      const GpProShowcaseState(gridStatus: GpProGridStatus.absent),
      const GpProShowcaseState(gridStatus: GpProGridStatus.loading),
      const GpProShowcaseState(gridStatus: GpProGridStatus.absent),
    ],
  );

  blocTest<GpProShowcaseCubit, GpProShowcaseState>(
    'choisit l onglet',
    build: () => GpProShowcaseCubit(repo, analytics),
    act: (c) => c.selectTab(GpProShowcaseTab.reviews),
    expect: () => [const GpProShowcaseState(tab: GpProShowcaseTab.reviews)],
  );

  blocTest<GpProShowcaseCubit, GpProShowcaseState>(
    'ajoute et retire des articles, total et nombre suivent',
    seed: () => const GpProShowcaseState(
      gridStatus: GpProGridStatus.loaded,
      grid: _grid,
    ),
    build: () => GpProShowcaseCubit(repo, analytics),
    act: (c) => c
      ..increment('Téléphone')
      ..increment('Téléphone')
      ..increment('Document')
      ..decrement('Téléphone')
      ..decrement('Ordinateur'),
    verify: (c) {
      expect(c.state.quantities, {'Téléphone': 1, 'Document': 1});
      expect(c.state.selectedCount, 2);
      expect(c.state.total, 52.5);
    },
  );

  test('retirer jusqu à zéro efface l article ; clearSelection vide tout', () {
    final c = GpProShowcaseCubit(repo, analytics)
      ..emit(
        const GpProShowcaseState(
          gridStatus: GpProGridStatus.loaded,
          grid: _grid,
          quantities: {'Téléphone': 1, 'Document': 2},
        ),
      )
      ..decrement('Téléphone');
    expect(c.state.quantities, {'Document': 2});
    c.clearSelection();
    expect(c.state.quantities, isEmpty);
    expect(c.state.total, 0);
  });

  test('un article inconnu de la grille ne s ajoute pas', () {
    final c = GpProShowcaseCubit(repo, analytics)
      ..emit(
        const GpProShowcaseState(
          gridStatus: GpProGridStatus.loaded,
          grid: _grid,
        ),
      )
      ..increment('Ordinateur');
    expect(c.state.quantities, isEmpty);
  });

  test('mesure l onglet choisi et les actions, sans donnée personnelle', () {
    GpProShowcaseCubit(repo, analytics)
      ..selectTab(GpProShowcaseTab.prices)
      ..selectTab(GpProShowcaseTab.prices)
      ..trackAction(GpProShowcaseAction.sendParcel, tripCount: 2);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.gpShowcaseTabSelected,
        properties: {'tab': 'prices'},
      ),
    ).called(1);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.gpShowcaseActionTapped,
        properties: {'action': 'send_parcel', 'items': 0, 'trips': 2},
      ),
    ).called(1);
  });
}
