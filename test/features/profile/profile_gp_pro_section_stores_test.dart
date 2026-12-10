import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_cubit.dart';
import 'package:dony/features/gp_pro/data/models/gp_pro_status.dart';
import 'package:dony/features/gp_pro/data/repositories/gp_pro_repository.dart';
import 'package:dony/features/profile/presentation/widgets/profile_gp_pro_section.dart';
import 'package:dony/features/profile/presentation/widgets/profile_sections.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

/// Titre de la section « GP Pro ».
Finder _sectionTitle(String text) => find.descendant(
  of: find.byType(ProfileSectionLabel),
  matching: find.text(text),
);

/// GP Pro actif : la section s'appelle « GP Pro », sa ligne « Mon badge »
/// (nouveau style, lot 2c) ; « GP Pro » n'apparaît plus qu'une fois, dans le
/// titre de section, jamais en doublon sur la ligne.
void _expectSectionTitleAndActiveRow(AppLocalizations l) {
  expect(find.text(l.profileSectionGpPro), findsOneWidget);
  expect(_sectionTitle(l.profileSectionGpPro), findsOneWidget);
  expect(find.text(l.profileGpProActiveLabel), findsOneWidget);
  expect(find.text(l.profileGpProActivePill), findsOneWidget);
}

class _MockStoresRepository extends Mock implements CompanyStoresRepository {}

class _MockGpProRepository extends Mock implements GpProRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

const _traveler = UserModel(
  id: 'u1',
  roles: ['TRAVELER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
);

final _company = _traveler.copyWith(
  gpPro: true,
  businessName: 'ETS KONE',
  businessCountry: 'CI',
);

const _store = StoreModel(id: 's1', name: 'Abidjan, Cocody');

void main() {
  late _MockStoresRepository stores;
  late _MockGpProRepository gpPro;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUp(() {
    stores = _MockStoresRepository();
    gpPro = _MockGpProRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => gpPro.fetchStatus(),
    ).thenAnswer((_) async => const GpProStatus(state: GpProState.none));
    getIt
      ..registerSingleton<AnalyticsService>(analytics)
      ..registerFactory<GpProCubit>(() => GpProCubit(gpPro, analytics))
      ..registerFactory<StoresBloc>(() => StoresBloc(stores, analytics));
  });

  tearDown(() async => getIt.reset());

  Future<void> pump(
    WidgetTester tester,
    UserModel user, {
    Locale locale = AppL10n.fr,
    bool settle = true,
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
            body: SingleChildScrollView(child: ProfileGpProSection(user: user)),
          ),
        ),
        GoRoute(
          path: '/profile/stores',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: context.pop,
              child: const Text('écran magasins'),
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
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  group(
    'gp_pro_section_shows_my_stores_row_only_for_company_and_available',
    () {
      testWidgets('société validée : « Mes magasins » avec le nombre', (
        tester,
      ) async {
        when(
          () => stores.listStores(),
        ).thenAnswer((_) async => [_store, _store]);
        await pump(tester, _company);

        _expectSectionTitleAndActiveRow(fr);
        expect(find.text(fr.profileGpProActivePill), findsOneWidget);
        expect(find.text(fr.companyStoresTitle), findsOneWidget);
        expect(find.text('2 magasins, leurs horaires'), findsOneWidget);
        // L'équipe n'est pas dans le graphe de ce test : pas de « Mon
        // équipe » (voir profile_gp_pro_section_team_test.dart).
        expect(find.text('Mon équipe'), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('aucun magasin : la ligne invite à en ajouter un', (
        tester,
      ) async {
        when(() => stores.listStores()).thenAnswer((_) async => []);
        await pump(tester, _company);

        expect(find.text(fr.companyStoresTitle), findsOneWidget);
        expect(find.text(fr.companyStoresRowSubtitle(0)), findsOneWidget);
      });

      testWidgets('anglais', (tester) async {
        when(() => stores.listStores()).thenAnswer((_) async => [_store]);
        await pump(tester, _company, locale: AppL10n.en);

        expect(find.text(en.companyStoresTitle), findsOneWidget);
        expect(find.text('1 store, its opening hours'), findsOneWidget);
      });

      testWidgets('toucher la ligne ouvre /profile/stores, relit au retour', (
        tester,
      ) async {
        when(() => stores.listStores()).thenAnswer((_) async => [_store]);
        await pump(tester, _company);

        await tester.tap(find.text(fr.companyStoresTitle));
        await tester.pumpAndSettle();
        expect(find.text('écran magasins'), findsOneWidget);

        when(
          () => stores.listStores(),
        ).thenAnswer((_) async => [_store, _store, _store]);
        await tester.tap(find.text('écran magasins'));
        await tester.pumpAndSettle();
        expect(find.text('3 magasins, leurs horaires'), findsOneWidget);
      });

      testWidgets(
        'lecture en échec (hors ligne, 5xx) : pas de ligne, section inchangée',
        (tester) async {
          when(() => stores.listStores()).thenThrow(Exception('réseau'));
          await pump(tester, _company);

          _expectSectionTitleAndActiveRow(fr);
          expect(find.text(fr.companyStoresTitle), findsNothing);
          expect(find.byType(Divider), findsNothing);
          expect(find.text(fr.commonLoadError), findsNothing);
        },
      );

      testWidgets('chargement : une seule ligne GP Pro, rien ne s’ajoute', (
        tester,
      ) async {
        final pending = Completer<List<StoreModel>>();
        when(() => stores.listStores()).thenAnswer((_) => pending.future);
        await pump(tester, _company, settle: false);

        _expectSectionTitleAndActiveRow(fr);
        expect(find.text(fr.companyStoresTitle), findsNothing);
        expect(find.byType(Divider), findsNothing);

        pending.complete([_store]);
        await tester.pumpAndSettle();
        expect(find.text(fr.companyStoresTitle), findsOneWidget);
      });

      testWidgets('retour de « Mes magasins » : la ligne reste pendant la '
          'relecture, puis le nombre change', (tester) async {
        when(() => stores.listStores()).thenAnswer((_) async => [_store]);
        await pump(tester, _company);
        await tester.tap(find.text(fr.companyStoresTitle));
        await tester.pumpAndSettle();

        final pending = Completer<List<StoreModel>>();
        when(() => stores.listStores()).thenAnswer((_) => pending.future);
        await tester.tap(find.text('écran magasins'));
        await tester.pumpAndSettle();
        expect(find.text('1 magasin, ses horaires'), findsOneWidget);

        pending.complete([_store, _store]);
        await tester.pumpAndSettle();
        expect(find.text('2 magasins, leurs horaires'), findsOneWidget);
      });

      testWidgets('relecture en échec : la dernière liste connue reste', (
        tester,
      ) async {
        when(() => stores.listStores()).thenAnswer((_) async => [_store]);
        await pump(tester, _company);
        await tester.tap(find.text(fr.companyStoresTitle));
        await tester.pumpAndSettle();

        when(() => stores.listStores()).thenThrow(Exception('réseau'));
        await tester.tap(find.text('écran magasins'));
        await tester.pumpAndSettle();
        expect(find.text('1 magasin, ses horaires'), findsOneWidget);
      });

      testWidgets(
        'GP Pro sans raison sociale : pas une société, rien demandé',
        (tester) async {
          await pump(tester, _traveler.copyWith(gpPro: true));

          _expectSectionTitleAndActiveRow(fr);
          expect(find.text(fr.companyStoresTitle), findsNothing);
          verifyNever(() => stores.listStores());
        },
      );

      testWidgets('pas GP Pro : rien demandé', (tester) async {
        await pump(tester, _traveler);

        expect(find.text('Devenir GP Pro'), findsOneWidget);
        expect(find.text(fr.companyStoresTitle), findsNothing);
        verifyNever(() => stores.listStores());
      });
    },
  );

  group('ligne d\'un GP Pro actif', () {
    testWidgets('français : « Mon badge » avec la pastille « Actif »', (
      tester,
    ) async {
      await pump(tester, _traveler.copyWith(gpPro: true));

      expect(fr.profileGpProActiveLabel, 'Mon badge');
      _expectSectionTitleAndActiveRow(fr);
      expect(tester.takeException(), isNull);
    });

    testWidgets('anglais : « My badge »', (tester) async {
      await pump(tester, _traveler.copyWith(gpPro: true), locale: AppL10n.en);

      expect(en.profileGpProActiveLabel, 'My badge');
      _expectSectionTitleAndActiveRow(en);
      expect(find.text('Mon badge'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pas GP Pro : « Devenir GP Pro », jamais « Mon badge »', (
      tester,
    ) async {
      await pump(tester, _traveler);

      expect(find.text(fr.profileGpProBecome), findsOneWidget);
      expect(find.text(fr.profileGpProActiveLabel), findsNothing);
    });
  });

  testWidgets('gp_pro_section_unchanged_when_stores_unavailable', (
    tester,
  ) async {
    when(
      () => stores.listStores(),
    ).thenThrow(const StoresUnavailableException(status: 404));
    await pump(tester, _company);

    _expectSectionTitleAndActiveRow(fr);
    expect(fr.gpProBadgeLabel, fr.profileSectionGpPro);
    expect(find.text(fr.profileGpProActivePill), findsOneWidget);
    expect(find.text(fr.companyStoresTitle), findsNothing);
    expect(find.text(fr.commonLoadError), findsNothing);
    // Une seule ligne dans la carte, sans séparateur orphelin.
    expect(find.byType(Divider), findsNothing);
  });
}
