import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/bloc/team_bloc.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_cubit.dart';
import 'package:dony/features/gp_pro/data/models/gp_pro_status.dart';
import 'package:dony/features/gp_pro/data/repositories/gp_pro_repository.dart';
import 'package:dony/features/profile/bloc/profile_refresh_signal.dart';
import 'package:dony/features/profile/presentation/widgets/profile_gp_pro_section.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockStoresRepository extends Mock implements CompanyStoresRepository {}

class _MockGpProRepository extends Mock implements GpProRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

final _company = const UserModel(
  id: 'u1',
  roles: ['TRAVELER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
).copyWith(gpPro: true, businessName: 'ETS KONE', businessCountry: 'CI');

const _store = StoreModel(id: 's1', name: 'Abidjan, Cocody');

const _team = [
  TeamMemberModel(id: 'l1', firstName: 'Moussa', status: 'ACCEPTED'),
  TeamMemberModel(id: 'l2', username: 'ibrahim.k'),
  TeamMemberModel(id: 'l3', firstName: 'Fanta', status: 'ACCEPTED'),
  TeamMemberModel(
    id: 'l4',
    firstName: 'Seydou',
    status: 'ACCEPTED',
    role: 'STOREKEEPER',
    storeId: 's1',
  ),
  TeamMemberModel(
    id: 'l5',
    firstName: 'Awa',
    status: 'PENDING_CONFIRMATION',
    role: 'STOREKEEPER',
    storeId: 's1',
  ),
];

void main() {
  late _MockStoresRepository repo;
  late _MockGpProRepository gpPro;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUp(() {
    repo = _MockStoresRepository();
    gpPro = _MockGpProRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => gpPro.fetchStatus(),
    ).thenAnswer((_) async => const GpProStatus(state: GpProState.none));
    when(() => repo.listStores()).thenAnswer((_) async => [_store]);
    when(() => repo.listMembers()).thenAnswer((_) async => _team);
    getIt
      ..registerSingleton<AnalyticsService>(analytics)
      ..registerFactory<GpProCubit>(() => GpProCubit(gpPro, analytics))
      ..registerFactory<StoresBloc>(() => StoresBloc(repo, analytics))
      ..registerFactory<TeamBloc>(() => TeamBloc(repo, analytics));
  });

  tearDown(() async => getIt.reset());

  Future<void> pump(WidgetTester tester, {Locale locale = AppL10n.fr}) async {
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
              child: ProfileGpProSection(user: _company),
            ),
          ),
        ),
        GoRoute(
          path: '/profile/team',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: context.pop,
              child: const Text('écran équipe'),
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
  }

  group('gp_pro_section_shows_my_team_row_only_for_company_and_available', () {
    testWidgets('« Mon équipe » sous « Mes magasins », avec le compte et '
        'les demandes à confirmer', (tester) async {
      await pump(tester);

      final stores = find.text(fr.companyStoresTitle);
      final team = find.text(fr.companyTeamTitle);
      expect(stores, findsOneWidget);
      expect(team, findsOneWidget);
      expect(
        tester.getTopLeft(stores).dy,
        lessThan(tester.getTopLeft(team).dy),
      );
      expect(find.text('3 voyageurs et 1 magasinier'), findsOneWidget);
      expect(find.text('1 à confirmer'), findsOneWidget);
      // Seuls les membres sont lus pour la ligne : ni magasins ni liens.
      verifyNever(() => repo.listInviteLinks());
      expect(tester.takeException(), isNull);
    });

    testWidgets('anglais', (tester) async {
      await pump(tester, locale: AppL10n.en);

      expect(find.text(en.companyTeamTitle), findsOneWidget);
      expect(find.text('3 travelers and 1 storekeeper'), findsOneWidget);
      expect(find.text('1 to confirm'), findsOneWidget);
    });

    testWidgets('équipe vide : la ligne invite à ajouter quelqu’un', (
      tester,
    ) async {
      when(() => repo.listMembers()).thenAnswer((_) async => []);
      await pump(tester);

      expect(find.text(fr.companyTeamTitle), findsOneWidget);
      expect(find.text(fr.companyTeamRowEmpty), findsOneWidget);
    });

    testWidgets('toucher la ligne ouvre /profile/team, relit au retour', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text(fr.companyTeamTitle));
      await tester.pumpAndSettle();
      expect(find.text('écran équipe'), findsOneWidget);

      when(() => repo.listMembers()).thenAnswer((_) async => [_team.first]);
      await tester.tap(find.text('écran équipe'));
      await tester.pumpAndSettle();
      expect(find.text('1 voyageur'), findsOneWidget);
      expect(find.text('1 à confirmer'), findsNothing);
    });

    testWidgets('équipe absente du back : pas de ligne', (tester) async {
      when(
        () => repo.listMembers(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      await pump(tester);

      expect(find.text(fr.companyStoresTitle), findsOneWidget);
      expect(find.text(fr.companyTeamTitle), findsNothing);
      expect(find.text(fr.commonLoadError), findsNothing);
    });

    testWidgets('magasins absents du back : aucune des deux lignes', (
      tester,
    ) async {
      when(
        () => repo.listStores(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      await pump(tester);

      expect(find.text(fr.companyStoresTitle), findsNothing);
      expect(find.text(fr.companyTeamTitle), findsNothing);
      expect(find.byType(Divider), findsNothing);
    });
  });

  group('première lecture ratée (hors ligne à l’ouverture de Moi)', () {
    testWidgets('relue au retour au premier plan : les lignes apparaissent', (
      tester,
    ) async {
      when(() => repo.listStores()).thenThrow(Exception('réseau'));
      when(() => repo.listMembers()).thenThrow(Exception('réseau'));
      await pump(tester);
      expect(find.text(fr.companyStoresTitle), findsNothing);
      expect(find.text(fr.companyTeamTitle), findsNothing);

      when(() => repo.listStores()).thenAnswer((_) async => [_store]);
      when(() => repo.listMembers()).thenAnswer((_) async => _team);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(fr.companyStoresTitle), findsOneWidget);
      expect(find.text(fr.companyTeamTitle), findsOneWidget);
    });

    testWidgets('relue au rafraîchissement de Moi', (tester) async {
      when(() => repo.listStores()).thenThrow(Exception('réseau'));
      await pump(tester);
      expect(find.text(fr.companyStoresTitle), findsNothing);

      when(() => repo.listStores()).thenAnswer((_) async => [_store]);
      notifyProfileRefreshRequested();
      await tester.pumpAndSettle();

      expect(find.text(fr.companyStoresTitle), findsOneWidget);
      expect(find.text(fr.companyTeamTitle), findsOneWidget);
    });

    testWidgets('liste déjà lue : le retour au premier plan ne relit rien', (
      tester,
    ) async {
      await pump(tester);
      clearInteractions(repo);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      verifyNever(() => repo.listStores());
      verifyNever(() => repo.listMembers());
    });
  });
}
