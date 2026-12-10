import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/bloc/memberships_cubit.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/store_work/presentation/widgets/work_block.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _kone = MembershipModel(
  linkId: 'l1',
  companyId: 'c1',
  companyName: 'ETS KONE',
  role: 'STOREKEEPER',
  storeId: 's1',
  storeName: 'Abidjan, Cocody',
);
const _diallo = MembershipModel(
  linkId: 'l2',
  companyId: 'c2',
  companyName: 'Diallo Transit',
  role: 'STOREKEEPER',
  storeId: 's2',
  storeName: 'Paris 18e',
);
const _traveler = MembershipModel(
  linkId: 'l3',
  companyId: 'c1',
  companyName: 'ETS KONE',
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUpAll(() => registerFallbackValue(StoreParcelTab.toReceive));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => repo.parcelCount(any(), any())).thenAnswer(
      (i) async => i.positionalArguments[1] == StoreParcelTab.toReceive ? 3 : 2,
    );
  });

  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    bool provide = true,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: provide
                  ? BlocProvider(
                      create: (_) => MembershipsCubit(repo, analytics)..load(),
                      child: const WorkBlock(),
                    )
                  : const WorkBlock(),
            ),
          ),
        ),
        GoRoute(
          path: '/work/carrier-trips',
          builder: (_, _) => const Text('carrier trips'),
        ),
        GoRoute(
          path: '/work/stores/:storeId/parcels',
          builder: (_, state) => Text(
            'parcels ${state.pathParameters['storeId']} '
            '${state.uri.queryParameters['tab']}',
          ),
        ),
        GoRoute(
          path: '/tracking/store/:storeId',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: Text('store scan ${state.pathParameters['storeId']}'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group('work_block_hidden_without_membership', () {
    testWidgets('aucune équipe : rien n’apparaît', (tester) async {
      when(() => repo.myMemberships()).thenAnswer((_) async => []);
      await pump(tester);
      expect(find.byKey(const Key('work-block')), findsNothing);
      expect(find.textContaining(fr.workBlockTitle('')), findsNothing);
    });

    testWidgets('voyageur d’équipe seul (ligne T10 absente) : rien', (
      tester,
    ) async {
      when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
      await pump(tester);
      expect(find.byKey(const Key('work-block')), findsNothing);
    });

    testWidgets('sans cubit fourni (écran de test du hub) : rien', (
      tester,
    ) async {
      await pump(tester, provide: false);
      expect(find.byKey(const Key('work-block')), findsNothing);
    });
  });

  testWidgets('unavailable_404_hides_everything : fonction absente', (
    tester,
  ) async {
    when(
      () => repo.myMemberships(),
    ).thenThrow(const StoresUnavailableException(status: 404));
    await pump(tester);
    expect(find.byKey(const Key('work-block')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('work_block_shows_one_row_per_store', (tester) async {
    when(
      () => repo.myMemberships(),
    ).thenAnswer((_) async => [_kone, _diallo, _traveler]);
    await pump(tester);

    expect(find.byKey(const Key('work-row-s1')), findsOneWidget);
    expect(find.byKey(const Key('work-row-s2')), findsOneWidget);
    expect(find.text(fr.workBlockTitle('ETS KONE')), findsOneWidget);
    expect(find.text(fr.workBlockTitle('Diallo Transit')), findsOneWidget);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
    expect(find.text(fr.workTileToReceiveTitle), findsNWidgets(2));
    expect(find.text(fr.workTileToDeliverTitle), findsNWidgets(2));
    expect(find.text(fr.workTileScanTitle), findsNWidgets(2));
    // Compteurs des onglets.
    expect(find.text('3'), findsNWidgets(2));
    expect(find.text('2'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('« Colis à livrer » ouvre la liste sur l’onglet À livrer', (
    tester,
  ) async {
    when(() => repo.myMemberships()).thenAnswer((_) async => [_kone]);
    await pump(tester);
    await tester.tap(find.text(fr.workTileToDeliverTitle));
    await tester.pumpAndSettle();
    expect(find.text('parcels s1 to_deliver'), findsOneWidget);
  });

  testWidgets('« Colis à recevoir » ouvre la liste sur l’onglet À recevoir', (
    tester,
  ) async {
    when(() => repo.myMemberships()).thenAnswer((_) async => [_kone]);
    await pump(tester);
    await tester.tap(find.text(fr.workTileToReceiveTitle));
    await tester.pumpAndSettle();
    expect(find.text('parcels s1 to_receive'), findsOneWidget);
  });

  testWidgets(
    '« Scanner un colis » pousse le mode magasin, retour à Activités',
    (tester) async {
      when(() => repo.myMemberships()).thenAnswer((_) async => [_kone]);
      await pump(tester);
      await tester.tap(find.text(fr.workTileScanTitle));
      await tester.pumpAndSettle();
      expect(find.text('store scan s1'), findsOneWidget);
      // Route poussée : le retour ramène au bloc, l'onglet Suivi n'est pas
      // touché.
      await tester.tap(find.text('store scan s1'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('work-row-s1')), findsOneWidget);
    },
  );

  testWidgets('EN à 360 dp : tout tient, aucun débordement', (tester) async {
    when(() => repo.myMemberships()).thenAnswer((_) async => [_kone]);
    await pump(tester, locale: AppL10n.en);
    expect(find.text(en.workBlockTitle('ETS KONE')), findsOneWidget);
    expect(find.text(en.workTileScanTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('ligne « Mes trajets à faire » (T10)', () {
    const trip = CarrierTripModel(announcementId: 't1', companyId: 'c1');

    testWidgets('flag_off_404_hides_row : route absente → ligne absente', (
      tester,
    ) async {
      when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
      when(
        () => repo.carrierTrips(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      await pump(tester);
      expect(find.byKey(const Key('work-block')), findsNothing);
      expect(find.text(fr.carrierTripsTileTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('magasinier + route absente : ses tuiles, sans la ligne', (
      tester,
    ) async {
      when(
        () => repo.myMemberships(),
      ).thenAnswer((_) async => [_kone, _traveler]);
      when(
        () => repo.carrierTrips(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      await pump(tester);
      expect(find.byKey(const Key('work-row-s1')), findsOneWidget);
      expect(find.text(fr.carrierTripsTileTitle), findsNothing);
    });

    for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
      testWidgets('voyageur d’équipe : ligne et compteur '
          '(${locale.languageCode})', (tester) async {
        when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
        when(() => repo.carrierTrips()).thenAnswer((_) async => [trip, trip]);
        await pump(tester, locale: locale);
        expect(find.byKey(const Key('work-row-company-c1')), findsOneWidget);
        expect(find.text(l.carrierTripsTileTitle), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('aucun trajet : la ligne reste, elle mène à l’état vide', (
      tester,
    ) async {
      when(() => repo.myMemberships()).thenAnswer((_) async => [_traveler]);
      when(() => repo.carrierTrips()).thenAnswer((_) async => []);
      await pump(tester);
      await tester.tap(find.text(fr.carrierTripsTileTitle));
      await tester.pumpAndSettle();
      expect(find.text('carrier trips'), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.carrierTripsOpened,
          properties: any(named: 'properties'),
        ),
      ).called(1);
    });
  });
}
