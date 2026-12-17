import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_chip.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_bloc.dart';
import 'package:dony/features/matching/bloc/bid_acceptance_event.dart' as ace;
import 'package:dony/features/matching/bloc/bid_acceptance_state.dart' as acs;
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_event.dart';
import 'package:dony/features/matching/bloc/traveler_bids_state.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/models/traveler_bids_page.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/screens/demandes_screen.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_bloc.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_event.dart';
import 'package:dony/features/messaging/bloc/open/conversation_open_state.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_bloc.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_analytics_backend.dart';

// Onglet d'ouverture de l'écran « Demandes » : le vrai TravelerBidsBloc
// (singleton de getIt, comme en production) derrière un dépôt simulé.

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockConversationOpenBloc
    extends MockBloc<ConversationOpenEvent, ConversationOpenState>
    implements ConversationOpenBloc {}

class _MockBidAcceptanceBloc
    extends MockBloc<ace.BidAcceptanceEvent, acs.BidAcceptanceState>
    implements BidAcceptanceBloc {
  /// Refus définitifs simulés (trajet complet…), vides par défaut.
  Map<String, AppException> refusalsValue = const {};

  @override
  Map<String, AppException> get refusals => refusalsValue;
}

class _MockPackageRequestBloc
    extends MockBloc<PackageRequestEvent, PackageRequestState>
    implements PackageRequestBloc {}

class _MockNegotiationListBloc
    extends MockBloc<NegotiationListEvent, NegotiationListState>
    implements NegotiationListBloc {}

const _emptyHelpConfigJson = '''
{
  "schemaVersion": 1,
  "socialLinks": [],
  "tutorials": []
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

BidModel _bid(
  String id,
  String status, {
  String announcementId = 'a1',
  String? departureCity,
  String? arrivalCity,
}) => BidModel(
  id: id,
  announcementId: announcementId,
  departureCity: departureCity,
  arrivalCity: arrivalCity,
  senderId: 's1',
  weightKg: 5,
  status: status,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

TravelerBidsPage _page(List<BidModel> bids) =>
    TravelerBidsPage(content: bids, page: 0, isLast: true);

void main() {
  late _MockBidRepository repository;

  /// Singleton instancié paresseusement, donc dans la zone du test : créé
  /// dans `setUp`, ses futures échapperaient au temps simulé de `pump`.
  TravelerBidsBloc bloc() => getIt<TravelerBidsBloc>();

  /// Réponses successives du dépôt : une page prête ou un Completer qui
  /// laisse le chargement en vol.
  late List<Object> responses;

  setUp(() {
    repository = _MockBidRepository();
    responses = [];
    var call = 0;
    when(
      () => repository.getTravelerBids(
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) {
      final r =
          responses[call < responses.length ? call : responses.length - 1];
      call++;
      return r is Completer<TravelerBidsPage>
          ? r.future
          : Future.value(r as TravelerBidsPage);
    });

    final analytics = _MockAnalyticsService();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    getIt.registerLazySingleton<AnalyticsService>(() => analytics);

    getIt.registerLazySingleton<TravelerBidsBloc>(
      () => TravelerBidsBloc(repository, analytics),
      dispose: (b) => b.close(),
    );
    getIt.registerFactory<BidBloc>(() {
      final b = _MockBidBloc();
      when(() => b.state).thenReturn(BidListLoaded(const []));
      return b;
    });
    getIt.registerFactory<BidAcceptanceBloc>(() {
      final b = _MockBidAcceptanceBloc();
      when(() => b.state).thenReturn(acs.BidAcceptanceInitial());
      return b;
    });
    getIt.registerFactory<ConversationOpenBloc>(() {
      final b = _MockConversationOpenBloc();
      when(() => b.state).thenReturn(const ConversationOpenInitial());
      return b;
    });
  });

  tearDown(() => getIt.reset());

  Future<void> pumpScreen(
    WidgetTester tester, {
    String? focusBidId,
    TravelerBidFilter? initialFilter,
    String? announcementId,
  }) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final packageRequests = _MockPackageRequestBloc();
    when(() => packageRequests.state).thenReturn(PackageRequestState());
    final negotiations = _MockNegotiationListBloc();
    when(() => negotiations.state).thenReturn(NegotiationListState());

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<PackageRequestBloc>.value(value: packageRequests),
              BlocProvider<NegotiationListBloc>.value(value: negotiations),
              BlocProvider<HelpCenterBloc>(
                create: (_) => HelpCenterBloc(
                  HelpCenterRepository(
                    const _StaticHelpCenterSource(_emptyHelpConfigJson),
                    fallbackJsonLoader: () async => _emptyHelpConfigJson,
                  ),
                  makeDisabledAnalytics(MockAnalyticsBackend()),
                )..add(const HelpCenterLoadRequested()),
              ),
            ],
            child: DemandesScreen(
              focusBidId: focusBidId,
              initialFilter: initialFilter,
              announcementId: announcementId,
            ),
          ),
        ),
        GoRoute(
          path: '/bids/:bidId',
          builder: (_, _) => const Scaffold(body: Text('Détail demande')),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
    );
    // Deux passes : la liste arrive pendant la première, la seconde draine
    // les animations (flutter_animate) de l'état vide qu'elle fait monter.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  TravelerBidFilter selectedChip(WidgetTester tester) {
    for (final f in TravelerBidFilter.values) {
      final chip = tester.widget<DonyChip>(
        find.byKey(Key('demandes-filter-${f.name}'), skipOffstage: false),
      );
      if (chip.selected) return f;
    }
    fail('aucune pastille sélectionnée');
  }

  /// Le singleton a déjà une liste (hub, onglet Activités) : l'écran s'ouvre
  /// dessus pendant que son propre rechargement est en vol.
  Future<Completer<TravelerBidsPage>> seedStaleThenHold(
    WidgetTester tester,
    List<BidModel> stale,
  ) async {
    final pending = Completer<TravelerBidsPage>();
    responses = [_page(stale), pending];
    bloc().add(const TravelerBidsRequested());
    await tester.pump();
    expect(bloc().state, isA<TravelerBidsLoaded>());
    return pending;
  }

  testWidgets('« À traiter » vide : ouvre sur le premier onglet non vide', (
    tester,
  ) async {
    responses = [
      _page([_bid('b1', 'ACCEPTED'), _bid('b2', 'NO_SHOW')]),
    ];

    await pumpScreen(tester);

    expect(selectedChip(tester), TravelerBidFilter.acceptees);
    expect(find.text('Acceptées (1)'), findsOneWidget);
  });

  testWidgets('seules des demandes terminées : ouvre sur « Terminées »', (
    tester,
  ) async {
    responses = [
      _page([_bid('b1', 'NO_SHOW')]),
    ];

    await pumpScreen(tester);

    expect(selectedChip(tester), TravelerBidFilter.terminees);
  });

  testWidgets('tout est vide : reste sur « À traiter »', (tester) async {
    responses = [_page(const [])];

    await pumpScreen(tester);

    expect(selectedChip(tester), TravelerBidFilter.aTraiter);
  });

  testWidgets('pendant le chargement : aucune bascule, décision au retour', (
    tester,
  ) async {
    final pending = await seedStaleThenHold(tester, const []);

    await pumpScreen(tester);
    expect(selectedChip(tester), TravelerBidFilter.aTraiter);

    pending.complete(_page([_bid('b1', 'ACCEPTED')]));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(selectedChip(tester), TravelerBidFilter.acceptees);
  });

  testWidgets('onglet choisi par l’utilisateur : jamais écrasé', (
    tester,
  ) async {
    final pending = await seedStaleThenHold(tester, const []);
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('demandes-filter-terminees')));
    await tester.pump();
    expect(selectedChip(tester), TravelerBidFilter.terminees);

    pending.complete(_page([_bid('b1', 'ACCEPTED')]));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(selectedChip(tester), TravelerBidFilter.terminees);
  });

  testWidgets('onglet imposé par la notification : « À traiter » respecté', (
    tester,
  ) async {
    responses = [
      _page([_bid('b1', 'ACCEPTED')]),
    ];

    await pumpScreen(
      tester,
      focusBidId: '11111111-2222-3333-4444-555555555555',
    );
    await tester.pumpAndSettle();

    expect(bloc().state, isA<TravelerBidsLoaded>());
    expect(
      (bloc().state as TravelerBidsLoaded).filter,
      TravelerBidFilter.aTraiter,
    );
  });

  group('tuile « Demandes » de la fiche trajet (PROD-1N)', () {
    const trip = '11111111-2222-3333-4444-555555555555';

    List<BidModel> mixed() => [
      _bid('b1', 'PENDING'),
      _bid(
        'b2',
        'PENDING',
        announcementId: trip,
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
      ),
      _bid('b3', 'ACCEPTED', announcementId: trip),
    ];

    testWidgets('ouvre « À traiter » restreint au trajet, pastille retirable', (
      tester,
    ) async {
      responses = [_page(mixed())];

      await pumpScreen(
        tester,
        initialFilter: TravelerBidFilter.aTraiter,
        announcementId: trip,
      );

      expect(selectedChip(tester), TravelerBidFilter.aTraiter);
      expect(find.text('Trajet : Paris → Dakar'), findsOneWidget);
      // Onglets comptés sur le trajet seul.
      expect(find.text('À traiter (1)'), findsOneWidget);
      expect(find.text('Acceptées (1)'), findsOneWidget);
      expect(
        (bloc().state as TravelerBidsLoaded).visibleBids.map((b) => b.id),
        ['b2'],
      );

      await tester.tap(find.byKey(const Key('demandes-trip-filter-clear')));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(const Key('demandes-trip-filter')), findsNothing);
      expect(find.text('À traiter (2)'), findsOneWidget);
      expect(selectedChip(tester), TravelerBidFilter.aTraiter);
    });

    testWidgets(
      'rien à traiter sur ce trajet : état vide dédié, pas de bascule',
      (tester) async {
        responses = [
          _page([
            _bid('b1', 'PENDING'),
            _bid('b3', 'ACCEPTED', announcementId: trip),
          ]),
        ];

        await pumpScreen(
          tester,
          initialFilter: TravelerBidFilter.aTraiter,
          announcementId: trip,
        );

        expect(selectedChip(tester), TravelerBidFilter.aTraiter);
        expect(
          find.text('Aucune demande à traiter pour ce trajet'),
          findsOneWidget,
        );
        // Pas d'invitation à publier un trajet : on est déjà sur le sien.
        expect(find.text('Publier un trajet'), findsNothing);
        // Aucune demande du trajet ne donne ses villes : libellé générique.
        expect(find.text('Ce trajet'), findsOneWidget);
      },
    );

    testWidgets('trajet non UUID ignoré : toutes les demandes', (tester) async {
      responses = [_page(mixed())];

      await pumpScreen(
        tester,
        initialFilter: TravelerBidFilter.aTraiter,
        announcementId: 'pas-un-uuid',
      );

      expect(find.byKey(const Key('demandes-trip-filter')), findsNothing);
      expect(find.text('À traiter (2)'), findsOneWidget);
    });

    testWidgets('une visite sans trajet efface le filtre laissé au singleton', (
      tester,
    ) async {
      responses = [_page(mixed())];
      bloc().add(const TravelerBidsAnnouncementChanged(trip));

      await pumpScreen(tester);

      expect((bloc().state as TravelerBidsLoaded).announcementId, isNull);
      expect(find.byKey(const Key('demandes-trip-filter')), findsNothing);
    });
  });
}
