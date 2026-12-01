import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/stores_bloc.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/screens/stores_screen.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

final _weekHours = StoreHoursModel.fromJson({
  for (final d in [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
  ])
    d: [
      {'open': '08:00', 'close': '18:00'},
    ],
});

final _cocody = StoreModel(
  id: 's1',
  name: 'Abidjan, Cocody',
  addressLabel: 'Rue des Jardins, Cocody',
  openNow: true,
  nextChangeLabel: 'jusqu’à 18h',
  phoneE164: '+2250700000000',
  openingHours: _weekHours,
  storekeeperCount: 1,
);

const _bamako = StoreModel(
  id: 's2',
  name: 'Bamako, Hamdallaye',
  addressLabel: 'Près du marché de Hamdallaye',
  nextChangeLabel: 'ouvre lundi, 9h',
);

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  /// Monte l'écran sous `/` -> `/profile/stores`, pour vérifier le retour.
  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 390,
    bool settle = true,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/profile/stores',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('profil')),
        ),
        GoRoute(
          path: '/profile/stores',
          builder: (_, _) => BlocProvider(
            create: (_) =>
                StoresBloc(repo, analytics)
                  ..add(const StoresListRequested(trackView: true)),
            child: const StoresScreen(),
          ),
        ),
        GoRoute(
          path: '/profile/stores/new',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(true),
              child: const Text('formulaire'),
            ),
          ),
        ),
        GoRoute(
          path: '/profile/stores/:id/edit',
          builder: (context, state) =>
              Scaffold(body: Text('édition ${state.pathParameters['id']}')),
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
    if (settle) await tester.pumpAndSettle();
    return router;
  }

  group('stores_screen_shows_open_now_chip_and_empty_state', () {
    testWidgets('liste : nom, adresse, horaires, téléphone, état du moment', (
      tester,
    ) async {
      when(() => repo.listStores()).thenAnswer((_) async => [_cocody, _bamako]);
      await pump(tester);

      expect(find.text(fr.companyStoresTitle), findsOneWidget);
      expect(find.text('Abidjan, Cocody'), findsOneWidget);
      expect(find.text('Rue des Jardins, Cocody'), findsOneWidget);
      expect(find.text('Lundi au samedi, 8h à 18h'), findsOneWidget);
      expect(find.text('+225 07 00 00 00 00'), findsOneWidget);
      expect(find.text('Ouvert · jusqu’à 18h'), findsOneWidget);
      expect(find.text('Fermé · ouvre lundi, 9h'), findsOneWidget);
      expect(find.text('1 magasinier'), findsOneWidget);
      // Le back actuel ne compte pas les magasiniers : aucune pastille.
      expect(find.text('Aucun magasinier'), findsNothing);
      expect(find.text(fr.companyStoresAdd), findsOneWidget);
    });

    testWidgets('liste vide : dit quoi faire, bouton toujours en bas', (
      tester,
    ) async {
      when(() => repo.listStores()).thenAnswer((_) async => []);
      await pump(tester);

      expect(find.text(fr.companyStoresEmptyTitle), findsOneWidget);
      expect(find.text(fr.companyStoresEmptyDescription), findsOneWidget);
      expect(find.text(fr.companyStoresAdd), findsOneWidget);
    });
  });

  testWidgets('chargement : indicateur, bouton désactivé', (tester) async {
    final pending = Completer<List<StoreModel>>();
    when(() => repo.listStores()).thenAnswer((_) => pending.future);
    await pump(tester, settle: false);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsWidgets);
    final add = tester.widget<DonyButton>(find.byType(DonyButton));
    expect(add.onPressed, isNull);
    pending.complete([]);
    await tester.pumpAndSettle();
  });

  testWidgets('erreur : message clair et « Réessayer » qui relit', (
    tester,
  ) async {
    var calls = 0;
    when(() => repo.listStores()).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const OfflineException();
      return [_bamako];
    });
    await pump(tester);

    expect(find.text(fr.commonLoadError), findsOneWidget);
    await tester.tap(find.text(fr.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('Bamako, Hamdallaye'), findsOneWidget);
  });

  testWidgets('fonction absente : l’écran se referme sans erreur', (
    tester,
  ) async {
    when(
      () => repo.listStores(),
    ).thenThrow(const StoresUnavailableException(status: 404));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/profile/stores'),
              child: const Text('profil'),
            ),
          ),
        ),
        GoRoute(
          path: '/profile/stores',
          builder: (_, _) => BlocProvider(
            create: (_) =>
                StoresBloc(repo, analytics)..add(const StoresListRequested()),
            child: const StoresScreen(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('profil'));
    await tester.pumpAndSettle();

    expect(find.byType(StoresScreen), findsNothing);
    expect(find.text('profil'), findsOneWidget);
    expect(find.text(fr.commonLoadError), findsNothing);
  });

  testWidgets('« Ajouter un magasin » ouvre le formulaire, relit au retour', (
    tester,
  ) async {
    var calls = 0;
    when(() => repo.listStores()).thenAnswer((_) async {
      calls++;
      return calls == 1 ? [] : [_bamako];
    });
    await pump(tester);

    await tester.tap(find.text(fr.companyStoresAdd));
    await tester.pumpAndSettle();
    expect(find.text('formulaire'), findsOneWidget);
    await tester.tap(find.text('formulaire'));
    await tester.pumpAndSettle();

    expect(find.text('Bamako, Hamdallaye'), findsOneWidget);
    verify(() => repo.listStores()).called(2);
  });

  testWidgets('relecture ratée au retour du formulaire : la liste reste, '
      'un message propose de réessayer', (tester) async {
    var calls = 0;
    when(() => repo.listStores()).thenAnswer((_) async {
      calls++;
      if (calls == 2) throw const OfflineException();
      return [_bamako];
    });
    await pump(tester);

    await tester.tap(find.text(fr.companyStoresAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.text('formulaire'));
    await tester.pumpAndSettle();

    expect(find.text('Bamako, Hamdallaye'), findsOneWidget);
    expect(find.text(fr.companyListRefreshFailed), findsOneWidget);
    await tester.tap(find.text(fr.commonRetry));
    await tester.pumpAndSettle();
    verify(() => repo.listStores()).called(3);
  });

  testWidgets('toucher la carte ouvre la modification', (tester) async {
    when(() => repo.listStores()).thenAnswer((_) async => [_bamako]);
    await pump(tester);

    await tester.tap(find.text('Bamako, Hamdallaye'));
    await tester.pumpAndSettle();
    expect(find.text('édition s2'), findsOneWidget);
  });

  group('archivage', () {
    Future<void> archive(WidgetTester tester) async {
      await tester.tap(find.byTooltip(fr.storeOptions).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(fr.storeArchive));
      await tester.pumpAndSettle();
      expect(
        find.text(fr.storeArchiveTitle('Abidjan, Cocody')),
        findsOneWidget,
      );
      expect(find.text(fr.storeArchiveMessage), findsOneWidget);
    }

    testWidgets('confirmé : magasin retiré, message de succès', (tester) async {
      when(() => repo.listStores()).thenAnswer((_) async => [_cocody, _bamako]);
      when(() => repo.archiveStore('s1')).thenAnswer((_) async {});
      await pump(tester);

      await archive(tester);
      await tester.tap(find.text(fr.storeArchiveConfirm));
      await tester.pumpAndSettle();

      verify(() => repo.archiveStore('s1')).called(1);
      expect(find.text('Abidjan, Cocody'), findsNothing);
      expect(find.text(fr.storeArchived), findsOneWidget);
    });

    testWidgets('pendant l’envoi : indicateur sur la carte, carte inerte', (
      tester,
    ) async {
      when(() => repo.listStores()).thenAnswer((_) async => [_cocody, _bamako]);
      final pending = Completer<void>();
      when(() => repo.archiveStore('s1')).thenAnswer((_) => pending.future);
      await pump(tester);

      await archive(tester);
      await tester.tap(find.text(fr.storeArchiveConfirm));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final card = find.ancestor(
        of: find.text('Abidjan, Cocody'),
        matching: find.byType(StoreCard),
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Abidjan, Cocody'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('édition s1'), findsNothing);

      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('Abidjan, Cocody'), findsNothing);
    });

    testWidgets('annulé : rien n’est envoyé', (tester) async {
      when(() => repo.listStores()).thenAnswer((_) async => [_cocody]);
      await pump(tester);

      await archive(tester);
      await tester.tap(find.text(fr.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(() => repo.archiveStore(any()));
      expect(find.text('Abidjan, Cocody'), findsOneWidget);
    });

    testWidgets('magasin utilisé par un trajet : message store-in-use', (
      tester,
    ) async {
      when(() => repo.listStores()).thenAnswer((_) async => [_cocody]);
      when(
        () => repo.archiveStore('s1'),
      ).thenThrow(const ConflictException('in use', code: 'store-in-use'));
      await pump(tester);

      await archive(tester);
      await tester.tap(find.text(fr.storeArchiveConfirm));
      await tester.pumpAndSettle();

      expect(find.text(fr.errorStoreInUseMessage), findsOneWidget);
      expect(find.text('Abidjan, Cocody'), findsOneWidget);
    });
  });

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('360 dp, ${locale.languageCode} : « ${l.companyStoresAdd} » '
        'tient sur une ligne, sans réduction', (tester) async {
      when(() => repo.listStores()).thenAnswer((_) async => [_cocody, _bamako]);
      await pump(tester, locale: locale, width: 360);

      expect(tester.takeException(), isNull);
      final button = find.byType(DonyButton);
      expect(button, findsOneWidget);
      final fitted = find.descendant(
        of: button,
        matching: find.byWidgetPredicate(
          (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
        ),
      );
      final text = find.descendant(
        of: button,
        matching: find.text(l.companyStoresAdd),
      );
      expect(
        tester.getSize(fitted).width / tester.getSize(text).width,
        closeTo(1, 0.001),
      );
      expect(tester.getSize(button).height, lessThan(64));
    });
  }
}
