import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/store_work/presentation/widgets/store_receive_panel.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

StoreParcelModel _row(String id) => StoreParcelModel.fromJson({
  'bidId': id,
  'trackingNumber': 'DON-$id',
  'content': 'Vêtements',
  'weightKg': 6,
  'senderShortName': 'Awa S.',
  'status': 'ACCEPTED',
  'departureDate': '2026-12-04',
  'routeLabel': 'Paris → Abidjan',
});

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;
  final fr = lookupAppLocalizations(AppL10n.fr);

  setUpAll(() => registerFallbackValue(StoreParcelTab.toReceive));

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => repo.parcelCount(any(), any())).thenAnswer((_) async => 3);
  });

  void stub(Future<StoreParcelPage> Function(int page) answer) {
    when(
      () => repo.listStoreParcels(
        's1',
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((i) => answer(i.namedArguments[#page] as int));
  }

  Future<void> pump(WidgetTester tester, {bool settle = true}) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: AppL10n.fr,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider(
              create: (_) =>
                  StoreParcelsBloc(repo, analytics, 's1')
                    ..add(const StoreParcelsRequested()),
              child: const StoreReceivePanel(),
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('chargement : un indicateur sous le titre', (tester) async {
    stub(
      (_) => Future.delayed(
        const Duration(seconds: 1),
        () => const StoreParcelPage(content: [], page: 0, last: true),
      ),
    );
    await pump(tester, settle: false);
    expect(find.text(fr.storeReceivePanelTitle), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));
  });

  testWidgets('vide : dit de scanner le QR du colis', (tester) async {
    stub((_) async => const StoreParcelPage(content: [], page: 0, last: true));
    await pump(tester);
    expect(find.text(fr.storeParcelsEmptyToReceiveTitle), findsOneWidget);
    expect(find.text(fr.storeReceivePanelEmptyBody), findsOneWidget);
  });

  testWidgets('échec : message et « Réessayer » relit la liste', (
    tester,
  ) async {
    var failing = true;
    stub((_) async {
      if (failing) throw Exception('boom');
      return StoreParcelPage(content: [_row('A1')], page: 0, last: true);
    });
    await pump(tester);
    expect(find.text(fr.commonRetry), findsOneWidget);
    failing = false;
    await tester.tap(find.text(fr.commonRetry));
    await tester.pumpAndSettle();
    expect(find.text('DON-A1'), findsOneWidget);
    expect(find.text(fr.commonRetry), findsNothing);
  });

  testWidgets('liste : total à droite du titre et « Voir plus » charge la '
      'suite', (tester) async {
    stub(
      (page) async => page == 0
          ? StoreParcelPage(
              content: [_row('B1')],
              page: 0,
              last: false,
              totalElements: 3,
            )
          : StoreParcelPage(content: [_row('B2')], page: 1, last: true),
    );
    await pump(tester);
    expect(find.text('DON-B1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.text(fr.storeParcelsMore));
    await tester.pumpAndSettle();
    expect(find.text('DON-B2'), findsOneWidget);
    expect(find.text(fr.storeParcelsMore), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
