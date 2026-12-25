import 'dart:async';
import 'dart:math' as math;

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/assistant/presentation/assistant_bubble_blockers.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/data/models/team_member_model.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/connectivity/bloc/connectivity_cubit.dart';
import 'package:dony/features/connectivity/bloc/connectivity_state.dart';
import 'package:dony/features/external_parcels/bloc/external_parcel_claim_cubit.dart';
import 'package:dony/features/external_parcels/data/models/external_parcel.dart';
import 'package:dony/features/external_parcels/data/models/my_external_parcel.dart';
import 'package:dony/features/external_parcels/data/pending_external_claim_store.dart';
import 'package:dony/features/external_parcels/data/repositories/external_parcel_repository.dart';
import 'package:dony/features/external_parcels/presentation/widgets/external_shipment_card.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:dony/features/receptions/bloc/receptions_cubit.dart';
import 'package:dony/features/receptions/data/models/reception.dart';
import 'package:dony/features/receptions/data/repositories/reception_repository.dart';
import 'package:dony/features/recipients/bloc/incoming_invitations_cubit.dart';
import 'package:dony/features/recipients/data/models/recipient_invitation.dart';
import 'package:dony/features/recipients/data/repositories/recipient_invitation_repository.dart';
import 'package:dony/features/store_work/bloc/memberships_cubit.dart';
import 'package:dony/features/store_work/bloc/store_delivery_cubit.dart';
import 'package:dony/features/store_work/bloc/store_parcels_bloc.dart';
import 'package:dony/features/store_work/bloc/store_scan_cubit.dart';
import 'package:dony/features/store_work/data/models/store_parcel_model.dart';
import 'package:dony/features/store_work/data/repositories/store_work_repository.dart';
import 'package:dony/features/tracking/bloc/scan_hub_cubit.dart';
import 'package:dony/features/tracking/bloc/suivi_cubit.dart';
import 'package:dony/features/tracking/bloc/suivi_validation_cubit.dart';
import 'package:dony/features/tracking/bloc/tracking_bloc.dart';
import 'package:dony/features/tracking/bloc/tracking_event.dart';
import 'package:dony/features/tracking/bloc/tracking_state.dart';
import 'package:dony/features/tracking/data/models/offline_queue_entry.dart';
import 'package:dony/features/tracking/data/models/scan_method.dart';
import 'package:dony/features/tracking/data/models/tracking_event_model.dart';
import 'package:dony/features/tracking/data/models/tracking_search_model.dart';
import 'package:dony/features/tracking/data/models/trip_scan_history_entry_model.dart';
import 'package:dony/features/tracking/data/offline_sync_service.dart';
import 'package:dony/features/tracking/data/scan_locator.dart';
import 'package:dony/features/tracking/data/tracking_repository.dart';
import 'package:dony/features/tracking/presentation/screens/scan_photo_screen.dart';
import 'package:dony/features/tracking/presentation/screens/suivi_screen.dart';
import 'package:dony/features/tracking/presentation/widgets/qr_camera_view.dart';
import 'package:dony/features/tracking/presentation/widgets/route_label.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockTrackingBloc extends MockBloc<TrackingEvent, TrackingState>
    implements TrackingBloc {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockAnnouncementRepo extends Mock implements AnnouncementRepository {}

class _MockBidRepo extends Mock implements BidRepository {}

class _MockTrackingRepo extends Mock implements TrackingRepository {}

class _MockReceptionRepo extends Mock implements ReceptionRepository {}

class _MockExternalRepo extends Mock implements ExternalParcelRepository {}

class _MockInvitationRepo extends Mock
    implements RecipientInvitationRepository {}

class _MockOfflineSync extends Mock implements OfflineSyncService {}

class _MockLocator extends Mock implements ScanLocator {}

class _MockStoreWorkRepo extends Mock implements StoreWorkRepository {}

class _MockConnectivity extends MockCubit<ConnectivityState>
    implements ConnectivityCubit {}

const _here = ScanPosition(lat: 14.7, lon: -17.4, label: 'Dakar');

UserModel _user(List<String> roles) =>
    UserModel(id: 'u1', roles: roles, kycStatus: 'APPROVED', status: 'ACTIVE');

AnnouncementModel _trip(
  String id,
  String status,
  String from,
  String to, {
  DateTime? date,
}) => AnnouncementModel(
  id: id,
  travelerId: 'u1',
  status: status,
  departureDate: date ?? DateTime(2026, 9, 26),
  departureCity: from,
  arrivalCity: to,
  availableKg: 10,
  totalKg: 20,
  pricePerKg: 5,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

BidModel _bid(
  String id,
  String status, {
  String trip = 'trip-a',
  String? name,
  String? number,
  String? from,
  String? to,
  double? weight,
  String parcelKind = 'STANDARD',
  BidPaymentMethod paymentMethod = BidPaymentMethod.stripe,
  double? senderTotal,
}) => BidModel(
  id: id,
  announcementId: trip,
  senderId: 's',
  status: status,
  parcelKind: parcelKind,
  paymentMethod: paymentMethod,
  totalSenderAmountEur: senderTotal,
  recipientName: name,
  trackingNumber: number,
  weightKg: weight,
  departureCity: from,
  arrivalCity: to,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// Catalogue du Centre d'aide : un tutoriel de la remise par QR, ou rien.
String _helpConfig({required bool withQrTutorial}) =>
    '''
{
  "schemaVersion": 1,
  "socialLinks": [],
  "tutorials": [${withQrTutorial ? '''
    {
      "id": "qr_handover",
      "title": "Remettre un colis avec le QR",
      "description": "Scanner le QR du colis à chaque étape.",
      "youtubeVideoId": "dQw4w9WgXcQ",
      "order": 1,
      "active": true,
      "contexts": ["qrHandover"]
    }''' : ''}]
}
''';

class _StaticHelpSource implements HelpCenterConfigSource {
  const _StaticHelpSource(this.json);

  final String json;

  @override
  String get activatedJson => json;

  @override
  Future<String?> fetchAndActivate() async => json;
}

void main() {
  late _MockAnnouncementRepo annRepo;
  late _MockBidRepo bidRepo;
  late _MockTrackingRepo trackingRepo;
  late _MockReceptionRepo receptionRepo;
  late _MockExternalRepo externalRepo;
  late PendingExternalClaimStore claimStore;
  late EnvoisRefreshNotifier envoisRefresh;
  late _MockInvitationRepo invitationRepo;
  late _MockAnalytics analytics;
  late _MockOfflineSync offlineSync;
  late _MockLocator locator;
  late ChangeNotifier queue;
  late List<String> visited;
  late Map<String, dynamic>? lastExtra;
  late Object? lastExtraObject;
  ValueChanged<String>? scan;
  ValueListenable<bool>? cameraPaused;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    registerFallbackValue(<String>{});
    registerFallbackValue(ScanMethod.qr);
    registerFallbackValue(StoreParcelTab.toReceive);
  });

  void stubTrips(
    List<AnnouncementModel> trips,
    Map<String, List<BidModel>> bids, {
    List<TripScanHistoryEntryModel> history = const [],
  }) {
    when(
      () => annRepo.getMyAnnouncements(),
    ).thenAnswer((_) async => (announcements: trips, totalElements: 0));
    for (final entry in bids.entries) {
      when(
        () => bidRepo.getBidsForAnnouncement(entry.key),
      ).thenAnswer((_) async => entry.value);
    }
    when(
      () => trackingRepo.getTripScanHistory(any()),
    ).thenAnswer((_) async => history);
  }

  void stubDefaultTrips() => stubTrips(
    [
      _trip('trip-a', 'IN_PROGRESS', 'Bobo-Dioulasso', 'Yaoundé'),
      _trip('trip-b', 'ACTIVE', 'Paris', 'Dakar', date: DateTime(2026, 10, 3)),
    ],
    {
      'trip-a': [
        _bid('madou', 'ACCEPTED', name: 'Madou', number: 'DON-MAD001'),
        _bid('kadi', 'IN_TRANSIT', name: 'Kadi', number: 'DON-KAD002'),
      ],
      'trip-b': [_bid('fatou', 'ACCEPTED', trip: 'trip-b', name: 'Fatou')],
    },
    history: [
      TripScanHistoryEntryModel(
        donNumber: 'DON-KAD002',
        recipientName: 'Kadi',
        eventType: 'TRANSIT',
        scannedAt: DateTime(2026, 9, 26, 12, 58),
        scanMethod: ScanMethod.qr,
      ),
      TripScanHistoryEntryModel(
        donNumber: 'DON-KAD002',
        recipientName: 'Kadi',
        eventType: 'DEPART',
        scannedAt: DateTime(2026, 9, 26, 9, 40),
        scanMethod: ScanMethod.manual,
      ),
      // Colis retiré du trajet depuis : ne compte pour aucune ligne.
      TripScanHistoryEntryModel(
        donNumber: 'DON-OLD009',
        recipientName: 'Awa',
        eventType: 'DEPART',
        scannedAt: DateTime(2026, 9, 26, 8, 12),
      ),
    ],
  );

  setUp(() {
    DonySnackbar.clearDedup();
    annRepo = _MockAnnouncementRepo();
    bidRepo = _MockBidRepo();
    trackingRepo = _MockTrackingRepo();
    receptionRepo = _MockReceptionRepo();
    externalRepo = _MockExternalRepo();
    SharedPreferences.setMockInitialValues({});
    claimStore = PendingExternalClaimStore();
    envoisRefresh = EnvoisRefreshNotifier();
    // Personne ne reçoit de colis par défaut : la section reste masquée.
    when(() => receptionRepo.getReceptions()).thenAnswer((_) async => []);
    // Aucune demande d'expéditeur par défaut : le bandeau reste masqué.
    invitationRepo = _MockInvitationRepo();
    when(() => invitationRepo.getIncoming()).thenAnswer((_) async => []);
    analytics = _MockAnalytics();
    offlineSync = _MockOfflineSync();
    locator = _MockLocator();
    when(() => locator.capture()).thenAnswer((_) async => _here);
    when(
      () => offlineSync.queueScan(
        bidId: any(named: 'bidId'),
        eventType: any(named: 'eventType'),
        photoPath: any(named: 'photoPath'),
        gpsLat: any(named: 'gpsLat'),
        gpsLon: any(named: 'gpsLon'),
        gpsLabel: any(named: 'gpsLabel'),
        scanMethod: any(named: 'scanMethod'),
        trackingNumber: any(named: 'trackingNumber'),
        notBefore: any(named: 'notBefore'),
      ),
    ).thenAnswer((_) async => 1);
    when(() => offlineSync.discard(any())).thenAnswer((_) async {});
    when(
      () => offlineSync.sendScheduled(
        any(),
        position: any(named: 'position'),
        canShowRefusal: any(named: 'canShowRefusal'),
      ),
    ).thenAnswer(
      (_) async => SentScan(
        TrackingEventModel(
          id: 'e1',
          bidId: 'sali',
          eventType: 'TRANSIT',
          scannedAt: DateTime(2026, 9, 28),
          createdAt: DateTime(2026, 9, 28),
        ),
      ),
    );
    queue = ChangeNotifier();
    visited = [];
    lastExtra = null;
    lastExtraObject = null;
    scan = null;
    cameraPaused = null;

    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => bidRepo.getMyBidsFiltered(
        statuses: any(named: 'statuses'),
        announcementId: any(named: 'announcementId'),
        maxPages: any(named: 'maxPages'),
      ),
    ).thenAnswer(
      (_) async => [
        _bid(
          'ship-1',
          'IN_TRANSIT',
          from: 'Paris',
          to: 'Dakar',
          number: 'DON-SHIP01',
        ),
        _bid('ship-old', 'COMPLETED'),
      ],
    );
    when(() => offlineSync.pendingCountFor(any())).thenReturn(0);
    when(() => offlineSync.awaitingDecisionCountFor(any())).thenReturn(0);
    when(() => offlineSync.awaitingDecisionCount).thenReturn(0);
    when(() => offlineSync.queueChanges).thenReturn(queue);
    when(() => offlineSync.lostPhotoChanges).thenReturn(queue);
    when(() => offlineSync.lostPhotosFor(any())).thenReturn(const []);
    when(() => offlineSync.closedScanChanges).thenReturn(queue);
    when(() => offlineSync.closedScansFor(any())).thenReturn(const []);
    when(() => offlineSync.blockedEntryChanges).thenReturn(queue);
    when(() => offlineSync.blockedEntries).thenReturn(const []);

    _unregisterAll();
    getIt
      ..registerFactory<SuiviCubit>(
        () => SuiviCubit(bidRepo, trackingRepo, analytics),
      )
      ..registerFactory<ReceptionsCubit>(
        () => ReceptionsCubit(receptionRepo, analytics),
      )
      ..registerFactory<IncomingInvitationsCubit>(
        () => IncomingInvitationsCubit(invitationRepo, analytics),
      )
      ..registerFactory<ExternalParcelClaimCubit>(
        () => ExternalParcelClaimCubit(externalRepo, analytics, envoisRefresh),
      )
      ..registerFactory<ScanHubCubit>(
        () => ScanHubCubit(annRepo, bidRepo, analytics, trackingRepo),
      )
      ..registerFactory<SuiviValidationCubit>(
        () => SuiviValidationCubit(offlineSync, locator, analytics),
      )
      ..registerFactory<TrackingBloc>(() {
        final bloc = _MockTrackingBloc();
        when(() => bloc.state).thenReturn(TrackingEventsLoaded(const []));
        return bloc;
      })
      ..registerSingleton<OfflineSyncService>(offlineSync)
      ..registerSingleton<PendingExternalClaimStore>(claimStore);
  });

  tearDown(() {
    queue.dispose();
    envoisRefresh.dispose();
    _unregisterAll();
  });

  Widget fakeCamera(
    BuildContext context,
    ValueChanged<String> onBidId,
    ValueListenable<bool> paused,
    QrTorch torch,
  ) {
    scan = onBidId;
    cameraPaused = paused;
    return const ColoredBox(
      key: Key('fake-camera'),
      color: DonyColors.neutral900,
    );
  }

  GoRoute stub(String path, {Widget Function(GoRouterState)? page}) => GoRoute(
    path: path,
    builder: (_, state) {
      visited.add(path);
      lastExtraObject = state.extra;
      final extra = state.extra;
      lastExtra = extra is Map<String, dynamic> ? extra : null;
      return page?.call(state) ?? Scaffold(body: Text('page $path'));
    },
  );

  Future<void> pump(
    WidgetTester tester, {
    List<String> roles = const ['SENDER', 'TRAVELER'],
    String location = '/',
    List<AuthState> authLater = const [],
    bool qrTutorial = false,
    ThemeMode themeMode = ThemeMode.light,
    ConnectivityCubit? connectivity,
    Locale locale = AppL10n.fr,
  }) async {
    final auth = _MockAuthBloc();
    whenListen(
      auth,
      Stream.fromIterable(authLater),
      initialState: AuthAuthenticated(_user(roles)),
    );
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, state) => SuiviScreen(
            requestedMode: suiviModeFromQuery(
              state.uri.queryParameters['mode'],
            ),
            cameraBuilder: fakeCamera,
          ),
        ),
        GoRoute(
          path: '/tracking/store/:storeId',
          builder: (_, state) => SuiviScreen(
            requestedMode: SuiviMode.valider,
            storeId: state.pathParameters['storeId'],
            cameraBuilder: fakeCamera,
          ),
        ),
        stub(
          '/tracking/scan/photo',
          page: (state) => Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => context.pop(
                  const ScanPhotoResult(
                    photoPath: '/tmp/colis.jpg',
                    position: _here,
                  ),
                ),
                child: const Text('page /tracking/scan/photo'),
              ),
            ),
          ),
        ),
        stub('/profile/help/tutorial/:id'),
        stub('/tracking/offline-queue'),
        stub('/tracking/store/:storeId/deliver/:bidId'),
        stub('/announcements/trips'),
        stub('/bids/:id'),
        stub('/recipient-invitations'),
        stub('/envois'),
        stub('/receptions/:bidId'),
        stub(
          '/tracking/scan/qr-picker',
          page: (_) => Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => context.pop('ship-1'),
                child: const Text('lire le QR'),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    final helpJson = _helpConfig(withQrTutorial: qrTutorial);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          if (connectivity != null)
            BlocProvider<ConnectivityCubit>.value(value: connectivity),
          BlocProvider<HelpCenterBloc>(
            create: (_) => HelpCenterBloc(
              HelpCenterRepository(
                _StaticHelpSource(helpJson),
                fallbackJsonLoader: () async => helpJson,
              ),
              analytics,
            )..add(const HelpCenterLoadRequested()),
          ),
        ],
        // Le vrai thème de l'app (app.dart) : ses boutons ont une largeur
        // minimale infinie, qu'un thème par défaut masquait (recette Redmi).
        child: MaterialApp.router(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
  }

  Finder text(String s) => find.text(s, findRichText: true);

  /// Trajet affiché par un [RouteLabel] (villes reliées par l'icône).
  Finder route(String from, String to) => find.byWidgetPredicate(
    (w) => w is RouteLabel && w.from == from && w.to == to,
  );

  /// Villes du trajet en tête de la feuille « Valider une étape ».
  (String, String) selectedTrip(WidgetTester tester) {
    final label = tester.widget<RouteLabel>(
      find.byKey(const Key('suivi-selected-trip')),
    );
    return (label.from, label.to);
  }

  void verifyNeverSubmitted() => verifyNever(
    () => offlineSync.sendScheduled(
      any(),
      position: any(named: 'position'),
      canShowRefusal: any(named: 'canShowRefusal'),
    ),
  );

  /// Validation mise en file dès le « Valider », puis envoyée une fois (avec
  /// la position relevée, quand [at] est donnée).
  Future<void> verifySent({
    required String bidId,
    required String step,
    required ScanMethod method,
    String? photoPath,
    String? trackingNumber,
    ScanPosition? at,
  }) async {
    verify(
      () => offlineSync.queueScan(
        bidId: bidId,
        eventType: step,
        photoPath: photoPath,
        gpsLat: any(named: 'gpsLat'),
        gpsLon: any(named: 'gpsLon'),
        gpsLabel: any(named: 'gpsLabel'),
        scanMethod: method,
        trackingNumber: trackingNumber,
        notBefore: any(named: 'notBefore'),
      ),
    ).called(1);
    final position =
        verify(
              () => offlineSync.sendScheduled(
                1,
                position: captureAny(named: 'position'),
                canShowRefusal: any(named: 'canShowRefusal'),
              ),
            ).captured.single
            as Future<ScanPosition?>;
    if (at != null) {
      final sent = await position;
      expect((sent?.lat, sent?.lon, sent?.label), (at.lat, at.lon, at.label));
    }
  }

  /// Remise du colis (DEPART) : le numéro de suivi est demandé avant la
  /// photo (FLUTTER-BC). Le serveur le reconnaît comme celui du colis [bidId].
  Future<void> enterTrackingNumber(
    WidgetTester tester, {
    required String bidId,
    String number = 'DON-AB23CD45',
  }) async {
    when(() => trackingRepo.searchByTrackingNumber(number)).thenAnswer(
      (_) async => TrackingSearchModel(
        trackingNumber: number,
        bidId: bidId,
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        currentStep: 'ACCEPTED',
        stepLabel: 'Accepté',
        paymentStatus: 'PAID',
      ),
    );
    await tester.enterText(
      find.byKey(const Key('suivi-tracking-number-field')),
      number.toLowerCase(),
    );
    await tester.tap(find.byKey(const Key('suivi-tracking-number-continue')));
    await settle(tester);
  }

  /// Trajet avec un colis remis (étape suivante : transit) et un colis au
  /// départ, plus un colis sur un autre trajet.
  void stubTransitTrips() => stubTrips(
    [
      _trip('trip-a', 'IN_PROGRESS', 'Bobo-Dioulasso', 'Yaoundé'),
      _trip('trip-b', 'ACTIVE', 'Paris', 'Dakar', date: DateTime(2026, 10, 3)),
    ],
    {
      'trip-a': [
        _bid(
          'sali',
          'HANDED_OVER',
          name: 'Sali',
          number: 'DON-SAL003',
          weight: 4.5,
        ),
        _bid('madou', 'ACCEPTED', name: 'Madou', number: 'DON-MAD001'),
      ],
      'trip-b': [
        _bid(
          'fatou',
          'ACCEPTED',
          trip: 'trip-b',
          name: 'Fatou',
          number: 'DON-FAT004',
        ),
      ],
    },
  );

  /// Amène [key] dans la partie visible de la feuille, puis le touche.
  Future<void> tapVisible(WidgetTester tester, Key key) async {
    await tester.ensureVisible(find.byKey(key));
    await settle(tester, rounds: 1);
    await tester.tap(find.byKey(key));
    await settle(tester);
  }

  /// Déplie la feuille sur le champ numéro via « QR illisible ? ».
  Future<void> openNumberField(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('suivi-enter-number')));
    await settle(tester, rounds: 2);
    await tester.tap(find.byKey(const Key('suivi-enter-number')));
    await settle(tester);
  }

  /// « Forcer une étape » → Transit : le prochain colis valide son transit.
  Future<void> forceTransit(WidgetTester tester) async {
    await openNumberField(tester);
    await tapVisible(tester, const Key('suivi-force-step'));
    await tester.tap(find.byKey(const Key('suivi-force-TRANSIT')));
    await settle(tester);
  }

  Future<void> submitNumber(WidgetTester tester, String number) async {
    await tester.ensureVisible(
      find.byKey(const Key('suivi-validate-number-field')),
    );
    await settle(tester, rounds: 1);
    await tester.enterText(
      find.byKey(const Key('suivi-validate-number-field')),
      number,
    );
    // Validation au clavier : le focus fait défiler la feuille, un tap sur
    // le bouton tomberait pendant le défilement.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
  }

  group('bulle de l\'assistant', () {
    setUp(assistantBubbleBlockers.reset);
    tearDown(assistantBubbleBlockers.reset);

    testWidgets('caméra du mode Valider : la bulle est masquée', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      expect(find.byKey(const Key('fake-camera')), findsOneWidget);
      expect(assistantBubbleBlockers.active.value, isTrue);
    });

    testWidgets('caméra du mode Suivre : la bulle est masquée aussi', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester, location: '/?mode=suivre');
      expect(find.byKey(const Key('fake-camera')), findsOneWidget);
      expect(assistantBubbleBlockers.active.value, isTrue);
    });

    testWidgets('expéditeur, sans caméra : la bulle reste visible', (
      tester,
    ) async {
      await pump(tester, roles: ['SENDER']);
      expect(find.byKey(const Key('fake-camera')), findsNothing);
      expect(assistantBubbleBlockers.active.value, isFalse);
    });

    testWidgets('voyageur sans colis à valider, sans caméra du mode Valider '
        'chargé : état léger, la bulle reste visible', (tester) async {
      stubTrips([], {});
      await pump(tester, location: '/?mode=valider');
      expect(find.byKey(const Key('fake-camera')), findsNothing);
      expect(assistantBubbleBlockers.active.value, isFalse);
    });

    testWidgets('la bulle revient quand l\'écran est quitté', (tester) async {
      stubDefaultTrips();
      await pump(tester);
      expect(assistantBubbleBlockers.active.value, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(assistantBubbleBlockers.active.value, isFalse);
    });
  });

  group('expéditeur (non voyageur)', () {
    testWidgets('ni sélecteur ni caméra, Mes envois et bouton QR', (
      tester,
    ) async {
      await pump(tester, roles: ['SENDER']);

      expect(find.byKey(const Key('suivi-mode-valider')), findsNothing);
      expect(find.byKey(const Key('fake-camera')), findsNothing);
      expect(scan, isNull);
      expect(find.byType(DonyFeedbackButton), findsOneWidget);
      expect(text('Scanner un QR code'), findsOneWidget);
      expect(route('Paris', 'Dakar'), findsOneWidget);
      expect(text('En route'), findsOneWidget);
      // Envoi livré : hors de « Mes envois ».
      expect(find.byKey(const Key('suivi-shipment-ship-old')), findsNothing);
    });

    testWidgets('tap sur un envoi → parcours en lecture seule', (tester) async {
      await pump(tester, roles: ['SENDER']);
      await tester.tap(find.byKey(const Key('suivi-shipment-ship-1')));
      await settle(tester);
      expect(text('Suivi en lecture seule'), findsOneWidget);
      // Numéro DON de l'envoi en tête du parcours.
      expect(find.byKey(const Key('tracking-number')), findsOneWidget);
      expect(route('Paris', 'Dakar'), findsWidgets);
    });

    testWidgets('Voir le colis ferme le parcours et ouvre /bids/:id', (
      tester,
    ) async {
      await pump(tester, roles: ['SENDER']);
      await tester.tap(find.byKey(const Key('suivi-shipment-ship-1')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('tracking-open-parcel')));
      await settle(tester);
      expect(text('Suivi en lecture seule'), findsNothing);
      expect(visited, contains('/bids/:id'));
      expect(text('page /bids/:id'), findsOneWidget);
      expect(lastExtraObject, isA<BidModel>());
      expect((lastExtraObject! as BidModel).id, 'ship-1');
    });

    testWidgets('lecteur QR plein écran → parcours du colis lu', (
      tester,
    ) async {
      await pump(tester, roles: ['SENDER']);
      await tester.tap(find.byKey(const Key('suivi-scan-qr')));
      await settle(tester);
      await tester.tap(text('lire le QR'));
      await settle(tester);
      expect(text('Suivi en lecture seule'), findsOneWidget);
      // Colis lu par QR : pas de « Voir le colis ».
      expect(find.byKey(const Key('tracking-open-parcel')), findsNothing);
    });

    testWidgets('numéro trouvé → parcours ; introuvable → erreur', (
      tester,
    ) async {
      when(() => trackingRepo.searchByTrackingNumber('DON-ABC123')).thenAnswer(
        (_) async => const TrackingSearchModel(
          trackingNumber: 'DON-ABC123',
          bidId: 'bid-9',
          departureCity: 'Lyon',
          arrivalCity: 'Abidjan',
          currentStep: 'IN_TRANSIT',
          stepLabel: 'En transit',
          paymentStatus: 'ESCROWED',
        ),
      );
      when(
        () => trackingRepo.searchByTrackingNumber('DON-NOPE'),
      ).thenThrow(Exception('404'));
      await pump(tester, roles: ['SENDER']);

      await tester.enterText(
        find.byKey(const Key('suivi-number-field')),
        'don-nope',
      );
      await tester.tap(find.byKey(const Key('suivi-number-submit')));
      await settle(tester);
      expect(find.byKey(const Key('suivi-search-error')), findsOneWidget);

      // Recette Redmi : l'erreur restait affichée champ vidé puis retapé.
      await tester.enterText(find.byKey(const Key('suivi-number-field')), '');
      await settle(tester, rounds: 1);
      expect(find.byKey(const Key('suivi-search-error')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('suivi-number-field')),
        'don-abc123',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(text('Suivi en lecture seule'), findsOneWidget);
      expect(route('Lyon', 'Abidjan'), findsWidgets);
      // Colis d'un tiers retrouvé par numéro : pas de « Voir le colis ».
      expect(find.byKey(const Key('tracking-open-parcel')), findsNothing);
    });

    group('numéro DON inconnu : rattachement tenté directement', () {
      DioException notFound() => DioException(
        requestOptions: RequestOptions(path: '/tracking/search'),
        error: const NotFoundException(),
        type: DioExceptionType.badResponse,
      );

      MyExternalParcel claimedParcel() => MyExternalParcel(
        id: 'ext-1',
        trackingNumber: 'DON-77B1MN3P',
        role: ExternalParcelRole.recipient,
        status: ExternalParcelStatus.withTraveler,
        departureCity: 'Marseille',
        arrivalCity: 'Conakry',
        departureAt: DateTime.utc(2026, 12, 20),
        weightKg: 12,
        contentCategory: 'VETEMENTS',
        photoUrl: null,
        counterpartFirstName: 'Khady',
        travelerFirstName: 'Ibrahima',
        trackingUrl: 'https://yadony.com/t/abc',
        steps: const [],
      );

      Future<void> search(WidgetTester tester, String number) async {
        await tester.enterText(
          find.byKey(const Key('suivi-number-field')),
          number,
        );
        await tester.tap(find.byKey(const Key('suivi-number-submit')));
        await settle(tester);
      }

      /// Le message « introuvable » d'avant le lot (404 de la recherche sur
      /// un texte sans rattachement possible).
      String oldNotFoundMessage(WidgetTester tester) => tester
          .widget<Text>(find.byKey(const Key('suivi-search-error')))
          .data!;

      testWidgets('le rattachement part sans proposition ni bouton, puis le '
          'colis rattaché, Mes colis relu, lien vers /envois', (tester) async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        final pending = Completer<MyExternalParcel>();
        when(
          () => externalRepo.claimByNumber('DON-77B1MN3P'),
        ).thenAnswer((_) => pending.future);
        var refreshed = 0;
        envoisRefresh.addListener(() => refreshed++);
        await pump(tester, roles: ['SENDER']);

        await search(tester, 'don-77b1mn3p');

        // Pendant le rattachement : un indicateur, aucun texte ni bouton qui
        // annonce la fonction ; l'ancienne erreur n'est pas affichée non plus.
        verify(() => externalRepo.claimByNumber('DON-77B1MN3P')).called(1);
        expect(
          find.byKey(const Key('external-claim-claiming')),
          findsOneWidget,
        );
        expect(find.textContaining('Ajouter'), findsNothing);
        expect(find.byKey(const Key('suivi-search-error')), findsNothing);
        expect(find.byType(ExternalShipmentCard), findsNothing);

        pending.complete(claimedParcel());
        await settle(tester);

        expect(text('Ajouté à vos colis'), findsOneWidget);
        expect(find.byType(ExternalShipmentCard), findsOneWidget);
        expect(text('Marseille'), findsOneWidget);
        expect(text('Conakry'), findsOneWidget);
        expect(refreshed, 1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.externalParcelClaimed,
            properties: {'via': 'number'},
          ),
        ).called(1);

        final link = find.byKey(const Key('external-claim-see-parcels'));
        await tester.ensureVisible(link);
        await tester.tap(link);
        await settle(tester);
        expect(visited, contains('/envois'));
      });

      testWidgets('refus : message de la maquette, saisie modifiée → effacé', (
        tester,
      ) async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        when(() => externalRepo.claimByNumber(any())).thenThrow(
          const ForbiddenException('refus', 'external-parcel-not-yours'),
        );
        await pump(tester, roles: ['SENDER']);

        await search(tester, 'DON-77B1MN3P');

        expect(
          text(
            'Aucun colis trouvé avec ce numéro pour votre compte. Vérifiez le '
            'numéro, ou demandez au voyageur de vérifier votre téléphone.',
          ),
          findsOneWidget,
        );
        expect(find.byType(ExternalShipmentCard), findsNothing);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.externalParcelClaimFailed,
            properties: {
              'error_code': 'external-parcel-not-yours',
              'via': 'number',
            },
          ),
        ).called(1);

        await tester.enterText(
          find.byKey(const Key('suivi-number-field')),
          'DON-77B1MN3',
        );
        await settle(tester, rounds: 1);
        expect(find.byKey(const Key('external-claim-card')), findsNothing);
      });

      testWidgets('429 : message de patience', (tester) async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        when(
          () => externalRepo.claimByNumber(any()),
        ).thenThrow(const RateLimitException());
        await pump(tester, roles: ['SENDER']);
        await search(tester, 'DON-77B1MN3P');
        expect(
          text('Trop d\'essais. Réessayez dans quelques minutes.'),
          findsOneWidget,
        );
      });

      testWidgets('drapeau éteint (404 du rattachement) : rendu identique à '
          'l\'ancien « introuvable », aucun texte nouveau', (tester) async {
        // Référence : le message d'un 404 sur un texte non DON (jamais de
        // rattachement), puis le même écran pour un numéro DON.
        when(
          () => trackingRepo.searchByTrackingNumber('ABC123'),
        ).thenThrow(notFound());
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        when(
          () => externalRepo.claimByNumber(any()),
        ).thenThrow(const NotFoundException(apiCode: 'feature-disabled'));
        await pump(tester, roles: ['SENDER']);

        await search(tester, 'abc123');
        final reference = oldNotFoundMessage(tester);

        await search(tester, 'DON-77B1MN3P');
        expect(oldNotFoundMessage(tester), reference);
        expect(find.byKey(const Key('suivi-search-error')), findsOneWidget);
        // Rien d'autre que l'ancien message : ni carte, ni indicateur, ni
        // bouton, ni texte du lot.
        expect(find.byKey(const Key('external-claim-card')), findsNothing);
        expect(find.byKey(const Key('external-claim-claiming')), findsNothing);
        expect(find.textContaining('Ajout'), findsNothing);
        expect(find.textContaining('colis hors'), findsNothing);
        expect(find.byType(ExternalShipmentCard), findsNothing);
      });

      testWidgets('404 sur un texte qui n\'est pas un numéro DON : erreur '
          'habituelle, aucun rattachement', (tester) async {
        when(
          () => trackingRepo.searchByTrackingNumber('ABC123'),
        ).thenThrow(notFound());
        await pump(tester, roles: ['SENDER']);
        await search(tester, 'abc123');
        expect(find.byKey(const Key('suivi-search-error')), findsOneWidget);
        verifyNever(() => externalRepo.claimByNumber(any()));
      });

      testWidgets('nouvelle recherche : le résultat précédent disparaît', (
        tester,
      ) async {
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        when(
          () => externalRepo.claimByNumber(any()),
        ).thenAnswer((_) async => claimedParcel());
        when(
          () => trackingRepo.searchByTrackingNumber('DON-ABC123'),
        ).thenAnswer(
          (_) async => const TrackingSearchModel(
            trackingNumber: 'DON-ABC123',
            bidId: 'bid-9',
            departureCity: 'Lyon',
            arrivalCity: 'Abidjan',
            currentStep: 'IN_TRANSIT',
            stepLabel: 'En transit',
            paymentStatus: 'ESCROWED',
          ),
        );
        await pump(tester, roles: ['SENDER']);
        await search(tester, 'DON-77B1MN3P');
        expect(text('Ajouté à vos colis'), findsOneWidget);

        await search(tester, 'DON-ABC123');
        expect(text('Suivi en lecture seule'), findsOneWidget);
        expect(text('Ajouté à vos colis'), findsNothing);
      });

      testWidgets('changement de mode : le résultat périmé ne revient pas au '
          'retour', (tester) async {
        stubDefaultTrips();
        when(
          () => trackingRepo.searchByTrackingNumber('DON-77B1MN3P'),
        ).thenThrow(notFound());
        when(() => externalRepo.claimByNumber(any())).thenThrow(
          const ForbiddenException('refus', 'external-parcel-not-yours'),
        );
        await pump(tester, location: '/?mode=suivre');
        await search(tester, 'DON-77B1MN3P');
        expect(find.byKey(const Key('external-claim-card')), findsOneWidget);

        // Valider puis retour à Suivre : champ vide, aucun refus affiché.
        await tester.tap(find.byKey(const Key('suivi-mode-valider')));
        await settle(tester);
        await tester.tap(find.byKey(const Key('suivi-mode-suivre')));
        await settle(tester);
        expect(find.byKey(const Key('suivi-number-field')), findsOneWidget);
        expect(find.byKey(const Key('external-claim-card')), findsNothing);
      });
    });

    testWidgets(
      'Envois / Réceptions : Envois par défaut, puis les réceptions',
      (tester) async {
        when(() => receptionRepo.getReceptions()).thenAnswer(
          (_) async => const [
            Reception(
              bidId: 'rec-1',
              linkStatus: 'PENDING',
              bidStatus: 'ACCEPTED',
              senderFirstName: 'Awa',
              departureCity: 'Lyon',
              arrivalCity: 'Bamako',
            ),
          ],
        );
        await pump(tester, roles: ['SENDER']);

        // Des envois ET des réceptions : « Envois » par défaut (FLUTTER-GQ).
        expect(route('Paris', 'Dakar'), findsOneWidget);
        expect(route('Lyon', 'Bamako'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('suivi-segment-receptions')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('suivi-segment-receptions')));
        await settle(tester);
        // Le segment porte libellé et compteur : plus de titre de section.
        expect(
          find.textContaining('Colis à recevoir', findRichText: true),
          findsNothing,
        );
        expect(route('Lyon', 'Bamako'), findsOneWidget);
        expect(route('Paris', 'Dakar'), findsNothing);
        expect(text('À confirmer'), findsOneWidget);
        expect(text('De Awa'), findsOneWidget);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.suiviSegmentChanged,
            properties: {'segment': 'receptions'},
          ),
        ).called(1);

        await tester.tap(find.byKey(const Key('reception-row-rec-1')));
        await settle(tester);
        expect(visited, contains('/receptions/:bidId'));
      },
    );

    testWidgets('réceptions seules → segment Réceptions par défaut', (
      tester,
    ) async {
      when(
        () => bidRepo.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      ).thenAnswer((_) async => const []);
      when(() => receptionRepo.getReceptions()).thenAnswer(
        (_) async => const [
          Reception(
            bidId: 'rec-1',
            linkStatus: 'CONFIRMED',
            bidStatus: 'IN_TRANSIT',
            departureCity: 'Lyon',
            arrivalCity: 'Bamako',
          ),
        ],
      );
      await pump(tester, roles: ['SENDER']);

      expect(route('Lyon', 'Bamako'), findsOneWidget);
      expect(find.byKey(const Key('suivi-receptions-list')), findsOneWidget);
      // Compteurs tabulaires sur chaque segment, zéro compris.
      expect(
        find.descendant(
          of: find.byKey(const Key('suivi-segment-envois')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('suivi-segment-receptions')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('suivi-segment-envois')));
      await settle(tester);
      expect(text('Aucun envoi en cours.'), findsOneWidget);
    });

    testWidgets('aucune réception → Envois, segment Réceptions vide', (
      tester,
    ) async {
      await pump(tester, roles: ['SENDER']);
      expect(find.byKey(const Key('suivi-envois-list')), findsOneWidget);

      await tester.tap(find.byKey(const Key('suivi-segment-receptions')));
      await settle(tester);
      expect(find.byKey(const Key('suivi-no-receptions')), findsOneWidget);
      expect(text('Aucun colis à recevoir pour le moment.'), findsOneWidget);
    });

    testWidgets("demandes d'expéditeurs : bandeau en tête, ouvre l'écran", (
      tester,
    ) async {
      when(() => invitationRepo.getIncoming()).thenAnswer(
        (_) async => const [
          IncomingRecipientInvitation(
            id: 'inv-1',
            inviterFirstName: 'Awa',
            status: 'PENDING',
          ),
          IncomingRecipientInvitation(
            id: 'inv-2',
            inviterFirstName: 'Moussa',
            status: 'PENDING',
          ),
          IncomingRecipientInvitation(
            id: 'inv-3',
            inviterFirstName: 'Fatou',
            status: 'ACCEPTED',
          ),
        ],
      );
      await pump(tester, roles: ['SENDER']);

      final banner = find.byKey(const Key('recipient-invitations-banner'));
      expect(banner, findsOneWidget);
      expect(text("2 demandes d'expéditeurs"), findsOneWidget);
      final shipments = find.byKey(const Key('suivi-track-segments'));
      expect(
        tester.getTopLeft(banner).dy,
        lessThan(tester.getTopLeft(shipments).dy),
      );

      await tester.tap(banner);
      await settle(tester);
      expect(visited, contains('/recipient-invitations'));
    });

    testWidgets("demandes d'expéditeurs : aucune en attente → pas de bandeau", (
      tester,
    ) async {
      when(() => invitationRepo.getIncoming()).thenAnswer(
        (_) async => const [
          IncomingRecipientInvitation(
            id: 'inv-3',
            inviterFirstName: 'Fatou',
            status: 'ACCEPTED',
          ),
        ],
      );
      await pump(tester, roles: ['SENDER']);
      expect(
        find.byKey(const Key('recipient-invitations-banner')),
        findsNothing,
      );
    });

    testWidgets('demandes d\'expéditeurs : ancien back → bandeau masqué', (
      tester,
    ) async {
      when(
        () => invitationRepo.getIncoming(),
      ).thenThrow(const NotFoundException());
      await pump(tester, roles: ['SENDER']);
      expect(
        find.byKey(const Key('recipient-invitations-banner')),
        findsNothing,
      );
      expect(route('Paris', 'Dakar'), findsOneWidget);
    });

    testWidgets('colis à recevoir : ancien back → section masquée', (
      tester,
    ) async {
      when(
        () => receptionRepo.getReceptions(),
      ).thenThrow(const NotFoundException());
      await pump(tester, roles: ['SENDER']);

      expect(find.byKey(const Key('receptions-section')), findsNothing);
      expect(route('Paris', 'Dakar'), findsOneWidget);
    });

    testWidgets('échec de Mes envois → Réessayer', (tester) async {
      when(
        () => bidRepo.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      ).thenThrow(Exception('offline'));
      await pump(tester, roles: ['SENDER']);
      expect(text('Impossible de charger vos envois.'), findsOneWidget);

      when(
        () => bidRepo.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      ).thenAnswer((_) async => []);
      await tester.tap(text('Réessayer'));
      await settle(tester);
      expect(text('Aucun envoi en cours.'), findsOneWidget);
    });
  });

  group('voyageur', () {
    testWidgets('colis à valider → Valider par défaut, caméra et feuille', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);

      expect(find.byKey(const Key('fake-camera')), findsOneWidget);
      expect(
        text(
          "Scannez le QR d'un colis de votre trajet.\n"
          "L'étape suivante est validée toute seule.",
        ),
        findsOneWidget,
      );
      expect(route('Bobo-Dioulasso', 'Yaoundé'), findsOneWidget);
      expect(text('Madou'), findsWidgets);
      expect(text('Valider la récupération'), findsOneWidget);
      expect(text("Valider l'arrivée"), findsOneWidget);
      expect(text('Transit le sam. 26 sept. à 12:58'), findsOneWidget);
      expect(text('Pas encore remis'), findsOneWidget);
      expect(find.byType(DonyFeedbackButton), findsOneWidget);
      expect(cameraPaused?.value, isFalse);
    });

    testWidgets('un état d\'auth transitoire ne bascule pas l\'onglet', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester, authLater: [const AuthLoading()]);
      expect(find.byKey(const Key('suivi-mode-valider')), findsOneWidget);
      expect(find.byKey(const Key('fake-camera')), findsOneWidget);
    });

    testWidgets('rien à valider → Suivre par défaut', (tester) async {
      stubTrips(
        [_trip('trip-a', 'IN_PROGRESS', 'Paris', 'Dakar')],
        {
          'trip-a': [_bid('done', 'COMPLETED')],
        },
      );
      await pump(tester);
      expect(
        text(
          'Scannez un QR pour voir où en est le colis.\n'
          "Rien n'est validé dans ce mode.",
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('suivi-track-segments')), findsOneWidget);
    });

    testWidgets('?mode=suivre impose Suivre, puis bascule vers Valider', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester, location: '/?mode=suivre');
      expect(find.byKey(const Key('suivi-track-segments')), findsOneWidget);

      await tester.tap(find.byKey(const Key('suivi-mode-valider')));
      await settle(tester);
      expect(route('Bobo-Dioulasso', 'Yaoundé'), findsOneWidget);
      expect(find.byKey(const Key('suivi-track-segments')), findsNothing);
    });

    testWidgets('Changer de trajet : groupes En cours / À venir', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);

      await tester.tap(find.byKey(const Key('suivi-change-trip')));
      await settle(tester);
      expect(text('Choisir un trajet'), findsOneWidget);
      expect(text('En cours'), findsOneWidget);
      expect(text('À venir'), findsOneWidget);
      expect(text('sam. 26 sept. · 2 colis · 2 à valider'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trip_option_trip-b')));
      await settle(tester);
      expect(selectedTrip(tester), ('Paris', 'Dakar'));
    });

    testWidgets('défaut : le trajet qui a des colis à valider', (tester) async {
      stubTrips(
        [
          _trip('trip-a', 'IN_PROGRESS', 'Bobo-Dioulasso', 'Yaoundé'),
          _trip(
            'trip-b',
            'ACTIVE',
            'Paris',
            'Dakar',
            date: DateTime(2026, 10, 3),
          ),
        ],
        {
          'trip-a': [_bid('awa', 'COMPLETED', name: 'Awa')],
          'trip-b': [_bid('fatou', 'ACCEPTED', trip: 'trip-b', name: 'Fatou')],
        },
      );
      await pump(tester);
      expect(selectedTrip(tester), ('Paris', 'Dakar'));
    });

    testWidgets('trajet choisi gardé au retour sur l\'onglet', (tester) async {
      stubDefaultTrips();
      await pump(tester);
      await tester.tap(find.byKey(const Key('suivi-change-trip')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('trip_option_trip-b')));
      await settle(tester);

      unawaited(
        GoRouter.of(
          tester.element(find.byKey(const Key('fake-camera'))),
        ).push('/announcements/trips'),
      );
      await settle(tester);
      GoRouter.of(tester.element(find.text('page /announcements/trips'))).pop();
      await settle(tester);

      verify(() => annRepo.getMyAnnouncements()).called(2);
      expect(selectedTrip(tester), ('Paris', 'Dakar'));
    });

    testWidgets('QR d\'un colis du trajet → parcours photo de l\'étape', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);

      scan!('madou');
      await settle(tester);
      // Le QR identifie le colis : pas de numéro à saisir, direct la photo.
      expect(
        find.byKey(const Key('suivi-tracking-number-field')),
        findsNothing,
      );
      expect(visited, contains('/tracking/scan/photo'));
      expect(lastExtra, {
        'bidId': 'madou',
        'etape': 'DEPART',
        'packageLabel': 'Madou',
        'returnResult': true,
      });
      // Écran recouvert : caméra coupée.
      expect(cameraPaused?.value, isTrue);

      // Photo prise : bandeau « Annuler », envoi à la fin du délai.
      await tester.tap(text('page /tracking/scan/photo'));
      await settle(tester, rounds: 2);
      expect(cameraPaused?.value, isFalse);
      expect(text('Madou récupéré'), findsOneWidget);
      verifyNeverSubmitted();

      await tester.pump(const Duration(seconds: 5));
      await settle(tester, rounds: 2);
      await verifySent(
        bidId: 'madou',
        step: 'DEPART',
        method: ScanMethod.qr,
        photoPath: '/tmp/colis.jpg',
        at: _here,
      );
      expect(text('Madou récupéré'), findsNothing);
      // Position relevée avant la photo : pas de nouveau relevé.
      verifyNever(() => locator.capture());
    });

    testWidgets('numéro de suivi d\'un autre colis → refusé, pas de photo', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      await tapVisible(tester, const Key('suivi-validate-madou'));
      await enterTrackingNumber(tester, bidId: 'un-autre-colis');
      expect(
        text(
          'Ce numéro ne correspond pas à ce colis. Vérifiez-le avec l\'expéditeur.',
        ),
        findsOneWidget,
      );
      expect(visited, isNot(contains('/tracking/scan/photo')));
    });

    testWidgets('numéro de suivi vide → message, pas de photo', (tester) async {
      stubDefaultTrips();
      await pump(tester);
      await tapVisible(tester, const Key('suivi-validate-madou'));
      await tester.tap(find.byKey(const Key('suivi-tracking-number-continue')));
      await settle(tester);
      expect(text('Saisissez le numéro de suivi.'), findsOneWidget);
      expect(visited, isNot(contains('/tracking/scan/photo')));
    });

    testWidgets(
      'hors ligne : le numéro saisi est gardé, le serveur le vérifie',
      (tester) async {
        stubDefaultTrips();
        await pump(tester);
        await tapVisible(tester, const Key('suivi-validate-madou'));
        when(
          () => trackingRepo.searchByTrackingNumber('DON-AB23CD45'),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/tracking/search'),
            type: DioExceptionType.connectionError,
          ),
        );
        await tester.enterText(
          find.byKey(const Key('suivi-tracking-number-field')),
          'DON-AB23CD45',
        );
        await tester.tap(
          find.byKey(const Key('suivi-tracking-number-continue')),
        );
        await settle(tester);
        expect(visited, contains('/tracking/scan/photo'));
      },
    );

    testWidgets('l\'arrivée ne redemande pas le numéro de suivi', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      await tapVisible(tester, const Key('suivi-validate-kadi'));
      expect(
        find.byKey(const Key('suivi-tracking-number-field')),
        findsNothing,
      );
      expect(visited.last, '/tracking/scan/photo');
    });

    testWidgets('photo du départ abandonnée → rien n\'est programmé', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      scan!('madou');
      await settle(tester);
      GoRouter.of(tester.element(find.text('page /tracking/scan/photo'))).pop();
      await settle(tester);
      expect(find.byKey(const Key('suivi-undo-1')), findsNothing);
      expect(cameraPaused?.value, isFalse);
    });

    testWidgets('remise hors ligne refusée car colis clos → message, même '
        'si le colis n\'est plus à valider', (tester) async {
      stubTrips(
        [_trip('trip-a', 'IN_PROGRESS', 'Paris', 'Dakar')],
        {
          'trip-a': [
            _bid('gone', 'CANCELLED', name: 'Awa'),
            _bid('todo', 'ACCEPTED', name: 'Ali'),
          ],
        },
      );
      when(() => offlineSync.closedScansFor(any())).thenAnswer(
        (invocation) =>
            (invocation.positionalArguments.single as Set<String>).contains(
              'gone',
            )
            ? const ['gone']
            : const [],
      );
      await pump(tester);

      expect(find.byKey(const Key('suivi-closed-scan-gone')), findsOneWidget);
      expect(
        text(
          'Ce colis a été clos avant la synchronisation de votre scan. '
          'Si vous avez le colis, contactez le support.',
        ),
        findsOneWidget,
      );
      await settle(tester, rounds: 12);
    });

    testWidgets('QR d\'un colis livré → message, pas de parcours', (
      tester,
    ) async {
      stubTrips(
        [_trip('trip-a', 'IN_PROGRESS', 'Paris', 'Dakar')],
        {
          'trip-a': [
            _bid('done', 'COMPLETED', name: 'Awa'),
            _bid('todo', 'ACCEPTED', name: 'Ali'),
          ],
        },
      );
      await pump(tester);
      scan!('done');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        text('Toutes les étapes de Awa sont déjà validées.'),
        findsOneWidget,
      );
      expect(visited, isNot(contains('/tracking/scan/photo')));
      await settle(tester, rounds: 12);
    });

    testWidgets('achat en ligne pas encore reçu : ligne sans bouton, QR '
        'refusé sans parcours photo ; le colis ordinaire reste à valider', (
      tester,
    ) async {
      stubTrips(
        [_trip('trip-a', 'IN_PROGRESS', 'Paris', 'Dakar')],
        {
          'trip-a': [
            _bid('shop', 'ACCEPTED', name: 'Sali', parcelKind: 'SHOPPING'),
            _bid('todo', 'ACCEPTED', name: 'Ali'),
          ],
        },
      );
      await pump(tester);

      expect(find.byKey(const Key('suivi-validate-shop')), findsNothing);
      expect(text('Se valide à la réception'), findsOneWidget);
      expect(text('Achat en ligne pas encore reçu'), findsOneWidget);
      // Le colis ordinaire garde son bouton, une seule « récupération ».
      expect(find.byKey(const Key('suivi-validate-todo')), findsOneWidget);
      expect(text('Valider la récupération'), findsOneWidget);

      scan!('shop');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        text(
          'Achat en ligne : la remise de Sali se valide à sa réception, '
          'depuis la fiche du colis.',
        ),
        findsOneWidget,
      );
      expect(visited, isNot(contains('/tracking/scan/photo')));
      await settle(tester, rounds: 12);
    });

    testWidgets('seulement des achats en ligne à recevoir : « Suivre » par '
        'défaut', (tester) async {
      stubTrips(
        [_trip('trip-a', 'IN_PROGRESS', 'Paris', 'Dakar')],
        {
          'trip-a': [
            _bid('shop', 'ACCEPTED', name: 'Sali', parcelKind: 'SHOPPING'),
          ],
        },
      );
      await pump(tester);
      expect(
        text(
          'Scannez un QR pour voir où en est le colis.\n'
          "Rien n'est validé dans ce mode.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('QR d\'un autre trajet → passer sur ce trajet', (tester) async {
      stubDefaultTrips();
      await pump(tester);

      scan!('fatou');
      await settle(tester);
      expect(text("Ce colis n'est pas sur ce trajet"), findsOneWidget);
      expect(
        text('Le colis de Fatou voyage sur votre trajet du sam. 3 oct. :'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('suivi-other-trip-route')),
          matching: route('Paris', 'Dakar'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
      expect(text('Passer sur ce trajet'), findsOneWidget);
      expect(cameraPaused?.value, isTrue);

      await tester.tap(find.byKey(const Key('suivi-switch-trip')));
      await settle(tester);
      expect(selectedTrip(tester), ('Paris', 'Dakar'));
      expect(cameraPaused?.value, isFalse);
    });

    testWidgets('QR d\'un autre trajet → scanner un autre colis', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);

      scan!('fatou');
      await settle(tester);
      await tester.tap(find.byKey(const Key('suivi-scan-another')));
      await settle(tester);
      expect(selectedTrip(tester), ('Bobo-Dioulasso', 'Yaoundé'));
      expect(cameraPaused?.value, isFalse);
    });

    testWidgets('QR inconnu → suivre ce colis', (tester) async {
      stubDefaultTrips();
      await pump(tester);

      scan!('00000000-0000-0000-0000-000000000000');
      await settle(tester);
      expect(text("Ce colis n'est pas sur vos trajets"), findsOneWidget);

      await tester.tap(find.byKey(const Key('suivi-follow-parcel')));
      await settle(tester);
      expect(text('Suivi en lecture seule'), findsOneWidget);
      expect(find.byKey(const Key('suivi-track-segments')), findsOneWidget);
    });

    testWidgets('QR inconnu → scanner un autre colis', (tester) async {
      stubDefaultTrips();
      await pump(tester);

      scan!('00000000-0000-0000-0000-000000000000');
      await settle(tester);
      await tester.tap(find.byKey(const Key('suivi-scan-another')));
      await settle(tester);
      expect(text("Ce colis n'est pas sur vos trajets"), findsNothing);
      expect(cameraPaused?.value, isFalse);
    });

    testWidgets('QR en mode Suivre → parcours en lecture seule', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester, location: '/?mode=suivre');
      scan!('fatou');
      await settle(tester);
      expect(text('Suivi en lecture seule'), findsOneWidget);
    });

    // Recette Redmi : le bouton d'une ligne ouvrait l'ancien écran
    // « Identifier le colis ». Tout se passe désormais dans l'onglet.
    testWidgets(
      'bouton Valider la récupération → photo, bandeau, envoi MANUAL',
      (tester) async {
        stubDefaultTrips();
        await pump(tester);

        await tapVisible(tester, const Key('suivi-validate-madou'));
        expect(visited, isNot(contains('/tracking/scan/identify')));
        // Colis choisi dans la liste : pas de récapitulatif du numéro.
        expect(text('Valider avec le numéro'), findsNothing);
        await enterTrackingNumber(tester, bidId: 'madou');
        expect(visited.last, '/tracking/scan/photo');
        expect(lastExtra, {
          'bidId': 'madou',
          'etape': 'DEPART',
          'packageLabel': 'Madou',
          'returnResult': true,
        });

        await tester.tap(text('page /tracking/scan/photo'));
        await settle(tester, rounds: 2);
        expect(text('Madou récupéré'), findsOneWidget);
        verifyNeverSubmitted();

        await tester.pump(const Duration(seconds: 5));
        await settle(tester, rounds: 2);
        await verifySent(
          bidId: 'madou',
          step: 'DEPART',
          method: ScanMethod.manual,
          photoPath: '/tmp/colis.jpg',
          trackingNumber: 'DON-AB23CD45',
          at: _here,
        );
      },
    );

    testWidgets('the amount travels from tracking : commande en ligne en '
        'espèces à la livraison', (tester) async {
      stubTrips(
        [_trip('trip-a', 'IN_PROGRESS', 'Bobo-Dioulasso', 'Yaoundé')],
        {
          'trip-a': [
            _bid(
              'kadi',
              'IN_TRANSIT',
              name: 'Kadi',
              number: 'DON-KAD002',
              parcelKind: 'SHOPPING',
              paymentMethod: BidPaymentMethod.cash,
              senderTotal: 32.1,
            ),
          ],
        },
      );
      await pump(tester);

      await tapVisible(tester, const Key('suivi-validate-kadi'));
      expect(visited.last, '/tracking/scan/photo');
      expect(lastExtra?['cashToCollect'], formatPriceIn(32.1, 'EUR'));
    });

    testWidgets('bouton Valider l\'arrivée → parcours photo puis code', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);

      await tapVisible(tester, const Key('suivi-validate-kadi'));
      expect(visited, isNot(contains('/tracking/scan/identify')));
      expect(visited.last, '/tracking/scan/photo');
      expect(lastExtra, {
        'bidId': 'kadi',
        'etape': 'ARRIVEE',
        'packageLabel': 'Kadi',
        'scanMethod': ScanMethod.manual,
        // Bid sans date de départ : le serveur tranche (FLUTTER-CB).
        'deliveryWindow': null,
        // Lien « Appeler {expéditeur} » de la saisie du code : expéditeur
        // sans nom ni numéro communicable dans ce colis.
        'senderName': null,
        'senderPhoneAvailable': false,
        // Colis ordinaire : aucune espèce à encaisser.
        'cashToCollect': null,
      });
      GoRouter.of(tester.element(find.text('page /tracking/scan/photo'))).pop();
      await settle(tester);
      expect(cameraPaused?.value, isFalse);
    });

    testWidgets('feuille tirée en haut → caméra en pause, Scanner la replie', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);

      await tester.drag(
        find.byKey(const Key('suivi-sheet')),
        const Offset(0, -700),
      );
      await settle(tester);
      expect(cameraPaused?.value, isTrue);
      expect(text('Caméra en pause'), findsOneWidget);

      await tester.tap(find.byKey(const Key('suivi-resume-scan')));
      await settle(tester);
      expect(cameraPaused?.value, isFalse);
      expect(text('Caméra en pause'), findsNothing);
    });

    testWidgets('scans hors ligne en attente → bannière vers la file', (
      tester,
    ) async {
      when(() => offlineSync.pendingCountFor(any())).thenReturn(2);
      stubDefaultTrips();
      await pump(tester);

      expect(
        text(
          '2 scans en attente. Ils partent tout seuls dès le retour du '
          'réseau.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('suivi-pending-scans')));
      await settle(tester);
      expect(visited, contains('/tracking/offline-queue'));
    });

    // Relecture T6, round 1 : la trace d'un envoi refusé reste atteignable
    // même quand plus rien n'attend dans la file.
    testWidgets('envoi refusé au rejeu → bannière « Voir » vers la file', (
      tester,
    ) async {
      when(() => offlineSync.blockedEntries).thenReturn(const [
        BlockedQueueEntry(
          kind: QueueEntryKind.arrivedBatch,
          code: 'wrong-store',
          announcementId: 'trip-1',
        ),
      ]);
      stubDefaultTrips();
      await pump(tester);

      expect(text('1 étape non envoyée · Voir'), findsOneWidget);
      expect(find.textContaining('retour du réseau'), findsNothing);
      await tester.tap(find.byKey(const Key('suivi-pending-scans')));
      await settle(tester);
      expect(visited, contains('/tracking/offline-queue'));
    });

    testWidgets('remise en attente de la décision de l\'équipe → dit dans '
        'la bannière', (tester) async {
      when(() => offlineSync.pendingCountFor(any())).thenReturn(2);
      when(() => offlineSync.awaitingDecisionCountFor(any())).thenReturn(1);
      stubDefaultTrips();
      await pump(tester);

      expect(
        text('1 scan en attente. Il part tout seul dès le retour du réseau.'),
        findsOneWidget,
      );
      expect(
        text("1 remise attend la décision de l'équipe Yadony."),
        findsOneWidget,
      );
      await settle(tester, rounds: 12);
    });

    testWidgets('seulement des remises en attente de décision → pas de '
        'promesse de réseau', (tester) async {
      when(() => offlineSync.pendingCountFor(any())).thenReturn(2);
      when(() => offlineSync.awaitingDecisionCountFor(any())).thenReturn(2);
      stubDefaultTrips();
      await pump(tester);

      expect(find.textContaining('retour du réseau'), findsNothing);
      expect(
        text("2 remises attendent la décision de l'équipe Yadony."),
        findsOneWidget,
      );
      await settle(tester, rounds: 12);
    });

    testWidgets('aucun trajet, mode Valider demandé → état vide', (
      tester,
    ) async {
      stubTrips(const [], const {});
      await pump(tester, location: '/?mode=valider');
      expect(text("Rien à valider pour l'instant"), findsOneWidget);
      expect(find.byKey(const Key('fake-camera')), findsNothing);

      await tester.tap(text('Voir mes trajets'));
      await settle(tester);
      expect(visited, contains('/announcements/trips'));
    });

    // Recette Redmi : onglet ouvert avant la publication du trajet et
    // l'acceptation du colis, gardé vivant par le shell. Au retour, les
    // colis apparaissent sans relancer l'app, et l'onglet passe en Valider.
    testWidgets('retour sur l\'onglet → trajets rechargés, Valider', (
      tester,
    ) async {
      stubTrips(const [], const {});
      await pump(tester);
      expect(find.byKey(const Key('suivi-mode-suivre')), findsOneWidget);
      verify(() => annRepo.getMyAnnouncements()).called(1);

      stubDefaultTrips();
      // Une page poussée par-dessus coupe le TickerMode de l'onglet, comme
      // l'IndexedStack du shell quand on change d'onglet.
      unawaited(
        GoRouter.of(
          tester.element(find.byKey(const Key('fake-camera'))),
        ).push('/announcements/trips'),
      );
      await settle(tester);
      GoRouter.of(tester.element(find.text('page /announcements/trips'))).pop();
      await settle(tester);

      verify(() => annRepo.getMyAnnouncements()).called(1);
      expect(route('Bobo-Dioulasso', 'Yaoundé'), findsOneWidget);
      expect(find.byKey(const Key('suivi-sheet')), findsOneWidget);
      expect(
        text(
          "Scannez le QR d'un colis de votre trajet.\n"
          "L'étape suivante est validée toute seule.",
        ),
        findsOneWidget,
      );
    });

    // Recette Redmi : clavier refermé, la feuille dépliée redescendait et
    // laissait une bande sombre sous « Scanner ».
    testWidgets('clavier refermé → feuille dépliée recollée sous Scanner', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      await openNumberField(tester);
      final top = tester.getTopLeft(find.byKey(const Key('suivi-sheet'))).dy;
      final strip = tester
          .getBottomLeft(find.byKey(const Key('suivi-resume-scan')))
          .dy;
      expect(top, greaterThanOrEqualTo(strip));

      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      addTearDown(tester.view.resetViewInsets);
      await settle(tester, rounds: 2);
      tester.view.resetViewInsets();
      await settle(tester, rounds: 2);

      expect(
        tester.getTopLeft(find.byKey(const Key('suivi-sheet'))).dy,
        moreOrLessEquals(top, epsilon: 1),
      );
    });

    testWidgets('app revenue au premier plan → trajets rechargés', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      verify(() => annRepo.getMyAnnouncements()).called(1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      verify(() => annRepo.getMyAnnouncements()).called(1);
    });

    testWidgets('changement de compte → onglet rechargé', (tester) async {
      stubDefaultTrips();
      await pump(
        tester,
        authLater: [
          const AuthAuthenticated(
            UserModel(
              id: 'u2',
              roles: ['TRAVELER'],
              kycStatus: 'APPROVED',
              status: 'ACTIVE',
            ),
          ),
        ],
      );
      verify(() => annRepo.getMyAnnouncements()).called(2);
      expect(route('Bobo-Dioulasso', 'Yaoundé'), findsOneWidget);
    });

    testWidgets('erreur de chargement → Valider, Réessayer recharge', (
      tester,
    ) async {
      when(() => annRepo.getMyAnnouncements()).thenThrow(Exception('offline'));
      await pump(tester);
      expect(text('Impossible de charger les trajets'), findsOneWidget);

      stubDefaultTrips();
      await tester.tap(text('Réessayer'));
      await settle(tester);
      expect(route('Bobo-Dioulasso', 'Yaoundé'), findsOneWidget);
    });
  });

  group('validation rapide', () {
    // FLUTTER-20 : la lecture du QR était instantanée, sans retour visible.
    testWidgets('QR lu : coche et « QR reconnu » avant l\'étape', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('QR reconnu'), findsOneWidget);
      expect(text('Transit de Sali validé'), findsNothing);

      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester, rounds: 1);
      expect(find.textContaining('QR reconnu'), findsNothing);
      expect(text('Transit de Sali validé'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await settle(tester, rounds: 2);
    });

    testWidgets('QR d\'un transit : bandeau, envoi au bout de 5 s', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);
      clearInteractions(annRepo);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester, rounds: 1);
      expect(visited, isNot(contains('/tracking/scan/photo')));
      expect(text('Transit de Sali validé'), findsOneWidget);
      expect(text('Envoi dans 5 s'), findsOneWidget);
      // La caméra continue pendant le délai.
      expect(cameraPaused?.value, isFalse);
      verifyNeverSubmitted();

      await tester.pump(const Duration(seconds: 2));
      expect(text('Envoi dans 3 s'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await settle(tester, rounds: 2);
      await verifySent(
        bidId: 'sali',
        step: 'TRANSIT',
        method: ScanMethod.qr,
        at: _here,
      );
      expect(text('Transit de Sali validé'), findsNothing);
      // Colis et derniers scans rechargés sans démonter la caméra.
      verify(() => annRepo.getMyAnnouncements()).called(1);
      expect(find.byKey(const Key('fake-camera')), findsOneWidget);
      verify(
        () => analytics.logEvent(
          'suivi_step_validated',
          properties: {'step': 'TRANSIT', 'method': 'qr'},
        ),
      ).called(1);
    });

    testWidgets('Annuler : rien n\'est envoyé', (tester) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester, rounds: 1);
      await tester.tap(find.byKey(const Key('suivi-undo-1')));
      await tester.pump(const Duration(seconds: 6));
      await settle(tester, rounds: 2);
      expect(text('Transit de Sali validé'), findsNothing);
      verifyNeverSubmitted();
      // Retirée de la file hors ligne : rien ne partira après un redémarrage.
      verify(() => offlineSync.discard(1)).called(1);
      verify(
        () => analytics.logEvent(
          'suivi_step_undone',
          properties: {'step': 'TRANSIT'},
        ),
      ).called(1);
    });

    testWidgets('colis déjà en attente, saisi par numéro → message', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester, rounds: 1);
      await openNumberField(tester);
      await tester.enterText(
        find.byKey(const Key('suivi-validate-number-field')),
        'DON-SAL003',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        text('La validation de Sali part dans quelques secondes.'),
        findsOneWidget,
      );
      expect(text('Valider avec le numéro'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester, rounds: 12);
      await verifySent(bidId: 'sali', step: 'TRANSIT', method: ScanMethod.qr);
    });

    testWidgets('sans réseau → en attente d\'envoi', (tester) async {
      when(
        () => offlineSync.sendScheduled(
          any(),
          position: any(named: 'position'),
          canShowRefusal: any(named: 'canShowRefusal'),
        ),
      ).thenAnswer((_) async => null);
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        text(
          "Transit de Sali en attente d'envoi. Il part dès le retour du "
          'réseau.',
        ),
        findsOneWidget,
      );
      await settle(tester, rounds: 12);
    });

    testWidgets('photo refusée par le serveur → avertissement', (tester) async {
      when(
        () => offlineSync.sendScheduled(
          any(),
          position: any(named: 'position'),
          canShowRefusal: any(named: 'canShowRefusal'),
        ),
      ).thenAnswer(
        (_) async => SentScan(
          TrackingEventModel(
            id: 'e1',
            bidId: 'sali',
            eventType: 'TRANSIT',
            scannedAt: DateTime(2026, 9, 28),
            createdAt: DateTime(2026, 9, 28),
          ),
          photoDropped: true,
        ),
      );
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        text(
          'Étape enregistrée sans photo : la photo a été refusée par le '
          'serveur.',
        ),
        findsOneWidget,
      );
      await settle(tester, rounds: 12);
    });

    testWidgets('refus du back → message d\'échec', (tester) async {
      when(
        () => offlineSync.sendScheduled(
          any(),
          position: any(named: 'position'),
          canShowRefusal: any(named: 'canShowRefusal'),
        ),
      ).thenThrow(const ConflictException('déjà scanné'));
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(text('Transit de Sali non validé'), findsOneWidget);
      await settle(tester, rounds: 12);
    });

    testWidgets('onglet démonté pendant le délai → envoi immédiat', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester, rounds: 1);
      verifyNeverSubmitted();

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await verifySent(bidId: 'sali', step: 'TRANSIT', method: ScanMethod.qr);
    });

    testWidgets('app en arrière-plan pendant le délai → envoi immédiat', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);

      scan!('sali');

      // « QR reconnu » affiché avant l'étape (FLUTTER-20).

      await tester.pump(const Duration(milliseconds: 600));
      await settle(tester, rounds: 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      await verifySent(bidId: 'sali', step: 'TRANSIT', method: ScanMethod.qr);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester, rounds: 2);
    });
  });

  group('feuille dépliée : étape et numéro', () {
    testWidgets('QR illisible → feuille dépliée, étape automatique', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      expect(
        find.byKey(const Key('suivi-validate-number-field')),
        findsNothing,
      );

      await openNumberField(tester);
      expect(cameraPaused?.value, isTrue);
      expect(find.byKey(const Key('suivi-enter-number')), findsNothing);
      expect(text('Étape : automatique'), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('suivi-validate-number-field')),
      );
      expect(field.focusNode!.hasFocus, isTrue);

      // Explication repliée, dépliée au tap.
      await tapVisible(tester, const Key('suivi-step-mode'));
      expect(
        text(
          "Chaque scan valide l'étape suivante du colis. Forcez une étape "
          'seulement pour rattraper un oubli.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('départ forcé : prochain colis scanné, consigne adaptée', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await openNumberField(tester);

      await tapVisible(tester, const Key('suivi-force-step'));
      // Seul le transit est marqué facultatif.
      expect(text('Facultatif'), findsOneWidget);
      await tester.tap(find.byKey(const Key('suivi-force-DEPART')));
      await settle(tester);
      expect(visited, isEmpty);
      expect(
        text(
          'Départ forcé : scannez le colis à valider.\n'
          "L'étape repasse ensuite en automatique.",
        ),
        findsOneWidget,
      );

      // Départ déjà validé : message, l'étape reste forcée.
      scan!('sali');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(text('La récupération de Sali est déjà validée.'), findsOneWidget);
      await settle(tester, rounds: 12);

      scan!('madou');
      await settle(tester);
      expect(visited.last, '/tracking/scan/photo');
      expect(lastExtra?['etape'], 'DEPART');
    });

    testWidgets(
      'trajet marqué arrivé : transit grisé avec la raison (FLUTTER-D6)',
      (tester) async {
        stubTrips(
          [_trip('trip-a', 'IN_PROGRESS', 'Bobo-Dioulasso', 'Yaoundé')],
          {
            'trip-a': [
              _bid('sali', 'ARRIVED', name: 'Sali', number: 'DON-SAL003'),
            ],
          },
        );
        await pump(tester);
        await openNumberField(tester);

        await tapVisible(tester, const Key('suivi-force-step'));
        expect(text('Trajet déjà marqué arrivé'), findsOneWidget);
        expect(text('Facultatif'), findsNothing);
        await tester.tap(find.byKey(const Key('suivi-force-TRANSIT')));
        await settle(tester);
        // Toucher le transit grisé ne choisit rien : la feuille reste ouverte.
        expect(text('Trajet déjà marqué arrivé'), findsOneWidget);
        expect(text('Étape : automatique'), findsOneWidget);
        expect(visited, isEmpty);
      },
    );

    testWidgets('arrivée forcée : flux de remise, Automatique l\'annule', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await openNumberField(tester);
      await tapVisible(tester, const Key('suivi-force-step'));
      await tester.tap(find.byKey(const Key('suivi-force-ARRIVEE')));
      await settle(tester);
      expect(
        text(
          'Arrivée forcée : scannez le colis à remettre.\n'
          "L'étape repasse ensuite en automatique.",
        ),
        findsOneWidget,
      );

      await openNumberField(tester);
      expect(text('Étape : arrivée'), findsOneWidget);
      await tapVisible(tester, const Key('suivi-step-auto'));
      expect(text('Étape : automatique'), findsOneWidget);

      await tapVisible(tester, const Key('suivi-force-step'));
      await tester.tap(find.byKey(const Key('suivi-force-ARRIVEE')));
      await settle(tester);
      scan!('sali');
      await settle(tester);
      expect(visited.last, '/tracking/scan/photo');
      expect(lastExtra, {
        'bidId': 'sali',
        'etape': 'ARRIVEE',
        'packageLabel': 'Sali',
        'scanMethod': ScanMethod.qr,
        // Bid sans date de départ : le serveur tranche (FLUTTER-CB).
        'deliveryWindow': null,
        // Lien « Appeler {expéditeur} » de la saisie du code : expéditeur
        // sans nom ni numéro communicable dans ce colis.
        'senderName': null,
        'senderPhoneAvailable': false,
        // Colis ordinaire : aucune espèce à encaisser.
        'cashToCollect': null,
      });
    });

    testWidgets('transit forcé : consigne, puis retour en automatique', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);
      // Feuille repliée sur la caméra, consigne du transit.
      expect(cameraPaused?.value, isFalse);
      expect(
        text(
          'Transit facultatif : scannez le colis à valider.\n'
          "L'étape repasse ensuite en automatique.",
        ),
        findsOneWidget,
      );

      // Colis pas encore parti : refusé avant tout envoi.
      scan!('madou');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(text("Validez d'abord la récupération de Madou."), findsOneWidget);
      await settle(tester, rounds: 12);

      await openNumberField(tester);
      expect(text('Étape : transit, facultatif'), findsOneWidget);
      await tapVisible(tester, const Key('suivi-step-auto'));
      expect(text('Étape : automatique'), findsOneWidget);
    });

    testWidgets('numéro saisi pour la remise : il part avec le départ, sans '
        'être redemandé (FLUTTER-BC)', (tester) async {
      stubDefaultTrips();
      await pump(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'don-mad001');

      expect(text('Valider avec le numéro'), findsOneWidget);
      await tester.tap(find.byKey(const Key('suivi-number-photo')));
      await settle(tester);
      expect(
        find.byKey(const Key('suivi-tracking-number-field')),
        findsNothing,
      );
      expect(visited.last, '/tracking/scan/photo');

      await tester.tap(text('page /tracking/scan/photo'));
      await settle(tester, rounds: 2);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester, rounds: 2);
      await verifySent(
        bidId: 'madou',
        step: 'DEPART',
        method: ScanMethod.manual,
        photoPath: '/tmp/colis.jpg',
        trackingNumber: 'DON-MAD001',
        at: _here,
      );
    });

    testWidgets('numéro, transit forcé : récap, photo obligatoire, bandeau', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'don-sal003');

      expect(text('Valider avec le numéro'), findsOneWidget);
      expect(text('Colis de Sali'), findsOneWidget);
      expect(text('4,5 kg · DON-SAL003'), findsOneWidget);
      expect(text('Récupération'), findsOneWidget);
      expect(text('Transit'), findsOneWidget);
      expect(
        text(
          'Sans QR code, une photo du colis est obligatoire. Votre position '
          "est enregistrée avec l'étape.",
        ),
        findsOneWidget,
      );
      verifyNever(() => trackingRepo.searchByTrackingNumber(any()));

      await tester.tap(find.byKey(const Key('suivi-number-photo')));
      await settle(tester);
      expect(lastExtra, {
        'bidId': 'sali',
        'etape': 'TRANSIT',
        'packageLabel': 'Sali',
        'returnResult': true,
      });
      await tester.tap(text('page /tracking/scan/photo'));
      await settle(tester, rounds: 2);
      expect(text('Transit de Sali validé'), findsOneWidget);
      expect(
        find.textContaining('Photo prise · envoi dans', findRichText: true),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5));
      await settle(tester, rounds: 2);
      await verifySent(
        bidId: 'sali',
        step: 'TRANSIT',
        method: ScanMethod.manual,
        photoPath: '/tmp/colis.jpg',
        at: _here,
      );
      verify(
        () => analytics.logEvent(
          'suivi_step_validated',
          properties: {'step': 'TRANSIT', 'method': 'manual'},
        ),
      ).called(1);
    });

    testWidgets('numéro d\'une arrivée → parcours photo puis code', (
      tester,
    ) async {
      stubDefaultTrips();
      when(
        () => trackingRepo.searchByTrackingNumber(any()),
      ).thenThrow(const NotFoundException());
      await pump(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'DON-KAD002');
      await tester.tap(find.byKey(const Key('suivi-number-photo')));
      await settle(tester);
      expect(lastExtra, {
        'bidId': 'kadi',
        'etape': 'ARRIVEE',
        'packageLabel': 'Kadi',
        'scanMethod': ScanMethod.manual,
        // Bid sans date de départ : le serveur tranche (FLUTTER-CB).
        'deliveryWindow': null,
        // Lien « Appeler {expéditeur} » de la saisie du code : expéditeur
        // sans nom ni numéro communicable dans ce colis.
        'senderName': null,
        'senderPhoneAvailable': false,
        // Colis ordinaire : aucune espèce à encaisser.
        'cashToCollect': null,
      });
    });

    String typedNumber(WidgetTester tester) => tester
        .widget<TextField>(find.byKey(const Key('suivi-validate-number-field')))
        .controller!
        .text;

    // Le numéro du colis validé restait écrit, y compris sur le trajet suivant.
    testWidgets('étape validée → champ vidé', (tester) async {
      stubTransitTrips();
      await pump(tester);
      await forceTransit(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'DON-SAL003');
      expect(typedNumber(tester), 'DON-SAL003');
      await tester.tap(find.byKey(const Key('suivi-number-photo')));
      await settle(tester);
      await tester.tap(text('page /tracking/scan/photo'));
      await settle(tester);
      expect(typedNumber(tester), isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
    });

    testWidgets('parcours d’arrivée refermé → champ vidé', (tester) async {
      stubDefaultTrips();
      await pump(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'DON-KAD002');
      expect(typedNumber(tester), 'DON-KAD002');
      await tester.tap(find.byKey(const Key('suivi-number-photo')));
      await settle(tester);
      await tester.tap(text('page /tracking/scan/photo'));
      await settle(tester);
      expect(typedNumber(tester), isEmpty);
    });

    testWidgets('récap fermé → rien n\'est programmé, numéro gardé', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'DON-SAL003');
      await tester.tapAt(const Offset(20, 20));
      await settle(tester);
      expect(typedNumber(tester), 'DON-SAL003');
      expect(text('Valider avec le numéro'), findsNothing);
      expect(visited, isNot(contains('/tracking/scan/photo')));
    });

    testWidgets('numéro d\'un autre trajet → passer sur ce trajet', (
      tester,
    ) async {
      stubTransitTrips();
      await pump(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'DON-FAT004');
      expect(text("Ce colis n'est pas sur ce trajet"), findsOneWidget);
    });

    testWidgets('numéro d\'un colis inconnu → suivre seulement', (
      tester,
    ) async {
      when(() => trackingRepo.searchByTrackingNumber('DON-AUTRE1')).thenAnswer(
        (_) async => const TrackingSearchModel(
          trackingNumber: 'DON-AUTRE1',
          bidId: 'ailleurs',
          departureCity: 'Lyon',
          arrivalCity: 'Abidjan',
          currentStep: 'IN_TRANSIT',
          stepLabel: 'En transit',
          paymentStatus: 'ESCROWED',
        ),
      );
      stubTransitTrips();
      await pump(tester);
      await openNumberField(tester);
      await submitNumber(tester, 'DON-AUTRE1');
      expect(text("Ce colis n'est pas sur vos trajets"), findsOneWidget);
    });

    testWidgets('numéro introuvable ou non lié au compte', (tester) async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-NOPE01'),
      ).thenThrow(const NotFoundException());
      when(
        () => trackingRepo.searchByTrackingNumber('DON-PRIVE1'),
      ).thenThrow(const ForbiddenException());
      stubTransitTrips();
      await pump(tester);
      await openNumberField(tester);

      await submitNumber(tester, 'DON-NOPE01');
      expect(
        text('Numéro introuvable. Vérifiez-le et réessayez.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('suivi-validate-number-field')),
        'DON-NOPE0',
      );
      await settle(tester, rounds: 1);
      expect(
        text('Numéro introuvable. Vérifiez-le et réessayez.'),
        findsNothing,
      );

      await submitNumber(tester, 'DON-PRIVE1');
      expect(text("Ce colis n'est pas lié à votre compte"), findsOneWidget);
      expect(text('Réessayer'), findsNothing);
    });
  });

  group('mode Suivre : colis non lié au compte', () {
    testWidgets('numéro refusé (403) → message dédié, sans Réessayer', (
      tester,
    ) async {
      when(
        () => trackingRepo.searchByTrackingNumber('DON-PRIVE1'),
      ).thenThrow(const ForbiddenException());
      await pump(tester, roles: ['SENDER']);
      await tester.enterText(
        find.byKey(const Key('suivi-number-field')),
        'DON-PRIVE1',
      );
      await tester.tap(find.byKey(const Key('suivi-number-submit')));
      await settle(tester);
      expect(text("Ce colis n'est pas lié à votre compte"), findsOneWidget);
      expect(
        text(
          "Seuls l'expéditeur et le voyageur peuvent le suivre ici. Demandez "
          "le lien de suivi à l'expéditeur.",
        ),
        findsOneWidget,
      );
      expect(text('Réessayer'), findsNothing);
      expect(find.byKey(const Key('suivi-search-error')), findsNothing);
    });

    testWidgets('QR refusé (403) → parcours avec message dédié', (
      tester,
    ) async {
      getIt
        ..unregister<TrackingBloc>()
        ..registerFactory<TrackingBloc>(() {
          final bloc = _MockTrackingBloc();
          when(
            () => bloc.state,
          ).thenReturn(TrackingEventsError(const ForbiddenException()));
          return bloc;
        });
      stubDefaultTrips();
      await pump(tester, location: '/?mode=suivre');
      scan!('00000000-0000-0000-0000-000000000000');
      await settle(tester);
      expect(text("Ce colis n'est pas lié à votre compte"), findsOneWidget);
      expect(text('Réessayer'), findsNothing);
    });
  });

  group('lien de suivi d\'un colis hors Yadony (jeton du store)', () {
    const token = 'Zr7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';

    MyExternalParcel linkedParcel() => MyExternalParcel(
      id: 'ext-9',
      trackingNumber: 'DON-LIEN0001',
      role: ExternalParcelRole.recipient,
      status: ExternalParcelStatus.withTraveler,
      departureCity: 'Marseille',
      arrivalCity: 'Conakry',
      departureAt: DateTime.utc(2026, 12, 20),
      weightKg: 12,
      contentCategory: 'VETEMENTS',
      photoUrl: null,
      counterpartFirstName: 'Khady',
      travelerFirstName: 'Ibrahima',
      trackingUrl: 'https://yadony.com/t/abc',
      steps: const [],
    );

    testWidgets('jeton gardé avant l\'ouverture : rattaché une fois, effacé', (
      tester,
    ) async {
      await claimStore.save(token);
      when(
        () => externalRepo.claimByToken(token),
      ).thenAnswer((_) async => linkedParcel());
      await pump(tester, roles: ['SENDER']);
      await settle(tester);

      verify(() => externalRepo.claimByToken(token)).called(1);
      expect(claimStore.current, isNull);
      expect(text('Ajouté à vos colis'), findsOneWidget);
      expect(find.byType(ExternalShipmentCard), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.externalParcelClaimed,
          properties: {'via': 'link'},
        ),
      ).called(1);
    });

    testWidgets('sans jeton : aucun rattachement', (tester) async {
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      verifyNever(() => externalRepo.claimByToken(any()));
      expect(find.byKey(const Key('external-claim-card')), findsNothing);
    });

    testWidgets('lien reçu pendant que Suivi est ouvert : consommé aussitôt', (
      tester,
    ) async {
      when(
        () => externalRepo.claimByToken(token),
      ).thenAnswer((_) async => linkedParcel());
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      verifyNever(() => externalRepo.claimByToken(any()));

      await claimStore.save(token);
      await settle(tester);

      verify(() => externalRepo.claimByToken(token)).called(1);
      expect(claimStore.current, isNull);
      expect(text('Ajouté à vos colis'), findsOneWidget);
    });

    testWidgets('un second lien après le premier est rattaché à son tour', (
      tester,
    ) async {
      const second = 'Aa7yJ3kQ0aB9cD8eF7gH6iJ5kL4mN3oP2qR1sT0uV9w';
      when(
        () => externalRepo.claimByToken(any()),
      ).thenAnswer((_) async => linkedParcel());
      await claimStore.save(token);
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      await claimStore.save(second);
      await settle(tester);
      verify(() => externalRepo.claimByToken(token)).called(1);
      verify(() => externalRepo.claimByToken(second)).called(1);
      expect(claimStore.current, isNull);
    });

    testWidgets('refus du serveur : refus affiché, jeton effacé, pas de '
        'nouvel essai', (tester) async {
      await claimStore.save(token);
      when(() => externalRepo.claimByToken(token)).thenThrow(
        const ForbiddenException('refus', 'external-parcel-not-yours'),
      );
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      await settle(tester);

      verify(() => externalRepo.claimByToken(token)).called(1);
      expect(claimStore.current, isNull);
      expect(find.byKey(const Key('external-claim-card')), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.externalParcelClaimFailed,
          properties: {
            'error_code': 'external-parcel-not-yours',
            'via': 'link',
          },
        ),
      ).called(1);
    });

    testWidgets('voyageur en mode Valider : un jeton force le mode Suivre, '
        'sans suivi_mode_changed', (tester) async {
      stubDefaultTrips();
      await claimStore.save(token);
      when(
        () => externalRepo.claimByToken(token),
      ).thenAnswer((_) async => linkedParcel());
      await pump(tester, location: '/?mode=valider');
      await settle(tester);

      verify(() => externalRepo.claimByToken(token)).called(1);
      expect(claimStore.current, isNull);
      expect(text('Ajouté à vos colis'), findsOneWidget);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.suiviModeChanged,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets(
      'mode Valider choisi après l\'ouverture, puis un nouveau lien : '
      'bascule en Suivre et rattache',
      (tester) async {
        stubDefaultTrips();
        when(
          () => externalRepo.claimByToken(token),
        ).thenAnswer((_) async => linkedParcel());
        await pump(tester, location: '/?mode=suivre');
        await settle(tester);
        await tester.tap(find.byKey(const Key('suivi-mode-valider')));
        await settle(tester);
        verifyNever(() => externalRepo.claimByToken(any()));

        await claimStore.save(token);
        await settle(tester);

        verify(() => externalRepo.claimByToken(token)).called(1);
        expect(claimStore.current, isNull);
        expect(text('Ajouté à vos colis'), findsOneWidget);
        expect(find.byKey(const Key('suivi-number-field')), findsOneWidget);
      },
    );
  });

  group('provenance et aide', () {
    testWidgets('derniers scans : étape suivie de QR ou numéro', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      await tester.drag(
        find.byKey(const Key('suivi-sheet')),
        const Offset(0, -700),
      );
      await settle(tester);
      await tester.ensureVisible(text('Transit · QR'));
      await settle(tester, rounds: 1);

      expect(text('Transit · QR'), findsOneWidget);
      expect(text('Récupération · numéro'), findsOneWidget);
      // Provenance inconnue (ancien scan) : l'étape seule.
      expect(
        find.descendant(
          of: find.ancestor(of: text('Awa'), matching: find.byType(Row)),
          matching: text('Récupération'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('« ? » en mode Valider ouvre le tutoriel de la remise QR', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester, qrTutorial: true);

      final help = find.byKey(const Key('suivi-help'));
      expect(help, findsOneWidget);
      expect(find.byTooltip('Comment ça marche ?'), findsOneWidget);
      expect(tester.getSize(help).height, greaterThanOrEqualTo(44));

      await tester.tap(help);
      await settle(tester);
      expect(visited, contains('/profile/help/tutorial/:id'));
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.helpTutorialOpened,
          properties: {'tutorial_id': 'qr_handover', 'source': 'qr_handover'},
        ),
      ).called(1);
    });

    testWidgets('« ? » absent en mode Suivre', (tester) async {
      stubDefaultTrips();
      await pump(tester, qrTutorial: true, location: '/?mode=suivre');
      expect(find.byKey(const Key('suivi-help')), findsNothing);
    });

    testWidgets('« ? » absent quand le catalogue n\'a pas le tutoriel', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      expect(find.byKey(const Key('suivi-help')), findsNothing);
    });
  });

  /// Libellé présent, contraste d'au moins 4,5:1 sur le fond du bouton, et
  /// bouton aussi haut que son champ.
  void expectReadableButton(
    WidgetTester tester, {
    required Key button,
    required Key field,
    required String label,
  }) {
    final labelFinder = find.descendant(
      of: find.byKey(button),
      matching: find.text(label),
    );
    expect(labelFinder, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(labelFinder);
    final textColor = paragraph.text.style!.color!;
    final background = tester
        .widget<Material>(
          find
              .descendant(
                of: find.byKey(button),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;
    final l1 = textColor.computeLuminance();
    final l2 = background.computeLuminance();
    final ratio = (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
    expect(ratio, greaterThanOrEqualTo(4.5), reason: '$label : $ratio');
    expect(
      tester.getSize(find.byKey(button)).height,
      tester.getSize(find.byKey(field)).height,
    );
  }

  // Recette Redmi : sous le thème de l'app, les boutons « Suivre » et
  // « Valider » du champ numéro (largeur minimale infinie dans une Row)
  // cassaient la mise en page, feuille blanche ou superposée.
  group('vrai thème de l\'app, clair et sombre', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('Valider replié puis déplié sur le champ numéro ($mode)', (
        tester,
      ) async {
        stubDefaultTrips();
        await pump(tester, themeMode: mode);
        expect(tester.takeException(), isNull);
        expect(route('Bobo-Dioulasso', 'Yaoundé'), findsOneWidget);
        expect(text('QR illisible ? Saisir le numéro'), findsOneWidget);

        await openNumberField(tester);
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('suivi-validate-number-field')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('suivi-validate-number-submit')),
          findsOneWidget,
        );
        expect(text('Forcer une étape'), findsOneWidget);
      });

      testWidgets('un seul trajet : la ligne ouvre la liste, trajet coché '
          '($mode)', (tester) async {
        stubTrips(
          [_trip('trip-a', 'IN_PROGRESS', 'Bobo-Dioulasso', 'Yaoundé')],
          {
            'trip-a': [
              _bid('madou', 'ACCEPTED', name: 'Madou'),
              _bid('kadi', 'IN_TRANSIT', name: 'Kadi'),
              _bid('awa', 'COMPLETED', name: 'Awa'),
            ],
          },
        );
        await pump(tester, themeMode: mode);
        expect(tester.takeException(), isNull);

        final row = find.byKey(const Key('suivi-change-trip'));
        expect(text('Changer'), findsOneWidget);
        expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
        expect(
          find.bySemanticsLabel(RegExp('^Changer de trajet')),
          findsOneWidget,
        );

        // Tap sur la ville, pas sur « Changer » : toute la ligne est active.
        await tester.tap(find.byKey(const Key('suivi-selected-trip')));
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(text('Choisir un trajet'), findsOneWidget);
        expect(
          text("C'est votre seul trajet en cours ou à venir."),
          findsOneWidget,
        );
        expect(text('sam. 26 sept. · 3 colis · 2 à valider'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('trip_option_trip-a')),
            matching: find.byWidgetPredicate(
              (w) => w is DonyIcon && w.name == 'check',
            ),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('trip_option_trip-a')));
        await settle(tester);
        expect(text('Choisir un trajet'), findsNothing);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.suiviTripChanged,
            properties: any(named: 'properties'),
          ),
        );
      });

      testWidgets('plusieurs trajets : compteurs et trajet courant coché '
          '($mode)', (tester) async {
        stubDefaultTrips();
        await pump(tester, themeMode: mode);
        await tester.tap(find.byKey(const Key('suivi-change-trip')));
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(
          text("C'est votre seul trajet en cours ou à venir."),
          findsNothing,
        );
        expect(text('sam. 26 sept. · 2 colis · 2 à valider'), findsOneWidget);
        expect(text('sam. 3 oct. · 1 colis · 1 à valider'), findsOneWidget);
        Finder checkIn(String trip) => find.descendant(
          of: find.byKey(Key('trip_option_$trip')),
          matching: find.byWidgetPredicate(
            (w) => w is DonyIcon && w.name == 'check',
          ),
        );
        expect(checkIn('trip-a'), findsOneWidget);
        expect(checkIn('trip-b'), findsNothing);

        await tester.tap(find.byKey(const Key('trip_option_trip-b')));
        await settle(tester);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.suiviTripChanged,
            properties: {'source': 'picker'},
          ),
        ).called(1);
      });

      testWidgets('Suivre un colis ($mode)', (tester) async {
        stubDefaultTrips();
        await pump(tester, themeMode: mode, location: '/?mode=suivre');
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('suivi-number-field')), findsOneWidget);
        expect(find.byKey(const Key('suivi-number-submit')), findsOneWidget);
        expect(find.byKey(const Key('suivi-track-segments')), findsOneWidget);
      });

      testWidgets('boutons Suivre et Valider lisibles, à hauteur du champ '
          '($mode)', (tester) async {
        stubDefaultTrips();
        await pump(tester, themeMode: mode, location: '/?mode=suivre');
        expectReadableButton(
          tester,
          button: const Key('suivi-number-submit'),
          field: const Key('suivi-number-field'),
          label: 'Suivre',
        );

        await tester.tap(find.byKey(const Key('suivi-mode-valider')));
        await settle(tester);
        await openNumberField(tester);
        expectReadableButton(
          tester,
          button: const Key('suivi-validate-number-submit'),
          field: const Key('suivi-validate-number-field'),
          label: 'Valider',
        );
      });

      testWidgets('expéditeur seul ($mode)', (tester) async {
        await pump(tester, roles: ['SENDER'], themeMode: mode);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('suivi-number-field')), findsOneWidget);
        expect(find.byKey(const Key('suivi-track-segments')), findsOneWidget);
      });
    }
  });

  // T7 : onglet Suivi d'un magasinier. Review Focus 4 : sa liste vient de
  // « Colis du magasin », jamais de `getMyAnnouncements`.
  group('magasinier', () {
    late _MockStoreWorkRepo storeRepo;

    const keeper = MembershipModel(
      linkId: 'l1',
      companyId: 'c1',
      companyName: 'ETS KONE',
      role: 'STOREKEEPER',
      storeId: 's1',
      storeName: 'Cocody',
    );

    setUp(() {
      storeRepo = _MockStoreWorkRepo();
      when(
        () => storeRepo.parcelCount(any(), any()),
      ).thenAnswer((_) async => 0);
      when(
        () => storeRepo.listStoreParcels(
          any(),
          tab: any(named: 'tab'),
          query: any(named: 'query'),
          page: any(named: 'page'),
          size: any(named: 'size'),
        ),
      ).thenAnswer(
        (_) async => StoreParcelPage(
          content: [
            StoreParcelModel.fromJson({
              'bidId': 'p1',
              'trackingNumber': 'DON-STORE1',
              'content': 'Vêtements',
              'senderShortName': 'Awa S.',
              'status': 'ACCEPTED',
              'recipientPhone': '+2250701020304',
            }),
          ],
          page: 0,
          last: true,
          totalElements: 1,
        ),
      );
      getIt
        ..registerFactory<MembershipsCubit>(
          () => MembershipsCubit(storeRepo, analytics),
        )
        ..registerFactoryParam<StoreParcelsBloc, StoreParcelsArgs, void>(
          (args, _) => StoreParcelsBloc(
            storeRepo,
            analytics,
            args.storeId,
            initialTab: args.initialTab,
          ),
        )
        ..registerFactoryParam<StoreScanCubit, String, void>(
          (storeId, _) =>
              StoreScanCubit(storeRepo, trackingRepo, analytics, storeId),
        );
      // Bandeau de file du magasin (T8) : toute la file.
      when(() => offlineSync.pendingCount).thenReturn(0);
    });

    tearDown(() {
      getIt
        ..unregister<MembershipsCubit>()
        ..unregister<StoreParcelsBloc>()
        ..unregister<StoreScanCubit>();
    });

    // T8 : passages au guichet depuis l'onglet du magasin.
    group('passages (T8)', () {
      Future<void> openStore(WidgetTester tester) async {
        await pump(tester, roles: ['SENDER'], location: '/tracking/store/s1');
        await settle(tester);
      }

      testWidgets('QR d’un colis accepté : « Colis scanné », « Colis reçu » '
          'programmé (DEPART, 10 s pour annuler)', (tester) async {
        await openStore(tester);
        scan!('p1');
        await settle(tester);

        expect(find.text('Colis scanné'), findsOneWidget);
        expect(find.text('DON-STORE1'), findsWidgets);
        await tester.tap(find.byKey(const Key('store-received-confirm')));
        await settle(tester);

        verify(
          () => offlineSync.queueScan(
            bidId: 'p1',
            eventType: 'DEPART',
            scanMethod: ScanMethod.qr,
            notBefore: any(named: 'notBefore'),
          ),
        ).called(1);
        // Rien ne part avant la fin des 10 s d'annulation.
        verifyNever(
          () => offlineSync.sendScheduled(
            any(),
            position: any(named: 'position'),
            canShowRefusal: any(named: 'canShowRefusal'),
          ),
        );
        verifyNever(() => annRepo.getMyAnnouncements());
        await tester.pump(const Duration(seconds: 11));
        await settle(tester);
        expect(tester.takeException(), isNull);
      });

      // T9 (critère a) : un colis « À livrer » scanné ouvre la livraison
      // (passage 4), jamais « Colis déjà reçu », et rien n'entre en file.
      testWidgets('QR d’un colis « À livrer » : « Livrer le colis » s’ouvre', (
        tester,
      ) async {
        when(
          () => storeRepo.listStoreParcels(
            any(),
            tab: StoreParcelTab.toDeliver,
            query: any(named: 'query'),
            page: any(named: 'page'),
            size: any(named: 'size'),
          ),
        ).thenAnswer(
          (_) async => const StoreParcelPage(
            content: [
              StoreParcelModel(
                bidId: 'p9',
                trackingNumber: 'DON-DELIV9',
                recipientShortName: 'Mariam K.',
                status: 'ARRIVED',
                side: 'ARRIVAL',
                canNotifyRecipient: true,
              ),
            ],
            page: 0,
            last: true,
            totalElements: 1,
          ),
        );
        await openStore(tester);
        scan!('p9');
        await settle(tester);

        expect(visited, contains('/tracking/store/:storeId/deliver/:bidId'));
        final args = lastExtraObject! as StoreDeliveryArgs;
        expect(args.bidId, 'p9');
        expect(args.number, 'DON-DELIV9');
        expect(args.recipientShortName, 'Mariam K.');
        expect(args.canNotifyRecipient, isTrue);
        expect(find.text('Colis déjà reçu'), findsNothing);
        verifyNever(
          () => offlineSync.queueScan(
            bidId: any(named: 'bidId'),
            eventType: any(named: 'eventType'),
            scanMethod: any(named: 'scanMethod'),
            notBefore: any(named: 'notBefore'),
          ),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('numéro saisi sous la caméra : le colis est trouvé', (
        tester,
      ) async {
        await openStore(tester);
        await tester.enterText(
          find.byKey(const Key('store-number-field')),
          'don-store1',
        );
        await tester.tap(find.byKey(const Key('store-number-search')));
        await settle(tester);

        expect(find.text('Colis scanné'), findsOneWidget);
        expect(find.byKey(const Key('store-received-confirm')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('envoi refusé 403 wrong-store : « Mauvais magasin », sans '
          'message d’erreur en double', (tester) async {
        when(
          () => offlineSync.sendScheduled(
            any(),
            position: any(named: 'position'),
            canShowRefusal: any(named: 'canShowRefusal'),
          ),
        ).thenThrow(
          const ForbiddenException('refus', 'wrong-store', {
            'expectedStoreName': 'Paris 18e',
          }),
        );
        when(() => storeRepo.myMemberships()).thenAnswer((_) async => [keeper]);
        await openStore(tester);
        scan!('p1');
        await settle(tester);
        await tester.tap(find.byKey(const Key('store-received-confirm')));
        await settle(tester);
        await tester.pump(const Duration(seconds: 11));
        await settle(tester);

        expect(find.text('Mauvais magasin'), findsOneWidget);
        expect(find.text('Paris 18e'), findsOneWidget);
        expect(find.text('Cocody'), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('hors ligne, petit écran 360x640 : « Pas de réseau » '
          'au-dessus de la caméra, pas dans la feuille, rien ne déborde', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 3.0;
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final connectivity = _MockConnectivity();
        whenListen(
          connectivity,
          const Stream<ConnectivityState>.empty(),
          initialState: const ConnectivityState(
            status: ConnectivityStatus.offline,
          ),
        );
        await pump(
          tester,
          roles: ['SENDER'],
          location: '/tracking/store/s1',
          connectivity: connectivity,
        );
        await settle(tester);

        final banner = find.byKey(const Key('store-offline-banner'));
        expect(banner, findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('store-receive-panel')),
            matching: banner,
          ),
          findsNothing,
        );
        // Le bandeau est au-dessus de la feuille repliée, le cadre aussi.
        final sheetTop = tester
            .getTopLeft(find.byKey(const Key('suivi-sheet')))
            .dy;
        expect(tester.getBottomLeft(banner).dy, lessThanOrEqualTo(sheetTop));
        expect(
          tester.getBottomLeft(find.byType(QrScanFrame)).dy,
          lessThanOrEqualTo(sheetTop),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('bandeau des étapes en attente aussi en mode magasin', (
        tester,
      ) async {
        when(() => offlineSync.pendingCount).thenReturn(2);
        await openStore(tester);
        expect(find.byKey(const Key('suivi-pending-scans')), findsOneWidget);
      });
    });

    testWidgets(
      'scan_hub_for_storekeeper_does_not_call_getMyAnnouncements : magasinier '
      'non voyageur, Valider sur ses colis « À recevoir »',
      (tester) async {
        when(() => storeRepo.myMemberships()).thenAnswer((_) async => [keeper]);
        await pump(tester, roles: ['SENDER']);
        await settle(tester);

        expect(find.byKey(const Key('fake-camera')), findsOneWidget);
        expect(find.byKey(const Key('store-receive-panel')), findsOneWidget);
        expect(find.text('DON-STORE1'), findsOneWidget);
        expect(find.textContaining('+225'), findsNothing);
        verifyNever(() => annRepo.getMyAnnouncements());
        // Lecture légère : ni mesure du bloc d'Activités, ni comptages.
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.storeWorkBlockShown,
            properties: any(named: 'properties'),
          ),
        );
        // Seul le compteur de l'autre onglet de la liste est lu (une fois) : la
        // lecture des appartenances n'en ajoute aucun.
        verify(() => storeRepo.parcelCount(any(), any())).called(1);
        expect(tester.takeException(), isNull);
      },
    );

    // Revue finale : hors ligne au démarrage, la lecture des appartenances
    // échoue ; au retour au premier plan, elle est relue et l'onglet du
    // magasin apparaît.
    testWidgets('magasinier hors ligne au démarrage : relu au premier plan', (
      tester,
    ) async {
      when(() => storeRepo.myMemberships()).thenThrow(Exception('offline'));
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      expect(find.byKey(const Key('store-receive-panel')), findsNothing);

      when(() => storeRepo.myMemberships()).thenAnswer((_) async => [keeper]);
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(tester);
      expect(find.byKey(const Key('store-receive-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'voyageur et magasinier : « Scanner un colis » puis retour, l’onglet '
      'Suivi montre ses trajets',
      (tester) async {
        stubDefaultTrips();
        when(() => storeRepo.myMemberships()).thenAnswer((_) async => [keeper]);
        await pump(tester);
        await settle(tester);
        expect(find.byKey(const Key('suivi-selected-trip')), findsOneWidget);

        final router = GoRouter.of(tester.element(find.byType(SuiviScreen)));
        unawaited(router.push('/tracking/store/s1'));
        await settle(tester);
        expect(find.byKey(const Key('store-receive-panel')), findsOneWidget);

        router.pop();
        await settle(tester);
        expect(find.byKey(const Key('store-receive-panel')), findsNothing);
        expect(find.byKey(const Key('suivi-selected-trip')), findsOneWidget);
        expect(selectedTrip(tester), ('Bobo-Dioulasso', 'Yaoundé'));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('magasin imposé par la route poussée (« Scanner un colis »)', (
      tester,
    ) async {
      await pump(
        tester,
        roles: ['SENDER', 'TRAVELER'],
        location: '/tracking/store/s1',
      );
      await settle(tester);
      expect(find.byKey(const Key('store-receive-panel')), findsOneWidget);
      verifyNever(() => annRepo.getMyAnnouncements());
      verifyNever(() => storeRepo.myMemberships());
    });

    testWidgets('sans équipe : onglet identique (Suivre seul, pas de caméra)', (
      tester,
    ) async {
      when(() => storeRepo.myMemberships()).thenAnswer((_) async => []);
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      expect(find.byKey(const Key('fake-camera')), findsNothing);
      expect(find.byKey(const Key('suivi-number-field')), findsOneWidget);
      expect(find.byKey(const Key('store-receive-panel')), findsNothing);
    });

    testWidgets('unavailable_404_hides_everything : back ancien, identique', (
      tester,
    ) async {
      when(
        () => storeRepo.myMemberships(),
      ).thenThrow(const StoresUnavailableException(status: 404));
      await pump(tester, roles: ['SENDER']);
      await settle(tester);
      expect(find.byKey(const Key('fake-camera')), findsNothing);
      expect(find.byKey(const Key('suivi-number-field')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('voyageur ordinaire : aucune appartenance lue, ses trajets', (
      tester,
    ) async {
      stubDefaultTrips();
      await pump(tester);
      await settle(tester);
      verifyNever(() => storeRepo.myMemberships());
      verify(() => annRepo.getMyAnnouncements()).called(greaterThan(0));
      expect(find.byKey(const Key('store-receive-panel')), findsNothing);
    });
  });

  // Recette Redmi (360 dp) : « Valider la récupération » passait sur deux
  // lignes à côté du nom, et la fin du mot était coupée. En dernier dans le
  // fichier : les vraies polices, nécessaires pour mesurer, restent chargées.
  group('bouton de validation d\'un colis à 360 dp', () {
    setUpAll(loadAppFonts);

    for (final (locale, label) in [
      (AppL10n.fr, 'Valider la récupération'),
      (AppL10n.en, 'Validate collection'),
    ]) {
      testWidgets('« $label » tient en entier sur une ligne', (tester) async {
        tester.view
          ..physicalSize = const Size(360, 2000)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        stubDefaultTrips();
        await pump(tester, locale: locale);

        final text = find.descendant(
          of: find.byKey(const Key('suivi-validate-madou')),
          matching: find.text(label),
        );
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

Future<void> settle(WidgetTester tester, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void _unregisterAll() {
  if (getIt.isRegistered<SuiviCubit>()) getIt.unregister<SuiviCubit>();
  if (getIt.isRegistered<ReceptionsCubit>()) {
    getIt.unregister<ReceptionsCubit>();
  }
  if (getIt.isRegistered<IncomingInvitationsCubit>()) {
    getIt.unregister<IncomingInvitationsCubit>();
  }
  if (getIt.isRegistered<ExternalParcelClaimCubit>()) {
    getIt.unregister<ExternalParcelClaimCubit>();
  }
  if (getIt.isRegistered<PendingExternalClaimStore>()) {
    getIt.unregister<PendingExternalClaimStore>();
  }
  if (getIt.isRegistered<ScanHubCubit>()) getIt.unregister<ScanHubCubit>();
  if (getIt.isRegistered<SuiviValidationCubit>()) {
    getIt.unregister<SuiviValidationCubit>();
  }
  if (getIt.isRegistered<TrackingBloc>()) getIt.unregister<TrackingBloc>();
  if (getIt.isRegistered<OfflineSyncService>()) {
    getIt.unregister<OfflineSyncService>();
  }
}
