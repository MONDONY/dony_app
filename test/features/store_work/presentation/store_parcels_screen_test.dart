import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/store_work/presentation/screens/store_parcels_screen.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

/// Ligne telle qu'un back (même fautif) pourrait l'envoyer : des champs
/// personnels en trop, qui ne doivent jamais s'afficher.
StoreParcelModel _row(
  String id, {
  String status = 'ACCEPTED',
  String? recipient,
}) => StoreParcelModel.fromJson({
  'bidId': id,
  'trackingNumber': 'DON-$id',
  'content': 'Vêtements',
  'weightKg': 6,
  'senderShortName': 'Awa S.',
  'recipientShortName': recipient,
  'status': status,
  'departureDate': '2026-12-04',
  'routeLabel': 'Paris → Abidjan',
  'canNotifyRecipient': false,
  'senderPhone': '+33612345678',
  'recipientPhone': '+2250701020304',
  'senderName': 'Awa Sow',
  'recipientName': 'Moussa Koné',
});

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
    when(() => repo.parcelCount(any(), any())).thenAnswer((_) async => 1);
  });

  void stub(Future<StoreParcelPage> Function(StoreParcelTab tab) answer) {
    when(
      () => repo.listStoreParcels(
        's1',
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((i) => answer(i.namedArguments[#tab] as StoreParcelTab));
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    StoreParcelTab tab = StoreParcelTab.toReceive,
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
              onPressed: () => context.push('/parcels'),
              child: const Text('hub'),
            ),
          ),
        ),
        GoRoute(
          path: '/parcels',
          builder: (_, _) => BlocProvider(
            create: (_) =>
                StoreParcelsBloc(repo, analytics, 's1', initialTab: tab)
                  ..add(const StoreParcelsRequested(trackView: true)),
            child: const StoreParcelsScreen(
              storeId: 's1',
              storeName: 'Paris 18e',
              companyName: 'ETS KONE',
            ),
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
    await tester.tap(find.text('hub'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
  }

  testWidgets('chargement : indicateur, pas de liste', (tester) async {
    stub(
      (_) => Future.delayed(const Duration(seconds: 1), () {
        return const StoreParcelPage(content: [], page: 0, last: true);
      }),
    );
    await pump(tester, settle: false);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.pumpAndSettle(const Duration(seconds: 2));
  });

  testWidgets('succès : en-tête, onglets avec compteurs, ligne lisible', (
    tester,
  ) async {
    stub(
      (_) async => StoreParcelPage(
        content: [_row('7K2P9')],
        page: 0,
        last: true,
        totalElements: 1,
      ),
    );
    await pump(tester);

    expect(find.text(fr.storeParcelsTitle), findsOneWidget);
    expect(find.text('Paris 18e · ETS KONE'), findsOneWidget);
    expect(find.text(fr.storeParcelsTabToReceive), findsOneWidget);
    expect(find.text(fr.storeParcelsTabToDeliver), findsOneWidget);
    expect(find.text('DON-7K2P9'), findsOneWidget);
    expect(find.text(fr.storeParcelStatusExpected), findsOneWidget);
    expect(find.textContaining(fr.storeParcelFrom('Awa S.')), findsOneWidget);
    expect(find.textContaining('Paris → Abidjan'), findsOneWidget);
    expect(find.text(fr.storeParcelsScan), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('parcel_row_shows_no_phone_and_short_names_only', (tester) async {
    stub(
      (_) async => StoreParcelPage(
        content: [
          _row('A1'),
          _row('A2', status: 'IN_TRANSIT', recipient: 'Moussa K.'),
        ],
        page: 0,
        last: true,
        totalElements: 2,
      ),
    );
    await pump(tester);

    for (final secret in [
      '+33612345678',
      '+2250701020304',
      '0701020304',
      'Awa Sow',
      'Moussa Koné',
      'Koné',
      'Sow',
    ]) {
      expect(find.textContaining(secret), findsNothing, reason: secret);
    }
    expect(find.textContaining('Awa S.'), findsNWidgets(2));
    expect(find.textContaining(fr.storeParcelFor('Moussa K.')), findsOneWidget);
  });

  testWidgets('recipient_name_absent_on_departure_side_rows', (tester) async {
    // Côté départ (ACCEPTED) : même si un back envoyait le prénom, il ne
    // s'affiche pas.
    stub(
      (_) async => StoreParcelPage(
        content: [_row('D1', recipient: 'Moussa K.')],
        page: 0,
        last: true,
        totalElements: 1,
      ),
    );
    await pump(tester);
    expect(find.textContaining('Moussa'), findsNothing);
  });

  testWidgets('vide : dit quoi attendre', (tester) async {
    stub((_) async => const StoreParcelPage(content: [], page: 0, last: true));
    await pump(tester);
    expect(find.text(fr.storeParcelsEmptyToReceiveTitle), findsOneWidget);
    expect(find.text(fr.storeParcelsEmptyToReceiveBody), findsOneWidget);
  });

  testWidgets('erreur wrong-store : texte de la liste, « Réessayer »', (
    tester,
  ) async {
    stub((_) async => throw const ForbiddenException('x', 'wrong-store'));
    await pump(tester);
    expect(find.text(fr.storeParcelsWrongStore), findsOneWidget);
    expect(find.text(fr.commonRetry), findsOneWidget);
    expect(find.text(fr.errorWrongStoreMessage), findsNothing);
  });

  testWidgets('unavailable_404_hides_everything : l’écran se referme', (
    tester,
  ) async {
    stub((_) async => throw const StoresUnavailableException(status: 404));
    await pump(tester);
    expect(find.text(fr.storeParcelsTitle), findsNothing);
    expect(find.text('hub'), findsOneWidget);
  });

  testWidgets('« Voir plus » ajoute la page suivante', (tester) async {
    when(
      () => repo.listStoreParcels(
        's1',
        tab: any(named: 'tab'),
        query: any(named: 'query'),
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer(
      (i) async => i.namedArguments[#page] == 0
          ? StoreParcelPage(content: [_row('P1')], page: 0, last: false)
          : StoreParcelPage(content: [_row('P2')], page: 1, last: true),
    );
    await pump(tester);
    await tester.tap(find.text(fr.storeParcelsMore));
    await tester.pumpAndSettle();
    expect(find.text('DON-P2'), findsOneWidget);
    expect(find.text(fr.storeParcelsMore), findsNothing);
  });

  testWidgets(
    '« Scanner un colis » pousse le mode magasin, retour à la liste',
    (tester) async {
      stub(
        (_) async => const StoreParcelPage(content: [], page: 0, last: true),
      );
      await pump(tester);
      await tester.tap(find.text(fr.storeParcelsScan));
      await tester.pumpAndSettle();
      expect(find.text('store scan s1'), findsOneWidget);
      await tester.tap(find.text('store scan s1'));
      await tester.pumpAndSettle();
      expect(find.text(fr.storeParcelsTitle), findsOneWidget);
    },
  );

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('bouton sur une ligne à 360 dp (${locale.languageCode})', (
      tester,
    ) async {
      stub(
        (_) async => StoreParcelPage(
          content: [_row('L1', status: 'ARRIVED', recipient: 'Moussa K.')],
          page: 0,
          last: true,
        ),
      );
      await pump(tester, locale: locale, tab: StoreParcelTab.toDeliver);
      final l = locale == AppL10n.fr ? fr : en;
      final button = find.text(l.storeParcelsScan);
      expect(button, findsOneWidget);
      expect(tester.getSize(button).height, lessThan(24));
      expect(find.text(l.storeParcelStatusArrived), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
