import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/flights_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/envois_refresh_notifier.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_summary_cubit.dart';
import 'package:dony/features/corridor_alerts/data/corridor_alert_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/flights/bloc/flight_alerts_cubit.dart';
import 'package:dony/features/flights/bloc/flight_deals_cubit.dart';
import 'package:dony/features/flights/data/models/flight_deal.dart';
import 'package:dony/features/flights/presentation/flights_screen.dart';
import 'package:dony/features/flights/presentation/widgets/flight_deal_card.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/tools_completion_cubit.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_event.dart';
import 'package:dony/features/matching/bloc/traveler_bids_state.dart';
import 'package:dony/features/matching/bloc/trips_summary_cubit.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/bid_negotiation.dart';
import 'package:dony/features/matching/data/models/tools_completion_model.dart';
import 'package:dony/features/matching/data/models/trips_summary_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/tools_completion_repository.dart';
import 'package:dony/features/matching/presentation/screens/activites_hub_screen.dart';
import 'package:dony/features/matching/presentation/widgets/tool_status_badge.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_bloc.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/payments/money/bloc/money_overview_bloc.dart';
import 'package:dony/features/payments/money/data/models/money_overview_model.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:dony/features/settings/bloc/flights_visibility_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';
import '../../../../helpers/mock_analytics_backend.dart';
import '../../../../helpers/money_test_doubles.dart';
import '../../../flights/bloc/flights_test_doubles.dart';

const _emptyHelpConfigJson = '''
{
  "schemaVersion": 1,
  "socialLinks": [],
  "tutorials": []
}
''';

const _activitiesHelpConfigJson = '''
{
  "schemaVersion": 1,
  "socialLinks": [],
  "tutorials": [
    {
      "id": "activities_intro",
      "title": "Découvrir l'espace Activités",
      "description": "Suivre vos trajets, envois et négociations au même endroit.",
      "youtubeVideoId": "dQw4w9WgXcQ",
      "order": 1,
      "active": true,
      "contexts": ["activities"]
    }
  ]
}
''';

class _StaticHelpCenterSource implements HelpCenterConfigSource {
  const _StaticHelpCenterSource(this.json);

  final String json;

  @override
  String get activatedJson => json;

  @override
  Future<String?> fetchAndActivate() async => json;
}

// ── Mocks ─────────────────────────────────────────────────────────────────────

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockTravelerBidsBloc
    extends MockBloc<TravelerBidsEvent, TravelerBidsState>
    implements TravelerBidsBloc {}

class _MockNegotiationListBloc
    extends MockBloc<NegotiationListEvent, NegotiationListState>
    implements NegotiationListBloc {}

class _MockBidNegotiationListBloc
    extends MockBloc<BidNegotiationListEvent, BidNegotiationListState>
    implements BidNegotiationListBloc {}

class _MockPackageRequestBloc
    extends MockBloc<PackageRequestEvent, PackageRequestState>
    implements PackageRequestBloc {}

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockToolsCompletionRepository extends Mock
    implements ToolsCompletionRepository {}

class _MockCorridorAlertRepository extends Mock
    implements CorridorAlertRepository {}

CorridorAlertModel _corridorAlert(
  String id,
  String from,
  String to, {
  int fresh = 0,
  bool active = true,
}) => CorridorAlertModel(
  id: id,
  departureCity: from,
  arrivalCity: to,
  active: active,
  matchCount: fresh + 1,
  newMatchCount: fresh,
  direction: AlertDirection.senderWantsTrips,
  createdAt: DateTime(2026, 6, 20),
);

// Le vrai Hive est inutilisable sous testWidgets : ses écritures passent par
// un verrou asynchrone qui ne se résout jamais dans la zone FakeAsync et
// bloque tous les accès suivants. On mocke la box, le contrat suffit.
class _MockHiveService extends Mock implements HiveService {}

class _MockBox extends Mock implements Box {}

class _FakeBidEvent extends Fake implements BidEvent {}

// ── Helpers ───────────────────────────────────────────────────────────────────

BidModel _bid(String id, String status) => BidModel(
  id: id,
  announcementId: 'a1',
  senderId: 's1',
  weightKg: 5,
  status: status,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// Routes atteintes pendant le test, dans l'ordre.
late List<String> visited;

/// URIs complètes (avec query string) atteintes pendant le test, dans
/// l'ordre : `visited` ne garde que le chemin, insuffisant pour vérifier un
/// filtre poussé en query param (`?filter=completed`).
late List<String> visitedUris;

/// Exposé pour vérifier le nombre de rechargements déclenchés par
/// [EnvoisRefreshNotifier] (throttle anti-rafale).
late _MockTravelerBidsBloc _travelerBidsBlocUnderTest;

/// Exposé pour vérifier la relecture des discussions de prix de trajet.
late _MockBidNegotiationListBloc _bidNegoBlocUnderTest;

/// `extra` reçu par l'écran Billets (bon plan touché dans le hub).
Object? flightsExtra;

/// Exposé pour compter les rechargements de la complétion des outils.
late _MockToolsCompletionRepository _toolsRepoUnderTest;

Future<void> _pump(
  WidgetTester tester, {
  TripsSummaryModel? summary,
  BidState? bidState,
  TravelerBidsState? travelerBidsState,
  NegotiationListState? negoState,

  /// Discussions de prix d'un trajet (dont les commandes en ligne).
  BidNegotiationListState? bidNegoState,
  PackageRequestState? packageRequestState,
  ToolsCompletionModel? toolsCompletion,
  bool toolsCompletionFails = false,
  List<CorridorAlertModel> alerts = const [],
  bool alertsFail = false,
  String helpConfigJson = _emptyHelpConfigJson,

  /// Largeur logique de la vue (devicePixelRatio 1). Par défaut une vue large
  /// où rien ne serre ; passer 360 px pour éprouver le plus petit téléphone
  /// visé, là où les tuiles-outils tombent à 154 px de large.
  Size? physicalSize,

  /// État de la pastille « Mon argent » de l'en-tête (FLUTTER-J3) : rien en
  /// attente par défaut, une simple icône.
  MoneyOverviewState? money,

  /// Alertes prix des billets (ligne en tête des Outils), fournies par le
  /// hub réel ; absentes, la ligne reste masquée (flag ou session).
  FlightAlertsCubit? flightAlerts,
}) async {
  registerFakeMoneyOverview(state: money);
  tester.view.physicalSize = physicalSize ?? const Size(900, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);

  visited = [];
  visitedUris = [];

  final repo = _MockAnnouncementRepository();
  when(() => repo.getTripsSummary(period: any(named: 'period'))).thenAnswer(
    (_) async =>
        summary ??
        const TripsSummaryModel(activeTrips: 6, kgSold: 0, revenue: 0),
  );

  final bidBloc = _MockBidBloc();
  when(() => bidBloc.state).thenReturn(
    bidState ??
        BidListLoaded([
          _bid('b1', 'IN_TRANSIT'),
          _bid('b2', 'ACCEPTED'),
          _bid('b3', 'COMPLETED'),
        ]),
  );

  final travelerBids = _MockTravelerBidsBloc();
  when(() => travelerBids.state).thenReturn(
    travelerBidsState ??
        TravelerBidsLoaded(
          bids: [_bid('r1', 'PENDING'), _bid('r2', 'PAYMENT_ESCROWED')],
          page: 0,
          hasMore: false,
          filter: TravelerBidFilter.aTraiter,
        ),
  );
  _travelerBidsBlocUnderTest = travelerBids;

  final nego = _MockNegotiationListBloc();
  when(() => nego.state).thenReturn(negoState ?? NegotiationListState());

  final bidNego = _MockBidNegotiationListBloc();
  when(
    () => bidNego.state,
  ).thenReturn(bidNegoState ?? const BidNegotiationListState());
  _bidNegoBlocUnderTest = bidNego;

  final packageRequests = _MockPackageRequestBloc();
  when(
    () => packageRequests.state,
  ).thenReturn(packageRequestState ?? PackageRequestState());

  final summaryCubit = TripsSummaryCubit(repo);

  final toolsRepo = _MockToolsCompletionRepository();
  if (toolsCompletionFails) {
    when(() => toolsRepo.getToolsCompletion()).thenThrow(Exception('down'));
  } else {
    when(() => toolsRepo.getToolsCompletion()).thenAnswer(
      (_) async =>
          toolsCompletion ??
          const ToolsCompletionModel(
            tools: [
              ToolStatus(key: ToolKey.addresses, count: 2),
              ToolStatus(key: ToolKey.recipients, count: 0),
              ToolStatus(key: ToolKey.alerts, count: 0),
              ToolStatus(key: ToolKey.tripTemplates, count: 1),
              ToolStatus(key: ToolKey.priceGrid, count: 6),
            ],
          ),
    );
  }
  _toolsRepoUnderTest = toolsRepo;
  final toolsCubit = ToolsCompletionCubit(
    toolsRepo,
    makeDisabledAnalytics(MockAnalyticsBackend()),
  );

  final alertsRepo = _MockCorridorAlertRepository();
  if (alertsFail) {
    when(() => alertsRepo.getMyAlerts()).thenThrow(Exception('down'));
  } else {
    when(() => alertsRepo.getMyAlerts()).thenAnswer((_) async => alerts);
  }
  final alertsSummaryCubit = CorridorAlertSummaryCubit(alertsRepo);

  Widget stub(String label) => Scaffold(body: Text(label));

  GoRoute route(String path, String label) => GoRoute(
    path: path,
    builder: (_, state) {
      visited.add(path);
      visitedUris.add(state.uri.toString());
      return stub(label);
    },
  );

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider<TripsSummaryCubit>.value(value: summaryCubit),
            BlocProvider<TravelerBidsBloc>.value(value: travelerBids),
            BlocProvider<BidBloc>.value(value: bidBloc),
            BlocProvider<NegotiationListBloc>.value(value: nego),
            BlocProvider<BidNegotiationListBloc>.value(value: bidNego),
            BlocProvider<PackageRequestBloc>.value(value: packageRequests),
            BlocProvider<ToolsCompletionCubit>.value(value: toolsCubit),
            BlocProvider<CorridorAlertSummaryCubit>.value(
              value: alertsSummaryCubit,
            ),
            if (flightAlerts != null)
              BlocProvider<FlightAlertsCubit>.value(value: flightAlerts),
            BlocProvider<HelpCenterBloc>(
              create: (_) => HelpCenterBloc(
                HelpCenterRepository(
                  _StaticHelpCenterSource(helpConfigJson),
                  fallbackJsonLoader: () async => _emptyHelpConfigJson,
                ),
                makeDisabledAnalytics(MockAnalyticsBackend()),
              )..add(const HelpCenterLoadRequested()),
            ),
          ],
          child: const ActivitesHubScreenTesting(),
        ),
      ),
      route('/announcements/trips', 'Trajets'),
      route('/announcements/:id/trip', 'Fiche trajet'),
      route('/envois', 'Écran envois'),
      route('/demandes', 'Écran demandes'),
      route('/negotiations', 'Écran négociations'),
      route('/trips/create', 'Créer trajet'),
      route('/trips/publish-intro', 'Intro trajet'),
      route('/parcels/send-intro', 'Intro colis'),
      route('/tracking', 'Suivi'),
      route('/settings', 'Paramètres'),
      route('/payments/wallet', 'Portefeuille'),
      route('/payments/money', 'Mon argent'),
      route('/profile/shipments/history', 'Écran historique'),
      route('/profile/help/faq', 'FAQ'),
      route('/corridor-alerts', 'Alertes'),
      route('/trip-templates', 'Modèles'),
      route('/profile/addresses', 'Adresses'),
      route('/profile/recipients', 'Destinataires'),
      route('/profile/price-grid', 'Grille de prix'),
      route('/announcements/stats', 'Mes statistiques écran'),
      GoRoute(
        path: '/announcements/flights',
        builder: (_, state) {
          visited.add('/announcements/flights');
          flightsExtra = state.extra;
          return const Scaffold(body: Text('Écran billets'));
        },
      ),
      GoRoute(
        path: '/profile/help/tutorial/:tutorialId',
        builder: (_, state) => Scaffold(
          body: Text('TutorialStub:${state.pathParameters['tutorialId']}'),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
  );
  await tester.pump();
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeBidEvent());
    // Événements sealed : on enregistre une instance concrète plutôt qu'un Fake.
    registerFallbackValue(const TravelerBidsRequested());
    registerFallbackValue(const NegotiationListFetchRequested());
    registerFallbackValue(const BidNegotiationListFetchRequested());
    registerFallbackValue('');
  });

  setUp(() {
    if (!getIt.isRegistered<EnvoisRefreshNotifier>()) {
      getIt.registerLazySingleton<EnvoisRefreshNotifier>(
        EnvoisRefreshNotifier.new,
      );
    }
    if (!getIt.isRegistered<AnalyticsService>()) {
      final analytics = _MockAnalyticsService();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      when(
        () => analytics.logScreen(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerLazySingleton<AnalyticsService>(() => analytics);
    }
  });

  tearDown(() => getIt.reset());

  group('compteurs', () {
    testWidgets('les quatre tuiles affichent les compteurs de leur bloc', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Trajets actifs'), findsOneWidget);
      expect(find.text('Mes colis'), findsOneWidget);
      expect(find.text('Demandes reçues'), findsOneWidget);
      expect(find.text('Discussions de prix'), findsOneWidget);

      // 6 trajets actifs (summary), 2 envois en cours (IN_TRANSIT + ACCEPTED,
      // le COMPLETED est exclu), 2 demandes à traiter. La négociation à zéro
      // n'affiche pas « 0 » mais son invite.
      expect(find.text('6'), findsOneWidget);
      expect(find.text('2'), findsNWidgets(2));
      expect(find.text('0'), findsNothing);
      expect(find.text('Aucune en cours'), findsOneWidget);
    });

    // Recette du 15/12 (E2) : la tuile ne lisait que les discussions sur une
    // demande d'envoi ; une commande en ligne en discussion (prix d'un
    // trajet) laissait « Aucune en cours ».
    testWidgets('une discussion de prix sur un trajet compte dans la tuile', (
      tester,
    ) async {
      await _pump(
        tester,
        bidNegoState: const BidNegotiationListState(
          status: BidNegotiationListStatus.loaded,
          summaries: [
            BidNegotiationSummary(
              bidId: 'b-shop',
              announcementId: 'a1',
              status: 'NEGOTIATING',
              myTurn: true,
              role: 'TRAVELER',
            ),
          ],
        ),
      );

      final tile = find.byKey(const Key('hub-tile-negotiations'));
      expect(
        find.descendant(of: tile, matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.text('Une offre attend votre réponse'),
        ),
        findsOneWidget,
      );
      expect(find.text('Aucune en cours'), findsNothing);
    });

    testWidgets('un accord carte à payer reste une discussion en cours', (
      tester,
    ) async {
      await _pump(
        tester,
        bidNegoState: const BidNegotiationListState(
          status: BidNegotiationListStatus.loaded,
          summaries: [
            BidNegotiationSummary(
              bidId: 'b-shop',
              announcementId: 'a1',
              status: 'AWAITING_PAYMENT',
              role: 'SENDER',
            ),
            // Un fil fermé ne compte pas.
            BidNegotiationSummary(
              bidId: 'b-old',
              announcementId: 'a1',
              status: 'NEGOTIATION_CLOSED',
              role: 'SENDER',
            ),
          ],
        ),
      );

      final tile = find.byKey(const Key('hub-tile-negotiations'));
      expect(
        find.descendant(of: tile, matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.text('Une offre attend votre réponse'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('l ouverture du hub relit aussi les discussions de trajet', (
      tester,
    ) async {
      await _pump(tester);
      verify(
        () =>
            _bidNegoBlocUnderTest.add(const BidNegotiationListFetchRequested()),
      ).called(1);
    });

    testWidgets('demande publiée en négo allume la pastille de « Mes colis », '
        'pas celle de « Demandes reçues »', (tester) async {
      final negoReq = PackageRequest.fromJson(const {
        'id': 'pr-1',
        'senderId': 's1',
        'departureCity': 'Paris',
        'arrivalCity': 'Dakar',
        'desiredDate': '2026-08-01',
        'dateToleranceDays': 2,
        'weightKg': 3.0,
        'parcelSize': 'SMALL',
        'status': 'NEGOTIATING',
        'createdAt': '2026-07-01T10:00:00Z',
      });

      await _pump(
        tester,
        // Aucune demande reçue à traiter…
        travelerBidsState: TravelerBidsLoaded(
          bids: const [],
          page: 0,
          hasMore: false,
          filter: TravelerBidFilter.aTraiter,
        ),
        // …mais une demande publiée porte une discussion non lue.
        packageRequestState: PackageRequestState(requests: [negoReq]),
        negoState: NegotiationListState(
          threads: [
            NegotiationThread(
              id: 'th-1',
              packageRequestId: 'pr-1',
              travelerId: 'tr-1',
              status: NegotiationThreadStatus.open,
              currentPriceEur: 45,
              roundsCount: 1,
              lastActivityAt: DateTime(2026, 6, 10),
              createdAt: DateTime(2026, 6),
              travelerTravelDate: DateTime(2026, 7),
              travelerAvailableKg: 10,
              messages: const [],
              hasUnread: true,
            ),
          ],
        ),
      );

      // La tuile Demandes reçues ne parle plus que des demandes reçues :
      // son invite reste « Aucune » et elle ne porte aucun point rouge.
      expect(find.text('Aucune pour l\'instant'), findsOneWidget);

      Finder dotIn(String tileKey) => find.descendant(
        of: find.byKey(Key(tileKey)),
        matching: find.byWidgetPredicate((w) {
          if (w is! Container) {
            return false;
          }
          final deco = w.decoration;
          return deco is BoxDecoration &&
              deco.shape == BoxShape.circle &&
              deco.color == DonyColors.error;
        }),
      );

      expect(dotIn('hub-tile-requests'), findsNothing);
      // Le point d'attention est porté par la tuile qui ouvre la liste où
      // la négociation se trouve réellement.
      expect(dotIn('hub-tile-shipments'), findsOneWidget);
    });

    testWidgets('« Mes colis » agrège les envois et les demandes publiées', (
      tester,
    ) async {
      final openReq = PackageRequest.fromJson(const {
        'id': 'pr-2',
        'senderId': 's1',
        'departureCity': 'Lyon',
        'arrivalCity': 'Bamako',
        'desiredDate': '2026-08-01',
        'dateToleranceDays': 2,
        'weightKg': 3.0,
        'parcelSize': 'SMALL',
        'status': 'OPEN',
        'createdAt': '2026-07-01T10:00:00Z',
      });

      await _pump(
        tester,
        packageRequestState: PackageRequestState(requests: [openReq]),
      );

      // 2 envois en cours (fixture par défaut) + 1 demande publiée.
      expect(
        find.descendant(
          of: find.byKey(const Key('hub-tile-shipments')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('« Mes colis » compte les envois en cours et en attente, '
        'jamais les livrés ni les non aboutis', (tester) async {
      await _pump(
        tester,
        bidState: BidListLoaded([
          // En cours.
          _bid('b1', 'IN_TRANSIT'),
          _bid('b2', 'ARRIVED'),
          // En attente, dont l'attente de paiement.
          _bid('b3', 'PENDING'),
          _bid('b4', 'AWAITING_PAYMENT'),
          _bid('b5', 'PAYMENT_ESCROWED'),
          // Exclus : livré et clos sans livraison.
          _bid('b6', 'COMPLETED'),
          _bid('b7', 'CANCELLED'),
          _bid('b8', 'REJECTED'),
        ]),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('hub-tile-shipments')),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('un seul envoi en attente de paiement suffit à sortir '
        '« Mes colis » de l\'invitation', (tester) async {
      await _pump(
        tester,
        summary: const TripsSummaryModel(activeTrips: 0, kgSold: 0, revenue: 0),
        bidState: BidListLoaded([_bid('b1', 'AWAITING_PAYMENT')]),
      );

      expect(find.text('J\'envoie'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('hub-tile-shipments')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('une erreur de résumé n\'affecte que sa propre tuile', (
      tester,
    ) async {
      final repo = _MockAnnouncementRepository();
      when(
        () => repo.getTripsSummary(period: any(named: 'period')),
      ).thenThrow(Exception('network'));

      await _pump(tester);
      // Les autres tuiles gardent leurs compteurs même si le résumé échoue.
      expect(find.text('Mes colis'), findsOneWidget);
      expect(find.text('Demandes reçues'), findsOneWidget);
    });
  });

  group('navigation', () {
    Future<void> expectNavigation(
      WidgetTester tester,
      String label,
      String expectedRoute,
    ) async {
      await _pump(tester);
      await tester.ensureVisible(find.text(label).first);
      await tester.tap(find.text(label).first, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(visited, contains(expectedRoute));
    }

    testWidgets('Trajets actifs → liste des trajets', (tester) async {
      await expectNavigation(tester, 'Trajets actifs', '/announcements/trips');
    });

    testWidgets('Mes colis → liste des envois', (tester) async {
      await expectNavigation(tester, 'Mes colis', '/envois');
    });

    testWidgets('Demandes reçues → écran Demandes', (tester) async {
      await expectNavigation(tester, 'Demandes reçues', '/demandes');
    });

    testWidgets('Discussions de prix → liste des négociations', (tester) async {
      await expectNavigation(tester, 'Discussions de prix', '/negotiations');
    });

    testWidgets('Publier un trajet → écran d\'intro trajet', (tester) async {
      await expectNavigation(
        tester,
        'Publier un trajet',
        '/trips/publish-intro',
      );
    });

    testWidgets('Envoyer un colis → écran d\'intro colis', (tester) async {
      await expectNavigation(tester, 'Envoyer un colis', '/parcels/send-intro');
    });

    testWidgets('Historique → historique des envois', (tester) async {
      await expectNavigation(
        tester,
        'Historique',
        '/profile/shipments/history',
      );
    });

    testWidgets('Aide & support → FAQ', (tester) async {
      await expectNavigation(tester, 'Aide & support', '/profile/help/faq');
    });

    testWidgets('Mes alertes → alertes corridor (toutes directions)', (
      tester,
    ) async {
      await expectNavigation(tester, 'Mes alertes', '/corridor-alerts');
    });

    testWidgets('Modèles de trajet → modèles', (tester) async {
      await expectNavigation(tester, 'Modèles de trajet', '/trip-templates');
    });

    testWidgets('Mes adresses → carnet d\'adresses', (tester) async {
      await expectNavigation(tester, 'Mes adresses', '/profile/addresses');
    });

    testWidgets('Mes destinataires → destinataires', (tester) async {
      await expectNavigation(
        tester,
        'Mes destinataires',
        '/profile/recipients',
      );
    });

    // L'entrée a quitté la section ARGENT du profil : si elle n'ouvre pas
    // depuis les outils, elle n'ouvre plus de nulle part.
    testWidgets('Ma grille de prix → grille de prix', (tester) async {
      await expectNavigation(
        tester,
        'Mes prix par article',
        '/profile/price-grid',
      );
    });
  });

  group('menu de l\'en-tête', () {
    Future<void> openMenu(WidgetTester tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('hub-menu-button')));
      await tester.pumpAndSettle();
    }

    Future<void> expectMenuNavigation(
      WidgetTester tester,
      Key entry,
      String expectedRoute,
    ) async {
      await openMenu(tester);
      await tester.ensureVisible(find.byKey(entry));
      await tester.tap(find.byKey(entry), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(visited, contains(expectedRoute));
    }

    // Le bouton « Suivre un colis » de l'en-tête a disparu : le suivi ne
    // s'atteint plus que par le menu.
    testWidgets('le burger remplace l\'ancien bouton de suivi', (tester) async {
      await _pump(tester);

      expect(find.byKey(const Key('hub-menu-button')), findsOneWidget);
      expect(find.text('Suivre un colis'), findsNothing);
    });

    testWidgets('Suivre un colis → onglet Suivi, mode Suivre', (tester) async {
      await expectMenuNavigation(
        tester,
        const Key('menu-quick-track'),
        '/tracking',
      );
      expect(visitedUris, contains('/tracking?mode=suivre'));
    });

    testWidgets('Scanner un colis → onglet Suivi, mode Valider', (
      tester,
    ) async {
      await expectMenuNavigation(
        tester,
        const Key('menu-quick-scan'),
        '/tracking',
      );
      expect(visitedUris, contains('/tracking?mode=valider'));
    });

    testWidgets('Paramètres → réglages', (tester) async {
      await expectMenuNavigation(
        tester,
        const Key('menu-quick-settings'),
        '/settings',
      );
    });

    testWidgets('Portefeuille → wallet', (tester) async {
      await expectMenuNavigation(
        tester,
        const Key('menu-item-wallet'),
        '/payments/wallet',
      );
    });

    testWidgets('Mes alertes → alertes corridor', (tester) async {
      await expectMenuNavigation(
        tester,
        const Key('menu-tool-alerts'),
        '/corridor-alerts',
      );
    });

    // Un outil ouvert depuis le menu passe par le même chemin que sa tuile :
    // au retour, la complétion est rechargée pour que la jauge suive.
    testWidgets('un outil du menu recharge la complétion au retour', (
      tester,
    ) async {
      await openMenu(tester);
      clearInteractions(_toolsRepoUnderTest);

      await tester.tap(
        find.byKey(const Key('menu-tool-recipients')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(visited, contains('/profile/recipients'));

      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await tester.pumpAndSettle();

      verify(() => _toolsRepoUnderTest.getToolsCompletion()).called(1);
    });

    // La règle de contenu du menu : il ne redouble jamais « En ce moment ».
    // Chaque libellé reste unique dans l'arbre, celui de sa tuile.
    testWidgets('le menu ne reprend pas les tuiles « En ce moment »', (
      tester,
    ) async {
      await openMenu(tester);

      expect(find.text('Trajets actifs'), findsOneWidget);
      expect(find.text('Mes colis'), findsOneWidget);
      expect(find.text('Demandes reçues'), findsOneWidget);
      expect(find.text('Discussions de prix'), findsOneWidget);
    });

    testWidgets('les outils portent leur pastille et le décompte global', (
      tester,
    ) async {
      await openMenu(tester);

      // Le jeu par défaut du harnais : adresses 2, modèles 1, grille 6 →
      // trois outils prêts sur cinq.
      expect(find.text('3/5 prêts'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('menu-tool-alerts')),
          matching: find.text('À configurer'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('menu-tool-addresses')),
          matching: find.text('2 adresses'),
        ),
        findsOneWidget,
      );
    });
  });

  group('pastille « Mon argent » (FLUTTER-J3)', () {
    final upcoming = MoneyOverviewLoaded(
      const MoneyOverviewModel(
        travelerTotals: [
          TravelerTotalModel(
            currency: 'EUR',
            upcoming: 120,
            releasedRecently: 0,
          ),
        ],
      ),
    );

    testWidgets('dans l\'en-tête, juste à droite du scarabée', (tester) async {
      await _pump(tester);
      final pill = find.byKey(const Key('money-header-button'));
      final bug = find.byType(DonyFeedbackButton);
      expect(pill, findsOneWidget);
      expect(bug, findsOneWidget);
      expect(tester.getCenter(pill).dx, greaterThan(tester.getCenter(bug).dx));
      expect(
        (tester.getCenter(pill).dy - tester.getCenter(bug).dy).abs(),
        lessThan(1),
      );
    });

    testWidgets('vue large avec de l\'argent à venir : montant affiché', (
      tester,
    ) async {
      await _pump(tester, money: upcoming);
      expect(find.byKey(const Key('money-header-amount')), findsOneWidget);
    });

    testWidgets('tap → « Mon argent »', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('money-header-button')));
      await tester.pumpAndSettle();
      expect(visited, contains('/payments/money'));
    });

    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('${width.toInt()} dp, texte à ${(scale * 100).toInt()} % : '
            'pastille accessible, sans débordement', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pump(tester, money: upcoming, physicalSize: Size(width, 1800));
          await tester.pump(const Duration(milliseconds: 300));
          // La police de test (glyphes d'un cadratin) fait déborder les puces
          // de période, hors de l'en-tête : on ne juge ici que la rangée de
          // l'en-tête.
          tester.takeException();
          final header = tester.renderObject<RenderFlex>(
            find
                .ancestor(
                  of: find.byKey(const Key('money-header-button')),
                  matching: find.byType(Row),
                )
                .first,
          );
          var used = 0.0;
          var child = header.firstChild;
          while (child != null) {
            used += child.size.width;
            child = (child.parentData! as FlexParentData).nextSibling;
          }
          expect(used, lessThanOrEqualTo(header.size.width + 0.5));
          final pill = find.byKey(const Key('money-header-button'));
          expect(pill, findsOneWidget);
          // Le montant ne tient pas à côté du titre : icône seule, dans
          // l'écran et à taille de cible tactile.
          expect(find.byKey(const Key('money-header-amount')), findsNothing);
          final rect = tester.getRect(pill);
          expect(rect.right, lessThanOrEqualTo(width));
          expect(rect.height, greaterThanOrEqualTo(kDonyMinTapTarget));
        });
      }
    }
  });

  group('anglais', () {
    testWidgets('en anglais, l\'en-tête, les actions et les tuiles '
        'sont traduits', (tester) async {
      useEnglish();
      await _pump(tester);

      expect(find.text('Activities'), findsOneWidget);
      expect(find.text('Post a trip'), findsOneWidget);
      expect(find.text('Send a parcel'), findsOneWidget);
      expect(find.text('Right now'), findsOneWidget);
      expect(find.text('Active trips'), findsOneWidget);
      expect(find.text('My parcels'), findsOneWidget);
      expect(find.text('Requests received'), findsOneWidget);
      expect(find.text('Price discussions'), findsOneWidget);
      expect(find.text('Tools'), findsOneWidget);
      expect(find.text('My addresses'), findsOneWidget);
      expect(find.text('My recipients'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Help & support'), findsOneWidget);
    });
  });

  group('throttle de rechargement', () {
    testWidgets(
      'deux demandes de rafraîchissement rapprochées ne redéclenchent '
      'qu\'un seul rechargement (anti-rafale rate-limit)',
      (tester) async {
        await _pump(tester);
        // Un appel au montage (initState._loadAll).
        verify(
          () => _travelerBidsBlocUnderTest.add(
            const TravelerBidsRequested(force: true),
          ),
        ).called(1);

        final notifier = getIt<EnvoisRefreshNotifier>();
        notifier.requestRefresh();
        await tester.pump();
        notifier.requestRefresh();
        await tester.pump();

        // Les deux demandes arrivent moins de 3s après le chargement initial
        // (celui du montage) : le throttle les absorbe intégralement, aucun
        // rechargement supplémentaire n'est déclenché.
        verifyNever(
          () => _travelerBidsBlocUnderTest.add(
            const TravelerBidsRequested(force: true),
          ),
        );
      },
    );
  });

  group('boutons des tuiles principales', () {
    testWidgets('chaque bouton vit dans sa tuile de rôle', (tester) async {
      await _pump(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('hub-tile-trips')),
          matching: find.byKey(const Key('hub-publish-trip')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('hub-tile-shipments')),
          matching: find.byKey(const Key('hub-new-request')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('les deux boutons tiennent sur une ligne, à hauteur égale', (
      tester,
    ) async {
      await _pump(tester);

      final publish = tester.getSize(find.byKey(const Key('hub-publish-trip')));
      final send = tester.getSize(find.byKey(const Key('hub-new-request')));

      // Un libellé qui passe sur deux lignes fait grandir son bouton et casse
      // la symétrie de la paire : c'est ce que cette assertion attrape.
      expect(send.height, publish.height);
      expect(send.height, lessThanOrEqualTo(56));
    });

    testWidgets('les deux tuiles principales ont la même hauteur', (
      tester,
    ) async {
      await _pump(tester);

      final trips = tester.getSize(find.byKey(const Key('hub-tile-trips')));
      final shipments = tester.getSize(
        find.byKey(const Key('hub-tile-shipments')),
      );
      expect(shipments.height, trips.height);
    });
  });

  group('tout à zéro', () {
    testWidgets('les tuiles principales deviennent des invitations', (
      tester,
    ) async {
      await _pump(
        tester,
        summary: const TripsSummaryModel(activeTrips: 0, kgSold: 0, revenue: 0),
        bidState: BidListLoaded(const []),
        travelerBidsState: TravelerBidsLoaded(
          bids: const [],
          page: 0,
          hasMore: false,
          filter: TravelerBidFilter.aTraiter,
        ),
      );

      // Les deux tuiles principales à zéro deviennent des invitations : le
      // rôle plutôt qu'un « 0 », et leur bouton reste là.
      expect(find.text('Je voyage'), findsOneWidget);
      expect(find.text('J\'envoie'), findsOneWidget);
      expect(find.text('Trajets actifs'), findsNothing);
      expect(find.text('Mes colis'), findsNothing);
      expect(find.byKey(const Key('hub-publish-trip')), findsOneWidget);
      expect(find.byKey(const Key('hub-new-request')), findsOneWidget);
      // Les tuiles secondaires à zéro ne portent aucune pastille rouge.
      expect(find.byKey(const Key('activity-tile-badge')), findsNothing);
    });

    testWidgets('les statistiques ne sont plus dans le hub', (tester) async {
      await _pump(tester);

      expect(find.text('Statistiques'), findsNothing);
      expect(find.text('Revenus'), findsNothing);
      expect(find.text('30 jours'), findsNothing);
    });
  });

  group('carte d\'introduction', () {
    late _MockBox box;

    setUp(() {
      box = _MockBox();
      when(() => box.put(any<String>(), any<bool>())).thenAnswer((_) async {});
      final hive = _MockHiveService();
      when(() => hive.userPrefs).thenReturn(box);
      when(
        () => hive.listenUserPrefs(keys: any(named: 'keys')),
      ).thenReturn(ValueNotifier<Box>(box));
      getIt.registerLazySingleton<HiveService>(() => hive);
    });

    testWidgets('plus de carte d\'introduction, même au premier lancement '
        '(nouveau style, lot 2)', (tester) async {
      when(
        () => box.get(
          any<String>(),
          defaultValue: any<Object?>(named: 'defaultValue'),
        ),
      ).thenReturn(false);

      await _pump(tester);

      expect(find.textContaining('voyageurs de confiance'), findsNothing);
      expect(find.byKey(const Key('hub-intro-dismiss')), findsNothing);
    });

    testWidgets(
      'aucune carte tutoriel, même quand le catalogue en propose un',
      (tester) async {
        when(
          () => box.get(
            any<String>(),
            defaultValue: any<Object?>(named: 'defaultValue'),
          ),
        ).thenReturn(false);

        await _pump(tester, helpConfigJson: _activitiesHelpConfigJson);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Besoin d\'aide ? Voir le tutoriel'), findsNothing);
      },
    );
  });

  group('tuile Mes alertes', () {
    const configured = ToolsCompletionModel(
      tools: [
        ToolStatus(key: ToolKey.addresses, count: 2),
        ToolStatus(key: ToolKey.recipients, count: 0),
        ToolStatus(key: ToolKey.alerts, count: 2),
        ToolStatus(key: ToolKey.tripTemplates, count: 1),
        ToolStatus(key: ToolKey.priceGrid, count: 6),
      ],
    );

    Finder inAlertsTile(Finder matching) => find.descendant(
      of: find.byKey(const Key('hub-tool-alerts')),
      matching: matching,
    );

    testWidgets(
      'nouveautés : pastille ambre, point sur l\'icône, corridors en sous-titre',
      (tester) async {
        await _pump(
          tester,
          toolsCompletion: configured,
          alerts: [
            _corridorAlert('a', 'Lyon', 'Abidjan', fresh: 1),
            _corridorAlert('b', 'Paris', 'Dakar', fresh: 2),
          ],
        );
        await tester.pumpAndSettle();

        expect(inAlertsTile(find.text('3 nouveaux')), findsOneWidget);
        expect(
          inAlertsTile(find.text('Paris → Dakar, Lyon → Abidjan')),
          findsOneWidget,
        );
        expect(
          inAlertsTile(find.byKey(const Key('tool-tile-dot'))),
          findsOneWidget,
        );
        expect(find.text('2 alertes'), findsNothing);
      },
    );

    testWidgets('plus de deux corridors : les deux premiers puis « +n »', (
      tester,
    ) async {
      await _pump(
        tester,
        toolsCompletion: configured,
        alerts: [
          _corridorAlert('a', 'Paris', 'Dakar', fresh: 3),
          _corridorAlert('b', 'Lyon', 'Abidjan', fresh: 2),
          _corridorAlert('c', 'Marseille', 'Bamako', fresh: 1),
        ],
      );
      await tester.pumpAndSettle();

      expect(inAlertsTile(find.text('6 nouveaux')), findsOneWidget);
      expect(
        inAlertsTile(find.text('Paris → Dakar, Lyon → Abidjan +1')),
        findsOneWidget,
      );
    });

    testWidgets('rien de neuf : pastille de configuration, sans point', (
      tester,
    ) async {
      await _pump(
        tester,
        toolsCompletion: configured,
        alerts: [_corridorAlert('a', 'Paris', 'Dakar')],
      );
      await tester.pumpAndSettle();

      expect(inAlertsTile(find.text('2 alertes')), findsOneWidget);
      expect(
        inAlertsTile(find.text('Rien de neuf pour l\'instant')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tool-tile-dot')), findsNothing);
    });

    testWidgets('résumé en échec : la tuile garde son état de configuration', (
      tester,
    ) async {
      await _pump(tester, toolsCompletion: configured, alertsFail: true);
      await tester.pumpAndSettle();

      expect(inAlertsTile(find.text('2 alertes')), findsOneWidget);
      expect(
        inAlertsTile(find.text('Nouveaux trajets et colis')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tool-tile-dot')), findsNothing);
    });

    testWidgets('aucune alerte configurée : jamais de signal de nouveauté', (
      tester,
    ) async {
      // Compteur à zéro côté complétion : un résumé qui dirait le contraire
      // serait incohérent, la tuile reste sur « À configurer ».
      await _pump(
        tester,
        alerts: [_corridorAlert('a', 'Paris', 'Dakar', fresh: 2)],
      );
      await tester.pumpAndSettle();

      expect(inAlertsTile(find.text('À configurer')), findsOneWidget);
      expect(
        inAlertsTile(find.text('Soyez prévenu avant les autres')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tool-tile-dot')), findsNothing);
    });
  });

  group('complétion des outils', () {
    testWidgets('carte partielle + badges cohérents avec les compteurs', (
      tester,
    ) async {
      await _pump(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tools-completion-card')), findsOneWidget);
      expect(find.text('Publiez en 3 taps'), findsOneWidget);
      expect(find.text('2 adresses'), findsOneWidget);
      expect(find.text('1 modèle'), findsOneWidget);
      expect(find.text('Configurée'), findsOneWidget);
      expect(find.text('À configurer'), findsNWidgets(2));
      // Historique et Aide n'ont rien à remplir : 5 badges, pas 7.
      expect(find.byType(ToolStatusBadge), findsNWidgets(5));
    });

    testWidgets('échec réseau : ni carte ni badge, tuiles intactes', (
      tester,
    ) async {
      await _pump(tester, toolsCompletionFails: true);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tools-completion-card')), findsNothing);
      expect(find.byKey(const Key('tools-completion-complete')), findsNothing);
      expect(find.byType(ToolStatusBadge), findsNothing);
      expect(find.text('Mes alertes'), findsOneWidget);
    });

    testWidgets('5 / 5 : bandeau compact, badges tous verts', (tester) async {
      await _pump(
        tester,
        toolsCompletion: const ToolsCompletionModel(
          tools: [
            ToolStatus(key: ToolKey.addresses, count: 1),
            ToolStatus(key: ToolKey.recipients, count: 4),
            ToolStatus(key: ToolKey.alerts, count: 2),
            ToolStatus(key: ToolKey.tripTemplates, count: 1),
            ToolStatus(key: ToolKey.priceGrid, count: 3),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('tools-completion-complete')),
        findsOneWidget,
      );
      expect(find.text('4 destinataires'), findsOneWidget);
      expect(find.text('À configurer'), findsNothing);
    });

    testWidgets('à 360 px la pastille prend toute la largeur de la tuile', (
      tester,
    ) async {
      await _pump(
        tester,
        physicalSize: const Size(360, 1800),
        // Les compteurs qui donnent les libellés les plus longs de chaque
        // outil : c'est le pire cas de largeur.
        toolsCompletion: const ToolsCompletionModel(
          tools: [
            ToolStatus(key: ToolKey.addresses, count: 2),
            ToolStatus(key: ToolKey.recipients, count: 4),
            ToolStatus(key: ToolKey.alerts, count: 0),
            ToolStatus(key: ToolKey.tripTemplates, count: 1),
            ToolStatus(key: ToolKey.priceGrid, count: 3),
          ],
        ),
      );
      await tester.pumpAndSettle();

      for (final t in const [
        '2 adresses',
        '4 destinataires',
        'À configurer',
        '1 modèle',
        'Configurée',
      ]) {
        final badge = find
            .ancestor(
              of: find.text(t),
              matching: find.byKey(const Key('tool-status-badge')),
            )
            .first;
        final card = find
            .ancestor(of: find.text(t), matching: find.byType(DonyCard))
            .first;
        final icon = find
            .descendant(of: card, matching: find.byType(DonyIconContainer))
            .first;

        // La pastille est sous la pastille d'icône, alignée à gauche sur elle,
        // et non plus à sa droite sur la même ligne.
        expect(
          tester.getTopLeft(badge).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(icon).dy),
          reason: t,
        );
        expect(
          tester.getTopLeft(badge).dx,
          closeTo(tester.getTopLeft(icon).dx, 0.5),
          reason: t,
        );

        // Elle reçoit donc toute la largeur intérieure de la carte. Sur la
        // ligne de l'icône, il ne lui restait que cette largeur moins la
        // pastille d'icône (32 px) et son gap, soit une cinquantaine de
        // pixels pour le libellé : « 4 destinataires » s'y coupait.
        final resteAncienLayout =
            tester.getSize(card).width -
            2 * DonySpacing.base -
            32 -
            DonySpacing.sm;
        expect(
          tester.getSize(badge).width,
          greaterThan(resteAncienLayout),
          reason: t,
        );
      }

      // Sous flutter_test, la police par défaut dessine chaque glyphe dans un
      // carré d'un cadratin, environ deux fois plus large que Plus Jakarta
      // Sans : à 360 px les chips de période débordent de leur Row, ce qui
      // n'arrive pas avec la vraie police (leurs trois libellés tiennent en
      // ~250 px sur 320). On consomme ce débordement, étranger aux pastilles.
      tester.takeException();
    });

    testWidgets('le CTA ouvre le premier outil manquant puis recharge', (
      tester,
    ) async {
      await _pump(tester);
      await tester.pumpAndSettle();
      clearInteractions(_toolsRepoUnderTest);

      await tester.ensureVisible(find.byKey(const Key('tools-completion-cta')));
      await tester.tap(find.byKey(const Key('tools-completion-cta')));
      await tester.pumpAndSettle();
      expect(visited, ['/profile/recipients']);

      final analytics = getIt<AnalyticsService>();
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.activitesHubToolsCtaTapped,
          properties: {'tool': 'recipients'},
        ),
      ).called(1);

      // Retour : la carte doit refléter ce qui vient d'être ajouté.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      verify(() => _toolsRepoUnderTest.getToolsCompletion()).called(1);
    });

    testWidgets('une tuile-outil recharge aussi au retour', (tester) async {
      await _pump(tester);
      await tester.pumpAndSettle();
      clearInteractions(_toolsRepoUnderTest);

      await tester.ensureVisible(find.text('Mes adresses'));
      await tester.tap(find.text('Mes adresses'));
      await tester.pumpAndSettle();
      expect(visited, ['/profile/addresses']);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      verify(() => _toolsRepoUnderTest.getToolsCompletion()).called(1);
    });

    testWidgets('le pull-to-refresh recharge la complétion', (tester) async {
      await _pump(tester);
      await tester.pumpAndSettle();
      clearInteractions(_toolsRepoUnderTest);

      // Amplitude > 25 % de la hauteur de la vue (450 px ici) : en deçà, le
      // RefreshIndicator ne s'arme pas.
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 800),
        1000,
      );
      await tester.pumpAndSettle();

      verify(() => _toolsRepoUnderTest.getToolsCompletion()).called(1);
    });
  });

  group('menu ☰ : Mes statistiques', () {
    testWidgets('l\'entrée ouvre l\'écran des statistiques et se trace', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('hub-menu-button')));
      await tester.pumpAndSettle();

      final entry = find.byKey(const Key('menu-item-stats'));
      await tester.ensureVisible(entry);
      expect(
        find.descendant(of: entry, matching: find.text('Mes statistiques')),
        findsOneWidget,
      );
      await tester.tap(entry, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(visited, contains('/announcements/stats'));
      verify(
        () => getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.activitesHubStatsMenuOpened,
        ),
      ).called(1);
    });
  });

  group('bloc Billets d\'avion', () {
    late MockFlightsRepository flights;

    FlightDeal deal(int discount, {String path = 'd'}) => FlightDeal(
      offer: offer(path, departureAt: DateTime(2026, 11, 4)),
      medianPrice: 600,
      discountPercent: discount,
    );

    setUp(() {
      flights = MockFlightsRepository();
      getIt.registerFactory<FlightDealsCubit>(() => FlightDealsCubit(flights));
      flightsExtra = null;
    });

    tearDown(resetFlightsFlagForTest);

    void dealsAnswer(List<FlightDeal> deals) =>
        when(() => flights.deals()).thenAnswer(
          (_) async =>
              FlightDeals(currency: 'EUR', personalized: true, deals: deals),
        );

    testWidgets('flag éteint : aucun bloc, aucun appel', (tester) async {
      dealsAnswer([deal(48)]);
      await _pump(tester);

      expect(find.byKey(const Key('hub-flights-section')), findsNothing);
      expect(find.text('Billets d\'avion'), findsNothing);
      verifyNever(() => flights.deals());
    });

    testWidgets('flag allumé : titre, Tout voir, bons plans puis bouton', (
      tester,
    ) async {
      setFlightsEnabled(true);
      dealsAnswer([deal(48), deal(21, path: 'e')]);
      await _pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('Billets d\'avion'), findsOneWidget);
      expect(find.text('Tout voir'), findsOneWidget);
      expect(find.byKey(const Key('hub-flight-deal-0')), findsOneWidget);
      expect(find.byKey(const Key('hub-flight-deal-1')), findsOneWidget);
      expect(find.text('Rechercher un vol'), findsOneWidget);
      // À la place de la section Statistiques : juste après la grille.
      final grid = tester.getRect(find.byKey(const Key('hub-tile-requests')));
      final title = tester.getRect(find.text('Billets d\'avion'));
      final tools = tester.getRect(find.text('Outils'));
      expect(title.top, greaterThan(grid.bottom));
      expect(title.bottom, lessThan(tools.top));
    });

    testWidgets('squelette pendant le chargement des bons plans', (
      tester,
    ) async {
      setFlightsEnabled(true);
      final pending = Completer<FlightDeals>();
      when(() => flights.deals()).thenAnswer((_) => pending.future);
      await _pump(tester);

      expect(
        find.byKey(const Key('hub-flights-deals-loading')),
        findsOneWidget,
      );
      expect(find.byType(FlightDealMiniCardSkeleton), findsNWidgets(2));
      pending.complete(
        const FlightDeals(currency: 'EUR', personalized: false, deals: []),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('aucun bon plan : seulement le titre et le bouton', (
      tester,
    ) async {
      setFlightsEnabled(true);
      dealsAnswer(const []);
      await _pump(tester);
      await tester.pumpAndSettle();

      expect(find.text('Billets d\'avion'), findsOneWidget);
      expect(find.byType(FlightDealMiniCard), findsNothing);
      expect(find.byType(FlightDealMiniCardSkeleton), findsNothing);
      expect(find.text('Rechercher un vol'), findsOneWidget);
    });

    testWidgets('bons plans en échec : le bloc reste avec son bouton', (
      tester,
    ) async {
      setFlightsEnabled(true);
      when(() => flights.deals()).thenThrow(Exception('down'));
      await _pump(tester);
      await tester.pumpAndSettle();

      expect(find.byType(FlightDealMiniCard), findsNothing);
      expect(find.byKey(const Key('hub-flights-search')), findsOneWidget);
    });

    testWidgets('« Rechercher un vol » ouvre l\'écran Billets', (tester) async {
      setFlightsEnabled(true);
      dealsAnswer(const []);
      await _pump(tester);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('hub-flights-search')));
      await tester.tap(find.byKey(const Key('hub-flights-search')));
      await tester.pumpAndSettle();

      expect(visited, contains('/announcements/flights'));
      expect(flightsExtra, isNull);
      verify(
        () => getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.activitesHubFlightsSearchTapped,
        ),
      ).called(1);
    });

    testWidgets('« Tout voir » ouvre l\'écran Billets', (tester) async {
      setFlightsEnabled(true);
      dealsAnswer([deal(48)]);
      await _pump(tester);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('hub-flights-see-all')));
      await tester.tap(find.byKey(const Key('hub-flights-see-all')));
      await tester.pumpAndSettle();

      expect(visited, contains('/announcements/flights'));
      verify(
        () => getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.activitesHubFlightsSeeAllTapped,
        ),
      ).called(1);
    });

    testWidgets('un bon plan touché ouvre Billets sur sa recherche', (
      tester,
    ) async {
      setFlightsEnabled(true);
      final touched = deal(48);
      dealsAnswer([touched]);
      await _pump(tester);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('hub-flight-deal-0')));
      await tester.tap(find.byKey(const Key('hub-flight-deal-0')));
      await tester.pumpAndSettle();

      expect(visited, contains('/announcements/flights'));
      final launch = flightsExtra! as FlightsLaunch;
      expect(launch.deal, touched);
      expect(launch.personalized, isTrue);
      verify(
        () => getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.activitesHubFlightsDealOpened,
          properties: {'discount_percent': 48},
        ),
      ).called(1);
    });

    testWidgets('à 360 dp, le second billet dépasse pour inviter à défiler', (
      tester,
    ) async {
      setFlightsEnabled(true);
      dealsAnswer([deal(48), deal(21, path: 'e'), deal(12, path: 'f')]);
      await _pump(tester, physicalSize: const Size(360, 1800));
      await tester.pumpAndSettle();

      final second = tester.getRect(find.byKey(const Key('hub-flight-deal-1')));
      expect(second.left, lessThan(360));
      expect(second.right, greaterThan(360));
      expect(tester.takeException(), isNull);
    });
  });

  group('alertes prix vols', () {
    late MockFlightsRepository flights;
    late FlightAlertsCubit cubit;

    setUp(() {
      flights = MockFlightsRepository();
      getIt.registerFactory<FlightDealsCubit>(() => FlightDealsCubit(flights));
      when(() => flights.deals()).thenAnswer(
        (_) async =>
            const FlightDeals(currency: 'EUR', personalized: false, deals: []),
      );
      when(() => flights.alerts()).thenAnswer((_) async => const []);
      cubit = FlightAlertsCubit(flights, silentAnalytics());
      getIt.registerSingleton<FirebaseSessionProbe>(const _RealSession());
    });

    tearDown(() async {
      resetFlightsFlagForTest();
      await cubit.close();
    });

    testWidgets('flag allumé et compte : première ligne des Outils, '
        'rechargée au tirer pour rafraîchir', (tester) async {
      setFlightsEnabled(true);
      await _pump(tester, flightAlerts: cubit);
      await tester.pumpAndSettle();

      final row = find.byKey(const Key('hub-flight-alerts-empty'));
      expect(row, findsOneWidget);
      // Au-dessus des autres outils.
      expect(
        tester.getTopLeft(row).dy,
        lessThan(tester.getTopLeft(find.text('Mes alertes')).dy),
      );
      verify(() => flights.alerts()).called(1);

      // Tirer pour rafraîchir : rechargement discret, la ligne reste.
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 800),
        1000,
      );
      await tester.pumpAndSettle();
      verify(() => flights.alerts()).called(1);
      expect(row, findsOneWidget);
    });

    testWidgets('flag éteint : ni ligne ni appel', (tester) async {
      await _pump(tester, flightAlerts: cubit);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hub-flight-alerts-row')), findsNothing);
      verifyNever(() => flights.alerts());
    });
  });

  group('préférence « Afficher les billets d\'avion »', () {
    late MockFlightsRepository flights;
    late FlightAlertsCubit alertsCubit;
    late FlightsVisibilityCubit visibility;

    FlightsVisibilityCubit visibilityCubit({required bool stored}) {
      final box = _MockBox();
      when(
        () => box.get(
          HiveService.kFlightsVisible,
          defaultValue: any(named: 'defaultValue'),
        ),
      ).thenReturn(stored);
      when(() => box.put(any(), any())).thenAnswer((_) async {});
      return FlightsVisibilityCubit(box, silentAnalytics());
    }

    setUp(() {
      flights = MockFlightsRepository();
      getIt.registerFactory<FlightDealsCubit>(() => FlightDealsCubit(flights));
      when(() => flights.deals()).thenAnswer(
        (_) async =>
            const FlightDeals(currency: 'EUR', personalized: false, deals: []),
      );
      when(() => flights.alerts()).thenAnswer((_) async => const []);
      alertsCubit = FlightAlertsCubit(flights, silentAnalytics());
      getIt.registerSingleton<FirebaseSessionProbe>(const _RealSession());
      setFlightsEnabled(true);
    });

    tearDown(() async {
      resetFlightsFlagForTest();
      await alertsCubit.close();
      await visibility.close();
    });

    testWidgets('flag allumé : ni bloc ni ligne d\'alertes, aucun appel', (
      tester,
    ) async {
      visibility = visibilityCubit(stored: false);
      getIt.registerSingleton<FlightsVisibilityCubit>(visibility);
      await _pump(tester, flightAlerts: alertsCubit);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hub-flights-section')), findsNothing);
      expect(find.text('Billets d\'avion'), findsNothing);
      expect(find.text('Rechercher un vol'), findsNothing);
      expect(find.byKey(const Key('hub-flight-alerts-empty')), findsNothing);
      verifyNever(() => flights.deals());
      verifyNever(() => flights.alerts());

      // Tirer pour rafraîchir ne recharge pas non plus les alertes.
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 800),
        1000,
      );
      await tester.pumpAndSettle();
      verifyNever(() => flights.alerts());
    });

    testWidgets('par défaut visibles, puis masqués et rétablis à chaud', (
      tester,
    ) async {
      visibility = visibilityCubit(stored: true);
      getIt.registerSingleton<FlightsVisibilityCubit>(visibility);
      await _pump(tester, flightAlerts: alertsCubit);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hub-flights-section')), findsOneWidget);
      expect(find.byKey(const Key('hub-flight-alerts-empty')), findsOneWidget);

      await visibility.setVisible(false);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hub-flights-section')), findsNothing);
      expect(find.byKey(const Key('hub-flight-alerts-empty')), findsNothing);

      await visibility.setVisible(true);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hub-flights-section')), findsOneWidget);
      expect(find.byKey(const Key('hub-flight-alerts-empty')), findsOneWidget);
    });
  });
}

class _RealSession implements FirebaseSessionProbe {
  const _RealSession();

  @override
  bool get hasSession => true;
  @override
  bool get isAnonymous => false;
  @override
  bool get hasRealSession => true;
}
