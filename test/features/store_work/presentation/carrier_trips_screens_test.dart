import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/external_parcels/bloc/trip_external_parcels_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_badge.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_parcel_card.dart';
import 'package:dony/features/store_work/bloc/carrier_trip_detail_cubit.dart';
import 'package:dony/features/store_work/bloc/carrier_trips_cubit.dart';
import 'package:dony/features/store_work/data/models/carrier_trip_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/store_work/presentation/screens/carrier_trip_detail_screen.dart';
import 'package:dony/features/store_work/presentation/screens/carrier_trips_screen.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/data/models/batch_result.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/scan_send_guard.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockRepository extends Mock implements StoreWorkRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockQueue extends Mock implements OfflineSyncService {}

class _MockExternal extends Mock implements ExternalParcelRepository {}

class _MockLocator extends Mock implements ScanLocator {}

/// Réponse du back, avec des champs qu'il ne doit JAMAIS envoyer : ils sont
/// injectés pour prouver que l'app ne les lit ni ne les affiche.
Map<String, dynamic> _detailJson({
  bool arrivalStore = true,
  List<String> statuses = const ['HANDED_OVER', 'IN_TRANSIT'],
  String tripStatus = 'ACTIVE',
  String departureDate = '2026-12-03',
}) => {
  'trip': {
    'announcementId': 't1',
    'companyId': 'c1',
    'companyName': 'ETS KONE',
    'departureCity': 'Paris',
    'arrivalCity': 'Abidjan',
    'departureDate': departureDate,
    'status': tripStatus,
    'companyPhone': '+33611111111',
    'price': 450,
  },
  'departureStore': {
    'id': 's1',
    'name': 'Paris 18e',
    'addressLabel': '12 rue Marcadet',
    'city': 'Paris',
    'phoneE164': '+33622222222',
  },
  'arrivalStore': arrivalStore
      ? {
          'id': 's2',
          'name': 'Abidjan, Cocody',
          'city': 'Abidjan',
          'phone': '+2250700000000',
        }
      : null,
  'parcelCount': statuses.length,
  'totalWeightKg': 18.5,
  'totalPrice': 9999,
  'parcels': [
    for (final (i, s) in statuses.indexed)
      {
        'trackingNumber': 'DON-7K2P$i',
        'content': 'Vêtements',
        'weightKg': 6,
        'deliveryArea': 'Cocody',
        'status': s,
        'senderName': 'Moussa Diallo',
        'recipientName': 'Awa Traoré',
        'recipientPhone': '+2250501020304',
        'senderPhone': '+33633333333',
        'amount': 7777,
        'price': 8888,
        'declaredValue': 6666,
      },
  ],
};

ExternalParcel _external(
  ExternalParcelStatus status, {
  String id = 'x1',
  double weightKg = 4,
}) => ExternalParcel(
  id: id,
  announcementId: 't1',
  trackingNumber: 'DON-HY$id',
  status: status,
  weightKg: weightKg,
  contentCategory: 'VETEMENTS',
  photoUrl: null,
  senderName: 'Fatou Sy',
  senderPhone: '+33600000001',
  recipientName: 'Ibrahim Kone',
  recipientPhone: '+2250712345678',
  createdAt: DateTime.utc(2026, 12),
);

const _forbidden = [
  'Moussa',
  'Diallo',
  'Awa',
  'Traoré',
  '+33',
  '+225',
  '0700000000',
  '450',
  '9999',
  '7777',
  '8888',
  '6666',
  '€',
  'XOF',
];

void main() {
  late _MockRepository repo;
  late _MockAnalytics analytics;
  late _MockQueue queue;
  late _MockExternal external;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUpAll(() async {
    registerFallbackValue(QueueEntryKind.handoverBatch);
    registerFallbackValue(ExternalParcelAction.deliver);
    // Vraies polices : la largeur des libellés est celle de l'appareil.
    await loadAppFonts();
  });

  setUp(() {
    repo = _MockRepository();
    analytics = _MockAnalytics();
    queue = _MockQueue();
    external = _MockExternal();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => queue.hasQueuedBatch(any(), any())).thenReturn(false);
    when(
      () => queue.queueBatch(
        announcementId: any(named: 'announcementId'),
        kind: any(named: 'kind'),
        notBefore: any(named: 'notBefore'),
      ),
    ).thenAnswer((_) async => 3);
    when(
      () => queue.sendScheduledBatch(
        any(),
        canShowRefusal: any(named: 'canShowRefusal'),
      ),
    ).thenAnswer((_) async => null);
    // Bandeau des gestes non envoyés de « Mon trajet » (lu par getIt).
    final changes = ValueNotifier<int>(0);
    addTearDown(changes.dispose);
    when(() => queue.queueChanges).thenReturn(changes);
    when(() => queue.blockedEntryChanges).thenReturn(changes);
    when(() => queue.blockedEntries).thenReturn(const []);
    when(() => queue.pendingCount).thenReturn(0);
    when(() => queue.awaitingDecisionCount).thenReturn(0);
    if (getIt.isRegistered<OfflineSyncService>()) {
      getIt.unregister<OfflineSyncService>();
    }
    getIt.registerSingleton<OfflineSyncService>(queue);
  });

  tearDown(() {
    if (getIt.isRegistered<OfflineSyncService>()) {
      getIt.unregister<OfflineSyncService>();
    }
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required String initial,
    Locale locale = AppL10n.fr,
    double height = 800,
    bool withExternal = false,
  }) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/list',
          builder: (_, _) => BlocProvider(
            create: (_) => CarrierTripsCubit(repo, analytics)..load(),
            child: const CarrierTripsScreen(),
          ),
        ),
        GoRoute(
          path: '/work/carrier-trips/:id',
          builder: (_, state) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => CarrierTripDetailCubit(
                  repo,
                  queue,
                  analytics,
                  state.pathParameters['id']!,
                  trip: state.extra is CarrierTripModel
                      ? state.extra! as CarrierTripModel
                      : null,
                )..load(),
              ),
              BlocProvider(
                create: (_) => SuiviValidationCubit(
                  queue,
                  _MockLocator(),
                  analytics,
                  guard: ScanSendGuard(),
                ),
              ),
              if (withExternal)
                BlocProvider(
                  create: (_) =>
                      TripExternalParcelsCubit(external, analytics)
                        ..load(state.pathParameters['id']!),
                ),
            ],
            child: const CarrierTripDetailScreen(),
          ),
        ),
        GoRoute(
          path: '/announcements/:id/external-parcels/new',
          builder: (context, state) => TextButton(
            onPressed: () => context.pop(true),
            child: Text('formulaire ${state.pathParameters['id']}'),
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

  Iterable<String> allTexts(WidgetTester tester) sync* {
    for (final w in tester.widgetList<Text>(find.byType(Text))) {
      yield w.data ?? w.textSpan?.toPlainText() ?? '';
    }
    for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
      yield w.text.toPlainText();
    }
  }

  group('liste « Mes trajets à faire »', () {
    for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
      testWidgets('trips_list_empty_state (${locale.languageCode})', (
        tester,
      ) async {
        when(() => repo.carrierTrips()).thenAnswer((_) async => []);
        await pumpApp(tester, initial: '/list', locale: locale);
        expect(find.text(l.carrierTripsEmptyTitle), findsOneWidget);
        expect(find.text(l.carrierTripsEmptyBody), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('un trajet par carte, groupé par société, ouvre le détail', (
      tester,
    ) async {
      when(() => repo.carrierTrips()).thenAnswer(
        (_) async => [
          CarrierTripModel.fromJson(
            _detailJson()['trip'] as Map<String, dynamic>,
          ),
        ],
      );
      when(
        () => repo.carrierTrip('t1'),
      ).thenAnswer((_) async => CarrierTripDetailModel.fromJson(_detailJson()));
      await pumpApp(tester, initial: '/list');
      expect(find.text(fr.carrierTripsForCompany('ETS KONE')), findsOneWidget);
      expect(
        find.text(fr.carrierTripRoute('Paris', 'Abidjan')),
        findsOneWidget,
      );
      // La liste ne sait pas si le trajet a des magasins : pas de « Vous ne
      // scannez rien » ici, seulement dans le détail.
      expect(find.text(fr.carrierTripNoScan), findsNothing);
      await tester.tap(find.text(fr.carrierTripRoute('Paris', 'Abidjan')));
      await tester.pumpAndSettle();
      expect(find.text(fr.carrierTripDetailTitle), findsOneWidget);
    });

    testWidgets('échec : message et « Réessayer »', (tester) async {
      when(() => repo.carrierTrips()).thenThrow(Exception('boom'));
      await pumpApp(tester, initial: '/list');
      expect(find.text(fr.commonRetry), findsOneWidget);
      when(() => repo.carrierTrips()).thenAnswer((_) async => []);
      await tester.tap(find.text(fr.commonRetry));
      await tester.pumpAndSettle();
      expect(find.text(fr.carrierTripsEmptyTitle), findsOneWidget);
    });
  });

  group('détail « Mon trajet »', () {
    testWidgets('detail_shows_no_names_phones_or_amounts', (tester) async {
      final json = _detailJson();
      // Le JSON de test contient bien les champs interdits…
      final raw = json.toString();
      for (final word in ['Moussa', '+2250501020304', '7777']) {
        expect(raw, contains(word));
      }
      when(
        () => repo.carrierTrip('t1'),
      ).thenAnswer((_) async => CarrierTripDetailModel.fromJson(json));
      // Haut d'écran : toute la liste est construite, rien n'échappe au
      // contrôle.
      await pumpApp(tester, initial: '/work/carrier-trips/t1', height: 3000);

      // … mais l'écran montre le trajet, les colis et les magasins…
      expect(
        find.text(fr.carrierTripRoute('Paris', 'Abidjan')),
        findsOneWidget,
      );
      expect(find.text('DON-7K2P0'), findsOneWidget);
      expect(find.text(fr.carrierTripNoScan), findsOneWidget);
      expect(
        find.text(fr.carrierTripPickUpAt('Paris 18e, 12 rue Marcadet')),
        findsOneWidget,
      );
      // … et aucun nom, téléphone ni montant.
      final texts = allTexts(tester).join('\n');
      for (final word in _forbidden) {
        expect(texts, isNot(contains(word)), reason: word);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('arrived_button_calls_arrived_batch', (tester) async {
      when(() => repo.carrierTrip('t1')).thenAnswer(
        (_) async => CarrierTripDetailModel.fromJson(
          _detailJson(statuses: const ['IN_TRANSIT']),
        ),
      );
      await pumpApp(tester, initial: '/work/carrier-trips/t1');
      expect(find.text(fr.carrierTripTookButton), findsNothing);
      await tester.tap(find.text(fr.carrierTripArrivedButton));
      await tester.pump();
      verify(
        () => queue.queueBatch(
          announcementId: 't1',
          kind: QueueEntryKind.arrivedBatch,
          notBefore: any(named: 'notBefore'),
        ),
      ).called(1);
      // Bandeau « Annuler » pendant 10 s, bouton retiré.
      expect(find.text(fr.suiviUndo), findsOneWidget);
      expect(find.text(fr.carrierTripArrivedButton), findsNothing);
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
    });

    testWidgets('sans magasin d’arrivée : jamais « Je suis arrivé »', (
      tester,
    ) async {
      when(() => repo.carrierTrip('t1')).thenAnswer(
        (_) async => CarrierTripDetailModel.fromJson(
          _detailJson(arrivalStore: false, statuses: const ['IN_TRANSIT']),
        ),
      );
      await pumpApp(tester, initial: '/work/carrier-trips/t1');
      expect(find.text(fr.carrierTripArrivedButton), findsNothing);
      expect(find.byType(DonyButton), findsNothing);
      verifyNever(
        () => queue.queueBatch(
          announcementId: any(named: 'announcementId'),
          kind: any(named: 'kind'),
          notBefore: any(named: 'notBefore'),
        ),
      );
    });

    testWidgets('« J’ai pris les colis » programme le lot de remise', (
      tester,
    ) async {
      when(() => repo.carrierTrip('t1')).thenAnswer(
        (_) async => CarrierTripDetailModel.fromJson(
          _detailJson(statuses: const ['HANDED_OVER']),
        ),
      );
      await pumpApp(tester, initial: '/work/carrier-trips/t1');
      await tester.tap(find.text(fr.carrierTripTookButton));
      await tester.pump();
      verify(
        () => queue.queueBatch(
          announcementId: 't1',
          kind: QueueEntryKind.handoverBatch,
          notBefore: any(named: 'notBefore'),
        ),
      ).called(1);
      await tester.pump(const Duration(seconds: 11));
      await tester.pump(const Duration(milliseconds: 500));
      // Sans réseau : le lot attend, le bouton ne revient pas.
      expect(find.text(fr.carrierTripTookButton), findsNothing);
      // Juste après l'issue : une seule fois, la note durable, sans message
      // passager du même texte.
      expect(find.byKey(const Key('carrier-trip-queued')), findsOneWidget);
      expect(find.text(fr.carrierTripQueuedNote), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'queued_note_visible_without_scrolling : note en attente visible sans défiler',
      (tester) async {
        when(() => repo.carrierTrip('t1')).thenAnswer(
          (_) async => CarrierTripDetailModel.fromJson(
            _detailJson(statuses: List.filled(9, 'HANDED_OVER')),
          ),
        );
        await pumpApp(tester, initial: '/work/carrier-trips/t1', height: 640);
        await tester.tap(find.text(fr.carrierTripTookButton));
        await tester.pump();
        await tester.pump(const Duration(seconds: 11));
        await tester.pump(const Duration(milliseconds: 500));
        // Neuf colis : la liste dépasse l'écran, la note reste visible.
        expect(
          find.byKey(const Key('carrier-trip-queued')).hitTestable(),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
      },
    );

    for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
      testWidgets('boutons sur une ligne à 360 dp (${locale.languageCode})', (
        tester,
      ) async {
        when(() => repo.carrierTrip('t1')).thenAnswer(
          (_) async => CarrierTripDetailModel.fromJson(_detailJson()),
        );
        await pumpApp(
          tester,
          initial: '/work/carrier-trips/t1',
          locale: locale,
        );
        final took = find.widgetWithText(DonyButton, l.carrierTripTookButton);
        final arrived = find.widgetWithText(
          DonyButton,
          l.carrierTripArrivedButton,
        );
        expect(took, findsOneWidget);
        expect(arrived, findsOneWidget);
        expect(tester.getSize(took).height, tester.getSize(arrived).height);
        for (final label in [
          l.carrierTripTookButton,
          l.carrierTripArrivedButton,
        ]) {
          final textFinder = find.descendant(
            of: find.byType(DonyButton),
            matching: find.text(label),
          );
          final para = tester.renderObject<RenderParagraph>(textFinder);
          expect(para.didExceedMaxLines, isFalse);
          // Police normale : le FittedBox du bouton ne rapetisse rien.
          final fitted = find.ancestor(
            of: textFinder,
            matching: find.byType(FittedBox),
          );
          if (fitted.evaluate().isNotEmpty) {
            expect(
              para.size.width,
              lessThanOrEqualTo(tester.getSize(fitted.first).width + 0.5),
            );
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('détails pas encore disponibles (404 avec le trajet de la '
        'liste) : en-tête et texte neutre, jamais « n’est plus à faire »', (
      tester,
    ) async {
      when(() => repo.carrierTrips()).thenAnswer(
        (_) async => [
          CarrierTripModel.fromJson(
            _detailJson()['trip'] as Map<String, dynamic>,
          ),
        ],
      );
      when(
        () => repo.carrierTrip('t1'),
      ).thenThrow(const NotFoundException(apiCode: 'announcement-not-found'));
      await pumpApp(tester, initial: '/list');
      await tester.tap(find.text(fr.carrierTripRoute('Paris', 'Abidjan')));
      await tester.pumpAndSettle();
      expect(
        find.text(fr.carrierTripRoute('Paris', 'Abidjan')),
        findsOneWidget,
      );
      expect(find.text(fr.carrierTripDetailsPending), findsOneWidget);
      expect(find.text(fr.carrierTripNotFoundTitle), findsNothing);
      expect(find.byType(DonyButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'échec de lecture : message et « Réessayer » rouvre le trajet',
      (tester) async {
        when(() => repo.carrierTrip('t1')).thenThrow(Exception('boom'));
        await pumpApp(tester, initial: '/work/carrier-trips/t1');
        expect(find.text(fr.commonLoadError), findsOneWidget);
        expect(find.text(fr.commonRetry), findsOneWidget);
        expect(find.text(fr.carrierTripTookButton), findsNothing);

        when(() => repo.carrierTrip('t1')).thenAnswer(
          (_) async => CarrierTripDetailModel.fromJson(
            _detailJson(statuses: const ['HANDED_OVER']),
          ),
        );
        await tester.tap(find.text(fr.commonRetry));
        await tester.pumpAndSettle();
        expect(find.text('DON-7K2P0'), findsOneWidget);
        expect(find.text(fr.carrierTripTookButton), findsOneWidget);
      },
    );

    testWidgets('aucun colis : texte qui le dit, sans bouton', (tester) async {
      when(() => repo.carrierTrip('t1')).thenAnswer(
        (_) async =>
            CarrierTripDetailModel.fromJson(_detailJson(statuses: const [])),
      );
      await pumpApp(tester, initial: '/work/carrier-trips/t1');
      expect(find.text(fr.carrierTripNoParcels), findsOneWidget);
      expect(find.byType(DonyButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chaque statut de colis a sa pastille, une valeur inconnue '
        'ne casse rien', (tester) async {
      when(() => repo.carrierTrip('t1')).thenAnswer(
        (_) async => CarrierTripDetailModel.fromJson(
          _detailJson(
            statuses: const [
              'ACCEPTED',
              'HANDED_OVER',
              'IN_TRANSIT',
              'ARRIVED',
              'NEW',
            ],
          ),
        ),
      );
      await pumpApp(tester, initial: '/work/carrier-trips/t1', height: 3000);
      for (final label in [
        fr.carrierTripStatusExpected,
        fr.carrierTripStatusAtStore,
        fr.carrierTripStatusWithYou,
        fr.carrierTripStatusArrived,
        fr.carrierTripStatusOther,
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    // Revue finale : un lot refusé au rejeu (retiré de la file) doit se voir
    // en tête de « Mon trajet », et mener à la file hors ligne.
    testWidgets(
      'lot refusé au rejeu : bandeau « 1 étape non envoyée · Voir »',
      (tester) async {
        when(() => queue.blockedEntries).thenReturn(const [
          BlockedQueueEntry(
            kind: QueueEntryKind.handoverBatch,
            code: 'NOT_FOUND',
            announcementId: 't1',
          ),
          // Refus d'un autre trajet : pas compté ici.
          BlockedQueueEntry(
            kind: QueueEntryKind.arrivedBatch,
            code: 'NOT_FOUND',
            announcementId: 'autre',
          ),
        ]);
        when(() => repo.carrierTrip('t1')).thenAnswer(
          (_) async => CarrierTripDetailModel.fromJson(_detailJson()),
        );
        await pumpApp(tester, initial: '/work/carrier-trips/t1');
        expect(find.text(fr.suiviBlockedScans(1)), findsOneWidget);
        expect(find.byKey(const Key('suivi-pending-scans')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('aucun refus : pas de bandeau', (tester) async {
      when(() => queue.blockedEntries).thenReturn(const [
        BlockedQueueEntry(
          kind: QueueEntryKind.handoverBatch,
          code: 'NOT_FOUND',
          announcementId: 'autre',
        ),
      ]);
      when(
        () => repo.carrierTrip('t1'),
      ).thenAnswer((_) async => CarrierTripDetailModel.fromJson(_detailJson()));
      await pumpApp(tester, initial: '/work/carrier-trips/t1');
      expect(find.byKey(const Key('suivi-pending-scans')), findsNothing);
    });

    testWidgets('trajet retiré (404) : message, pas d’erreur technique', (
      tester,
    ) async {
      when(
        () => repo.carrierTrip('t1'),
      ).thenThrow(const NotFoundException(apiCode: 'announcement-not-found'));
      await pumpApp(tester, initial: '/work/carrier-trips/t1');
      expect(find.text(fr.carrierTripNotFoundTitle), findsOneWidget);
    });
  });

  group('colis hors Yadony du trajet confié', () {
    void trip({
      List<String> statuses = const [],
      String tripStatus = 'IN_PROGRESS',
      String departureDate = '2020-01-01',
      bool arrivalStore = false,
    }) => when(() => repo.carrierTrip('t1')).thenAnswer(
      (_) async => CarrierTripDetailModel.fromJson(
        _detailJson(
          statuses: statuses,
          arrivalStore: arrivalStore,
          tripStatus: tripStatus,
          departureDate: departureDate,
        ),
      ),
    );

    void parcels(List<ExternalParcel> list) =>
        when(() => external.listForTrip('t1')).thenAnswer((_) async => list);

    Future<void> open(
      WidgetTester tester, {
      Locale locale = AppL10n.fr,
      double height = 2000,
    }) => pumpApp(
      tester,
      initial: '/work/carrier-trips/t1',
      locale: locale,
      height: height,
      withExternal: true,
    );

    testWidgets('visibles, comptés, sans texte « Aucun colis »', (
      tester,
    ) async {
      trip();
      parcels([
        _external(ExternalParcelStatus.withTraveler),
        _external(ExternalParcelStatus.cancelled, id: 'x2', weightKg: 9),
      ]);
      await open(tester);
      // L'en-tête « Hors Yadony » le dit pour toute la section : plus de
      // pastille « Hors Yadony » sur chaque carte (nouveau style, lot 2c).
      expect(find.byType(ExternalParcelCard), findsNWidgets(2));
      expect(find.byType(ExternalBadge), findsNothing);
      expect(find.text(fr.externalParcelFilterExternal), findsOneWidget);
      expect(find.text('Ibrahim Kone'), findsNWidgets(2));
      expect(find.text(fr.carrierTripNoParcels), findsNothing);
      expect(find.text(fr.carrierTripParcelsHeader), findsNothing);
      // L'annulé ne compte ni dans le nombre ni dans le poids (18,5 + 4).
      expect(find.text(fr.carrierTripParcels(1)), findsOneWidget);
      expect(find.text(fr.storeParcelWeight('22,5')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('« J’ai livré » part au serveur et la carte change', (
      tester,
    ) async {
      trip();
      parcels([_external(ExternalParcelStatus.arrived)]);
      when(
        () => external.transition('x1', ExternalParcelAction.deliver),
      ).thenAnswer((_) async => _external(ExternalParcelStatus.delivered));
      await open(tester);
      await tester.tap(find.text(fr.externalParcelDelivered));
      await tester.pumpAndSettle();
      verify(
        () => external.transition('x1', ExternalParcelAction.deliver),
      ).called(1);
      expect(find.text(fr.externalParcelStepDelivered), findsOneWidget);
      expect(find.text(fr.externalParcelDelivered), findsNothing);
    });

    testWidgets('toucher la carte ouvre le détail avec les téléphones', (
      tester,
    ) async {
      trip();
      parcels([_external(ExternalParcelStatus.withTraveler)]);
      await open(tester);
      await tester.tap(find.byKey(const Key('carrier-trip-external-x1')));
      await tester.pumpAndSettle();
      expect(find.text('+2250712345678'), findsOneWidget);
    });

    testWidgets('« Ajouter un colis » ouvre le formulaire puis relit', (
      tester,
    ) async {
      trip(tripStatus: 'ACTIVE', departureDate: '2099-01-01');
      parcels([]);
      await open(tester);
      expect(find.text(fr.carrierTripNoParcels), findsOneWidget);
      parcels([_external(ExternalParcelStatus.withTraveler)]);
      await tester.tap(find.text(fr.tripFooterAddExternalParcel));
      await tester.pumpAndSettle();
      await tester.tap(find.text('formulaire t1'));
      await tester.pumpAndSettle();
      expect(find.text('Ibrahim Kone'), findsOneWidget);
      // Trajet pas encore parti : l'arrivée n'est pas proposée.
      expect(find.text(fr.carrierTripArrivedButton), findsNothing);
    });

    testWidgets('trajet terminé : plus d’ajout', (tester) async {
      trip(tripStatus: 'COMPLETED');
      parcels([_external(ExternalParcelStatus.delivered)]);
      await open(tester);
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('fonction éteinte (404) : ni section ni bouton', (
      tester,
    ) async {
      trip();
      when(
        () => external.listForTrip('t1'),
      ).thenThrow(const NotFoundException(apiCode: 'feature-disabled'));
      await open(tester);
      expect(find.text(fr.externalParcelFilterExternal), findsNothing);
      expect(find.text(fr.carrierTripNoParcels), findsOneWidget);
      expect(find.byType(DonyButton), findsNothing);
    });

    testWidgets('à bord, sans magasin d’arrivée : « Je suis arrivé » part et '
        'les colis sont relus', (tester) async {
      when(
        () => queue.sendScheduledBatch(
          any(),
          canShowRefusal: any(named: 'canShowRefusal'),
        ),
      ).thenAnswer((_) async => const BatchResult(done: 0, alreadyDone: 0));
      trip();
      parcels([_external(ExternalParcelStatus.withTraveler)]);
      await open(tester);
      await tester.tap(find.text(fr.carrierTripArrivedButton));
      await tester.pump();
      verify(
        () => queue.queueBatch(
          announcementId: 't1',
          kind: QueueEntryKind.arrivedBatch,
          notBefore: any(named: 'notBefore'),
        ),
      ).called(1);
      // Le back fait arriver les colis hors Yadony juste après sa réponse.
      await tester.pump(const Duration(seconds: 11));
      await tester.pump(const Duration(milliseconds: 100));
      parcels([_external(ExternalParcelStatus.arrived)]);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text(fr.externalParcelDelivered), findsOneWidget);
      expect(find.text(fr.carrierTripArrivedButton), findsNothing);
    });

    testWidgets('au magasin de départ : « J’ai pris les colis »', (
      tester,
    ) async {
      trip(tripStatus: 'ACTIVE', departureDate: '2099-01-01');
      parcels([_external(ExternalParcelStatus.atDepartureStore)]);
      await open(tester);
      expect(find.text(fr.carrierTripTookButton), findsOneWidget);
      expect(find.text(fr.carrierTripArrivedButton), findsNothing);
    });

    for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
      testWidgets('trois boutons sur une ligne à 360 dp '
          '(${locale.languageCode})', (tester) async {
        trip(statuses: const ['HANDED_OVER', 'IN_TRANSIT'], arrivalStore: true);
        parcels([_external(ExternalParcelStatus.arrived)]);
        await open(tester, locale: locale, height: 800);
        final heights = {
          for (final label in [
            l.carrierTripTookButton,
            l.carrierTripArrivedButton,
            l.tripFooterAddExternalParcel,
          ])
            tester.getSize(find.widgetWithText(DonyButton, label)).height,
        };
        expect(heights, hasLength(1));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
