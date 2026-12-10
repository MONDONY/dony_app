import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/member_activity_bloc.dart';
import 'package:dony/features/company_stores/data/models/member_activity_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/screens/member_activity_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

final _received = MemberActivityModel(
  bidId: 'b1',
  trackingNumber: 'YD-7Q2M',
  step: 'STORE_ARRIVAL',
  stepLabel: 'Arrivé au magasin · Cocody',
  scannedAt: DateTime.utc(2026, 11, 30, 10, 5),
  storeName: 'Abidjan, Cocody',
);

final _departed = MemberActivityModel(
  bidId: 'b2',
  trackingNumber: 'YD-9XKP',
  step: 'DEPART',
  scannedAt: DateTime.utc(2026, 11, 29, 8),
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

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    String? name = 'Awa',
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
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/activity'),
              child: const Text('équipe'),
            ),
          ),
        ),
        GoRoute(
          path: '/activity',
          builder: (_, _) => BlocProvider(
            create: (_) =>
                MemberActivityBloc(repo, analytics, 'l1')
                  ..add(const MemberActivityRequested(trackView: true)),
            child: MemberActivityScreen(memberName: name),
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
    await tester.tap(find.text('équipe'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('étapes : libellé du back, numéro, magasin ; « Voir plus »', (
    tester,
  ) async {
    when(() => repo.memberActivity('l1', 0)).thenAnswer(
      (_) async =>
          MemberActivityPage(content: [_received], page: 0, last: false),
    );
    when(() => repo.memberActivity('l1', 1)).thenAnswer(
      (_) async =>
          MemberActivityPage(content: [_departed], page: 1, last: true),
    );
    await pump(tester);

    expect(find.text(fr.teamActivityTitleNamed('Awa')), findsOneWidget);
    expect(find.text('Arrivé au magasin · Cocody'), findsOneWidget);
    expect(find.textContaining('YD-7Q2M'), findsOneWidget);
    expect(find.textContaining('Abidjan, Cocody'), findsOneWidget);

    await tester.tap(find.text(fr.teamActivityMore));
    await tester.pumpAndSettle();

    expect(find.textContaining('YD-9XKP'), findsOneWidget);
    // Libellé absent (back ancien) : texte neutre, jamais le code brut.
    expect(find.text(fr.teamActivityStepFallback), findsOneWidget);
    expect(find.text('DEPART'), findsNothing);
    // Dernière page : plus de « Voir plus ».
    expect(find.text(fr.teamActivityMore), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('aucune activité : dit ce qui apparaîtra ici', (tester) async {
    when(() => repo.memberActivity('l1', 0)).thenAnswer(
      (_) async => const MemberActivityPage(content: [], page: 0, last: true),
    );
    await pump(tester, name: null);

    expect(find.text(fr.teamActivityTitle), findsOneWidget);
    expect(find.text(fr.teamActivityEmptyTitle), findsOneWidget);
    expect(find.text(fr.teamActivityEmptyDescription), findsOneWidget);
  });

  testWidgets('chargement puis erreur, « Réessayer » relit', (tester) async {
    final pending = Completer<MemberActivityPage>();
    var calls = 0;
    when(() => repo.memberActivity('l1', 0)).thenAnswer((_) {
      calls++;
      if (calls == 1) return pending.future;
      return Future.value(
        MemberActivityPage(content: [_received], page: 0, last: true),
      );
    });
    await pump(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    pending.completeError(const OfflineException());
    await tester.pumpAndSettle();
    expect(find.text(fr.commonLoadError), findsOneWidget);

    await tester.tap(find.text(fr.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('Arrivé au magasin · Cocody'), findsOneWidget);
  });

  testWidgets('page suivante en échec : la liste reste, message court', (
    tester,
  ) async {
    when(() => repo.memberActivity('l1', 0)).thenAnswer(
      (_) async =>
          MemberActivityPage(content: [_received], page: 0, last: false),
    );
    when(
      () => repo.memberActivity('l1', 1),
    ).thenThrow(const OfflineException());
    await pump(tester);

    await tester.tap(find.text(fr.teamActivityMore));
    await tester.pumpAndSettle();

    expect(find.text('Arrivé au magasin · Cocody'), findsOneWidget);
    expect(find.text(fr.teamActivityMoreFailed), findsOneWidget);
    expect(find.text(fr.teamActivityMore), findsOneWidget);
  });

  testWidgets('fonction absente : l’écran se referme', (tester) async {
    when(
      () => repo.memberActivity('l1', 0),
    ).thenThrow(const StoresUnavailableException(status: 404));
    await pump(tester);

    expect(find.byType(MemberActivityScreen), findsNothing);
    expect(find.text('équipe'), findsOneWidget);
  });

  testWidgets('anglais, 360 dp : rien ne déborde', (tester) async {
    when(() => repo.memberActivity('l1', 0)).thenAnswer(
      (_) async =>
          MemberActivityPage(content: [_received], page: 0, last: false),
    );
    await pump(tester, locale: AppL10n.en);

    expect(tester.takeException(), isNull);
    expect(find.text(en.teamActivityTitleNamed('Awa')), findsOneWidget);
    expect(find.text(en.teamActivityMore), findsOneWidget);
  });
}
